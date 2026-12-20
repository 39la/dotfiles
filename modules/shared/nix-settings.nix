{
  lib,
  ...
}:
let
  env = import ../../lib/env.nix;
in
{
  nix.settings = {
    builders-use-substitutes = true;
    auto-optimise-store = false;

    substituters = lib.mkForce [
      "https://cache.nixos.org"
      "https://devenv.cachix.org"
      "https://nix-community.cachix.org"
      "https://${env "DOTFILES_CACHIX_CACHE" "example"}.cachix.org"
    ];
    trusted-public-keys = lib.mkForce [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      (env "DOTFILES_CACHIX_PUBLIC_KEY" "example.cachix.org-1:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=")
    ];
  };
}
