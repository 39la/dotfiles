{
  config,
  inputs,
  lib,
  pkgs,
  repoRoot,
  ...
}:
let
  supportsSpicetify = lib.elem pkgs.stdenv.hostPlatform.system [
    "aarch64-darwin"
    "x86_64-linux"
  ];
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [ inputs.spicetify-nix.homeManagerModules.spicetify ];

  programs.spicetify = lib.mkIf supportsSpicetify {
    enable = true;
    experimentalFeatures = true;
    theme = spicePkgs.themes.default // {
      name = "marketplace";
    };
    enabledCustomApps = [
      {
        name = "marketplace";
        src = spicePkgs.apps.marketplace.src;
      }
    ];
  };

  xdg.configFile = lib.mkIf supportsSpicetify {
    "spicetify".source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/spicetify";
  };
}
