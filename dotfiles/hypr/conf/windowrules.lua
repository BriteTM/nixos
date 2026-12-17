-- windowrules.lua for Hyprland 0.57+

-- Layer rules (Rofi)
hl.layer_rule({
    match = { namespace = "rofi" },
    blur = true,
    ignore_alpha = 0.001,
    animation = "slide bottom",
})

-- Special workspaces (Silent assignment)
hl.window_rule({
    match = { class = "Spotify" },
    workspace = "special:spotify silent",
})

hl.window_rule({
    match = { title = "btop" },
    workspace = "special:task silent",
})

hl.window_rule({
    match = { class = "emacs" },
    fullscreen = true,
})
hl.window_rule({
    match = { class = "discord" },
    workspace = "special:webcord silent",
	animation = "popin 75%"
})

hl.window_rule({
    match = { class = "com.discord.libdiscord" },
    workspace = "special:webcord silent",
	animation = "popin 75%"
})

hl.window_rule({
    match = { class = "obsidian" },
    workspace = "special:obsidian silent",
})

hl.window_rule({
    match = { title = "Beeper" },
    workspace = "special:messages silent",
})

hl.window_rule({
    match = { title = "cookie-electron" },
    workspace = "special:cookie silent",
})
