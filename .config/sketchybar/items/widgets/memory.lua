local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local mem = sbar.add("item", "widgets.memory", {
  position = "right",
  padding_left = settings.paddings,
  padding_right = settings.paddings,
  icon = { string = icons.memory, color = colors.blue },
  label = {
    string = "??%",
    font = { family = settings.font.numbers, size = 12.0 },
  },
  update_freq = 10,
  popup = { align = "center" },
})

local function popup_row(title)
  return sbar.add("item", {
    position = "popup." .. mem.name,
    icon = { string = title, width = 100, align = "left" },
    label = { string = "??.? GB", width = 100, align = "right" },
  })
end

local mem_pressure = popup_row("Pressure:")
local mem_used = popup_row("Used:")
local mem_wired = popup_row("Wired:")
local mem_comp = popup_row("Compressed:")

local popup_open = false
local update_processes = require("helpers.process_list")(mem, "memory")

-- macOS fills RAM with caches on purpose, so a high percentage is normal. The
-- color follows the kernel's own verdict: 1 normal, 2 warning, 4 critical.
local pressure = {
  ["1"] = { "Normal", colors.blue },
  ["2"] = { "Warning", colors.orange },
  ["4"] = { "Critical", colors.red },
}

-- Prints "<total bytes> <pressure level> <page size> <free+inactive> <wired> <compressed>"
local command = "echo $(sysctl -n hw.memsize kern.memorystatus_vm_pressure_level) $(vm_stat | awk '"
  .. "NR == 1 { for (i = 1; i <= NF; i++) if ($i == \"of\") size = $(i + 1) } "
  .. "/^Pages free/ { avail += $3 } /^Pages inactive/ { avail += $3 } "
  .. "/^Pages wired down/ { wired = $4 } /^Pages occupied by compressor/ { comp = $5 } "
  .. "END { printf \"%d %d %d %d\", size, avail, wired, comp }')"

mem:subscribe({ "routine", "forced", "system_woke" }, function()
  if popup_open then update_processes() end
  sbar.exec(command, function(output)
    local total, level, size, avail, wired, comp =
      output:match("(%d+) (%d+) (%d+) (%d+) (%d+) (%d+)")
    if not total then return end

    local function gb(bytes) return string.format("%.1f GB", bytes / 2^30) end
    local used = total - avail * size
    local state = pressure[level] or { "Unknown", colors.grey }

    mem:set({
      icon = { color = state[2] },
      label = string.format("%.0f%%", used / total * 100),
    })
    mem_pressure:set({ label = { string = state[1], color = state[2] } })
    mem_used:set({ label = gb(used) })
    mem_wired:set({ label = gb(wired * size) })
    mem_comp:set({ label = gb(comp * size) })
  end)
end)

mem:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open -a 'Activity Monitor'")
  else
    popup_open = not popup_open
    if popup_open then update_processes() end
    mem:set({ popup = { drawing = popup_open } })
  end
end)

mem:subscribe("mouse.exited.global", function()
  popup_open = false
  mem:set({ popup = { drawing = false } })
end)

sbar.add("bracket", "widgets.memory.bracket", { mem.name }, {
  background = { color = colors.bg1 },
})

sbar.add("item", "widgets.memory.padding", {
  position = "right",
  width = settings.group_paddings,
})
