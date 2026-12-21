{ pkgs, ... }:

{
  imports = [
    /etc/nixos/hardware-configuration.nix
    /etc/nixos/apple-silicon-support
    ./common.nix
  ];

  networking.hostName = "asahi";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false;

  environment.systemPackages = with pkgs; [
    brightnessctl flameshot
  ];

  system.stateVersion = "26.11";
}
