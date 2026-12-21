{ pkgs, ... }:

let
  dwm-flexipatch = pkgs.stdenv.mkDerivation {
    pname = "dwm-flexipatch";
    version = "6.4";
    src = /home/yayu/Project/dwm-flexipatch;
    buildInputs = with pkgs; [ fontconfig freetype libx11 libxcursor libxft libxinerama libxrender yajl ];
    env.NIX_LDFLAGS = "-lXcursor";
    preBuild = "make clean";
    makeFlags = [
      "PREFIX=$(out)"
      "FREETYPEINC=${pkgs.freetype.dev}/include/freetype2"
    ];
  };

  dwmblocks = pkgs.stdenv.mkDerivation {
    pname = "dwmblocks";
    version = "1.0";
    src = /home/yayu/Project/dwm-flexipatch/dwmblocks;
    buildInputs = [ pkgs.libx11 ];
    env.NIX_CFLAGS_COMPILE = "-std=gnu17";
    preBuild = "make clean";
    makeFlags = [ "PREFIX=$(out)" ];
  };

  zen-browser = (import (builtins.fetchTarball {
    url = "https://github.com/0xc000022070/zen-browser-flake/archive/4e50f8583c504ec76f270d7ad481f6e63ada0b30.tar.gz";
    sha256 = "0yg19nyjnnb687qdhw7hpznn865afrmvanad8wbrx66w2f39ad9j";
  }) { inherit pkgs; }).beta;
in
{
  networking.networkmanager.enable = true;

  time.timeZone = "America/Vancouver";
  i18n.defaultLocale = "en_CA.UTF-8";

  services.xserver = {
    enable = true;
    displayManager.startx.enable = true;
    xkb = {
      layout = "us";
      variant = "";
    };
  };

  users.users."yayu" = {
    isNormalUser = true;
    description = "yayu";
    shell = pkgs.zsh;
    extraGroups = [ "networkmanager" "wheel" ];
  };

  nixpkgs.config.allowUnfree = true;

  programs.zsh.enable = true;
  programs.direnv.enable = true;
  programs.nix-ld.enable = true;
  programs.ssh.startAgent = true;
  programs.gnupg.agent.enable = true;

  environment.systemPackages = with pkgs; [
    dwm-flexipatch dwmblocks autorandr rofi stow
    xclip xdotool xsel wmctrl xrdb xmodmap xrandr setxkbmap xset xev xprop xinput xwininfo xauth
    feh libnotify dunst picom
    pasystray pavucontrol phinger-cursors
    zen-browser firefox geckodriver

    kitty starship bat eza btop fastfetch fd ripgrep fzf delta zoxide
    vim (pkgs.emacs.pkgs.withPackages (epkgs: [ epkgs.jinx ]))
    hunspellDicts.en_US-large

    git gcc cmake
    nodejs
    nixd nixfmt
    jq file
    wget

    wechat
    claude-code
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.sauce-code-pro
    nerd-fonts.symbols-only
    noto-fonts
    symbola
  ];

  services.envfs.enable = true;
  services.flatpak.enable = true;
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "gtk";
  };
}
