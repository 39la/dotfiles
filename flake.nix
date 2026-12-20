{
  description = "Unified Darwin and NixOS dotfiles configuration (anonymized example)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    asahi.url = "github:nix-community/nixos-apple-silicon";
    asahi.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    fairydust = {
      url = "github:AsahiLinux/linux/fairydust";
      flake = false;
    };

    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sekaipop = {
      url = "github:Blapples/SekaiPop";
      flake = false;
    };

    nixcord.url = "github:4evy/nixcord";
    nixcord.inputs.nixpkgs.follows = "nixpkgs";

    spicetify-nix.url = "github:Gerg-L/spicetify-nix";
    spicetify-nix.inputs.nixpkgs.follows = "nixpkgs";

    stylix.url = "github:danth/stylix";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    ragenix.url = "github:yaxitech/ragenix";
    ragenix.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-compat.follows = "flake-parts/nixpkgs-lib";
    };

    # deploy-rsの既存lock graphが参照する共有flake-utils入力を明示する。
    flake-utils.url = "github:numtide/flake-utils";

    impermanence.url = "github:nix-community/impermanence";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    devenv.url = "github:cachix/devenv";
    devenv.inputs.nixpkgs.follows = "nixpkgs";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";

    nix-health.url = "github:juspay/nix-health";
    nix-health.inputs.nixpkgs.follows = "nixpkgs";

    crane.url = "github:ipetkov/crane";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      flake-parts,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      perSystem =
        {
          config,
          pkgs,
          system,
          ...
        }:
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = import ./lib/overlays.nix { inherit inputs; };
            config.allowUnfree = true;
          };

          packages = {
            deploy-rs = inputs.deploy-rs.packages.${system}.default;
          }
          // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
            inherit (pkgs) mozc;
          }
          // pkgs.lib.optionalAttrs (pkgs.stdenv.hostPlatform.isDarwin && pkgs ? bazel_9) {
            inherit (pkgs) mozkey;
          };

          # flake出力の評価anchor。
          checks.evaluation-anchor = pkgs.runCommand "dotfiles-evaluation-anchor" { } ''
            touch $out
          '';

          devShells.default = config.devShells.devenv;
          devShells.devenv = inputs.devenv.lib.mkShell {
            inherit inputs pkgs;
            modules = [ ./devenv.nix ];
          };
        };

      flake =
        let
          globalVars = {
            # repoRoot の正準名 (単一定義)。実配置先は自由で、bootstrap が
            # $HOME/<この名前> -> 実配置先 の symlink で吸収する (純粋評価では
            # checkout の絶対パスを知ることができないため)。
            checkoutDirName = "dotfiles";
            stateVersions = {
              home = "26.11";
              nixos = "26.11";
              darwin = 7;
            };
          };

          hostLib = import ./lib/hosts.nix {
            inherit (nixpkgs) lib;
            inherit inputs globalVars;
          };

          hostDefinitions = {
            darwin = {
              macbook = {
                system = "aarch64-darwin";
                hostPath = ./hosts/macbook;
                homeImports = [
                  ./hosts/macbook/home.nix
                ];
              };
            };

            nixos = {
              funami = {
                system = "aarch64-linux";
                hostPath = ./hosts/funami;
                homeImports = [
                  ./hosts/funami/home.nix
                ];
              };
              oci-nixcloud = {
                system = "aarch64-linux";
                hostPath = ./hosts/oci-nixcloud;
                homeImports = [
                  ./hosts/oci-nixcloud/home.nix
                ];
              };
            };
          };

          hostOutputs = hostLib.mkHosts hostDefinitions;
        in
        hostOutputs
        // {
          deploy.nodes = nixpkgs.lib.mapAttrs (
            name: cfg:
            let
              def = hostDefinitions.nixos.${name};
              hostVars = import (def.hostPath + "/vars.nix");
              deployHost = hostVars.deployHost or cfg.config.networking.hostName;
            in
            {
              hostname = deployHost;
              profiles.system = {
                user = "root";
                path = inputs.deploy-rs.lib.${cfg.pkgs.system}.activate.nixos cfg;
              };
            }
          ) hostOutputs.nixosConfigurations;

        };
    };
}
