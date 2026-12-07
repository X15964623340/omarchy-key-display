-- Keystroke feed for the Omarchy "Key display" plugin (zhong.keys).
-- Writes only while the plugin has armed the display (touch ~/.cache/omarchy-keystrokes/armed).
local cache = os.getenv("XDG_CACHE_HOME") or ((os.getenv("HOME") or "/tmp") .. "/.cache")
local dir   = cache .. "/omarchy-keystrokes"
local log   = dir .. "/events"
local armed = dir .. "/armed"

-- Modifier keycodes (XKB = evdev + 8), tracked from the event stream so the
-- display does not depend on the layout or on hl.is_key_down.
local MOD_ORDER = { "SUPER", "CTRL", "ALT", "SHIFT" }
local MOD_CODES = {
  [133] = "SUPER", [134] = "SUPER",
  [37]  = "CTRL",  [105] = "CTRL",
  [64]  = "ALT",   [108] = "ALT",
  [50]  = "SHIFT", [62]  = "SHIFT",
}
local down = {}

-- Omarchy's own shortcut list, cached for the widget (it reads this file).
-- Written at config load, so the bar can name what a key does even before the
-- widget has opened its card once.
pcall(function()
  hl.exec_cmd("mkdir -p '" .. dir .. "' && omarchy menu keybindings --print > '" .. dir .. "/binds.txt' 2>/dev/null")
end)

hl.on("input.keyboard.key", function(keycode, timeMs, state)
  local is_mod = MOD_CODES[keycode]
  if is_mod then
    if state == 0 then down[keycode] = nil else down[keycode] = is_mod end
  end
  if state == 0 then return end                 -- releases are not shown
  local probe = io.open(armed, "r")
  if not probe then return end
  probe:close()

  local mods = {}
  for _, name in ipairs(MOD_ORDER) do
    for code, held_name in pairs(down) do
      if held_name == name then mods[#mods + 1] = name break end
    end
  end

  local f = io.open(log, "a")
  if not f then return end
  f:write(tostring(keycode), " ", tostring(state), " ", table.concat(mods, "+"), "\n")
  if (f:seek("end") or 0) > 8192 then f:close(); f = io.open(log, "w") else f:close() end
end)
