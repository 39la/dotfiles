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
    ../../modules/nixos/impermanence.nix
    ../../modules/nixos/nix.nix
    ../../modules/nixos/runtime.nix
    ../../modules/nixos/secrets.nix
    ../../modules/nixos/users.nix
  ];

  users.users.${hostVars.username} = {
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    openssh.authorizedKeys.keys = [ hostVars.sshKey ];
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

  networking = {
    hostName = hostVars.hostname;
    firewall = {
      enable = true;
      allowedTCPPorts = [ 22 ];
    };
    networkmanager.enable = true;
  };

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

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "prohibit-password";
      PasswordAuthentication = false;
    };
  };

  environment.systemPackages = with pkgs; [
    git
    gh
    rage
    ragenix
    nh
    rsync
  ];

  system.stateVersion = globalVars.stateVersions.nixos;
}
