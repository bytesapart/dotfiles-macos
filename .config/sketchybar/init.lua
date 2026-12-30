-- Require the sketchybar module
sbar = require("sketchybar")

-- Set the bar name, if you are using another bar instance than sketchybar
-- sbar.set_bar_name("bottom_bar")

-- Keep clicks quick while a game runs in full screen
sbar.exec("killall stay_responsive >/dev/null 2>&1; exec $CONFIG_DIR/helpers/event_providers/stay_responsive/bin/stay_responsive")

-- Asks the bar for the display size, so load it before the messages are bundled
require("settings")

-- Bundle the entire initial configuration into a single message to sketchybar
sbar.begin_config()
require("bar")
require("default")
require("items")
sbar.end_config()

-- Run the event loop of the sketchybar module (without this there will be no
-- callback functions executed in the lua module)
sbar.event_loop()
