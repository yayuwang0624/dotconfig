{ config, pkgs, lib, ... }:

{
  imports = [
    ./hardware-x86.nix
    ./common.nix
  ];

  networking.hostName = "nixos";

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.edk2-uefi-shell.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  fileSystems."/mnt/windows" = {
    device = "/dev/disk/by-uuid/226038156037EE63";
    fsType = "ntfs3";
    options = [ "ro" "nofail" "uid=1000" "gid=100" "umask=0077" ];
  };

  hardware.alsa.enablePersistence = true;

  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  environment.sessionVariables.QT_SCALE_FACTOR = "1.5";

  environment.systemPackages = with pkgs; [
    snipaste
    zoom-us
    slack
    (discord.override {
      unwrappedDiscord = discord.unwrappedDiscord.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          substituteInPlace $out/opt/Discord/resources/build_info.json \
            --replace-fail '"releaseChannel"' "\"localModulesRoot\": \"$out/opt/Discord/modules\", \"releaseChannel\""
        '';
      });
    })
  ];

  system.stateVersion = "26.11";
}
