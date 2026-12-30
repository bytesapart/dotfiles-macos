local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

local battery = sbar.add("item", "widgets.battery", {
  position = "right",
  padding_left = settings.paddings,
  padding_right = settings.paddings,
  icon = {
    font = {
      style = settings.font.style_map["Regular"],
      size = 19.0,
    }
  },
  label = { font = { family = settings.font.numbers, size = 12.0 } },
  update_freq = 180,
  popup = { align = "center" }
})

local function popup_row(title)
  return sbar.add("item", {
    position = "popup." .. battery.name,
    icon = { string = title, width = 100, align = "left" },
    label = { string = "–", width = 130, align = "right" },
  })
end

local remaining_time = popup_row("Time remaining:")
local charger = popup_row("Charger:")
local power_use = popup_row("Power use:")
local health = popup_row("Health:")

battery:subscribe({"routine", "power_source_change", "system_woke"}, function()
  sbar.exec("pmset -g batt", function(batt_info)
    local icon = "!"
    local label = "?"

    local found, _, charge = batt_info:find("(%d+)%%")
    if found then
      charge = tonumber(charge)
      label = charge .. "%"
    end

    local color = colors.green
    local charging, _, _ = batt_info:find("AC Power")

    if charging then
      icon = icons.battery.charging
    else
      if found and charge > 80 then
        icon = icons.battery._100
      elseif found and charge > 60 then
        icon = icons.battery._75
      elseif found and charge > 40 then
        icon = icons.battery._50
      elseif found and charge > 20 then
        icon = icons.battery._25
        color = colors.orange
      else
        icon = icons.battery._0
        color = colors.red
      end
    end

    local lead = ""
    if found and charge < 10 then
      lead = "0"
    end

    battery:set({
      icon = {
        string = icon,
        color = color
      },
      label = { string = lead .. label },
    })
  end)
end)

local function show_details()
  sbar.exec("pmset -g batt", function(batt_info)
    local found, _, remaining = batt_info:find(" (%d+:%d+) remaining")
    local title, label = "Time remaining:", found and remaining .. "h" or "No estimate"
    if batt_info:find("; charged") then
      title, label = "Battery:", "Full"
    elseif batt_info:find("; charging") or batt_info:find("; finishing charge") then
      title = "Until full:"
    elseif batt_info:find("AC Power") then
      title, label = "Battery:", "Not charging"
    end
    remaining_time:set({ icon = title, label = label })
  end)

  -- What the whole Mac draws, and what the charger can give (the list also has
  -- entries of 0 W)
  sbar.exec([[ioreg -rn AppleSmartBattery | grep -oE '"(SystemLoad|Watts)"=[0-9]+']], function(output)
    local watts = 0
    for value in output:gmatch('"Watts"=(%d+)') do watts = math.max(watts, tonumber(value)) end
    local load = tonumber(output:match('"SystemLoad"=(%d+)') or 0)
    charger:set({ label = watts > 0 and watts .. " W" or "None" })
    power_use:set({ label = load > 0 and string.format("%.0f W", load / 1000) or "–" })
  end)

  -- The same health as in System Settings
  sbar.exec("system_profiler SPPowerDataType", function(output)
    local percent, cycles = output:match("Maximum Capacity: (%d+)%%"), output:match("Cycle Count: (%d+)")
    if percent and cycles then
      health:set({ label = percent .. "%, " .. cycles .. " cycles" })
    end
  end)
end

battery:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open 'x-apple.systempreferences:com.apple.Battery-Settings.extension'")
    return
  end
  local drawing = battery:query().popup.drawing
  battery:set({ popup = { drawing = "toggle" } })
  if drawing == "off" then show_details() end
end)

battery:subscribe("mouse.exited.global", function()
  battery:set({ popup = { drawing = false } })
end)

sbar.add("bracket", "widgets.battery.bracket", { battery.name }, {
  background = { color = colors.bg1 }
})

sbar.add("item", "widgets.battery.padding", {
  position = "right",
  width = settings.group_paddings
})
