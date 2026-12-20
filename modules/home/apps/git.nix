{ pkgs, ... }:
let
  env = import ../../../lib/env.nix;
in
{
  programs.git = {
    enable = true;
    signing = {
      key = env "DOTFILES_GIT_SIGNING_KEY" "0000000000000000";
      signByDefault = true;
      format = "openpgp";
    };
    settings = {
      user = {
        name = env "DOTFILES_USERNAME" "example";
        email = env "DOTFILES_EMAIL" "user@example.com";
      };
      color = {
        diff = "auto";
        status = "auto";
        branch = "auto";
        interactive = "auto";
        grep = "auto";
        ui = "auto";
      };
      commit = {
        gpgSign = true;
        template = "~/.config/git/message";
      };
      tag.gpgSign = true;
      gpg = {
        program = "gpg";
      };
      init.defaultBranch = "main";
      pull.rebase = true;
      rebase.autoStash = true;
      url."https://github.com/".insteadOf = [
        "git@github.com:"
        "ssh://git@github.com/"
      ];
      credential."https://github.com".helper = [
        ""
        "!gh auth git-credential"
      ];
      ghq.root = "~/ghq";
    };

    ignores = [
      # 個人ディレクトリ
      "**/.agents"
      "**/.references"
      "**/.agent_docs"
      "**/target/"

      # macOS
      ".DS_Store"
      ".AppleDouble"
      ".LSOverride"
      "Icon"
      "._*"
      ".DocumentRevisions-V100"
      ".fseventsd"
      ".Spotlight-V100"
      ".TemporaryItems"
      ".Trashes"
      ".VolumeIcon.icns"
      ".com.apple.timemachine.donotpresent"
      ".AppleDB"
      ".AppleDesktop"
      "Network Trash Folder"
      "Temporary Items"
      ".apdisk"
      "**/.cursor/.agent-tools"
      "**/.claude/settings.local.json"
    ];
  };

  home.packages = with pkgs; [
    gh
    ghq
    onefetch
    lazygit
  ];

  xdg.configFile."gh/config.yml".text = ''
    version: 1
    git_protocol: https
    editor:
    prompt: enabled
    prefer_editor_prompt: disabled
    pager:
    aliases:
      co: pr checkout
    http_unix_socket:
    browser:
    color_labels: disabled
    accessible_colors: disabled
    accessible_prompter: disabled
    spinner: enabled
  '';

  xdg.configFile."git/message".text = builtins.readFile ./git/.gitmessage;
}
