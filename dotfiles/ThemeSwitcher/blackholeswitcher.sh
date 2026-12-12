#!/bin/bash

THEME_DIR="/home/brite/.config/ThemeSwitcher/Black_Hole/"

# Changes Wallpaper
ln -sf "$THEME_DIR/hypr/BlackHole.conf" ~/.config/hypr/hyprpaper.conf
~/.config/hypr/reload-hyprpaper.sh

# Changes the kitty colors
ln -sf "$THEME_DIR/colors-kitty.conf" ~/.config/kitty/theme.conf

# Changes the rofi colors
ln -sf "$THEME_DIR/colors/colors-rofi-dark.rasi" ~/.cache/wal/colors-rofi-dark.rasi

# Changes the Active Window Color
ln -sf ~/.config/ThemeSwitcher/Black_Hole/hypr/BlackHole.lua ~/.config/hypr/conf/current_theme.lua

# Changes Waybar Colors
ln -sf "$THEME_DIR/colors/colors-waybar.css" ~/.config/waybar
~/.config/ml4w/scripts/reload-waybar.sh
