{ pkgs, config, inputs, ... }:

{
  nix.settings.experimental-features = [
    "flakes"
    "nix-command"
  ];
  nixpkgs.config.allowUnfree = true;

  # ****** DEFAULT PACKAGES ******
  environment.systemPackages = with pkgs; [
    home-manager
    git
    #sops # secrets management

    htop
    nethogs
    tree
    curl
    tmux

    cachix #to avoid recompiling program, ex. smos, intray, etc. https://docs.smos.online/installation/nixos
  ];

  programs = {
    fish.enable = true;
  };

  # ****** NIXOS MODULES ******
  imports = [
    inputs.sops-nix.nixosModules.sops
    inputs.home-manager.nixosModules.home-manager
  ];

  # ****** CACHIX CONFIGURATION ******
  nix.settings.substituters = [
    "https://smos.cachix.org"
  ];
  nix.settings.trusted-public-keys = [
    "smos.cachix.org-1:YOs/tLEliRoyhx7PnNw36cw2Zvbw5R0ASZaUlpUv+yM="
  ];

  # ****** SECRETS ******
  sops = {
    defaultSopsFile = ../secrets/secrets.yaml;
    validateSopsFiles = false;
    age = {
      sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ]; # auto import the hosts ssh key
      #keyFile = "/private/sops/age/keys.txt"; # my private age key
      #generateKey = true; # generate the above file if missing
    };
  };

  # ****** USERS ******
  sops.secrets."users/davide/pass" = { neededForUsers = true; }; # https://github.com/mic92/sops-nix#setting-a-users-password
  sops.secrets."users/davide/public-key" = { neededForUsers = true; };

  users = {
    mutableUsers = false; # disallow creation of new users via nixos-rebuild switch, only allow via flake.nix

    users.davide = {
      isNormalUser = true;
      homeMode = "0701"; # I need the execute bit on the home folder so it's traversable by services
      description = "Davide";
      hashedPasswordFile = config.sops.secrets."users/davide/pass".path;
      openssh.authorizedKeys.keyFiles = [ config.sops.secrets."users/davide/public-key".path ];
      shell = pkgs.fish;
      extraGroups = [
        "networkmanager" # can configure the network
        "wheel" # can use sudo to perform root tasks
      ];
    };
  };

  nix.settings.trusted-users = [
    "root"
    "davide"
  ];

  # ****** SSH ACCESS ******
  services.openssh = {
    enable = true;
    authorizedKeysInHomedir = false; #if false, disable usage of $HOME/.shh/authorized_keys file. Only rely on users.users.<name>.openssh.authorizedKeys.keys
    settings = {
      PermitRootLogin = "no"; # root can login only via interactive keyboard
    };
  };

  # ****** AUTO MAINTENANCE ******

  system.autoUpgrade = {
    enable = true;
    persistent = true;
    dates = "weekly";
    operation = "switch";
    allowReboot = false;

    flake = inputs.self.outPath;

    flags = [
      "--impure"
      #      "--recreate-lock-file" # Deprecated, but maybe they introduce it again https://discourse.nixos.org/t/best-practices-for-auto-upgrades-of-flake-enabled-nixos-systems/31255/18
    ];
  };

  nix.settings.auto-optimise-store = true;

  # I believe that this only cleans up SYSTEM packages. For Home-manager packages, another one is required
  # For example, I need to run BOTH "sudo nix-collect-garbage -d" and "nix-collect-garbage -d"
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # ****** LOCALE SETTINGS ******

  time.timeZone = "Europe/Rome";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "it_IT.UTF-8";
      LC_IDENTIFICATION = "it_IT.UTF-8";
      LC_MEASUREMENT = "it_IT.UTF-8";
      LC_MONETARY = "it_IT.UTF-8";
      LC_NAME = "it_IT.UTF-8";
      LC_NUMERIC = "it_IT.UTF-8";
      LC_PAPER = "it_IT.UTF-8";
      LC_TELEPHONE = "it_IT.UTF-8";
      LC_TIME = "it_IT.UTF-8";
    };
  };

}
