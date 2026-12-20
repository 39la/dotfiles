-- Adapted from https://github.com/thebugitself/dotfiles2026 for funami.

hl.window_rule({
    name = "float-audio-control",
    match = { class = "^(pavucontrol)$" },
    float = true,
})

hl.window_rule({
    name = "float-network-editor",
    match = { class = "^(nm-connection-editor)$" },
    float = true,
})

hl.window_rule({
    name = "float-bluetooth-manager",
    match = { class = "^(blueman-manager)$" },
    float = true,
})

hl.window_rule({
    name = "float-open-file-dialog",
    match = { title = "^(Open File)$" },
    float = true,
})

hl.window_rule({
    name = "float-save-file-dialog",
    match = { title = "^(Save File)$" },
    float = true,
})
