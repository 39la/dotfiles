{
  lib,
  pkgs,
  ...
}:
{
  # Archive Team Warrior (compose/archiveteam-warrior) のホスト側の前提。
  #
  # Warrior イメージは linux/amd64 のみ。binfmt は static qemu +
  # fixBinary で登録しないと、コンテナ / chroot の rootfs を跨いだ
  # exec ができない（標準の qemu-binfmt-P スタブでは ENOENT になる。
  # 2026-11-21 実測）。openBinary も付けてコンテナ実行を確実にする。
  boot.binfmt.registrations.x86_64-linux.openBinary = true;

  # binfmt.d の interpreter は自前の conf で上書きする。理由は2つ:
  # 1. 生成既定の /run/binfmt/x86_64-linux (tmpfiles の symlink) は
  #    generation 切替時に tmpfiles の再作成と systemd-binfmt の起動が
  #    競合し、symlink 不在で登録が ENOENT になる
  #    (2026-11-22 の deploy で実際に rollback した)。
  # 2. pkgsStatic.qemu-user はこの nixpkgs pin ではリンク失敗
  #    (nettle-static の GOT relocation) を握り潰して空の出力になり、
  #    store の static qemu は使えない。
  # そのため、稼働中の full static qemu (tonistiigi/binfmt 由来、
  # /data に配置したもの) を直接指す。
  environment.etc."binfmt.d/nixos.conf".source = lib.mkForce (
    pkgs.writeText "binfmt-nixos.conf" ''
      :x86_64-linux:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x3e\x00:\xff\xff\xff\xff\xff\xfe\xfe\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:/data/apps/qemu-binfmt/qemu-x86_64-static:POCF
    ''
  );

  # Warrior コンテナの帯域上限（10Mbps、両方向）。
  # compose 側は専用ブリッジ br-warrior + 固定 IP で起動する。
  # upload 方向はコンテナ内 eth0 の egress、download 方向はホスト側
  # veth の egress に TBF を当てる。コンテナの再作成に追随するため
  # 30 秒ごとに冪等に再適用する。
  systemd.services.warrior-tc = {
    description = "Archive Team Warrior bandwidth limit (tc TBF 10Mbit)";
    after = [ "docker.service" ];
    wants = [ "docker.service" ];
    wantedBy = [ "multi-user.target" ];
    path = with pkgs; [
      docker
      iproute2
      util-linux
      coreutils
    ];
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
    };
    script = ''
      RATE=10mbit
      apply() {
        cid="$(docker ps -q --filter label=com.docker.compose.project=archiveteam-warrior | head -n1)"
        [ -n "$cid" ] || return 0
        pid="$(docker inspect -f '{{.State.Pid}}' "$cid")"
        [ "''${pid:-0}" != "0" ] || return 0
        nsenter -t "$pid" -n tc qdisc replace dev eth0 root tbf rate "$RATE" burst 128kbit latency 400ms || true
        veth="$(ip -o link show master br-warrior | head -n1 | cut -d: -f2 | tr -d ' ' | cut -d@ -f1)"
        [ -n "$veth" ] || return 0
        tc qdisc replace dev "$veth" root tbf rate "$RATE" burst 128kbit latency 400ms || true
      }
      while true; do
        apply
        sleep 30
      done
    '';
  };
}
