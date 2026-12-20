# AI agent と共通設定
{
  config,
  pkgs,
  repoRoot,
  ...
}:
{
  home.packages = with pkgs; [
    opencode
    omp
    pi-coding-agent
    ollama
    llama-cpp
  ];

  xdg.configFile."opencode/opencode.jsonc" = {
    source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/opencode/opencode.jsonc";
    force = true;
  };
}
