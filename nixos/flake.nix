{
  description = "yayu's NixOS hosts: nixos (x86 desktop, tb) and asahi (MacBook Pro M2 Pro)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    apple-silicon = {
      url = "github:nix-community/nixos-apple-silicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Same pin the channel-based config used; imported as plain Nix, not as a flake.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake/4e50f8583c504ec76f270d7ad481f6e63ada0b30";
      flake = false;
    };
  };

  # common.nix builds dwm from /home/yayu/Project/dwm-flexipatch, so rebuild with --impure:
  #   sudo nixos-rebuild switch --impure --flake ~/Project/dotconfig/nixos#<host>
  outputs =
    { nixpkgs, apple-silicon, ... }@inputs:
    {
      # USB installer built against the same nixpkgs pin, so it carries the
      # same Asahi kernel as the asahi host.
      packages.aarch64-linux.installer = apple-silicon.packages.aarch64-linux.installer-bootstrap;

      nixosConfigurations = {
        nixos = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./x86.nix ];
        };

        asahi = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            apple-silicon.nixosModules.apple-silicon-support
            ./asahi.nix
          ];
        };
      };
    };
}
