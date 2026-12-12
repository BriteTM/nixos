-- Environment.lua for Hyprland 0.57+

local home = os.getenv("HOME")

-- XDG Desktop Portal
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- QT
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

-- GTK
hl.env("GDK_SCALE", "1")

-- Mozilla
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- Cursors
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Bibata-Material-Sage")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Bibata-Material-Sage")
hl.env("XCURSOR_SIZE", "24")

-- Disable AppImageLauncher prompt
hl.env("APPIMAGELAUNCHER_DISABLE", "1")

-- Chromium / Electron Ozone Wayland backend
hl.env("OZONE_PLATFORM", "wayland")

-- Hyprshot screenshot storage path
hl.env("HYPRSHOT_DIR", home .. "/Pictures/Screenshots")

-- XWayland configuration
hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})
