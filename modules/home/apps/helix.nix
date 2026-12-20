{
  config,
  repoRoot,
  ...
}:
{
  programs.helix = {
    enable = true;
  };

  xdg.configFile."helix/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/helix/config.toml";
}
