{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:
let
  env = import ../../lib/env.nix;
in
{
  age.secrets.cachix-token = secrets.mkSecret {
    name = "cachix-token";
    owner = "root";
    mode = "400";
  };

  systemd.services.cachix-watch-store = {
    description = "Cachix Store Watcher";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      LoadCredential = "cachix-token:${config.age.secrets.cachix-token.path}";
      ExecStart = pkgs.writeShellScript "cachix-watch-store" ''
        export CACHIX_AUTH_TOKEN="$(< "$CREDENTIALS_DIRECTORY/cachix-token")"
        exec ${lib.getExe pkgs.cachix} watch-store ${env "DOTFILES_CACHIX_CACHE" "example"}
      '';
      Restart = "always";
      RestartSec = "10s";
    };
  };
}
