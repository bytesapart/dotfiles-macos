local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local menu_watcher = sbar.add("item", {
  drawing = false,
  updates = false,
})
local space_menu_swap = sbar.add("item", {
  drawing = false,
  updates = true,
})
sbar.add("event", "swap_menus_and_spaces")

local max_items = 15
local menu_items = {}
for i = 1, max_items, 1 do
  local menu = sbar.add("item", "menu." .. i, {
    padding_left = settings.paddings,
    padding_right = settings.paddings,
    drawing = false,
    icon = { drawing = false },
    label = {
      font = {
        style = settings.font.style_map[i == 1 and "Heavy" or "Semibold"]
      },
      padding_left = 6,
      padding_right = 6,
    },
    click_script = "$CONFIG_DIR/helpers/menus/bin/menus -s " .. i,
  })

  menu_items[i] = menu
end

sbar.add("bracket", { '/menu\\..*/' }, {
  background = { color = colors.bg1 }
})

-- items/spaces.lua hides and shows the desktops and the app name on the same event
local menus_shown = false

local menu_padding = sbar.add("item", "menu.padding", {
  drawing = false,
  width = 5
})

-- Room for the menus: from the end of the apple item to the desktop switch in
-- front of the notch (the same numbers as in items/spaces.lua)
local left_edge, indicator = 46, 34
local end_padding = 9 -- at least, between the frame and the first and last name
-- Roomiest first: font size, points per character and padding on each side
local styles = {}
for padding = 9, 4, -1 do
  styles[#styles + 1] = { size = 13, char = 7.4, padding = padding }
end
for padding = 5, 3, -1 do
  styles[#styles + 1] = { size = 12, char = 6.9, padding = padding }
end

-- The roomiest style in which all names fit; apps like Xcode or IntelliJ
-- would run behind the notch otherwise
local function fitting_style(names)
  local room = settings.notch.left - left_edge - indicator - 5
    - 2 * end_padding
  local chars = 0
  for _, name in ipairs(names) do chars = chars + (utf8.len(name) or #name) end
  for _, style in ipairs(styles) do
    if chars * style.char + #names * 2 * style.padding <= room then return style end
  end
  return styles[#styles]
end

local function update_menus(env)
  sbar.exec("$CONFIG_DIR/helpers/menus/bin/menus -l", function(menus)
    if not menus_shown then return end
    sbar.set('/menu\\..*/', { drawing = false })
    menu_padding:set({ drawing = true })
    local names = {}
    for menu in string.gmatch(menus, '[^\r\n]+') do
      if #names < max_items then names[#names + 1] = menu end
    end
    local style = fitting_style(names)
    local outer = style.padding // 3
    local inner = style.padding - outer
    local ends = math.max(inner, end_padding - outer)
    for id, name in ipairs(names) do
      menu_items[id]:set({
        drawing = true,
        padding_left = outer,
        padding_right = outer,
        label = {
          string = name,
          font = { size = style.size },
          padding_left = id == 1 and ends or inner,
          padding_right = id == #names and ends or inner,
        },
      })
    end
  end)
end

menu_watcher:subscribe("front_app_switched", update_menus)

space_menu_swap:subscribe("swap_menus_and_spaces", function(env)
  -- Kept in a variable: asking the bar can time out while the Mac is busy
  menus_shown = not menus_shown
  menu_watcher:set({ updates = menus_shown })
  if menus_shown then
    update_menus()
  else
    sbar.set("/menu\\..*/", { drawing = false })
  end
end)

return menu_watcher
