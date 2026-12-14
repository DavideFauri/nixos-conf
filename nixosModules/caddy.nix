{ lib, config, pkgs, ... }:

{
  options = {
    my-caddy = with lib.types; {
      enable = lib.mkEnableOption "Caddy reverse proxy";

      ACME_email = lib.mkOption {
        type = uniq str;
        description = "Email address used to register the ACME (Let's Encrypt) account";
      };

      ACME_crypto = lib.mkOption {
        default = "rsa4096";
        type = uniq str;
        description = "Cryptography algorithm used for ACME certificates";
      };

      internalRouteTable = lib.mkOption {
        default = { };
        type = attrsOf str;
        description = "Internal route table for reverse proxy: subdomain -> internal address";
      };

      externalRouteTable = lib.mkOption {
        default = { };
        type = attrsOf str;
        description = "External route table for reverse proxy: subdomain -> external address";
      };

      allowedRemoteIPs = lib.mkOption {
        default = [ ];
        type = listOf str;
        description = "List of allowed remote IP addresses";
      };
    };
  };

  config = lib.mkIf config.my-caddy.enable {

    services.caddy = {
      enable = true;
      email = config.my-caddy.ACME_email;
      openFirewall = true;
      virtualHosts = lib.mkMerge [

        # *** CONFIGURATION FOR INTERNAL ROUTES ***
        (lib.mapAttrs'
          (domain: target: lib.nameValuePair domain {
            extraConfig = ''
              tls internal 

              @allowed remote_ip private_ranges
              handle @allowed {
                reverse_proxy ${target}
              }
              respond 403 "Forbidden" 
            '';
          })
          config.my-caddy.internalRouteTable)

        # *** CONFIGURATION FOR EXTERNAL ROUTES ***
        (lib.mapAttrs'
          (domain: target: lib.nameValuePair domain {
            extraConfig = ''
              tls force_automate

              @allowed remote_ip private_ranges ${lib.concatStringsSep " " config.my-caddy.allowedRemoteIPs}
              handle @allowed {
                reverse_proxy ${target}
              }
              respond 403 "Forbidden" 
            '';
          })
          config.my-caddy.externalRouteTable)
      ];

      # Add plugins support, see https://github.com/NixOS/nixpkgs/pull/358586
      package = pkgs.caddy.withPlugins {
        plugins = [
          "github.com/mholt/caddy-ratelimit@v0.1.0"
        ];
        hash = "sha256-Vup9N2cWtd3pznLRdFpzOnwHZ8QvbyKRfYl7t2b8EnM=";
      };
    };
  };
}
