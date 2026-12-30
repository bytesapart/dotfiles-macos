local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local weather = sbar.add("item", "widgets.weather", {
  position = "right",
  padding_left = settings.paddings,
  padding_right = settings.paddings,
  update_freq = 1800,
  icon = { string = icons.weather.cloud, color = colors.grey },
  label = {
    string = "–",
    font = { family = settings.font.numbers, size = 12.0 },
  },
  popup = { align = "center" },
})

local function popup_row(title)
  return sbar.add("item", {
    position = "popup." .. weather.name,
    icon = { string = title, width = 90, align = "left" },
    label = { string = "–", width = 130, align = "right" },
  })
end

local condition_row = popup_row("Now:")
local feels_row = popup_row("Feels like:")
local humidity_row = popup_row("Humidity:")
local wind_row = popup_row("Wind:")
local sun_row = popup_row("Sun:")

-- First match wins, so the specific words come before the general ones
local kinds = {
  { "thunder", "thunder", colors.yellow },
  { "snow", "snow", colors.white },
  { "sleet", "snow", colors.white },
  { "blizzard", "snow", colors.white },
  { "ice", "snow", colors.white },
  { "heavy rain", "heavy_rain", colors.blue },
  { "torrential", "heavy_rain", colors.blue },
  { "rain", "rain", colors.blue },
  { "drizzle", "rain", colors.blue },
  { "shower", "rain", colors.blue },
  { "fog", "fog", colors.grey },
  { "mist", "fog", colors.grey },
  { "haze", "fog", colors.grey },
  { "smok", "fog", colors.grey },
  { "partly", "partly", colors.yellow },
  { "cloud", "cloud", colors.white },
  { "overcast", "cloud", colors.white },
  { "sun", "clear", colors.yellow },
  { "clear", "clear", colors.yellow },
}

local function icon_for(condition, night)
  condition = condition:lower()
  for _, kind in ipairs(kinds) do
    if condition:find(kind[1], 1, true) then
      local name = kind[2]
      if name == "clear" then name = night and "moon" or "sun" end
      if name == "partly" then name = night and "partly_night" or "partly_day" end
      return icons.weather[name], kind[3]
    end
  end
  return icons.weather.cloud, colors.white
end

local waiting = false -- for another try
local function update()
  sbar.exec("$CONFIG_DIR/items/widgets/weather.sh", function(output)
    local condition, temp, feels, humidity, wind, rise, set =
      output:match("^([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|(%d%d:%d%d)[^|]*|(%d%d:%d%d)")
    if not condition then
      -- No network: keep the last reading, and do not wait half an hour
      if not waiting then
        waiting = true
        sbar.delay(120, function()
          waiting = false
          update()
        end)
      end
      return
    end

    local now = os.date("%H:%M")
    local icon, color = icon_for(condition, now < rise or now >= set)
    weather:set({
      icon = { string = icon, color = color },
      -- "+24°C" -> "24°", "-3°C" -> "-3°"
      label = temp:gsub("^%+", ""):gsub("[CF]%s*$", ""),
    })
    condition_row:set({ label = condition })
    feels_row:set({ label = feels:gsub("^%+", "") })
    humidity_row:set({ label = humidity })
    wind_row:set({ label = wind })
    sun_row:set({ label = rise .. " – " .. set })
  end)
end

-- "forced" fires on (re)load. A `script` property does not work here: SbarLua
-- replaces it once the item subscribes to anything.
weather:subscribe({ "routine", "forced", "system_woke" }, update)

weather:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open https://wttr.in")
  else
    weather:set({ popup = { drawing = "toggle" } })
  end
end)

weather:subscribe("mouse.exited.global", function()
  weather:set({ popup = { drawing = false } })
end)

sbar.add("bracket", "widgets.weather.bracket", { weather.name }, {
  background = { color = colors.bg1 }
})

sbar.add("item", "widgets.weather.padding", {
  position = "right",
  width = settings.group_paddings,
})
