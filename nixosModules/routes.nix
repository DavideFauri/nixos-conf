{ lib, ... }:

let
  # Single source of truth for all routing configuration.
  # Structure: hostname -> service -> port
  internalRoutes = {
    framework = { };
    terminus = {
      guac = 8228;
    };
    figaro = {
      actual = 5006;
      smos = 8403;
    };
    aurora = {
      immich = 22083;
      books = 8086;
    };
  };

  externalRoutes = {
    framework = { };
    terminus = {
      guac = internalRoutes.terminus.guac;
    };
    figaro = { };
    aurora = { };
  };

  internalTLD = "lan";
  externalTLD = "fauri.eu";

  hostAddresses = {
    framework = "127.0.0.1";
    terminus = "127.0.0.1";
    figaro = "127.0.0.1";
    aurora = "127.0.0.1";
  };

  # Build a flat routing table: { "service.tld" = "host:port"; ... }
  makeTable = routes: tld:
    builtins.foldl'
      (acc: host:
        let
          services = routes.${host} or { };
          addr = hostAddresses.${host} or "127.0.0.1";
        in
        acc // lib.mapAttrs'
          (sub: port: {
            name = "${sub}.${tld}";
            value = "${addr}:${toString port}";
          })
          services
      )
      { }
      (builtins.attrNames routes);

  internalRouteTable = makeTable internalRoutes internalTLD;
  externalRouteTable = makeTable externalRoutes externalTLD;
in
{

  options.my-routes = with lib.types; {
    internalRouteTable = lib.mkOption {
      type = attrsOf str;
      default = internalRouteTable;
      description = "Internal routing table: service.internalTLD -> host:port";
    };

    externalRouteTable = lib.mkOption {
      type = attrsOf str;
      default = externalRouteTable;
      description = "External routing table: service.externalTLD -> host:port";
    };

    internalRoutes = lib.mkOption {
      type = attrsOf (attrsOf int);
      default = internalRoutes;
      description = "Internal route data: hostname -> service -> port";
    };

    externalRoutes = lib.mkOption {
      type = attrsOf (attrsOf int);
      default = externalRoutes;
      description = "External route data: hostname -> service -> port";
    };
  };

  config.my-routes = {
    inherit internalRouteTable externalRouteTable internalRoutes externalRoutes;
  };
}
