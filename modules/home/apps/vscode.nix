{
  config,
  lib,
  pkgs,
  repoRoot,
  ...
}:
let
  vscodeSettingsPath = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/vscode/settings.json";
  vscodeKeybindingsPath = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/modules/home/apps/vscode/keybindings.json";

  editorDirectories = [
    "VSCodium"
    "Cursor"
    "Windsurf"
    "Windsurf - Next"
  ];
  mkConfigs =
    prefix:
    builtins.listToAttrs (
      lib.concatMap (dir: [
        {
          name = "${prefix}${dir}/User/settings.json";
          value.source = vscodeSettingsPath;
        }
        {
          name = "${prefix}${dir}/User/keybindings.json";
          value.source = vscodeKeybindingsPath;
        }
      ]) editorDirectories
    );
in
{
  programs.vscodium = {
    enable = true;
    package = pkgs.vscodium;
  };

  xdg.configFile = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (mkConfigs "");
  home.file = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (mkConfigs "Library/Application Support/");
}
