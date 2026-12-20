{
  repoRoot,
  pkgs,
  ...
}:
{
  environment.variables = {
    RUSTC_WRAPPER = "${pkgs.sccache}/bin/sccache";
    SCCACHE_DIR = "$HOME/.cache/sccache";
    NH_FLAKE = repoRoot;
  };

  environment.systemPackages = with pkgs; [
    cachix
    sccache
  ];
}
