{ pkgs
, lib
, config
, ...
}:


# TODO: set up TOTP authentication: I also need database authentication! Postgres or mariaDB?
# TODO: set up HTTPS with nginx, so it's reusable

let

  # ****** TOTP AUTHENTICATION EXTENSIONS, see: https://github.com/NixOS/nixpkgs/issues/278067 ******
  guacVer = config.services.guacamole-client.package.version;

  totpExtension = pkgs.stdenv.mkDerivation {
    name = "guacamole-auth-totp-${guacVer}";
    src = pkgs.fetchurl {
      url = "https://dlcdn.apache.org/guacamole/${guacVer}/binary/guacamole-auth-totp-${guacVer}.tar.gz";
      sha256 = "sha256-AgLBl9O05Z5ptN3iqAkGrfXwOkl3SLdK09WZAi4m80c=";
    };
    phases = "unpackPhase installPhase";
    unpackPhase = ''
      tar -xzf $src
    '';
    installPhase = ''
      mkdir -p $out
      cp guacamole-auth-totp-${guacVer}/guacamole-auth-totp-${guacVer}.jar $out
    '';
  };

  bypassTOTPHosts = lib.optionalString (config.my-wireguard.enable) (builtins.elemAt config.networking.wireguard.interfaces.${config.my-wireguard.vpn_interface}.ips 0);

in
{
  imports = [
    ./dyn_dns.nix
  ];

  # this module is a wrapper around the guacamole services. Its only purpose is to allow SSH access to the machine that imports it.
  # The connected users should only be allowed to execute a list of specific commands.

  options = {
    my-guacamole = with lib.types; {
      enable = lib.mkEnableOption "Enable my guacamole setup";
      is_gateway = lib.mkEnableOption "Is this machine the Guacamole gateway?";

      # listen_address = lib.mkOption {
      #   default = "0.0.0.0";
      #   type = uniq str;
      #   description = "Guacamole webserver address (default: listen on all interfaces)";
      # };
      listen_port = lib.mkOption {
        default = 8228;
        type = int;
        description = "Guacamole webserver port";
      };
      guacd_port = lib.mkOption {
        default = 4822;
        type = int;
        description = "Guacamole server/webserver intercommunication port - only relevant if this machine is the gateway";
      };
      dynamic_domain = lib.mkOption {
        default = null;
        type = nullOr str;
        description = "Domain/subdomain to use for dynamic DNS service";
      };
      runAtLogin = lib.mkOption {
        default = null;
        type = listOf str;
        description = "List of commands that the guacamole user should execute when connecting to the machine.";
      };
      # allowed_commands = lib.mkOption {
      #   default = [ "ls" "cd" "pwd" "whoami" "hostname" "uptime" ];
      #   type = listOf str;
      #   description = "List of commands that the guacamole user is allowed to run on this machine";
      # };
    };
  };

  config = lib.mkMerge [



    # ****** CONFIGURATION FOR TARGET HOSTS ******
    (lib.mkIf (config.my-guacamole.enable) {

      sops.secrets."guacamole/public-key" = { neededForUsers = true; }; # https://github.com/mic92/sops-nix#setting-a-users-password

      users.users.guacamole = {
        isNormalUser = true;
        shell = pkgs.bash;
        extraGroups = [ ];
        openssh.authorizedKeys.keyFiles = [ config.sops.secrets."guacamole/public-key".path ];
      };

      services.openssh.settings.AllowUsers = [ "guacamole" ];

      home-manager.users.guacamole = {
        home.stateVersion = "24.05";

        programs.bash = {
          enable = true;
          bashrcExtra = ''
            ${lib.concatStringsSep "\n" config.my-guacamole.runAtLogin}
          '';
        };
      };
    })

    #****** CONFIGURATION FOR GATEWAY/BASTION HOST ******
    (lib.mkIf (config.my-guacamole.enable && config.my-guacamole.is_gateway) {

      sops.secrets."guacamole/davide-pass" = { };
      sops.secrets."guacamole/private-key" = { };

      services.guacamole-server = {
        enable = true;
        host = "127.0.0.1";
        port = config.my-guacamole.guacd_port;
        extraEnvironment = { }; # environment variables, if needed
      };

      #      environment.etc."guacamole/extensions/guacamole-auth-totp-${guacVer}.jar".source = "${totpExtension}/guacamole-auth-totp-${guacVer}.jar";

      services.guacamole-client = {
        enable = true;
        enableWebserver = true;
        settings = {
          guacd-hostname = "127.0.0.1";
          guacd-port = config.my-guacamole.guacd_port;
          totp-bypass-hosts = "${bypassTOTPHosts}";
        };

        userMappingXml = builtins.toFile "user-mapping.xml" ''
          <user-mapping>
            <authorize username="davide" password="${builtins.hashString "md5" (builtins.readFile config.sops.secrets."guacamole/davide-pass".path)}" encoding="md5">
              <connection name="${config.networking.hostName}">
                <protocol>ssh</protocol>
                <param name="hostname">localhost</param>
                <param name="port">22</param>
                <param name="username">guacamole</param>
                <param name="private-key">${builtins.readFile config.sops.secrets."guacamole/private-key".path}</param>
              </connection>
            </authorize>
          </user-mapping>
        '';
      };

      # ****** WEBSERVER ******
      services.tomcat = {
        port = config.my-guacamole.listen_port;
        purifyOnStart = true;
      };

      # renaming the webapp to ROOT so that it opens at http://mydomain.com:port/ instead of http://mydomain.com:port/guacamole/
      nixpkgs.overlays = [
        (final: prev: {
          guacamole-client = prev.guacamole-client.overrideAttrs (old: {
            postInstall = (old.postInstall or "") + ''
              mv "$out/webapps/guacamole.war" "$out/webapps/ROOT.war"
            '';
          });
        })
      ];

      # ****** DYNAMIC DNS ******
      my-dyn-dns = lib.mkIf (config.my-guacamole.dynamic_domain != null) {
        enable = true;
        dynamic_domain = config.my-guacamole.dynamic_domain;
      };

      # ****** VPN ******
      my-wireguard = lib.mkIf config.my-wireguard.enable {
        allow_TCP = [ config.my-guacamole.listen_port ];
      };
    })
  ];
}
