{
  description = "Meismeric's NixOS Flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # Pinned Packet Tracer input
    nixpkgs-pt.url = "github:nixos/nixpkgs?rev=02e08985a27c65ffd33d434eeb2e660a2e4dc84d";

    # nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    zen-browser.url = "github:youwen5/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs";

    freesmlauncher.url = "github:FreesmTeam/FreesmLauncher/develop";
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    umbriel.url = "github:noctalia-dev/umbriel/cachix";
    luciole.url = "github:noctalia-dev/luciole/cachix";
    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter/cachix";

   # noctalia = {
   # url = "github:noctalia-dev/noctalia";
   # inputs.nixpkgs.follows = "nixpkgs"; 
   # };
   };

  outputs = { self, nixpkgs, home-manager, zen-browser, freesmlauncher, ... }@inputs: 
  let
    system = "x86_64-linux";
  in {
    nixosConfigurations."mythix" = nixpkgs.lib.nixosSystem {
      inherit system;
      
      # Passes flake inputs into configuration.nix
      specialArgs = { inherit inputs; };
      
      modules = [
        inputs.nix-flatpak.nixosModules.nix-flatpak
        ./configuration.nix

        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "backup";
          home-manager.extraSpecialArgs = { inherit inputs; };
          home-manager.users.meismeric = import ./home.nix;
        }
      ];
    };
  };
}