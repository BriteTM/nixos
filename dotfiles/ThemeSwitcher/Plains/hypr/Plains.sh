#!/bin/bash

THEME_DIR="/home/brite/.config/ThemeSwitcher/Plains/"

#Changes Wallpaper
ln -sf "$THEME_DIR/hypr/Plains.conf" ~/.config/hypr/hyprpaper.conf
~/.config/hypr/reload-hyprpaper.sh
kitty @ set-colors --all ~/.cache/wal/colors-kitty.conf

# Changes the kitty colors
ln -sf "$THEME_DIR/colors/colors-kitty.conf" ~/.config/kitty/theme.conf
ln -sf "$THEME_DIR/colors/colors-kitty.conf" ~/.cache/wal/colors-kitty.conf

# Changes the rofi colors
ln -sf "$THEME_DIR/colors/colors-rofi-dark.rasi" ~/.cache/wal/colors-rofi-dark.rasi

# Changes the active window colors
ln -sf "$THEME_DIR/hypr/general.conf" ~/.config/hypr/conf/general.conf

# Changes Lock Screen Wallpaper
ln -sf "$THEME_DIR/Wallpaper/Wallpaper.jpg" ~/Pictures/Wallpapers/Wallpaper.jpg
