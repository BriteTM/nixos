local home = os.getenv("HOME")

hl.on("hyprland.start", function()
    -- Status bars, background wallpaper, notifications, and idle daemon
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaync")
	hl.exec_cmd("awww-daemon")
    hl.exec_cmd("/home/brite/.local/share/sunbird/sunbird --no-runtime %U")
end)
