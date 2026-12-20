{
  config,
  globalVars,
  hostVars,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  sddmAstronaut = pkgs.sddm-astronaut.override {
    themeConfig = {
      BackgroundColor = "#232136";
      DateTextColor = "#e0def4";
      DimBackgroundColor = "#232136";
      DropdownBackgroundColor = "#2a273f";
      DropdownSelectedBackgroundColor = "#393552";
      DropdownTextColor = "#e0def4";
      FormBackgroundColor = "#2a273f";
      HeaderTextColor = "#e0def4";
      HighlightBackgroundColor = "#393552";
      HighlightBorderColor = "#c4a7e7";
      HighlightTextColor = "#e0def4";
      HoverSessionButtonTextColor = "#c4a7e7";
      HoverSystemButtonsIconsColor = "#c4a7e7";
      HoverUserIconColor = "#c4a7e7";
      LoginButtonBackgroundColor = "#9ccfd8";
      LoginButtonTextColor = "#232136";
      LoginFieldBackgroundColor = "#393552";
      LoginFieldTextColor = "#e0def4";
      PasswordFieldBackgroundColor = "#393552";
      PasswordFieldTextColor = "#e0def4";
      PlaceholderTextColor = "#908caa";
      SessionButtonTextColor = "#e0def4";
      SystemButtonsIconsColor = "#e0def4";
      TimeTextColor = "#e0def4";
      UserIconColor = "#c4a7e7";
      WarningColor = "#eb6f92";
    };
  };
in
{
  services = {
    xserver.enable = true;
    displayManager = {
      sddm = {
        enable = true;
        theme = "sddm-astronaut-theme";
        extraPackages = [ sddmAstronaut ];
      };
      # SDDM owns the greeter for all installed desktop sessions.
      cosmic-greeter.enable = lib.mkForce false;
      sessionPackages = import ./sessions.nix {
        inherit
          config
          inputs
          lib
          pkgs
          ;
        repoRoot = "${config.users.users.${hostVars.username}.home}/${globalVars.checkoutDirName}";
      };
    };
    desktopManager.cosmic.enable = true;
    gnome.gnome-keyring.enable = true;
    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
    kmscon.enable = true;
  };

  programs = {
    niri.enable = true;
    dux-shell = {
      enable = true;
      systemd.enable = false;
    };
    hyprland = {
      enable = true;
      withUWSM = false;
      xwayland.enable = true;
    };
  };

  systemd.user.services.niri.enableDefaultPath = false;

  security = {
    polkit.enable = true;
    rtkit.enable = true;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-mozc
        fcitx5-gtk
      ];
    };
  };

  services.xserver.xkb = {
    layout = "jp";
    model = "jp106";
  };
  console.keyMap = "jp106";

  environment = {
    systemPackages = with pkgs; [
      sddmAstronaut
      adw-gtk3
      brightnessctl
      cava
      cliphist
      dconf
      easyeffects
      ffmpeg
      grim
      hypridle
      hyprpicker
      hyprsunset
      imagemagick
      jq
      libcanberra
      libnotify
      matugen
      material-symbols
      mpvpaper
      nwg-displays
      playerctl
      python3Packages.numpy
      slurp
      sound-theme-freedesktop
      swappy
      tesseract
      wf-recorder
      wl-clipboard
      wtype
      xdg-user-dirs
      xrdb
      zenity
    ];
    sessionVariables.NIXOS_OZONE_WL = "1";
    variables.QT_IM_MODULE = "fcitx";
  };

  home-manager.users.${hostVars.username} =
    {
      config,
      inputs,
      pkgs,
      repoRoot,
      ...
    }:
    {
      imports = [
        ../../modules/home/apps/spotify.nix
        ../../modules/home/stylix.nix
      ];

      programs = {
        foot.enable = true;
        fuzzel.enable = true;
        waybar = {
          enable = true;
          systemd.enable = false;
        };
      };

      services = {
        librespot.enable = false;
        mako.enable = true;
        polkit-gnome.enable = true;
        spotifyd = {
          enable = true;
          settings.global = {
            backend = "alsa";
            bitrate = 320;
            use_mpris = true;
          };
        };
      };

      xdg.configFile = {
        "niri/config.kdl".source =
          config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/funami/niri/config.kdl";
        "niri/dms".source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/funami/niri/dms";
        "quickshell/my".source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/funami/quickshell";
        "hypr/hyprland.lua".source =
          config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/funami/hyprland/hyprland.lua";
        "hypr/keybinds.lua".source =
          config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/funami/hyprland/keybinds.lua";
        "hypr/rules.lua".source =
          config.lib.file.mkOutOfStoreSymlink "${repoRoot}/hosts/funami/hyprland/rules.lua";
        "quickshell/sekaipop".source = inputs.sekaipop + "/sekaipop";
      };

      home.packages = with pkgs; [
        quickshell
        inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
        inputs.caelestia-shell.packages.${pkgs.stdenv.hostPlatform.system}.with-cli
        swaylock
        brightnessctl
        playerctl
      ];
    };
}
