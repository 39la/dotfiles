{
  hostVars,
  lib,
  ...
}:
let
  blockStorage = hostVars.disks.blockStorage or { enable = false; };
in
{
  config = lib.mkMerge [
    {
      virtualisation.docker = {
        enable = true;
        # dockerd を再起動してもコンテナを生かしたままにする (swarm は不使用)。
        liveRestore = true;
      };

      systemd.services.docker = {
        # switch では dockerd を再起動しない (tailscaled と同じ方針)。
        # dockerd / daemon.json の更新は、タイミングを選んだ明示的な
        # systemctl restart docker で反映する。その際も liveRestore で
        # コンテナは継続する。
        restartIfChanged = lib.mkForce false;
      };
    }
    # スワップ: ブートボリューム上の専用サブボリューム /swap に 4GiB。
    # ファイルは `btrfs filesystem mkswapfile` で作成済み（NOCOW、0600）。
    # サイズ指定は付けない（NixOSに再作成させるとCOWファイルになるため）。
    {
      swapDevices = [ { device = "/swap/swapfile"; } ];
      boot.kernel.sysctl."vm.swappiness" = 10;
    }
    # ブロックストレージ未接続時はDockerの既定data-rootを使い、OS起動を維持する。
    (lib.mkIf blockStorage.enable {
      virtualisation.docker.daemon.settings.data-root = blockStorage.paths.docker;

      systemd.services.docker = {
        requires = [ "data.mount" ];
        after = [ "data.mount" ];
      };

      systemd.tmpfiles.rules =
        (map (path: "d ${path} 0755 root root -") [
          blockStorage.paths.docker
          blockStorage.paths.apps
          blockStorage.paths.backups
        ])
        ++ [
          "d /data/workspaces 0755 1000 991 -"
          "d /data/workspaces/paseo-worktrees 0755 1000 991 -"
        ];
    })
  ];
}
