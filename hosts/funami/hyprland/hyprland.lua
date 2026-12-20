-- Adapted from https://github.com/thebugitself/dotfiles2026 for funami.
-- The source setup targets NVIDIA and two fixed monitors; this host uses Asahi.

hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("NIXOS_OZONE_WL", "1")

mainMod = "SUPER"
terminal = "foot"
menu = "fuzzel"
fileManager = "cosmic-files"
browser = "zen-twilight"

hl.on("hyprland.start", function()
	if os.getenv("DOTFILES_HYPRLAND_SHELL") == "caelestia" then
		hl.exec_cmd("caelestia shell -d")
	else
		hl.exec_cmd("waybar")
		hl.exec_cmd("mako")
	end
end)

hl.config({
    input = {
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
        },
    },
    general = {
        gaps_in = 5,
        gaps_out = 8,
        border_size = 2,
        col = {
            active_border = "rgb(c4a7e7)",
            inactive_border = "rgb(393552)",
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 8,
        blur = {
            enabled = true,
            size = 5,
            passes = 1,
        },
        shadow = {
            enabled = true,
            range = 12,
            render_power = 3,
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        preserve_split = true,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
})

hl.curve("easeOut", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.0} } })
hl.curve("snappy", { type = "bezier", points = { {0.05, 0.7}, {0.1, 1.0} } })
hl.animation({ leaf = "windows", enabled = true, speed = 1, bezier = "snappy" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1, bezier = "snappy" })
hl.animation({ leaf = "border", enabled = true, speed = 1, bezier = "easeOut" })
hl.animation({ leaf = "fade", enabled = true, speed = 1, bezier = "easeOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1, bezier = "snappy" })

require("keybinds")
require("rules")
