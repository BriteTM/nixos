#!/bin/bash

THEME_DIR="/home/brite/.config/ThemeSwitcher/Lofi/"

#Changes Wallpaper
ln -sf "$THEME_DIR/hypr/CatTheme.conf" ~/.config/hypr/hyprpaper.conf
~/.config/hypr/reload-hyprpaper.sh
kitty @ set-colors --all ~/.cache/wal/colors-kitty.conf

# Changes the kitty colors
ln -sf "$THEME_DIR/colors/colors-kitty.conf" ~/.config/kitty/theme.conf

# Changes the rofi colors
ln -sf "$THEME_DIR/colors/colors-rofi-dark.rasi" ~/.cache/wal/colors-rofi-dark.rasi

# Changes the active window colors
ln -sf "~/.config/ThemeSwitcher/Lofi/hypr/Lofi.lua" ~/.config/hypr/conf/current_theme.lua

# Changes Lock Screen Wallpaper
ln -sf ~/.config/ThemeSwitcher/Lofi/hypr/Lofi.lua ~/.config/hypr/conf/current_theme.lua

# Changes Waybar Colors
ln -sf "$THEME_DIR/colors/colors-waybar.css" ~/.config/waybar
~/.config/ml4w/scripts/reload-waybar.sh
