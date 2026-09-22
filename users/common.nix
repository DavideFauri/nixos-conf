{ pkgs, ... }:

{
  home.packages = with pkgs; [
  ];

  programs = {
    home-manager.enable = true; # Let Home Manager install and manage itself.
  };

  # I believe that this only cleans up USER packages. For system packages, another one is required
  # For example, I need to run BOTH "sudo nix-collect-garbage -d" and "nix-collect-garbage -d"
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

}
