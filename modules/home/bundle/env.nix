{
  config,
  pkgs,
  repoRoot,
  ...
}:
{
  programs = {
    direnv = {
      enable = true;
      nix-direnv.enable = true;
      enableZshIntegration = true;
    };
    zsh.enable = pkgs.stdenv.hostPlatform.isDarwin;

    mise = {
      enable = true;
      enableFishIntegration = true;
    };
  };

  home.packages = with pkgs; [
    devenv
    cachix
    nh
    mise
    uv

    ragenix
    rage
  ];

  xdg.configFile."mise".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/bundle/mise";
}
