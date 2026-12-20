{ pkgs, ... }: {
  home.packages = with pkgs; [
    ghidra
    # rizin
    # radare2
  ];
}
