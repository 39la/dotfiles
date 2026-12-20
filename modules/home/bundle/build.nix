{
  lib,
  pkgs,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      cmake
      ninja
      gnumake
      openssl
      pkg-config
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      gcc
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      clang
    ];
}
