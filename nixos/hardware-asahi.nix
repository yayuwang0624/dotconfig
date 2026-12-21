# MacBook Pro 14" M2 Pro.
# Root is formatted with `mkfs.ext4 -L nixos` at install time; the ESP is the
# one the Asahi installer created (shared m1n1/U-Boot + asahi/ firmware), kept
# as is. Referring to both this way lets the system be built before install.
{ lib, ... }:

{
  boot.initrd.availableKernelModules = [ "usb_storage" "sdhci_pci" ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/B9FB-5C5C";
    fsType = "vfat";
    options = [ "fmask=0022" "dmask=0022" ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";
}
