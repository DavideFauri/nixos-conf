{ lib
, config
, ...
}:

let
  libraryFolder = config.my-audiobookshelf.library_folder;
  parentFolders = path:
    let
      parent = builtins.dirOf path;
    in
    if parent == path || parent == "/" then [ ] else [ parent ] ++ parentFolders parent; # explicitly exclude root from recursion, I shouldn't mess with it
in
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

    # verify them with:
    # > sudo su -s /run/current-system/sw/bin/fish audiobookshelf
    # or with:
    # getfacl [PATH]
    # remove them with:
    # setfacl -b -R [PATH] (deletes all ACLs recursively from the path)
    systemd.tmpfiles.settings = lib.mkIf (libraryFolder != null) {
      "books-folder" =
        let
          libraryPath = toString libraryFolder;
          ancestors = lib.genAttrs (parentFolders libraryPath) (_: {
            "a+".argument = "u:audiobookshelf:--X"; #capital X applies the execute bit to directories only (needed for path traversal)
          });
        in
        ancestors // {
          "${libraryPath}"."A+".argument = "u:audiobookshelf:rwX";
        };
    };
    # NOTE: this trick assumes that the ACL mask on all the folders in the path is at least "--x". If it's not, then running getfacl
    # would give a result of --> user:audiobookshelf:--x		#effective:---
    # You can manually fix it with:
    # > setfacl -m user:audiobookshelf:--X [PATH]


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
