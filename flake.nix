{
  description = "Shared nix-darwin + Home Manager base for personal and work Macs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nix-darwin, home-manager, ... }: {
    darwinModules.default = ./modules/system.nix;
    homeModules.default = ./modules/home.nix;

    # Build a Mac from the shared base plus machine-specific modules.
    #   base.lib.mkMac {
    #     user = "dch";
    #     darwinModules = [ ./system.nix ];
    #     homeModules = [ ./home.nix ];
    #   }
    lib.mkMac = { user, darwinModules ? [ ], homeModules ? [ ] }:
      nix-darwin.lib.darwinSystem {
        specialArgs = { inherit user; };
        modules = [
          self.darwinModules.default
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "before-hm";
            home-manager.users.${user}.imports =
              [ self.homeModules.default ] ++ homeModules;
          }
        ] ++ darwinModules;
      };
  };
}
