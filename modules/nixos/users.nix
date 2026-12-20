# ユーザー作成の共通実装。host ごとの差は upstream users/security option で設定する。
{
  hostVars,
  pkgs,
  lib,
  ...
}:
{
  users = {
    mutableUsers = lib.mkDefault false;
    groups.${hostVars.username} = { };
    users.${hostVars.username} = {
      isNormalUser = true;
      group = lib.mkDefault hostVars.username;
      shell = lib.mkDefault pkgs.fish;
    };
  };
  programs.fish.enable = true;
}
