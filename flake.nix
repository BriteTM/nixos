{
  description = "NixOS system configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
	luciole.url = "github:noctalia-dev/luciole";
  };

  outputs = { self, nixpkgs, luciole, ... }@inputs: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
	  specialArgs = { inherit inputs; };
      modules = [
        ./configuration.nix
      ];
    };
  };
}
