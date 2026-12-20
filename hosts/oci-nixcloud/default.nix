{
  hostVars,
  globalVars,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disk-config.nix
    ./network.nix
    ./lab.nix
    ./secondary-vnics.nix
    ./warrior.nix
    ./tailnet-observability.nix
    ./system-version-observability.nix
    ./tor.nix
    ./webtunnel.nix
    ./compose.nix
    ./storage.nix
    ../../modules/nixos/cachix.nix
    ../../modules/nixos/btrbk.nix
    ../../modules/nixos/impermanence.nix
    ../../modules/nixos/nix.nix
    ../../modules/nixos/optimization.nix
    ../../modules/nixos/runtime.nix
    ../../modules/nixos/secrets.nix
    ../../modules/nixos/users.nix
  ];

  users = {
    mutableUsers = false;
    manageLingering = true;
    allowNoPasswordLogin = true;
    users.${hostVars.username} = {
      group = hostVars.username;
      shell = pkgs.fish;
      linger = true;
      extraGroups = [
        "networkmanager"
        "fuse"
        "wheel"
      ];
    };
  };
  security.sudo.extraRules = [
    {
      users = [ hostVars.username ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];
  dotfiles.nixos.impermanence.enable = false;

  networking = {
    hostName = hostVars.hostname;
    firewall = {
      enable = true;
      allowedTCPPorts = [ 25565 ];
    };
    networkmanager.enable = true;
  };

  boot.binfmt.emulatedSystems = [ "x86_64-linux" ];

  boot.loader = {
    systemd-boot.enable = true;
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  time.timeZone = hostVars.timezone;
  i18n.defaultLocale = hostVars.locale;

  fileSystems."/persist".neededForBoot = true;

  services.journald.settings.Journal = {
    SystemMaxUse = "1G";
    SystemKeepFree = "2G";
    MaxRetentionSec = "14day";
  };

  services.openssh.enable = false; # **Tailscaleにsshdは必要ありません。**
  system.stateVersion = globalVars.stateVersions.nixos;
}
