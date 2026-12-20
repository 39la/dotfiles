{
  lib,
  secrets,
  ...
}:
let
  inherit (secrets) sshDir;
  knownHosts = "${sshDir}/known_hosts";
in
{
  age = {
    identityPaths = [ "${secrets.homeDir}/.config/age/keys.txt" ];
  };

  system.activationScripts.preActivation.text = lib.mkBefore ''
    if [ ! -d "${sshDir}" ]; then
      mkdir -p "${sshDir}"
    fi

    chown "${secrets.username}" "${sshDir}"
    chmod 700 "${sshDir}"

    if [ ! -e "${knownHosts}" ]; then
      touch "${knownHosts}"
    fi

    chown "${secrets.username}" "${knownHosts}"
    chmod 600 "${knownHosts}"
  '';
}
