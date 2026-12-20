let
  env = import ../../lib/env.nix;
in
{
  hostname = "funami";
  username = env "DOTFILES_USERNAME" "example";
  locale = "en_US.UTF-8";
  timezone = "Asia/Tokyo";
  stateVersion = "26.11";
}
