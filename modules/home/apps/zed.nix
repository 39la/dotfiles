{
  config,
  repoRoot,
  ...
}:
{
  xdg.configFile."zed/settings.json" = {
    source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/zed/settings.json";
    force = true;
  };
  xdg.configFile."zed/keymap.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/zed/keymap.json";
}
