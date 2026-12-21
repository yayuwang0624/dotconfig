# Installing NixOS on the MacBook (replacing Asahi Arch)

Read this from tb or your phone: the Mac is offline during the install.

Already done on Arch before install day:
- NOT backed up: formatting wipes everything on Arch, including `/home/yayu`.
  Copy anything you want to keep somewhere else first.
- full `asahi` system prebuilt and exported to `tb:~/asahi-cache/`
  (its store path is in `tb:~/asahi-cache/SYSTEM`)
- installer ISO built from the same nixpkgs pin, so the kernel matches

Partitions (do NOT touch any other):
- `nvme0n1p5` ext4 `asahi-root`  → reformatted as `nixos`
- `nvme0n1p4` vfat `EFI - ASAHI` (UUID `B9FB-5C5C`) → reused, NOT formatted
- `nvme0n1p1..p3` (macOS / Apple) → never touch

## A. Make the USB stick (on Arch, ~5 min)

1. Plug in the stick, find it: `lsblk -d -o NAME,SIZE,TRAN,MODEL` (TRAN = usb)
2. `sudo dd if=<ISO path given by Claude> of=/dev/sdX bs=4M status=progress oflag=sync`

## B. Boot the installer (~5 min)

3. Shut down. USB in. Power on.
4. When U-Boot counts down, press a key. Run `bootmenu -e`, pick `USB 0`.
   No `USB 0`? Esc, `usb reset`, `bootmenu -e` again.
5. Default GRUB entry. You land in a root-capable shell as `nixos`; run `sudo -i`.

## C. Network + disk (~5 min)

6. Wi-Fi: `iwctl station wlan0 connect "<SSID>"`, then `ping -c2 nixos.org`
7. Check before formatting: `lsblk -f` — `nvme0n1p5` must say `ext4 asahi-root`.
8. `mkfs.ext4 -L nixos /dev/nvme0n1p5`
9. Mount:
   ```
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot
   mount /dev/disk/by-uuid/B9FB-5C5C /mnt/boot
   ```
10. Let tb push the prebuilt system in: `passwd` (set any temporary root password),
    `systemctl start sshd`, then `ip -4 -br a show wlan0` and note the IP.

## D. Push from tb (run ON tb, ~5 min)

11. `rsync -a --info=progress2 ~/asahi-cache/ root@<MAC-IP>:/mnt/nix-cache/`

## E. Install (on the Mac, ~10 min)

12. ```
    SYSTEM=$(cat /mnt/nix-cache/SYSTEM)
    nix --extra-experimental-features nix-command copy --no-check-sigs --from file:///mnt/nix-cache --to /mnt "$SYSTEM"
    nixos-install --system "$SYSTEM" --no-channel-copy
    ```
    It asks for a new root password at the end.
13. ```
    nixos-enter --root /mnt -c 'passwd yayu'
    rm -rf /mnt/nix-cache
    reboot
    ```

## F. First boot (~15 min)

14. Log in as yayu. Get your dotfiles back:
    `git clone git@github.com:ST-Saint/dotconfig ~/Project/dotconfig && make -C ~/Project/dotconfig install`
    (needs your SSH key on the new system first), plus `~/Project/dwm-flexipatch`.
15. `startx`. Wi-Fi: `nmtui`. Check sound, brightness (`brightnessctl`).
16. Confirm the flake drives the system:
    `sudo nixos-rebuild switch --impure --flake ~/Project/dotconfig/nixos#asahi`
17. Rebuild the hand-built bits: xremap (cargo) and `make -C ~/Project/dotconfig touchpad-rotate`.

## If it goes wrong

- Installer won't boot from USB: the Asahi boot stub may be too old for the new
  installer. Fallback: boot macOS, run `curl https://alx.sh | sh`, choose
  "UEFI environment only", then repeat from B (mounting the NEW ESP instead).
- Installed system won't boot: boot the USB again, redo step 9 (no mkfs), then step 12.
