{
  config,
  inputs,
  lib,
  pkgs,
  repoRoot,
}:
let
  mkSession =
    {
      id,
      name,
      exec,
      comment,
    }:
    pkgs.runCommand "${id}-session"
      {
        providedSessions = [ id ];
      }
      ''
        mkdir -p "$out/share/wayland-sessions"
        cat > "$out/share/wayland-sessions/${id}.desktop" <<'EOF'
        [Desktop Entry]
        Name=${name}
        Comment=${comment}
        Exec=${exec}
        Type=Application
        DesktopNames=${id}
        EOF
      '';

  niriSession =
    {
      id,
      name,
      configFile,
      comment,
    }:
    mkSession {
      inherit id name comment;
      exec = lib.getExe (
        pkgs.writeShellScriptBin "${id}-session" ''
          export NIRI_CONFIG=${lib.escapeShellArg "${repoRoot}/hosts/funami/niri/${configFile}"}
          exec ${config.programs.niri.package}/bin/niri-session
        ''
      );
    };

  hyprlandCaelestia = pkgs.writeShellScriptBin "hyprland-caelestia-session" ''
    export DOTFILES_HYPRLAND_SHELL=caelestia
    exec ${config.programs.hyprland.package}/bin/start-hyprland -- --config ${lib.escapeShellArg "${repoRoot}/hosts/funami/hyprland/hyprland.lua"}
  '';

  hyprlandSekaiPop = pkgs.writeShellScriptBin "hyprland-sekaipop-session" ''
    export SEKAIPOP_ROOT=${lib.escapeShellArg "${inputs.sekaipop}"}
    export LUA_PATH=${lib.escapeShellArg "${inputs.sekaipop}/hypr/?.lua;${inputs.sekaipop}/hypr/?/init.lua;${repoRoot}/hosts/funami/sekaipop/?.lua;;"}
    exec ${config.programs.hyprland.package}/bin/start-hyprland -- --config ${lib.escapeShellArg "${inputs.sekaipop}/hypr/hyprland.lua"}
  '';
in
[
  (niriSession {
    id = "niri-my";
    name = "Niri + Quickshell";
    configFile = "my.kdl";
    comment = "Niri with the personal Quickshell configuration";
  })
  (niriSession {
    id = "niri-noctalia";
    name = "Niri + Noctalia";
    configFile = "noctalia.kdl";
    comment = "Niri with the Noctalia shell";
  })
  (niriSession {
    id = "niri-dms";
    name = "Niri + DMS";
    configFile = "dms.kdl";
    comment = "Niri with DankMaterialShell";
  })
  (mkSession {
    id = "hyprland-caelestia";
    name = "Hyprland + Caelestia";
    comment = "Hyprland with the Caelestia shell";
    exec = lib.getExe hyprlandCaelestia;
  })
  (mkSession {
    id = "hyprland-sekaipop";
    name = "Hyprland + SekaiPop";
    comment = "Hyprland with the SekaiPop Quickshell rice";
    exec = lib.getExe hyprlandSekaiPop;
  })
]
