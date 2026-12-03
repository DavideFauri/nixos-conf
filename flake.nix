{
  description = "Root flake for NixOS and Home Manager configurations";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    #    hardware.url = "github:nixos/nixos-hardware"; #should I keep this? is it the unstable channel?

    # secrets management
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # image generation
    comfy-ui = {
      url = "github:DavideFauri/nix-comfyui";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # self management
    smos = {
      url = "github:NorfairKing/smos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    intray = {
      url = "github:NorfairKing/intray";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self
    , nixpkgs
    , nixpkgs-unstable
    , home-manager
    , ...
    }@inputs:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;

        overlays = [
          (final: _prev: {
            # allow the usage of pkgs.unstable.packagename, see https://www.reddit.com/r/NixOS/comments/1c6m5j4/how_to_use_both_stable_and_unstable_nixpkgs_in_a/l058ik3/
            unstable = import nixpkgs-unstable { inherit (final) system config; };
          })
        ];
      };

    in
    {

      # MACHINES
      nixosConfigurations = {

        figaro = nixpkgs.lib.nixosSystem {

          specialArgs = {
            inherit inputs system; # expose flake inputs
            home-manager = inputs.home-manager.nixosModules.home-manager;
            sops = inputs.sops-nix.nixosModules.sops;
            smos = inputs.smos.nixosModules.${system}.default;
          };

          modules = [
            { nixpkgs.hostPlatform = system; }
            ./machines/common.nix
            ./machines/figaro.nix
          ];
        };
      };

      # USERS
      homeConfigurations = {

        davide = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;

          #exposing particular inputs to the below module structure
          extraSpecialArgs = {
            comfyUi = inputs.comfy-ui.packages.${system};
            intray = inputs.intray.packages.${system}.default;
            smos = inputs.smos.homeManagerModules.${system}.default;
          };

          modules = [
            ./users/common.nix
            ./users/davide.nix
          ];
        };
      };
    };
}
