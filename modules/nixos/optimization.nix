# NixOS の compiler cache 設定。
{ config, ... }: {
  programs.ccache.enable = true;
  nix.settings.extra-sandbox-paths = [ config.programs.ccache.cacheDir ];
  systemd.tmpfiles.rules = [ "d /var/cache/sccache 0777 root root - -" ];
}
