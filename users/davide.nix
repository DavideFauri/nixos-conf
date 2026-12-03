{ pkgs, ... }:

let
  username = "davide";
  homeDir = "/home/${username}";
in
{
  home.username = username;
  home.homeDirectory = homeDir;
  home.stateVersion = "24.05"; # You should not change this value, even if you update Home Manager.

  imports = [
    #    ../homeModules/python.nix
    #    ../homeModules/kitty.nix
    ../homeModules/fish.nix
    ../homeModules/starship.nix
    ../homeModules/comfy-krita.nix
    ../homeModules/smos.nix # smos client and intray too
  ];

  home.packages = with pkgs; [

    # Command line
    powertop
    ripgrep

    # Android stuff
    android-tools # Apparently I need to 'sudo (which adb) devices
    scrcpy
    better-adb-sync
    #waydroid
    #waydroid-helper

    # Apps
    keepass
    maestral # when using "maestral autostart", remember to edit the file at $HOME/.local/share/systemd/user and use the alias "/home/[USERNAME]/.nix-profile/bin/maestral"
    maestral-gui # dropbox client
    deluge
    # chromium
    zoom-us

    # Media - Video
    yt-dlp # download youtube
    catt # stream to chromecast
    stremio-linux-shell
    vlc
    obs-studio
    handbrake
    davinci-resolve

    # Media - Image
    gthumb
    # krita # moved to comfy-krita module

    # Media - Audio
    strawberry
    navidrome

    # Games
    dolphin-emu
    mame
    scummvm
    heroic
    vesktop
    #wiiuse
    #wiiload
    #wiimms-iso-tools

    # Reading and writing
    calibre
    obsidian
    tectonic
    hieroglyphic
    tex-fmt # LaTeX formatter
    pandoc
    libreoffice
    hunspell
    hunspellDicts.it_IT


    # AI stuff
    #    ollama

    # Development
    gh
    vscode
    #cargo
    #    julia
    #    unstable.haskellPackages.ghcup # does not work

    # Security
    #    maltego
    #    burpsuite
    wireshark
    #ghidra
    #ghidra-extensions.gnudisassembler
    #ghidra-extensions.ghidraninja-ghidra-scripts
    #ghidra-extensions.machinelearning
    aircrack-ng # cracking wifi and having fun
    kismet # GUI for aircrack-ng
    # ath9k-htc-blobless-firmware # drivers of external antenna - broken in 26.05

  ];

  programs = {
    autojump.enable = true;
    smos.workflowDir = "${homeDir}/Dropbox/Workflow";
  };

  my-comfy = {
    enable = false;
    extensions = true;
    krita = false;
    comfy-path = "${homeDir}/Apps/comfyUI";
  };

  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';
  };

  home.sessionVariables = {
    EDITOR = "nano";
  };

}
