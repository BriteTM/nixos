---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "kitty"
local fileManager = "dolphin"
local menu = "rofi -show run"

---------------------
---- KEYBINDINGS ----
---------------------

local config_dir = os.getenv("HOME") .. "/.config/hypr/conf/"
package.path = config_dir .. "?.lua;" .. config_dir .. "?/init.lua;" .. package.path

require("binds")
-- require("look_and_feel")
require("animations")
require("autostart")
require("environment")
require("input")
require("decoration")
require("windowrules")
require("monitors")
