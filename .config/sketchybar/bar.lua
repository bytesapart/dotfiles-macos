local colors = require("colors")

-- Equivalent to the --bar domain
sbar.bar({
  height = 40,
  color = colors.bar.bg,
  padding_right = 2,
  padding_left = 2,
  -- macOS 27 draws the (auto-hidden) native menu bar as one MenuBarAgent
  -- window at layer 25 covering y=0..33; at the default level sketchybar sits
  -- underneath it and never receives clicks. topmost lifts the bar above it.
  topmost = "on",
})
