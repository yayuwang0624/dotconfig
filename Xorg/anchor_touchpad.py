#!/usr/bin/env python3
"""
anchor_touchpad.py — Anchor-finger touchpad daemon

How it works:
  Fingers that remain stationary on the touchpad are marked as "anchors"
  and their events are silently discarded. Only fingers that are newly
  placed (or briefly lifted and re-placed) are treated as active input.

Requirements:
  pip install evdev

Usage:
  sudo python3 anchor_touchpad.py

  # Specify a device explicitly:
  sudo python3 anchor_touchpad.py --device /dev/input/event7
"""

import asyncio
import argparse
import time
import math
from dataclasses import dataclass, field
from typing import Dict, Optional

try:
    import evdev
    from evdev import ecodes, UInput
except ImportError:
    print("evdev not found. Install it with:  pip install evdev")
    raise


# ─── Tunable parameters ──────────────────────────────────────────────────────

ANCHOR_TIME_MS = 300   # ms a touch must be still before it becomes an anchor
ANCHOR_DIST_PX = 30     # px of movement that resets the anchor timer
MOVE_SCALE     = 0.1   # pointer sensitivity multiplier
SCROLL_SCALE   = 0.2 # two-finger scroll sensitivity multiplier


# ─── Touch contact state ─────────────────────────────────────────────────────

@dataclass
class Touch:
    slot: int
    tracking_id: int
    x: float = 0.0
    y: float = 0.0
    # Position and time when this contact was first placed
    start_x: float = 0.0
    start_y: float = 0.0
    start_time: float = field(default_factory=time.monotonic)
    # Previous frame position (for delta calculation)
    prev_x: float = 0.0
    prev_y: float = 0.0
    is_anchor: bool = False

    def dist_from_start(self) -> float:
        return math.hypot(self.x - self.start_x, self.y - self.start_y)

    def age_ms(self) -> float:
        return (time.monotonic() - self.start_time) * 1000


# ─── Main daemon ─────────────────────────────────────────────────────────────

class AnchorTouchpad:
    def __init__(self, device_path: Optional[str] = None):
        self.device = self._open_device(device_path)
        self.ui = self._create_uinput()
        self.touches: Dict[int, Touch] = {}  # slot -> Touch
        self.current_slot = 0
        self._pending: Dict[str, int] = {}

        print(f"[anchor_touchpad] Listening on: {self.device.path} ({self.device.name})")
        print(f"[anchor_touchpad] Anchor thresholds: {ANCHOR_TIME_MS} ms / {ANCHOR_DIST_PX} px")

    # ── Device setup ─────────────────────────────────────────────────────────

    def _open_device(self, path: Optional[str]) -> evdev.InputDevice:
        if path:
            return evdev.InputDevice(path)
        # Auto-detect: find the first device that reports ABS_MT_POSITION_X
        for p in evdev.list_devices():
            dev = evdev.InputDevice(p)
            caps = dev.capabilities()
            if ecodes.EV_ABS in caps:
                abs_codes = [code for code, _ in caps[ecodes.EV_ABS]]
                if ecodes.ABS_MT_POSITION_X in abs_codes:
                    return dev
        raise RuntimeError(
            "No multitouch touchpad found. Specify one explicitly, e.g.:\n"
            "  ls /dev/input/by-path/ | grep touchpad\n"
            "  evtest  # lists all input devices"
        )

    def _create_uinput(self) -> UInput:
        """Create a virtual mouse device via uinput."""
        return UInput({
            ecodes.EV_REL: [
                ecodes.REL_X,
                ecodes.REL_Y,
                ecodes.REL_WHEEL,
                ecodes.REL_HWHEEL,
            ],
            ecodes.EV_KEY: [
                ecodes.BTN_LEFT,
                ecodes.BTN_RIGHT,
                ecodes.BTN_MIDDLE,
            ],
        }, name="anchor-touchpad-virtual")

    # ── Main loop ────────────────────────────────────────────────────────────

    async def run(self):
        # Grab the device so raw events are not also passed to the system
        self.device.grab()
        print("[anchor_touchpad] Device grabbed. Press Ctrl+C to exit.\n")
        try:
            async for event in self.device.async_read_loop():
                self._handle(event)
        except KeyboardInterrupt:
            pass
        finally:
            self.device.ungrab()
            self.ui.close()
            print("\n[anchor_touchpad] Device released. Goodbye.")

    # ── Event dispatch ───────────────────────────────────────────────────────

    def _handle(self, event):
        if event.type == ecodes.EV_ABS:
            self._handle_abs(event)
        elif event.type == ecodes.EV_KEY:
            self._handle_key(event)
        elif event.type == ecodes.EV_SYN and event.code == ecodes.SYN_REPORT:
            self._commit()

    def _handle_abs(self, event):
        code = event.code

        if code == ecodes.ABS_MT_SLOT:
            self.current_slot = event.value
            return

        slot = self.current_slot
        t = self.touches.get(slot)

        if code == ecodes.ABS_MT_TRACKING_ID:
            if event.value == -1:
                # Finger lifted
                if slot in self.touches:
                    del self.touches[slot]
            else:
                # New finger placed
                t = Touch(
                    slot=slot,
                    tracking_id=event.value,
                    start_time=time.monotonic(),
                    is_anchor=False,
                )
                self.touches[slot] = t
            return

        if t is None:
            return

        if code == ecodes.ABS_MT_POSITION_X:
            t.prev_x = t.x
            t.x = event.value
            if t.start_x == 0 and t.start_y == 0:
                t.start_x = event.value
        elif code == ecodes.ABS_MT_POSITION_Y:
            t.prev_y = t.y
            t.y = event.value
            if t.start_y == 0 and t.start_x == 0:
                t.start_y = event.value

        # If the finger has drifted beyond the threshold, reset the anchor timer
        if t.dist_from_start() > ANCHOR_DIST_PX:
            t.start_x = t.x
            t.start_y = t.y
            t.start_time = time.monotonic()
            t.is_anchor = False

    def _handle_key(self, event):
        # Forward physical click buttons directly
        if event.code in (ecodes.BTN_LEFT, ecodes.BTN_RIGHT, ecodes.BTN_MIDDLE,
                          ecodes.BTN_TOOL_FINGER, ecodes.BTN_TOUCH):
            if event.code in (ecodes.BTN_LEFT, ecodes.BTN_RIGHT, ecodes.BTN_MIDDLE):
                self.ui.write(ecodes.EV_KEY, event.code, event.value)

    def _commit(self):
        """Called on SYN_REPORT: update anchor states, then emit mouse motion."""

        # Promote stationary touches to anchors
        for t in self.touches.values():
            if not t.is_anchor:
                if t.age_ms() >= ANCHOR_TIME_MS and t.dist_from_start() <= ANCHOR_DIST_PX:
                    t.is_anchor = True
                    print(f"  [slot {t.slot}] -> anchor (still for {t.age_ms():.0f} ms)")

        # Collect active (non-anchor) fingers that actually moved this frame
        active = [t for t in self.touches.values()
                  if not t.is_anchor and (t.x != t.prev_x or t.y != t.prev_y)]

        if len(active) == 1:
            # Single active finger -> move pointer
            t = active[0]
            dx = int((t.x - t.prev_x) * MOVE_SCALE)
            dy = int((t.y - t.prev_y) * MOVE_SCALE)
            if dx != 0:
                self.ui.write(ecodes.EV_REL, ecodes.REL_X, dx)
            if dy != 0:
                self.ui.write(ecodes.EV_REL, ecodes.REL_Y, dy)

        elif len(active) == 2:
            # Two active fingers -> scroll
            t0, t1 = active[0], active[1]
            avg_dy = ((t0.y - t0.prev_y) + (t1.y - t1.prev_y)) / 2
            avg_dx = ((t0.x - t0.prev_x) + (t1.x - t1.prev_x)) / 2
            scroll_v = int(-avg_dy * SCROLL_SCALE)
            scroll_h = int(avg_dx * SCROLL_SCALE)
            if scroll_v != 0:
                self.ui.write(ecodes.EV_REL, ecodes.REL_WHEEL, scroll_v)
            if scroll_h != 0:
                self.ui.write(ecodes.EV_REL, ecodes.REL_HWHEEL, scroll_h)

        if active:
            self.ui.syn()

        # Advance previous-frame coordinates
        for t in self.touches.values():
            t.prev_x = t.x
            t.prev_y = t.y


# ─── Entry point ─────────────────────────────────────────────────────────────

def main():
    global ANCHOR_TIME_MS, ANCHOR_DIST_PX
    parser = argparse.ArgumentParser(description="Anchor-finger touchpad daemon")
    parser.add_argument("--device", "-d",
                        help="Touchpad device path, e.g. /dev/input/event7")
    parser.add_argument("--anchor-time", type=int, default=ANCHOR_TIME_MS,
                        help=f"Time (ms) before a stationary touch becomes an anchor (default: {ANCHOR_TIME_MS})")
    parser.add_argument("--anchor-dist", type=int, default=ANCHOR_DIST_PX,
                        help=f"Movement (px) that resets the anchor timer (default: {ANCHOR_DIST_PX})")
    args = parser.parse_args()

    ANCHOR_TIME_MS = args.anchor_time
    ANCHOR_DIST_PX = args.anchor_dist

    daemon = AnchorTouchpad(device_path=args.device)
    asyncio.run(daemon.run())


if __name__ == "__main__":
    main()
