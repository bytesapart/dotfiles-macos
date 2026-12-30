local settings = {
  paddings = 3,
  group_paddings = 4,

  icons = "sf-symbols", -- alternatively available: NerdFont

  -- This is a font configuration for SF Pro and SF Mono (installed manually)
  font = require("helpers.default_font"),

  -- Alternatively, this is a font config for JetBrainsMono Nerd Font
  -- font = {
  --   text = "JetBrainsMono Nerd Font", -- Used for text
  --   numbers = "JetBrainsMono Nerd Font", -- Used for numbers
  --   style_map = {
  --     ["Regular"] = "Regular",
  --     ["Semibold"] = "Medium",
  --     ["Bold"] = "SemiBold",
  --     ["Heavy"] = "Bold",
  --     ["Black"] = "ExtraBold",
  --   },
  -- },
}

-- The notch of the built-in display hides whatever is drawn behind it. Its left
-- edge in points, minus a small margin, scales with the display resolution
-- (663.5 at the default 1512 points; the right edge is at 848.5, and the
-- widgets are sized to end before it). The built-in display is assumed to be
-- the narrowest one. Returns whether anything changed.
function settings.update_notch()
  local narrowest
  local ok, displays = pcall(sbar.query, "displays")
  -- Without an answer in time this is not a table; assume the default then
  for _, display in ipairs(ok and type(displays) == "table" and displays or {}) do
    local w = display.frame and tonumber(display.frame.w)
    if w and (not narrowest or w < narrowest) then narrowest = w end
  end
  if not narrowest and settings.notch then return false end
  local scale = (narrowest or 1512) / 1512
  local left = math.floor(663 * scale) - 6
  local changed = not settings.notch or settings.notch.left ~= left
  settings.notch = { left = left }
  return changed
end
settings.update_notch()

return settings
