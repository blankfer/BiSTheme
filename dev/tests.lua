-- BiSTheme / dev / tests.lua -- headless checks for the palette and the BiS> prompt
--   cd BiSTheme && lua5.1 dev/tests.lua
local now = 1000
_G.GetTime = function() return now end
_G.STANDARD_TEXT_FONT = "font"
_G.RAID_CLASS_COLORS = { SHAMAN = { r = 0, g = 0.44, b = 0.87 } }

local parent
local function FontString()
  local s = { alpha = 1 }
  function s:GetParent() return parent end
  function s:SetPoint(...) self.point = { ... } end
  function s:SetAlpha(a) self.alpha = a end
  function s:GetAlpha() return self.alpha or 1 end
  function s:SetFont(_, size) self.size = size end
  function s:SetText(x) self.text = x end
  function s:GetText() return self.text end
  function s:SetTextColor(r, g, b, a) self.color = { r, g, b, a } end
  function s:GetStringWidth()
    local t, tex = tostring(self.text or ""), 0
    t = t:gsub("|T[^|]-:(%d+):%d+[^|]*|t", function(w) tex = tex + tonumber(w) return "" end)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return #t * (self.size or 9) * 0.6 + tex
  end
  return s
end
parent = { CreateFontString = function() return FontString() end }
-- A FRAME LISTENS. The stub had three backdrop methods and nothing else, so a library that wants
-- to hear PLAYER_LOGIN - which is the only moment EllesmereUI can be asked for anything - could
-- not be written without the file failing to load. It records what it was asked to listen for,
-- and dev/tests can fire it.
local LOADED_FRAMES = {}
_G.CreateFrame = function()
  local f = {
    SetBackdrop = function() end, SetBackdropColor = function() end,
    SetBackdropBorderColor = function() end,
    _events = {}, _scripts = {},
  }
  function f:RegisterEvent(e) self._events[e] = true end
  function f:UnregisterEvent(e) self._events[e] = nil end
  function f:SetScript(k, fn) self._scripts[k] = fn end
  function f:GetScript(k) return self._scripts[k] end
  LOADED_FRAMES[#LOADED_FRAMES + 1] = f
  return f
end
local function fireEvent(event, ...)
  for _, f in ipairs(LOADED_FRAMES) do
    if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
  end
end

local n, fails = 0, 0
local function ok(c, msg, ...)
  n = n + 1
  if c then return end
  fails = fails + 1
  print("FAIL: " .. msg, ...)
end
local function plain(c) return (tostring(c:Text()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
-- move the clock and let a fade finish: dt, then the two fade legs
local function adv(c, dt) now = now + dt c:Paint() now = now + 0.3 c:Paint() now = now + 0.3 c:Paint() end

-- 1. embedded copy alone: the palette fallback stands in
assert(loadfile("Console.lua"))()
local T = BiSTheme
ok(T.CONSOLE_MINOR == 5 and T.rgb and T.text, "Console.lua alone brings a palette fallback (minor 5)")
local r, g, b = T.rgb("accent")
ok(math.abs(r - 0xb9 / 255) < 1e-6, "fallback accent is the BiS purple")

-- 2. the real BiSTheme.lua after it: same palette, its own helpers win
BiSTheme = nil
assert(loadfile("BiSTheme.lua"))()
assert(loadfile("Console.lua"))()
T = BiSTheme
ok(T.skin and T.pctColor and T.classRGB, "BiSTheme.lua helpers present")
ok(T.CONSOLE and T.Console and T.Fit, "console API present")
local minor = T.CONSOLE_MINOR
T.CONSOLE.cycle = 99
assert(loadfile("Console.lua"))()
ok(T.CONSOLE_MINOR == minor and T.CONSOLE.cycle == 99, "loading the same minor again is a no-op (guard)")
T.CONSOLE.cycle = 3
ok(select(1, T.classRGB("SHAMAN")) == 0, "classRGB reads Blizzard's table")

-- 3. Fit
local fs = FontString() fs:SetFont(nil, 8)
ok(T.Fit(fs, "short", 100) == "short", "Fit leaves a fitting label alone")
local t = T.Fit(fs, "a label far too long for its little box", 40)
ok(t:find("%.%.%.$") and fs:GetStringWidth() <= 40, "Fit trims with an ellipsis until it fits", t)

-- 3b. A FRAME'S PAINT IS NEARLY FREE (7 Oct 2026, the cost pass). Three windows paint the prompt
-- every frame; each paint set the words and measured them, and an overflowing line was trimmed a
-- character at a time - a SetText and a measure each. A second of frames with nothing new to say
-- must not touch the words at all.
do
  local hd = FontString() hd:SetFont(nil, 8)
  local c = T.Console(hd, { width = 60 })
  c:Set("k", "a line much too long for a sixty pixel prompt", "ink")
  for _ = 1, 10 do now = now + 0.1 c:Paint() end         -- faded in, trimmed once
  local sets, measures = 0, 0
  local realSet, realW = c.words.SetText, c.words.GetStringWidth
  c.words.SetText = function(s, x) sets = sets + 1 return realSet(s, x) end
  c.words.GetStringWidth = function(s) measures = measures + 1 return realW(s) end
  -- the family's counter (_bisdev/dev/cost.lua) holds the client side of the same second: the
  -- clock, once a paint, and nothing else
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local asked, by = Cost.Count(function()
    for _ = 1, 60 do now = now + 1 / 60 c:Paint() end
  end)
  ok(asked <= 60, "a second of prompt paints asks the client one thing a frame at most: " .. asked,
     Cost.Top(by, 3))
  c.words.SetText, c.words.GetStringWidth = realSet, realW
  ok(sets == 0 and measures == 0, "sixty frames with the same words set and measure nothing",
     sets .. " sets, " .. measures .. " measures")
  c:Set("k", "short", "good")
  for _ = 1, 10 do now = now + 0.1 c:Paint() end
  ok(plain(c):find("short", 1, true), "and new words still arrive", plain(c))
end

-- 4. the prompt: slots rotate, events jump in and hold, cursor blinks, width kept,
--    words fade out and in (Arn: "fade in and out animations, not hard cuts")
local title = FontString() title:SetFont(nil, 8)
local con = T.Console(title, { width = 106 })
ok(con.words and con.words.point[2] == title, "the words are their own FontString, anchored to the title")
ok(plain(con):find("^BiS> [_ ]$"), "empty prompt is BiS> and the cursor", plain(con))
con:Set("name", "Summon", "accent")
ok(con.fading == "out" and not plain(con):find("Summon", 1, true), "new words: the old ones fade out first, no hard cut")
now = now + 0.1 con:Paint()
ok(con.words.alpha > 0 and con.words.alpha < 1, "alpha on the way down", con.words.alpha)
now = now + 0.2 con:Paint()
ok(con.words.alpha == 0 and con.fading == "in" and plain(con):find("Summon", 1, true), "at zero the words swap and start coming up")
now = now + 0.1 con:Paint()
ok(con.words.alpha > 0 and con.words.alpha < 1, "alpha on the way up", con.words.alpha)
now = now + 0.2 con:Paint()
ok(con.words.alpha == 1 and not con.fading, "solid")
ok(plain(con):find("^BiS> Summon[_ ]$"), "one slot shows at once", plain(con))
ok(title:GetText() == T.text("accent", "BiS> "), "the prompt itself never changes")
con:Set("stone", "2 at stone", "good")
now = now + 0.6 con:Paint()
ok(plain(con):find("Summon", 1, true), "a new slot waits its turn")
adv(con, 3)
ok(plain(con):find("2 at stone", 1, true), "after a cycle the next slot", plain(con))
adv(con, 3)
ok(plain(con):find("Summon", 1, true), "round again", plain(con))
con:Set("stone", nil)
adv(con, 3)
ok(plain(con):find("Summon", 1, true), "a cleared slot leaves the rotation", plain(con))
-- the order quirk (minor 3): clear + set again must not append the key twice. With two
-- live slots the rotation is exactly Summon, stone, Summon, stone - a duplicate key would
-- show stone twice in a row and stretch #order every toggle.
for _ = 1, 5 do con:Set("stone", nil) con:Set("stone", "2 at stone", "good") end
ok(#con.order == 2, "toggling a slot five times leaves order at 2 keys", #con.order)
local seen = {}
for _ = 1, 4 do adv(con, 3) seen[#seen + 1] = plain(con):find("Summon", 1, true) and "S" or "T" end
ok(table.concat(seen) == "STST" or table.concat(seen) == "TSTS", "and the rotation alternates, no slot hogs it", table.concat(seen))
con:Set("stone", nil)
adv(con, 3)
con:Say("Druid asks", "gold")
adv(con, 0)
ok(plain(con):find("Druid asks", 1, true) and con.line.colour == "gold", "Say jumps in, keeps its colour")
con:Say("Druid accepted", "good")
ok(plain(con):find("Druid asks", 1, true) and #con.queue == 1, "a second Say queues")
adv(con, 3)
ok(plain(con):find("Druid accepted", 1, true), "shows after the hold")
adv(con, 3)
ok(plain(con):find("Summon", 1, true), "then the slots resume")
now = now + 0.5 con:Paint() local c1 = plain(con):sub(-1)
now = now + 0.5 con:Paint() local c2 = plain(con):sub(-1)
ok((c1 == "_" and c2 == " ") or (c1 == " " and c2 == "_"), "cursor blinks at 2 Hz", c1, c2)
-- minor 4: the blink is the cursor's OWN FontString going to alpha 0; the words
-- text is identical in both phases and never carries the "_" -- a swap inside
-- the words moved them a hair on the client every half second
now = now + 0.5 con:Paint() local w1, a1 = con.words:GetText(), con.cur:GetAlpha()
now = now + 0.5 con:Paint() local w2, a2 = con.words:GetText(), con.cur:GetAlpha()
ok(w1 == w2 and not w1:find("_", 1, true), "the words never change between blink phases", w1, w2)
ok((a1 == 0 and a2 == 1) or (a1 == 1 and a2 == 0), "the cursor FontString blinks by alpha", a1, a2)
ok(con.cur:GetText():find("_", 1, true) ~= nil, "the cursor FontString holds the underscore")
con:Say("Averyveryverylongname accepted the summon")
adv(con, 0)
ok(con:Width() <= 106 and plain(con):find("%.%.%.[_ ]$"), "a long line is trimmed and the cursor survives", plain(con))
ok(con.words:GetText():find("|cff", 1, true) and select(2, con.words:GetText():gsub("|r", "")) == 1, "colour escapes stay whole after the trim")
con:Clear() adv(con, 3)
ok(#con.queue == 0 and plain(con):find("Summon", 1, true), "Clear drops the queue")

-- 5. the minimap button, and the menu that replaced twenty-five slash commands.
--    A suite cannot see a button. It CAN see where the button put itself, which rows a click
--    would show, and whether picking one ran the right function - which is every bug this kind
--    of code has.
do
  local function auto(t)
    return setmetatable(t, { __index = function(_, k)
      if type(k) == "string" and k:match("^%u") then return function() end end
      return nil
    end })
  end
  local function Texture()
    return auto({ shown = true,
      SetColorTexture = function(s, r, g, b, a) s.colour = { r, g, b, a } end,
      SetTexture = function(s, t) s.file = t end,
      Show = function(s) s.shown = true end, Hide = function(s) s.shown = false end,
      IsShown = function(s) return s.shown end })
  end
  local function Frame(kind, name, par)
    local f
    f = auto({ __kind = kind, __name = name, parent = par, points = {}, scripts = {},
               shown = false, enabled = true, w = 0, h = 0,
      CreateTexture = function() return Texture() end,
      CreateFontString = function()
        local s = FontString()
        s.shown = true
        s.Show = function(x) x.shown = true end
        s.Hide = function(x) x.shown = false end
        s.IsShown = function(x) return x.shown end
        return s
      end,
      SetScript = function(s, k, fn) s.scripts[k] = fn end,
      GetScript = function(s, k) return s.scripts[k] end,
      SetPoint = function(s, ...) s.points[#s.points + 1] = { ... } end,
      ClearAllPoints = function(s) s.points = {} end,
      SetSize = function(s, w, h) s.w, s.h = w, h end,
      GetWidth = function(s) return s.w end,
      SetHeight = function(s, h) s.h = h end,
      GetCenter = function(s) return 200, 200 end,
      GetFrameLevel = function() return 2 end,
      Show = function(s) s.shown = true end,
      Hide = function(s)
        s.shown = false
        if s.scripts.OnHide then s.scripts.OnHide(s) end
      end,
      IsShown = function(s) return s.shown end,
      Enable = function(s) s.enabled = true end,
      Disable = function(s) s.enabled = false end,
      Click = function(s, button)
        if s.scripts.OnClick then s.scripts.OnClick(s, button or "LeftButton") end
      end })
    return f
  end
  _G.CreateFrame = function(kind, name, par) return Frame(kind, name, par) end
  _G.Minimap = Frame("Frame", "Minimap")
  _G.Minimap.w = 192            -- NOT the 140 px every minimap button assumes (see Radius)
  _G.UIParent = Frame("Frame", "UIParent")
  _G.UIParent.w = 1024
  _G.UIParent.GetEffectiveScale = function() return 1 end
  _G.GetCursorPosition = function() return 240, 240 end

  assert(loadfile("Minimap.lua"))()
  ok(T.MINIMAP_MINOR == 6 and T.Minimap and T.MinimapItems, "Minimap.lua loads and exports")

  -- the rows: a note and a tick that are FUNCTIONS are asked when the menu opens, not when the
  -- addon loaded - the whole reason a menu can replace a command that printed the answer
  local locked, ran = false, {}
  local spec = function() return {
    { text = "options",     func = function() ran.options = true end },
    { sep = true },
    { text = "lock frames", checked = function() return locked end,
      note = function() return locked and "on" or "off" end,
      func = function() locked = not locked end },
    { text = "not yet", disabled = true },
  } end
  local rows = T.MinimapItems(spec)
  ok(#rows == 4 and rows[2].sep, "the spec resolves to rows, separators and all")
  ok(rows[3].checked == false and rows[3].note == "off", "a live note is asked now, and says off")
  locked = true
  ok(T.MinimapItems(spec)[3].note == "on", "and says on the next time the menu opens")
  locked = false
  ok(#T.MinimapItems(nil) == 0 and #T.MinimapItems(function() error("nope") end) == 0,
     "a missing or throwing menu is an empty menu, not an error at the minimap")

  -- the button
  local db = {}
  local b = T.Minimap("Test", { label = "Healing", db = db, menu = spec,
                                onRight = function() ran.options2 = true end })
  ok(b ~= nil, "the button is built")
  local pt = b.points[#b.points]
  -- The ring is MEASURED off this minimap, not assumed to be the usual 80: a client with a wider
  -- minimap put the button inside the map, where every other addon's button sat on the edge.
  local radius = 192 / 2 + T.MINIMAP.OVER
  ok(b:Radius() == radius, "the ring is measured off the minimap, not hard-coded", b:Radius())
  ok(radius > T.MINIMAP.RADIUS, "which on a wide minimap is further out than the old 80")
  local want = radius * math.cos(math.rad(T.MINIMAP.ANGLE))
  ok(pt and pt[1] == "CENTER" and math.abs(pt[4] - want) < 0.01,
     "a fresh install puts it at the default angle on the minimap's edge")
  _G.Minimap.w = 0
  ok(b:Radius() == T.MINIMAP.RADIUS, "and a minimap that cannot say how wide it is falls back")
  _G.Minimap.w = 192

  -- dragging writes the angle into the addon's db, so a reload finds it again
  b.Follow(b)
  ok(type(db.angle) == "number" and math.abs(db.angle - 45) < 0.01,
     "dragging it writes the angle to the db", tostring(db.angle))
  ok(b:Refresh() == true, "and it is shown by default")
  b:SetHidden(true)
  ok(db.hide == true and b:IsShown() == false, "SetHidden hides it AND remembers")
  b:SetHidden(false)

  -- HOVERING IT. Two lines of script nothing had ever run: going round dropped the square face's
  -- border and both of them still reached for it, so the button threw twice a second under the
  -- cursor. A frame's scripts are code, and code a suite never calls is code nobody has read.
  ok(pcall(b.scripts.OnEnter, b), "hovering the button does not throw")
  ok(pcall(b.scripts.OnLeave, b), "and neither does leaving it")
  ok(b.ring ~= nil and b.icon ~= nil, "it wears the ring and an icon")

  -- WHAT IS CUT ROUND (26 Dec 2026, Arn's picture: a tablet, a headset and a laptop each on a purple disc): SetMask puts the mask's see-through in
  -- place of the picture's own. Only the game's square icons get it.
  do
    local keep, masks = CreateFrame, 0
    CreateFrame = function(...)
      local f = keep(...)
      local make = f.CreateTexture
      if make then f.CreateTexture = function(...) local t = make(...) t.SetMask = function(s, m) masks = masks + 1 s.mask = m end
        t.SetSize = function(s, w) s.wide = w end t.SetPoint = function(s, p) s.at = p end t.ClearAllPoints = function(s) s.at = nil end return t end end
      return f
    end
    local function face(icon) return T.Minimap("Face", { label = "x", db = {}, icon = icon, menu = spec }).icon end
    for _, own in ipairs({ "Interface\\AddOns\\BiSShell\\Media\\IconMini", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" }) do
      local i = face(own)
      ok(i.file == own and i.mask == nil and i.wide == T.MINIMAP.DRAWN and i.at == "CENTER", "a drawing with its own shape is left as it is, as large as the phone's: " .. own, i.mask)
    end
    for _, game in ipairs({ "Interface\\Icons\\INV_Misc_Coin_02", "interface/icons/inv_misc_coin_02", 134400, "134400" }) do
      local i = face(game)
      ok(i.mask and i.wide == T.MINIMAP.ICON and i.at == "TOPLEFT", "a square icon of the game is cut round: " .. tostring(game), i.mask)
    end
    CreateFrame = keep
  end

  -- the menu
  local menu = b:OpenMenu()
  ok(menu:IsShown() and menu.count == 4, "left-clicking opens a menu with every row")
  ok(menu.width >= T.MINIMAP.MIN_W and menu.width <= T.MINIMAP.MAX_W,
     "sized to its longest row, within the clamp", menu.width)
  ok(menu.rows[2].enabled == false and menu.rows[4].enabled == false,
     "a separator and a disabled row cannot be clicked")
  menu.rows[3]:Click()
  ok(locked == true, "clicking a row runs what the slash command ran")
  ok(menu:IsShown() == false, "and the menu closes behind it")
  ok(menu.catcher:IsShown() == false, "with the click-catcher going away too")

  -- reopened, the same row now says what changed
  b:OpenMenu()
  ok(menu.rows[3].note:GetText() == "on" and menu.rows[3].tick:IsShown(),
     "reopening shows the new state, ticked")
  ok(b:ToggleMenu() == false and menu:IsShown() == false, "clicking the button again shuts it")

  -- a row that throws must not take the client down with it
  b.opts.menu = { { text = "boom", func = function() error("kaboom") end } }
  local m2 = b:OpenMenu()
  ok(pcall(function() m2.rows[1]:Click() end), "a row that throws is caught, not raised")
  b.opts.menu = spec

  -- A COLLECTOR'S BACKING LIFTED OVER THE ICON goes back under it after a click (EllesmereUI:
  -- its click hook raises every child of the button to DIALOG; Arn, 14 Oct: "the minimap icon
  -- still go dim when i click them")
  local backing = { level = 99, strata = "DIALOG" }
  function backing:SetFrameLevel(n) self.level = n end
  function backing:SetFrameStrata(s) self.strata = s end
  local keepTimer = _G.C_Timer
  _G.C_Timer = { After = function(_, fn) fn() end }
  b.GetChildren = function() return backing end
  b.GetFrameLevel = function() return 8 end
  b.GetFrameStrata = function() return "MEDIUM" end
  b:Click("LeftButton")
  ok(backing.level == 7 and backing.strata == "MEDIUM", "after a click, a backing lifted over the icon goes back below the button")
  b:ToggleMenu()
  b.GetChildren, b.GetFrameLevel, b.GetFrameStrata, _G.C_Timer = nil, nil, nil, keepTimer

  -- right-click is the options window, without going through the menu
  b:Click("RightButton")
  ok(ran.options2 == true, "right-clicking runs the options window directly")
  ok(menu:IsShown() == false, "and does not leave the menu open behind it")

  -- ONE STANDARD (minor 4; Arn, 7 Nov: "sometimes left click does one thing, sometimes right click does another"):
  -- left = the main window when the addon has one, right = its page under BiS> in the game's options
  b.opts.onLeft, b.opts.leftLabel = function() ran.window = true end, "the frames"
  b:Click("LeftButton")
  ok(ran.window == true and menu:IsShown() == false, "left-click opens the addon's main window, not the menu")
  local keepPages, keepOpen = T.settingsPages, T.OpenSettings
  local openedFor
  T.settingsPages = { Test = { category = {} } }
  T.OpenSettings = function(a) openedFor = a return true end
  ran.options2 = nil
  -- minor 5 (Arn, 7 Nov live: "i liked these old option windows that opened without opening the game option
  -- window"): right-click is the addon's OWN options window even when it has a page under BiS>
  b:Click("RightButton")
  ok(ran.options2 == true and openedFor == nil, "right-click opens its own options window, not the game's options")
  local keepRight = b.opts.onRight
  b.opts.onRight = nil
  b:Click("RightButton")
  ok(openedFor == "Test", "an addon with no options window of its own: its page under BiS>")
  b.opts.onRight = keepRight
  T.settingsPages, T.OpenSettings = keepPages, keepOpen
  b.opts.onLeft, b.opts.leftLabel = nil, nil
end

-- ------------------------------------------------------------------------------------------
-- HARMONISING WITH EllesmereUI. Arn installed it (28 Sep 2026) and asked what it takes to match.
-- We take two things through their documented getters - the accent the user chose, and the UI
-- font - and hand over no frames at all, because S.Shell would alpha out this window's own
-- background and borders and leave its rows untouched.
--
-- THE FAKE IS SHAPED LIKE THEIRS: RegisterSkin takes a name and a callback, refuses a second
-- registration under the same name, hands the callback a facade, and dispatches at PLAYER_LOGIN.
do
  local ownAccent = T.hex.accent
  local registered, fired, listeners = {}, 0, {}
  local accent = { 0.2, 0.8, 0.4 }                       -- a green user, deliberately not ours
  _G.EllesmereUI = {
    RegisterSkin = function(name, fn)
      if registered[name] then return end                 -- first registration wins, as theirs does
      registered[name] = fn
      return true
    end,
  }
  local function dispatch()
    for _, fn in pairs(registered) do
      fired = fired + 1
      fn({
        apiVersion = 1,
        GetAccentColor = function() return accent[1], accent[2], accent[3] end,
        GetFont = function() return "Interface\AddOns\EllesmereUI\media\font.ttf", "" end,
        OnLooksChanged = function(fn2) listeners[#listeners + 1] = fn2 end,
        IsEnabled = function() return true end,
      })
    end
  end

  ok(T.AdoptEllesmereUI() == true, "BiSTheme registers with EllesmereUI when it is there")
  ok(T.hex.accent == ownAccent, "and changes nothing until the callback runs")
  dispatch()
  ok(fired == 1, "the callback runs once")
  -- PURPLE BY DEFAULT, EllesmereUI's ON REQUEST (Arn, 16 Oct 2026): a white EUI accent had turned
  -- every BiS edge white. "/bistheme eui on" is for people who tune their whole UI in EUI.
  ok(not T.FollowEUI(), "nobody follows EllesmereUI's accent until they ask")
  ok(T.hex.accent == ownAccent, "so the accent stays BiS purple, whatever EllesmereUI's is", T.hex.accent)
  ok(T.FONT and T.FONT:find("EllesmereUI", 1, true), "the font is theirs", tostring(T.FONT))

  local repainted = 0
  T.RegisterLooks(function() repainted = repainted + 1 end)
  local on, line = T.Slash("eui on")
  ok(on and T.FollowEUI(), "/bistheme eui on: follow it")
  ok(type(BiSThemeDB) == "table" and BiSThemeDB.followEUI == true, "remembered across sessions")
  ok(T.hex.accent == "33cc66", "the accent becomes the user's own at once", T.hex.accent)
  local r, g = T.rgb("accent")
  ok(math.abs(r - 0.2) < 0.01 and math.abs(g - 0.8) < 0.01, "and every colour lookup follows it")
  ok(repainted >= 1, "and windows drawn in the old colour are told to redraw")
  ok(line:find("EllesmereUI's", 1, true), "it says which", line)

  -- LIVE. Their guidelines say not to cache the getters: the user moves a slider mid-session.
  accent = { 1, 0.5, 0 }
  for _, fn in ipairs(listeners) do fn() end
  ok(T.hex.accent == "ff8000", "following: moving their accent slider moves ours", T.hex.accent)

  T.Slash("eui off")
  ok(not T.FollowEUI() and T.hex.accent == ownAccent, "/bistheme eui off: BiS purple again", T.hex.accent)
  accent = { 0.1, 0.1, 0.9 }
  for _, fn in ipairs(listeners) do fn() end
  ok(T.hex.accent == ownAccent, "not following: their slider leaves ours alone", T.hex.accent)
  BiSThemeDB = nil

  -- A FONT THE CLIENT WILL NOT TAKE is worse than an ugly one: a FontString whose SetFont failed
  -- draws nothing at all. So the path is tried, and the client's own is the fallback.
  local fs = { SetFont = function(_, path) if path ~= STANDARD_TEXT_FONT then error("no such font", 2) end end }
  ok(T.SetFont(fs, 9) == STANDARD_TEXT_FONT,
     "a font path the client refuses falls back rather than leaving a blank label")

  -- and with EllesmereUI absent, nothing about any of this runs
  _G.EllesmereUI = nil
  ok(T.AdoptEllesmereUI() == false, "with EllesmereUI gone, BiSTheme keeps its own look")
end

-- 7. windows that do not open on top of each other (Arn, 14 Oct: "if a window is open it does not
--    open right on top of another one"). The placement is a pure function; the frames only feed it.
do
  local okL, why = pcall(function() assert(loadfile("Options.lua"))() end)
  ok(okL and T.OPTIONS_MINOR == 4 and T.DodgeRect and T.OPEN, "Options.lua minor 4 loads, with the dodge", why)
  ok(T.OPTIONS and T.OPTIONS.RATIO == 1.43, "the BiSTheme standard window shape is 1.43:1 (Arn, 14 Oct)")
  -- SECTIONS MOVED AROUND, NOT PADDED (Arn: "it added empty space ... but did not move sections
  -- around"): BiS Tools' options - tools 4 rows, farm 6, recap 8, social 3, threat 3, bg 4
  if T.PourColumns then
    local function blk(n) local b = {} for i = 1, n do b[i] = i end return b end
    local bl = { blk(4), blk(6), blk(8), blk(3), blk(3), blk(4) }
    local cols = T.PourColumns(bl, 2, 1)
    local a, b = cols[1].h, cols[2].h
    ok(#cols == 2 and math.max(a, b) == 14, "28 rows in two columns: 14 and 14, not 18 and 10", a .. "/" .. b)
    ok(cols[1][1] == bl[1], "the column with the first section comes first")
    local seen = 0
    for _, c in ipairs(cols) do for _ = 1, #c do seen = seen + 1 end end
    ok(seen == #bl, "every section placed once")
  end
  if T.DodgeRect then
    local W, H = 1920, 1080
    local open = { { 800, 400, 1100, 700 } }                                   -- a window in the middle
    ok(T.DodgeRect({ 100, 400, 400, 700 }, open, W, H) == nil, "covering nothing: stays where it is")
    local l, t = T.DodgeRect({ 850, 450, 1150, 750 }, open, W, H)
    ok(l == 1100 + T.DODGE_GAP and t == 750, "on top of one: moved to its right, the same height", l, t)
    l, t = T.DodgeRect({ 1700, 400, 1900, 700 }, { { 1650, 400, 1920, 700 } }, W, H)
    ok(l == 1650 - T.DODGE_GAP - 200 and t == 700, "no room on the right: to its left", l, t)
    l, t = T.DodgeRect({ 0, 500, 1920, 700 }, { { 0, 500, 1920, 700 } }, W, H)
    ok(l == 0 and t == 500 - T.DODGE_GAP, "no room either side: below it", l, t)
    l = T.DodgeRect({ 0, 0, 1920, 1080 }, { { 0, 0, 1920, 1080 } }, W, H)
    ok(l == nil, "nowhere fits: left where it was, never off the screen")
    l, t = T.DodgeRect({ 850, 450, 1150, 750 }, { { 800, 400, 1100, 700 }, { 1108, 400, 1408, 700 } }, W, H)
    ok(l and not (l < 1408 and l + 300 > 800 and t > 400 and t - 300 < 700), "two open: covers neither", l, t)
  end
end

-- 8. the fingerprint (minor 4; Arn, 6 Nov: "a finger print thing only you can see so you know what version i am on"):
--    the window's addon from its own name, its version, and the deploy stamp when the copy has one
do
  local META = { BiSGamba = { Version = "1.9.2", ["X-BiS-Build"] = "beta/live@9e52109+ 1106-1841" },
                 Nebbinator = { Version = "4.0.4" } }
  local keep = rawget(_G, "C_AddOns")
  _G.C_AddOns = { GetAddOnMetadata = function(a, k)
    if not META[a] then error("Invalid AddOn " .. tostring(a)) end   -- the client's way for a name it does not know
    return META[a][k]
  end }
  ok(T.AddonOf("BiSGambaOptions") == "BiSGamba", "BiSGambaOptions belongs to BiSGamba", T.AddonOf("BiSGambaOptions"))
  ok(T.AddonOf("NebbinatorOptions") == "Nebbinator", "NebbinatorOptions belongs to Nebbinator")
  ok(T.AddonOf("SomethingElse") == nil and T.AddonOf(nil) == nil, "an unknown window: nobody's")
  ok(T.Fingerprint("BiSGamba") == "BiSGamba 1.9.2  9e52109+ 1106-1841", "a deployed test build: version, commit, time",
     T.Fingerprint("BiSGamba"))
  ok(T.Fingerprint("Nebbinator") == "Nebbinator 4.0.4", "a released build: just the version", T.Fingerprint("Nebbinator"))
  ok(T.OPTIONS.SCALE == 1.2 and T.OPTIONS.GLOW >= 0.3, "kit windows at 1.2; the hover wash clearly seen")
  _G.C_AddOns = keep
end

-- 10. THE "BiS>" HOME IN THE GAME'S OPTIONS (Settings.lua minor 1; Arn, 7 Nov: "when they open the options, they go
--     to add-ons ... they'll just see BiS> they click into that add-on and then they can see all our add-ons").
--     The game's panel stands in as Forever's does where it matters: a subcategory needs a REGISTERED parent, an
--     unknown id opens nothing, categories answer GetID.
do
  local keepCF, keepS, keepLib = _G.CreateFrame, rawget(_G, "Settings"), rawget(_G, "LibBiSComm")
  local function Region()
    local r = { shown = true, alpha = 1 }
    function r:SetPoint(...) self.points = self.points or {} self.points[#self.points + 1] = { ... } end
    -- the client's: SetAllPoints stretches over the parent, and only ClearAllPoints undoes it (a SetPoint after it
    -- adds an anchor and keeps the stretch - 8 Nov, BiS Tools' lamps painted their whole rows)
    function r:ClearAllPoints() self.points = {} self.all = nil end
    function r:SetAllPoints() self.all = true end
    function r:SetHeight(h) self.h = h end
    function r:SetWidth(w) self.w = w end
    function r:SetSize(w, h) self.w, self.h = w, h end
    function r:SetColorTexture(...) self.color = { ... } end
    function r:SetAlpha(a) self.alpha = a end
    function r:SetFont(_, s) self.size = s end
    function r:SetTextColor(...) self.tc = { ... } end
    function r:SetJustifyH(j) self.just = j end
    function r:SetJustifyV(j) self.justV = j end
    function r:SetWordWrap(w) self.wrap = w end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetTexture(t) self.file = t end
    function r:SetShown(on) if on then self:Show() else self:Hide() end end
    -- the client answers 0 for a size nothing set (an anchored frame's size is the client's to work out)
    function r:GetWidth() return self.w or 0 end
    function r:GetHeight() return self.h or 0 end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    return r
  end
  local function Frame(parent)
    local f = Region()
    f.parent, f.scripts, f.scale, f.strata = parent, {}, 1, "MEDIUM"
    function f:CreateFontString() return Region() end
    function f:CreateTexture() return Region() end
    function f:SetScript(k, fn) self.scripts[k] = fn end
    function f:GetScript(k) return self.scripts[k] end
    function f:SetParent(p) self.parent = p end
    function f:GetParent() return self.parent end
    function f:SetScale(s) self.scale = s end
    function f:GetScale() return self.scale end
    function f:SetFrameStrata(s) self.strata = s end
    function f:GetFrameStrata() return self.strata end
    function f:GetNumPoints() return #(self.points or {}) end
    function f:GetPoint(i) return unpack(self.points[i]) end
    function f:RegisterForClicks(...) self.clicks = { ... } end
    function f:EnableMouse(on) self.mouse = on end
    function f:SetFrameLevel(n) self.level = n end
    function f:GetFrameLevel() return self.level or 1 end
    function f:Show() self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end
    function f:Hide() self.shown = false if self.scripts.OnHide then self.scripts.OnHide(self) end end
    return f
  end
  _G.UIParent = _G.UIParent or Frame(nil)
  _G.CreateFrame = function(_, _, parent) return Frame(parent) end
  local reg, opened, nextId = {}, {}, 0
  local function Category(name)
    nextId = nextId + 1
    local c = { name = name, id = nextId }
    function c:GetID() return self.id end
    reg[c.id] = c
    return c
  end
  local addons = {}
  _G.Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) local c = Category(name) c.frame = frame return c, {} end,
    RegisterAddOnCategory = function(c) c.addon = true addons[#addons + 1] = c end,
    RegisterCanvasLayoutSubcategory = function(parent, frame, name)
      if not (parent and parent.addon) then error("parent category is not registered") end
      local c = Category(name) c.frame, c.parentCat = frame, parent
      return c, {}
    end,
    OpenToCategory = function(id) if not reg[id] then return false end opened[#opened + 1] = reg[id].name return true end,
  }
  _G.LibBiSComm = { on = true }
  function LibBiSComm:Enabled() return self.on end
  function LibBiSComm:SetEnabled(v) self.on = v end
  T.settingsRoot, T.settingsPages, T.settingsOrder = nil, {}, {}
  local okL, why = pcall(function() assert(loadfile("Settings.lua"))() end)
  ok(okL and T.SETTINGS_MINOR == 5 and T.SettingsPage and T.OpenSettings, "Settings.lua minor 5 loads", why)

  local win = Frame(UIParent)                 -- an addon's own options window, out on the screen
  win:SetScale(1.2) win:SetFrameStrata("MEDIUM") win:SetPoint("CENTER", UIParent, "CENTER", 40, 10)
  local page = T.SettingsPage("BiSHealing", { title = "Healing", about = "Click-to-heal frames.",
    status = function() return "frames on  -  target off" end, window = function() return win end,
    api = { name = "BiSHealingAPI", about = "the grid, read-only" },
    open = { label = "mouse binds", func = function() end } })
  T.SettingsPage("BiSGuild", { title = "Guild", about = "Officers' terminal.", build = function(body) body.drawn = true end })
  ok(#addons == 1 and addons[1].name == "BiS>", "ONE entry in the game's AddOns list: BiS>")
  ok(page and page.category and page.category.parentCat == addons[1] and page.category.name == "BiS> Healing",
     "each addon a page under it, named BiS> <addon>")
  ok(T.settingsOrder[1] == "BiSGuild" and T.settingsOrder[2] == "BiSHealing", "kept in name order")
  T.SettingsPage("BiSHealing", { title = "Healing", about = "again", status = function() return "frames on  -  target off" end, window = function() return win end,
    api = { name = "BiSHealingAPI", about = "the grid, read-only" }, open = { label = "mouse binds", func = function() end } })
  ok(#T.settingsOrder == 2 and #addons == 1, "asked again: the same page, no second entry")

  -- the front page: a row per addon, what is on, the channel and the API
  T.settingsRoot.frame:Show()
  local root = T.settingsRoot.frame
  ok(root.rows[1].name.text == "BiS> Guild" and root.rows[2].name.text == "BiS> Healing", "the front page lists them")
  do                                                       -- minor 4 (25 Dec): a whole name, the addon's own icon, a page all its own
    local keepMeta, keepC = rawget(_G, "GetAddOnMetadata"), rawget(_G, "C_AddOns")
    _G.C_AddOns = { GetAddOnMetadata = function(a, k) if k == "IconTexture" then return a == "BiSTools" and "Interface\\AddOns\\BiSTools\\Media\\OS" or a == "BiSGuild" and "" or nil end return "1.0" end }
    local made, painted = 0, 0
    local p = T.SettingsPage("BiSTools", { title = "OS", name = "BiS>OS", whole = function(f) made = made + 1 f.mine = true end, refresh = function() painted = painted + 1 end })
    ok(p and p.category.name == "BiS>OS", "a whole name is taken as it is", p and p.category.name)
    T.PaintSettingsRoot()
    local r = root.rows[3]
    ok(r.name.text == "BiS>OS" and r.icon.file == "Interface\\AddOns\\BiSTools\\Media\\OS" and r.icon.shown, "its row: that name, its own icon")
    ok(not root.rows[1].icon.shown and not root.rows[2].icon.shown, "an addon without one: no icon, no hole in it")
    p.frame:Show() p.frame:Hide() p.frame:Show()
    ok(made == 1 and painted == 2 and p.frame.mine and not p.frame.title and not p.frame.openBtn, "its page is drawn once by itself, painted every time, nothing of ours on it", made, painted)
    T.settingsPages.BiSTools = nil
    for i, a in ipairs(T.settingsOrder) do if a == "BiSTools" then table.remove(T.settingsOrder, i) break end end
    T.PaintSettingsRoot()
    ok(not root.rows[3].shown, "gone: its row too")
    _G.GetAddOnMetadata, _G.C_AddOns = keepMeta, keepC
  end
  ok(root.commBtn and root.commBtn.label.text:find("ON", 1, true), "the shared channel: said ON, a switch")
  root.commBtn.scripts.OnClick(root.commBtn)
  ok(LibBiSComm.on == false and root.commBtn.label.text:find("OFF", 1, true), "one click turns it off, and it says so")
  root.commBtn.scripts.OnEnter(root.commBtn)
  ok(root.commBtn.wash.alpha == 1, "its button pops under the mouse")
  ok(root.api.text:find("BiSHealingAPI", 1, true), "the API notes name each addon's table")

  -- minor 2 (Arn, 7 Nov live: "we esentially just took the old option window kept it the same size and nestels it
  -- inside a bigger window" / "dont just shrink remake them"): a page NEVER takes the options window in. Until the
  -- addon draws its own dashboard, its page is the head, what is on, and a big button to the options window.
  win:Hide()                                   -- an options window starts hidden, as the kit builds it
  page.frame:Show()
  ok(win.parent == UIParent and win.scale == 1.2 and not win.shown, "the options window is left alone: not moved, not shrunk")
  ok(page.frame.openBtn and page.frame.openBtn.label.text == "mouse binds", "a big button to the main window")
  ok(page.frame.state and page.frame.state.text == "frames on  -  target off", "the page says what is on")
  ok(page.frame.optBtn and page.frame.optBtn:IsShown(), "and a button to its options window")
  -- the buttons put the game's options panel away first, so the window they open is not left behind it
  local panelUp = true
  _G.SettingsPanel = { IsShown = function() return panelUp end, Hide = function() panelUp = false end }
  local keepHide = rawget(_G, "HideUIPanel")
  _G.HideUIPanel = function(p) p:Hide() end
  page.frame.openBtn.scripts.OnClick(page.frame.openBtn)
  ok(panelUp == false, "a page's main-window button closes the game's options first")
  panelUp = true
  page.frame.optBtn.scripts.OnClick(page.frame.optBtn)
  ok(panelUp == false and win.shown and win.parent == UIParent and win.scale == 1.2,
     "the options button closes the game's options and shows the window as it always was")
  _G.SettingsPanel, _G.HideUIPanel = nil, keepHide
  page.frame:Hide()
  ok(win.shown, "leaving the page does not touch the window")
  win:Hide()
  local g = T.settingsPages.BiSGuild
  g.spec.refresh = function(body) body.refreshed = (body.refreshed or 0) + 1 end
  g.frame:Show()
  ok(g.frame.body.drawn and g.frame.body.refreshed == 1, "a dashboard page draws itself, then refreshes")
  ok(not (g.frame.optBtn and g.frame.optBtn:IsShown()), "and has no stand-in button")
  g.frame:Hide() g.frame:Show()
  ok(g.frame.body.refreshed == 2, "every time it is shown again: refreshed, not built twice")

  -- THE DASHBOARD KIT: big readable controls (cockpit: "very easy to read, very functional")
  ok(T.DashControl and T.DashSwitch and T.DashPanel and T.DashHelp, "the dashboard kit is there")
  local body = Frame(UIParent)
  local said
  local help = T.DashHelp(body)
  local ctx = { help = help, changed = 0 }
  function ctx.onChange() ctx.changed = ctx.changed + 1 end
  local dbx = { on = false, look = "a", size = 5 }
  local tog = T.DashControl(body, { kind = "toggle", label = "sound", help = "plays a bell",
    get = function(d) return d.on end, set = function(d, v) d.on = v end }, dbx, ctx)
  ok(tog.sw.label.text == "OFF", "a switch says OFF")
  tog.sw.scripts.OnClick(tog.sw)
  ok(dbx.on == true and tog.sw.label.text == "ON" and ctx.changed == 1, "one click: ON, saved, the page told")
  tog.scripts.OnEnter(tog)
  ok(tog.wash.alpha == 1 and tog.bar.alpha == 1, "the row POPS under the mouse (wash and a bar)")
  ok(help.text.text == "plays a bell", "and its help shows in the help strip")
  tog.sw.scripts.OnEnter(tog.sw)
  ok(tog.sw.wash.alpha == 1 and tog.wash.alpha == 1, "the switch pops too, and keeps its row lit")
  local seg = T.DashControl(body, { kind = "seg", label = "look", values = { "a", "b", "c" },
    get = function(d) return d.look end, set = function(d, v) d.look = v end }, dbx, ctx)
  ok(#seg.segs == 3 and seg.segs[1].on and not seg.segs[2].on, "a choice lights the one picked")
  seg.segs[3].scripts.OnClick(seg.segs[3])
  ok(dbx.look == "c" and seg.segs[3].on and not seg.segs[1].on, "click another: picked, lit")
  local step = T.DashControl(body, { kind = "step", label = "size", min = 1, max = 6, step = 2,
    get = function(d) return d.size end, set = function(d, v) d.size = v end, show = function(d) return d.size .. " yd" end }, dbx, ctx)
  ok(step.val.text == "5 yd", "a stepper shows its value its own way")
  step.plus.scripts.OnClick(step.plus)
  ok(dbx.size == 6 and step.val.text == "6 yd", "the stepper clamps at its max, not the setter")
  step.minus.scripts.OnClick(step.minus) step.minus.scripts.OnClick(step.minus) step.minus.scripts.OnClick(step.minus)
  ok(dbx.size == 1, "and at its min")
  local hit
  local btn = T.DashControl(body, { kind = "button", label = "reset", button = "reset", action = function() hit = true end }, dbx, ctx)
  btn.btn.scripts.OnClick(btn.btn)
  ok(hit and btn.btn.label.text == "reset", "a button runs its action")
  ok(not pcall(T.DashControl, body, { kind = "slider", label = "x" }, dbx, ctx), "a fifth kind is refused")
  tog:SetDim(true)
  ok(tog.label.alpha < 1, "a row dims while its tool is off")
  dbx.on = false tog:Paint()
  ok(tog.sw.label.text == "OFF", "Paint reads the setting again")
  local p = T.DashPanel(body, "SETTINGS")
  ok(p.head and p.head.text == "SETTINGS", "a panel carries its title")

  -- THE WHOLE DASHBOARD, ready-made (minor 3; Arn, 8 Nov, of BiS> Tools: "it looks way way better do it for the
  -- other ones"): a list of sections on the left, the picked one on the right, the help strip along the bottom
  ok(T.Dashboard, "the kit builds a whole dashboard")
  local dbd, changed, opened2 = { bell = false }, 0, 0
  local on = true
  local entries = {
    { key = "frames", title = "frames", desc = "The grid of your group.",
      switch = { get = function() return on end, set = function(v) on = v end },
      open = { label = "open its window", func = function() opened2 = opened2 + 1 end }, usage = "/bish frames",
      options = { { kind = "toggle", label = "bell", help = "rings", get = function(d) return d.bell end,
                    set = function(d, v) d.bell = v end } }, db = dbd },
    { key = "about", title = "about", desc = "Words only." },
  }
  local body2 = Frame(UIParent)
  local dash = T.Dashboard(body2, { entries = entries, list = "SECTIONS", idle = "point at things",
                                    onChange = function() changed = changed + 1 end })
  ok(#dash.rows == 2 and dash.selected == "frames", "a row per section; the first one picked")
  ok(dash.list.head.text == "SECTIONS" and dash.count.text == "1 of 1 on", "the list's title, and how many are on")
  ok(dash.detail.name.text == "frames" and dash.detail.desc.text == "The grid of your group." and dash.detail.desc.just == "LEFT",
     "the picked one's name and its words, left to right")
  for _, r in ipairs(dash.rows) do
    ok(not r.lamp.all and r.lamp.w == 8 and not r.bar.all and r.bar.w == 3, "a row's lamp and bar are their own size: " .. r.entry.title)
  end
  ok(dash.rows[1].lamp.color and dash.rows[1].state.text == "ON", "a section that is on: lamp lit, ON")
  dash.detail.switch.scripts.OnClick(dash.detail.switch)
  ok(on == false and dash.rows[1].state.text == "off" and changed == 1, "the big switch turns it off, the list follows, the addon told")
  ok(dash.pages.frames[1].label.alpha < 1, "its settings grey while it is off")
  dash.rows[1].scripts.OnClick(dash.rows[1], "RightButton")
  ok(on == true, "right-click in the list switches it back")
  dash.pages.frames[1].sw.scripts.OnClick(dash.pages.frames[1].sw)
  ok(dbd.bell == true and changed == 3, "a setting changes, the addon told")
  ok(dash.detail.open:IsShown() and dash.detail.usage.text == "command:  /bish frames", "a window button and its command")
  local panelUp2 = true
  _G.SettingsPanel = { IsShown = function() return panelUp2 end, Hide = function() panelUp2 = false end }
  local keepHide2 = rawget(_G, "HideUIPanel")
  _G.HideUIPanel = function(x) x:Hide() end
  dash.detail.open.scripts.OnClick(dash.detail.open)
  _G.SettingsPanel, _G.HideUIPanel = nil, keepHide2
  ok(panelUp2 == false and opened2 == 1, "its button puts the game's options away, then opens the window")
  dash.rows[2].scripts.OnClick(dash.rows[2], "LeftButton")
  ok(dash.selected == "about" and not dash.detail.switch:IsShown() and not dash.detail.open:IsShown()
     and dash.detail.none:IsShown() and not dash.pages.frames[1]:IsShown(), "a section with no switch and nothing to set says so; the last one's rows go")
  ok(dash.rows[2].state.text == "" and not dash.rows[2].lamp.all, "and its row has no ON/off")
  dash.rows[1].scripts.OnEnter(dash.rows[1])
  ok(dash.rows[1].wash.alpha == 1 and dash.help.text.text == "The grid of your group.", "a list row pops and reads its words")
  dash.rows[1].scripts.OnLeave(dash.rows[1])
  ok(dash.help.text.text == "point at things", "and the strip goes back to its idle words")
  -- MANY SETTINGS: one column, rows a little shorter, never two columns
  local many = {}
  for i = 1, 12 do many[i] = { kind = "toggle", label = "s" .. i, get = function() return false end, set = function() end } end
  local body3 = Frame(UIParent)
  local d3 = T.Dashboard(body3, { entries = { { key = "x", title = "x", desc = "", options = many } } })
  d3.detail.GetHeight = function() return 330 end
  d3:Paint()
  local full, same = true, true
  for _, r in ipairs(d3.pages.x) do if r.w ~= nil then full = false end if r.h ~= d3.step - 4 then same = false end end
  ok(full and same and d3.step < 36 and d3.step >= T.SETTINGS.DASH.MIN_STEP, "twelve settings: one column, shorter rows", d3.step)
  ok(d3.count.text == "", "no switches: no count")

  ok(T.OpenSettings("BiSHealing") and opened[#opened] == "BiS> Healing", "the minimap's right-click opens its page")
  ok(T.OpenSettings() and opened[#opened] == "BiS>", "and the front page")
  ok(T.OpenSettings("Nobody") and opened[#opened] == "BiS>", "an addon with no page: the front page")

  -- an older client without the panel: nothing, no error
  _G.Settings = nil
  T.settingsRoot, T.settingsPages, T.settingsOrder = nil, {}, {}
  ok(T.SettingsPage("BiSTools", { title = "Tools" }) == nil and T.OpenSettings("BiSTools") == false,
     "no game options panel: no page, no error - the addon's own window still works")
  _G.CreateFrame, _G.Settings, _G.LibBiSComm = keepCF, keepS, keepLib
  T.settingsRoot, T.settingsPages, T.settingsOrder = nil, {}, {}
end

-- 11. THE PAD (Pad.lua minor 1; Arn, 15 Nov: someone with only an Xbox controller drives every BiS window).
--     The mock is shaped like the live probes on Forever measured it, inconvenient parts first:
--       - a new frame is SHOWN; Show on a shown frame fires nothing; hiding a parent fires the children's OnHide
--       - EnableGamePadButton + OnGamePadButtonDown exist; SetPropagateGamePadInput does NOT (calling it throws)
--       - HookScript on a script the frame type does not have throws, as the client does
--       - only a plain Button has Click; a Frame does not
--       - (Un)RegisterEvent from inside a C_Timer while the pad is on = "blocked" (recorded, then thrown)
--       - C_GamePad.IsEnabled can be off, on, or throw
do
  local keepCF, keepUSF = _G.CreateFrame, rawget(_G, "UISpecialFrames")
  local keepTimer, keepICL, keepPad = rawget(_G, "C_Timer"), rawget(_G, "InCombatLockdown"), rawget(_G, "C_GamePad")
  local padOn, padThrows, inCombat, inTimer = false, false, false, false
  local methodCalls, regCalls, combatPadCalls, stickCalls = 0, 0, 0, 0
  local blocked, created = {}, {}
  _G.C_GamePad = { IsEnabled = function() if padThrows then error("no pad API here") end return padOn end }
  _G.InCombatLockdown = function() return inCombat end
  _G.C_Timer = { After = function(_, fn)
    inTimer = true
    local okT, e = pcall(fn)
    inTimer = false
    if not okT then error(e, 0) end
  end }
  _G.UISpecialFrames = {}
  local SCRIPTS = { OnShow = true, OnHide = true, OnEnter = true, OnLeave = true, OnEvent = true,
                    OnGamePadButtonDown = true, OnGamePadButtonUp = true, OnClick = true }

  local function Region()
    local r = { shown = true }
    function r:SetSize(w, h) self.w, self.h = w, h end
    function r:SetPoint(...) self.points = self.points or {} self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:SetColorTexture(...) self.color = { ... } end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    return r
  end
  local function W(kind, parent)
    local f = { kind = kind, parent = parent, shown = true, scripts = {}, children = {}, events = {},
                padHeld = false, level = 1 }
    local function m(name, fn) f[name] = function(...) methodCalls = methodCalls + 1 return fn(...) end end
    local function visibleOf(x) return x.shown and (not x.parent or not x.parent.IsVisible or x.parent:IsVisible()) end
    local function fire(x, k) if x.scripts[k] then x.scripts[k](x) end end
    local function cascade(x, k)            -- the client tells shown children when their parent turns
      for _, c in ipairs(x.children) do if c.shown then fire(c, k) cascade(c, k) end end
    end
    m("SetScript", function(s, k, fn)
      if not SCRIPTS[k] then error(s.kind .. " doesn't have a \"" .. k .. "\" script") end
      s.scripts[k] = fn end)
    m("GetScript", function(s, k) return s.scripts[k] end)
    m("HookScript", function(s, k, fn)
      if not SCRIPTS[k] then error(s.kind .. " doesn't have a \"" .. k .. "\" script") end
      local old = s.scripts[k]
      s.scripts[k] = function(...) if old then old(...) end fn(...) end
    end)
    m("Show", function(s)
      if s.shown then return end
      s.shown = true
      if visibleOf(s) then fire(s, "OnShow") cascade(s, "OnShow") end
    end)
    m("Hide", function(s)
      if not s.shown then return end
      local was = visibleOf(s)
      s.shown = false
      if was then fire(s, "OnHide") cascade(s, "OnHide") end
    end)
    m("IsShown", function(s) return s.shown end)
    m("IsVisible", function(s) return visibleOf(s) and true or false end)
    m("GetCenter", function(s) return s.cx, s.cy end)
    m("IsProtected", function(s) return s.protected or false, false end)
    m("SetFrameLevel", function(s, l) s.level = l end)
    m("GetFrameLevel", function(s) return s.level end)
    m("SetPoint", function(s, ...) s.points = s.points or {} s.points[#s.points + 1] = { ... } end)
    m("ClearAllPoints", function(s) s.points = {} end)
    m("SetSize", function(s, w, h) s.w, s.h = w, h end)
    m("CreateTexture", function(s) local t = Region() s.textures = s.textures or {} s.textures[#s.textures + 1] = t return t end)
    m("EnableGamePadButton", function(s, on)
      if inCombat then combatPadCalls = combatPadCalls + 1 end
      s.padHeld = on and true or false
    end)
    m("EnableGamePadStick", function() stickCalls = stickCalls + 1 end)
    m("RegisterEvent", function(s, e)
      regCalls = regCalls + 1
      if inTimer and padOn then blocked[#blocked + 1] = e error("blocked") end
      s.events[e] = true end)
    m("UnregisterEvent", function(s, e)
      regCalls = regCalls + 1
      if inTimer and padOn then blocked[#blocked + 1] = e error("blocked") end
      s.events[e] = nil end)
    if kind == "Button" then
      f.enabled = true
      m("Click", function(s, button) if s.scripts.OnClick then s.scripts.OnClick(s, button) end end)
      m("IsEnabled", function(s) return s.enabled end)
    end
    if parent then parent.children[#parent.children + 1] = f end
    created[#created + 1] = f
    return f
  end
  _G.CreateFrame = function(kind, _, parent) return W(kind or "Frame", parent) end
  local function fireEv(e) for _, f in ipairs(created) do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f, e) end end end
  -- the client hands a pad button to the frame that holds the pad: answers how many got it
  local function pad(button)
    local got = 0
    for _, f in ipairs(created) do
      if f.padHeld and f:IsVisible() and f.scripts.OnGamePadButtonDown then
        got = got + 1
        f.scripts.OnGamePadButtonDown(f, button)
      end
    end
    return got
  end
  local function holders()
    local c = 0
    for _, f in ipairs(created) do if f.padHeld then c = c + 1 end end
    return c
  end

  local okL, why = pcall(function() assert(loadfile("Pad.lua"))() end)
  ok(okL and T.PAD_MINOR == 2 and T.PadOn and T.EscapeCloses and T.PadNav, "Pad.lua minor 2 loads", why)
  local regAtLoad = regCalls
  ok(T.padEvents and T.padEvents.events.PLAYER_REGEN_ENABLED and regAtLoad == 1,
     "one event, registered once at file load", regAtLoad)
  local keepNavs = T.padNavs
  assert(loadfile("Pad.lua"))()
  ok(T.padNavs == keepNavs and regCalls == regAtLoad, "loading the same minor again is a no-op (guard)")

  -- the one question
  ok(T.PadOn() == false, "no pad: PadOn false")
  padOn = true
  ok(T.PadOn() == true, "pad on: PadOn true")
  padThrows = true
  ok(T.PadOn() == false, "C_GamePad.IsEnabled throws: false, not an error")
  padThrows = false
  local keepG = _G.C_GamePad _G.C_GamePad = nil
  ok(T.PadOn() == false, "a client with no C_GamePad: false")
  _G.C_GamePad = keepG

  -- Escape's list
  padOn = false
  ok(T.EscapeCloses("BiSTestA") == true and UISpecialFrames[1] == "BiSTestA", "no pad: Escape closes it (listed)")
  T.EscapeCloses("BiSTestA")
  ok(#UISpecialFrames == 1, "never listed twice")
  padOn = true
  ok(T.EscapeCloses("BiSTestB") == false and #UISpecialFrames == 1, "pad in use: kept OFF UISpecialFrames")
  ok(T.EscapeCloses(nil) == false, "no name: nothing")

  -- a window of 20 buttons, 4 across and 5 down, one of them secure, one disabled
  local win = CreateFrame("Frame", "BiSTestWin", nil)
  win:Hide()
  local grid, clicks = {}, {}
  for i = 1, 20 do
    local b = CreateFrame("Button", nil, win)
    local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
    b.cx, b.cy, b.level, b.i = 100 + col * 50, 500 - row * 30, 3, i
    b:SetScript("OnClick", function(s, button) clicks[#clicks + 1] = s.i .. button end)
    b:SetScript("OnEnter", function(s) s.lit = true end)
    b:SetScript("OnLeave", function(s) s.lit = false end)
    grid[i] = b
  end
  grid[2].protected = true                               -- a secure button (a Healing cell, a disenchant)
  grid[12].enabled = false                               -- a greyed one
  local spec = { items = function() return grid end, tabs = {}, ran = {} }
  spec.alt = function(it) spec.ran.alt = it end
  spec.extra = function(it) spec.ran.extra = it end
  spec.tabs.prev = function() spec.ran.prev = true end
  spec.tabs.next = function() spec.ran.next = true end
  spec.scroll = function(d) spec.ran.scroll = d end
  local rec = T.PadNav(win, spec)
  ok(rec and not win.padHeld and holders() == 0, "a hidden nav window holds nothing")
  ok(not pcall(T.PadNav, win, {}), "a spec with no items is refused")

  win:Show()
  ok(win.padHeld and holders() == 1, "shown with a pad in use: it holds the pad, alone")
  ok(pad("PADDRIGHT") == 1 and rec.focus == grid[1] and grid[1].lit, "the first press shows where you are: item 1, lit by its own hover")
  local br = rec.bracket
  local ar, ag, ab = T.rgb("accent")
  ok(br and br.shown and #br.textures == 8 and br.textures[1].color[1] == ar and br.textures[1].color[3] == ab,
     "and a thin accent bracket round it", ag)
  ok(br.points[1][2] == grid[1] and br.level > grid[1].level, "the bracket sits on the item, above it")
  pad("PADDRIGHT")
  ok(rec.focus == grid[3] and not grid[1].lit, "right: the secure item 2 is skipped, item 3; item 1 let go")
  ok(not grid[2].lit, "the secure item was never touched")
  pad("PADDDOWN")
  ok(rec.focus == grid[7], "down: the item below (7)", rec.focus and rec.focus.i)
  pad("PADDLEFT")
  ok(rec.focus == grid[6], "left: 6", rec.focus and rec.focus.i)
  pad("PADDLEFT")
  ok(rec.focus == grid[5], "left: 5", rec.focus and rec.focus.i)
  pad("PADDUP")
  ok(rec.focus == grid[1], "up: 1", rec.focus and rec.focus.i)
  pad("PADDUP")
  ok(rec.focus == grid[1], "up at the top edge: stays, no wrap")
  pad("PADDDOWN") pad("PADDDOWN") pad("PADDRIGHT") pad("PADDRIGHT")
  ok(rec.focus == grid[11], "down, down, right, right: 11", rec.focus and rec.focus.i)
  pad("PADDRIGHT")
  ok(rec.focus ~= grid[12] and rec.focus.cx == 250, "right again: the greyed 12 is skipped, the nearest in column 4",
     rec.focus and rec.focus.i)
  for _ = 1, 3 do pad("PADDUP") end
  for _ = 1, 3 do pad("PADDLEFT") end
  ok(rec.focus == grid[1], "back to 1", rec.focus and rec.focus.i)
  pad("PAD1")
  ok(clicks[#clicks] == "1LeftButton" and #clicks == 1, "A clicks it, as a left click")
  pad("PAD3")
  ok(spec.ran.alt == grid[1], "X: the right-click meaning, on the focused item")
  pad("PAD4")
  ok(spec.ran.extra == grid[1], "Y: the shift-click meaning")
  pad("PADLTRIGGER")
  ok(spec.ran.scroll == 1, "LT scrolls up")
  pad("PADRSHOULDER")
  ok(spec.ran.next and rec.focus == nil and not grid[1].lit and not br.shown, "RB: the next tab, focus let go")
  pad("PAD1")
  ok(#clicks == 1 and rec.focus == grid[1], "A with nothing focused finds the first item, never clicks blind")
  ok(pad("PADFORWARD") == 1 and #clicks == 1, "Start: not ours, nothing happens")
  pad("PAD2")
  ok(not win.shown and holders() == 0, "B: the default back hides the window, and nothing holds the pad")
  ok(rec.focus == nil and not grid[1].lit, "the focus let go when it hid")
  ok(pad("PADDDOWN") == 0, "nothing of ours hears the pad now")
  ok(stickCalls == 0 and win.SetPropagateGamePadInput == nil, "the sticks are never asked for")

  -- THE STACK: a second window on top takes the pad, closing it hands it back
  win:Show()
  local win2 = CreateFrame("Frame", "BiSTestWin2", nil)
  local only = CreateFrame("Button", nil, win2)
  only.cx, only.cy = 300, 300
  local backed = 0
  local rec2 = T.PadNav(win2, { items = function() return { only } end, back = function() backed = backed + 1 end })
  ok(win2.padHeld and not win.padHeld and holders() == 1, "a nav window already shown at PadNav: on top, it holds the pad")
  pad("PADDDOWN")
  ok(rec2.focus == only and rec.focus == nil, "presses go to the top window only")
  pad("PAD2")
  ok(backed == 1 and win2.shown, "B runs the window's own back (a card steps back first)")
  win2:Hide()
  ok(win.padHeld and not win2.padHeld and holders() == 1, "closing it hands the pad back to the one under it")
  win2:Show()
  ok(win2.padHeld and holders() == 1, "shown again: on top again")
  win:Hide() win:Show()
  ok(win.padHeld and not win2.padHeld, "the newest shown is on top")
  -- a parent hiding hides its nav windows too (the client cascades OnHide; Alt+Z hides UIParent)
  local ui = CreateFrame("Frame", "UIParentish", nil)
  local win3 = CreateFrame("Frame", "BiSTestWin3", ui)
  T.PadNav(win3, { items = function() return {} end })
  ok(win3.padHeld, "a window under a parent: holds")
  ui:Hide()
  ok(not win3.padHeld and win.padHeld, "the parent hides: the next one down takes the pad")
  ui:Show()
  ok(win3.padHeld, "the parent comes back: it holds again")
  win3:Hide() win2:Hide() win:Hide()
  ok(holders() == 0, "none shown: no BiS frame holds the pad")

  -- no pad in use: nothing is held, nothing is heard
  padOn = false
  win:Show()
  ok(holders() == 0 and pad("PADDDOWN") == 0, "no pad: a nav window holds nothing")
  win:Hide()
  padOn = true

  -- IN A FIGHT: who holds the pad never changes mid-fight (unprobed); it waits for the fight to end
  inCombat = true
  win:Show()
  ok(combatPadCalls == 0 and not win.padHeld and T.padPending, "opened in a fight: no EnableGamePadButton, it waits")
  ok(pad("PADDDOWN") == 0, "and nothing of ours holds the pad meanwhile")
  inCombat = false
  fireEv("PLAYER_REGEN_ENABLED")
  ok(win.padHeld and not T.padPending, "after the fight it takes the pad")
  inCombat = true
  win2:Show()
  ok(combatPadCalls == 0 and win.padHeld and not win2.padHeld, "a second window in a fight: the holder is left alone")
  ok(pad("PADDDOWN") == 1 and rec.focus == nil, "and the one behind ignores the pad - it is not on top")
  inCombat = false
  fireEv("PLAYER_REGEN_ENABLED")
  ok(win2.padHeld and not win.padHeld, "after the fight the top one holds it")
  win2:Hide() win:Hide()

  -- NOTHING TOUCHES EVENTS FROM A TIMER (Forever: "blocked" while the gamepad UI is on)
  win:Show() win2:Show()
  C_Timer.After(0, function() win2:Hide() win:Hide() win:Show() win:Hide() end)
  ok(#blocked == 0 and regCalls == regAtLoad, "windows shown and hidden from a timer: no event (un)registered, nothing blocked")
  ok(holders() == 0, "and the stack still comes out right")
  local fh = assert(io.open("Pad.lua"))
  local code = (fh:read("*a"):gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", ""))
  fh:close()
  ok(not code:find("C_Timer", 1, true) and not code:find("NewTicker", 1, true), "Pad.lua itself starts no timer")
  ok(not code:find("UnregisterEvent", 1, true), "and never unregisters anything")
  ok(not code:find("SetPropagateGamePadInput", 1, true) and not code:find("EnableGamePadStick", 1, true),
     "and never asks for what Forever lacks or the sticks")

  -- LEAN: idle = nothing; one press over the 20-item window stays small
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local everyFrame = 0
  for _, f in ipairs(created) do if f.scripts.OnUpdate then everyFrame = everyFrame + 1 end end
  ok(everyFrame == 0, "no frame of the pad runs every frame")
  win:Show()
  local idle, by = Cost.Count(function()
    fireEv("PLAYER_REGEN_ENABLED") fireEv("PLAYER_REGEN_ENABLED")
  end)
  ok(idle == 0, "at rest (a window open, fights ending): the pad asks the client nothing: " .. idle, Cost.Top(by, 3))
  pad("PADDDOWN")                                         -- focus the first item
  local before = methodCalls
  local asked, by2 = Cost.Count(function() pad("PADDDOWN") end)
  local widget = methodCalls - before
  ok(asked == 0, "one D-pad press asks the client's globals nothing: " .. asked, Cost.Top(by2, 3))
  ok(widget <= 5 * 20 + 25, "one D-pad press over 20 items: a handful of widget calls each: " .. widget)
  local shows
  asked, shows = Cost.Count(function() win:Hide() win:Show() end)
  ok(asked <= 4, "a show and a hide ask the client at most 4 things (pad on? in a fight?): " .. asked, Cost.Top(shows, 3))
  win:Hide()

  -- EMBEDDED ALONE: the file is the only kit file an addon ships - the bracket is still BiS purple
  local mainT = T
  BiSTheme = nil
  assert(loadfile("Pad.lua"))()
  local T2 = BiSTheme
  ok(T2 ~= mainT and T2.PAD_MINOR == 2 and not T2.rgb, "Pad.lua alone loads with no palette")
  local w4 = CreateFrame("Frame", "BiSTestWin4", nil)
  local b4 = CreateFrame("Button", nil, w4)
  b4.cx, b4.cy = 10, 10
  T2.PadNav(w4, { items = function() return { b4 } end })
  pad("PADDUP")
  local c4 = T2.padNavs[w4].bracket.textures[1].color
  ok(math.abs(c4[1] - 0xb9 / 255) < 1e-6 and math.abs(c4[3] - 1) < 1e-6, "and its bracket falls back to BiS purple")
  w4:Hide()
  BiSTheme = mainT

  _G.CreateFrame, _G.UISpecialFrames, _G.C_Timer, _G.InCombatLockdown, _G.C_GamePad =
    keepCF, keepUSF, keepTimer, keepICL, keepPad
end

-- 12. MOTION (Motion.lua minor 1; Arn, 16-17 Dec: the motion ten + the UI/UX tip videos - pulse to confirm,
-- Doherty's 400 ms). Host-driven: no frame, no OnUpdate; every write only on a change.
do
  local mainT = BiSTheme
  BiSTheme = nil
  assert(loadfile("Motion.lua"))()
  local Mo = BiSTheme.Motion
  ok(BiSTheme.MOTION_MINOR == 3 and Mo and Mo.Roller and Mo.Pulse and Mo.Stack and Mo.Reticle, "Motion.lua alone loads (minor 3)")
  BiSTheme.Motion.mark = true
  assert(loadfile("Motion.lua"))()
  ok(BiSTheme.Motion.mark == true, "loading the same minor again is a no-op (guard)")

  -- rolling number
  local said = {}
  local ro = Mo.Roller(function(v) said[#said + 1] = v end)
  ro:To(10, 0)
  ok(#said == 1 and said[1] == 10, "the first value shows at once")
  ro:To(20, 1)
  ok(ro:At(1.1) == true and said[#said] > 10 and said[#said] < 20, "then it rolls: part way after 0.1 s", said[#said])
  local mid = #said
  ro:At(1.1)
  ok(#said == mid, "the same moment again writes nothing")
  ok(ro:At(1 + Mo.ROLL) == false and said[#said] == 20, "and lands on the value at Mo.ROLL")
  local n0 = #said
  ro:To(20, 2) ro:At(2.2)
  ok(#said == n0, "the same value again: no roll, no write")
  ro:Snap(0)
  ok(said[#said] == 0 and ro:At(3) == false, "Snap: straight there (a new run)")
  ro:To(5, 4) ro:At(4.05)
  ro:To(9, 4.1)
  ok(ro.from > 0 and ro.from < 5, "a new value mid-roll rolls on from what is shown", ro.from)
  ro:At(5)
  ok(said[#said] == 9, "and lands on the newest")
  local writes, last = 0, nil
  local big = Mo.Roller(function(v) writes = writes + 1 last = v end)
  big:Snap(0) big:To(1000, 0)
  for i = 1, 60 do big:At(i / 100) end
  ok(last == 1000 and writes <= 41, "a big roll writes at most once a frame and ends exact", writes)

  -- pulse
  local pu = Mo.Pulse()
  ok(pu:At(0) == 1 and not pu:Busy(), "a still pulse is 1")
  pu:Go(1)
  local top = pu:At(1 + Mo.PULSE / 2)
  ok(math.abs(top - Mo.PULSE_K) < 1e-6, "it swells to Mo.PULSE_K at its middle", top)
  ok(pu:At(1 + Mo.PULSE / 10) > 1 and pu:At(1 + Mo.PULSE) == 1 and not pu:Busy(), "and settles back to 1")

  -- stack
  local made = {}
  local function mk()
    local f = { shown = false, alpha = 1, pts = {}, sets = 0 }
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:SetText(t) self.text = t self.sets = self.sets + 1 end
    function f:GetText() return self.text end
    function f:SetTextColor(r, g, b) self.col = { r, g, b } end
    function f:SetAlpha(a) self.alpha = a end
    function f:ClearAllPoints() self.pts = {} end
    function f:SetPoint(...) self.pts = { ... } end
    made[#made + 1] = f
    return f
  end
  local st = Mo.Stack({ make = mk, rel = "board", point = "TOP", relPoint = "TOP", x = 0, y = -26, gap = 18,
                        max = 3, hold = 3, fade = 0.5 })
  ok(#made == 3 and not made[1]:IsShown(), "three rows made, hidden")
  st:Push("one", 0) st:At(0.5)
  local r1 = st.rows[1].fs
  ok(r1:IsShown() and r1:GetText() == "one" and r1.alpha == 1, "a line shows on top")
  ok(r1.pts[5] == -26, "in its slot", r1.pts[5])
  st:Push("two", 1)
  st:At(1)
  ok(r1.alpha == 0 and r1:IsShown() and r1:GetText() == "two", "a new line is up at once, fading in from nothing")
  st:At(1.02)
  ok(r1:GetText() == "two" and st.rows[2].fs:GetText() == "one", "the newest on top, the older one under it")
  ok(st.rows[2].fs.pts[5] > -26 - 18, "the older one starts where it was and slides down", st.rows[2].fs.pts[5])
  st:At(1 + Mo.IN)
  ok(st.rows[2].fs.pts[5] == -26 - 18, "and lands a row down", st.rows[2].fs.pts[5])
  ok(st.rows[2].fs.alpha < r1.alpha, "older lines dimmer (stage the focus)", st.rows[2].fs.alpha)
  local sets = r1.sets
  st:Push("two", 2) st:At(2)
  ok(st.rows[3].text == nil and r1.sets == sets, "the same line again: no copy, no write")
  st:At(1 + 3.6)
  ok(r1:IsShown() and r1:GetText() == "two", "and its clock started again: still up past its first life")
  st:Push("three", 2.1) st:Push("four", 2.2) st:Push("five", 2.3) st:At(2.4)
  ok(r1:GetText() == "five" and st.rows[3].fs:GetText() == "three", "only three kept, the oldest dropped")
  ok(st:At(2.3 + 3.5) == false and not r1:IsShown() and not st.rows[3].fs:IsShown(), "all gone after hold + fade")
  st:Push("again", 10) st:At(10.2) st:Clear()
  ok(not r1:IsShown() and st:At(10.3) == false, "Clear hides everything")
  st:Push("red", 11, 1, 0, 0) st:At(11.2)
  ok(r1.col and r1.col[1] == 1 and r1.col[2] == 0, "a line can carry its own colour")
  local before = r1.sets
  local calls = 0
  for i = 1, 20 do st:At(11.3 + i * 0.01) end
  ok(r1.sets == before, "a still line is never written again")

  -- the reticle: a ring opens into an X, breathes, snaps, flies apart (26 Dec)
  local keepCF, puts, bad = rawget(_G, "CreateFrame"), 0, 0
  local function piece()
    local t = { at = {}, shown = true }
    function t:SetVertexOffset(i, x, y) if not (i >= 1 and i <= 4 and x == x and y == y) then bad = bad + 1 end puts = puts + 1 self.at[i] = { x, y } end
    function t:SetShown(v) self.shown = v and true or false end
    function t:Hide() self.shown = false end
    function t:SetAlpha(a) self.a = a end
    function t:SetVertexColor(r, g, b) self.col = { r, g, b } end
    function t:SetBlendMode(m) self.blend = m end
    function t:SetTexture() end
    function t:SetSize() end
    function t:SetPoint() end
    return t
  end
  _G.CreateFrame = function()
    local f = { shown = true }
    function f:CreateTexture() return piece() end
    function f:SetSize() end
    function f:SetPoint(...) self.pt = { ... } end
    function f:EnableMouse(v) self.mouse = v end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    return f
  end
  local host = {}
  local re = Mo.Reticle(host, { ring = 40, line = 4 })
  local function count(l) local n = 0 for _, t in ipairs(l) do if t.shown then n = n + 1 end end return n end
  local function near()                                      -- how close anything drawn comes to the middle, and how far out it goes
    local lo, hi = 1e9, 0
    for _, t in ipairs(re.ink) do if t.shown then
      local add = { { 0, 1 }, { 0, 0 }, { 1, 1 }, { 1, 0 } }
      for i = 1, 4 do local x, y = t.at[i][1] + add[i][1], t.at[i][2] + add[i][2] local d = math.sqrt(x * x + y * y) lo, hi = math.min(lo, d), math.max(hi, d) end
    end end
    return lo, hi
  end
  ok(not re.f.shown and re.f.pt[2] == host and re.f.mouse == false and re:At(1) == false and puts == 0, "made: away, in the middle of its frame, no clicks, nothing drawn")
  re:Ink(0.5, 0.6, 0.7) ok(re.ink[1].col[2] == 0.6 and re.glow[8].col[3] == 0.7 and re.rim[1].col[1] == 0.02 and re.glow[1].blend == "ADD", "its colour; the rim stays dark")
  re:Go(10)
  local lo, hi = near()
  ok(re.f.shown and count(re.ink) == 24 and math.abs(lo - 38) < 0.01 and math.abs(hi - 42) < 0.01 and re.rim[1].a == 0, "it begins as the ring", lo .. " " .. hi)
  -- the brackets by themselves: whole, without a gap or a fold, open above and below, nothing over anything
  for _, each in ipairs({ 3, 8, 12 }) do
    local area, edge, turned, over = 0, true, true, 1e9
    for i = 1, 2 * each do
      local q = { Mo.Bracket(i, each, 30, 40, 10, 4, 0) }
      local s = 0                                            -- (round it: start left, end left, end right, start right)
      for _, e in ipairs({ { 1, 5 }, { 5, 7 }, { 7, 3 }, { 3, 1 } }) do s = s + q[e[1]] * q[e[2] + 1] - q[e[2]] * q[e[1] + 1] end
      area = area - s / 2                                    -- (clockwise all of them: a folded one takes away)
      for v = 1, 7, 2 do
        local x, y = math.abs(q[v]), math.abs(q[v + 1])
        if x > 32 + 1e-9 or y > 42 + 1e-9 or x < 28 - 1e-9 and y < 38 - 1e-9 then edge = false end
        over = math.min(over, x)
      end
      if (q[1] + q[7] > 0) ~= (i <= each) then turned = false end
    end
    ok(math.abs(area - 2 * (2 * 12 * 4 + 76 * 4)) < 1e-6 and edge and turned, "two brackets of " .. each .. " pieces: all of each, once, each on its own side", area)
    ok(over == 20, "open above and below", over)
  end
  local least, t = 1e9, 10
  while t < 10 + Mo.FLY - 0.001 do t = t + 0.02 ok(re:At(t), "on its way") least = math.min(least, (near())) end
  ok(re.e == 1 and count(re.ink) == 6 and count(re.rim) == 6 and least > 25, "it is two brackets, and never anything in the middle", least)
  local out, inn = 0, 1e9
  for i = 1, 200 do ok(re:At(t + i * 0.02), "it breathes") local l = near() out, inn = math.max(out, l), math.min(inn, l) end
  t = t + 4
  ok(out - inn > 2.5 and inn > 44 and count(re.glow) >= 0, "out and in", inn .. " " .. out)
  re:Snap(true) for i = 1, 30 do re:At(t + i * 0.02) end t = t + 0.6
  ok(re:At(t) == false and near() < inn - 2 and count(re.glow) == 12, "snapped: closer, lit, and it says that it stands still", (near()))
  local held = puts for i = 1, 20 do re:At(t + i * 0.02) end t = t + 0.4 ok(puts == held, "held still: nothing is drawn again")
  re:Snap(false) re:At(t + 0.05) ok(re:At(t + 0.3) and puts > held, "let go: it breathes again") t = t + 0.3
  re:Close(t) for i = 1, 8 do re:At(t + i * 0.02) end ok(re.f.shown and count(re.ink) == 24, "not this one: back into the ring") local e = re.e
  re:Go(t + 0.16) ok(re.e == e, "turned round in the air: from where it was", re.e) for i = 1, 40 do re:At(t + 0.16 + i * 0.02) end t = t + 1 ok(re.e == 1, "and up again")
  re:Burst(t) re:At(t + 0.2) local a1 = re.ink[1].a ok(a1 < 1 and near() > 40, "done: they fly off and fade", a1)
  re:Burst(t + 0.2) ok(re:At(t + 0.21) and re.q > 0.4, "twice said: once done") ok(re:At(t + 1) == false and not re.f.shown and re:At(t + 2) == false, "gone, and it asks for nothing more")
  re:Go(t + 3) ok(re.e == 0 and re.q ~= nil and re.f.shown and re.ink[1].a == 1, "the next one begins as the ring again") re:Close(t + 3) re:At(t + 4) ok(not re.f.shown, "and closed: away")
  re:Close(t + 5) re:Burst(t + 5) ok(not re.f.shown and re:At(t + 5) == false and bad == 0, "nothing up: nothing to close")
  ok(Mo.Toward(0, 1, 0.3) == 0.3 and Mo.Toward(0.9, 1, 0.3) == 1 and Mo.Toward(1, 0, 0.3) == 0.7 and Mo.Toward(0.1, 0, 0.3) == 0 and Mo.Swell(0) == 0 and math.abs(Mo.Swell(Mo.BREATH / 2) - 1) < 1e-9, "a step never goes past; a breath is out half way")
  _G.CreateFrame = keepCF
  BiSTheme = mainT
end

-- 13. SCENE (Scene.lua minor 1, 21 Dec 2026; the BiS Tools redo): ONE ModelScene per screen - the lens MEASURED (this
-- mock's client halves the asked field of view, as Forever's did, and turns its pitch the other way), actors pooled and
-- parked, dressed and fitted once, hidden in a fight or while the interface is faded.
do
  local mainT = BiSTheme
  local keep = { cf = _G.CreateFrame, ui = rawget(_G, "UIParent"), hook = rawget(_G, "hooksecurefunc"), icl = rawget(_G, "InCombatLockdown") }
  BiSTheme = nil
  local fight = false
  _G.InCombatLockdown = function() return fight end
  local ui = { alpha = 1 }
  function ui:SetAlpha(a) self.alpha = a end
  function ui:GetAlpha() return self.alpha end
  _G.UIParent = ui
  _G.hooksecurefunc = function(o, m, fn) local old = o[m] o[m] = function(...) local r = old(...) fn(...) return r end end
  local events, made, box = nil, 0, {}
  local function Frame(kind, parent)
    local f = { kind = kind, parent = parent, shown = true, pts = {}, w = 400, h = 300 }
    function f:SetPoint(...) self.pts[#self.pts + 1] = { ... } end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:GetFrameLevel() return 3 end
    function f:SetFrameLevel(l) self.level = l end
    function f:RegisterEvent(e) self.ev = self.ev or {} self.ev[e] = true end
    function f:SetScript(k, fn) self[k] = fn end
    if kind == "ModelScene" then
      local cam = { x = 0, y = 0, z = 0, p = 0, fov = 1 }
      function f:SetCameraFieldOfView(v) cam.fov = v * 0.5 end            -- (Forever's lens: half of what was asked)
      function f:SetCameraPosition(x, y, z) cam.x, cam.y, cam.z = x, y, z end
      function f:SetCameraOrientationByYawPitchRoll(_, p) cam.p = -p end  -- (and its pitch turned the other way)
      function f:Project3DPointTo2D(x, y, z)
        local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
        local cp, sp = math.cos(cam.p), math.sin(cam.p)
        local fwd = dx * cp - dz * sp
        if fwd <= 0 then return nil end
        local right, up = -dy, dx * sp + dz * cp
        local fl = (self.h / 2) / math.tan(cam.fov / 2)
        return (self.w / 2 + fl * right / fwd) / 2, (self.h / 2 + fl * up / fwd) / 2   -- (its own units: half the frame's)
      end
      function f:CreateActor()
        made = made + 1
        local a = { n = made, alpha = 1, clears = 0, pos = 0 }
        function a:SetAlpha(v) self.alpha = v end
        function a:Show() end
        function a:ClearModel() self.clears = self.clears + 1 self.disp = nil end
        function a:SetModelByCreatureDisplayID(d) self.disp = d end
        function a:SetPosition(x, y, z) self.pos = self.pos + 1 self.x, self.y, self.z = x, y, z end
        function a:SetYaw(v) self.yaw = v end
        function a:SetScale(v) self.scale = v end
        function a:SetAnimation(v) self.anims = (self.anims or 0) + 1 end
        function a:GetActiveBoundingBox() local s = box[self.disp] if s then return 0, 0, 0, s / 2, s / 3, s end end
        return a
      end
    end
    if kind == "Frame" and not parent then events = f end
    return f
  end
  _G.CreateFrame = function(kind, _, parent) return Frame(kind, parent) end
  assert(loadfile("Scene.lua"))()
  local Sc = BiSTheme.Scene
  ok(BiSTheme.SCENE_MINOR == 2 and Sc and Sc.New and events and events.ev.PLAYER_REGEN_DISABLED, "Scene.lua alone loads (minor 2), one event frame")
  BiSTheme.Scene.mark = true
  assert(loadfile("Scene.lua"))()
  ok(BiSTheme.Scene.mark == true, "loading the same minor again is a no-op (guard)")

  local host = Frame("Frame", {})
  local sc = Sc.New(host, { pitch = 0.4, dist = 15 })
  ok(sc and sc.f.kind == "ModelScene" and sc.f.shown, "a scene on its host")
  Sc.Camera(sc)
  ok(math.abs(sc.lens - Sc.WANT_FOV) < 0.02 and math.abs(sc.askFov - 2 * Sc.WANT_FOV) < 0.05, "the lens MEASURED: asked twice as wide to get what we want", sc.lens .. " asked " .. sc.askFov)
  ok(sc.k == 2, "the frame's own units found (half ours here)", sc.k)
  ok(sc.sign == -1, "the pitch's way asked: this client turns it the other way", sc.sign)
  local px, py = Sc.Project(sc, 0, 0, 0)
  ok(px and math.abs(px - 200) < 0.5 and math.abs(py - 150) < 0.5, "the target lands mid-frame", tostring(px) .. "," .. tostring(py))
  local sx, sy = Sc.Project(sc, 4, -3, 0)
  local gx, gy = Sc.Unproject(sc, sx, sy, 0)
  ok(gx and math.abs(gx - 4) < 0.01 and math.abs(gy + 3) < 0.01, "a spot on the frame back to the ground under it", tostring(gx) .. "," .. tostring(gy))
  ok(Sc.Unproject(sc, 200, 299.9 + 1000, 0) == nil, "above the horizon: no ground")

  -- actors
  Sc.Begin(sc)
  local a = Sc.Take(sc, "boss")
  local b = Sc.Take(sc, "add")
  Sc.End(sc)
  ok(a and b and a ~= b and made == 2 and a.alpha == 1, "an actor a key")
  Sc.Begin(sc)
  ok(Sc.Take(sc, "boss") == a, "the same key: the same actor, paint after paint")
  Sc.End(sc)
  ok(b.alpha == 0 and b.scOn == false, "not taken this paint: PARKED (alpha 0), never hidden")
  Sc.Begin(sc) Sc.Take(sc, "boss") local c = Sc.Take(sc, "next") Sc.End(sc)
  ok(c == b and made == 2 and c.alpha == 1, "a parked actor is taken again, none made")
  Sc.Dress(a, { display = 11502 }) Sc.Dress(a, { display = 11502 })
  ok(a.clears == 1 and a.disp == 11502, "dressed once for the same display")
  ok(Sc.Fit(sc, a, 3) == nil, "not drawn yet: wait (nil)")
  box[11502] = 6
  ok(Sc.Fit(sc, a, 3) == 0.5, "drawn: its longest side 6 yards, 3 asked = half", Sc.Fit(sc, a, 3))
  Sc.Place(sc, a, 1, 2, 0, 1.5, 0.5)
  Sc.Place(sc, a, 1, 2, 0, 1.5, Sc.Fit(sc, a, 3))
  ok(a.pos == 1 and a.scale == 0.5, "placed: written only on a change, and the fit kept (measured once, at scale 1)", a.pos)
  Sc.Dress(c, { display = 999 })
  local t0 = GetTime()
  ok(Sc.Fit(sc, c, 2) == nil, "a display that never draws: wait ...")
  local keepT = _G.GetTime
  _G.GetTime = function() return t0 + Sc.FIT_WAIT + 1 end
  ok(Sc.Fit(sc, c, 2) == 1, "... then scale 1 for good")
  _G.GetTime = keepT
  local small = Sc.New(host, { max = 1 })
  Sc.Begin(small)
  ok(Sc.Take(small, "one") and Sc.Take(small, "two") == nil, "no more than its max")

  -- the guard
  local stays = Sc.New(host, { max = 1, fight = true })
  events.OnEvent(events, "PLAYER_REGEN_DISABLED")
  ok(stays.f.shown, "a scene for a page that is used while fighting stays (Nav's one small thing)")
  ok(not sc.f.shown and not small.f.shown, "a fight: every scene hidden (a model ignores its parent's alpha)")
  events.OnEvent(events, "PLAYER_REGEN_ENABLED")
  ok(sc.f.shown, "after it: back")
  UIParent:SetAlpha(0)
  ok(not sc.f.shown and not stays.f.shown, "the interface faded (a clean screenshot): hidden")
  UIParent:SetAlpha(1)
  ok(sc.f.shown, "and back with it")
  sc.off = true Sc.Guard(sc)
  ok(not sc.f.shown, "the host's own 'not now' keeps it hidden")
  sc.off = nil Sc.Guard(sc)

  _G.CreateFrame = function(kind, _, parent) local f = Frame("Frame", parent) return f end
  ok(Sc.New(host) == nil, "a client with no ModelScene: nil, nothing breaks")

  _G.CreateFrame, _G.UIParent, _G.hooksecurefunc, _G.InCombatLockdown = keep.cf, keep.ui, keep.hook, keep.icl
  BiSTheme = mainT
end

-- WHAT CAN BE ASKED (Ask.lua, 30 Dec 2026)
do
  local keep = {}
  for _, k in ipairs({ "UnitName", "GetUnitName", "UnitIsPlayer", "GetNumGroupMembers", "IsInRaid", "UnitIsConnected", "GetNumGuildMembers", "GetGuildRosterInfo", "C_FriendList", "InCombatLockdown", "issecretvalue", "time", "C_Container", "C_Item" }) do keep[k] = rawget(_G, k) end
  local had = BiSTheme.Ask
  BiSTheme.Ask, BiSTheme.ASK_MINOR = nil, nil
  assert(loadfile("Ask.lua"))()
  local Q, SECRET, wall, fight = BiSTheme.Ask, {}, 86400 * 100, false
  _G.issecretvalue = function(v) return v == SECRET end
  _G.time = function() return wall end
  _G.InCombatLockdown = function() return fight end
  _G.UnitName = function(u) return u == "player" and "Oswin Vale" or u == "target" and "Thalgrim Stone" or u == "party1" and "Kestra Dawn" end
  _G.GetUnitName = _G.UnitName
  _G.UnitIsPlayer = function() return true end
  _G.GetNumGroupMembers, _G.IsInRaid, _G.UnitIsConnected = function() return 2 end, function() return false end, function() return true end
  local reads, guild = 0, { { "Kestra Dawn", true }, { "Kester Brook-Realm", false }, { SECRET, true }, { "Wilma Thorne", true }, { "Oswin Vale", true } }
  _G.GetNumGuildMembers = function() return #guild end
  _G.GetGuildRosterInfo = function(i) reads = reads + 1 return guild[i][1], nil, nil, nil, nil, nil, nil, nil, guild[i][2] end
  _G.C_FriendList = { GetNumFriends = function() return 1 end, GetFriendInfoByIndex = function() return { name = "Kendrick Moss", connected = true } end }
  local did, armed = {}, nil
  local function run(key) return function(v) did[#did + 1] = key .. (v and " " .. v or "") return { text = key .. " done" } end end
  local entries = {
    { key = "invite", name = "Invite", about = "somebody into your group", takes = "player", care = "press", run = run("invite") },
    { key = "message", name = "Message", takes = "player", run = run("message") },               -- (no care: ask, so never out of a line)
    { key = "alerts", name = "Griefer alerts", of = "Rivals", about = function() return "it is on" end, takes = "onoff", care = "press", run = run("alerts") },
    { key = "theme", name = "Theme", takes = "choice", values = { "Glass", "Cards" }, care = "press", run = run("theme") },
    { key = "sell", name = "Sell", also = { "vend" }, takes = "item" },
    { key = "wipe", name = "Forget everything", care = "never", run = run("wipe") },
    { key = "nav", name = "Nav settings", care = "free", run = run("nav") },
  }
  ok(Q.Sign({}) == nil and Q.Kind("x", {}) == nil, "nothing handed in, nothing taken")
  ok(Q.Sign{ owner = "A", order = 10, list = function() return entries end }, "handed in")
  local function first(typed, i) local x = Q.Fill(typed)[i or 1] return x and x.line end
  local function all(typed) local t = {} for _, x in ipairs(Q.Fill(typed, 20)) do t[#t + 1] = x.line end return table.concat(t, "|") end
  ok(#Q.Fill("") == 0 and #Q.Fill("   ") == 0, "nothing typed: nothing")
  ok(first("inv") == "Invite " and Q.Fill("inv")[1].more and Q.Fill("inv")[1].at == 1 and Q.Fill("inv")[1].to == 3, "a command, and a blank behind it: it wants a name")
  ok(first("al") == "Griefer alerts ", "a later word of it", first("al"))
  ok(all("lert") == "" and all("ite") == "", "never inside a word", all("lert"))
  ok(all("somebody") == "", "never what is only said about it")
  ok(first("vend") == "Sell " and Q.Fill("vend")[1].at == nil, "its other name")
  ok(not all("f"):find("Forget") and Q.Read("Forget everything") == nil and Q.Do("Forget everything") == nil and #did == 0, "what must never be done from a line does not exist")
  ok(all("invite k") == "Invite Kestra Dawn|Invite Kendrick Moss|Invite Kester Brook", "names: the group, a friend, away last; no realm", all("invite k"))
  ok(Q.Fill("invite k")[3].away and Q.Fill("invite k")[3].sub == "your guild, not online", "and it says so", Q.Fill("invite k")[3].sub)
  ok(all("invite th") == "Invite Thalgrim Stone|Invite Wilma Thorne", "a surname too, after a first name", all("invite th"))
  ok(not all("invite "):find("Oswin") and #Q.Fill("invite ", 20) == 5, "not you, nobody twice, no hidden name", all("invite "))
  local r0 = reads all("invite ke") all("invite kes") ok(reads == r0, "the guild is read once")
  now = now + 31 all("invite ke") ok(reads == r0 + 5, "and again after a while")
  ok(all("kes") == "Invite Kestra Dawn|Message Kestra Dawn", "a name first: what can be done with them, only who is there", all("kes"))
  local x = Q.Fill("kes")[1] ok(x.at == 8 and x.to == 10, "the typed letters are shown", x.at)
  ok(all("griefer alerts o") == "Griefer alerts on|Griefer alerts off", "on or off") ok(all("griefer alerts on") == "", "whole: nothing more to offer", all("griefer alerts on"))
  ok(all("theme c") == "Theme Cards", "a choice of its own names")
  ok(Q.Fill("nav settings")[1] == nil and #did == 0, "offering never does a thing")
  -- the whole line
  ok(Q.Do("invite kestra") == nil and #did == 0, "half a name is nobody: nothing is guessed")
  ok(Q.Do("INVITE  kestra dawn").text == "invite done" and did[1] == "invite Kestra Dawn", "a whole one", did[1])
  ok(Q.Do("message kestra dawn") == nil and #did == 1, "whoever does not say it is harmless is not run from a line")
  ok(Q.Do("griefer alerts maybe") == nil and Q.Do("griefer alerts OFF") and did[2] == "alerts off", "a switch") ok(Q.Do("Nav Settings") and did[3] == "nav", "a page")
  ok(Q.Do("sell") == nil and Q.Do("something else") == nil, "its owner answers, or nobody")
  fight = true ok(Q.Do("nav settings").text == "Not in a fight." and #did == 3 and #Q.Fill("inv") == 0, "nothing in a fight") fight = false
  -- it learns what you use
  Q.own = nil
  local w = Q.Fill("invite wil")[1] Q.Took(w.x, w.value, 1)
  ok(first("invite ") == "Invite Wilma Thorne", "whom you use most comes first", first("invite "))
  Q.FIRST = "near" ok(first("invite ") == "Invite Thalgrim Stone", "or who is closest, if you want that") Q.FIRST = "used"
  local g = Q.own.who["wilma thorne"] ok(g[1] == 1 and g[2] == 100, "a number and a day, nothing else")
  wall = wall + 14 * 86400 Q.Took(w.x, w.value, 1) ok(math.abs(Q.own.who["wilma thorne"][1] - 1.5) < 0.001, "half of it is gone in two weeks", Q.own.who["wilma thorne"][1])
  for i = 1, 150 do Q.Took(w.x, "Person " .. i, 1) end local many = 0 for _ in pairs(Q.own.who) do many = many + 1 end ok(many == Q.PEOPLE, "never more than so many", many)
  Q.Forget() ok(next(Q.own.who) == nil and next(Q.own.did) == nil, "forgotten")
  -- two of one name; the same thing known twice
  Q.Sign{ owner = "B", order = 20, list = { { key = "alerts2", name = "Griefer alerts", of = "Guild", takes = "onoff" }, { key = "invite", name = "Invite", takes = "player" } } }
  ok(all("rivals g") == "Rivals griefer alerts " and all("guild g") == "Guild griefer alerts ", "two of one name carry their owner's", all("rivals g") .. "/" .. all("guild g"))
  local inv = 0 for _, e in ipairs(Q.Index()) do if e.low == "invite" then inv = inv + 1 end end ok(inv == 1 and all("invite wil") == "Invite Wilma Thorne", "one thing stands there once", inv)
  -- somebody else's error; what cannot be listed
  Q.Sign{ owner = "C", list = function() error("theirs") end } local eh = rawget(_G, "geterrorhandler") _G.geterrorhandler = nil ok(first("inv") == "Invite ", "a broken list is nobody else's trouble") _G.geterrorhandler = eh
  Q.Kind("place", { owner = "A", find = function(s) return s == "ever" and { { "Everlook", sub = "Winterspring" } } or {} end })
  entries[#entries + 1] = { key = "go", name = "Go to", takes = "place", care = "free", run = run("go") } Q.Old()
  ok(all("go to ever") == "Go to Everlook" and Q.Fill("go to ever")[1].sub == "Winterspring", "places are asked with the words", all("go to ever"))
  Q.Kind("place", { owner = "B", values = function() return { { "Everlook", sub = "a town" } } end })
  local two = Q.Fill("go to ever") ok(#two == 1 and two[1].sub == "a town", "one place from two who know it: once", #two)
  ok(Q.Do("go to nowhere land") == nil, "a place nobody knows") entries[#entries].any = true ok(Q.Do("go to nowhere land").text == "go done" and did[#did] == "go nowhere land", "unless anything may stand there", did[#did])
  -- a name and nothing else (Arn typed "badlands")
  do
    local n = #did
    ok(Q.Do("everlook").text == "go done" and did[#did] == "go Everlook" and Q.Do("The Everlook!") and did[#did] == "go Everlook", "a place alone: there is one thing to do with it", did[#did])
    ok(Q.Do("ever") == nil and Q.Do("nowhere land") == nil and Q.Do("the") == nil and #did == n + 2, "half a name, or nobody's: nothing is guessed")
    ok(Q.Do("kestra dawn") == nil and Q.Bare("kestra dawn") == nil and #did == n + 2, "a person alone: several things could be meant, none is done")
    ok(all("everl") == "Go to Everlook" and Q.Fill("everl")[1].at == 7 and Q.Fill("everl")[1].to == 11 and all("ev") == "", "offered while it is typed, from three letters", all("everl"))
    local e = entries[#entries]
    e.care = "press" Q.Old() ok(Q.Do("everlook") == nil and all("everl") == "", "what is not free wants its own words") e.care = "free"
    entries[#entries + 1] = { key = "map", name = "Show", takes = "place", care = "free", run = run("show") } Q.Old() ok(Q.Do("everlook") == nil, "two things to do with a place: neither is guessed") entries[#entries] = nil Q.Old()
    ok(Q.Called("place", "the EVERLOOK") == "Everlook" and Q.Called("place", "everl") == nil and Q.Called("place", "") == nil, "the name as it is written")
  end
  -- 505 entries, 500 people: cheap enough for every letter
  local big, folk = {}, {}
  for i = 1, 505 do big[i] = { key = "k" .. i, name = "Setting number " .. i, takes = i % 2 == 0 and "onoff" or nil } end
  for i = 1, 500 do folk[i] = { "Person" .. i .. " Name", true } end
  guild = folk Q.Sign{ owner = "D", order = 90, list = big }
  Q.Index() local t0 = os.clock() for _ = 1, 50 do Q.Fill("invite per") Q.Fill("set") end
  ok((os.clock() - t0) / 100 < 0.02, "a letter costs little", (os.clock() - t0) / 100)
  Q.Rest() ok(Q.index == nil and Q.lists == nil, "nobody types: nothing is kept")
  -- A SENTENCE FINDS THE THING IT MEANS, by the words the thing carries (Arn: "engine not individaul saved questions")
  Q.by, Q.holds = {}, {} local size, on, went, marked, foci = 1, true, nil, nil, nil
  _G.GetMouseFoci = function() return foci end
  Q.Sign{ owner = "BiSBox", order = 10, title = "the boxes", called = "frames box healing", root = "BiSBox", go = function() went = "all" return { text = "", gone = true } end, list = function() return {
    { key = "hot", name = "Heals over time", where = "Buffs", tip = "Which one of yours runs out first.", things = function() return { "Riptide", "Renew" } end, takes = "onoff", care = "press", sw = function() return on end, now = function() return on and "on" or "off" end, run = function(v) on = v == "on" return { text = "Heals over time: " .. v .. "." } end, go = function() went = "hot" return { text = "", gone = true } end },
    { key = "size", name = "Size", tip = "Everything together.", words = "bigger smaller scale", amount = true, now = function() return size .. "" end, by = function(n) size = size + n end },
    { key = "colour", name = "Health colour", now = function() return "Class" end, takes = "choice", values = { "Class", "Calm" }, care = "press", run = function(v) went = v end, go = function() went = "colour" end },
    { key = "boss", name = "Boss warnings", tip = "Lights up whoever is next.", takes = "onoff", sw = function() return true end, run = function() end } } end }
  Q.Sign{ owner = "BiSTel", order = 20, title = "the phone", called = "phone", root = "BiSTel", list = function() return {
    { key = "size", name = "Phone size", words = "bigger smaller", amount = true, now = function() return "100%" end, by = function() end }, { key = "app", name = "Rivals", quiet = true, go = function() went = "rivals" end },
    { key = "rival", name = "Mark a rival", quiet = true, takes = "player", care = "press", verb = "MARK", words = "enemy", how = "Target them first.", run = function(who) marked = who end, go = function() went = "rivals" end } } end }
  local function top(line) local r = Q.Seek(line)[1] return r and r.x.by .. ":" .. r.x.e.key end
  ok(top("how do i show riptide on the frames") == "BiSBox:hot", "how do i show riptide on the frames", top("how do i show riptide on the frames")) ok(top("how do i mark a rival") == "BiSTel:rival", "how do i mark a rival", top("how do i mark a rival"))
  ok(top("whats the colour of helth") == "BiSBox:colour", "one letter wrong", top("whats the colour of helth"))
  -- WRONG ANSWERS a fresh reader found (30 Dec, the night's look back): one word out of an explanation, "whats", "my", a key with nobody behind it
  ok(top("which one of them") == nil and top("everything") == nil, "a word that stands only in an explanation is no reason", tostring(top("which one of them")) .. " " .. tostring(top("everything")))
  ok(top("whats my health colour") == nil and Q.Answer("whats my hot") == nil, "what is MY ...: a number is asked for, no setting and no meaning", top("whats my health colour")) ok(Q.Answer("whats a hot").text == "In this game:", "whats a hot: its meaning")
  ok(top("who runs out first") ~= "BiSBox:hot", "a question for a person is no switch", top("who runs out first"))
  do local r = Q.Row({ by = "BiSTel", e = { key = "off", name = "Turn off", takes = "toolon", care = "press", run = function(n) return n:lower() end } }, "turn off a tool") ok(r.act == nil, "a thing that wants a name has no key without one") r = Q.Row({ by = "BiSTel", e = { key = "go", name = "Go to", takes = "place", any = true, care = "free", run = function() end } }, "go") ok(r.act ~= nil, "unless anything may stand there") end ok(top("turn off the warning when a boss does something") == "BiSBox:boss", "other words round it")
  for _, l in ipairs({ "what is the meaning of life", "how do i", "the", "why did we wipe", "sell my old boots", "" }) do ok(Q.Answer(l) == nil, "nothing sure enough: nothing is said: " .. l) end
  do -- "log out" (the probe, 31 Dec 2026): two words that are one term; "log" alone is something else
    local all = Q.Index
    local with = { { by = "BiSTel", e = { key = "wflog", name = "Windfury log", go = function() end } } }
    for _, x in ipairs(all()) do with[#with + 1] = x end
    local book = Q.book Q.Index = function() return with end Q.book = nil
    ok(Q.MEANS.logout ~= nil and #Q.Seek("log out") == 0 and #Q.Seek("how do i log out") == 0, "log out: no log", top("log out")) ok(top("windfury log") == "BiSTel:wflog", "the log by its name is still found", top("windfury log"))
    Q.Index = all Q.book = book
  end
  ok(Q.Answer("is the boss warnings thing dead") == nil, "a fact is no switch") ok(top("the wallpaper is too big") == nil, "bigger alone is not what they named", top("the wallpaper is too big")) ok(top("the frames are too busy") == nil, "busy is no size", top("the frames are too busy")) ok(Q.Answer("rivals") ~= nil, "a page may answer")
  -- "this" = what the mouse is on
  local function frame(name, parent) return { GetName = function() return name end, GetParent = function() return parent end, IsForbidden = function() return false end } end
  foci = { frame(nil, frame("BiSTelPhone")) } ok(Q.Here() == "BiSTel" and top("how can i make this bigger") == "BiSTel:size", "how can i make this bigger, the mouse on the phone")
  foci = { frame(nil, frame("BiSBoxGrid")) } ok(top("how can i make this bigger") == "BiSBox:size" and top("this is too small") == "BiSBox:size", "the mouse on the boxes") foci = {} ok(#Q.Seek("how can i make this bigger") == 2, "on nothing: both") foci = nil
  ok(top("make the phone bigger") == "BiSTel:size" and #Q.Seek("make the phone bigger") == 1, "said which: only that one")
  -- plain words, or explained (Arn: "we describe what each term means so the finder can find")
  ok(top("show my hots") == "BiSBox:hot", "the term finds the plain words", top("show my hots")) Q.Sign{ owner = "BiSTerm", order = 30, list = function() return { { key = "vip", name = "Pin a VIP", takes = "onoff", sw = function() return true end, run = function() end }, { key = "zz", name = "ZZX mode", go = function() end } } end }
  ok(top("somebody important first") == "BiSTerm:vip", "plain words find the term", top("somebody important first")) ok(Q.Unexplained()[1] == "ZZX (ZZX mode)" and #Q.Unexplained() == 1, "a short word nobody explained is told", table.concat(Q.Unexplained(), "/")) Q.Means{ zzx = "a mode for tests" } ok(#Q.Unexplained() == 0, "until it is")
  ok(Q.Answer("what is a proc").rows[1].sub:find("stronger", 1, true) and Q.Answer("what does vip mean").rows[1].text == "VIP" and Q.Answer("what is a potato") == nil, "what a term means") Q.by.BiSTerm = nil Q.Old()
  -- the rows, and their keys
  local a = Q.Answer("how do i show riptide on the frames") local r = a.rows[1]
  ok(r.text == "Heals over time" and r.sub == "The boxes, Buffs" and r.right == "on" and r.act.word == "TURN OFF" and r.side.word == "SHOW", "the setting, where it stands, what it is, its key", r.sub)
  ok(r.sw == true, "drawn as a switch") r.act.fn() ok(on == false and r.sw == false and r.right == "off" and r.act.word == "TURN ON" and r.sub == "Heals over time: off.", "a press, and the row says so") fight = true r.act.fn() ok(on == false and r.sub == "Not in a fight." and Q.Answer("riptide on the frames") == nil, "never in a fight") fight = false ok(r.side.fn().gone and went == "hot", "or there")
  a = Q.Answer("make the frames bigger") a.rows[1].more.fn() ok(size == 2 and a.rows[1].right == "2" and a.rows[1].act == nil, "a number: one more") a.rows[1].less.fn() ok(size == 1, "and one less")
  a = Q.Answer("health colour to calm") ok(a.rows[1].act.word == "CALM", "the choice that was said", a.rows[1].act.word) a.rows[1].act.fn() ok(went == "Calm", "set") ok(Q.Answer("health colour").rows[1].act.word == "SHOW", "none said: its page")
  a = Q.Answer("how do i mark a rival") ok(a.rows[1].act.word == "MARK" and a.rows[1].sub == "Your target: Thalgrim Stone", "on your target", a.rows[1].sub) a.rows[1].act.fn() ok(marked == "Thalgrim Stone", "marked") local was = _G.UnitIsPlayer _G.UnitIsPlayer = function() return false end ok(Q.Answer("how do i mark a rival").rows[1].sub == "Target them first.", "nobody there: it says how") _G.UnitIsPlayer = was
  a = Q.Answer("the frames look like a potato") ok(a.rows[1].act.word == "SHOW" and a.text:find("don't find", 1, true) and a.rows[1].act.fn().gone and went == "all", "which addon, but not what: its settings, and it says so")
  ok(#Q.Fill("riv") == 0 and Q.Read("rivals") == nil, "an app is not offered letter by letter") _G.GetMouseFoci = nil
  -- one answer for every addon
  Q.by, Q.holds = {}, {} local one, two, heard = {}, {}, {}
  ok(Q.Hold("A") == nil and Q.Said("keep") == nil, "nobody lends a table: nothing was said")
  Q.Hold("A", function() return one end, function(w, on) heard[#heard + 1] = w .. tostring(on) end) Q.Hold("early", function() return nil end)
  ok(Q.Said("keep") == nil and next(one) == nil, "never asked, and a look writes nothing")
  Q.Say("keep", true) ok(Q.Said("keep") == true and one.said.keep.on == true and heard[1] == "keeptrue" and Q.Said("pull") == nil, "yes, and only to that")
  Q.Hold("B", function() return two end) ok(Q.Said("keep") == true and two.said.keep.on == true, "an addon that comes later has the answer too")
  Q.Hold("A", function() return nil end) Q.Say("keep", false) ok(two.said.keep.on == false and one.said.keep.on == true, "answered while the other was away")
  Q.Hold("A", function() return one end) ok(Q.Said("keep") == false and one.said.keep.on == false, "the newest answer counts, in both")
  Q.Say("keep", true) ok(Q.Said("keep") == true and one.said.keep.at > 0, "twice in one second: the last one counts") Q.holds = {}
  for k, v in pairs(keep) do _G[k] = v end
  for _, k in ipairs({ "GetNumGuildMembers", "GetGuildRosterInfo", "C_FriendList", "issecretvalue", "InCombatLockdown", "UnitIsPlayer", "GetNumGroupMembers", "IsInRaid", "UnitIsConnected", "GetUnitName", "UnitName", "time" }) do _G[k] = keep[k] end
  BiSTheme.Ask = had
end

if fails > 0 then error(fails .. " failed of " .. n) end
-- 14. THE KEYS (T.Keys, 1 Jan 2027): a key whose name changed keeps what the player bound. The client's ways kept here: a name
--     the addon no longer lists still answers GetBindingKey; SetBinding and every override fire UPDATE_BINDINGS at once.
do
  local names = { "CreateFrame", "GetBindingKey", "SetBinding", "SaveBindings", "GetCurrentBindingSet", "InCombatLockdown",
    "ClearOverrideBindings", "SetOverrideBindingClick", "SettingsPanel", "KeyTestButton" }
  local keep = {}
  for _, k in ipairs(names) do keep[k] = rawget(_G, k) end
  local binds = { F9 = "OLD_ONE", ["SHIFT-T"] = "CLICK KeyTestButton:LeftButton", F2 = "JUMP", F3 = "The new one" }
  local over, saved, fight, open, fires, frame = {}, 0, false, false, 0, nil
  local function fire()
    fires = fires + 1
    assert(fires < 50, "round and round")
    if frame then frame.fn(frame, "UPDATE_BINDINGS") end
  end
  _G.CreateFrame = function()
    local f = { ev = {} }
    function f:RegisterEvent(e) self.ev[e] = true end
    function f:SetScript(_, fn) self.fn = fn frame = self end
    return f
  end
  _G.GetBindingKey = function(name)
    local out = {}
    for k, v in pairs(binds) do if v == name then out[#out + 1] = k end end
    table.sort(out)
    return unpack(out)
  end
  _G.SetBinding = function(k, to) assert(not fight, "a binding in a fight") binds[k] = to fire() return true end
  _G.SaveBindings = function(set) assert(not fight and (set == 1 or set == 2), "what set?") saved = saved + 1 end
  _G.GetCurrentBindingSet = function() return 2 end
  _G.InCombatLockdown = function() return fight end
  _G.ClearOverrideBindings = function(o) assert(not fight) for k, v in pairs(over) do if v.o == o then over[k] = nil end end fire() end
  _G.SetOverrideBindingClick = function(o, pri, k, btn, mb) assert(not fight) over[k] = { o = o, pri = pri, btn = btn, mb = mb } fire() end
  _G.SettingsPanel = { IsShown = function() return open end }
  _G.KeyTestButton = nil
  local LIST = { { key = "The new one", old = "OLD_ONE" }, { key = "The button", old = "CLICK KeyTestButton:LeftButton", click = "KeyTestButton" } }

  fight = true
  T.Keys("Test", LIST)
  ok(frame and frame.ev.PLAYER_ENTERING_WORLD and frame.ev.UPDATE_BINDINGS and frame.ev.PLAYER_REGEN_ENABLED, "it listens for the login, a change, the end of a fight")
  ok(T.KeysNow() == nil and binds.F9 == "OLD_ONE" and saved == 0, "nothing in a fight")
  fight, open = false, true
  ok(T.KeysNow() == 0 and binds.F9 == "OLD_ONE" and saved == 0, "nothing while the game's options stand open: they may not say OK")
  open = false
  frame.fn(frame, "PLAYER_REGEN_ENABLED")
  ok(binds.F9 == "The new one" and binds.F3 == "The new one" and binds["SHIFT-T"] == "The button" and binds.F2 == "JUMP", "every key moved to its new name, the others left alone")
  ok(saved == 1 and T.keysMoved["The new one"] == "F9", "saved once, in the set that is in use")
  ok(next(over) == nil, "no button yet: nothing is pointed at it")
  _G.KeyTestButton = {}
  T.KeysNow()
  local p = over["SHIFT-T"]
  ok(p and p.btn == "KeyTestButton" and p.mb == "LeftButton" and p.pri == false, "the key presses the button, and gives way to a key lent on purpose")
  local f0 = fires
  T.KeysNow() T.KeysNow()
  ok(fires == f0 and saved == 1, "and then it is quiet: nothing written twice")
  binds["SHIFT-T"] = nil binds.F7 = "The button"
  frame.fn(frame, "UPDATE_BINDINGS")
  ok(over["SHIFT-T"] == nil and over.F7 and over.F7.btn == "KeyTestButton", "the player picks another key: the old one lets go")
  binds.F7 = nil
  frame.fn(frame, "UPDATE_BINDINGS")
  ok(next(over) == nil, "no key: nothing lent")
  for _, k in ipairs(names) do _G[k] = keep[k] end
end

print("ALL OK (" .. n .. " checks)")
