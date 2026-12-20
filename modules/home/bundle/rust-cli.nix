{ pkgs, ... }: {
  home.packages = with pkgs; [
    eza # ls
    lsd # ls
    bat # cat
    fd # find
    ripgrep # grep
    sd # sed
    dust # du
    duf # df
    broot # tree
    uutils-coreutils # coreutils
    zoxide # cd
    skim # fuzzy finder
    hexyl # hex editor
    jless # json viewer
    delta # git diff
    tokei # code statistics
    hyperfine # benchmarking
    procs # process viewer
    choose # interactive selector
    grex # regex generator
    tealdeer # cheat sheet
    navi # interactive cheatsheet
  ];
}
