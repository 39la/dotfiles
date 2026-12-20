{
  config,
  hostVars,
  ...
}:
{
  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      max-jobs = "auto";
      cores = 1;
      keep-outputs = true;
      keep-derivations = true;
      sandbox = "relaxed";
      trusted-users = [
        "root"
        hostVars.username
      ];
    };

    gc = {
      automatic = true;
      options = "--delete-older-than 7d";
      interval = {
        Weekday = 0;
        Hour = 2;
        Minute = 0;
      };
    };

    optimise = {
      automatic = true;
      inherit (config.nix.gc) interval;
    };
  };
}
