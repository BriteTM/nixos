{
  description = "NixOS system configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    luciole.url = "github:noctalia-dev/luciole";
    home-manager = {
        url = "github:nix-community/home-manager/release-26.11";
        inputs.nixpkgs.follows = "nixpkgs";
    };
  };

outputs = { self, nixpkgs, home-manager, ... }@inputs:
let
  mkHost = hostModule: nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };
    modules = [
      ./modules/common.nix
      hostModule
      home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit inputs; };
        home-manager.users.brite = import ./home.nix;
      }
    ];
  };
    in {
    nixosConfigurations = {
        desktop = mkHost ./hosts/desktop/default.nix;
        laptop = mkHost ./hosts/laptop/default.nix;
        };
    };
}
