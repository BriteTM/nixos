-- Binds for Hyprland 0.57+
-- Docs: https://wiki.hypr.land/configuring/core/binds/

local mainMod = "SUPER"
local home = os.getenv("HOME")

-- Actions
hl.bind(mainMod .. " + SHIFT + L", function()
  local next_layout = (hl.get_config("general.layout") == "dwindle") and "master" or "dwindle"
  hl.config({
    general = { layout = next_layout }
  })
end)

hl.bind(mainMod .. " + n", hl.dsp.layout("swapwithmaster"))
hl.bind("CONTROL + SHIFT + ESCAPE", hl.dsp.workspace.toggle_special("task"))
hl.bind(mainMod .. " + CONTROL + SHIFT + E", hl.dsp.exec_cmd("~/.local/bin/powermenu"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(home .. "/.local/bin/hypr-switcher.sh"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(home .. "/.local/bin/hypr-summoner.sh"))
hl.bind(mainMod .. " + s", hl.dsp.workspace.toggle_special("spotify"))
hl.bind(mainMod .. " + o", hl.dsp.workspace.toggle_special("obsidian"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd(home .. "/.local/bin/hypr-mute-active.sh"))
hl.bind(mainMod .. " + ALT + c", hl.dsp.exec_cmd(home .. "/.local/bin/rofi-cursor-picker.sh"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("luciole"))

hl.bind("SHIFT + up", hl.dsp.exec_cmd("ydotool click 4"), { repeating = true })
hl.bind("SHIFT + down", hl.dsp.exec_cmd("ydotool click 5"), { repeating = true })

hl.bind(mainMod .. " + d", hl.dsp.workspace.toggle_special("webcord"))
hl.bind(mainMod .. " + CONTROL + L", hl.dsp.exit())
hl.bind(mainMod .. " + SHIFT + CONTROL + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + P", hl.dsp.window.pin())
hl.bind(mainMod .. " + SHIFT + s", hl.dsp.exec_cmd("hyprshot -m region"))
hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("hyprshot -m window"))
hl.bind("PRINT", hl.dsp.exec_cmd("hyprshot -m output"))
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("ghostty"))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(home .. "/.config/ml4w/settings/filemanager.sh"))
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({action = "toggle"}))

-- Rofi Binds
hl.bind(mainMod .. " + space", hl.dsp.exec_cmd("rofi -show drun -show-icons"))
hl.bind(mainMod .. " + SHIFT + C",
  hl.dsp.exec_cmd('rofi -show calc -modi calc -no-show-match -no-sort -calc-command "echo -n \'{result}\' | wl-copy"'))
hl.bind(mainMod .. " + SHIFT + space", hl.dsp.exec_cmd(home .. "/.config/ThemeSwitcher/rofi-theme-menu.sh"))

hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("firefox"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd(home .. "/.config/ml4w/scripts/reload-waybar.sh"))

-- Media Binds (no leading comma)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.4 @DEFAULT_AUDIO_SINK@ 5%+"),
  { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.4 @DEFAULT_AUDIO_SINK@ 5%-"),
  { repeating = true, locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 10%+"), { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 10%-"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86WLAN", hl.dsp.exec_cmd("nmcli radio wifi toggle"))
hl.bind("XF86Refresh", hl.dsp.exec_cmd("xdotool key F5"))

-- Move focus with mainMod + vim keys
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "d" }))

-- Switch workspaces with mainMod + [0-9]
for i = 1, 9 do
  hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = tostring(i) }))
end
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = "10" }))
hl.bind(mainMod .. " + m", hl.dsp.workspace.toggle_special("messages"))

-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 9 do
  hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i) }))
end
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = "10" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB and dragging
hl.bind(mainMod .. " + SHIFT + mouse:272", hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SHIFT + " .. mainMod .. " + mouse:272", hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + ALT_L", hl.dsp.window.resize(), { mouse = true })
