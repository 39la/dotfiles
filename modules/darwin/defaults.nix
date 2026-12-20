{
  system.defaults = {
    NSGlobalDomain = {
      "com.apple.trackpad.scaling" = 2.0;
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      ApplePressAndHoldEnabled = false;
      "com.apple.keyboard.fnState" = true;
      "com.apple.swipescrolldirection" = true;
      "com.apple.trackpad.forceClick" = true;
      "com.apple.springing.enabled" = true;
      NSWindowResizeTime = 0.001;
      NSScrollAnimationEnabled = true;
      AppleInterfaceStyleSwitchesAutomatically = true;
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;
      NSDocumentSaveNewDocumentsToCloud = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
      AppleSpacesSwitchOnActivate = false;
      "com.apple.sound.beep.volume" = 0.40;
    };

    SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;

    dock = {
      autohide = true;
      autohide-delay = 0.0;
      autohide-time-modifier = 0.6;
      magnification = true;
      tilesize = 20;
      largesize = 72;
      show-process-indicators = true;
      show-recents = false;
      launchanim = false;
      mineffect = "scale";
      orientation = "right";
      mru-spaces = false;
      expose-animation-duration = 0.1;
    };

    finder = {
      ShowPathbar = true;
      ShowStatusBar = true;
      FXPreferredViewStyle = "Nlsv";
      FXEnableExtensionChangeWarning = false;
      NewWindowTarget = "Home";
      _FXShowPosixPathInTitle = true;
      _FXSortFoldersFirst = true;
      FXDefaultSearchScope = "SCcf";
      QuitMenuItem = true;
    };
    CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
      # 64 (Spotlight ⌘Space) は Raycast と競合するため無効化。
      # 65 (Finder 検索ウィンドウ ⌥⌘Space) は Finder の機能なので触らない。
      "64".enabled = false;
      "65".enabled = false;
    };
  };
}
