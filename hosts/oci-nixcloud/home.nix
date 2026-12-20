{ lib, ... }: {
  imports = [
    ../../modules/home/apps/agent.nix
    ../../modules/home/bundle/build.nix
    ../../modules/home/bundle/cloud.nix
    ../../modules/home/bundle/containers.nix
    ../../modules/home/bundle/env.nix
    ../../modules/home/apps/fish.nix
    ../../modules/home/apps/git.nix
    ../../modules/home/apps/gpg.nix
    ../../modules/home/apps/helix.nix
    ../../modules/home/bundle/kubernetes.nix
    ../../modules/home/bundle/media.nix
    ../../modules/home/bundle/network.nix
    ../../modules/home/apps/neovim.nix
    ./egress-proxy.nix
    ./paseo.nix
    ../../modules/home/bundle/reversing.nix
    ../../modules/home/bundle/rust-cli.nix
    ../../modules/home/apps/ssh.nix
    ../../modules/home/apps/starship.nix
    ../../modules/home/stylix.nix
    ../../modules/home/bundle/system-tools.nix
    ../../modules/home/apps/tmux.nix
    ../../modules/home/apps/zellij.nix
  ];

  # ghqの実体は/dataに置いている。
  home.sessionVariables.GHQ_ROOT = "/data/ghq";

  # headless hostではdconfのsession busがなく、GTK themeのactivationが失敗する。
  stylix.targets.gtk.enable = lib.mkForce false;
}
