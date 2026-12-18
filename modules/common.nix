{ config, lib, pkgs, inputs, ... }:

{
  # Hardware acceleration (AMD & Intel)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # Audio Settings
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Bluetooth Enable
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
      };
    };
  };
  services.blueman.enable = true;

  # Login manager
  services.displayManager.regreet.enable = true;

  # Steam
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  # Embedded development udev rules (ESP32 & probe-rs)
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTR{idVendor}=="303a", ATTR{idProduct}=="1001", MODE="0660", GROUP="dialout"
  '';
  services.udev.packages = [ pkgs.probe-rs-tools ];

  # Hyprland & tools
  programs.hyprland.enable = true;
  programs.gamemode.enable = true;
  programs.firefox.enable = true;
  services.gvfs.enable = true;
  services.tailscale.enable = true;
  networking.firewall.trustedInterfaces = [ "tailscale0" ];
  programs.hyprlock.enable = true;
  services.hypridle.enable = true;
  security.pam.services.hyprlock = {};
  programs.direnv.enable = true;
  programs.direnv.nix-direnv.enable = true;
  services.flatpak.enable = true;
  hardware.xpadneo.enable = true;
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-hyprland ];
  };

  environment.systemPackages = with pkgs; [
    # System utils
    ghostty
    btop
    waybar
    rofi
    mutagen
    libqalculate
    awww
    swaynotificationcenter
    libnotify
    git
    mpv
    tree-sitter
    mesa-demos
    gcc
    unzip
    iwgtk
    kooha
    psmisc
    v4l-utils
    usbutils
    brotli
    rpiboot
    hyprcursor
    hyprshutdown
    (stdenvNoCC.mkDerivation {
      pname = "material-bibata-cursor";
      version = "1.5.0";
      src = fetchurl {
        url = "https://github.com/SakibShahariar/material-bibata-cursor/releases/download/v1.5.0/bibata-material-dark-v1.5.0.tar.gz";
        hash = "sha256-igz93WB4fGWgeM5JS1cIwdaPPldhGP3gcBlJ7bQMugQ=";
      };
      sourceRoot = ".";
      installPhase = ''
        mkdir -p $out/share/icons
        find . -name "index.theme" -exec dirname {} \; | xargs -I {} cp -r {} $out/share/icons/
      '';
    })

    # Apps
    inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    luakit
    mgba
    discord
    flashgbx
    localsend
    prismlauncher
    neovim
    ffmpeg
    beeper
    spotify
    zathura
    (tetrio-desktop.override {
        withTetrioPlus = true;
    })


    # Languages
    lua-language-server
    clang-tools
    python3
    tinymist
    typst

    # System Controls
    pkgs.greetd
    pavucontrol
    playerctl
    hyprshot
    brightnessctl

    # Emacs
    emacs-pgtk
    ripgrep
    fd
    cmake
    gnumake
    libtool
    gcc
    gdb

    # nix-search
    (pkgs.writeShellApplication {
      name = "ns";
      runtimeInputs = with pkgs; [
        fzf
        nix-search-tv
      ];
      text = ''
        nix-search-tv print | fzf \
          --layout=reverse \
          --border=rounded \
          --preview='nix-search-tv preview {}' \
          --preview-window='right:55%:wrap:border-left' \
          --color='bg+:#313244,fg+:#cdd6f4,hl:#f38ba8,hl+:#f38ba8,pointer:#f5e0dc,marker:#a6e3a1,prompt:#89b4fa,border:#585b70' \
          --bind='ctrl-y:execute-silent(echo -n {1} | wl-copy)+abort'
      '';
    })
  ];


  services.syncthing = {
    enable = true;
    openDefaultPorts = true;
    user = "brite";
    group = "users";
    dataDir = "/home/brite";
    configDir = "/home/brite/.local/state/syncthing";
  };

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
  ];

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  systemd.oomd.enable = true;
  services.gnome.gnome-keyring.enable = true;
  networking.networkmanager.enable = true;

  time.timeZone = "America/New_York";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      curl
      fontconfig
      freetype
      glib
      gtk3
      libGL
      libxkbcommon
      vulkan-loader
      wayland
      alsa-lib
      libpulseaudio
      icu
      pipewire
      nss
      nspr
      dbus
      expat
      libX11
      libXcursor
      libXi
      libXrandr
      libxcb
      libICE
      libSM
      libXext
    ];
  };

  users.users."brite" = {
    isNormalUser = true;
    description = "Trevor Andal";
    extraGroups = [ "networkmanager" "wheel" "gamemode" "dialout" ];
    packages = with pkgs; [];
  };

  services.getty.autologinUser = "brite";

  nixpkgs.config.allowUnfree = true;
  system.stateVersion = "26.05";
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
