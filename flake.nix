{
  description = "Minimal NixOS developer workstation: Hyprland, Zed, Firefox, Ghostty, Claude Desktop and Codex";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Prebuilt index of every file in nixpkgs: tells you which package provides
    # a missing command, and runs it without installing (`, cowsay`).
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      system = "x86_64-linux";
      # The VM's package set carries this repository's nixpkgs config (unfree allowlist).
      pkgs = inputs.self.nixosConfigurations.vm.pkgs;
    in
    {
      nixosConfigurations = {
        # Virtual machine used for CI, tests and trying the desktop (`make vm`).
        vm = inputs.nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./hosts/vm ];
        };

        elitebook = inputs.nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./hosts/elitebook ];
        };

        # Laptops are registered here; see README.md "Add a laptop".
      };

      packages.${system}.claude-desktop = pkgs.callPackage ./pkgs/claude-desktop/package.nix { };

      checks.${system} = {
        vm-toplevel = inputs.self.nixosConfigurations.vm.config.system.build.toplevel;
        vm-test = import ./tests/vm.nix { inherit inputs pkgs; };
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
