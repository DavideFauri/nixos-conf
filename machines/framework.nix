{ pkgs, inputs, system, ... }:

{
  networking.hostName = "framework";

  imports = [
    # Include the results of the hardware scan.
    <nixos-hardware/framework/16-inch/7040-amd>
    ./framework-hardware-configuration.nix

  ];

  hardware.inputmodule.enable = true;

  environment.systemPackages = with pkgs; [
    kitty # default terminal for hyperland, that's why I'm installing it here and not in home manager
    gnomeExtensions.tray-icons-reloaded
    #    waybar # for wayland

    nixd # language server for nix
    nixpkgs-fmt
    #    nixfmt-rfc-style # formatter for nix

    nvtopPackages.amd
    inputmodule-control # LED framework lights
    framework-tool
    framework-tool-tui
  ];
  nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ]; # needed for nixd when using flakes

  programs = {
    #    hyprland.enable = true;
    #    hyprland.xwayland.enable = true;
    firefox.enable = true;
    steam.enable = true;
  };

  # Bootloader
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10; # used to prevent boot partition running out of space
    };
    efi.canTouchEfiVariables = true;
  };


  # Desktop managers
  services.xserver.enable = true; # X11 windowing system
  services.desktopManager.gnome.enable = true; # GNOME desktop manager
  services.displayManager.gdm.enable = true; # GNOME display manager

  #  services.displayManager.gdm.wayland = true; # allow GNOME to run on Wayland instead of Xserver

  # Auto login for my user
  services.displayManager.autoLogin = {
    enable = false; #true;  disabled so that I can unlock the keyring at each boot, I use fingerprint unlock anyway
    user = "davide";
  };

  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.ssdm.enableGnomeKeyring = true;

  # ------------
  # for Davinci Resolve, see:
  # https://nixos.wiki/wiki/DaVinci_Resolve
  # https://nixos.wiki/wiki/AMD_GPU

  boot.initrd.kernelModules = [ "amdgpu" ];

  services.xserver.videoDrivers = [ "amdgpu" ];

  systemd.tmpfiles.rules = [
    "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.rocmPackages.clr}"
  ];

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd
      #      rocmPackages.clr
      #      rocmPackages.rocminfo
      #      rocmPackages.rocm-runtime
    ];
  };

  # ****** QT APPS DARK THEME ******
  qt.enable = true;
  qt.platformTheme = "qt5ct";
  qt.style = "kvantum";

  # -----------

  # hint to Electron apps so that they prefer using Wayland:
  #  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # ****** SERVICES ******

  # Fix (maybe? dunno) screen brightness control on Framework
  hardware.acpilight.enable = true;

  # Enable fingerprint auth
  services.fprintd.enable = true;

  # Bluetooth
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;


  # Enable tunables to optimize battery life
  services.tlp.enable = true;
  services.power-profiles-daemon.enable = false; # because TLP conflicts, it must be turned off explicitly

  # ****** LOCALE PREFERENCES ******

  services.xserver = {
    xkb = {
      # Configure keymap in X11
      layout = "it";
      variant = "winkeys";
    };
  };

  console.keyMap = "it2"; # Configure console keymap

  # ****** SOUND PREFERENCES ******

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

  };

  # ****** END ******

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?

}
