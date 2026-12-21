{ config, pkgs, inputs, ... }:

{
  home.username = "brite";
  home.homeDirectory = "/home/brite";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  xdg.configFile = {
    "hypr".source = ./dotfiles/hypr;
    "waybar".source = ./dotfiles/waybar;
    "swaync".source = ./dotfiles/swaync;
    "rofi".source = ./dotfiles/rofi;
    "ghostty".source = ./dotfiles/ghostty;
    "gtk-3.0".source = ./dotfiles/gtk-3.0;
    "nvim".source = ./dotfiles/nvim;
    # "doom".source = ./dotfiles/doom;
    # "emacs-def".source = ./dotfiles/emacs-def;
    "mimeapps.list".source = ./dotfiles/mimeapps.list;
  };

  home.file."Sounds/crystal.ogg".source = ./sounds/crystal.ogg;
  home.file."Sounds/verizon-alert.ogg".source = ./sounds/verizon-alert.ogg;

  programs.bash.enable = true;
  home.sessionPath = [
    "$HOME/.config/emacs/bin/"
  ];
  home.shellAliases = {
    vim = "nvim";
    nrs = "sudo nixos-rebuild switch";
  };

  home.sessionVariables = {
  XDG_DATA_DIRS = "$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:$XDG_DATA_DIRS";
};

  programs.ssh = {
  enable = true;
  matchBlocks."chasm" = {
    hostname = "100.102.33.65";
    user = "britessh";
    controlMaster = "auto";
    controlPath = "~/.ssh/cm-%r@%h:%p";
    controlPersist = "10m";
  };
};
}
