local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

-- One item per desktop. Empty desktops are hidden unless they are the current
-- one (alt-N still reaches them), which keeps the list left of the notch.
-- Full-screen apps get a desktop of their own, so allow for more than ten.
local max_spaces = 16

-- Item widths in points (with the gap to the next one), to fit the list left
-- of the notch: a desktop without icons, only its number, one app icon, ...
local width = { space = 38, number_only = 35, two_digits = 9, app = 22, app_name_char = 8.5 }
local left_edge = 46    -- end of the apple item
local indicator = 34    -- the menus/spaces switch behind the list
local min_app_name = 6  -- characters; the front app's name is hidden below that

local spaces = {}       -- [index] = { item, padding, selected, apps, visible, drawn, icons, label }
local menus_shown = false
local layout_chars      -- last max_chars sent to the front app item
local scrolling = false

-- Number of icons a desktop shows if each may show max_icons. 0: number only,
-- which the current desktop never gets.
local function icon_count(space, max_icons)
  if max_icons == 0 and not space.selected then return 0 end
  return math.max(1, math.min(max_icons, #space.apps)) -- an empty one shows a dash
end

local function list_width(max_icons)
  local sum = 0
  for i, space in ipairs(spaces) do
    if space.visible then
      local n = icon_count(space, max_icons)
      sum = sum + (n == 0 and width.number_only or width.space + n * width.app)
        + (i > 9 and width.two_digits or 0)
    end
  end
  return sum
end

-- Step through the desktops in the list, around its ends
local current              -- last one switched to
local function cycle(step)
  if not current then return end
  local i = current
  repeat
    i = (i - 1 + step) % max_spaces + 1
    if i == current then return end
  until #spaces[i].apps > 0
  current = i -- now, not when the switch is done, or quick presses get lost
  sbar.exec("yabai -m space --focus " .. i)
end

local function layout()
  for _, space in ipairs(spaces) do
    space.visible = not menus_shown and (space.selected or #space.apps > 0)
  end

  -- As many app icons per desktop as fit next to a short app name, then one
  -- icon without the name, then only numbers
  local room = settings.notch.left - left_edge - indicator
  local max_icons = 5
  while max_icons > 1
    and list_width(max_icons) + min_app_name * width.app_name_char > room do
    max_icons = max_icons - 1
  end
  if max_icons == 1 and list_width(1) > room then max_icons = 0 end

  for _, space in ipairs(spaces) do
    local n = icon_count(space, max_icons)
    local label = " —"
    if n > 0 and #space.apps > 0 then
      label = table.concat(space.apps, "", 1, n)
    end
    -- Only send what changed: this runs for every window that opens or closes
    if space.visible ~= space.drawn or label ~= space.label or (n > 0) ~= space.icons then
      space.item:set({
        drawing = space.visible,
        icon = { padding_right = n > 0 and 5 or 10 },
        label = { string = label, drawing = n > 0 },
      })
      space.padding:set({ drawing = space.visible })
      space.drawn, space.label, space.icons = space.visible, label, n > 0
    end
  end

  -- The front app's name gets the rest. No room or menus shown: hide it (the
  -- current desktop shows the app's icon anyway)
  local chars = math.min(24, math.floor((room - list_width(max_icons)) / width.app_name_char))
  if menus_shown or chars < min_app_name then chars = 0 end
  if chars ~= layout_chars then
    sbar.set("front_app", { drawing = chars > 0, label = { max_chars = chars } })
    layout_chars = chars
  end
end

for i = 1, max_spaces, 1 do
  local space = sbar.add("space", "space." .. i, {
    space = i,
    drawing = false,
    updates = true, -- hidden items get no events otherwise
    icon = {
      font = { family = settings.font.numbers },
      string = i,
      padding_left = 10,
      padding_right = 5,
      color = colors.white,
      highlight_color = colors.accent,
    },
    label = {
      padding_right = 11,
      color = colors.grey,
      highlight_color = colors.white,
      font = "sketchybar-app-font:Regular:16.0",
      y_offset = -1,
    },
    padding_right = 1,
    padding_left = 1,
    background = {
      color = colors.bg1,
      border_width = 1,
      height = 26,
      border_color = colors.black,
    },
    popup = { background = { border_width = 5, border_color = colors.black } }
  })

  -- Single item bracket for space items to achieve double border on highlight
  local space_bracket = sbar.add("bracket", { space.name }, {
    background = {
      color = colors.transparent,
      border_color = colors.bg2,
      height = 28,
      border_width = 2
    }
  })

  -- Padding space
  local space_padding = sbar.add("space", "space.padding." .. i, {
    space = i,
    drawing = false,
    script = "",
    width = settings.group_paddings,
  })

  spaces[i] = { item = space, padding = space_padding, apps = {}, drawn = false }

  local space_popup = sbar.add("item", {
    position = "popup." .. space.name,
    padding_left= 5,
    padding_right= 0,
    background = {
      drawing = true,
      image = {
        corner_radius = 9,
        scale = 0.2
      }
    }
  })

  space:subscribe("space_change", function(env)
    local selected = env.SELECTED == "true"
    if selected then current = i end
    -- Every item gets this event on a switch, but only two of them change
    if spaces[i].selected == selected then return end
    spaces[i].selected = selected
    space:set({
      icon = { highlight = selected, },
      label = { highlight = selected },
      background = {
        color = selected and colors.bg2 or colors.bg1,
        border_color = selected and colors.black or colors.bg2,
      }
    })
    space_bracket:set({
      background = { border_color = selected and colors.accent or colors.bg2 }
    })
    layout()
  end)

  local popup_used = false
  space:subscribe("mouse.clicked", function(env)
    if env.BUTTON == "other" then
      space_popup:set({ background = { image = "space." .. env.SID } })
      space:set({ popup = { drawing = "toggle" } })
      popup_used = true
    elseif env.BUTTON ~= "right" then
      sbar.exec("yabai -m space --focus " .. env.SID)
    elseif #spaces[i].apps == 0 then -- never one with windows, by a slip
      sbar.exec("yabai -m space --destroy " .. env.SID)
    end
  end)

  -- One step per flick: a trackpad sends many scroll events for each
  space:subscribe("mouse.scrolled", function(env)
    local delta = tonumber(env.INFO.delta) or 0
    if scrolling or delta == 0 then return end
    scrolling = true
    sbar.delay(0.3, function() scrolling = false end)
    cycle(delta > 0 and -1 or 1)
  end)

  -- Every desktop gets this whenever the cursor leaves the bar
  space:subscribe("mouse.exited", function(_)
    if not popup_used then return end
    space:set({ popup = { drawing = false } })
    popup_used = false
  end)
end

local space_window_observer = sbar.add("item", {
  drawing = false,
  updates = true,
})

local spaces_indicator = sbar.add("item", {
  padding_left = -3,
  padding_right = 0,
  icon = {
    padding_left = 8,
    padding_right = 9,
    color = colors.grey,
    string = icons.switch.on,
  },
  label = {
    width = 0,
    padding_left = 0,
    padding_right = 8,
    string = "Spaces",
    color = colors.bg1,
  },
  background = {
    color = colors.with_alpha(colors.grey, 0.0),
    border_color = colors.with_alpha(colors.bg1, 0.0),
  }
})

space_window_observer:subscribe("space_windows_change", function(env)
  local space = spaces[env.INFO.space]
  if not space then return end

  -- pairs() has no fixed order: sort, or the icons change places at random
  local names = {}
  for app in pairs(env.INFO.apps) do names[#names + 1] = app end
  table.sort(names)

  -- One icon per kind: several unknown apps would all show the same one
  local apps, seen = {}, {}
  for _, app in ipairs(names) do
    local icon = app_icons[app] or app_icons["Default"]
    if not seen[icon] then
      seen[icon] = true
      apps[#apps + 1] = icon
    end
  end
  space.apps = apps
  layout()
end)

-- The bar only reports desktops that exist. When the last ones are closed (or
-- a full-screen app quits), forget them or they keep taking up room.
space_window_observer:subscribe("space_change", function(env)
  sbar.exec("yabai -m query --spaces index", function(output)
    local _, count = tostring(output):gsub('"index"', "")
    if count == 0 then return end -- yabai did not answer
    local changed = false
    for i = count + 1, max_spaces do
      if #spaces[i].apps > 0 or spaces[i].selected then
        spaces[i].apps, spaces[i].selected = {}, nil
        changed = true
      end
    end
    if changed then layout() end
  end)
end)

-- alt - [ and alt - ] in .config/skhd/skhdrc
sbar.add("event", "cycle_desktop")
space_window_observer:subscribe("cycle_desktop", function(env)
  cycle(env.STEP == "-1" and -1 or 1)
end)

-- Another display became active: the notch may be somewhere else
space_window_observer:subscribe("display_change", function(env)
  if settings.update_notch() then layout() end
end)

space_window_observer:subscribe("swap_menus_and_spaces", function(env)
  menus_shown = not menus_shown
  spaces_indicator:set({
    icon = menus_shown and icons.switch.off or icons.switch.on
  })
  layout()
end)

spaces_indicator:subscribe("mouse.entered", function(env)
  sbar.animate("tanh", 30, function()
    spaces_indicator:set({
      background = {
        color = { alpha = 1.0 },
        border_color = { alpha = 1.0 },
      },
      icon = { color = colors.bg1 },
      label = { width = "dynamic" }
    })
  end)
end)

spaces_indicator:subscribe("mouse.exited", function(env)
  sbar.animate("tanh", 30, function()
    spaces_indicator:set({
      background = {
        color = { alpha = 0.0 },
        border_color = { alpha = 0.0 },
      },
      icon = { color = colors.grey },
      label = { width = 0, }
    })
  end)
end)

spaces_indicator:subscribe("mouse.clicked", function(env)
  sbar.trigger("swap_menus_and_spaces")
end)
