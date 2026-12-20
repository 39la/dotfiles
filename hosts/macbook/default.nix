{
  hostVars,
  repoRoot,
  ...
}:
{
  imports = [
    ./apps.nix
    ../../modules/darwin/defaults.nix
    ../../modules/darwin/development.nix
    ../../modules/darwin/display-overrides.nix
    ../../modules/darwin/nix.nix
    ../../modules/darwin/power.nix
    ../../modules/darwin/privacy.nix
    ../../modules/darwin/secrets.nix
    ../../modules/darwin/shell.nix
    ../../modules/darwin/system.nix
    ../../modules/darwin/touch-id.nix
  ];

  networking.hostName = hostVars.hostname;

  services = {
    spotifyd.enable = true;
    tailscale.enable = true;
  };

  # paneru は Homebrew formula のバイナリを launchd user agent で常駐させる。
  # 設定は hosts/macbook/paneru.toml を out-of-store symlink で参照する。
  launchd.user.agents.paneru = {
    serviceConfig = {
      Label = "com.github.karinushka.paneru";
      MachServices."com.github.karinushka.paneru" = true;
      KeepAlive = {
        Crashed = true;
        SuccessfulExit = false;
      };
      Nice = -20;
      ProcessType = "Interactive";
      EnvironmentVariables = {
        PANERU_CONFIG = "${repoRoot}/hosts/macbook/paneru.toml";
        NO_COLOR = "1";
      };
      RunAtLoad = true;
      StandardOutPath = "/tmp/paneru.log";
      StandardErrorPath = "/tmp/paneru.err.log";
      Program = "/opt/homebrew/bin/paneru";
    };
  };

  dotfiles.darwin.displayOverrides = {
    displays."Color LCD" = {
      vendorId = 1552; # 0x610
      productId = 41031; # 0xa047
      resolutions = [
        {
          width = 1920;
          height = 1200;
          hidpi = true;
        }
      ];
    };
  };
}
