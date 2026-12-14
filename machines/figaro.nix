{ inputs, system, config, ... }:

let
  my-routes = config.my-routes.internalRoutes.${config.networking.hostName};
in

{
  imports = [
    ../nixosModules/actual.nix
    ../nixosModules/smos.nix
    ../nixosModules/guacamole.nix

  ];

  # ****** CACHIX CONFIGURATION FOR FASTER BUILDS******
  nix.settings.substituters = [
    "https://smos.cachix.org"
  ];
  nix.settings.trusted-public-keys = [
    "smos.cachix.org-1:YOs/tLEliRoyhx7PnNw36cw2Zvbw5R0ASZaUlpUv+yM="
  ];

  # ****** HOME FINANCES - ACTUAL ******
  my-actual = {
    enable = true;
    listen_port = my-routes.actual or 5006;
    use_https = true;

    #    dataDir = "/var/lib/actual";
    dataDir = "/home/Davide/Downloads/privateactual"; # DEBUG DEBUG DEBUG
  };

  # ****** GETTING THINGS DONE - SMOS+INTRAY ******
  my-smos-server = {
    enable = false;
    api_port = my-routes.smos-api or 8402;
    web_port = my-routes.smos or 8403;
    dynamic_domain = "smos.fauri.eu";
  };

  my-guacamole = {
    enable = true;
    runAtLogin = [
      "if [[ $- =~ i ]] && [[ -z \"$TMUX\" ]] && [[ -n \"$SSH_TTY\" ]]; then"
      "tmux attach-session -t smboard || tmux new-session -s smboard \\; send-keys 'while true; do clear; smos-query work; sleep 15s; done' Enter \\; split-window -v \\; send-keys 'smos' Enter \\; split-window -h \\; send-keys 'while true; do intray review; clear; sleep 30; done' Enter \\; split-window -v \\;"
      "fi"
    ];
  };

  # import smos home module for guacamole user
  home-manager.extraSpecialArgs = {
    intray = inputs.intray.packages.${system}.default;
    smos = inputs.smos.homeManagerModules.${system}.default;
  };
  home-manager.users.guacamole = {
    imports = [ ../homeModules/smos.nix ];
    programs.smos.workflowDir = "/home/guacamole/.smos";
  };


}
