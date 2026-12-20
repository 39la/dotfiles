local launch = os.getenv("SEKAIPOP_ROOT") .. "/hypr/hyprland/scripts/launch_first_available.sh"

terminalName = "foot"
terminal = terminalName
fileManager = launch .. " 'cosmic-files' 'thunar' 'dolphin'"
browser = launch .. " 'zen-twilight' 'firefox' 'chromium'"
codeEditor = launch .. " 'zeditor' 'code' 'kate'"
textEditor = launch .. " 'kate' 'gnome-text-editor'"
volumeMixer = launch .. " 'pavucontrol'"
taskManager = launch .. " 'btop'"
