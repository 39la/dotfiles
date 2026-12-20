{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  pinentryPackage =
    if pkgs.stdenv.hostPlatform.isDarwin then pkgs.pinentry_mac else pkgs.pinentry-curses;
  pinentryPath =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${pinentryPackage}/Applications/pinentry-mac.app/Contents/MacOS/pinentry-mac"
    else
      "${pinentryPackage}/bin/pinentry-curses";
  gpgSecrets = osConfig.age.secrets;
in
{
  home = {
    packages = [ pinentryPackage ];

    file.".gnupg/gpg-agent.conf".text = ''
      pinentry-program ${pinentryPath}
      default-cache-ttl 86400
      max-cache-ttl 604800
      enable-ssh-support
    '';

    activation.gpgSetup = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -d "$HOME/.gnupg" ]; then chmod 700 "$HOME/.gnupg"; fi

      ${lib.optionalString (gpgSecrets ? gpg-secret-subkeys) ''
        GPG_SUBKEYS=${lib.escapeShellArg gpgSecrets.gpg-secret-subkeys.path}
        if [ -f "$GPG_SUBKEYS" ]; then
            ${pkgs.gnupg}/bin/gpg --batch --import "$GPG_SUBKEYS" || exit $?
        fi
      ''}
      ${lib.optionalString (gpgSecrets ? gpg-ownertrust) ''
        GPG_OWNERTRUST=${lib.escapeShellArg gpgSecrets.gpg-ownertrust.path}
        if [ -f "$GPG_OWNERTRUST" ]; then
            ${pkgs.gnupg}/bin/gpg --import-ownertrust "$GPG_OWNERTRUST" || exit $?
        fi
      ''}
    '';
  };
}
