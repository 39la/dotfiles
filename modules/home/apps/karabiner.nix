{
  config,
  repoRoot,
  ...
}:
{
  xdg.configFile."karabiner/karabiner.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/karabiner/karabiner.json";
}
