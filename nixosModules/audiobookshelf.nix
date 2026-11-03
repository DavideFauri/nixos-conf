{ lib
, config
, ...
}:

{

  imports = [
    ./dyn_dns.nix
  ];

  options = {
    my-audiobookshelf = with lib.types; {
      enable = lib.mkEnableOption "my Audiobookshelf setup";

      listen_address = lib.mkOption {
        default = "0.0.0.0";
        type = uniq str;
        description = "Audiobookshelf server address (default: listen on all interfaces)";
      };
      listen_port = lib.mkOption {
        default = 2283;
        type = int;
        description = "Audiobookshelf server port";
      };

      dynamic_domain = lib.mkOption {
        default = null;
        type = nullOr str;
        description = "Domain/subdomain to use for dynamic DNS service";
      };

      library_folder = lib.mkOption {
        default = null;
        type = nullOr path;
        description = "Books library folder";
      };
    };
  };

  config = lib.mkIf config.my-audiobookshelf.enable {

    services.audiobookshelf =
      {
        enable = true;
        host = config.my-audiobookshelf.listen_address;
        port = config.my-audiobookshelf.listen_port;
        openFirewall = true;
      };

    systemd.tmpfiles.settings = {
      "books-folder".${config.my-audiobookshelf.library_folder} = {
        "A+" = {
          user = "audiobookshelf";
          argument = "rw";
        };
      };
    };

    users.users.audiobookshelf.extraGroups = lib.mkIf config.my-audiobookshelf.use_hardware [
      #"video"
      #"render"
    ];

    # ****** DYNAMIC DNS ******
    my-dyn-dns = lib.mkIf (config.my-audiobookshelf.dynamic_domain != null) {
      enable = true;
      dynamic_domain = config.my-audiobookshelf.dynamic_domain;
    };

    # ***** VPN *****
    my-wireguard = lib.mkIf config.my-wireguard.enable {
      allow_TCP = [ config.my-audiobookshelf.listen_port ];
    };
  };
}
