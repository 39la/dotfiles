{ pkgs, ... }: {
  home.packages = with pkgs; [
    hackgen-nf-font
    hubot-sans
    mona-sans
    plemoljp-nf
    source-code-pro
    biz-ud-gothic
    hack-font
    maple-mono.NF-CN
    mplus-outline-fonts.githubRelease

    monaspace
    nerd-fonts.monaspace
    moralerspace
    moralerspace-hw
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    udev-gothic-nf
    times-newer-roman
  ];
}
