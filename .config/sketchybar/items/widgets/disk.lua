local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

-- Free space on the startup disk
local disk = sbar.add("item", "widgets.disk", {
  position = "right",
  padding_left = settings.paddings,
  padding_right = settings.paddings,
  icon = { string = icons.disk, color = colors.blue },
  label = {
    string = "??G",
    font = { family = settings.font.numbers, size = 12.0 },
  },
  update_freq = 60,
  popup = { align = "center" },
})

local function popup_row(title)
  return sbar.add("item", {
    position = "popup." .. disk.name,
    icon = { string = title, width = 100, align = "left" },
    label = { string = "???", width = 120, align = "right" },
  })
end

local disk_free = popup_row("Free:")
local disk_used = popup_row("Used:")
local disk_swap = popup_row("Swap files:")
local disk_total = popup_row("Total:")

-- Swap is on a volume of its own that shares the space of the disk. Prints
-- "<total> <free> <swap>" in KB; the total minus the free space is what all
-- volumes together (data, macOS, swap) use.
local command = "df -k /System/Volumes/Data /System/Volumes/VM"
  .. " | awk 'NR == 2 { total = $2; free = $4 } NR == 3 { swap = $3 }"
  .. " END { print total, free, swap }'"

disk:subscribe({ "routine", "forced", "system_woke" }, function()
  sbar.exec(command, function(output)
    local total, free, swap = output:match("(%d+) (%d+) (%d+)")
    if not total or tonumber(total) == 0 then return end

    -- Decimal, like Finder. Finder counts space it could still clear as free,
    -- so it shows somewhat more.
    local function gb(kb) return kb * 1024 / 1e9 end
    local color = colors.blue
    if gb(free) < 10 then
      color = colors.red
    elseif gb(free) < 30 then
      color = colors.orange
    end

    disk:set({ icon = { color = color }, label = string.format("%.0fG", gb(free)) })
    disk_free:set({ label = { string = string.format("%.1f GB", gb(free)), color = color } })
    disk_used:set({
      label = string.format("%.0f GB (%.0f%%)", gb(total - free), (total - free) / total * 100),
    })
    disk_swap:set({ label = string.format("%.1f GB", gb(swap)) })
    disk_total:set({ label = string.format("%.0f GB", gb(total)) })
  end)
end)

disk:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open 'x-apple.systempreferences:com.apple.settings.Storage'")
  else
    disk:set({ popup = { drawing = "toggle" } })
  end
end)

disk:subscribe("mouse.exited.global", function()
  disk:set({ popup = { drawing = false } })
end)

-- Last widget before the notch, so no padding item after it
sbar.add("bracket", "widgets.disk.bracket", { disk.name }, {
  background = { color = colors.bg1 },
})
