local settings = require("settings")
local colors = require("colors")

-- Bartender's "..." lives in sketchybar instead of the native menu bar
-- (which sits underneath sketchybar): clicking it opens the Bartender Bar
-- with every hidden menu bar item. Bartender's own item must stay enabled in
-- its settings (it is out of sight under sketchybar) or `toggle bartender`
-- does nothing.

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

local bartender = sbar.add("item", "widgets.bartender", {
  position = "right",
  icon = {
    string = "􀍠",
    color = colors.white,
    font = { style = settings.font.style_map["Black"], size = 14.0 },
    padding_left = 9,
    padding_right = 9,
  },
  label = { drawing = false },
  padding_left = 1,
  padding_right = 1,
  background = {
    color = colors.bg2,
    border_color = colors.black,
    border_width = 1,
  },
  click_script = "osascript -e 'tell application \"Bartender 7\" to toggle bartender' >/dev/null 2>&1 || open -a 'Bartender 7'",
})

-- Double border, matching the calendar
sbar.add("bracket", { bartender.name }, {
  background = {
    color = colors.transparent,
    height = 30,
    border_color = colors.grey,
  }
})
