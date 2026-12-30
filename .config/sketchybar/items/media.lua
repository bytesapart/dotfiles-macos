local icons = require("icons")
local colors = require("colors")

-- macOS no longer tells the bar what is playing (its media_change event never
-- comes), but Spotify and Music announce every song and pause themselves
sbar.add("event", "spotify_change", "com.spotify.client.PlaybackStateChanged")
sbar.add("event", "music_change", "com.apple.Music.playerInfo")

local media_cover = sbar.add("item", "media", {
  position = "right",
  background = {
    image = { scale = 0.5, corner_radius = 5 },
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

-- The cover of what is playing, 28 points wide. The song is announced before
-- its cover is there, so try a few times; prints the path. A new file name per
-- song, or the bar keeps showing the old image.
local function cover_command(id)
  return [[dir="${TMPDIR:-/tmp}/sketchybar-cover"; mkdir -p "$dir"; new="$dir/]] .. id .. [[.png"
    for _ in 1 2 3 4 5 6; do
      sleep 0.5
      nowplaying-cli get artworkData | base64 -d > "$dir/original" 2>/dev/null
      if sips -s format png -z 56 56 "$dir/original" --out "$new" >/dev/null 2>&1; then
        find "$dir" -name '*.png' ! -name "]] .. id .. [[.png" -delete
        echo "$new"
        break
      fi
    done]]
end

local songs, shown = 0, nil
local function show(playing)
  if shown == playing then return end
  shown = playing
  media_cover:set({ drawing = playing })
  -- The cover takes the place of the weather: there is no room for both
  sbar.set("/widgets\\.weather.*/", { drawing = not playing })
  if not playing then media_cover:set({ popup = { drawing = false } }) end
end

local last_song
media_cover:subscribe({ "spotify_change", "music_change" }, function(env)
  local info = type(env.INFO) == "table" and env.INFO or {}
  if info["Player State"] ~= "Playing" then
    show(false)
    return
  end

  local song = (info["Name"] or "") .. " – " .. (info["Artist"] or "")
  if song == last_song then
    show(true)
    return
  end
  last_song = song
  songs = songs + 1
  local this = songs
  media_text:set({ label = song })
  sbar.exec(cover_command(this), function(path)
    path = tostring(path):gsub("%s+$", "")
    if this ~= songs then return end -- already the next song
    if path ~= "" then media_cover:set({ background = { image = { string = path } } }) end
  end)
  show(true)
end)

media_cover:subscribe("mouse.clicked", function(env)
  if env.BUTTON == "right" then
    sbar.exec("nowplaying-cli togglePlayPause")
  else
    media_cover:set({ popup = { drawing = "toggle" }})
  end
end)

media_cover:subscribe("mouse.exited.global", function(env)
  media_cover:set({ popup = { drawing = false }})
end)
