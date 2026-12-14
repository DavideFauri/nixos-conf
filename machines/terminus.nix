{ config, lib, ... }:

let
  internal-routes = config.my-routes.internalRouteTable;
  external-routes = config.my-routes.externalRouteTable;
  my-routes = config.my-routes.internalRoutes.${config.networking.hostName};
in

{

  imports = [
    ../nixosModules/wireguard.nix
    ../nixosModules/caddy.nix
    ../nixosModules/dyn_dns.nix
    ../nixosModules/guacamole.nix

  ];

  # ****** VPN - WIREGUARD ******
  my-wireguard = {
    enable = true;
    listen_port = my-routes.vpn or 51280;
    dynamic_domain = "vpn.fauri.eu";

    vpn_interface = "wg0";
    ext_interface = "wlp4s0";

    allow_TCP = [
      80
      443
      8080
    ];
    allow_UDP = [ 53 ];
  };

  # ****** REMOTE WEB ACCESS - GUACAMOLE ******
  my-guacamole = {
    enable = true;
    is_gateway = true;
    listen_port = my-routes.guac or 8228;
    dynamic_domain = "guac.fauri.eu";
  };

  # ****** REVERSE PROXY - CADDY ******
  sops.secrets."caddy/ACME-email" = { };
  sops.secrets."caddy/allowed-remote-IPs" = { };

  my-caddy = {
    enable = true;
    ACME_email = builtins.readFile config.sops.secrets."caddy/ACME-email".path;
    ACME_crypto = "rsa4096";
    internalRouteTable = internal-routes;
    externalRouteTable = external-routes;
    allowedRemoteIPs = lib.splitString "," (builtins.readFile config.sops.secrets."caddy/allowed-remote-IPs".path);
  };
}
