{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  networking.hostName = "nixos-laptop";
  services.power-profiles-daemon.enable = true;
}}
