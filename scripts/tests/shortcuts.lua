-- Checks that the list behind alt - / (items/shortcuts.lua) and the shortcuts
-- skhd really has (skhdrc) are the same.
-- usage: lua scripts/tests/shortcuts.lua [.config directory]
local dir = arg[1] or ".config"

local function read(path)
  local file = assert(io.open(path))
  local content = file:read("a")
  file:close()
  return content
end

local codes = { ["0x29"] = ";", ["0x27"] = "'", ["0x21"] = "[", ["0x1e"] = "]", ["0x2c"] = "/" }

local real = {}
for line in read(dir .. "/skhd/skhdrc"):gmatch("[^\n]+") do
  local modifiers, key = line:match("^([%a+ ]-)%s+%-%s+(%w+)%s*[:%[]")
  if modifiers then
    local name = (modifiers:find("shift") and "⇧" or "") .. (modifiers:find("ctrl") and "⌃" or "")
      .. (modifiers:find("alt") and "⌥" or "") .. (modifiers:find("cmd") and "⌘" or "")
    key = key:lower()
    real[name .. " " .. (codes[key] or key)] = true
  end
end

local listed = {}
for keys in read(dir .. "/sketchybar/items/shortcuts.lua"):gmatch('\n%s+{ "([^"]+)", "') do
  local modifiers, rest = keys:match("^(%S+) (.+)$")
  for key in rest:gsub("1 … 0", "1 2 3 4 5 6 7 8 9 0"):gmatch("%S+") do
    listed[modifiers .. " " .. key:lower()] = true
  end
end

local count, wrong = 0, {}
for keys in pairs(real) do
  count = count + 1
  if not listed[keys] then wrong[#wrong + 1] = "not in the list: " .. keys end
end
for keys in pairs(listed) do
  if not real[keys] then wrong[#wrong + 1] = "listed, but skhd does not have it: " .. keys end
end
table.sort(wrong)
for _, line in ipairs(wrong) do print("  FAIL  " .. line) end
if count == 0 then wrong[1] = "none"; print("  FAIL  no shortcuts found in skhdrc") end
print(#wrong == 0 and "shortcuts: all " .. count .. " are in the list" or "shortcuts: FAILED")
os.exit(#wrong == 0)
