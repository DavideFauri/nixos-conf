{ inputs, system, config, ... }:

let
  my-routes = config.my-routes.internalRoutes.${config.networking.hostName};
in
{

  imports = [
    ../nixosModules/audiobookshelf.nix
    ../nixosModules/immich.nix
    #../nixosModules/MUSIC_SOMETHING.nix
  ];

  # ****** BOOKS - AUDIOBOOKSHELF ******
  my-audiobookshelf = {
    enable = true;
    listen_port = my-routes.books or 8086;
    library_folder = "/home/davide/Documents/Read"; #VERY much case sensitive!
  };

  # ****** PHOTOS - IMMICH ******
  my-immich = {
    enable = true;
    listen_port = my-routes.immich or 22083;
    #    dynamic_domain = "photo.fauri.eu";

    use_hardware = true;
  };

  # ** FIX UNTIL 26.11 **
  services.immich.package = inputs.nixpkgs-unstable.legacyPackages.${system}.immich;
  # ** END OF FIX **

  # ****** MUSIC - SOMETHING ******
}
