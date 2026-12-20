{ pkgs, ... }: {
  home.packages = with pkgs; [
    fastfetch
    btop
    htop
    bottom
    fzf
    jq
    unzip
    lsof
    tree
  ];
}
