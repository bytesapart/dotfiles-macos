-- Loads the SketchyBar config with a stand-in for `sbar`, replays events and
-- checks what the items show. Nothing on screen changes.
-- usage: lua scripts/tests/bar.lua [config directory]
local dir = arg[1] or ".config/sketchybar"
package.path = dir .. "/?.lua;" .. dir .. "/?/init.lua;" .. package.path

-- Stand-in ------------------------------------------------------------------
local items = {}          -- [name] = item
local subscriptions = {}  -- { item, event, callback }
local commands = {}       -- { command, callback } given to sbar.exec
local messages = 0        -- number of :set() and sbar.set() calls
local delayed             -- last function given to sbar.delay
local delayed_for         -- and after how many seconds it should run

local function merge(into, new)
  for key, value in pairs(new) do
    if type(value) == "table" and type(into[key]) == "table" then
      merge(into[key], value)
    else
      into[key] = value
    end
  end
end

-- label = "text" is short for label = { string = "text" }
local function expand(props)
  for _, key in ipairs({ "label", "icon" }) do
    if props[key] ~= nil and type(props[key]) ~= "table" then
      props[key] = { string = props[key] }
    end
  end
  return props
end

local function nothing() end
sbar = {
  exec = function(command, callback) commands[#commands + 1] = { command, callback } end,
  delay = function(seconds, callback) delayed, delayed_for = callback, seconds end,
  animate = function(_, _, callback) callback() end,
  query = function(what) return what end,
  begin_config = nothing, end_config = nothing, event_loop = nothing,
  bar = nothing, default = nothing, trigger = nothing, remove = nothing,
}

function sbar.set(name, props)
  messages = messages + 1
  if name:sub(1, 1) ~= "/" then return merge(items[name].props, expand(props)) end
  local pattern = "^" .. name:sub(2, -2):gsub("\\%.", "%%.") .. "$"
  for item_name, item in pairs(items) do
    if item_name:match(pattern) then merge(item.props, expand(props)) end
  end
end

local unnamed = 0
function sbar.add(kind, a, b, c)
  if kind == "event" then return end
  local name, props = a, c or b
  if type(a) ~= "string" then
    unnamed = unnamed + 1
    name = "item_" .. unnamed
    props = type(a) == "table" and kind ~= "bracket" and a or b
  end
  local item = { name = name, props = expand(props or {}) }
  items[name] = item
  function item:set(new) messages = messages + 1; merge(self.props, expand(new)) end
  function item:push(values) self.pushed = values end
  function item:query() return { popup = { drawing = "off" } } end
  -- Like the real one: a second subscription to an event replaces the first
  function item:subscribe(events, callback)
    for _, event in ipairs(type(events) == "table" and events or { events }) do
      local known
      for _, s in ipairs(subscriptions) do
        if s[1] == item and s[2] == event then s[3], known = callback, true end
      end
      if not known then subscriptions[#subscriptions + 1] = { item, event, callback } end
    end
  end
  return item
end
package.loaded.sketchybar = sbar

-- Helpers -------------------------------------------------------------------
local failures = 0
local function check(good, what)
  print((good and "  pass  " or "  FAIL  ") .. what)
  if not good then failures = failures + 1 end
end

-- Send an event to all items, or only to the one with that name
local function fire(event, env, name)
  for _, s in ipairs(subscriptions) do
    if s[2] == event and (not name or s[1].name == name) then
      local fine, message = pcall(s[3], env or {})
      if not fine then check(false, event .. " for " .. s[1].name .. ": " .. tostring(message)) end
    end
  end
end

local function click(name, button) fire("mouse.clicked", { BUTTON = button or "left" }, name) end
local function props(name) return items[name].props end
local function text(name) return props(name).label.string end

-- Answer the waiting commands that contain `part`; returns the last one
local function answer(part, output)
  local found
  local waiting = commands
  commands = {} -- the answers may cause new ones
  for _, command in ipairs(waiting) do
    if command[1]:find(part, 1, true) then
      found = command[1]
      if command[2] and output then command[2](output) end
    end
  end
  return found
end

local desktops = 16
local function shown()
  local list = {}
  for i = 1, desktops do
    if props("space." .. i).drawing then list[#list + 1] = i end
  end
  return table.concat(list, " ")
end
local function focus(n)
  for i = 1, desktops do
    fire("space_change", { SELECTED = tostring(i == n), SID = i }, "space." .. i)
  end
end
local function windows(desktop, apps)
  local count = {}
  for _, app in ipairs(apps) do count[app] = 1 end
  fire("space_windows_change", { INFO = { space = desktop, apps = count } })
end

assert(loadfile(dir .. "/init.lua"))()
check(answer("bin/stay_responsive"), "the bar asks to stay quick in Game Mode")
local settings, icons, colors = require("settings"), require("icons"), require("colors")

-- Desktops ------------------------------------------------------------------
-- Width of the list in points as measured on screen, generously rounded
local function list_width()
  local sum = 46 + 34
  for i = 1, desktops do
    local p = props("space." .. i)
    if p.drawing then
      local _, count = p.label.string:gsub(":[%w_]+:", "")
      if p.label.drawing == false then count = 0 elseif count == 0 then count = 1 end
      sum = sum + (count == 0 and 36 or 39 + 21.3 * count) + (i > 9 and 9 or 0)
    end
  end
  local app = props("front_app")
  return sum + (app.drawing ~= false and app.label.max_chars * 8.5 or 0)
end
local function fits() return list_width() <= settings.notch.left end

local many = { "Safari", "Firefox", "kitty", "Mail", "Music", "Notes" }
focus(2)
windows(1, { "Finder" }); windows(2, { "Orca", "Muse" }); windows(3, { "kitty" })
windows(5, {}); windows(6, {})
check(shown() == "1 2 3", "empty desktops are hidden: " .. shown())
focus(5)
check(shown() == "1 2 3 5", "except the current one: " .. shown())
focus(11); windows(11, { "GeForceNOW" })
check(shown() == "1 2 3 11", "an 11th, full-screen one is shown: " .. shown())
windows(17, { "X" }); windows(40, { "X" }) -- must not raise an error
windows(2, {}); focus(3); windows(11, {})
check(shown() == "1 3", "emptied desktops disappear: " .. shown())

windows(1, many)
local label = text("space.1")
for _ = 1, 20 do windows(1, many) end
check(text("space.1") == label, "the icons keep their order")
for i = 1, 9 do windows(i, many) end
check(fits(), "9 busy desktops end before the notch: " .. list_width())
for i = 10, 14 do windows(i, many) end
check(fits(), "14 busy desktops end before the notch: " .. list_width())

commands = {}
fire("space_change", {}); answer("query --spaces", "")
check(shown():find("14"), "no answer from yabai changes nothing")
fire("space_change", {}); answer("query --spaces", ('{"index":1}'):rep(9, ","))
check(shown() == "1 2 3 4 5 6 7 8 9", "closed desktops are forgotten: " .. shown())
for i = 4, 9 do windows(i, {}) end
check(fits() and props("front_app").drawing, "3 busy desktops leave room for the app name")

local before = messages
windows(1, many)
check(messages == before, "nothing is sent when nothing changed")
focus(1); before = messages; focus(3)
check(messages - before <= 8, "a desktop switch sends few messages: " .. messages - before)

for i = 1, desktops do windows(i, (i == 2 or i == 5 or i == 9) and { "Finder" } or {}) end
focus(5)
local function target()
  local command = answer("--focus")
  return command and command:match("%-%-focus (%d+)") or "-"
end
local steps = {}
commands = {}
for _, step in ipairs({ "1", "1", "1", "-1", "-1" }) do
  fire("cycle_desktop", { STEP = step })
  steps[#steps + 1] = target()
end
check(table.concat(steps, " ") == "9 2 5 2 9", "stepping through them: " .. table.concat(steps, " "))
steps = {}
for _, delta in ipairs({ -3, -3, 3 }) do
  fire("mouse.scrolled", { INFO = { delta = delta } }, "space.5")
  steps[#steps + 1] = target()
  if #steps == 2 then delayed() end
end
check(table.concat(steps, " ") == "2 - 9", "scrolling, one step per flick: " .. table.concat(steps, " "))

local function clicked(desktop, button)
  commands = {}
  fire("mouse.clicked", { BUTTON = button, SID = tostring(desktop) }, "space." .. desktop)
  return (answer("yabai -m space") or "nothing"):gsub("yabai %-m space ", "")
end
check(clicked(5, "left") == "--focus 5", "a click goes to a desktop")
check(clicked(5, "right") == "nothing", "a right-click keeps one with windows")
check(clicked(3, "right") == "--destroy 3", "a right-click removes an empty one")

-- App menus -----------------------------------------------------------------
fire("swap_menus_and_spaces")
check(shown() == "" and props("front_app").drawing == false, "menus replace desktops and app name")
windows(4, { "kitty" })
check(shown() == "", "a new window does not bring the desktops back")
fire("front_app_switched", { INFO = "Xcode" })
local menus = "Xcode File Edit View Find Navigate Editor Product Debug Integrate Window Help"
answer("menus -l", (menus:gsub(" ", "\n")))
local width = 46 + 34
for i = 1, 12 do
  local p = props("menu." .. i)
  width = width + p.padding_left + p.padding_right + p.label.padding_left + p.label.padding_right
    + #p.label.string * (p.label.font.size == 13 and 7.3 or 6.8)
end
check(width <= settings.notch.left, "the menus of Xcode end before the notch: " .. math.floor(width))
check(not props("menu.13").drawing, "no more menus than the app has")
fire("swap_menus_and_spaces")
check(shown():find("4") and not props("menu.1").drawing, "desktops are back")

-- Widgets -------------------------------------------------------------------
fire("cpu_update", { total_load = "42", user_load = "30", sys_load = "12" })
for _, bad in ipairs({ "-1884881472", "101", "junk" }) do
  fire("cpu_update", { total_load = bad, user_load = "0", sys_load = "0" })
end
check(text("widgets.cpu") == "42%" and items["widgets.cpu"].pushed[1] == 0.42, "impossible CPU loads are ignored")

local function run(command)
  local pipe = io.popen(command)
  local output = pipe:read("a")
  pipe:close()
  return output
end
for _, name in ipairs({ "memory", "disk" }) do -- their real commands, on this Mac
  commands = {}
  fire("forced", { SENDER = "forced" }, "widgets." .. name)
  local command = commands[#commands]
  command[2](run(command[1]))
  local value = text("widgets." .. name)
  check(value:match("^%d+[%%G]$"), name .. ": " .. value)
  command[2]("garbage")
  check(text("widgets." .. name) == value, name .. ": a bad answer keeps the last value")
end

do -- free space over time: { minutes to wait, GB free, expected label and change, filling up? }
  local real_time, now = os.time, 1700000000
  os.time = function(...) if ... then return real_time(...) end return now end
  local function row(title)
    for _, item in pairs(items) do
      if item.props.icon and item.props.icon.string == title then return item.props.label.string end
    end
  end
  for _, step in ipairs({
    { 60, 50.0, "50G", "–" },
    { 1, 50.2, "50G", "+0.2 GB" },
    { 4, 46.0, "46G", "-4.0 GB", true },
    { 4, 45.9, "46G", "-4.1 GB" },  -- slower: not full within the hour
    { 4, 45.9, "46G", "-0.1 GB" },   -- the drop is more than ten minutes ago
    { 60, 20.0, "20G", "–" },       -- not measured for an hour
    { 1, 19.8, "20G", "-0.2 GB" },  -- too little to mean anything
  }) do
    now = now + step[1] * 60
    commands = {}
    fire("routine", { SENDER = "routine" }, "widgets.disk")
    commands[1][2](("%.0f %.0f 0"):format(494e9 / 1024, step[2] * 1e9 / 1024))
    local arrow = props("widgets.disk").icon.string ~= require("icons").disk
    check(text("widgets.disk") == step[3] and row("Last 10 min:") == step[4] and arrow == (step[5] or false),
      ("disk at %.1f GB: %s, %s%s"):format(step[2], text("widgets.disk"), row("Last 10 min:"), arrow and ", arrow" or ""))
  end
  os.time = real_time
end

do -- the battery's popup, with the real commands and then with made-up answers
  local function row(...)
    for _, item in pairs(items) do
      for _, title in ipairs({ ... }) do
        if item.props.icon and item.props.icon.string == title then return item.props.label.string end
      end
    end
  end
  commands = {}
  click("widgets.battery")
  local asked = commands
  for _, command in ipairs(asked) do command[2](run(command[1])) end
  check(row("Charger:"):match("^%d+ W$") or row("Charger:") == "None", "battery: charger " .. row("Charger:"))
  check(row("Power use:"):match("^%d+ W$"), "battery: power use " .. row("Power use:"))
  check(row("Health:"):match("^%d+%%, %d+ cycles$"), "battery: health " .. row("Health:"))
  asked[1][2]("Now drawing from 'Battery Power'\n -InternalBattery-0\t62%; discharging; 3:41 remaining present: true")
  asked[2][2]('"Watts"=0\n"SystemLoad"=11840\n')
  asked[3][2]("garbage")
  check(row("Time remaining:") == "3:41h" and row("Charger:") == "None" and row("Power use:") == "12 W",
    "battery: without a charger")
  check(row("Health:"):match("cycles$"), "battery: a bad answer keeps the last health")
  fire("mouse.exited.global")
  check(props("widgets.battery").popup.drawing == false, "battery: the popup closes when the pointer leaves")
end

commands = {}
click("widgets.cpu")
answer("top_processes.sh cpu", "Orca\t120%\nGoogle Chrome\t9%\n")
local listed
for _, item in pairs(items) do
  if item.props.icon and item.props.icon.string == "Orca" then listed = item.props.label.string end
end
check(listed == "120%" and props("widgets.cpu").popup.drawing == true, "the CPU popup lists the busiest apps")
local function updates_list()
  fire("cpu_update", { total_load = "42", user_load = "30", sys_load = "12" })
  return answer("top_processes.sh cpu", "Orca\t120%\n") ~= nil
end
check(updates_list(), "and updates them while it is open")
click("widgets.cpu")
check(not updates_list(), "but not after a click closed it")
click("widgets.cpu"); answer("top_processes.sh cpu", "")
fire("mouse.exited.global")
check(not updates_list(), "nor after the pointer left it")

fire("network_update", { upload = "000 Bps", download = "999MBps" })
check(text("widgets.wifi1") == "0 B" and text("widgets.wifi2") == "999 MB", "network speeds")

-- Names from outside must reach a program as they are, not be run by the shell
local hostile = [[Bob's "Cafe" $(echo ran) `echo ran` \\]]
local query = sbar.query
sbar.query = function() return { label = { value = hostile } } end
commands = {}
for name, item in pairs(items) do
  if item.props.icon and item.props.icon.string == "Hostname:" then
    fire("mouse.clicked", { NAME = name, BUTTON = "left" }, name)
  end
end
sbar.query = query
local copy = answer("pbcopy")
check(copy and run((copy:gsub("| pbcopy", ""))) == hostile, "copying from the Wi-Fi popup is exact")

click("widgets.volume")
answer("SwitchAudioSource -t output -c", "Speakers\n")
answer("SwitchAudioSource -a", "Speakers\n" .. hostile .. "\n")
local choose = props("volume.device.1").click_script:gsub("&&.*", ""):gsub("SwitchAudioSource %-s", "printf %%s")
check(text("volume.device.0") == "Speakers" and run(choose) == hostile, "so is choosing an audio device")
local function weather(condition, temperature, sunset)
  fire("forced", { SENDER = "forced" }, "widgets.weather")
  answer("weather.sh", condition .. "|" .. temperature .. "|+29°C|44%|↙5km/h|00:00:00|" .. sunset)
  return props("widgets.weather").icon.string
end
for condition, icon in pairs({
  ["Smoky haze"] = "fog", ["Mist"] = "fog", ["Partly cloudy"] = "partly_day", ["Sunny"] = "sun",
  ["Overcast"] = "cloud", ["Patchy light rain with thunder"] = "thunder", ["Light drizzle"] = "rain",
  ["Heavy rain at times"] = "heavy_rain", ["Moderate snow"] = "snow", ["Ice pellets"] = "snow",
  ["Something new"] = "cloud",
}) do
  if weather(condition, "+24°C", "23:59:59") ~= icons.weather[icon] then
    check(false, "weather icon for " .. condition)
  end
end
check(weather("Clear", "-3°C", "00:00:00") == icons.weather.moon, "a clear night shows the moon")
delayed, delayed_for = nil, nil
fire("forced", { SENDER = "forced" }, "widgets.weather")
answer("weather.sh", "Unknown location; please try")
check(text("widgets.weather") == "-3°", "a failed fetch keeps the last weather")
fire("system_woke", { SENDER = "system_woke" }, "widgets.weather")
local retry = delayed
delayed = nil
answer("weather.sh", "")
check(retry and delayed_for == 120 and not delayed, "and there is one new try, in two minutes")
retry()
answer("weather.sh", "Sunny|+21°C|+21°C|44%|↙5km/h|00:00:00|23:59:59")
check(text("widgets.weather") == "21°", "which shows the weather")
fire("forced", { SENDER = "forced" }, "widgets.weather")
answer("weather.sh", "")
check(delayed ~= nil, "and it can try again later")
weather("Clear", "-3°C", "00:00:00")

local function song(state) return { INFO = { ["Player State"] = state, Name = "Song", Artist = "Band" } } end
fire("spotify_change", song("Playing"))
check(props("media").drawing and props("widgets.weather").drawing == false
  and props("widgets.weather.bracket").drawing == false, "the cover replaces the weather")
fire("spotify_change", song("Paused"))
check(not props("media").drawing and props("widgets.weather").drawing, "until the music pauses")

-- Calendar, compared with `cal` ---------------------------------------------
local function grid()
  local rows = {}
  for week = 1, 6 do
    local row = {}
    for day = 1, 7 do
      local p = props("calendar.day." .. week .. "." .. day).label
      row[day] = p.color == colors.bg2 and "  " or ("%2s"):format(p.string)
    end
    rows[week] = table.concat(row, " ")
  end
  return (text("calendar.title") .. "\n" .. table.concat(rows, "\n")):gsub("%s+\n", "\n"):gsub("%s+$", "")
end
local function month(offset)
  local now = os.date("*t")
  local time = os.time({ year = now.year, month = now.month + offset, day = 1, hour = 12 })
  local rows = {}
  for line in run(os.date("cal %m %Y", time)):gsub("_\8", ""):gmatch("[^\n]+") do
    if line:match("%d") and not line:match("%a") then rows[#rows + 1] = line:gsub("%s+$", "") end
  end
  return os.date("%B %Y\n", time) .. table.concat(rows, "\n")
end

fire("forced", { SENDER = "forced" }, "widgets.calendar")
check(text("widgets.calendar"):match("^%d%d:%d%d$") and props("widgets.calendar").icon.string,
  "date and time are shown after a reload")
do -- the clock is refreshed every 30 s: it has to plan the change of minute itself
  local real_time, wrong = os.time, {}
  for second = 0, 59 do
    os.time = function(...) if ... then return real_time(...) end return 1700000040 + second end
    delayed, delayed_for = nil, nil
    fire("routine", { SENDER = "routine" }, "widgets.calendar")
    local planned = delayed and second + delayed_for
    if planned ~= (second >= 30 and 60 or nil) then wrong[#wrong + 1] = second end
  end
  os.time = real_time
  check(#wrong == 0, "the clock changes on the minute" .. (wrong[1] and ", not from second " .. wrong[1] or ""))
end
click("widgets.calendar")
check(grid() == month(0), "the calendar opens on this month")
local wrong = 0
for i = 1, 14 do click("calendar.next"); if grid() ~= month(i) then wrong = wrong + 1 end end
for i = 13, -14, -1 do click("calendar.previous"); if grid() ~= month(i) then wrong = wrong + 1 end end
check(wrong == 0, "42 steps through the months match `cal`")
click("widgets.calendar")
local today = {}
for week = 1, 6 do
  for day = 1, 7 do
    local p = props("calendar.day." .. week .. "." .. day).label
    if p.background.color == colors.accent then today[#today + 1] = tonumber(p.string) end
  end
end
check(#today == 1 and today[1] == os.date("*t").day, "only today is highlighted")

-- Notch -----------------------------------------------------------------------
sbar.query = function() return { { frame = { w = 2560.0 } }, { frame = { w = 1800.0 } } } end
check(settings.update_notch() and settings.notch.left == 783, "the notch follows the resolution")
sbar.query = function(what) return what end -- what a timeout looks like
check(not settings.update_notch() and settings.notch.left == 783, "and is kept without an answer")

-- Everything else must at least not raise an error
fire("routine"); fire("system_woke"); fire("wifi_change"); fire("power_source_change")
fire("volume_change", { INFO = "19" }); fire("toggle_shortcuts"); fire("mouse.exited.global")

print(failures == 0 and "bar: all passed" or "bar: " .. failures .. " FAILED")
os.exit(failures == 0)
