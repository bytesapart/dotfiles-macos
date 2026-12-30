local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

-- Execute the event provider binary which provides the event "cpu_update" for
-- the cpu load data, which is fired every 2.0 seconds.
sbar.exec("killall cpu_load >/dev/null; $CONFIG_DIR/helpers/event_providers/cpu_load/bin/cpu_load cpu_update 2.0")

local cpu = sbar.add("graph", "widgets.cpu" , 20, {
  position = "right",
  padding_left = settings.paddings,
  padding_right = settings.paddings,
  graph = { color = colors.blue },
  background = {
    height = 20,
    color = { alpha = 0 },
    border_color = { alpha = 0 },
    drawing = true,
  },
  icon = { string = icons.cpu, color = colors.blue },
  label = {
    string = "??%",
    font = { family = settings.font.numbers, size = 12.0 },
    -- fixed, or everything left of it moves whenever the load crosses 10%
    width = 36,
    align = "right",
  },
  popup = { align = "center" }
})

local cpu_user = sbar.add("item", {
  position = "popup." .. cpu.name,
  icon = {
    string = "User:",
    width = 100,
    align = "left"
  },
  label = {
    string = "??%",
    width = 100,
    align = "right"
  },
})

local cpu_sys = sbar.add("item", {
  position = "popup." .. cpu.name,
  icon = {
    string = "Sys:",
    width = 100,
    align = "left"
  },
  label = {
    string = "??%",
    width = 100,
    align = "right"
  },
})

local popup_open = false
local update_processes = require("helpers.process_list")(cpu, "cpu")

cpu:subscribe("cpu_update", function(env)
  if popup_open then update_processes() end
  -- Also available: env.user_load, env.sys_load
  local load = tonumber(env.total_load)
  -- A negative number would be read as a command by the bar, not as a value
  if not load or load < 0 or load > 100 then return end
  cpu:push({ load / 100. })

  local color = colors.blue
  if load > 30 then
    if load < 60 then
      color = colors.yellow
    elseif load < 80 then
      color = colors.orange
    else
      color = colors.red
    end
  end

  cpu:set({
    graph = { color = color },
    icon = { color = color },
    label = string.format("%d%%", load),
  })
  cpu_user:set({ label = env.user_load .. "%" })
  cpu_sys:set({ label = env.sys_load .. "%" })
end)

cpu:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open -a 'Activity Monitor'")
  else
    popup_open = not popup_open
    if popup_open then update_processes() end
    cpu:set({ popup = { drawing = popup_open } })
  end
end)

cpu:subscribe("mouse.exited.global", function()
  popup_open = false
  cpu:set({ popup = { drawing = false } })
end)

-- Background around the cpu item
sbar.add("bracket", "widgets.cpu.bracket", { cpu.name }, {
  background = { color = colors.bg1 }
})

-- Background around the cpu item
sbar.add("item", "widgets.cpu.padding", {
  position = "right",
  width = settings.group_paddings
})
