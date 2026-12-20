{
  systemd.tmpfiles.rules = [ "d /persist/.snapshots 0755 root root - -" ];
  services.btrbk.instances.persist = {
    onCalendar = "hourly";
    settings = {
      snapshot_preserve_min = "2d";
      volume."/persist" = {
        snapshot_dir = ".snapshots";
        subvolume = ".";
      };
    };
  };
}
