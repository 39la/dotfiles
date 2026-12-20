{
  config,
  pkgs,
  repoRoot,
  ...
}:
{
  programs.neovim = {
    enable = true;
    package = pkgs.neovim-unwrapped;
    sideloadInitLua = true;

    extraPackages = with pkgs; [
      git
      gnumake
      stdenv.cc
      lua-language-server
      nil
    ];
  };

  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/neovim/kickstart";

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };
}
