-- SekaiPop provides its own notification daemon and polkit agent.
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user stop mako.service polkit-gnome-authentication-agent-1.service")
end)
