{
  programs = {
    # ユーザー mount 用の FUSE (impermanence)
    fuse.userAllowOther = true;

    # 非 Nix バイナリ向けの dynamic linker
    nix-ld = {
      enable = true;
      libraries = [ ];
    };
  };
}
