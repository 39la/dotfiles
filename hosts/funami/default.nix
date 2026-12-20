{
  hostVars,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
    ./fairydust.nix

    inputs.asahi.nixosModules.default

    ../../modules/nixos/nix.nix
    ../../modules/nixos/runtime.nix
    ../../modules/nixos/users.nix
  ];

  hardware.asahi = {
    enable = true;
    peripheralFirmwareDirectory = /boot/vendorfw;
  };

  users = {
    mutableUsers = true;
    users.${hostVars.username} = {
      group = "users";
      shell = pkgs.fish;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };
  };

  networking = {
    hostName = hostVars.hostname;
    networkmanager.enable = true;
    firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];
  };

  boot = {
    extraModprobeConfig = "options brcmfmac feature_disable=0";
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = false;
    };
  };

  # boot.loader.limine.enable = true;
  # boot.plymouth.enable = true;

  services.tailscale.enable = true;

  systemd.services.brcmfmac-boot-retry = {
    description = "Retry BCM4378 Wi-Fi initialization after a failed boot probe";
    wantedBy = [ "multi-user.target" ];
    after = [ "NetworkManager.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "brcmfmac-boot-retry" ''
        ${pkgs.coreutils}/bin/sleep 10

        device=""
        for path in /sys/bus/pci/devices/*; do
          [ -r "$path/vendor" ] || continue
          if [ "$(${pkgs.coreutils}/bin/cat "$path/vendor")" = "0x14e4" ] &&
             [ "$(${pkgs.coreutils}/bin/cat "$path/device")" = "0x4425" ]; then
            device="$path"
            break
          fi
        done

        [ -n "$device" ] || exit 0
        for iface in "$device"/net/*; do
          [ -e "$iface" ] && exit 0
        done

        ${pkgs.kmod}/bin/modprobe -r brcmfmac_wcc || true
        ${pkgs.kmod}/bin/modprobe -r brcmfmac || true
        ${pkgs.kmod}/bin/modprobe brcmfmac feature_disable=0
      '';
    };
  };

  i18n.defaultLocale = hostVars.locale;

  environment.systemPackages = [ pkgs.git ];

  time.timeZone = hostVars.timezone;
  system.stateVersion = hostVars.stateVersion;

  services.udev.extraRules = ''
    KERNEL=="macsmc-battery", SUBSYSTEM=="power_supply", \
      ATTR{charge_control_end_threshold}="80", \
      ATTR{charge_control_start_threshold}="70"
  '';
}
