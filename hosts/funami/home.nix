{ pkgs, ... }: {
  imports = [
    ../../modules/home/apps/alacritty.nix
    ../../modules/home/bundle/fonts.nix
    ../../modules/home/apps/discord.nix
    ../../modules/home/apps/ghostty.nix
    ../../modules/home/apps/zed.nix
    ../../modules/home/apps/zen.nix
    ../../modules/home/bundle/rust-cli.nix
    ../../modules/home/bundle/system-tools.nix
  ];

  home.packages = with pkgs; [
    vim
    codex
    paseo
    zed-editor
  ];
}
