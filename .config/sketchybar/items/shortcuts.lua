local colors = require("colors")
local settings = require("settings")

-- Cheat sheet of .config/skhd/skhdrc; keep the two in step. The keys are
-- those of a US keyboard (on a German one ; is ö, ' is ä, / is -,
-- [ is ü and ] is +).
local sections = {
  { "Desktops",
    { "⌥ 1 … 0", "Go to desktop 1 to 10" },
    { "⌥ [  ]", "Previous / next desktop in use" },
    { "⌥ Tab", "Back to the last desktop" },
    { "⇧⌥ 1 … 0", "Take the window to desktop 1 to 10" },
    { "⇧⌥ P  N", "Take the window to the previous / next desktop" },
  },
  { "Windows",
    { "⌥ J K L ;", "Focus the window left / below / above / right" },
    { "⌥ H  '", "Focus the first / last window" },
    { "⇧⌥ J K L ;", "Move the window left / down / up / right" },
    { "⌃⌥ J K L ;", "Resize the window" },
    { "⇧⌥ F", "Fill the desktop, or back" },
    { "⌥ F", "Fill the area shared with its neighbour, or back" },
    { "⌥ Space", "Float, or back into the tiles" },
    { "⌥ S  V", "New window beside / below" },
  },
  { "Layout",
    { "⌃⌥ E", "Make all windows the same size" },
    { "⌃⌥ G", "Gaps on / off" },
    { "⇧⌥ S", "Side by side, or one above the other" },
    { "⇧⌥ X  Y", "Mirror the desktop" },
    { "⇧⌃ J K L ;", "Stack onto the window left / below / above / right" },
    { "⇧⌃ N  P", "Next / previous window in the stack" },
    { "⇧⌃⌥ J K L ; S", "Where the next window opens (S: stacked)" },
  },
  { "Bar",
    { "⇧⌥ Space", "Hide / show the bar" },
    { "⌥ /", "This list" },
  },
}

return function(parent)
  local function close() parent:set({ popup = { drawing = false } }) end

  local function row(icon, label)
    local item = sbar.add("item", {
      position = "popup." .. parent.name,
      icon = icon,
      label = label,
    })
    item:subscribe("mouse.clicked", close)
  end

  for _, section in ipairs(sections) do
    row({
      string = section[1],
      color = colors.accent,
      font = { style = settings.font.style_map["Heavy"], size = 13.0 },
      padding_left = 8,
    }, { drawing = false })
    for i = 2, #section do
      row({
        string = section[i][1],
        width = 130,
        align = "left",
        font = { style = settings.font.style_map["Semibold"], size = 13.0 },
        padding_left = 8,
      }, {
        string = section[i][2],
        width = 330,
        align = "left",
        color = colors.white,
        font = { style = settings.font.style_map["Regular"], size = 13.0 },
      })
    end
  end

  sbar.add("event", "toggle_shortcuts")
  parent:subscribe("toggle_shortcuts", function()
    parent:set({ popup = { drawing = "toggle" } })
  end)
  parent:subscribe("mouse.clicked", function(env)
    if env.BUTTON == "right" then
      parent:set({ popup = { drawing = "toggle" } })
    else
      close()
      sbar.exec("$CONFIG_DIR/helpers/menus/bin/menus -s 0")
    end
  end)
  parent:subscribe("mouse.exited.global", close)
end
