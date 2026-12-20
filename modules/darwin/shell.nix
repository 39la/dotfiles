{
  hostVars,
  pkgs,
  ...
}:
{
  environment.shells = [ pkgs.fish ];

  users.knownUsers = [ hostVars.username ];
  users.users.${hostVars.username} = {
    inherit (hostVars) uid gid;
    home = "/Users/${hostVars.username}";
    shell = pkgs.fish;
  };

  programs.fish.enable = true;
  programs.nix-index-database.comma.enable = true;
}
