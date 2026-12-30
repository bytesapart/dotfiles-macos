local settings = require("settings")

local icons = {
  sf_symbols = {
    plus = "􀅼",
    loading = "􀖇",
    apple = "􀣺",
    gear = "􀍟",
    cpu = "􀫥",
    memory = "\u{100AE6}",
    disk = "\u{100902}",
    clipboard = "􀉄",
    chevron = { left = "\u{100189}", right = "\u{10018A}" },

    switch = {
      on = "􁏮",
      off = "􁏯",
    },
    volume = {
      _100="􀊩",
      _66="􀊧",
      _33="􀊥",
      _10="􀊡",
      _0="􀊣",
    },
    battery = {
      _100 = "􀛨",
      _75 = "􀺸",
      _50 = "􀺶",
      _25 = "􀛩",
      _0 = "􀛪",
      charging = "􀢋"
    },
    wifi = {
      upload = "􀄨",
      download = "􀄩",
      connected = "􀙇",
      disconnected = "􀙈",
      router = "􁓤",
    },
    media = {
      back = "􀊊",
      forward = "􀊌",
      play_pause = "􀊈",
    },
    weather = {
      sun = "\u{1001AE}",
      moon = "\u{1001BA}",
      cloud = "\u{1001C3}",
      partly_day = "\u{1001D5}",
      partly_night = "\u{1001DB}",
      rain = "\u{1001C7}",
      heavy_rain = "\u{1001C9}",
      fog = "\u{1001CB}",
      snow = "\u{1001CF}",
      thunder = "\u{1001DF}",
    },
  },

  -- Alternative NerdFont icons
  nerdfont = {
    plus = "",
    loading = "",
    apple = "",
    gear = "",
    cpu = "",
    memory = "\u{F035B}",
    disk = "\u{F02CA}",
    clipboard = "Missing Icon",
    chevron = { left = "\u{F0141}", right = "\u{F0142}" },

    switch = {
      on = "󱨥",
      off = "󱨦",
    },
    volume = {
      _100="",
      _66="",
      _33="",
      _10="",
      _0="",
    },
    battery = {
      _100 = "",
      _75 = "",
      _50 = "",
      _25 = "",
      _0 = "",
      charging = ""
    },
    wifi = {
      upload = "",
      download = "",
      connected = "󰖩",
      disconnected = "󰖪",
      router = "Missing Icon"
    },
    media = {
      back = "",
      forward = "",
      play_pause = "",
    },
    weather = {
      sun = "\u{F0599}",
      moon = "\u{F0594}",
      cloud = "\u{F0590}",
      partly_day = "\u{F0595}",
      partly_night = "\u{F0F31}",
      rain = "\u{F0597}",
      heavy_rain = "\u{F0596}",
      fog = "\u{F0591}",
      snow = "\u{F0598}",
      thunder = "\u{F0593}",
    },
  },
}

if not (settings.icons == "NerdFont") then
  return icons.sf_symbols
else
  return icons.nerdfont
end
