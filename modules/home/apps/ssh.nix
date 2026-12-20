{
  config,
  repoRoot,
  ...
}:
{
  home.file.".ssh/config".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/ssh/config";
}
