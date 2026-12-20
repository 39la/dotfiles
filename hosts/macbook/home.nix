{
  config,
  lib,
  pkgs,
  repoRoot,
  ...
}:
{
  imports = [
    ../../modules/home/apps/agent.nix
    ../../modules/home/apps/alacritty.nix
    ../../modules/home/bundle/build.nix
    ../../modules/home/apps/discord.nix
    ../../modules/home/bundle/cloud.nix
    ../../modules/home/bundle/env.nix
    ../../modules/home/apps/fish.nix
    ../../modules/home/apps/git.nix
    ../../modules/home/apps/gpg.nix
    ../../modules/home/apps/helix.nix
    ../../modules/home/apps/karabiner.nix
    ../../modules/home/bundle/media.nix
    ../../modules/home/bundle/network.nix
    ../../modules/home/apps/neovim.nix
    ../../modules/home/apps/proton-pass.nix
    ../../modules/home/bundle/reversing.nix
    ../../modules/home/bundle/rust-cli.nix
    ../../modules/home/apps/spotify.nix
    ../../modules/home/apps/ssh.nix
    ../../modules/home/apps/starship.nix
    ../../modules/home/stylix.nix
    ../../modules/home/bundle/system-tools.nix
    ../../modules/home/apps/tmux.nix
    ../../modules/home/apps/vscode.nix
    ../../modules/home/apps/zed.nix
    ../../modules/home/apps/zellij.nix
  ];

  home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    # Rustとcc crateがNixOS向けwrapperを拾わず、Apple toolchainを選ぶよう限定する。
    AR_aarch64_apple_darwin = "/usr/bin/ar";
    CARGO_TARGET_AARCH64_APPLE_DARWIN_LINKER = "/usr/bin/clang";
    CC_aarch64_apple_darwin = "/usr/bin/clang";
    CXX_aarch64_apple_darwin = "/usr/bin/clang++";
    SDKROOT = "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk";
  };

  # Nix profile の初期化は system integration に任せ、Homebrew だけ host で追加する。
  programs.fish.shellInit = ''
    if test -d /opt/homebrew/bin
        fish_add_path -gP /opt/homebrew/bin
    end
    if test -d /opt/homebrew/sbin
        fish_add_path -gP /opt/homebrew/sbin
    end
  '';

  programs.zellij.settings.copy_command = "pbcopy";

  xdg.configFile."paneru/paneru.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/macbook/paneru.toml";
}
