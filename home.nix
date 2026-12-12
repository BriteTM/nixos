{ config, pkgs, inputs, ... }:

{
  home.username = "brite";
  home.homeDirectory = "/home/brite";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  xdg.configFile = {
    "hypr".source = ./dotfiles/hypr;
    "waybar".source = ./dotfiles/waybar;
    "swaync".source = ./dotfiles/swaync;
    "rofi".source = ./dotfiles/rofi;
    "ghostty".source = ./dotfiles/ghostty;
    "gtk-3.0".source = ./dotfiles/gtk-3.0;
    "fontconfig".source = ./dotfiles/fontconfig;
    "btop".source = ./dotfiles/btop;
    "mpv".source = ./dotfiles/mpv;
    "ncspot".source = ./dotfiles/ncspot;
    "nvim".source = ./dotfiles/nvim;
    "doom".source = ./dotfiles/doom;
    "mimeapps.list".source = ./dotfiles/mimeapps.list;
  };
}
