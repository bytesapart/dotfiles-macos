#!/bin/sh
# Prints the reading for the SketchyBar weather widget (weather.lua). Location is auto-detected from
# IP by wttr.in; override by setting e.g. WEATHER_LOCATION="Oslo" in the
# environment sketchybar runs in (the launchd plist EnvironmentVariables).
LOC="${WEATHER_LOCATION:-}"
# Retry (the network is often not up yet after a wake or login) and keep the
# last reading on failure; the next update is 30 minutes away.
curl -sf --max-time 8 --retry 4 --retry-all-errors --retry-delay 5 \
  --retry-max-time 40 "https://wttr.in/${LOC}?format=%c+%t" 2>/dev/null
