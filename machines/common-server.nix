{ ... }:

{

  # ****** DEFAULT PACKAGES ******
  # environment.systemPackages = with pkgs; [
  # ];

  # ****** NIXOS MODULES ******
  imports = [
    ../nixosModules/routes.nix
  ];

}
