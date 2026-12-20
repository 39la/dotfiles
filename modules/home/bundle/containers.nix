{
  lib,
  pkgs,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      skopeo
      crane
      docker-compose
      dive
      lazydocker
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      podman
      podman-compose
    ];
}
