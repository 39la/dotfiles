{ pkgs, ... }:
let
  darwinFontCasks = [
    "font-biz-udmincho"
    "font-cica"
    "font-computer-modern"
    "font-firgenerd"
    "font-genjyuugothic"
    "font-genryumin"
    "font-genshingothic"
    "font-genyogothic"
    "font-genyomin"
    "font-m-plus-1"
    "font-m-plus-1-code"
    "font-m-plus-2"
    "font-monaspice-nerd-font"
    "font-new-computer-modern"
    "font-noto-sans"
    "font-noto-sans-cjk-jp"
    "font-noto-sans-math"
    "font-noto-sans-mono-cjk-jp"
    "font-noto-serif"
    "font-noto-serif-cjk-jp"
    "font-noto-sans-symbols"
    "font-noto-sans-symbols-2"
    "font-noto-music"
    "font-noto-color-emoji"
    "font-noto-emoji"

    # Nix の modules/home/bundle/fonts.nix から Homebrew cask へ移したフォント
    "font-hackgen-nerd"
    "font-hubot-sans"
    "font-mona-sans"
    "font-plemol-jp-nf"
    "font-source-code-pro"
    "font-biz-udgothic"
    "font-hack"
    "font-maple-mono-nf-cn"
    "font-monaspace"
    "font-monaspace-nf"
    "font-moralerspace"
    "font-moralerspace-hw"
    "font-udev-gothic-nf"
    "font-times-newer-roman"
  ];
in
{
  environment.systemPackages = with pkgs; [
    # mas は Homebrew 側で不安定だったため Nix で入れる
    mas
    lima
    colima
    mole-cleaner
    ni # node templateかmodulesに移す

    # ── Nixpkgsへ移行したCUI ────────────────────────────────────────────────
    apkeep
    aria2
    libjxl # Homebrewのjpeg-xl相当
    opus
    smartmontools
    wget2
    zstd
    xz

    # lmstduio
  ];

  homebrew = {
    enable = true;
    onActivation = {
      cleanup = "none"; # none, check, zapがある
      autoUpdate = true;
      upgrade = false;
    };

    brews = [
      "openai/tools/tunnel-client"
      "rustnet"

      # GUI / window manager
      "acsandmann/tap/rift"
      "paneru"

      # XaaS
      "render"
      "neonctl"
      "newrelic-cli"
      "vercel"
    ];

    casks = darwinFontCasks ++ [
      "karabiner-elements"
      "raycast"
      "guria/tap/nehir"
      # "hermes-agent"
      "zen"
      "vivaldi"

      "ogdesign-eagle"
      "loopback"
      "anytype"
      # "daisydisk"
      # "notion"
      # "notion-calendar"
      # "notion-mail"

      # "adobe-creative-cloud"
      "affinity"
      "arturia-software-center"
      "blender"
      "cavalry"
      "figma"
      "splice"
      "touchdesigner"
      "virtualdj"
      # "clip-studio-paint"
      # "krita"

      "lets"
      "morisawa-desktop-manager"

      "steam" # ❄️
      # "playcover-community" # nightly入れてる（手動）
      # "crossover"
      # "curseforge"
      "impactor"

      "termius"
      "burp-suite"
      "github"
      "lens"
      "proxyman"
      # "apidog"
      "tradingview"

      # Nix packageからHomebrew caskへ移したGUI
      "anki"
      "jetbrains-toolbox"
      "obsidian"
      "osu"
      "postman"
      "prismlauncher"
      "signal"
      "thunderbird"
      "wireshark-app"
      "zed"
      "ghostty"
      "thaw"
      "paseo"
      "middleclick"
      "orbstack"
      "omniwm"
      "aerospace"
      "caido"
      "charles"
      "reaper"
    ];

    masApps = {
      # "GarageBand" = 682658836;
      # "RunCat" = 1429033973;
    };
  };
}
