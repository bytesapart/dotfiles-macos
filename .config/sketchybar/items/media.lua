local icons = require("icons")
local colors = require("colors")

local whitelist = { ["Spotify"] = true,
                    ["Music"] = true    };

local media_cover = sbar.add("item", {
  position = "right",
  background = {
    image = {
      string = "media.artwork",
      scale = 0.85,
    },
    color = colors.transparent,
  },
  label = { drawing = false },
  icon = { drawing = false },
  drawing = false,
  updates = true,
  popup = {
    align = "center",
    horizontal = true,
  }
})

-- In the popup, because next to the cover they would run behind the notch
local media_text = sbar.add("item", {
  position = "popup." .. media_cover.name,
  icon = { drawing = false },
  label = { max_chars = 40 },
})

sbar.add("item", {
  position = "popup." .. media_cover.name,
  icon = { string = icons.media.back },
  label = { drawing = false },
  click_script = "nowplaying-cli previous",
})
sbar.add("item", {
  position = "popup." .. media_cover.name,
  icon = { string = icons.media.play_pause },
  label = { drawing = false },
  click_script = "nowplaying-cli togglePlayPause",
})
sbar.add("item", {
  position = "popup." .. media_cover.name,
  icon = { string = icons.media.forward },
  label = { drawing = false },
  click_script = "nowplaying-cli next",
})

media_cover:subscribe("media_change", function(env)
  if not whitelist[env.INFO.app] then return end
  local playing = env.INFO.state == "playing"

  media_text:set({ label = (env.INFO.title or "") .. " – " .. (env.INFO.artist or "") })
  media_cover:set({ drawing = playing })
  -- The cover takes the place of the weather: there is no room for both
  sbar.set("/widgets\\.weather.*/", { drawing = not playing })
  if not playing then
    media_cover:set({ popup = { drawing = false } })
  end
end)

media_cover:subscribe("mouse.clicked", function(env)
  media_cover:set({ popup = { drawing = "toggle" }})
end)

media_cover:subscribe("mouse.exited.global", function(env)
  media_cover:set({ popup = { drawing = false }})
end)
