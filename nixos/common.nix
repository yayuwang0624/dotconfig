{ pkgs, inputs, ... }:

let
  dwm-flexipatch = pkgs.stdenv.mkDerivation {
    pname = "dwm-flexipatch";
    version = "6.4";
    src = /home/yayu/Project/dwm-flexipatch;
    buildInputs = with pkgs; [
      fontconfig
      freetype
      libx11
      libxcursor
      libxft
      libxinerama
      libxrender
      yajl
    ];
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

  zen-browser = (import inputs.zen-browser { inherit pkgs; }).beta;
in
{
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  networking.networkmanager.enable = true;

  time.timeZone = "America/Vancouver";
  i18n.defaultLocale = "en_CA.UTF-8";

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [
      fcitx5-rime
      fcitx5-gtk
    ];
  };

  services.xserver = {
    enable = true;
    displayManager.startx.enable = true;
    xkb = {
      layout = "us";
      variant = "";
    };
  };

  hardware.graphics.enable = true;

  users.users."yayu" = {
    isNormalUser = true;
    description = "yayu";
    shell = pkgs.zsh;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    packages = with pkgs; [ ];
  };

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
  };

  nixpkgs.config.allowUnfree = true;

  programs.zsh.enable = true;
  programs.direnv.enable = true;
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    libglvnd
    libx11
    libxext
    libxcursor
    libxi
    libxrandr
    libxfixes
    libxinerama
    libxscrnsaver
    libxxf86vm
    libxkbcommon
    wayland
    alsa-lib
    libpulseaudio
    dbus
  ];
  programs.ssh.startAgent = true;
  programs.ssh.enableAskPassword = false;
  programs.gnupg.agent.enable = true;

  environment.systemPackages = with pkgs; [
    dwm-flexipatch
    dwmblocks
    autorandr
    rofi
    stow
    xclip
    xdotool
    xsel
    wmctrl
    xrdb
    xmodmap
    xrandr
    setxkbmap
    xset
    xev
    xprop
    xinput
    xwininfo
    xauth
    feh
    libnotify
    dunst
    picom
    pasystray
    pavucontrol
    phinger-cursors
    brightnessctl
    zen-browser
    firefox
    geckodriver

    lxqt.pcmanfm-qt
    papirus-icon-theme

    kitty
    starship
    bat
    eza
    btop
    fastfetch
    fd
    ripgrep
    fzf
    atuin
    delta
    zoxide
    vim
    (pkgs.emacs.pkgs.withPackages (epkgs: [ epkgs.jinx ]))
    hunspellDicts.en_US-large

    git
    gcc
    cmake
    nodejs
    python3
    nixd
    nixfmt
    texliveFull
    texlab
    jq
    file
    wget

    wechat
    claude-code
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.sauce-code-pro
    nerd-fonts.symbols-only
    noto-fonts
    noto-fonts-cjk-sans
    symbola
  ];

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "yayu" ];
    };
  };

  services.envfs.enable = true;

  services.flatpak.enable = true;
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "gtk";
  };

  services.gvfs.enable = true;
  qt = {
    enable = true;
    style = "kvantum";
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.settings.auto-optimise-store = true;
}
