{ config, pkgs, inputs, ... }:

{
  imports = [./hardware-configuration.nix];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  powerManagement.cpuFreqGovernor = "performance";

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

  # Mesa RADV / radeonsi hardware acceleration
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # steam
  programs.steam = {
    enable = true;
	extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

services.udev.extraRules = ''
  SUBSYSTEM=="drm", KERNEL=="card*", ATTR{device/power_dpm_force_performance_level}="high"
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

  environment.systemPackages = with pkgs; [
    # System utils
    ghostty
	btop
    waybar
    rofi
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
    discord
	localsend
	prismlauncher
    neovim
	ffmpeg
	beeper
	spotify
	zathura
	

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

	# emacs
	emacs-pgtk
	ripgrep
	fd
	cmake
	gnumake
	libtool
	gcc
    gdb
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


  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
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

  # Configure keymap in X11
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
  ];
};

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."brite" = {
    isNormalUser = true;
    description = "Trevor Andal";
    extraGroups = [ "networkmanager" "wheel" "gamemode" "dialout"];
    packages = with pkgs; [];
  };

  services.getty.autologinUser = "brite";

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  # environment.systemPackages = with pkgs; [
  #   vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
  #   wget
  # ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

  nix.settings.experimental-features = ["nix-command" "flakes"];
}
