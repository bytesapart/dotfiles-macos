-- App name -> glyph of sketchybar-app-font. icon_map.lua is the unchanged list
-- from the font's release (https://github.com/kvndrsslr/sketchybar-app-font);
-- update both together. Names macOS reports differently, or apps the font does
-- not know, go here.
local icons = require("helpers.icon_map")

icons["NVIDIA GeForce NOW"] = ":nvidia_geforce_now:"
icons["Shadow PC"] = ":microsoft_remote_desktop:"
icons["ShadowPCDisplay"] = ":microsoft_remote_desktop:"
icons["Calibre"] = ":apple_books:"

return icons
