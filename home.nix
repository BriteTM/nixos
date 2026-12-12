{ config, pkgs, inputs, ... }:

{
  home.username = "brite";
  home.homeDirectory = "/home/brite";
  home.stateVersion = "26.11";

  # Let Home Manager manage itself
  programs.home-manager.enable = true;

  xdg.configFile."hypr".source = ./dotfiles/hypr/;

  # User-level packages (optional; or keep packages in configuration.nix)
  home.packages = with pkgs; [
  ];

  # Example: declaratively manage dotfiles or configs
  # xdg.configFile."ghostty/config".source = ./dotfiles/ghostty/config;
  # wayland.windowManager.hyprland.enable = true;
}
