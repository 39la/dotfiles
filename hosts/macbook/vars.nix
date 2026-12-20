let
  env = import ../../lib/env.nix;
in
{
  hostname = "macbook";
  username = env "DOTFILES_USERNAME" "example";
  # nix-darwin の users モジュールは uid/gid を要求するため、実機の値をここに固定する。
  uid = 501;
  gid = 20;
  timezone = "Asia/Tokyo";
}
