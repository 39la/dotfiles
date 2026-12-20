{
  config,
  pkgs,
  repoRoot,
  ...
}:
{
  home.packages = [ pkgs.paseo ];

  # PaseoのACP providerから、稼働中のHermesコンテナへstdioを中継する。
  home.file.".local/bin/hermes-container" = {
    executable = true;
    text = ''
      #!/bin/sh
      exec /run/wrappers/bin/sudo /run/current-system/sw/bin/docker exec -i \
        -e HOME=/opt/data \
        -e HERMES_HOME=/opt/data/.hermes \
        -e HERMES_WRITE_SAFE_ROOT=/opt/data:/data/workspaces:${repoRoot} \
        -w /data/workspaces \
        hermes hermes "$@"
    '';
  };

  systemd.user.services.paseo = {
    Unit.Description = "Paseo daemon";
    Service = {
      ExecStart = "${pkgs.paseo}/bin/paseo daemon run";
      Restart = "always";
      RestartSec = 5;
      Environment = [
        "HOME=${config.home.homeDirectory}"
        "PASEO_HOME=${config.home.homeDirectory}/.paseo"
        "PATH=${config.home.profileDirectory}/bin:/run/wrappers/bin:/run/current-system/sw/bin"
      ];
    };
    Install.WantedBy = [ "default.target" ];
  };
}
