{
  lib,
  inputs,
  globalVars,
}:
let
  overlays = import ./overlays.nix { inherit inputs; };
  sharedModules = [
    ../modules/shared/nix-settings.nix
    ../modules/shared/lix.nix
  ];

  mkHost =
    build: platformModules: _name: def:
    let
      hostVars = import (def.hostPath + "/vars.nix");
      user = hostVars.username;
      specialArgs = { inherit inputs hostVars globalVars; };
    in
    build {
      inherit (def) system;
      inherit specialArgs;
      modules =
        sharedModules
        ++ platformModules
        ++ [
          (def.hostPath + "/default.nix")
          (
            { config, ... }:
            let
              homeDir = config.users.users.${user}.home;
              repoRoot = "${homeDir}/${globalVars.checkoutDirName}";
            in
            {
              nixpkgs = {
                inherit overlays;
                config.allowUnfree = true;
              };
              _module.args = {
                inherit repoRoot;
                secrets = import ./secrets.nix {
                  root = inputs.self;
                  username = user;
                  inherit homeDir;
                };
              };
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                extraSpecialArgs = specialArgs // {
                  inherit repoRoot;
                };
                sharedModules = [ inputs.stylix.homeModules.stylix ];
                users.${user} = {
                  imports = def.homeImports;
                  home.stateVersion = globalVars.stateVersions.home;
                  programs.home-manager.enable = true;
                };
              };
            }
          )
        ];
    };
in
{
  mkHosts = definitions: {
    darwinConfigurations = lib.mapAttrs (mkHost inputs.nix-darwin.lib.darwinSystem [
      inputs.home-manager.darwinModules.home-manager
      inputs.stylix.darwinModules.stylix
      inputs.ragenix.darwinModules.default
      inputs.nix-index-database.darwinModules.nix-index
    ]) definitions.darwin;
    nixosConfigurations = lib.mapAttrs (mkHost inputs.nixpkgs.lib.nixosSystem [
      inputs.home-manager.nixosModules.home-manager
      inputs.stylix.nixosModules.stylix
      inputs.ragenix.nixosModules.default
      inputs.disko.nixosModules.disko
      inputs.nix-index-database.nixosModules.nix-index
      inputs.impermanence.nixosModules.impermanence
    ]) definitions.nixos;
  };
}
