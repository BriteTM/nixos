#!/bin/bash

THEME_DIR="/home/brite/.config/ThemeSwitcher/Houses/"

#Changes Wallpaper
ln -sf "$THEME_DIR/hypr/Houses.conf" ~/.config/hypr/hyprpaper.conf
~/.config/hypr/reload-hyprpaper.sh
kitty @ set-colors --all ~/.cache/wal/colors-kitty.conf

# Changes the kitty colors
ln -sf "$THEME_DIR/colors/colors-kitty.conf" ~/.config/kitty/theme.conf
ln -sf "$THEME_DIR/colors/colors-kitty.conf" ~/.cache/wal/colors-kitty.conf

# Changes the rofi colors
ln -sf "$THEME_DIR/colors/colors-rofi-dark.rasi" ~/.cache/wal/colors-rofi-dark.rasi

# Changes the active window colors
ln -sf ~/.config/ThemeSwitcher/Houses/hypr/Houses.lua ~/.config/hypr/conf/current_theme.lua

# Changes Lock Screen Wallpaper
ln -sf "$THEME_DIR/Wallpaper/Wallpaper.png" ~/Pictures/Wallpapers/Wallpaper.jpg

# Changes Waybar Colors
ln -sf "$THEME_DIR/colors/colors-waybar.css" ~/.config/waybar
~/.config/ml4w/scripts/reload-waybar.sh
