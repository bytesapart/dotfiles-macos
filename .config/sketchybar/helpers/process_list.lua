local colors = require("colors")
local settings = require("settings")

-- Adds the five apps that use most of the "cpu" or the "memory" to the popup
-- of an item. Returns a function that updates them; call it when the popup
-- opens and while it is open.
return function(parent, kind)
  sbar.add("item", {
    position = "popup." .. parent.name,
    icon = {
      string = "Most used by",
      color = colors.accent,
      font = { style = settings.font.style_map["Heavy"], size = 13.0 },
    },
    label = { drawing = false },
  })

  local rows = {}
  for i = 1, 5 do
    rows[i] = sbar.add("item", {
      position = "popup." .. parent.name,
      icon = {
        string = "…",
        width = 140,
        align = "left",
        max_chars = 18,
        font = { style = settings.font.style_map["Regular"], size = 13.0 },
      },
      label = { string = "", width = 60, align = "right" },
      click_script = "open -a 'Activity Monitor'",
    })
  end

  local busy = false -- the one for the memory takes most of a second
  return function()
    if busy then return end
    busy = true
    sbar.exec("$CONFIG_DIR/helpers/top_processes.sh " .. kind, function(output)
      busy = false
      local i = 0
      for name, amount in tostring(output):gmatch("([^\t\n]+)\t([^\n]+)") do
        i = i + 1
        if rows[i] then rows[i]:set({ icon = name, label = amount }) end
      end
    end)
  end
end
