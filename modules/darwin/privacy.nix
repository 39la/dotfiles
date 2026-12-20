{
  hostVars,
  lib,
  ...
}:
let
  primaryUser = lib.escapeShellArg hostVars.username;
in
{
  system.defaults.CustomUserPreferences = {
    "com.apple.desktopservices" = {
      DSDontWriteNetworkStores = true;
      DSDontWriteUSBStores = true;
    };
    "com.apple.AppleIntelligenceReport".reportDuration = 0;
    "com.apple.assistant.support" = {
      "Assistant Enabled" = false;
      "Search Queries Data Sharing Status" = 2;
    };
    "com.apple.Siri" = {
      StatusMenuVisible = false;
      UserHasDeclinedEnable = true;
    };
    "com.apple.SetupAssistant".SiriDataSharingOptInStatus = 2;
    "com.apple.SubmitDiagInfo".AutoSubmit = false;
    "com.apple.AdLib" = {
      allowApplePersonalizedAdvertising = false;
      allowIdentifierForAdvertising = false;
    };
    "com.apple.applicationaccess".allowDiagnosticSubmission = false;
    "com.apple.CrashReporter".DialogType = "none";
  };

  system.activationScripts.postActivation.text = ''
    run_as_primary_user() {
      /bin/launchctl asuser "$(/usr/bin/id -u -- ${primaryUser})" \
        /usr/bin/sudo --user=${primaryUser} -- "$@"
    }

    write_current_host_default() {
      run_as_primary_user /usr/bin/defaults -currentHost write "$@"
    }

    # currentHost に保存される設定は nix-darwin の defaults 外で固定する。
    write_current_host_default com.apple.AdLib forceLimitAdTracking -int 1
    write_current_host_default com.apple.AdLib allowApplePersonalizedAdvertising -int 0
    write_current_host_default com.apple.AdLib allowIdentifierForAdvertising -int 0

    write_current_host_default com.apple.CloudSubscriptionFeatures.optIn "545129924" -bool false
    write_current_host_default com.apple.CloudSubscriptionFeatures.optIn "1341174415" -bool false
    write_current_host_default com.apple.CloudSubscriptionFeatures.optIn "device" -bool false
    write_current_host_default com.apple.CloudSubscriptionFeatures.optIn "auto_opt_in" -bool false
    write_current_host_default com.apple.AppleIntelligenceReport reportDuration -int 0

    write_current_host_default com.apple.assistant.support "Assistant Enabled" -bool false
    write_current_host_default com.apple.assistant.support "Search Queries Data Sharing Status" -int 2
    write_current_host_default com.apple.Siri StatusMenuVisible -bool false
    run_as_primary_user /usr/bin/defaults write com.apple.Safari UniversalSearchEnabled -bool false || true

    write_current_host_default com.apple.CrashReporter DialogType -string none
    write_current_host_default com.apple.SoftwareUpdate AutomaticCheckEnabled -int 1
    write_current_host_default com.apple.SoftwareUpdate AutomaticallyInstallAppUpdates -int 1
    write_current_host_default com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -int 1
    write_current_host_default com.apple.SoftwareUpdate CriticalUpdateInstall -int 1
  '';
}
