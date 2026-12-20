{
  globalVars,
  hostVars,
  ...
}:
{
  system = {
    configurationRevision = null;
    startup.chime = false;
    stateVersion = globalVars.stateVersions.darwin;
    primaryUser = hostVars.username;
  };
}
