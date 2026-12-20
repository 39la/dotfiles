let
  keys = import ../lib/keys.nix { };
  allKeys = [ keys.age.dotfiles ];
in
{
  "cachix-token.age".publicKeys = allKeys;
}
