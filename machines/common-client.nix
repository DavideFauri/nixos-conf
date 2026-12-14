{ pkgs, config, inputs, ... }:

{

  # ****** DEFAULT PACKAGES ******
  environment.systemPackages = with pkgs; [
    home-manager
    git
    #sops # secrets management

  ];

  # ****** NIXOS MODULES ******
  imports = [
    inputs.sops-nix.nixosModules.sops
    inputs.home-manager.nixosModules.home-manager
  ];

  # ****** USERS ******
  sops.secrets."users/davide/pass" = { neededForUsers = true; }; # https://github.com/mic92/sops-nix#setting-a-users-password
  sops.secrets."users/davide/public-key" = { neededForUsers = true; };

  users.users = {

    davide = {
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
    "davide"
  ];

  services.openssh.settings.AllowUsers = [
    "davide"
  ];

  # ****** PRINTING ******

  services.printing = {
    enable = true;
    drivers = with pkgs; [
      cups-filters
      cups-browsed
      gutenprint
    ];
  };

  # autodiscovery of printers, uses port 5353
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

}
