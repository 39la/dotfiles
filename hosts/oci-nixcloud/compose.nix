{ pkgs, ... }:
let
  composeRuntime = pkgs.writeShellScriptBin "compose-runtime" (
    builtins.readFile ./compose-runtime.sh
  );
in
{
  environment = {
    etc."compose/tools/busybox".source = "${pkgs.pkgsStatic.busybox}/bin/busybox";
    systemPackages = [
      pkgs.docker-client
      pkgs.jq
      # compose-runtime が Vault secret を instance principal で引くために使う
      pkgs.oci-cli
      pkgs.rage
      pkgs.sqlite
      composeRuntime
    ];
  };

  systemd.tmpfiles.rules = [
    "d /data/compose 0755 root root -"
    "d /data/compose/releases 0755 root root -"
    "d /data/compose/current 0755 root root -"
  ];

  # Compose bundleのTailnet公開だけをruntime上で再適用する固定unit。
  # service一覧やendpointはNix評価時に読み込まない。
  systemd.services.compose-tailnet = {
    description = "Configure Compose Tailnet Services";
    after = [
      "tailscaled.service"
      "docker.service"
    ];
    requires = [ "tailscaled.service" ];
    wantedBy = [ "multi-user.target" ];
    path = with pkgs; [
      bash
      coreutils
      docker-client
      findutils
      gnugrep
      gnused
      jq
      rage
      systemd
      tailscale
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "5min";
      ExecStart = "${composeRuntime}/bin/compose-runtime tailnet";
    };
  };
}
