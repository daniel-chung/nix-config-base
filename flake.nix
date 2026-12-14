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
    # `name` must match the darwinConfigurations attribute; the `rebuild` alias uses it.
    lib.mkMac = { user, name, flakePath ? "~/.config/nix-config", darwinModules ? [ ], homeModules ? [ ] }:
      nix-darwin.lib.darwinSystem {
        specialArgs = { inherit user; };
        modules = [
          self.darwinModules.default
          home-manager.darwinModules.home-manager
          ({ lib, ... }: {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "before-hm";
            home-manager.users.${user} = {
              imports = [ self.homeModules.default ] ++ homeModules;
              programs.zsh.shellAliases.rebuild =
                lib.mkDefault "sudo darwin-rebuild switch --flake ${flakePath}#${name}";
            };
          })
        ] ++ darwinModules;
      };
  };
}
