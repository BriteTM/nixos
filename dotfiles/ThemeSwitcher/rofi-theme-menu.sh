#!/bin/bash

# Define the directory where your themes live
THEME_DIR="$HOME/.config/ThemeSwitcher"

# Create the list of options for the menu
# We'll just list the directory names
options="Lofi\nBlack_Hole\nPlains\nHouses\nRocket\nSnow\nHail_Mary"

# Launch Rofi and capture the selection
chosen=$(echo -e "$options" | rofi -dmenu -i -p "Select Theme" -config ~/.config/rofi/config.rasi)

# Logic gate: match the selection to the script
case "$chosen" in
Lofi)
	bash "$THEME_DIR/Lofi.sh"
	;;
Snow)
	bash "$THEME_DIR/Snow.sh"
	;;
Black_Hole)
	bash "$THEME_DIR/blackholeswitcher.sh"
	;;
Plains)
	bash "$THEME_DIR/Plains.sh"
	;;
Houses)
	bash "$THEME_DIR/Houses.sh"
	;;
Rocket)
	bash "$THEME_DIR/Rocket.sh"
	;;
Hail_Mary)
	bash "$THEME_DIR/HailMary.sh"
	;;
*)
	# Exit if nothing is selected (like pressing ESC)
	exit 1
	;;
esac
