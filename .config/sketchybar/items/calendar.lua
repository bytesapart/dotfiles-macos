local settings = require("settings")
local colors = require("colors")
local icons = require("icons")

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

local cell = { width = 30, height = 24 }
local rows = 8 -- month name, weekday names, six weeks
local popup_height = rows * cell.height + 18

local cal = sbar.add("item", "widgets.calendar", {
  icon = {
    color = colors.white,
    padding_left = 8,
    font = {
      style = settings.font.style_map["Black"],
      size = 12.0,
    },
  },
  label = {
    color = colors.white,
    padding_right = 8,
    width = 49,
    align = "right",
    font = { family = settings.font.numbers },
  },
  position = "right",
  update_freq = 30,
  padding_left = 1,
  padding_right = 1,
  background = {
    color = colors.bg2,
    border_color = colors.black,
    border_width = 1
  },
  popup = { align = "right", horizontal = true, height = popup_height },
})

-- Double border for calendar using a single item bracket
sbar.add("bracket", { cal.name }, {
  background = {
    color = colors.transparent,
    height = 30,
    border_color = colors.grey,
  }
})

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

-- Month view. A label cannot contain line breaks and a popup is either one row
-- or one column, so the grid is a single row of columns: the items of a column
-- all have width 0, except the last one, and differ in their y_offset. The bar
-- gives every item the full popup height for clicks, which is why the arrows
-- have a column of their own.
local function row_offset(row)
  return math.floor((rows / 2 - row + 0.5) * cell.height)
end

local function arrow(name, icon)
  return sbar.add("item", "calendar." .. name, {
    position = "popup." .. cal.name,
    padding_left = 4,
    padding_right = 4,
    icon = {
      string = icon,
      color = colors.accent,
      font = { size = 13.0 },
      width = 24,
      align = "center",
      padding_left = 0,
      padding_right = 0,
    },
    label = { drawing = false },
  })
end

local function text_item(name, row, item_width, label)
  label.align = "center"
  label.padding_left = 0
  label.padding_right = 0
  return sbar.add("item", "calendar." .. name, {
    position = "popup." .. cal.name,
    padding_left = 0,
    padding_right = 0,
    width = item_width,
    y_offset = row_offset(row),
    icon = { drawing = false },
    label = label,
    click_script = "open -a Calendar; sketchybar --set " .. cal.name .. " popup.drawing=off",
  })
end

local previous = arrow("previous", icons.chevron.left)

local title = text_item("title", 1, 0, {
  width = 7 * cell.width,
  font = { style = settings.font.style_map["Bold"], size = 14.0 },
})

local weekdays, days = {}, {}
for column = 1, 7 do
  weekdays[column] = text_item("weekday." .. column, 2, 0, {
    width = cell.width,
    color = colors.grey,
    font = { style = settings.font.style_map["Semibold"], size = 11.0 },
  })
  for week = 1, 6 do
    days[(week - 1) * 7 + column] = text_item("day." .. week .. "." .. column, week + 2,
      week == 6 and cell.width or 0, {
        width = cell.width,
        font = { family = settings.font.numbers, size = 12.0 },
        background = { height = 22, corner_radius = 7, border_width = 0 },
      })
  end
end

local next_month = arrow("next", icons.chevron.right)

local first_weekday = 1 -- 1 is Sunday, as in os.date("*t").wday
sbar.exec("defaults read -g AppleFirstWeekday 2>/dev/null", function(output)
  first_weekday = tonumber(tostring(output):match("gregorian = (%d)")) or first_weekday
end)

local shown = {} -- year and month on display

local function show_month(year, month)
  -- os.time() carries overflows, so month 13 or day 0 are fine. Noon is safe
  -- from daylight saving changes.
  local first = os.date("*t", os.time({ year = year, month = month, day = 1, hour = 12 }))
  shown = { year = first.year, month = first.month }
  local today = os.date("%Y-%m-%d")
  local lead = (first.wday - first_weekday) % 7

  sbar.begin_config() -- one message instead of fifty
  title:set({ label = os.date("%B %Y", os.time(first)) })
  for column = 1, 7 do
    -- 2023-01-01 was a Sunday
    local name = os.date("%a", os.time({ year = 2023, month = 1, day = first_weekday + column - 1, hour = 12 }))
    weekdays[column]:set({ label = name:sub(1, 2) })
  end
  for i, item in ipairs(days) do
    local time = os.time({ year = first.year, month = first.month, day = i - lead, hour = 12 })
    local date = os.date("*t", time)
    local is_today = os.date("%Y-%m-%d", time) == today
    local color = colors.white
    if date.month ~= first.month then
      color = colors.bg2
    elseif is_today then
      color = colors.black
    elseif date.wday == 1 or date.wday == 7 then
      color = colors.grey
    end
    item:set({
      label = {
        string = tostring(date.day),
        color = color,
        background = {
          color = is_today and date.month == first.month and colors.accent or colors.transparent,
        },
      },
    })
  end
  sbar.end_config()
end

local function show_today()
  local now = os.date("*t")
  show_month(now.year, now.month)
end

local function show_time()
  cal:set({ icon = os.date("%a %d %b"), label = os.date("%H:%M") })
end

-- One subscription only: a second one for the same event replaces the first
cal:subscribe({ "forced", "routine", "system_woke" }, function(env)
  show_time()
  -- every 30 s, so once in the second half of each minute: be on time for the next
  local second = os.time() % 60
  if second >= 30 then sbar.delay(60 - second, show_time) end
  if env.SENDER == "forced" then show_today() end
end)

previous:subscribe("mouse.clicked", function() show_month(shown.year, shown.month - 1) end)
next_month:subscribe("mouse.clicked", function() show_month(shown.year, shown.month + 1) end)

cal:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("open -a Calendar")
    return
  end
  show_today()
  cal:set({ popup = { drawing = "toggle" } })
end)

cal:subscribe("mouse.exited.global", function()
  cal:set({ popup = { drawing = false } })
end)
