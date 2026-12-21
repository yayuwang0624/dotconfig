{ pkgs, ... }:

{
  imports = [
    ./hardware-asahi.nix
    ./common.nix
  ];

  networking.hostName = "asahi";

  hardware.asahi.enable = true;
  # Firmware is extracted at boot from the Asahi ESP (asahi/all_firmware.tar.gz).

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false;

  # Wi-Fi: iwd as NetworkManager's backend, as on Arch.
  networking.networkmanager.wifi.backend = "iwd";

  # Matches /etc/X11/xorg.conf.d on Arch.
  services.xserver.videoDrivers = [ "modesetting" ];
  services.libinput.touchpad.naturalScrolling = false;

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;
  services.printing.enable = true;

  # Packages installed on the Arch side that have no counterpart on tb.
  environment.systemPackages = with pkgs; [
    flameshot
    inkscape
    zathura
    vlc
    vesktop
    chromium
    gh
    gdb
    go
    global
    graphviz
    imagemagick
    mu
    nmap
    sshuttle
    tio
    picocom
    pipx
    mise
    wl-clipboard
  ];

  fonts.packages = with pkgs; [
    noto-fonts-color-emoji
    source-han-sans
    source-han-serif
    wqy_zenhei
    wqy_microhei
    dejavu_fonts
  ];

  system.stateVersion = "26.11";
}
