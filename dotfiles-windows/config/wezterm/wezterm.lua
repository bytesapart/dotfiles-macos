-- WezTerm - port of .config/kitty/kitty.conf (Catppuccin Mocha).
local wezterm = require("wezterm")
local config = {}

config.font = wezterm.font_with_fallback({ "JetBrainsMono NF", "Liga SFMono Nerd Font", "Hack Nerd Font" })
config.font_size = 13
config.window_background_opacity = 0.96
config.win32_system_backdrop = "Acrylic" -- kitty blur=24 has no numeric Win32 equivalent
config.window_padding = { left = 8, right = 8, top = 8, bottom = 8 }
config.tab_bar_at_bottom = false
config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = false

config.colors = {
  foreground = "#cdd6f4", background = "#1e1e2e",
  cursor_bg = "#f5e0dc", cursor_fg = "#1e1e2e",
  selection_fg = "#1e1e2e", selection_bg = "#f5e0dc",
  ansi = { "#45475a", "#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5", "#bac2de" },
  brights = { "#585b70", "#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5", "#a6adc8" },
  tab_bar = {
    background = "#11111b",
    active_tab = { bg_color = "#cba6f7", fg_color = "#11111b", intensity = "Bold" },
    inactive_tab = { bg_color = "#313244", fg_color = "#a6adc8" },
    inactive_tab_hover = { bg_color = "#45475a", fg_color = "#cdd6f4" },
    new_tab = { bg_color = "#11111b", fg_color = "#a6adc8" },
  },
}

-- Rounded powerline tabs (kitty tab_powerline_style=round has no native equivalent).
wezterm.on("format-tab-title", function(tab)
  local title = tab.tab_title
  if #title == 0 then title = tab.active_pane.title end
  if #title > 28 then title = string.sub(title, 1, 27) .. "…" end
  local bg = tab.is_active and "#cba6f7" or "#313244"
  local fg = tab.is_active and "#11111b" or "#a6adc8"
  return {
    { Background = { Color = "#11111b" } }, { Foreground = { Color = bg } }, { Text = "\u{e0b6}" },
    { Background = { Color = bg } }, { Foreground = { Color = fg } },
    { Text = string.format(" %d  %s ", tab.tab_index + 1, title) },
    { Background = { Color = "#11111b" } }, { Foreground = { Color = bg } }, { Text = "\u{e0b4}" },
  }
end)

-- kitty cmd+1..0/t/n -> CTRL on Windows (see README physical/virtual note).
config.keys = {}
for i = 1, 9 do
  table.insert(config.keys, { key = tostring(i), mods = "CTRL", action = wezterm.action.ActivateTab(i - 1) })
end
table.insert(config.keys, { key = "0", mods = "CTRL", action = wezterm.action.ActivateTab(9) })
table.insert(config.keys, { key = "t", mods = "CTRL", action = wezterm.action.SpawnTab("CurrentPaneDomain") })
table.insert(config.keys, { key = "n", mods = "CTRL", action = wezterm.action.SpawnWindow })

return config
