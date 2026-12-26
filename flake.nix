{
  description = "NixOS configuration for shepard, liara and horizon";

  inputs = {
    self.submodules = true;
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    affinity-nix.url = "github:mrshmllow/affinity-nix/188d9365326b8f820e5c2c46069566ef3dfe3330";
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      host =
        name:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./src/hosts/${name}.nix ];
        };
    in
    {
      nixosConfigurations = nixpkgs.lib.genAttrs [
        "shepard"
        "liara"
        "horizon"
      ] host;

      packages.x86_64-linux.threema-desktop = import ./src/packages/threema-desktop {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      packages.x86_64-linux.cyberdeck = import ./src/packages/cyberdeck {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      packages.x86_64-linux.ultrastar-cyberdeck = import ./src/packages/ultrastar-cyberdeck {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      packages.x86_64-linux.candy-icons-cyberdeck = import ./src/packages/candy-icons-cyberdeck {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      devShells.x86_64-linux.default = let
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      in pkgs.mkShell {
        packages = [ pkgs.jq pkgs.nix-output-monitor ];
      };
    };
}
