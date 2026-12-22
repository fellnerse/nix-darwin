{
  description = "Example Darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # how to use stable and unstable at the same time
    # https://nixos.wiki/wiki/Flakes#Importing_packages_from_multiple_channels
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # only for fast-moving packages (claude-code) that land on master days before unstable
    nixpkgs-master.url = "github:nixos/nixpkgs/master";
    nix-darwin.url = "github:LnL7/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      ...
    }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      # Create consistent pkgs for each system with overlays and unfree packages
      mkPkgs =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [
            self.overlays.unstable-packages
          ];
        };

      pkgsFor = forAllSystems mkPkgs;
    in
    {
      # Build darwin flake using:
      # $ darwin-rebuild build --flake .#Sebastians-MacBook-Pro-2
      darwinConfigurations."Sebastians-MacBook-Pro-2" = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        # needed so we can pass self down to the other modules
        specialArgs = { inherit self inputs; };
        modules = [
          ./hosts/mbp/configuration.nix
        ];
      };

      # Standalone home-manager configuration entrypoint
      # Available through 'home-manager switch --flake .#sefe -b backup'
      homeConfigurations = {
        sefe = home-manager.lib.homeManagerConfiguration {
          # Using consistent pkgs with overlays and unfree packages enabled
          pkgs = pkgsFor.aarch64-darwin;
          extraSpecialArgs = { inherit self inputs; };
          modules = [ ./home-manager/home.nix ];
        };

        "private" = home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor.aarch64-darwin;
          extraSpecialArgs = { inherit self inputs; };
          modules = [ ./home-manager/home-private.nix ];
        };

        # Debian LXC (VMID 101, PVE) - see docs/infrastructure/herdr-server.md.
        # Key is "root" (not "herdr") to match `$USER` on the box, so
        # `home-manager switch --flake .#$USER` (mise's `user` task) resolves.
        # Apply with: nix run home-manager/release-26.05 -- switch --flake github:fellnerse/nix-darwin#root
        root = home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor.x86_64-linux;
          extraSpecialArgs = { inherit self inputs; };
          modules = [ ./home-manager/home-herdr.nix ];
        };
      };

      overlays = {
        # Makes unstable packages available as pkgs.unstable.package-name
        unstable-packages =
          final: prev:
          let
            system = final.stdenv.hostPlatform.system;
          in
          {
            unstable = import inputs.nixpkgs-unstable {
              inherit system;
              config.allowUnfree = true;
            };
            master = import inputs.nixpkgs-master {
              inherit system;
              config.allowUnfree = true;
            };
          };
      };

      # Use consistent pkgs instead of legacyPackages for formatter
      formatter = forAllSystems (system: pkgsFor.${system}.nixfmt-tree);

      devShells = forAllSystems (system: {
        default = pkgsFor.${system}.mkShell {
          packages = with pkgsFor.${system}; [
            git
            direnv
            pre-commit
          ]; # Example packages
          shellHook = "echo 'Welcome to your development shell!'";
        };
      });
    };
}
