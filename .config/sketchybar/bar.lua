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

-- ...which would also cover the native menu bar when it is revealed. This
-- helper hides the bar while the cursor is at the top edge (native bar
-- shows) and brings it back once the cursor is below the native bar (34pt).
sbar.exec("killall menubar_reveal >/dev/null 2>&1; $CONFIG_DIR/helpers/event_providers/menubar_reveal/bin/menubar_reveal 34 60")
