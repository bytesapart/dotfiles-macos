local colors = require("colors")
local settings = require("settings")

local weather = sbar.add("item", "widgets.weather", {
  position = "right",
  update_freq = 1800,
  icon = {
    string = "☀",
    font = {
      family = settings.font.text,
      style = settings.font.style_map["Regular"],
      size = 14.0,
    },
  },
  label = {
    string = "...",
    font = {
      family = settings.font.numbers,
      style = settings.font.style_map["Bold"],
      size = 9.0,
    },
    color = colors.white,
  },
  padding_right = settings.paddings + 6,
})

weather:subscribe("mouse.clicked", function(_)
  sbar.exec("open https://wttr.in")
end)

-- "forced" fires on (re)load. A `script` property does not work here: SbarLua
-- replaces it once the item subscribes to anything.
weather:subscribe({ "routine", "forced", "system_woke" }, function()
  sbar.exec("$CONFIG_DIR/items/widgets/weather.sh", function(output)
    local reading = output:gsub("%s+$", "")
    if reading ~= "" then
      weather:set({ label = reading })
    end
  end)
end)

sbar.add("bracket", "widgets.weather.bracket", { weather.name }, {
  background = { color = colors.bg1 }
})

sbar.add("item", "widgets.weather.padding", {
  position = "right",
  width = settings.group_paddings,
})
