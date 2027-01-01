-- BiSTheme / dev / deck.lua -- the deck's skin without the game.
--   cd BiSTheme && lua5.1 dev/deck.lua
local n, fails = 0, 0
local function ok(c, what, seen) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. what .. (seen ~= nil and ("  [" .. tostring(seen) .. "]") or "")) end end

-- A MOCK AS THE CLIENT IS: a frame starts SHOWN; showing / hiding runs OnShow / OnHide; OnUpdate runs only while shown (and
-- its parents); an event reaches only who registered it; a secret is refused by an `if`, a compare and tostring.
local made, secureMade, calls = {}, 0, 0
local function node(kind, parent, template)
  local f = { kind = kind, parent = parent, shown = true, scripts = {}, events = {}, pts = {}, mouse = false, alpha = 1, scale = 1, level = 1, w = 0, h = 0 }
  if type(template) == "string" and template:find("Secure") then secureMade = secureMade + 1 end
  made[#made + 1] = f
  local M = {}
  function M:Show() if not self.shown then self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end end
  function M:Hide() if self.shown then self.shown = false if self.scripts.OnHide then self.scripts.OnHide(self) end end end
  function M:SetShown(v) if v then self:Show() else self:Hide() end end
  function M:IsShown() return self.shown end
  function M:IsVisible() local p = self while p do if not p.shown then return false end p = p.parent end return true end
  function M:SetScript(k, fn) self.scripts[k] = fn end
  function M:GetScript(k) return self.scripts[k] end
  function M:RegisterEvent(e) self.events[e] = true end
  function M:RegisterUnitEvent(e, u) if type(u) ~= "string" then error("RegisterUnitEvent wants a unit", 2) end self.events[e] = u end
  function M:SetCooldown(s, d) if type(s) ~= "number" or type(d) ~= "number" then error("SetCooldown wants numbers", 2) end self.cdSet = (self.cdSet or 0) + 1 self.cdAt, self.cdDur = s, d end
  if kind == "Cooldown" then function M:HookScript(k, fn) if k ~= "OnCooldownDone" then error("HookScript: " .. tostring(k), 2) end self.scripts[k] = fn end end
  function M:SetHideCountdownNumbers(v) self.noNumbers = v end
  function M:UnregisterEvent(e) self.events[e] = nil end
  function M:SetPoint(...) self.pts[#self.pts + 1] = { ... } end
  function M:ClearAllPoints() self.pts = {} end
  function M:SetParent(p) if type(p) ~= "table" then error("SetParent wants a frame", 2) end self.parent = p end
  function M:SetClipsChildren(v) self.clips = v end
  function M:SetAllPoints(to) self.all, self.over_ = true, to end
  function M:GetPoint() return "RIGHT", UIParent, "RIGHT", -33, 12 end
  function M:SetSize(w, h) if type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then error("SetSize wants numbers over 0: " .. tostring(w) .. " " .. tostring(h), 2) end self.w, self.h = w, h end
  function M:SetWidth(w) self.w = w end
  function M:SetHeight(h) self.h = h end
  function M:GetWidth() return self.w end
  function M:GetHeight() return self.h end
  function M:SetAlpha(a) self.alpha = a end
  function M:GetAlpha() return self.alpha end
  function M:SetScale(s) self.scale = s end
  function M:GetScale() return self.scale end
  function M:SetFrameStrata(s) self.strata = s end
  function M:SetHitRectInsets(l, r, t, b) if type(l) ~= "number" or type(b) ~= "number" then error("SetHitRectInsets", 2) end self.hit, self.hitT, self.hitB = l, t, b end
  function M:SetClampRectInsets(l) if type(l) ~= "number" then error("SetClampRectInsets", 2) end self.clamp = l end
  function M:GetEffectiveScale() return self.scale end
  function M:EnableMouse(v) self.mouse = v and true or false end
  function M:SetFrameLevel(l) self.level = l end
  function M:GetFrameLevel() return self.level end
  function M:StartMoving() self.isMoving = true end
  function M:StopMovingOrSizing() self.isMoving = nil end
  function M:SetColorTexture(r) if type(r) ~= "number" then error("SetColorTexture wants numbers", 2) end self.r, self.tex = r, nil end
  function M:SetWordWrap(v) self.wrap = v end
  function M:IsTruncated() return self.cut or false end
  function M:GetUnboundedStringWidth() return MEASURE and MEASURE(self.text, self.size or 11) end     -- (MEASURE nil = the client does not say)
  function M:SetText(t) if self.kind == "FontString" and not self.size and not self.template then error("FontString:SetText(): Font not set", 2) end self.laid = self.wrap if t ~= nil and type(t) ~= "string" then error("SetText wants words, got " .. type(t), 2) end calls = calls + 1 self.text = t end
  function M:GetText() return self.text end
  function M:SetFont(file, s)                             -- (a file the client has not read yet: refused, once it was asked for by words in sight it comes)
    if type(s) ~= "number" then error("SetFont wants a size", 2) end
    if FONTS and type(file) == "string" and FONTS[file] and FONTS[file] > 0 then if self:IsVisible() then FONTS[file] = FONTS[file] - 1 end return false end
    self.size, self.file = s, file return true end
  function M:GetFont() return self.file, self.size, "" end
  function M:SetTextColor(r, _, _, a) if type(r) ~= "number" then error("SetTextColor wants numbers", 2) end self.col = r if a then self.alpha = a end end      -- (the live client: the colour's alpha IS the letters' alpha)
  function M:CreateTexture(_, layer, _, sub) local x = node("Texture", self) x.layer, x.sub = layer, sub or 0 return x end
  function M:CreateFontString(_, _, template) local x = node("FontString", self) x.template = template return x end
  function M:CreateLine() return node("Line", self) end
  function M:SetTexture(t) if type(t) == "string" and t:find("Interface", 1, true) and not t:find("^Interface[\\/]") then error("no such texture: " .. t, 2) end self.tex = t end
  function M:SetThickness(v) if type(v) ~= "number" or v <= 0 then error("SetThickness", 2) end self.thick = v end
  function M:SetStartPoint(p, rel, x, y) if type(p) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then error("SetStartPoint", 2) end self.from = { x, y } end
  function M:SetEndPoint(p, rel, x, y) if type(p) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then error("SetEndPoint", 2) end self.to = { x, y } end
  if type(template) == "string" and template:find("Secure") then       -- (the client refuses these in a fight)
    f.attr, f.secure = {}, true
    for _, k in ipairs({ "Show", "Hide", "SetPoint", "ClearAllPoints", "SetSize", "SetFrameLevel", "SetFrameStrata" }) do
      local was = M[k]
      M[k] = function(self, ...) if InCombatLockdown() then error("ADDON_ACTION_BLOCKED " .. k, 2) end return was(self, ...) end
    end
    function M:SetAttribute(k, v) if InCombatLockdown() then error("ADDON_ACTION_BLOCKED SetAttribute", 2) end self.attr[k] = v end
    function M:GetAttribute(k) return self.attr[k] end
  end
  return setmetatable(f, { __index = function(_, k) return M[k] or (type(k) == "string" and k:match("^%u") and function() end) or nil end })
end
_G.CreateFrame = function(kind, _, parent, template) return node(kind, parent, template) end
_G.UIParent = node("Frame")
_G.hooksecurefunc = function(o, k, fn)     -- the client's: after the frame's own method, with the same arguments; never instead of it
  if type(o) ~= "table" or type(o[k]) ~= "function" or type(fn) ~= "function" then error("hooksecurefunc: no such method " .. tostring(k), 2) end
  local was = o[k]
  rawset(o, k, function(...) local r = { was(...) } fn(...) return unpack(r) end)
end
local GAME = { inside = false, kind = "none", resting = false, raid = false, ghost = false, now = 1000000, fight = false, login = false }
_G.InCombatLockdown = function() return GAME.fight end
_G.IsInInstance = function() return GAME.inside, GAME.kind end
_G.IsResting = function() return GAME.resting end
_G.IsInRaid = function() return GAME.raid end
_G.UnitIsGhost = function() return GAME.ghost end
_G.GetServerTime = function() return GAME.now end
_G.date = function() return "20:48" end
local cx, cy = 0, 0
_G.GetCursorPosition = function() return cx, cy end
local said = {}
_G.geterrorhandler = function() return function(m) said[#said + 1] = m end end
local afters = {}
_G.C_Timer = { After = function(s, fn) afters[#afters + 1] = { s, fn } end }
local function runAfters() local a = afters afters = {} for _, x in ipairs(a) do x[2]() end end

BiSTheme = nil
assert(loadfile("BiSTheme.lua"))()
assert(loadfile("DeckLayout.lua"))()
assert(loadfile("Letters.lua"))()
assert(loadfile("DeckLook.lua"))()
assert(loadfile("Glass.lua"))()
assert(loadfile("Deck.lua"))()
assert(loadfile("DeckScroll.lua"))()
local T = BiSTheme
local D = T.Deck
local function fire(e) for _, f in ipairs(made) do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f, e) end end end
local function tick(s) local f = D.frame if f and f:IsVisible() and f.scripts.OnUpdate then f.scripts.OnUpdate(f, s) end end
local function find(kind, i) local k = 0 for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == kind then k = k + 1 if k == (i or 1) then return w end end end end
local function count(kind) local k = 0 for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == kind then k = k + 1 end end return k end
local function click(w) w.scripts.OnClick(w) end
-- the wheel, `n` notches (- = down), and the list at rest again (`beat` = whose OnUpdate: the phone's, a window's root)
local function wheel(f, n, beat)
  local keep, at = _G.GetTime, (GetTime and GetTime() or 0) + 1
  _G.GetTime = function() return at end
  beat = beat or f
  for _ = 1, math.abs(n) do f.scripts.OnMouseWheel(f, n < 0 and -1 or 1) end
  for _ = 1, 240 do at = at + 1 / 60 beat.scripts.OnUpdate(beat, 1 / 60) end
  _G.GetTime = keep
end

function shownAppsForTest() local out = {} for _, d in pairs(D.defs) do if d.page and not d.parked or (d.page and d.parked) then out[#out + 1] = d end end return out end
-- before the login only data: no frame
local saveA, saveB = {}, { deck = { at = 50, open = false, portrait = { w = 300, h = 520 }, sw = { hero = false, guess = false } } }   -- (guess: the inferred cards, tested on their own at the end)
local stepsDone = { true, false, false }
local rows = {}
for i = 1, 30 do rows[i] = { text = "Boss " .. i, right = i == 2 and "FOUND" or "", ink = "gold", mark = tostring(i), act = { word = "go", fn = function() rows.hit = i end } } end
local pressed = {}
local H = D.Register{ owner = "BiSTools", key = "bosses", name = "Bosses", icon = "Bo", order = 10, store = function() return saveA end,
  badge = function() return 5 end,
  card = { prio = function() return 8 end, lines = function() return { "BOSSES", "", "Next: Razorlash", "FOUND", "gold", hot = true } end, buttons = function() return { { word = "FIND", macro = "/target x" }, { word = "OPEN", fn = function() pressed.open = true end } } end },
  page = { title = function() return "Maraudon" end, boxes = function() return { { "DOWN", "3/8", "good" }, { "LEFT", 5, "gold" } } end, tabs = function() return { "BOSSES", "QUESTS" } end,
    rows = function(tab) return tab == 2 and { { text = "Scion" } } or rows end, big = function() return { word = "FIND", macro = "/target x" } end, keys = function() return { { word = "RESET", fn = function() pressed.reset = true end } } end,
    say = function() return "marked" end },
  dock = { word = "FIND", hot = function() return true end, fn = function() pressed.dock = true end } }
D.Register{ owner = "BiSTools", key = "run", name = "Run", order = 11, page = { title = function() return "Maraudon run" end, steps = function()
  return { { phase = "PREP", text = "Pick it up", done = function() return stepsDone[1] end, button = { word = "MAP", fn = function() pressed.map = true end } },
    { phase = "INSIDE", text = "Noxxion", note = "Quest", done = function() return stepsDone[2] end, button = { word = "FIND", fn = function() pressed.find = true end } },
    { phase = "AFTER", text = "Turn in", done = function() return stepsDone[3] end } } end } }
D.Register{ owner = "BiSMemories", key = "mem", name = "Memories", order = 20, store = function() return saveB end,
  card = { prio = function() return 1 end, lines = function() return { "MEMORIES", "", "38 this year", "", "ink2" } end } }
D.Register{ owner = "BiSBroken", key = "bad", name = "Bad", order = 30, card = { prio = function() error("oops") end, lines = function() end }, page = { rows = function() error("bang") end } }
D.Register{ owner = "BiSRaid", key = "guild", name = "Guild", order = 40, card = { prio = function() return 9 end, profiles = { ["Raid night"] = true }, lines = function() return { "RAID NIGHT", "", "34 of 40", "6 missing", "gold" } end } }
ok(H and H.Dirty and H.Open and select(2, D.Register{}) == "owner and key", "register answers a handle, or why not")
ok(D.frame == nil and D.Show() == false, "before the login: data only, no frame")

-- the login: the newest saved copy wins
fire("PLAYER_LOGIN")
ok(D.frame == nil, "it was closed: it stays closed")
ok(D.Show() and D.frame.shown and D.W == 300 and D.H == 520 and D.shape == "portrait", "shown at the size the newest save kept", D.W)
ok(D.Store().sw.hero == false, "and its switches")
ok(secureMade == 0, "nothing secure on the skin", secureMade)
ok(D.profile == "Leveling" and find("kicker").a.text == "LEVELING", "outside: leveling")
ok(count("card") >= 2 and find("card", 1).a.text == "Next: Razorlash" and find("card", 2).a.text == "38 this year", "the cards, the most urgent first", find("card", 1).a.text)
ok(find("card", 1).hot and find("card", 1).bar.shown, "a card that needs you has the gold bar")
ok(count("app") == 3, "an icon for each page", count("app"))
ok((function() for i = 1, count("app") do local w = find("app", i) if w.a.text == "Bosses" or w.c.text == "Bosses" then return w end end end)().b.text == "5", "with its count")
ok(#said == 1 and said[1]:find("BiSBroken", 1, true), "a broken card: said once, with its owner's name", said[1])
for _ = 1, 4 do D.Paint() end
ok(D.defs["BiSBroken:bad"].parked and #said == 1, "after three errors it is parked, the rest goes on")
-- what a click does
click(find("dock"))
ok(pressed.dock, "the dock's button does its work")
click(find("cardbtn", 2))
ok(pressed.open, "a card's button does its own work")
ok(find("cardbtn", 1).act == nil and find("cardbtn", 1).tip ~= nil, "a secure button is drawn, and waits for the overlay")
click(find("card", 1))
ok(D.page == "BiSTools:bosses" and find("title").a.text == "Maraudon" and count("row") > 4 and count("big") == 1, "a card opens its page")
ok(find("row", 2).b.text == "FOUND", "the rows' words")
click(find("row", 3))
ok(rows.hit == 3, "a row does what it was handed")
click(find("tab", 2))
ok(count("row") == 1 and find("row").a.text == "Scion" and find("tab", 2).lit, "the tabs")
click(find("key"))
ok(pressed.reset, "a small button")
click(find("tab", 1))
click(find("back"))
ok(D.page == "home", "back")
-- steps
D.Open("BiSTools:run")
ok(find("steptext").a.text == "Noxxion" and find("stephead").a.text:find("STEP 2", 1, true), "the first step not done", find("steptext").a.text)
click(find("big"))
ok(pressed.find, "the step's one button")
stepsDone[2] = true
H:Dirty() tick(2)
ok(find("steptext").a.text == "Turn in", "done in the game: it moves on by itself", find("steptext").a.text)
click(find("link", 1))
ok(find("steptext").a.text == "Noxxion", "back")
H:Dirty() tick(2)
ok(find("steptext").a.text == "Noxxion", "and it stays where you went")
click(find("link", 3)) click(find("link", 2))
ok(D.defs["BiSTools:run"].skipped[3], "skip marks it")
click(find("step", 1))
ok(find("steptext").a.text == "Pick it up", "a step in the list goes to it")
-- the switches
click(find("back")) click(find("gear"))
ok(D.page == "switches" and count("switch") >= 8 and count("preset") == 3, "the gear: the switches")
ok(find("swhead", 1).a.text == "EASIER TO USE" and find("switch", 1).a.text == "Read aloud" and find("switch", 1).b.text == "OFF", "the easier-to-use ones first, off until asked for")
click(find("switch", 1))
ok(D.Store().easy.speak == true and find("switch", 1).b.text == "ON", "and on with one press")
click(find("switch", 1))
ok(D.Store().easy.speak == nil, "and off again")
click((function() for i = 1, count("switch") do if find("switch", i).a.text == "Live cards" then return find("switch", i) end end end)())
ok(D.Store().sw.cards == false and saveA.deck == saveB.deck and saveA.deck.sw.cards == false, "a switch is kept, in every addon's save")
click(find("gear"))
ok(count("card") == 0, "no cards now")
D.Preset(1)
ok(count("card") >= 2, "ALL: back")
-- sizes and shapes
-- ONE SHAPE (21 Dec 2026, Arn: "i dont like the wide view i think we can just remove it, we can resize the other tall view")
ok(find("shape") == nil and find("close") and find("grip"), "no tall / wide key on the phone")
D.Flip()
ok(D.shape == "portrait" and D.W == 300 and D.H == 520 and D.Store().shape == "portrait", "Flip (kept for its callers): still the tall phone, its own size")
do
  local keepSt = D.Store().shape
  D.Store().shape = "landscape" D.Store().landscape = { w = 600, h = 420 }
  D.Place("landscape")
  ok(D.shape == "portrait" and D.W == 300 and D.Store().shape == "portrait", "a save that was wide: back tall")
  D.Store().landscape = nil
end
D.Open("BiSTools:bosses")
ok(count("row") > 4, "its list")
D.Flip()
ok(D.W == 300 and D.H == 520 and D.page == "BiSTools:bosses", "Flip: the same page")
local rowsNow = count("row")
cx, cy = 100, 100
local corner = D.frame.corner
corner.scripts.OnMouseDown(corner, "LeftButton")
cx, cy = 100, -100
tick(0.1)
ok(D.H > 520 and count("row") > rowsNow, "the corner pulled down: taller, more rows", D.H)
cx = 5000 tick(0.1)
ok(D.shape == "portrait" and D.W <= D.H and D.W > 300 and D.Store().shape ~= "landscape", "pulled wider than tall: it stops at a square, never the wide deck", D.W .. "x" .. D.H)
ok(D.Store().portrait.w == D.W and D.Store().portrait.h == D.H, "its size kept", D.Store().portrait.w)
cx = 130 tick(0.1)
ok(D.shape == "portrait" and D.W < D.H, "back again: tall", D.W .. "x" .. D.H)
D.Size(400, 250) ok(D.shape == "portrait" and D.H >= D.W, "too small to be wide: it stays tall", D.W .. "x" .. D.H)
cx = 100 tick(0.1)
corner.scripts.OnMouseUp(corner, "LeftButton")
ok(D.grip == nil and D.Store().portrait.h == D.H, "let go: kept")
do  -- Arn's first look, 22 Nov: "when i drag to resize i cant let go"
  for _, w in ipairs(D.frame.pieces) do if w.scripts.OnMouseDown then ok(false, "a piece never takes the press (it is another box after the paint)", w.kind) end end
  ok(corner.mouse and corner.level > D.frame.level + 6 and not corner.scripts.OnDragStart, "the corner: its own frame, over the pieces")
  local down, keepB = true, _G.IsMouseButtonDown
  _G.IsMouseButtonDown = function() return down end
  cx, cy = 100, 100
  corner.scripts.OnMouseDown(corner, "LeftButton")
  local h0 = D.H
  cy = 40 tick(0.06)
  ok(D.grip and D.H ~= h0, "held: it follows")
  down = false
  tick(0.06)
  ok(D.grip == nil, "let go and never told: it ends by itself")
  local h1 = D.H
  cy = -400 tick(0.2)
  ok(D.H == h1, "and the mouse moves on alone")
  corner.scripts.OnMouseDown(corner, "RightButton") ok(D.grip == nil, "the other button: nothing")
  -- the deck dragged, the stop never told
  down = true
  D.frame.scripts.OnDragStart(D.frame)
  tick(0.06) ok(D.frame.moving, "dragged")
  down = false
  tick(0.06) ok(not D.frame.moving and not D.frame.isMoving, "let go and never told: it stays")
  _G.IsMouseButtonDown = keepB
  -- never over the screen, whatever the save says
  UIParent.GetWidth = function() return 1720 end
  UIParent.GetHeight = function() return 720 end
  local keepW, keepH = D.W, D.H
  D.Size(900, 5000) ok(D.H <= 720 / (D.frame.scale or 1) and D.H >= D.W, "tall: never over the screen", D.W .. "x" .. D.H)
  D.Size(9000, 386) ok(D.W <= D.H and D.H <= 720 / D.frame.scale, "asked to be wide: square at most", D.W .. "x" .. D.H)
  D.Store().portrait.h = 2466 D.Place() ok(D.H <= 720 / D.frame.scale, "a save over the screen: cut down", D.H)
  corner.scripts.OnDoubleClick(corner) ok(D.W == 260 and D.H == 462, "a double-click: its normal size")
  UIParent.GetWidth, UIParent.GetHeight = nil, nil
  D.Size(keepW, keepH)
  -- it grows from its top left
  D.frame.GetLeft, D.frame.GetTop = function() return 300 end, function() return 800 end
  cx, cy = 100, 100
  corner.scripts.OnMouseDown(corner, "LeftButton")
  local p = D.frame.pts[1]
  ok(#D.frame.pts == 1 and p[1] == "TOPLEFT" and p[4] == 300 and p[5] == 800, "held by its top left: the corner stays under the mouse")
  corner.scripts.OnMouseUp(corner, "LeftButton")
  D.frame.GetLeft, D.frame.GetTop = nil, nil
  D.Place("portrait")
end
D.Size(260, 462)
-- a fight
click(find("back"))
fire("PLAYER_REGEN_DISABLED")
GAME.fight = true
ok((D.frame.alpha or 1) == 1 and D.frame.mouse == true, "a fight: as clear as ever, and it takes the mouse (Arn, 29 Dec: stop fading)")
local any = false
for _, w in ipairs(D.frame.pieces) do if w.shown and w.mouse then any = true end end
ok(any and D.frame.corner.mouse and D.frame.strata == D.FIGHT_STRATA, "its pieces take clicks, under the bars")
D.frame.scripts.OnDragStart(D.frame) ok(D.frame.moving, "it moves in a fight") D.frame.scripts.OnDragStop(D.frame) ok(not D.frame.moving, "and is let go")
D.frame.key.scripts.OnClick(D.frame.key) ok(not D.frame.shown, "it folds in a fight") D.Show()
D.Flip() D.Flip()
ok(D.frame.shown, "it may even flip in a fight: nothing on it is secure")
GAME.fight = false
fire("PLAYER_REGEN_ENABLED")
ok(D.frame.alpha == 1 and D.frame.mouse == true, "after it: back")
D.frame.scripts.OnDragStart(D.frame)
fire("PLAYER_REGEN_DISABLED")
ok(not D.frame.isMoving and D.Store()[D.shape].pos[4] == -33 or D.Store()[D.shape].pos[3] == -33, "a drag ends at the pull, where it stands is kept")
fire("PLAYER_REGEN_ENABLED")

-- EASIER TO USE (Arn, 22 Nov: accessibility and gamepad)
do
  local spoke = {}
  _G.C_VoiceChat = { SpeakText = function(_, words) spoke[#spoke + 1] = words end }
  local clock = 10
  _G.GetTime = function() clock = clock + 5 return clock end
  D.Place("portrait") D.page = "home" D.Paint()
  local c1 = find("card", 1)
  c1.scripts.OnEnter(c1)
  ok(#spoke == 0, "read aloud is off until asked for")
  D.Store().easy = { speak = true }
  c1.scripts.OnEnter(c1)
  ok(spoke[1] and spoke[1]:find("Next: Razorlash", 1, true) and spoke[1]:find("FOUND", 1, true), "on: what the mouse is on is read aloud", spoke[1])
  ok(c1.c.text:find("^! "), "a card that needs you says so with a mark, not by colour alone", c1.c.text)
  ok(find("dock").a.text:find("^! "), "so does a dock button", find("dock").a.text)
  D.Fight(true) local n0 = #spoke c1.scripts.OnEnter(c1) ok(#spoke == n0, "never in a fight") D.Fight(false)
  D.Store().easy = { strong = true }
  D.Paint()
  ok(find("app", 1).c.tone == "ink", "stronger words: no grey", find("app", 1).c.tone)
  D.Store().easy = {}
  D.Paint()
  -- no words smaller than 11 (13.75 at the deck's own scale), but the faint code
  local small = 99
  for _, pg in ipairs({ "home", "switches", "BiSTools:bosses", "BiSTools:run" }) do
    D.page = pg D.Paint()
    for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind ~= "code" and w.kind ~= "size" then
      for _, fs in ipairs({ w.a, w.b, w.c }) do if fs.text and fs.text ~= "" then small = math.min(small, fs.px) end end end end
  end
  ok(small >= 10, "no small print", small)
  -- nothing out of reach: the wheel and MORE
  D.Open("BiSTools:bosses")
  local firstRow = find("row", 1).a.text
  wheel(D.frame, -2)
  ok(find("row", 1).a.text ~= firstRow, "the wheel scrolls a long list", find("row", 1).a.text)
  for _ = 1, 20 do wheel(D.frame, -3) end
  local lastSeen
  for i = 1, count("row") do lastSeen = find("row", i).a.text end
  ok(lastSeen == "Boss 30", "to the last one, and stops there", lastSeen)
  for _ = 1, 20 do wheel(D.frame, 3) end
  ok(find("row", 1).a.text == firstRow, "and back to the first")
  D.page = "switches" D.Size(220, 300)
  local names = {}
  for _ = 1, 30 do
    for i = 1, count("switch") do names[find("switch", i).a.text] = true end
    if not D.list or D.list.px >= D.list.max then break end
    wheel(D.frame, -1)
  end
  local want, got = 0, 0
  for _, g in ipairs(D.SWITCHES) do for _, s in ipairs(g[2]) do want = want + 1 if names[s[2]] then got = got + 1 end end end
  ok(got == want, "the smallest deck: every switch by the wheel", got .. " of " .. want)
  -- (Arn, 23 Dec: "it should start bouncing when the last thing on the list is at the bottom, not when its the only line")
  do
    local low, l = 0, D.list for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == "switch" then low = math.max(low, -w.pts[1][5] + w.h) end end
    ok(l.px == l.max and math.abs(low - (l.y + l.h)) < 1 and count("switch") > 1, "at the end: the last switch at the foot, the ones before it over it", low .. " " .. l.y + l.h .. " " .. count("switch"))
    wheel(D.frame, -5) ok(D.list.px == D.list.max, "further: it only gives") wheel(D.frame, 30) ok(D.list.px == 0 and D.skip == 0)
  end
  D.Store().sw.words = false                                -- (the ICONS from here: their pages; the words have their own part)
  for i = 1, 14 do D.Register{ owner = "BiSMany", key = "p" .. i, name = "P" .. i, order = 200 + i, page = { rows = function() return {} end } } end
  D.page = "home" D.Size(220, 300)
  local icons = {}
  for _ = 1, 40 do
    for i = 1, count("app") do icons[find("app", i).tip:match("^[^%-]+")] = true end
    if not (find("appnext") and find("appnext").act) then break end
    click(find("appnext"))
  end
  local back = 0
  while find("appprev") and find("appprev").act and back < 60 do click(find("appprev")) back = back + 1 end
  ok(back >= 1 and (D.appSkip or 0) == 0 and not find("appprev").act, "and back again by <, to the first page", back)
  D.frame.scripts.OnMouseWheel(D.frame, -1) ok((D.appSkip or 0) > 0, "the wheel turns a page")
  D.frame.scripts.OnMouseWheel(D.frame, 1) ok((D.appSkip or 0) == 0, "and back")
  D.Store().sw.small = false D.Size(220, 400) D.page = "home" D.Paint()
  ok(find("find") and D.frame.find.shown and find("appinfo") and find("appinfo").a.text:find("^1 / %d"), "home: the search line on top, the page under the icons", find("appinfo") and find("appinfo").a.text)
  ok(find("find").pts[1][5] > find("card").pts[1][5], "over the cards")
  local e = D.frame.find
  e.text = "p1" e.scripts.OnTextChanged(e, true) D.Paint()
  local only = true
  for i = 1, count("app") do if not find("app", i).tip:lower():find("p1", 1, true) and i <= 6 then only = find("app", i).tip end end
  ok(only == true and count("app") >= 6 and find("app").tip:find("^P1") and count("card") == 0, "typed: what is called that, no cards in its way", tostring(only))
  e.text = "zzzz" e.scripts.OnTextChanged(e, true) D.Paint() ok(count("app") == 0, "nothing is called that")
  e.text = "p3" e.scripts.OnTextChanged(e, true) e.scripts.OnEnterPressed(e)
  ok(D.page == "BiSMany:p3" and D.appFind == nil, "Enter opens the first", D.page)
  click(find("back")) ok(D.frame.find.text == "" and count("app") > 1, "home again: whole") D.Store().sw.small = nil
  D.Size(220, 300)
  local ni = 0 for _ in pairs(icons) do ni = ni + 1 end
  ok(ni == #shownAppsForTest(), "the smallest deck: every icon by >", ni .. " of " .. #shownAppsForTest())
  for i = 1, 14 do D.defs["BiSMany:p" .. i] = nil end
  D.sorted = nil D.appSkip = nil
  D.Size(260, 462)
  -- the pad
  local nav
  ok(D.Focus(true) == false, "no pad kit: no focus, no error")
  T.PadNav = function(frame, spec) nav = spec frame.nav = true return spec end
  D.page = "home"
  ok(D.Focus(true) and D.padFrame.shown and nav and #nav.items() > 5, "focus: every piece that does something is reachable", nav and #nav.items())
  local all = true
  for _, w in ipairs(nav.items()) do if not w.act then all = false end end
  ok(all, "and nothing else")
  D.Open("BiSTools:bosses")
  nav.tabs.next()
  ok(D.defs["BiSTools:bosses"].tab == 2, "RB: the next tab")
  nav.tabs.prev()
  local r1 = find("row", 1).a.text
  nav.scroll(-1) wheel(D.frame, 0)
  ok(find("row", 1).a.text ~= r1, "RT: the list scrolls")
  nav.scroll(1) wheel(D.frame, 0)
  ok(D.defs["BiSTools:bosses"].tab == 1, "LB: the one before")
  nav.back()
  ok(D.page == "home" and D.padFrame.shown, "B: home first")
  nav.back()
  ok(not D.padFrame.shown and not D.focused, "B again: the pad is the character's")
  D.Focus(true)
  fire("PLAYER_REGEN_DISABLED")
  ok(not D.padFrame.shown, "a pull gives the pad back at once")
  fire("PLAYER_REGEN_ENABLED")
end

-- the profiles
local function det(f) return D.Detect(f) end
ok(det{} == "Leveling" and det{ resting = true } == "Town" and det{ dungeon = true, resting = true } == "Dungeon" and det{ raid = true } == "Raid night"
   and det{ pvp = true, raid = true } == "PvP" and det{ raidGroup = true } == "Leveling" and det{ raidGroup = true, raidSoon = true } == "Raid night", "what the facts mean")
GAME.inside, GAME.kind = true, "party"
fire("PLAYER_ENTERING_WORLD")
ok(D.profile == "Dungeon", "into a dungeon: at once")
GAME.inside, GAME.kind, GAME.ghost = false, "none", true
fire("PLAYER_ENTERING_WORLD")
runAfters()
ok(D.profile == "Dungeon", "a ghost running back: still the dungeon")
GAME.ghost = false
fire("ZONE_CHANGED_NEW_AREA")
ok(D.profile == "Dungeon" and #afters == 1 and afters[1][1] == D.LEAVE, "out: not at once")
GAME.inside, GAME.kind = true, "party"
runAfters()
ok(D.profile == "Dungeon", "in again before it: nothing changed")
GAME.inside, GAME.kind = false, "none"
fire("ZONE_CHANGED_NEW_AREA") runAfters()
ok(D.profile == "Leveling", "out for good: leveling", D.profile)
GAME.resting = true
GAME.fight = true
fire("PLAYER_UPDATE_RESTING") runAfters()
ok(D.profile == "Leveling", "never in a fight")
GAME.fight = false
fire("PLAYER_UPDATE_RESTING") runAfters()
ok(D.profile == "Town", "a city: town")
GAME.raid = true
_G.BiSGuildAPI = { RaidNight = function() return { title = "MC", start = GAME.now + 1200 } end }
fire("GROUP_ROSTER_UPDATE") runAfters()
ok(D.profile == "Raid night", "a raid group 20 minutes before a pasted raid: raid night", D.profile)
D.Paint()
ok(find("card", 1).a.text == "34 of 40", "and its own card comes first", find("card", 1).a.text)
_G.BiSGuildAPI = { RaidNight = function() error("broken") end }
ok(pcall(D.Look), "a broken answer from the guild's addon: no error")
D.Pin("PvP")
fire("PLAYER_ENTERING_WORLD")
ok(D.profile == "PvP" and find("kicker").a.text:find("PINNED"), "pinned by hand: it stays", D.profile)
D.Pin(nil)

-- FOLDED TO ITS FOOT (Arn, 23 Nov: "when i close deck with x or esc ..., fold into the footer another x on the footer that closes it")
do
  D.Show() D.Paint()
  local cl = find("close")
  cl.act()
  local ft = D.foot
  ok(not D.frame.shown and ft and ft.shown and D.Store().folded and not D.Store().open, "the phone's x: folded to its foot, saved")
  ok(ft.a.said and ft.a.said ~= "" and ft.x and ft.x.a.said == "x" and ft.h == D.FOOT_H, "the foot (the header since MINOR 8): words and its own x")
  ft.scripts.OnClick(ft)
  ok(D.frame.shown and not ft.shown and D.Store().open and not D.Store().folded, "a click on the foot: the phone again")
  D.frame:Hide()                                              -- (Escape: the game's list hides it)
  ok(not D.frame.shown and ft.shown and D.Store().folded, "Escape: folded too, not gone")
  ft.x.scripts.OnClick(ft.x, "RightButton")
  ok(not D.frame.shown and not ft.shown and not D.Store().folded and not D.Store().open, "the foot's x: all of it closed")
  D.Show() D.Toggle()
  ok(not D.frame.shown and ft.shown, "the key on an open phone: folds it")
  D.Toggle()
  ok(D.frame.shown and not ft.shown, "the key on a folded one: opens it")
  D.Fold() fire("PLAYER_REGEN_DISABLED")
  ok(ft.shown and ft.mouse ~= false, "a fight: the foot as ever")
  fire("PLAYER_REGEN_ENABLED")
  ok(ft.shown and ft.mouse ~= false, "after it: the same")
  D.Hide()
  ok(not ft.shown and not D.frame.shown, "shut by code: the foot goes too")
  D.Show()
end

-- hidden: nothing runs
D.Hide()
local before = calls
fire("GROUP_ROSTER_UPDATE") fire("ZONE_CHANGED_NEW_AREA") H:Dirty() tick(5)
ok(D.frame.scripts.OnUpdate == nil and calls == before, "hidden: nothing runs, nothing is written", calls - before)
-- an unchanged repaint writes no words twice
D.Show()
D.Paint()
before = calls
D.Paint()
ok(calls - before <= 4, "painted again unchanged: no words written again", calls - before)
-- words that wrap are laid out as wrapping words (22 Nov: "dont like how stuff is cutoff")
do
  D.Register{ owner = "BiSWords", key = "p", name = "Words", page = { title = function() return "Words" end, text = function() return ("invite them all, or disband, "):rep(4) end, rows = function() return { { text = "a row" } } end } }
  D.W, D.H, D.shape = 260, 462, "portrait"
  for i = 1, 3 do
    D.page = "BiSWords:p" D.Paint()
    local w = find("text")
    ok(w and w.a.wrap == true and w.a.laid == true, "the words wrap, and are set while they do", i)
    ok(w.h >= 3 * 18, "the box is as high as its words", w.h)
    D.page = "home" D.Paint() D.page = "BiSTools:bosses" D.Paint()
    for _, p in ipairs(D.frame.pieces) do if p.shown and p.kind == "row" then ok(not p.a.wrap and not p.a.laid, "a row never wraps") break end end
  end
  D.page = "BiSWords:p" D.Paint()
  local w, said = find("row"), nil
  w.a.cut = true
  local keepT = _G.GameTooltip
  _G.GameTooltip = { SetOwner = function() end, SetText = function(_, t2) said = t2 end, Show = function() end, Hide = function() end }
  w.scripts.OnEnter(w)
  ok(said == "a row", "cut off: in full under the mouse", said)
  w.a.cut = nil said = nil w.scripts.OnEnter(w) ok(said == nil, "not cut off: no tip")
  w.scripts.OnLeave(w)
  _G.GameTooltip = keepT
  D.page = "home"
  -- an icon is a picture when there is one
  D.ART = D.ART or {}
  local first = D.Icons()[1][1]
  local keepA = D.ART[first.id]
  D.ART[first.id] = "Interface\\Icons\\INV_Misc_Map_01"
  D.Paint()
  local tile
  for _, p in ipairs(D.frame.pieces) do if p.shown and p.kind == "app" then tile = p break end end
  ok(tile and tile.pic and tile.pic.shown and tile.pic.tex == D.ART[first.id] and tile.a.text == "", "an icon is the game's picture")
  D.ART[first.id] = keepA
  D.Paint()
  ok(keepA or not tile.pic.shown, "none: its letters")
end
-- a search line, a row with a picture, and what every part of a page is told: the tab
do
  local words, entered, tabs = "", nil, {}
  local function seen(k) return function(tab) tabs[k] = tab return nil end end
  D.Register{ owner = "BiSFind", key = "p", name = "Find", page = {
    tabs = function() return { "ONE", "TWO" } end, big = seen("big"), keys = seen("keys"), text = seen("text"), hero = seen("hero"), say = seen("say"), boxes = seen("boxes"),
    find = function(tab) return tab == 1 and { hint = "a sound", get = function() return words end, set = function(v) words = v end, enter = function(v) entered = v end } or nil end,
    rows = function(tab) return { { text = "row " .. tab .. words, pic = "Interface\\Icons\\INV_Misc_Map_01" }, { text = "b", mark = "2" } } end } }
  local def = D.defs["BiSFind:p"]
  for _, s in ipairs({ { 260, 462 }, { 700, 460 } }) do
    D.W, D.H, D.shape, D.page, def.tab, words, entered = s[1], s[2], T.DeckShape(s[1], s[2]), "BiSFind:p", 1, "", nil
    D.Paint()
    local e = D.frame.find
    ok(find("find") and e and e.shown and e.hint.text == "a sound" and e.hint.shown, "the search line, with its hint", s[1])
    ok(find("row").pic.shown and find("row").pic.tex:find("Map") and find("row").c.text == "" and find("row", 2).c.text == "2", "a row's picture stands where its mark would")
    e.text = "bell" e.scripts.OnTextChanged(e, true)
    ok(words == "bell" and not e.hint.shown, "typed: said to the page at once")
    tick(2)
    ok(find("row").a.text == "row 1bell", "and painted at the next beat", find("row").a.text)
    e.scripts.OnEnterPressed(e) ok(entered == "bell", "Enter")
    words = "" D.Paint() ok(e.text == "", "emptied by the page: empty")
    def.tab = 2 D.Paint()
    ok(not e.shown and not find("find") and find("row").a.text == "row 2", "a tab without one: gone")
    ok(tabs.big == 2 and tabs.keys == 2 and tabs.text == 2 and tabs.hero == 2 and tabs.say == 2 and tabs.boxes == 2, "every part is told the tab")
    def.tab = 1 D.Paint() ok(e.shown, "and back")
    D.fight = true D.Paint() ok(e.shown, "a fight: still there") D.fight = false
    D.page = "home" D.Paint() ok(e.shown and e.hint.text == "search your apps" and e.text == "", "home: its own")
  end
end
-- CARDS ON A PAGE (Arn, 22 Dec 2026: "also want these rounded boxes so i know where one card starts and one ends")
do
  local function topOf(w) local pt = w.pts[#w.pts] return -pt[5] end
  local gold = false
  D.Register{ owner = "BiSCards", key = "p", name = "Cards", page = { rows = function() return {
    { head = true, text = "First", card = "a" }, { text = "a one", card = "a" }, { text = "a two", card = "a" },
    { head = true, text = "Second", card = "b", cardInk = gold and "gold" or nil }, { text = "b one", card = "b" },
    { text = "loose" } } end } }
  D.W, D.H, D.shape, D.page = 260, 462, "portrait", "BiSCards:p"
  D.Paint()
  local f = D.frame
  local shown = {}
  for _, b in ipairs(f.cardBoxes or {}) do if b.shown then shown[#shown + 1] = b end end
  ok(#shown == 2 and shown[1].key == "a" and shown[2].key == "b", "two cards: two rounded boxes", #shown)
  local r2, r3, r4, r5, r6 = find("row", 2), find("row", 3), find("row", 4), find("row", 5), find("row", 6)
  ok(topOf(r2) == topOf(find("row", 1)) + find("row", 1).h + 2 and topOf(r3) == topOf(r2) + r2.h + 2, "inside a card: rows as close as ever")
  ok(topOf(r4) == topOf(r3) + r3.h + 2 + D.CARD_GAP, "a new card: room above it", topOf(r4) - topOf(r3) - r3.h)
  ok(topOf(r6) == topOf(r5) + r5.h + 2 + D.CARD_GAP, "a row after a card: room too")
  local A = shown[1]
  ok(-A.pts[#A.pts][5] == topOf(find("row", 1)) - D.CARD_PAD and A.h == topOf(r3) + r3.h - topOf(find("row", 1)) + 2 * D.CARD_PAD,
    "the box holds its rows, a little room round them", A.h)
  ok(A.ink == "line" and A.edge.rounded and A.fill.rounded, "a plain card: a line edge, rounded")
  ok(A.level < find("row", 1).level, "the box sits behind its rows")
  -- (Arn's screenshot, 22 Dec: the whole card gold, its gold words gone - two frames of one level have no sure order)
  ok(A.edge.owner == A and A.fill.owner == A and A.fill.mid.sub > A.edge.mid.sub and A.fill.mid.layer == A.edge.mid.layer, "the fill over the edge, on one frame, in a sure order", A.fill.mid.sub)
  local function at(x, i) return x.pts[#x.pts - 2 + i] end
  local e, l = A.edge, A.fill
  ok(at(e.mid, 1)[4] == 0 and at(l.mid, 1)[4] == 1 and at(l.mid, 2)[4] == -1 and at(l.top, 1)[5] == -1 and at(l.bot, 2)[5] == 1, "and one step smaller on every side: the edge shows", at(l.mid, 1)[4])
  local good = true
  for i, d in ipairs({ { 1, -1 }, { -1, -1 }, { 1, 1 }, { -1, 1 } }) do local q = l.c[i].pts[#l.c[i].pts] if q[4] ~= d[1] or q[5] ~= d[2] then good = false end end
  ok(good and at(l.top, 1)[4] == l.R + 1 and at(l.bot, 1)[5] == l.R + 1, "its corners too")
  gold = true D.Paint()
  ok(shown[2].ink == "gold", "something waiting on a card: its edge gold")
  ok(not D.CardStarts({ { text = "x" } }, 1) and not D.CardStarts({ { text = "x" }, { text = "y" } }, 2) and D.CardStarts({ { card = 1 }, { card = 2 } }, 2),
    "only where a card starts or stops; never above the first")
  D.defs["BiSCards:p"].page.rows = function() return { { text = "plain" } } end
  D.Paint()
  local any = false for _, b in ipairs(f.cardBoxes) do any = any or b.shown end
  ok(not any, "a page with no cards: every box hidden")
  D.defs["BiSCards:p"] = nil D.sorted = nil D.page = "home"
end

-- nothing is cut off: the title a size down when the game says it is too wide, a long row in two lines
do
  D.Register{ owner = "BiSLong", key = "p", name = "Long", page = { title = function() return "A very long title indeed" end, kicker = function() return "first time here" end,
    rows = function() return { { text = ("word "):rep(12) }, { text = "short" } } end } }
  D.W, D.H, D.shape, D.page = 260, 462, "portrait", "BiSLong:p"
  D.Paint()
  D.defs["BiSLong:p"].page.say = function() return ("gold, you are told "):rep(4) end
  D.defs["BiSLong:p"].page.boxes = function() return { { "KILLED YOU", -0 } } end
  D.Paint()
  ok(find("say").a.wrap and find("say").h == 2 * T.DECK_L.SAY, "the line under a list: as many lines as it says", find("say").h)
  ok(find("box").a.text == "0", "nothing is 0, not -0", find("box").a.text)
  ok(find("row").a.wrap and find("row").h == T.DECK_L.ROW2 and find("row", 2).h == T.DECK_L.ROW and not find("row", 2).a.wrap, "a long row: two lines")
  -- a row with a line of its own under its name: two high, the name in its own ink and never wrapped, the picture bigger
  do
    local keep = D.defs["BiSLong:p"].page.rows
    D.defs["BiSLong:p"].page.rows = function() return { { pic = 5, text = "Relentless Chain", sub = "level 46, waist", right = "DMg", tint = "epic" }, { mark = "-", text = "plain" } } end
    D.Paint()
    local r, r2 = find("row"), find("row", 2)
    ok(r.h == T.DECK_L.ROW2 and r2.h == T.DECK_L.ROW and r.a.text == "Relentless Chain" and r.c.text == "level 46, waist" and r.b.text == "DMg", "its line, and what stands at its right", r.h)
    ok(not r.a.wrap and r.a.tone == "epic" and r.pic.w == 28 and r2.c.text == "-" and r2.a.tone == "ink", "in its own ink, the next row as ever", r.pic.w)
    D.defs["BiSLong:p"].page.rows = keep
    D.Paint()
    ok(find("row").a.wrap and find("row").a.tone == "ink", "and the piece is a long row again")
  end
  -- a first-time page wide: its list as high as its words, the word they all share not said at every one
  do
    D.Register{ owner = "BiSTour", key = "p", name = "Tour", page = { rows = function() return { { text = "x" } } end,
      steps = function() return { { phase = "HELLO", text = ("word "):rep(19) }, { phase = "HELLO", text = "short" } } end } }
    local W0, H0, S0 = D.W, D.H, D.shape
    D.W, D.H, D.shape, D.page = 443, 314, "landscape", "BiSTour:p"
    D.Paint()
    local a, b = find("step"), find("step", 2)
    ok(a and b and a.h >= T.DECK_L.ROW + 3 * T.DECK_L.LINE2 and b.h == T.DECK_L.ROW and a.b.text == "" and a.a.wrap, "as high as its words", a and a.h)
    ok(a.most == nil or a.most >= 4, "and no more lines than it is high", a.most)
    D.W, D.H, D.shape, D.page = W0, H0, S0, "BiSLong:p"
    D.Paint()
  end
  -- one huge number with its breakdown on hover, and lines of icons under it
  do
    local pressed
    D.Register{ owner = "BiSNum", key = "p", name = "Num", page = { tour = nil, rows = function() return { { text = "TRY", sub = "new", icons = { { pic = 7, word = "SoE", act = { word = "x", spell = "Totem" } }, { pic = 8, word = "GoA", act = { word = "x", peek = true, fn = function() pressed = "row" end } } } }, { text = "a" } } end, tabs = function() return { "A", "B" } end,
      hero = function() return { art = "number", big = "77", small = "WF + FT", right = "last 74", under = "5 fights", corner = "group 412", tip = "The breakdown", lines = { { "Windfury", "12%" }, { "Best", "90" } }, peek = true, fn = function() pressed = "hero" end } end,
      icons = function() return { { { pic = 1, word = "Flametongue", act = { word = "x", peek = true, fn = function() pressed = "fire" end } }, { word = "Water", glow = "red" } }, { { pic = 2, word = "ELEMENTS", lit = true, act = { word = "x", spell = "Call" } } } } end } }
    local W0, H0, S0 = D.W, D.H, D.shape
    D.W, D.H, D.shape, D.page = 260, 462, "portrait", "BiSNum:p"
    D.Paint()
    local hw, i1, i2 = find("hero"), find("icon"), find("icon", 3)
    ok(hw.a.text == "77" and hw.a.size >= 40 and hw.b.text == "last 74" and hw.e1.text == "5 fights" and hw.e2.text == "group 412" and hw.h >= 72, "a huge number", hw.a.size)
    ok(i1.c.text == "Flametongue" and i1.pic.w == i1.h - 16 and find("icon", 2).a.text == "-" and find("icon", 2).glow == "red" and find("icon", 2).bar.shown ~= false and not i1.glow and i2.lit and i2.sec and i2.sec.spell == "Call", "its icons, with their names; one that casts is secure")
    local tip, dbl = nil, {}
    local GT = _G.GameTooltip
    _G.GameTooltip = setmetatable({ SetOwner = function() end, SetText = function(_, s) tip = s end, AddDoubleLine = function(_, a, b) dbl[#dbl + 1] = a .. " " .. b end, Show = function() end, Hide = function() end }, { __index = GT })
    hw:GetScript("OnEnter")(hw)
    ok(tip == "The breakdown" and dbl[1] == "Windfury 12%" and #dbl == 2, "hover: the breakdown", dbl[1])
    _G.GameTooltip = GT
    i1.act() ok(pressed == "fire", "an icon's press")
    local rr, n = find("row"), 0
    ok(rr.h >= 30 and rr.h <= 40 and rr.a.text == "TRY" and rr.c.text == "new" and find("row", 2).h == T.DECK_L.ROW and find("row", 2).a.text == "a", "a row that is a line of icons", rr.h)
    for _, w in ipairs(D.frame.pieces) do if w:IsShown() and w.kind == "icon" and w.c.text == "GoA" then n = n + 1 w.act() end if w:IsShown() and w.kind == "icon" and w.c.text == "SoE" then ok(w.sec and w.sec.spell == "Totem", "one of them casts") end end
    ok(n == 1 and pressed == "row", "each its own press")
    hw.act() ok(pressed == "hero", "and the number's")
    D.Store().sw.hero = false D.Paint() ok(find("hero") and find("hero").a.text == "77", "pictures off: the number stays") D.Store().sw.hero = nil
    D.page = "BiSLong:p" D.W, D.H, D.shape = W0, H0, S0
    D.Paint()
    for _, w in ipairs(D.frame.pieces) do if w.e1 and w:IsShown() then ok(not w.e1:IsShown(), "its extra words gone with it") end end
  end
  -- AN ITEM'S OWN TOOLTIP (Arn, 23 Nov: "give me the item tooltip so i can compare it to my currently equiped item")
  do
    D.Register{ owner = "BiSBag", key = "p", name = "Bag", page = { tour = nil, rows = function() return { { text = "Cloak", tip = "Click: disenchants it.", bagItem = { 0, 3 } }, { text = "plain", tip = "words" },
      { bubble = "them", text = "[Cloak]", tip = "Press: keep it open", link = "item:77:1" }, { bubble = "them", text = "hi" } } end } }
    local W0, H0, S0 = D.W, D.H, D.shape
    D.W, D.H, D.shape, D.page = 260, 462, "portrait", "BiSBag:p"
    D.Paint()
    local GT, cmp, hid = _G.GameTooltip, nil, nil
    local bag, lines, text = nil, {}, nil
    _G.GameTooltip = { SetOwner = function() end, SetBagItem = function(_, b, s) bag = b .. ":" .. s end, SetText = function(_, t) text = t end,
      AddLine = function(_, t) lines[#lines + 1] = t end, Show = function() end, Hide = function() end }
    local keepC, keepH = rawget(_G, "GameTooltip_ShowCompareItem"), rawget(_G, "GameTooltip_HideShoppingTooltips")
    _G.GameTooltip_ShowCompareItem = function() cmp = true end
    _G.GameTooltip_HideShoppingTooltips = function() hid = true end
    local r1, r2 = find("row"), find("row", 2)
    r1:GetScript("OnEnter")(r1)
    ok(bag == "0:3" and cmp and lines[1] == "Click: disenchants it." and text == nil, "a row of an item: the game's tooltip of that bag slot, your worn one beside it, our words under", bag)
    r1:GetScript("OnLeave")(r1)
    ok(hid, "and both go away")
    bag, cmp = nil, nil
    r2:GetScript("OnEnter")(r2)
    ok(bag == nil and not cmp and text == "words", "any other row: its words, as before")
    -- a bubble's link (Arn, 23 Dec: "yeah need tool tip")
    local r3, link, sour = find("row", 3), nil, false
    lines, hid, text = {}, nil, nil
    r2:GetScript("OnLeave")(r2) ok(not hid, "nothing beside it: nothing to put away")
    GameTooltip.SetHyperlink = function(_, l, more) if sour then error("Unknown link type") end link = l .. tostring(more) end
    r3:GetScript("OnEnter")(r3) ok(link == "item:77:1nil" and cmp and lines[1] == "Press: keep it open" and not text and r3.mouseOff ~= true, "a linked item: its own tooltip, yours beside it, our words under", link)
    r3:GetScript("OnLeave")(r3) ok(hid, "and away")
    sour, lines = true, {} r3:GetScript("OnEnter")(r3) ok(text == "Press: keep it open" and #lines == 0, "a link the game refuses: our words", text)
    ok(find("row", 4) and not find("row", 4).link, "the bubble without one has none")
    _G.GameTooltip, _G.GameTooltip_ShowCompareItem, _G.GameTooltip_HideShoppingTooltips = GT, keepC, keepH
    D.W, D.H, D.shape, D.page = W0, H0, S0, "BiSLong:p"
    D.Paint()
  end
  -- A POP-OUT (Arn, 23 Nov, the game's totem bar: "make it pop out like this to select another one" - "imbue too")
  do
    local put, cast
    local fire = { { pic = 11, word = "Searing", act = { word = "put", peek = true, fn = function() put = "Searing" end } },
                   { pic = 12, word = "Magma", lit = true, act = { word = "put", peek = true, fn = function() put = "Magma" end } },
                   { pic = 13, word = "Nova", act = { word = "x", spell = "Fire Nova Totem", after = function() cast = true end } } }
    D.Register{ owner = "BiSFly", key = "p", name = "Fly", page = { tour = nil,
      hero = function() return { art = "number", big = "32" } end,
      rows = function() return { { text = "a" }, { text = "b" } } end,
      icons = function() return { { { pic = 1, word = "Imbue", act = { word = "x", spell = "Rockbiter" } }, { pic = 2, word = "Fire", flyKey = "fire", fly = fire }, { pic = 3, word = "Air" } } } end } }
    local W0, H0, S0 = D.W, D.H, D.shape
    D.W, D.H, D.shape, D.page, D.fly = 260, 462, "portrait", "BiSFly:p", nil
    D.Paint()
    local function icons() local out = {} for _, w in ipairs(D.frame.pieces) do if w:IsShown() and w.kind == "icon" then out[#out + 1] = w end end return out end
    local slot = icons()[2]
    ok(#icons() == 3 and slot.c.text == "Fire" and not slot.sec and slot.act, "an icon with a pop-out: a press, never a cast")
    slot.act() D.Paint()
    local all, plate = icons(), find("flyplate")
    ok(#all == 6 and plate and plate:IsShown() and plate.mouse, "pressed: its column, on a plate that takes the clicks", #all)
    slot = all[2]
    ok(slot.lit, "the icon stays lit while it is open")
    local minY, maxY = math.huge, -math.huge
    for k = 4, 6 do
      local p = all[k].pts[1]
      ok(all[k].level > slot.level, "over everything", all[k].level)
      local y = -p[5]
      minY, maxY = math.min(minY, y), math.max(maxY, y + all[k].h)
    end
    local sy = -slot.pts[1][5]
    ok(maxY <= sy and minY >= D.FLY_TOP, "up from its icon, under the status line (the game's way)", minY .. " " .. maxY .. " " .. sy)
    local nearest = all[6]
    ok(nearest.pic and nearest.pic.art == 11, "the first one nearest its icon", nearest.pic and nearest.pic.art)
    local nova
    for k = 4, 6 do if all[k].pic and all[k].pic.art == 13 then nova = all[k] end end
    ok(nova and nova.sec and nova.sec.spell == "Fire Nova Totem" and type(nova.sec.after) == "function", "one that casts is secure there too")
    nova.sec.after() ok(cast and D.fly == nil, "a cast from it: its own after, and the column away")
    D.Paint() ok(#icons() == 3, "and gone")
    icons()[2].act() D.Paint()
    for _, w in ipairs(icons()) do if w.pic and w.pic.art == 12 then w.act() end end
    D.Paint()
    ok(put == "Magma" and #icons() == 3 and not find("flyplate"), "a pick: its button, and the column away")
    icons()[2].act() D.Paint() icons()[2].act() D.Paint()
    ok(#icons() == 3, "the icon again: away")
    icons()[2].act() D.Paint()
    D.Fight(true) ok(#icons() > 3 and D.fly ~= nil, "a fight: it stays open") D.Fight(false) D.fly = nil D.Paint()
    -- too many to fit above: the other way, or squeezed, never past the edge
    for i = 4, 14 do fire[i] = { pic = 20 + i, word = "T" .. i, act = { word = "put", peek = true, fn = function() end } } end
    D.Paint() icons()[2].act() D.Paint()
    all = icons()
    local lo, hi = math.huge, -math.huge
    for k = 4, #all do local y = -all[k].pts[1][5] lo, hi = math.min(lo, y), math.max(hi, y + all[k].h) end
    ok(#all == 3 + 14 and lo >= 0 and hi <= D.H, "fourteen: all on the deck", lo .. " " .. hi)
    D.fly = nil
    D.W, D.H, D.shape, D.page = W0, H0, S0, "BiSLong:p"
    D.Paint()
  end
  -- back goes where you came from
  do
    local inner
    for _, k in ipairs({ "a", "b" }) do D.Register{ owner = "BiSBack", key = k, name = k, page = { tabs = function() return { "X", "Y" } end, rows = function() if inner then return { { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() inner = nil end } } } end return { { text = "x" } } end } } end
    D.page = "home" D.Open("BiSBack:a") D.defs["BiSBack:a"].tab = 2
    D.Open("BiSBack:b")
    inner = true D.Paint()
    click(find("back")) ok(D.page == "BiSBack:b" and not inner, "a page inside the app first")
    click(find("back")) ok(D.page == "BiSBack:a" and D.defs["BiSBack:a"].tab == 2, "then the app that opened it, on its tab", D.page)
    click(find("back")) ok(D.page == "home" and #D.trail == 0, "then home")
    D.Open("BiSBack:a") D.Open("BiSBack:b") D.Open("BiSBack:a")
    ok(#D.trail == 1, "there and back by a button is no ring", #D.trail)
    D.PadBack() D.PadBack() ok(D.page == "home", "the pad's B the same")
    D.Open("BiSBack:a") D.Open("BiSBack:b") click(find("home")) ok(D.page == "home" and #D.trail == 0, "the home bar: home at once")
    D.page = "BiSLong:p" D.Paint()
  end
  -- the smallest icons say their names too, very small (Arn, 22 Nov: "small names on the new small icons")
  do
    local W0, H0, S0 = D.W, D.H, D.shape
    for i = 1, 30 do D.Register{ owner = "BiSMany", key = "a" .. i, name = "Many " .. i, page = { text = function() return "x" end } } end
    D.W, D.H, D.shape, D.page, D.appSkip = 260, 400, "portrait", "home", nil
    D.Paint()
    local a = find("app")
    ok(a and a.h == 42 and a.c.text ~= "" and a.c.size <= 9, "a small icon has its name", a and a.c.text .. " " .. tostring(a.c.size) .. " " .. a.h)
    for i = 1, 30 do D.defs["BiSMany:a" .. i] = nil end
    D.W, D.H, D.shape, D.page = W0, H0, S0, "BiSLong:p"
    D.Paint()
  end
  local ti = find("title")
  ti.a.GetUnboundedStringWidth = function(self) return #self.text * self.size * 0.5 end
  D.Paint()
  ok(find("title").a.size == 17, "a long title: a size down", find("title").a.size)
  ti.a.GetUnboundedStringWidth = nil
  -- a live card's words have all the room the number leaves, and a size down before they are cut ("Boat to the Rivergl...")
  do
    D.Register{ owner = "BiSLong", key = "c", name = "Boat", order = 0.1, card = { prio = function() return 9 end, lines = function() return { "RIDES", "", "Boat to the Riverglades", "2:56", "gold" } end } }
    D.page = "home" D.Paint()
    local function card() for k = 1, count("card") do local w = find("card", k) if w.a.text == "Boat to the Riverglades" then return w end end end
    local w = card()
    ok(w and w.a.size == 16, "nothing said about widths: the everyday size", w and w.a.size)
    local at
    for _, q in ipairs(w.a.pts) do if q[1] == "TOPRIGHT" then at = q end end
    ok(at and at[2] == w.b and at[3] == "TOPLEFT", "the words end where the number begins")
    w.a.GetUnboundedStringWidth = function(self) return #self.text * self.size * 0.62 end
    w.b.GetUnboundedStringWidth = function() return 34 end
    D.Paint()
    ok(card().a.size < 16, "too wide: a size down", card().a.size)
    w.a.GetUnboundedStringWidth, w.b.GetUnboundedStringWidth = nil, nil
    D.defs["BiSLong:c"] = nil
  end
  D.page = "home" D.Paint()
end
-- A RIGHT-CLICK HIDES A LIVE TILE (Arn, 22 Nov: "hides it until next time it needs to say something")
do
  local p, words, ticks, opened = 7, "Time to eat", 0, 0
  local cancelled, tick
  local keepC = _G.C_Timer
  _G.C_Timer = { NewTicker = function(_, fn) tick = fn return { Cancel = function() cancelled = true end } end, After = keepC and keepC.After }
  D.Register{ owner = "BiSHush", key = "c", name = "Hush", order = 0.1, open = function() opened = opened + 1 end,
    card = { prio = function() return p end, lines = function() ticks = ticks + 1 return { "XP", "", words, ticks .. " s", "gold" } end, buttons = function() return { { word = "DO", fn = function() end } } end } }
  D.W, D.H, D.shape, D.page = 300, 700, "portrait", "home"
  local function tile() D.Paint() for k = 1, count("card") do local w = find("card", k) if w.a.text == words or w.c.text and w.c.text:find("XP", 1, true) then return w end end end
  local w = tile()
  ok(w and w.hush and w.tip:find("Right%-click"), "a tile says what a right-click does")
  w.scripts.OnClick(w, "RightButton")
  ok(opened == 0 and not tile(), "right-clicked: hidden, and not opened")
  ok(not tile() and D.Mine().hush["BiSHush:c"], "its number ticks on: still hidden, kept for the next login")
  words = "Time to rest" ok(tile(), "other words: back")
  w = tile() w.scripts.OnClick(w, "RightButton") ok(not tile(), "hidden again")
  p = 9 ok(tile(), "more urgent: back") p = 7
  w = tile() w.scripts.OnClick(w, "RightButton") ok(not tile(), "hidden again")
  p = nil tick() p = 7 ok(tile(), "nothing to say, then the same again (with the phone shut): back")
  w = tile()
  for k = 1, count("cardbtn") do local b = find("cardbtn", k) if b.a.text == "DO" then b.scripts.OnClick(b, "RightButton") end end
  ok(not tile(), "a right-click on its button: the same")
  tick() ok(not tile(), "it still says the same: still hidden")
  D.HushEnd("BiSHush:c") ok(tile(), "called back")
  tick() ok(cancelled, "none hidden: no look")
  D.hushTick = nil
  for k = 1, count("app") do local x = find("app", k) if x then x.scripts.OnClick(x, "RightButton") break end end
  ok(D.page == "home", "a right-click on an icon does nothing")
  D.defs["BiSHush:c"] = nil
  _G.C_Timer = keepC
end
-- what can be pressed looks like it (Arn, 22 Nov: "this is clickable or this is just information"), and boxes in two lines
do
  local hits = 0
  D.Register{ owner = "BiSChip", key = "p", name = "Chip", page = {
    boxes = function() local o = {} for i = 1, 8 do o[i] = { "BOX " .. i, i } end return o end,
    rows = function() return { { text = "Frostbrand Weapon", verb = "IMBUE", act = { word = "CAST", spell = "Frostbrand Weapon" } }, { text = "Magma Totem", act = { word = "CAST", spell = "Magma Totem" } },
      { text = "Procs", right = "5 WF" }, { text = "Open it", right = "12", act = { word = "open", fn = function() hits = hits + 1 end } },
      { text = "A switch", right = "ON", ink = "good", act = { word = "switch", chip = true, fn = function() end } }, { text = "TRY NEXT", head = true }, { text = "Gone", side = { word = "X", fn = function() end } } } end } }
  D.W, D.H, D.shape, D.page = 260, 520, "portrait", "BiSChip:p"
  D.Paint()
  local function row(i) return find("row", i) end
  ok(row(1).v.shown and row(1).v.text == "IMBUE" and row(2).v.text == "CAST", "what it does stands on its chip")
  ok(not (row(3).v and row(3).v.shown) and row(3).b.text == "5 WF" and not row(3).act, "just information: no chip")
  ok(row(4).v.text == ">" and row(4).b.text == "12", "pressed for more: >, its number beside it")
  ok(row(5).v.text == "ON" and row(5).b.text == "", "a switch: its value is the chip")
  ok(row(6).a.col ~= row(1).a.col or row(6).a.size == 11, "a heading")
  ok(not (row(7).v and row(7).v.shown) and count("side") == 1, "a key of its own: no chip")
  click(row(4)) ok(hits == 1, "pressed")
  ok(count("box") == 8 and find("box", 8).a.text == "8" and find("box", 5).pts[1][5] < find("box", 1).pts[1][5], "eight boxes: two lines")
  D.page = "home" D.Paint() D.page = "BiSTools:bosses" D.Paint()
  for _, p in ipairs(D.frame.pieces) do if p.shown and p.v and p.v.shown and p.kind ~= "row" then ok(false, "a chip left behind on a " .. p.kind) end end
  D.page = "home"
end
-- every size, every page: it paints
for _, page in ipairs({ "home", "switches", "BiSTools:bosses", "BiSTools:run", "BiSBroken:bad", "Nobody:here" }) do
  D.page = page
  for _, s in ipairs({ { 220, 300 }, { 324, 576 }, { 500, 900 }, { 430, 300 }, { 860, 600 }, { 1366, 768 } }) do
    D.W, D.H, D.shape = s[1], s[2], T.DeckShape(s[1], s[2])
    local okP, why = pcall(D.Paint)
    ok(okP, "paints " .. page .. " " .. s[1] .. "x" .. s[2], why)
  end
end
-- THE FIRST DAY (Arn, 22 Nov: "build the infrastructure for the onboarding stuff ... put my tools in there but grayed out")
do
  local there = { BiSTools = "on", BiSHealing = "on", BiSGuild = "off" }              -- the rest: not installed
  local asked, turned, reloads, doors = 0, nil, 0, {}
  _G.C_AddOns = {
    IsAddOnLoaded = function(n) asked = asked + 1 return there[n] == "on", there[n] == "on" end,
    GetAddOnInfo = function(n)
      if not there[n] then return n, n, nil, false, "MISSING", "INSECURE" end
      return n, n, "words", there[n] == "on", there[n] == "off" and "DISABLED" or nil, "INSECURE"
    end,
    EnableAddOn = function(n) turned = n end,
  }
  _G.ReloadUI = function() reloads = reloads + 1 end
  _G.SlashCmdList = { BISHEALING = function(w) doors[#doors + 1] = "healing " .. w end, BISTOOLS = function(w) doors[#doors + 1] = "tools " .. w end }
  D.Hide()
  assert(loadfile("DeckApps.lua"))()
  assert(loadfile("DeckStore.lua"))() assert(loadfile("DeckStorePage.lua"))()
  D.page, D.skip = "home", 0
  D.W, D.H, D.shape = nil, nil, nil
  D.Store().portrait, D.Store().landscape, D.Store().welcomed, D.Store().shape = nil, nil, nil, nil
  D.defs["BiSBroken:bad"] = nil D.sorted = nil
  local mine = 0
  D.Register{ owner = "BiSProbe", key = "deck", name = "Probe", icon = "Pd", dev = true, order = 1, open = function() mine = mine + 1 end, badge = function() return 25 end }
  D.Show()
  -- NO WELCOME BY ITSELF (Arn, 24 Nov: "get rid the on board" - "just have a easy to read ui")
  ok(D.page == "home", "the first time ever: home, no welcome walk-through", D.page)
  local wc0
  for i = 1, count("card") do if find("card", i).c.text == "WELCOME" then wc0 = true end end
  ok(not wc0, "and no welcome card on home")
  -- NO WELCOME AT ALL (Arn, 25 Nov: "only leave the try deck, no more onboarding per app" - "remove the button"): no page,
  -- no way back to it
  ok(D.defs["BiSDeck:welcome"] == nil and D.Replay == nil and D.Welcome == nil, "no welcome page, no replay, no steps")
  -- EVERY PICTURE SAYS ITS OWN CROP (Arn's shot, 25 Nov: Rivals black, Social and BG zoomed, Party a cyan slash). A piece
  -- that showed a class circle cut from the class sheet, reused for an app icon, must not keep that corner.
  do
    local cut
    local pic = { SetTexCoord = function(_, a, b, c, d) cut = { a, b, c, d } end }
    local CLASS = { 0.25, 0.5, 0, 0.25 }
    D.Crop(pic, CLASS)
    ok(cut and cut[1] == 0.25 and cut[4] == 0.25, "a row's class circle: its corner of the sheet")
    D.Crop(pic)
    ok(cut[1] == D.ICON_CROP[1] and cut[2] == D.ICON_CROP[2] and cut[4] == D.ICON_CROP[4], "the same piece as an app icon: the whole icon again")
    cut = nil
    D.Crop(pic)
    ok(cut == nil, "and a repaint with nothing changed costs nothing")
  end
  D.frame.scripts.OnDragStart(D.frame) D.frame.scripts.OnDragStop(D.frame)
  tick(2)
  ok(D.page == "home", "dragging it opens nothing", D.page)
  local grip = D.frame.corner
  grip.scripts.OnMouseDown(grip) cx, cy = 5040, -140 tick(0.1) grip.scripts.OnMouseUp(grip)
  tick(2)
  ok(D.page == "home", "sizing it opens nothing either", D.page)
  ok(D.page == "home" and count("app") > 0, "home", D.page)
  D.Hide() D.Show()
  ok(D.page == "home", "it never opens by itself", D.page)
  -- the icons
  local function icon(name)
    D.page = "home" D.appSkip = nil D.Size(400, 760)
    for i = 1, count("app") do local w = find("app", i) if w.c.text == name or (w.a.text == name and w.c.text == "") then return w, i end end
  end
  local w1, at1 = icon("Healing")
  ok(w1 and w1.a.tone == "ink" and (w1.b.text or "") == "", "an addon you have: lit", w1 and w1.a.tone)
  -- (what is switched off or not here is in the STORE, not on home: Arn's picture of 25 Dec 2026, six gray words on a phone with two apps)
  ok(icon("Guild") == nil and icon("Gamba") == nil and icon("Nebbinator") == nil, "an addon you do not use is no word on home")
  D.Store().apps["BiSGuild:app"], D.Store().apps["BiSGamba:app"] = true, true
  local w2, at2 = icon("Guild") w1, at1 = icon("Healing")
  ok(w2 and w2.a.tone == "dim" and w2.b.text == "OFF" and at2 < at1, "switched off in the game's list: gray, and it says OFF (A to Z: Guild before Healing)", w2 and w2.b.text)
  local w3, at3 = icon("Gamba")
  ok(w3 and w3.a.tone == "dim" and w3.b.text == "GET" and at3 < at2, "not installed: gray, GET (Gamba before Guild)", w3 and w3.b.text)
  local w4, at4 = icon("Probe")
  ok(w4 and w4.a.tone == "dim" and w4.b.text == "25" and at4 > at1, "our own tool: gray, with its count, where its name puts it", w4 and (w4.b.text .. " " .. at4))
  click(w4)
  ok(mine == 1 and D.page == "home", "and one click opens it")
  click((icon("Healing")))
  ok(doors[1] == "healing options", "a lit addon's icon opens its own window", doors[1])
  click((icon("BiS>OS")))
  ok(doors[2] == "tools hub", "the hub", doors[2])
  _G.BiSGuildAPI = nil
  click((icon("Guild")))
  ok(D.page == D.STORE and find("big").a.text == "TURN ON" and find("kicker").a.text == "SWITCHED OFF", "off: its page in the store", find("kicker").a.text)
  click(find("big")) ok(reloads == 0 and find("big").a.text == "RELOAD NOW", "the first press only says what it takes", find("big").a.text)
  click(find("big"))
  ok(turned == "BiSGuild" and reloads == 1, "the second reloads")
  local a0 = asked
  D.Paint() D.Paint()
  ok(asked == a0, "what is installed is asked once", asked - a0)
  -- the addon the phone lives in is no app on it (24 Dec: its word only opened the phone you were looking at)
  do
    local was = D.defs["BiSTools:app"] D.defs["BiSTools:app"], D.sorted, D.HOST, D.appsIn = nil, nil, "BiSTools", nil D.Apps()
    ok(D.defs["BiSTools:app"] == nil and icon("BiS>OS") == nil and icon("Healing"), "no word for the phone itself")
    D.HOST, D.appsIn = nil, nil D.Apps() D.sorted = nil ok(D.defs["BiSTools:app"] and was, "a phone that lives elsewhere: it is one") D.Paint()
  end
  -- a long name beside a number: the number gives way before the word does
  do
    local w = { a = { GetStringWidth = function(s) return #(s.text or "") * s.size * 0.46 end }, b = { GetStringWidth = function(s) return #(s.text or "") * s.size * 0.5 end } }
    for _, t in pairs(w) do t.SetText = function(s, x) s.text = x end t.SetFont = function(s, _, px) s.size = px return true end t.SetTextColor = function() end t.SetJustifyH = function() end t.GetUnboundedStringWidth = t.GetStringWidth t.Show = function() end t.Hide = function() end end
    local function tile(name, num, wide) D.WordTile(w, { w = wide, h = 24 }, { id = "x", name = name, badge = num and function() return num end }, "on") return w.a.size, w.b.size, 8 + w.a:GetStringWidth() + 2 + w.b:GetStringWidth() + 6 end
    local a, b = tile("Health", 10, 76) ok(a == 12 and b == 11, "a short one: as it was", a .. " " .. b)
    a, b = tile("Nebbinator", 52, 76) local a9 = a local _, _, wide = tile("Nebbinator", 52, 76) ok(a9 >= 11 and b == 9 and wide <= 76, "a long one: the word stays, its number is smaller", a9 .. " " .. b .. " " .. wide)
  end
  -- an addon of ours without a door: its words, no error
  _G.SlashCmdList.BISHEALING = nil
  click((icon("Healing")))
  ok(D.page == "BiSHealing:app" and find("kicker").a.text == "ON", "no door: what it is")
  -- what is not here has its page in the store, and that is where its gray word goes away
  click(icon("Gamba"))
  local function row(name) for i = 1, count("row") do local w = find("row", i) if w.a.text:find("^" .. name) then return w end end end
  ok(D.page == D.STORE and row("On the home").pill.a.text == "ON" and find("title").a.text == "BiS Gamba" and find("kicker").a.text == "NOT INSTALLED" and find("big") == nil and find("text").a.text:find("search for BiS Gamba", 1, true), "not installed: its page in the store, and where to get it", find("text").a.text)
  click(row("On the home")) ok(D.Store().apps["BiSGamba:app"] == false, "a click hides it")
  ok(icon("Gamba") == nil and icon("Probe") ~= nil, "from home")
  D.StoreOpen("addon:BiSGamba") click(row("On the home"))
  ok(icon("Gamba") ~= nil and icon("Nebbinator") == nil, "and back, that one alone")
  for _, g in ipairs(D.SWITCHES) do for _, x in ipairs(g[2]) do ok(x[1] ~= "missing", "no switch for it any more") end end D.Store().apps["BiSGamba:app"] = nil
  -- a tool of ours that nobody gets in a store is in its list all the same, to hide it
  D.StoreOpen(nil, 2) ok(row("Probe") and not row("Store") and not row("Settings"), "every app is on the list, the phone's own words are not")
  -- NO FIRST-VISIT CARD (Arn, 24 Nov: "i hate when you click an app you gotta click the yellow buttons"): a page that
  -- still carries a tour opens straight to itself, the first time too
  D.Register{ owner = "BiSNew", key = "p", name = "New", order = 5, page = { tour = { { text = "One thing." }, { text = "Another." } }, rows = function() return { { text = "a row" } } end } }
  D.Open("BiSNew:p")
  ok(count("row") == 1 and count("steptext") == 0 and count("big") == 0, "a page's first time: the page itself, no yellow button")
  D.page = "home" D.Size(400, 760)
  -- an addon that hands in its own icon wins over the catalogue's
  ok(D.Register{ owner = "BiSGamba", key = "app", name = "Gamba!", open = function() end } and icon("Gamba!") ~= nil and icon("Gamba") == nil, "an addon's own icon wins")
  -- no catalogue on a client that cannot say
  for _, pg in ipairs({ "BiSDeck:store", "BiSGuild:app", "BiSNew:p" }) do
    for _, s in ipairs({ { 220, 300 }, { 324, 576 }, { 430, 300 }, { 1366, 768 } }) do
      D.page, D.W, D.H, D.shape = pg, s[1], s[2], T.DeckShape(s[1], s[2])
      local okP, why = pcall(D.Paint)
      ok(okP, "paints " .. pg .. " " .. s[1] .. "x" .. s[2], why)
    end
  end
  D.page = "home"
end

-- LIVE CARDS AND PULLING THEM OUT (Arn, 22 Nov: "they open farm app they click around in it it'll show up as a live card if it makes
-- sense if they just looks at it and exit they just took a peek ... drag it out and pin it to their screen ... they close it and
-- goes back to the phone, if they want to see more it opens the app on the phone")
do
  local over, down, guid, fired = false, true, "Player-1", {}
  _G.UnitGUID = function() return guid end
  _G.IsMouseButtonDown = function() return down end
  assert(loadfile("DeckPins.lua"))()
  local mob, stopped, n = nil, 0, 3
  local farm = D.Register{ owner = "BiSFarm", key = "farm", name = "Farm", icon = "Fa", order = 2,
    card = { when = "use", tick = true, alive = function() return mob ~= nil end, prio = function() return 6 end,
      lines = function() return { "FARM", "", mob, n .. " up", "good" } end,
      buttons = function() return { { word = "STOP", fn = function() mob = nil stopped = stopped + 1 end }, { word = "SPOTS", peek = true, fn = function() fired.spots = true end }, { word = "TARGET", macro = "/target x" } } end },
    page = { tabs = function() return { "MOBS", "SPOTS" } end,
      rows = function() return { { text = "Magra", act = { word = "farm", fn = function() mob = "Magra" end } }, { text = "Look", act = { word = "look", peek = true, fn = function() fired.look = true end } } } end,
      keys = function() return { { word = "NOTHING", fn = function() end } } end } }
  local def = D.defs["BiSFarm:farm"]
  D.Store().apps = {} D.Store().sw.guess = false D.SetTheme("dark") D.page = "home" D.Show() D.Flip("portrait") D.Size(300, 700)
  local function card(title) for i = 1, count("card") do local w = find("card", i) if w.c.text and w.c.text:find(title, 1, true) then return w end end end
  ok(not card("FARM"), "never opened: no card")
  D.Open("BiSFarm:farm") click(find("tab", 2)) click(find("tab", 1)) click(find("row", 2))
  click(find("back"))
  ok(fired.look and not card("FARM"), "opened, looked at, left: a peek, no card")
  mob = "Magra"                                             -- (farmed already, from the old window)
  D.Open("BiSFarm:farm") click(find("tab", 2)) click(find("row", 2)) click(find("back"))
  ok(not card("FARM"), "a peek while it runs: still no card")
  mob = nil
  D.Open("BiSFarm:farm") click(find("key")) click(find("back"))
  ok(not card("FARM"), "pressed something, but there is nothing to show: still none")
  D.Open("BiSFarm:farm") click(find("row", 1))
  ok(find("kicker").a.text:find("LIVE", 1, true), "used: the page says it is live", find("kicker").a.text)
  click(find("back"))
  ok(card("FARM") and card("FARM").a.text == "Magra" and card("FARM").b.text == "3 up", "used: it has a live card", card("FARM") and card("FARM").a.text)
  n = 2 tick(2)
  ok(card("FARM").b.text == "2 up", "its words follow the clock", card("FARM").b.text)
  guid = "Player-2" D.Paint()
  ok(not card("FARM"), "another character: not theirs")
  guid = "Player-1" D.Paint()
  ok(card("FARM"), "back: still live")
  -- nothing of a card covers another piece of it
  local function keysOf(kind) local out = {} for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == kind then out[#out + 1] = w end end return out end
  ok(#keysOf("cardout") >= 1 and #keysOf("cardend") == 1, "OUT on every card, x on the one you made live", #keysOf("cardout") .. " " .. #keysOf("cardend"))
  for _, kind in ipairs({ "cardout", "cardend" }) do for _, w in ipairs(keysOf(kind)) do ok(w.w >= 24 and w.h >= 22, "big enough to hit", w.w .. "x" .. w.h) end end
  -- x ends it
  click(keysOf("cardend")[1])
  ok(not card("FARM") and mob == "Magra", "x: the card goes, the farming does not")
  D.Open("BiSFarm:farm") click(find("row", 1)) click(find("back"))
  ok(card("FARM"), "used again: there again")
  -- POP OUT AS WHAT? (Arn, 24 Dec: "we just ask what kind of window they want iphone clone just enough space a small command bar"; DeckPins.lua)
  assert(loadfile("DeckWindows.lua"))() D.Paint()
  local id, F = "BiSFarm:farm", nil
  local function on(k, i) local n0 = 0 for _, x in ipairs(F.frame.pieces) do if x.shown and x.kind == k then n0 = n0 + 1 if n0 == (i or 1) then return x end end end end
  local function sheet(i) return D.askFrame.pieces[i + 2] end      -- (1 a phone, 2 just enough, 3 a bar)
  local w = card("FARM")
  cx, cy = 500, 400
  w.scripts.OnDragStart(w)
  F = D.winSurfs[id]
  ok(F and F.frame.shown and F.frame.isMoving and D.IsOut(id) and F.kind == "hug", "a card dragged: its app comes out under the mouse, just enough")
  ok(w.shown and w.kind == "card" and not D.asking, "the phone is not painted under the drag, nothing asked yet")
  F.frame.GetPoint = function() return "TOPLEFT", UIParent, "BOTTOMLEFT", 480, 420 end
  w.scripts.OnDragStop(w)
  ok(not F.frame.isMoving and D.Wins()[id].pos[4] == 420 and D.winHeld == nil, "let go: it stays there, kept")
  ok(not card("FARM") and not card("On your"), "the phone: no card of it, and no card that says so either")
  ok(D.asking and D.asking.win and D.askFrame.shown and D.askFrame.parent == F.frame and D.askFrame.pieces[1].a.text == "Keep Farm as", "and it asks, beside the window", D.askFrame.pieces[1].a.text)
  ok(sheet(1).a.text == "Phone" and sheet(2).a.text == "Just enough" and sheet(3).a.text == "Bar", "three kinds, in words") for i = 1, 3 do ok(sheet(i).w >= 60 and sheet(i).h >= 60 and sheet(i).mouse, "big enough to hit") end
  ok(D.KindKept(id) == nil, "nothing is remembered before you pick")
  click(sheet(3))
  ok(F.kind == "bar" and F.H == D.BAR.h and F.frame.h == D.BAR.h and not D.asking and not D.askFrame.shown and D.KindKept(id) == "bar", "a bar: one line, remembered", F.H)
  ok(on("barwords").a.text == "Magra" and on("barwords").b.text == n .. " up" and on("barkey").a.text == "STOP", "what matters, its number, its one key", on("barwords").a.text)
  ok(on("close") and on("kind") and not on("row") and not on("title") and not on("tab") and not F.frame.corner.shown and #F.frame.pieces >= 4, "and nothing else but the kind key and x")
  do -- nothing on it covers anything else, all of it inside
    local all = {} for _, x in ipairs(F.frame.pieces) do if x.shown then all[#all + 1] = x end end
    table.sort(all, function(a, b) return a.at[2] < b.at[2] end)
    for i, x in ipairs(all) do ok(x.at[3] >= 0 and x.at[3] + x.h <= F.H and x.at[2] + x.w <= F.W and (i == 1 or all[i - 1].at[2] + all[i - 1].w <= x.at[2]), "a bar's parts beside each other", x.kind) end
  end
  n = 5 D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) ok(on("barwords").b.text == "5 up", "it lives on its own beat", on("barwords").b.text)
  D.Hide() ok(F.frame.shown, "the phone shut: it stays") n = 4 D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) ok(on("barwords").b.text == "4 up", "and lives on")
  on("barwords").scripts.OnDragStart(on("barwords")) ok(F.frame.isMoving, "held anywhere on it, it goes along") on("barwords").scripts.OnDragStop(on("barwords")) ok(not F.frame.isMoving and not D.asking, "let go: asked once is enough")
  -- the key that goes round the kinds, and stays under the mouse
  D.Show() D.Size(300, 700)
  local at = { r = 900, t = 600 }
  F.frame.GetPoint = nil F.frame.GetRight = function() return at.r end F.frame.GetTop = function() return at.t end F.frame.GetLeft = function() return at.r - F.W end
  local set = F.frame.SetPoint F.frame.SetPoint = function(self, a, r, b, x, y) if a == "TOPRIGHT" then at.r, at.t = x, y end return set(self, a, r, b, x, y) end
  local function key() local k = on("kind") return at.r - F.W + k.at[2], at.t - k.at[3] end
  local x0, y0 = key()
  local went = {}
  for _ = 1, 6 do
    ok(on("kind").tip == "Make it: " .. D.KIND[D.KindNext(F.kind)]:lower() and on("kind").signs[D.KindNext(F.kind)].shown and not on("kind").signs[F.kind], "it shows what comes next", on("kind").tip)
    for _, x in ipairs(F.frame.pieces) do x.signs = x.kind == "kind" and x.signs or nil end
    click(on("kind")) went[#went + 1] = F.kind
    local x, y = key() ok(math.abs(x - x0) < 0.01 and math.abs(y - y0) < 0.01, "the key stays under the mouse", F.kind .. " " .. x - x0 .. " " .. y - y0)
    ok(D.KindKept(id) == F.kind and D.Wins()[id].kind == F.kind and D.surf == D.mainSurf, "and it is remembered")
    for _, x in ipairs(F.frame.pieces) do if x.shown and x.kind == "kind" then x.signs = nil end end D.WinPaint(id, true)
  end
  ok(table.concat(went, " ") == "phone hug bar phone hug bar", "a phone, just enough, a bar, and round again", table.concat(went, " "))
  D.WinKind(id, "phone")
  ok(F.W == 300 and F.H == 700 and not F.hug and not (F.frame.rim and F.frame.rim.shown) and not F.frame.corner.shown, "a phone: as big as the phone; an old look has no body, neither has it", F.W .. "x" .. F.H)
  ok(on("home") and on("kind") and on("close") and not on("gear") and not on("size") and not on("code") and not on("out") and #on("tab").a.text > 0 and on("row"), "its page, a home bar, no settings, nothing to pop out")
  D.Size(300, 640) D.WinPaint(id) ok(F.H == 640, "the phone made lower: its likeness too", F.H)
  D.SetTheme("glass") D.WinPaint(id, true) ok(F.frame.rim.shown and F.frame.edge.shown and D.frame.rim.shown, "in the new looks: with the phone's body")
  ok(on("pill") and not on("pill").act and on("clock") and not on("clock").act and not on("clock").mouse and not (on("status") and on("status").mouse) and on("title").at[3] > on("pill").at[3], "in the new looks: clock and pill, and they press nothing")
  ok(on("kind").at[2] + on("kind").w <= on("close").at[2] and on("title").at[2] + on("title").w <= on("kind").at[2] and on("kind").at[3] >= on("clock").at[3] + on("clock").h, "its two keys beside the title")
  do local gx, gy = key() for _ = 1, 3 do click(on("kind")) local x, y = key() ok(math.abs(x - gx) < 0.01 and math.abs(y - gy) < 0.01, "here too the key stays under the mouse", F.kind .. " " .. x - gx .. " " .. y - gy) end end
  for _, x in ipairs(F.frame.pieces) do if x.shown and x.at and x.at[3] < on("title").at[3] - 2 then ok(not x.act and not x.mouse, "nothing above its title can be pressed", x.kind) end end
  D.WinKind(id, "hug") ok(not F.frame.rim.shown and not F.frame.edge.shown and F.frame.corner.shown and F.hug, "just enough again: no body left on it") D.SetTheme("dark")
  F.frame.SetPoint, F.frame.GetRight, F.frame.GetTop, F.frame.GetLeft = nil, nil, nil, nil
  -- a size of your own outlives the other kinds
  D.Wins()[id].w, D.Wins()[id].h = 340, 390 F.W = nil D.WinPaint(id, true) D.WinKind(id, "bar") D.WinKind(id, "hug") ok(F.W == 340 and F.H == 390, "pulled at, made a bar, made a window: the size you gave it", F.W .. "x" .. F.H)
  D.Wins()[id].w, D.Wins()[id].h = nil, nil F.W = nil D.WinPaint(id, true)
  do -- ONE WIDTH (Arn, a bar wider than his phone: "lets keep this consistant to what ever size they have thier phone")
    D.WinKind(id, "bar") local w0, h0, look = D.W, D.H, D.worn
    for _, size in ipairs({ { 260, 462 }, { 352, 640 } }) do for _, theme in ipairs({ "dark", "glass" }) do
      D.SetTheme(theme) D.Size(size[1], size[2]) D.WinPaint(id)
      local seen = D.W + (theme == "glass" and 2 * D.Edge(true) or 0)
      ok(F.W == seen and F.frame.w == seen and F.H == D.BAR.h, "a bar: as wide as the phone you see, body and all", theme .. " " .. F.W .. " / " .. seen)
      local k, c, b = on("barkey"), on("close"), on("barwords") ok(b.w >= 60 and b.at[2] + b.w <= k.at[2] and k.at[2] + k.w <= on("kind").at[2] and c.at[2] + c.w <= F.W, "its words still have room", b.w)
      ok(b.b.px <= 12, "beside a key the number stands under its words", b.b.px)
      D.WinKind(id, "hug") ok(F.W == seen, "just enough: the same", F.W) D.WinKind(id, "phone") ok(F.W == D.W and F.H == D.H, "a phone: the same, its body stands round it", F.W) D.WinKind(id, "bar")
    end end
    D.WinKind(id, "hug") D.Wins()[id].w, D.Wins()[id].h = 340, 390 F.W = nil D.WinPaint(id, true) D.Size(300, 600) D.WinPaint(id) ok(F.W == 340 and F.H == 390, "one you pulled at keeps your size") D.Wins()[id].w, D.Wins()[id].h = nil, nil
    D.WinKind(id, "bar") D.Size(280, 600) D.WinPaint(id) ok(F.W == D.WinWide(), "pulled narrower, not lower: it follows", F.W)
    D.SetTheme("dark") D.Size(w0, h0) D.WinPaint(id, true)
  end
  -- a click on the bar's words = more of it
  D.WinKind(id, "bar") click(on("barwords")) ok(F.kind == "hug" and on("row") and D.KindKept(id) == "bar", "a click on its words: more of it, and a bar is still what you picked") D.WinKind(id, "bar")
  D.Open(id) ok(F.kind == "hug" and D.KindKept(id) == "bar", "the app asked for while it is a bar: more of it, never nothing") D.WinKind(id, "bar")
  -- a fight
  GAME.fight = true fire("PLAYER_REGEN_DISABLED")
  ok(F.frame.shown and (F.frame.alpha or 1) == 1 and F.frame.mouse and on("barwords").mouse and on("close").mouse, "a fight: as ever")
  ok(D.WinKind(id, "hug") and F.kind == "hug" and D.WinKind(id, "bar") and F.kind == "bar", "and it changes its kind")
  GAME.fight = false fire("PLAYER_REGEN_ENABLED") ok((F.frame.alpha or 1) == 1 and on("barwords").mouse, "after it: the same")
  -- nothing to say on its card: the page's own words, it never goes away by itself
  click(on("barkey")) ok(stopped == 1 and F.frame.shown and D.IsOut(id) and on("barwords").a.text == "Magra" and not (on("barkey") and on("barkey").a.text == "STOP"), "STOP: the card has nothing more to say, the bar says its page", on("barwords").a.text)
  click(on("close")) ok(not F.frame.shown and not D.IsOut(id), "x: back into the phone")
  -- asked once: from now on it comes out as you had it
  D.page = "home" D.Open(id) click(find("out")) ok(F.frame.shown and F.kind == "bar" and not D.asking and D.page == "home", "out again: a bar at once, nothing asked") D.WinClose(id)
  -- never asked: the question on the phone, from POP OUT
  D.KindKeep(id, nil) D.Open(id) click(find("out"))
  ok(D.asking and not D.asking.win and not D.IsOut(id) and D.askFrame.parent == D.frame and D.askFrame.pieces[1].a.text == "Pop Farm out as" and D.askFrame.w <= D.W, "POP OUT: it asks first", D.askFrame.pieces[1].a.text)
  ok(D.askFrame.level > D.frame.level + 8 and D.askFrame.level < D.LEVEL + 40, "over the page, under a window", D.askFrame.level)
  do local it = D.PadItems() ok(#it == 4, "the pad: its three kinds and x, nothing behind", #it) D.PadBack() ok(not D.asking and D.page == id, "B: not now, the page stays") end
  click(find("out")) click(D.askFrame.pieces[2]) ok(not D.asking and not D.askFrame.shown and not D.IsOut(id) and D.KindKept(id) == nil, "x: not now")
  click(find("out")) D.page = "home" D.Paint() ok(not D.asking and not D.askFrame.shown, "you went on: the question goes")
  D.Open(id) click(find("out")) D.Hide() ok(not D.asking, "the phone shut: too") D.Show() D.Open(id)
  click(find("out")) GAME.fight = true fire("PLAYER_REGEN_DISABLED") ok(D.asking and D.askFrame.shown, "a fight: the question stays") D.AskEnd() GAME.fight = false fire("PLAYER_REGEN_ENABLED")
  click(find("out")) click(sheet(1)) ok(F.frame.shown and F.kind == "phone" and D.page == "home" and D.KindKept(id) == "phone", "picked: out it comes as that, the phone is free")
  ok(D.PopOut(id) and F.frame.shown, "asked for again: its window answers") click(on("home")) ok(not D.IsOut(id), "its home bar: back into the phone") D.KindKeep(id, nil)
  -- a card's own OUT key asks too
  mob = "Magra" D.Used(def) D.page = "home" D.Paint() click(keysOf("cardout")[1]) ok(D.asking and not D.asking.win, "OUT on a card: it asks too") D.AskEnd()
  -- dropped on the phone = back
  w = card("FARM") w.scripts.OnDragStart(w) over = true D.frame.IsMouseOver = function() return over end w.scripts.OnDragStop(w)
  ok(not D.IsOut(id) and not F.frame.shown and not D.asking and card("FARM"), "dropped on the phone: back in it, nothing asked") over = false
  -- ANOTHER SCREEN TAKES IT (DeckScreen.lua, 25 Dec: "we could send apps from the phone to the laptop")
  assert(loadfile("DeckScreen.lua"))()
  do
    local there, seen, up, mouse, drawn, went = {}, true, true, false, 0, nil
    D.KindKeep(id, nil) D.Open(id) click(find("out")) ok(D.askFrame.h == 130 and not (D.askFrame.pieces[6] and D.askFrame.pieces[6].shown), "no other screen: three kinds, as ever", D.askFrame.h) D.AskEnd()
    ok(D.Screen{} == nil and D.Screen{ key = "x" } == nil, "a screen without a name or a take is none")
    local o = D.Screen{ key = "laptop", ask = "On the laptop", tip = "big", ready = function() return up end, take = function(i) there[i] = true end, has = function(i) return there[i] end,
      shows = function(i) return seen and there[i] end, front = function(i) if seen then went = i return true end end, under = function() return mouse end }
    click(find("out"))
    local p = D.askFrame.pieces[6]
    ok(D.askFrame.h == 168 and p.shown and p.a.text == "On the laptop" and p.w > 200 and #D.PadItems() == 5, "the laptop is there: one more line, the pad finds it", D.askFrame.h)
    up = false D.AskEnd() click(find("out")) ok(D.askFrame.h == 130 and not p.shown, "not ready: not offered") D.AskEnd() up = true
    click(find("out")) click(D.askFrame.pieces[6])
    ok(there[id] and not D.IsOut(id) and D.page == "home" and D.KindKept(id) == "laptop" and not D.asking, "picked: it is there, the phone is free, remembered")
    D.Open(id) ok(went == id and D.page == "home", "its word on the phone: brought forward there, not a second one") ok(D.Showing(id), "it is in front of your eyes")
    seen = false D.Open(id) ok(D.page == id, "that screen is away: the phone has it, as ever")
    there = {} click(find("out")) ok(there[id] and D.page == "home", "POP OUT again: straight there") there = {}
    up = false ok(D.KindKept(id) == nil, "the screen is gone: asked again") up = true
    D.Open(id) D.WinOut(id, nil, "hug") ok(D.HandOver(id, "laptop") and not D.IsOut(id) and there[id], "it was a window: shut, it is there now") there = {}
    D.page = "home" D.Paint() w = card("FARM") w.scripts.OnDragStart(w) mouse = true w.scripts.OnDragStop(w) ok(there[id] and not D.IsOut(id) and not D.asking, "dragged off the phone onto it: it lands there") mouse, there = false, {}
    GAME.fight = true fire("PLAYER_REGEN_DISABLED") ok(not D.HandOver(id, "laptop") and not there[id], "never in a fight") GAME.fight = false fire("PLAYER_REGEN_ENABLED")
    D.Open(id) find("out").hush() ok(D.asking, "a right-click on POP OUT asks again") D.AskEnd()
    -- a surface that draws itself
    local other
    local s = D.ScreenSurface(id, { draw = function(x) drawn = drawn + 1 ok(D.surf == x and D.page == id, "its own turn") end, open = function(i) other = i return true end })
    local n0 = D.paints D.On(s, D.Dirty, true) D.On(s, D.Paint) ok(drawn == 1 and D.paints == n0, "asked to paint: it draws itself, nothing of the phone's", drawn)
    D.On(s, D.Open, "BiSFarm:farm") ok(other == "BiSFarm:farm", "an app opened from there opens there")
    D.defs[id].tab = 1 D.On(s, function() D.defs[id].tab = 2 end) ok(D.defs[id].tab == 1 and s.tab == 2, "its tab is its own")
    o.take = function() error("broken") end D.Open(id) ok(not D.HandOver(id, "laptop") and D.page == id, "a screen that breaks: the app stays on the phone")
    D.screens = {} D.KindKeep(id, nil) D.page = "home" D.Paint()
  end
  -- a button let go that nobody told us about
  D.WinOut(id) F.frame.scripts.OnDragStart(F.frame) down = false D.winRoot.scripts.OnUpdate(D.winRoot, 0.1) ok(not F.frame.isMoving and D.winHeld == nil, "let go and never told: the drag ends") down = true D.WinClose(id)
  -- a card with no page: a bar, nobody is asked; and it stays when it has nothing to say
  local rideUp = true
  D.Register{ owner = "BiSRide", key = "ride", name = "Ride", order = 3, card = { prio = function() return rideUp and 5 or nil end, lines = function() return { "RIDES", "", "Boat", "0:58", "gold" } end } }
  local ride = "BiSRide:ride" D.PopOut(ride) F = D.winSurfs[ride]
  ok(F.frame.shown and F.kind == "bar" and not D.asking and on("barwords").a.text == "Boat" and on("barwords").b.text == "0:58" and not on("kind") and not on("barkey") and on("close"), "a card without a page: a bar at once, no kind key")
  rideUp = false D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) D.WinPaint(ride, true) ok(F.frame.shown and on("barwords").a.text == "Ride" and on("barwords").b.text == "", "nothing to say: it says its name", on("barwords").a.text) rideUp = true
  do -- what a bar says, in its order: the app's own words, its card, the picture's number, the first real row, a box, the page's words, its name
    local fn = function() end
    local function bar(page, m) m.title = m.title or "Thing" return D.BarOf({ key = "t", id = "T:t", name = "Thing", owner = "T", page = page }, m) end
    local b = bar({ bar = function() return { text = "Mine", right = "9" } end }, { big = { word = "GO", fn = fn }, rows = { { text = "row" } } })
    ok(b.text == "Mine" and b.right == "9" and b.button.word == "GO", "its own words, the page's big key")
    b = bar({}, { hero = { big = "43 yd", small = "Blood" }, rows = { { text = "row" } } }) ok(b.text == "Blood" and b.right == "43 yd", "the picture's number")
    b = bar({}, { hero = { art = "paint", big = "Title" }, rows = { { text = "HEAD", head = true }, { text = "Sound", sw = true }, { bubble = "them", text = "hi" }, { text = "Flask", right = "2", side = { word = "USE", fn = fn } } } })
    ok(b.text == "Flask" and b.right == "2" and b.button.word == "USE", "the first row that says something, with its key", b.text)
    b = bar({}, { rows = {}, boxes = { { "NEXT", 7, "gold" } } }) ok(b.text == "Thing, next" and b.right == "7", "else its first number", b.text)
    ok(bar({}, { text = "Nothing here. Go there, then come back." }).text == "Nothing here" and bar({}, { text = "Nothing here." }).text == "Nothing here", "a page that explains itself: one sentence")
    ok(bar({}, {}).text == "Thing" and bar({}, { big = { word = "OLD", old = true, fn = fn } }).button == nil, "else its name; the door to an old window is no key for a bar")
  end
  -- switched off, and the next login
  D.Off(true) ok(not F.frame.shown and D.winRoot.scripts.OnUpdate == nil, "the deck's tool off: nothing on the screen, nothing runs")
  D.Off(false) ok(F.frame.shown and D.winRoot.scripts.OnUpdate ~= nil, "on: back")
  F.frame:Hide() D.Hide() fire("PLAYER_LOGIN") ok(F.frame.shown and not D.frame.shown, "the next login: it is back, the phone stays closed")
  D.WinClose(ride) ok(D.winRoot.scripts.OnUpdate == nil, "nothing out: no beat")
  -- a card pinned before there were kinds: a bar where it stood, once
  D.Mine().pins = { [ride] = { "CENTER", "CENTER", 12, 34 }, [id] = {} } D.PinsPaint()
  ok(D.Mine().pins == nil and D.KindOf(ride) == "bar" and D.Wins()[ride].pos[4] == 34 and D.winSurfs[ride].kind == "bar" and D.KindOf(id) == "bar" and D.IsPinned(ride), "an old pinned card: a bar at its place")
  D.WinClose(ride) D.WinClose(id) D.PinBack(ride)
  D.defs[ride].page = { rows = function() return {} end } D.Show() mob = nil
  ok(secureMade == 0, "still nothing secure", secureMade)
  -- when a card may come: the app's page in the store
  D.Show() D.StoreOpen("BiSRide:ride") D.Size(400, 760)
  local function row(name) for i = 1, count("row") do local x = find("row", i) if x.a.text == name then return x end end end
  local function pick(word) for i = 1, count("seg") do local x = find("seg", i) if x.a.text == word then click(x) return true end end end
  local function lit(word) for i = 1, count("seg") do local x = find("seg", i) if x.a.text == word then return x.lit end end end
  ok(row("Its live card") and lit("By itself") and lit("Auto"), "its live card: when it may come, how large")
  ok(pick("Never") and lit("Never") and not row("The card's size"), "a press: never")
  D.page = "home" D.Paint() ok(not card("RIDES"), "and it is gone")
  D.StoreOpen("BiSRide:ride") pick("After use") ok(lit("After use") and D.Store().cardWhen["BiSRide:ride"] == "use", "after use") pick("By itself") ok(lit("By itself") and D.Store().cardWhen["BiSRide:ride"] == nil, "and by itself again")
  -- a long time
  mob = "Magra" D.Used(def) ok(D.IsLive(def), "live")
  GAME.now = GAME.now + D.LIVE_KEEP + 10
  ok(not D.IsLive(def), "half a day later: not any more")
  -- - and + on a row
  local val = 5
  D.Register{ owner = "BiSStep", key = "s", name = "Step", page = { rows = function() return { { text = "radius", right = tostring(val), less = { word = "-", fn = function() val = val - 1 end }, more = { word = "+", fn = function() val = val + 1 end } } } end } }
  D.Open("BiSStep:s")
  click(find("plus")) click(find("plus")) click(find("less"))
  ok(val == 6 and find("row").b.text == "6", "- and +", val)
  ok(find("less").w >= 24 and find("plus").w >= 24, "big enough")
  -- a tool that is off is in the store, not on home; asked for, that is where you come
  local toolOn, keepF = false, D.setFrom
  D.setFrom = {} D.SettingsFrom("BiSQuiet", function() return { { key = "q", name = "Quiet", about = "It is quiet.", on = function() return toolOn end, set = function(v) toolOn = v end, app = function() return "BiSQuiet:q" end } } end)
  D.Register{ owner = "BiSQuiet", key = "q", name = "Quiet", order = 1, quietOff = true, about = "It is quiet.", state = function() return toolOn and "on" or "off" end, turnOn = { word = "TURN ON", fn = function() toolOn = true end }, page = { rows = function() return {} end } }
  D.Mine().shop = { ready = true }
  D.page = "home" D.Paint()
  local function icon(name) for i = 1, count("app") do if find("app", i).c.text == name or find("app", i).a.text == name then return true end end end
  ok(not icon("Quiet"), "off: not on home")
  D.Open("BiSQuiet:q") ok(D.page == D.STORE and find("title").a.text == "Quiet" and find("big").a.text == "GET", "opened all the same: its page in the store, GET", find("title").a.text)
  click(find("big")) ok(toolOn and find("big").a.text == "OPEN", "GET: it is on, the key says OPEN") click(find("big")) ok(D.page == "BiSQuiet:q", "and opens it", D.page)
  D.page = "home" D.Paint() ok(icon("Quiet"), "on: on home")
  D.setFrom, D.setList, D.Mine().shop = keepF, nil, nil
  for _, id in ipairs({ "BiSFarm:farm", "BiSRide:ride", "BiSStep:s", "BiSQuiet:q" }) do D.defs[id] = nil end
  D.sorted = nil D.page = "home"
end

-- THE SIGNS (Arn, 22 Nov: "the signal strength does something WiFi guild communication battery something n else")
do
  local net = { 10, 20, 35, 42 }
  local lib = { enabled = true, peers = {}, vers = {} }
  function lib:Enabled() return self.enabled end
  local locked, rest, xpMax, xpRest, level, worn = false, false, 10000, 7500, 31, { [1] = { 80, 100 }, [5] = { 45, 50 } }
  local gearAsks = 0
  _G.GetNetStats = function() return net[1], net[2], net[3], net[4] end
  _G.GetFramerate = function() return 59.6 end
  _G.C_ChatInfo = { InChatMessagingLockdown = function() return locked end }
  _G.UnitXPMax = function() return xpMax end
  _G.GetXPExhaustion = function() return xpRest end
  _G.UnitLevel = function() return level end
  _G.GetMaxPlayerLevel = function() return 60 end
  _G.GetInventoryItemDurability = function(slot) gearAsks = gearAsks + 1 local g = worn[slot] if g then return g[1], g[2] end end
  _G.C_Container = { GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end, GetContainerNumFreeSlots = function(b) return b == 0 and 4 or 0, 0 end }
  _G.IsResting = function() return rest end
  assert(loadfile("DeckStatus.lua"))()
  do -- AN ARROW, A PICTURE, HOW FAR (25 Dec 2026, the farm arrow and the shop's ticket in the bar), AND A WINDOW OF THE GAME TO STAND AT
    D.Show() local F
    local function on(k, i) local n0 = 0 for _, x in ipairs(F.frame.pieces) do if x.shown and x.kind == k then n0 = n0 + 1 if n0 == (i or 1) then return x end end end end
    local rad, says, pressed, kinds = 1, nil, 0, {}
    says = { text = "Lion", right = "43 yd", turn = function() return rad end, arrow = "Arr", pic = "Skull", coords = { 0, 1, 0, 1 }, frac = 0.5 }
    D.Register{ owner = "BiSBar", key = "b", name = "Bar", order = 90, page = { fight = function(kind) kinds[#kinds + 1] = kind or "phone" return kind == "bar" end,
      bar = function() return says end, big = function() return { word = "BIG", fn = function() pressed = pressed + 1 end } end, rows = function() return { { text = "row" } } end } }
    local b = "BiSBar:b" D.WinOut(b, nil, "bar") F = D.winSurfs[b]
    local a, p, t = on("barpic"), on("barpic", 2), on("barwords")
    local arr = a.signs.arrow arr.t.SetRotation = function(self, r) self.rot = r end arr.rad = nil arr.scripts.OnUpdate(arr, 1)
    ok(arr.shown and arr.t.tex == "Arr" and arr.t.rot == 1 and arr.t.alpha ~= 0.35 and p.pic.shown and p.pic.tex == "Skull", "an arrow and a picture at its left", tostring(arr.t.tex) .. " " .. tostring(arr.t.rot))
    ok(a.at[2] >= 0 and a.at[2] + a.w <= p.at[2] and p.at[2] + p.w <= t.at[2] and t.w >= 60 and a.at[3] >= 0 and a.at[3] + a.h <= F.H, "beside each other, its words after them", t.w)
    ok(on("barkey").a.text == "BIG", "no key of its own: the page's big one")
    ok(t.bits and t.bits[1] and t.bits[1].shown and t.bits[2].shown and math.abs(t.bits[2].w / t.bits[1].w - 0.5) < 0.01, "how far: half the line", t.bits[2].w)
    rad = 2 arr.scripts.OnUpdate(arr, 0.01) ok(arr.t.rot == 1, "not every frame") arr.scripts.OnUpdate(arr, 0.05) ok(arr.t.rot == 2, "20 times a second it turns", arr.t.rot)
    rad = nil arr.scripts.OnUpdate(arr, 0.06) ok(arr.t.alpha == 0.35, "it cannot say: faint") rad = 3 arr.scripts.OnUpdate(arr, 0.06) ok(arr.t.alpha == 1 and arr.t.rot == 3, "and back")
    GAME.fight = true fire("PLAYER_REGEN_DISABLED") ok(F.frame.alpha == 1 and kinds[#kinds] == "bar", "a page that stays in a fight as a bar only: it is told the kind") GAME.fight = false fire("PLAYER_REGEN_ENABLED")
    says = { text = "Lion", button = false } D.WinPaint(b, true) ok(not on("barpic") and not on("barkey") and not (arr.shown and a.shown) and not (t.bits[1].shown and t.shown), "none of it any more: gone, and `button = false` is no key")
    D.WinKind(b, "hug") GAME.fight = true fire("PLAYER_REGEN_DISABLED") ok(F.frame.strata == D.FIGHT_STRATA, "as a window it steps back, under the bars") GAME.fight = false fire("PLAYER_REGEN_ENABLED")
    do -- a picture that was rolling up when its window became a bar
      local pg = D.defs[b].page pg.hero = function() return { art = "paint", file = "Interface\\x", iw = 100, ih = 100, big = "A picture" } end
      D.WinKind(b, "bar") local s = D.winSurfs[b] ok(s.roll, "(its page has a picture)") s.roll = { page = b, at = 0, k = 0, to = 1, t0 = GetTime() }
      local p = D.paints for _ = 1, 20 do D.winRoot.scripts.OnUpdate(D.winRoot, 0.01) end ok(D.paints - p <= 1 and not s.roll, "a bar rolls no picture: no paint between its beats", D.paints - p) pg.hero = nil D.WinKind(b, "hug")
    end
    -- the window of the game
    local g = { shown = true, l = 100, b = 300, t = 700 }
    function g:IsShown() return self.shown end function g:GetEffectiveScale() return 1 end function g:GetLeft() return self.l end function g:GetBottom() return self.b end function g:GetTop() return self.t end
    ok(D.Beside(b, g) == false and F.kind == "hug", "out as something bigger: left alone") D.WinClose(b)
    D.KindKeep(b, nil) D.page = b D.Paint()
    local scale = F.frame.GetEffectiveScale F.frame.GetEffectiveScale = function() return 2 end
    ok(D.Beside(b, g) and F.frame.shown and F.kind == "bar" and D.page == "home" and D.KindKept(b) == nil, "a window opens: its bar comes out, nothing is remembered of it")
    local function at() local q = F.frame.pts[#F.frame.pts] return q[1], q[4], q[5] end
    local a1, x1, y1 = at() ok(a1 == "TOPLEFT" and x1 == 50 and y1 == 144, "right under it, in the bar's own scale", tostring(x1) .. " " .. tostring(y1))
    g.l = 200 D.WinPaint(b) x1 = select(2, at()) ok(x1 == 100, "it is moved: the bar goes along", x1)
    g.b = 20 D.WinPaint(b) ok(select(3, at()) == 356 + D.BAR.h, "no room under it: over it", select(3, at()))
    ok(D.Beside(b, g) and D.Wins()[b].pos == nil, "asked again: the same; that place is not kept")
    ok(D.Beside(b) and not D.IsOut(b) and not F.frame.shown and D.page == b, "shut: home again, the page you had in front of you")
    ok(D.Beside(b) == false, "and nothing to end twice")
    D.page = "home" D.Beside(b, g) D.Beside(b) ok(D.page == "home", "it was not in front: neither is it now")
    D.Beside(b, g) g.shown = false D.WinPaint(b) ok(not D.IsOut(b) and not D.beside[b], "gone and nobody told: it sees for itself") g.shown = true
    D.Beside(b, g) click(on("close")) ok(not D.IsOut(b) and D.Beside(b, g) and not D.IsOut(b), "put away by its x: not again for this one") ok(D.Beside(b) and D.page == "home" and D.Beside(b, g) and D.IsOut(b), "the next one: again") D.Beside(b)
    D.Beside(b, g) D.WinTake(b) D.WinDrop() local was = select(2, at()) g.l = 300 D.WinPaint(b) ok(D.IsOut(b) and select(2, at()) == was, "held somewhere else: it stays there") D.Beside(b) ok(not D.IsOut(b), "till the end") g.l = 200
    D.WinOut(b, nil, "bar") D.Wins()[b].pos = { "CENTER", "CENTER", 7, 8 } D.Beside(b, g) D.WinKind(b, "hug") ok(D.Wins()[b].pos[3] == 7, "made bigger while it stands there: your own place is still yours", D.Wins()[b].pos[3]) D.Beside(b) D.WinClose(b) D.KindKeep(b, nil)
    D.Beside(b, g) D.beside[b] = nil D.WinPaint(b) ok(not D.IsOut(b), "a /reload in the middle: no bar is left over")
    D.WinOut(b, nil, "bar") D.Wins()[b].pos = { "CENTER", "CENTER", 7, 8 } D.Beside(b, g) ok(select(2, at()) == 100 and D.Wins()[b].pos[3] == 7, "one that is out already goes there") D.Beside(b) ok(D.IsOut(b) and select(2, at()) == 7, "and back to its own place", select(2, at()))
    D.WinClose(b) GAME.fight = true fire("PLAYER_REGEN_DISABLED") ok(D.Beside(b, g) == false and not D.IsOut(b), "what comes by itself waits for the end of a fight") GAME.fight = false fire("PLAYER_REGEN_ENABLED")
    F.frame.GetEffectiveScale = scale
  end
  _G.LibBiSComm = lib
  ok(D.Bars(30) == 4 and D.Bars(120) == 3 and D.Bars(250) == 2 and D.Bars(900) == 1 and D.Bars(nil) == 0, "signal: fewer bars, slower")
  ok(D.Ping() == 42, "the worse of home and world", D.Ping())
  ok(D.Arcs(D.Net()) == 1, "WiFi: on, nobody heard: one arc")
  lib.peers["Moo"] = {} lib.vers["Moo"] = {} lib.vers["Sue"] = {}
  ok(D.Net().n == 2 and D.Arcs(D.Net()) == 2, "two heard, nobody counted twice", D.Net().n)
  lib.vers["A"], lib.vers["B"] = {}, {}
  ok(D.Arcs(D.Net()) == 3, "four: all of it")
  locked = true ok(D.Net().state == "paused", "a chat lockdown: paused") locked = false
  lib.enabled = false ok(D.Net().state == "off" and D.Arcs(D.Net()) == 0, "switched off") lib.enabled = true
  _G.LibBiSComm = nil ok(D.Net().state == "none", "no library") _G.LibBiSComm = lib
  local b = D.Battery(false)
  ok(b.kind == "rested" and b.pct == 50 and not b.low and not b.charging, "battery while leveling: rested XP, 100 = a level and a half", b.kind .. " " .. tostring(b.pct))
  ok(D.Battery(true).charging, "resting: it charges")
  xpRest = nil ok(D.Battery(false).pct == 0 and not D.Battery(false).low, "no rested XP: empty, and that is no alarm") xpRest = 7500
  level = 60 ok(D.Battery(false).kind == "gear" and D.Battery(false).pct == 80, "top level: the worst piece of gear", D.Battery(false).pct) level = 31
  worn[5] = { 5, 50 } ok(D.Battery(false).kind == "rested", "(gear is asked again only when the game says it changed)")
  fire("UPDATE_INVENTORY_DURABILITY")
  ok(D.Battery(false).kind == "gear" and D.Battery(false).pct == 10 and D.Battery(false).low, "gear about to break always wins, low", D.Battery(false).pct)
  worn[5] = { 45, 50 } fire("UPDATE_INVENTORY_DURABILITY")
  local asks = gearAsks D.Status() local once = gearAsks - asks D.Status() ok(gearAsks - asks == once, "then not asked again", gearAsks - asks)
  -- hidden answers are no answers
  local keepNet = _G.GetNetStats
  local sec = {}
  _G.issecretvalue = function(v) return v == sec end
  _G.GetNetStats = function() return sec, sec, sec, sec end
  ok(D.Ping() == nil and D.Bars(D.Ping()) == 0, "a hidden ping: no bars, no error")
  _G.GetNetStats = keepNet _G.issecretvalue = nil
  -- drawn
  D.SetTheme("dark") D.Store().sw = {} D.page = "home" D.Show() D.Flip("portrait") D.Size(260, 462)
  local w = find("status")
  ok(w and w.act and w.tip:find("Connection 42 ms", 1, true) and w.tip:find("4 heard", 1, true) and w.tip:find("Rested XP 50%", 1, true), "the signs, and their words", w and w.tip)
  ok(w.a.text == "50", "the battery's number", w.a.text)
  local function lit(i) return w.bits[i].r > 0.8 end
  ok(lit(1) and lit(4), "four bars lit")
  net[4] = 250 D.Paint() ok(lit(2) and not lit(3), "slower: two")
  net[4] = 42
  for _, t in pairs(w.bits) do if t.shown then ok(t.pts[1][4] >= 0 and t.pts[1][4] + t.w <= w.w and -t.pts[1][5] >= 0 and -t.pts[1][5] + t.h <= w.h, "a sign stays inside its place", t.pts[1][4] .. " " .. t.w) end end
  for _, t in pairs(w.lines) do if t.shown then ok(t.from[1] >= 0 and t.to[1] <= w.w and -t.from[2] >= 0 and -t.from[2] <= w.h, "an arc too") end end
  local struck = w.lines[13]
  ok(not (struck and struck.shown), "WiFi on: no stroke")
  lib.enabled = false D.Paint() ok(w.lines[13].shown, "off: a stroke through it") lib.enabled = true D.Paint() ok(not w.lines[13].shown, "and gone again")
  do -- a sign of an app's own by the clock (Arn, 24 Dec: a linked phone, as his phone's hotspot shows it)
    local words, hit, rest = "Linked with Test Friend", 0, _G.IsResting
    local none = find("mark") D.StatusMark("x", { art = "link", tip = function() return words end, fn = function() hit = hit + 1 end })
    for _, look in ipairs({ "dark", "glass" }) do for _, bed in ipairs({ false, true }) do
      D.SetTheme(look) D.Size(260, 462) _G.IsResting = function() return bed end D.Paint()
      local k, c = find("mark"), find("clock")
      ok(k and k.bits[31].tex == "link" and k.bits[31].shown and k.tip == words and k.bits[31].pts[1][4] + 15 <= k.w, "the sign stands there, " .. look, k and k.tip)
      for _, x in ipairs(D.frame.pieces) do if x.shown and x ~= k and (x.kind == "clock" or x.kind == "pill" or x.kind == "grip" or x.kind == "status") then
        local l, r = k.pts[1][4], k.pts[1][4] + k.w
        ok(x.pts[1][4] >= r - 0.01 or x.pts[1][4] + x.w <= l + 0.01, "clear of the " .. x.kind .. ", " .. look .. (bed and ", resting" or ""), x.pts[1][4] .. " " .. x.w .. " / " .. l) end end
      ok(not bed or c.bits[21].shown, "the bed too")
    end end
    find("mark").act() ok(hit == 1, "a click is the app's")
    words = nil D.Paint() ok(not none and not find("mark"), "nothing to say: no sign") words = "x"
    D.Store().sw.signs = false D.Paint() ok(not find("mark"), "the signs switched off: this one too") D.Store().sw.signs = nil
    D.StatusMark("x", { art = "link", tip = function() error("boom") end }) D.Paint() ok(not find("mark"), "an app that breaks: no sign, no error")
    ok(not D.StatusMark("x", nil) and not D.MarkNow(), "taken away") _G.IsResting = rest D.SetTheme("dark") D.Paint()
  end
  do -- an app out as a second phone: the same signs, and they press nothing (DeckPins.lua)
    D.Register{ owner = "BiSSig", key = "a", name = "Signs", page = { rows = function() return { { text = "x" } } end } }
    D.SetTheme("glass") D.WinOut("BiSSig:a", nil, "phone") local st
    for _, x in ipairs(D.winSurfs["BiSSig:a"].frame.pieces) do if x.shown and x.kind == "status" then st = x end end
    ok(st and st.a.text == "50" and not st.act and not st.mouse and find("status").act, "a second phone: the signs are there, only the real one's can be pressed")
    D.WinClose("BiSSig:a") D.defs["BiSSig:a"], D.sorted = nil, nil D.SetTheme("dark") D.page = "home" D.Paint()
  end
  local ck = find("clock")
  ok(not (ck.bits and ck.bits[21] and ck.bits[21].shown), "not resting: no bed")
  rest = true D.Paint() ok(find("clock").bits[21].shown and find("status").tip:find("Resting", 1, true), "resting: the bed, and it says so") rest = false
  -- the page
  click(find("status"))
  ok(D.page == "BiSDeck:status" and find("title").a.text == "Status" and count("box") == 0, "a click: the Status page, each thing said once", D.page)
  D.Size(300, 700)
  local function row(name) for i = 1, count("row") do local x = find("row", i) if x.a.text == name then return x end end end
  ok(row("Connection").b.text == "42 ms" and row("Frames a second").b.text == "60" and row("Free bag slots").b.text == "4 (25%)" and row("BiS network").b.text == "4 heard" and row("Moo").b.text == "in your group" and row("Sue").b.text == "heard", "in words and numbers", row("Free bag slots").b.text)
  click(row("Battery shows")) ok(D.BatteryPick() == "rested") click(row("Battery shows")) ok(D.BatteryPick() == "gear" and find("status").a.text == "80", "Battery shows: your pick", find("status").a.text)
  click(row("Battery shows")) ok(D.BatteryPick() == "bags" and find("status").a.text == "25", "bags") click(row("Battery shows")) ok(D.BatteryPick() == "auto" and D.Store().battery == nil, "auto again")
  click(find("status")) ok(D.page == "home", "again: home")
  for i = 1, count("app") do ok(find("app", i).c.text ~= "Status" and find("app", i).a.text ~= "Status", "no icon of its own") end
  -- a piece used for something else keeps no sign
  D.Store().sw.signs = false D.Paint()
  local left = 0
  for _, p in ipairs(D.frame.pieces) do if p.kind ~= "status" and p.kind ~= "clock" then for _, t in pairs(p.bits or {}) do if t.shown and p.shown then left = left + 1 end end for _, t in pairs(p.lines or {}) do if t.shown and p.shown then left = left + 1 end end end end
  ok(not find("status") and left == 0, "switched off: gone, nothing left behind", left)
  D.Store().sw.signs = nil D.Paint()
  local made0 = #made D.Paint() ok(#made == made0, "painted again: nothing new is made", #made - made0)
  -- read aloud
  local spoke
  _G.C_VoiceChat = { SpeakText = function(_, words) spoke = words end }
  D.Store().easy = { speak = true } D.spoken = nil
  w = find("status") w.scripts.OnEnter(w)
  ok(spoke and spoke:find("Connection 42 ms", 1, true), "read aloud: what they mean", spoke)
  D.Store().easy = {}
  -- the clock and the signs move on by themselves
  net[4] = 130 for _ = 1, 11 do tick(1.01) end
  ok(find("status").tip:find("130 ms", 1, true), "looked at again every ten seconds", find("status").tip)
  _G.LibBiSComm = nil
  _G.IsResting = function() return GAME.resting end
end

-- THE PUBLIC DOOR (Arn, 22 Nov: "We make the api public if people want to put their own information into their phone. It's like
-- curseforge inside wow forever")
do
  local here = { MyAddon = true, Other = true, Greedy = true }
  _G.C_AddOns = { IsAddOnLoaded = function(n) return here[n] or n == "BiSTools" end, GetAddOnInfo = function(n) return n, n, "", here[n] and true or false, not here[n] and "MISSING" or nil end, EnableAddOn = function() end }
  assert(loadfile("DeckAPI.lua"))()
  local A = BiSDeckAPI
  ok(A.major == 1 and A.version == 4, "BiSDeckAPI major 1")
  local pressed2 = 0
  local theirs = { key = "main", name = "My |cffff0000Addon|r", icon = "Mya", about = "It counts.", dev = true, hidden = true, order = 1, store = function() error("no") end, state = function() return "off" end,
    card = { when = "news", prio = function() return 99 end, lines = function() return { "MINE", "", "Forty two", "42", "gold" } end, buttons = function() return { { word = "GO", fn = function() end }, { word = "CAST", spell = "Fireball" } } end },
    page = { tabs = function() return { "A", "B" } end, rows = function(tab) return { { text = "row " .. tab, right = "x", act = { word = "go", fn = function() pressed2 = pressed2 + 1 end } }, { text = "m", act = { word = "m", macro = "/say hi" } }, "junk", 5 } end,
      boxes = function() return { { "N", 42, "gold" }, { "B", 1, "hotpink" } } end, big = function() return { word = "CAST", macro = "/cast x" } end, text = function() return "Hello\nthere |TInterface\\Icons\\x:0|t" end } }
  local app, why = A.Register("MyAddon", theirs)
  ok(app and app.Dirty and app:Added() == false, "another addon's app, handed in", tostring(why))
  local def = D.defs["MyAddon:main"]
  ok(def.guest and def.name == "My Addon" and def.icon == "My" and not def.dev and not def.hidden and not def.store and not def.state and def.order == 500, "only the fields we know, cut and plain", def.name .. "/" .. tostring(def.icon))
  local function why2(...) return select(2, A.Register(...)) end
  ok(why2("NotHere", theirs) == "addon" and why2("BiSTools", theirs) == "ours" and why2("BiSEvil", theirs) == "addon", "not a loaded addon, or one of ours: refused")
  here.BiSEvil = true ok(why2("BiSEvil", theirs) == "ours", "nor anything that calls itself BiS")
  ok(why2("MyAddon", { key = "a b", name = "x", page = {} }) == "key" and why2("MyAddon", { key = "ok", page = {} }) == "name" and why2("MyAddon", { key = "ok", name = "x" }) == "page" and why2("MyAddon", nil) == "key", "wrong: why")
  ok(A.Register("Greedy", { key = "a", name = "A", page = {} }) and A.Register("Greedy", { key = "b", name = "B", page = {} }) and why2("Greedy", { key = "c", name = "C", page = {} }) == "too many", "two apps at most")
  ok(A.Register("Greedy", { key = "a", name = "A2", page = {} }), "one again: in its place")
  do -- its bar (version 4): only what may stand there
    local says = { text = "|cffff0000Fish|r near", right = "12 yd", ink = "hotpink", button = { word = "GO", fn = function() end, macro = "/say hi" }, turn = function() return 1 end, arrow = "C:/x", frac = 0.5, pic = "x", hot = true }
    local g = A.Register("Other", { key = "bar", name = "Net Bar", page = { bar = function() return says end } }) local d = D.defs["Other:bar"]
    local v = d.page.bar()
    ok(v.text == "Fish near" and v.right == "12 yd" and v.ink == nil and v.button.word == "GO" and not v.button.macro and v.turn() == 1 and not v.arrow and v.frac == 0.5 and not v.pic and not v.hot, "a guest's bar: words, a key, an arrow, how far")
    says.arrow, says.button, says.ink = "Interface\\AddOns\\NetLog\\a", false, "gold" v = d.page.bar() ok(v.arrow == says.arrow and v.button == false and v.ink == "gold", "its own arrow, and no key when it says so") says = nil ok(d.page.bar() == nil, "nothing said: the page speaks")
    local w = { IsShown = function() return true end } ok(g:Beside(w) == false and g:Beside("x") == false and g:Beside() == false, "beside a window: not before you have it")
    D.defs["Other:bar"] = nil
  end
  -- not on the deck until ADD
  D.SetTheme("dark") D.Store().sw = {} D.Store().apps = {} D.page = "home" D.Show() D.Flip("portrait") D.Size(400, 760)
  local function icon(name) for i = 1, count("app") do local w = find("app", i) if w.c.text == name or (w.a.text == name and w.c.text == "") then return w end end end
  local function card(title) for i = 1, count("card") do local w = find("card", i) if w.c.text and w.c.text:find(title, 1, true) then return w end end end
  ok(not icon("My Addon") and not card("MINE") and app:Open() == false, "not on home until ADD, no card, and it cannot open itself")
  D.StoreOpen(nil, 2)
  local function row(s) for i = 1, count("row") do local x = find("row", i) if x.a.text:find(s, 1, true) then return x end end end
  local function key(r) for i = 1, count("side") do local x = find("side", i) if math.abs(x.pts[1][5] - r.pts[1][5]) < r.h and x.pts[1][5] <= r.pts[1][5] then return x end end end
  ok(row("My Addon") and row("My Addon").c.text:find("^From MyAddon") and key(row("My Addon")).a.text == "GET", "in the store: whose it is, GET", row("My Addon") and row("My Addon").c.text)
  _G.LibBiSComm = { vers = { Moo = { addons = { BiSGamba = "1" } }, Sue = { addons = { BiSGamba = "1" } } } } D.storeS.words = "gamba" D.Paint() click(row("BiS Gamba"))
  ok(row("2 players you met"), "and how many you heard have it") _G.LibBiSComm = nil click(find("back")) ok(row("BiS Gamba") and not row("My Addon"), "back: what you looked for is still there") D.storeS.words = nil D.Paint()
  click(key(row("My Addon")))
  ok(key(row("My Addon")).a.text == "OPEN" and app:Added(), "a click gets it")
  D.page = "home" D.Paint()
  ok(icon("My Addon") and card("MINE"), "on home, with its card")
  local rank = {} for i = 1, count("card") do rank[find("card", i).c.text] = i end
  for _, c in ipairs(D.Cards()) do if c.def.guest then ok(c.p == A.PRIO, "its card never outranks: prio 5 at most", c.p) end end
  ok(app:Open() and find("title").a.text == "My Addon" and find("kicker").a.text == "FROM MYADDON", "its page says whose it is", find("kicker").a.text)
  ok(count("row") == 2 and find("row", 2).act == nil and find("big") == nil and find("box", 2).a.tone == "ink", "no macro, no big cast, no colour of its own, no junk", count("row"))
  ok(find("text").a.text == "Hello there ", "words: one line, no pictures in them", "[" .. tostring(find("text").a.text) .. "]")
  click(find("row", 1)) ok(pressed2 == 1, "its own button works")
  for _, b in ipairs(def.card.buttons()) do ok(b.word == "GO", "a spell is not a button here", b.word) end
  theirs.name = "Changed" theirs.page.rows = nil D.Paint() ok(count("row") == 2 and def.name == "My Addon", "changing their table later changes nothing")
  -- it breaks: parked, said with its own name, the rest goes on
  A.Register("Other", { key = "x", name = "Broken", page = { rows = function() error("theirs") end }, card = { when = "news", lines = function() error("theirs too") end } })
  D.SetAdded(D.defs["Other:x"], true)
  local before2 = #said
  D.page = "home" for _ = 1, 5 do D.Paint() end
  ok(D.defs["Other:x"].parked and said[before2 + 1] and said[before2 + 1]:find("Other", 1, true), "it breaks: parked, named", said[before2 + 1])
  D.StoreOpen(nil, 2) ok(row("Broken").b.text == "STOPPED", "the STORE says so")
  -- removed
  click(row("My Addon")) ok(row("Made by MyAddon, not by BiS"), "its page says whose it is") click(row("Take it off")) D.page = "home" D.Paint()
  ok(not icon("My Addon") and not card("MINE") and not app:Added(), "a click removes it")
  for _, id in ipairs({ "MyAddon:main", "Greedy:a", "Greedy:b", "Other:x" }) do D.defs[id] = nil end
  D.sorted = nil D.page = "home"
end

-- WHAT THE STORE KNOWS (DeckStore.lua, 24 Dec 2026, Arn: "maybe for new people that just installed we make an App Store" - "We could tell in the
-- API on others on how to show up on the App Store")
do
  local here, A, level = { FishLog = true }, BiSDeckAPI, 30
  local keepA, keepL, keepR, keepF = _G.C_AddOns, _G.UnitLevel, _G.ReloadUI, D.setFrom
  local enabled, reloads
  _G.C_AddOns = { IsAddOnLoaded = function(x) return here[x] or false end, GetAddOnInfo = function(x) return x, x, "", false, x ~= "BiSShell" and "MISSING" or "DISABLED" end, EnableAddOn = function(x) enabled = x end }
  _G.ReloadUI = function() reloads = (reloads or 0) + 1 end _G.UnitLevel = function() return level end
  D.states = {} D.setFrom = {}
  local sw, GS = { nav = true, gold = false }, { wants = { "gold" }, needs = "Prices", met = function() return false end }
  D.SettingsFrom("BiSStore", function() return {
    { key = "general", name = "Addon", own = true, rows = function() return {} end },
    { key = "nav", name = "Nav", about = "An arrow.", on = function() return sw.nav end, set = function(v) sw.nav = v end, rows = function() return {} end, app = function() return "BiSStore:nav" end,
      shop = { wants = { "way", "bogus" }, tells = "Nothing", news = ("x"):rep(500), level = "60" } },
    { key = "gold", name = "Gold", on = function() return sw.gold end, set = function(v) sw.gold = v end, rows = function() return {} end, app = function() return "BiSStore:nobody" end, shop = GS },
    { key = "plain", name = "arrows", on = function() return true end, set = function() end } } end)
  D.Register{ owner = "BiSStore", key = "nav", name = "Nav", order = 1, page = { rows = function() return {} end } }
  local fish, count = { card = true }, function() return 1 end
  local app = A.Register("FishLog", { key = "main", name = "Fish Log", about = "Every catch.", page = { rows = function() return {} end },
    store = { wants = { "gold", "level" }, level = 10, upto = 40, needs = "|cffff0000Fishing|r", met = function() return true end, tells = "Nothing", news = "Counts\npools.", isNew = true, frame = {}, text = 7 },
    settings = function() return { { text = "Card while you fish", sub = "In the pill", on = function() return fish.card end, set = function(v) fish.card = v end }, { text = "no switch" }, { set = count }, "junk" } end })
  ok(app, "an app with its store lines")
  local function get(id) return D.StoreOf(id) end
  local l = D.StoreList()
  local names = {} for i, e in ipairs(l) do if e.kind ~= "own" then names[#names + 1] = e.kind .. " " .. e.name end end
  ok(names[1] == "tool arrows" and names[2] == "tool Gold" and names[3] == "tool Nav" and names[4] == "guest Fish Log" and names[5] == "addon BiS Gamba" and names[#names] == "addon BiS>OS", "ours A to Z, then other people's, then the addons", table.concat(names, ", "))
  ok(#D.StoreList("way") == 1 and #D.StoreList("gold") == 2 and #D.StoreList("people") == 0, "only what is for that", #D.StoreList("gold"))
  local nav, gold, f = get("set:BiSStore:nav"), get("set:BiSStore:gold"), get("FishLog:main")
  ok(nav.state == "have" and nav.app == "BiSStore:nav" and nav.set == "set:BiSStore:nav" and #nav.news == 160 and nav.level == nil and not nav.wants.bogus and nav.needs == nil, "a tool: on, where it opens, its facts cut, a wrong one left out, a missing one nil")
  ok(gold.state == "get" and gold.app == nil and gold.met == false and not D.StoreFits(gold) and D.StoreFits(nav), "a tool that is off; what it needs is not here; no page that is not there")
  -- (25 Dec: what can be got keeps nobody out, and its page has a key that says where)
  do local how = 0
    local e = { met = false, needs = "Prices" } ok(not D.StoreFits(e), "needs what you cannot get: not for you") e.how = function() end ok(D.StoreFits(e), "needs what you can get: still offered")
    GS.how = function() how = how + 1 end D.setList = nil
    ok(D.StoreFits(get("set:BiSStore:gold")), "the tool: offered") D.StoreOpen("set:BiSStore:gold")
    local r for _, x in ipairs(D.Model().rows) do if x.text == "Needs: Prices" then r = x end end
    ok(r and r.act.word == "HOW" and r.sub == "Not here yet" and r.right == nil, "its page: HOW") r.act.fn() ok(how == 1, "the key runs it")
    GS.how = function() error("theirs") end D.setList = nil D.StoreOpen("set:BiSStore:gold") for _, x in ipairs(D.Model().rows) do if x.text == "Needs: Prices" then r = x end end
    r.act.fn() ok(true, "theirs breaks: no error of ours")
    GS.how, GS.met = function() end, function() return true end D.setList = nil D.StoreOpen("set:BiSStore:gold") for _, x in ipairs(D.Model().rows) do if x.text == "Needs: Prices" then r = x end end
    ok(r.right == "you have it" and not r.act, "it is here: no key")
    GS.how, GS.met = nil, function() return false end D.setList = nil D.StoreEnd() end
  ok(f.state == "get" and f.from == "FishLog" and f.needs == "Fishing" and f.news == "Counts pools." and f.met == true and f.isNew and f.frame == nil and f.text == "7", "a guest: who made it, words only", tostring(f.needs) .. "/" .. tostring(f.news))
  ok(D.StoreFits(f), "level 30: for you") level = 5 ok(not D.StoreFits(f), "level 5: too low") level = 41 ok(not D.StoreFits(f), "41: past it") level = 30
  -- GET and off again
  ok(#D.SettingsList() == (D.NotifyRows and 8 or 7), "its switches are not in the settings before GET", #D.SettingsList())
  ok(D.StoreGet("set:BiSStore:gold") == "have" and sw.gold and get("set:BiSStore:gold").state == "have" and D.StoreDrop("set:BiSStore:gold") == true and sw.gold == false, "GET switches a tool on, off again")
  ok(D.StoreGet("FishLog:main") == "have" and app:Added() and get("FishLog:main").state == "have", "GET puts a guest on the phone")
  D.setList = nil
  local set for _, e in ipairs(D.SettingsList()) do if e.id == "set:FishLog:main" then set = e end end
  local rows = set and set.rows()
  ok(rows and #rows == 1 and rows[1].sw == true and rows[1].text == "Card while you fish" and D.defs["FishLog:main"].page.settings == "FishLog:main", "now they are: one switch, the junk left out", rows and #rows)
  rows[1].act.fn() ok(fish.card == false and set.rows()[1].sw == false, "and it works")
  ok(D.StoreDrop("FishLog:main") and not app:Added(), "off again") ok(D.StoreDrop("FishLog:main") == false, "twice: nothing")
  -- an addon
  local s, g = get("addon:BiSShell"), get("addon:BiSGamba")
  ok(s.state == "off" and g.state == "missing" and D.StoreGet("addon:BiSShell") == "reload" and not enabled and not reloads, "an addon that is off: it takes a reload, never by itself")
  ok(select(2, D.StoreGet("addon:BiSGamba")) == "missing" and D.StoreReload("addon:BiSGamba") == false and not reloads and select(2, D.StoreGet("nobody")) == "none" and D.StoreDrop("addon:BiSShell") == false, "not installed: not from here")
  ok(D.StoreReload("addon:BiSShell") and enabled == "BiSShell" and reloads == 1, "said yes: on, and the reload")
  -- one that breaks
  D.defs["FishLog:main"].shop.met = function() error("theirs") end
  ok(get("FishLog:main").met == nil and D.StoreFits(get("FishLog:main")), "its own fn breaks: nobody knows")
  D.StoreList() ok(D.defs["FishLog:main"].parked and get("FishLog:main").state == "stopped" and select(2, D.StoreGet("FishLog:main")) == "stopped", "three times: stopped, and GET says so")
  _G.C_AddOns, _G.UnitLevel, _G.ReloadUI, D.setFrom = keepA, keepL, keepR, keepF
  D.defs["FishLog:main"], D.defs["BiSStore:nav"], D.states, D.sorted, D.setList, D.page = nil, nil, {}, nil, nil, "home"
end

-- THE STORE ITSELF (DeckStorePage.lua, 24 Dec 2026, his picks: "C the first time, then A", STORE at the foot, the page live, all mixed A to Z)
do
  local keepDefs, keepF, keepL, keepShop, keepT = {}, D.setFrom, _G.UnitLevel, D.Mine().shop, _G.GetTime
  for k, v in pairs(D.defs) do keepDefs[k] = v end
  for k in pairs(D.defs) do if k ~= D.STORE and k ~= "BiSDeck:settings" then D.defs[k] = nil end end
  local now = 9000 _G.GetTime = function() return now end _G.UnitLevel = function() return 30 end
  D.sorted, D.setFrom, D.setList, D.trail, D.page, D.fight, D.appFind, D.Mine().shop, D.Store().apps, D.Store().sw = nil, {}, nil, {}, "home", nil, nil, nil, {}, {}
  local on, touched, sample = {}, 0, 0
  local FACTS = { nav = { wants = { "way" }, begin = true, tells = "Nothing", news = "It flies too." }, gold = { wants = { "gold" }, needs = "Prices", met = function() return true end }, late = { wants = { "gold" }, level = 60 },
    lamp = { wants = { "raid" }, roles = { "heal" }, tells = "Who asks" }, bad = { wants = { "pvp" } }, key = { wants = { "level" } } }
  local names = { nav = "Nav", gold = "Gold", late = "Late", lamp = "Lamp", bad = "Bad", key = "One key" }
  D.SettingsFrom("BiSShop", function() local l = { { key = "own", name = "Addon", own = true, rows = function() return {} end } }
    for _, k in ipairs({ "nav", "gold", "late", "lamp", "bad", "key" }) do l[#l + 1] = { key = k, name = names[k], about = "What " .. k .. " does.", on = function() return on[k] end, set = function(v) on[k] = v end,
      rows = function() return { { text = "Loud", sw = true, flush = true } } end, app = function() return "BiSShop:" .. k end, shop = FACTS[k] } end return l end)
  for _, k in ipairs({ "nav", "gold", "late", "lamp", "bad" }) do D.Register{ owner = "BiSShop", key = k, name = names[k], about = "x", quietOff = true, state = function() return on[k] and "on" or "off" end, card = k == "nav" and { when = "news", lines = function() return { "N", "", "n", "1" } end } or nil,
    page = { title = function() return names[k] end, tabs = function() return { "ONE", "TWO" } end, big = function() return { word = "PRESS " .. k, fn = function() touched = touched + 1 end } end,
      rows = function() if k == "bad" then error("needs its addon") end return { { text = "a line of " .. k .. (sample > 0 and " pretend" or ""), act = { fn = function() touched = touched + 1 end } } } end } } end
  FACTS.gold.sample = function() sample = sample + 1 return function() sample = sample - 1 end end
  D.Show() D.Size(300, 620)
  local function row(s) for i = 1, count("row") do local x = find("row", i) if x.a.text == s then return x end end end
  local function seg(s) for i = 1, count("seg") do local x = find("seg", i) if x.a.text == s then return x end end end
  local function side(r) for i = 1, count("side") do local x = find("side", i) if x.pts[1][5] <= r.pts[1][5] and r.pts[1][5] - x.pts[1][5] < r.h then return x end end end
  -- nothing on it: one big key
  D.Dirty(true)
  ok(find("big") and find("big").a.text == "GET APPS" and find("text") and count("card") == 0 and count("find") == 0, "a new phone: home is one big key and a few words", find("big") and find("big").a.text)
  local w1 = find("app", 1) ok(w1 and w1.a.text == "Settings" and -w1.pts[1][5] > -find("big").pts[1][5] + find("big").h, "its own settings under it", w1 and w1.a.text)
  on.gold = true D.Dirty(true) ok(find("big") == nil and find("app", 1).a.text == "Gold", "one on already: home, with its word") on.gold = nil D.Dirty(true)
  click(find("big")) ok(D.page == D.STORE and find("title").a.text == "Your look" and find("kicker").a.text:upper() == "1 OF 2" and count("seg") >= 4 and not find("hero"), "first how it looks (no wallpapers in this addon: the looks alone)", find("title").a.text)
  click(find("big")) ok(D.page == D.STORE and find("title").a.text == "Your phone" and count("tab") == 0 and count("seg") == 3 and find("big").a.text == "PICK THEM MYSELF", "it asks who you are and what you like; nothing picked: do it yourself", find("title").a.text)
  click(find("big")) ok(find("title").a.text == "Store" and D.defs[D.STORE].tab == 2 and row("Nav"), "by yourself: all of them") D.Mine().shop = { look = true } D.StoreEnd() D.StoreOpen()
  click(row("Make gold")) ok(row("Make gold").pill.a.text == "ON" and find("big").a.text == "GET 1 APP", "gold: one fits (the other is for level 60)", find("big") and find("big").a.text)
  click(row("Raid")) ok(find("big").a.text == "GET ALL 2", "raid too: nobody said what they are, so it is offered", find("big").a.text)
  click(seg("DPS")) ok(seg("DPS").lit and find("big").a.text == "GET 1 APP", "a DPS: what is for healers only goes", find("big").a.text)
  click(seg("Heal")) click(row("Find my way")) ok(find("big").a.text == "GET ALL 3", "a healer who wants to find the way: three", find("big").a.text)
  click(find("big")) ok(on.gold and on.lamp and on.nav and not on.late and not on.bad and D.page == "home" and D.Mine().shop.ready, "GET ALL: they are on, and home is there with them", D.page)
  local app = {} for i = 1, count("app") do app[#app + 1] = find("app", i).a.text end ok(table.concat(app, " ") == "Gold Lamp Nav Settings" and find("big") == nil, "their words on it, no big key any more", table.concat(app, " "))
  -- the next time: for you
  click(find("gear")) ok(find("title").a.text == "Store" and count("tab") == 2 and find("kicker").a.text == "3 OF 6 YOURS", "the next time: the store", find("kicker").a.text)
  D.StoreOpen(nil, 1) local l = D.StorePicks() ok(#l == 2 and not row("Late") and row("Bad") and row("One key"), "for you: only what fits, not what is for level 60", #l)
  -- an app's page, and the look into it
  on.gold = nil D.StoreOpen("set:BiSShop:gold") now = now + 5 D.Paint()
  local lf = D.storeLive() ok(lf and lf.shown and lf.cut.scale > 0.5 and lf.cut.scale < 1 and lf.cut.clips and lf.h == D.H and lf.cut.h < D.H * 0.7 and #lf.pieces > 0, "the page itself as the phone lays it out, smaller, cut off where the picture ends", lf and lf.cut.scale)
  local function inside(kind) for _, w in ipairs(lf.pieces) do if w.shown and w.kind == kind then return w end end end
  ok(inside("title").a.text == "Gold" and inside("row").a.text == "a line of gold pretend" and sample == 0, "with its pretend things in it, taken out again", inside("row").a.text)
  ok(not inside("gear") and not inside("home") and not inside("close") and not inside("clock") and not inside("back") and not inside("out"), "none of the phone's own keys on it")
  local over = true for _, w in ipairs(lf.pieces) do if w.shown and w.level >= lf.cover.level then over = false end end ok(over and lf.cover.mouse ~= false, "and something over all of it: nothing on it can be pressed") lf.cover.scripts.OnClick(lf.cover) ok(touched == 0 and D.page == D.STORE, "a press on it does nothing while it is not yours")
  ok(D.defs["BiSShop:gold"].errors == nil and not on.gold and D.surf == D.mainSurf and D.page == D.STORE and not D.trying, "looked at, not switched on; the phone is where it was")
  ok(find("big").a.text == "GET" and row("Needs: Prices") and row("Needs: Prices").b.text == "you have it", "GET, and what it needs")
  local before = D.paints D.LiveShow() ok(not lf.shown, "gone when the page has none") now = now + 5 D.Paint()
  click(find("big")) ok(on.gold and find("big").a.text == "OPEN" and row("Take it off the phone") and row("Settings"), "GET: the key says OPEN, and it can go again")
  now = now + 5 D.Paint() lf.cover.scripts.OnClick(lf.cover) ok(D.page == "BiSShop:gold", "yours: a press on the picture opens it", D.page) ok(not lf.shown, "and the picture is gone") click(find("back")) ok(D.page == D.STORE and find("title").a.text == "Gold", "back: its page", D.page)
  click(row("Settings")) ok(D.page == "set:BiSShop:gold" and row("On the home screen"), "its settings, and its place on home there") click(row("On the home screen")) ok(D.Store().apps["BiSShop:gold"] == false and row("On the home screen").pill.a.text == "OFF", "hidden") click(row("On the home screen")) click(find("back")) ok(D.page == D.STORE and find("title").a.text == "Gold", "back again: the store", D.page)
  click(row("Take it off the phone")) ok(not on.gold and find("big").a.text == "GET", "off")
  -- drawn once for a while, however often the phone is painted; its rows stand still
  do local n, p = 0, D.defs["BiSShop:gold"].page local keep = p.rows p.rows = function(...) n = n + 1 return keep(...) end now = now + 5 D.StoreOpen("set:BiSShop:gold") for _ = 1, 10 do D.Paint() end
    ok(n == 1 and lf.shown, "ten paints: looked into once", n) now = now + 3 D.Paint() ok(n == 2, "and again after a while", n) p.rows = keep ok(lf.list == nil, "no list that glides in a picture") end
  -- IT GOES WITH THE LIST (25 Dec 2026, Arn: "when i scroll down the picture stays on top")
  do local p = D.defs["BiSShop:nav"].page
    now = now + 5 D.Size(300, 420) D.StoreOpen("set:BiSShop:nav") D.Paint()
    local l, hero, words, cut = D.list, find("hero"), find("text"), lf.cut
    local function topOf(w) return -w.pts[#w.pts][5] end
    local function cutAt() return topOf(hero) - (D.frame.list.off or 0) - cut.pts[#cut.pts][5] * cut.scale end      -- (where the picture's window begins on the phone)
    ok(l and l.max > 40 and hero.home == D.frame.list.body and words.home == D.frame.list.body and topOf(hero) == l.y and topOf(words) > topOf(hero) + hero.h and topOf(find("row")) == l.y + l.pad and l.pad > hero.h, "the picture and its words lie on the sheet, over the first row", l and l.max)
    local whole, first = cut.h * cut.scale, l.first
    ok(cut.shown and math.abs(cutAt() - (topOf(hero) + D.STOREVIEW.pad)) < 0.01, "not scrolled: all of the picture")
    -- half way: pushed by hand, a frame at a time
    D.GlideBy(1) D.glide.raw, D.glide.to, D.glide.v = 40, 40, 0 D.GlideTick(0.001)
    ok(D.frame.list.off == 40 and cut.shown and math.abs(cutAt() - (l.y - D.GLIDE.edge)) < 0.01 and math.abs(cut.h * cut.scale - (whole - (40 - D.STOREVIEW.pad - D.GLIDE.edge))) < 0.01, "slid 40: it is cut at the list's edge, and lower by as much", cut.h * cut.scale)
    ok(math.abs(lf.pts[#lf.pts][5] * cut.scale - (40 - D.STOREVIEW.pad - D.GLIDE.edge)) < 0.01, "its page goes up in it, it is not squeezed", lf.pts[#lf.pts][5])
    ok(l.first == first and l.on[1], "the first row is under it: still there")
    wheel(D.frame, -30) local m = D.list
    ok(m.px == m.max and m.px > 0 and math.abs(-find("hero").pts[#find("hero").pts][5] - (m.y - m.px)) < 0.01, "at the end: painted where it lies", m.px)
    wheel(D.frame, 30) hero = find("hero") ok(D.list.px == 0 and cut.shown and math.abs(cut.h * cut.scale - whole) < 0.01 and lf.shown, "back at the top: the picture whole again", cut.h * cut.scale)
    -- a long list: gone altogether, and here again on the way back without a paint
    local rows = D.defs[D.STORE].page.rows D.defs[D.STORE].page.rows = function(...) local o = rows(...) for i = 1, 30 do o[#o + 1] = { text = "more " .. i } end return o end
    D.Paint() wheel(D.frame, -30) ok(not cut.shown and D.list.first > 1 and D.list.px > D.list.pad, "far down: no picture, no first row", D.list.px)
    now = now + 9 local n, keepR = 0, p.rows p.rows = function(...) n = n + 1 return keepR(...) end D.Paint() ok(n == 0, "and out of sight it is not drawn", n) p.rows = keepR
    -- (a row's own height over the top, the picture still over it: the first row is in sight, on the way up, on the way down and painted there)
    local function at(px) D.GlideBy(px > 20 and -1 or 1) D.glide.raw, D.glide.to, D.glide.v = px, px, 0 D.GlideTick(0.001) end
    local low = D.list.high[1] + 6 at(low) ok(low < D.list.pad and cut.shown and D.list.first == 1 and D.list.on[1], "on the way back it is there, and the first row", D.list.first)
    D.skip = D.ListSkip(D.list, low) D.glide = nil D.Paint() ok(math.abs(D.list.px - low) < 0.01 and D.list.first == 1 and D.list.on[1] and not D.list.on[1].cut, "painted there: the first row too", D.list.first)
    at(low + 1) ok(D.list.first == 1 and D.list.on[1], "and slid on: it stays", D.list.first)
    D.defs[D.STORE].page.rows = rows D.glide = nil D.skip = 0 D.Size(300, 620) end
  -- one owner's saved table only (a pretend new phone), and what the folded phone says then
  do local a, b, was = {}, { deck = { at = 99, theme = "quiet" } }, D.store
    D.Register{ owner = "BiSOne", key = "s", name = "One", hidden = true, store = function() return a end, page = { rows = function() return {} end } } D.Register{ owner = "BiSTwo", key = "s", name = "Two", hidden = true, store = function() return b end, page = { rows = function() return {} end } }
    D.alone, D.store = "BiSOne", nil ok(D.Store() == a.deck and D.Store().theme == nil, "alone: its own") a.deck.theme = "x" D.Save() ok(b.deck.theme == "quiet" and b.deck.at == 99, "and nobody else's is written")
    D.alone, D.store = nil, nil ok(D.Store() == b.deck or D.Store() == a.deck, "else: the newest") D.Save() ok(a.deck == b.deck, "in all of them")
    D.defs["BiSOne:s"], D.defs["BiSTwo:s"], D.sorted, D.store = nil, nil, nil, was
    local keepNew, card = D.StoreNew, D.HeadCard D.HeadCard = function() end D.StoreNew = function() return true, 0 end D.HeadPaint(D.Foot()) ok(D.foot.b.said == D.NEWPHONE, "a new phone: it asks you in", D.foot.b.said)
    D.StoreNew = function() return true, 2 end D.HeadPaint(D.foot) ok(D.foot.b.said == "nothing needs you", "some on it: as ever") D.StoreNew, D.HeadCard = keepNew, card end
  -- somebody else's, with pretend rows of its own; and one of another BiS addon that knows how it is switched on
  do local A, was, addons = BiSDeckAPI, D.Store().guests, _G.C_AddOns _G.C_AddOns = nil A.Register("NetLog", { key = "main", name = "Net Log", about = "Nets.", page = { rows = function() return {} end }, store = { sample = function(tab) return { { text = "|cffff0000pretend|r net " .. tab, right = "3" } } end } })
    now = now + 5 D.StoreOpen("NetLog:main") D.Paint() ok(inside("row") and inside("row").a.text == "pretend net 1" and find("big").a.text == "GET", "its own pretend rows, cleaned", inside("row") and inside("row").a.text) D.defs["NetLog:main"] = nil
    local up D.Register{ owner = "BiSPal", key = "x", name = "Pal", about = "p", state = function() return up and "on" or "off" end, turnOn = { word = "TURN ON", fn = function() up = true end }, page = { rows = function() return { { text = "pal" } } end } }
    D.StoreOpen("BiSPal:x") ok(find("big").a.text == "GET" and not up, "off: GET") click(find("big")) ok(up and find("big").a.text == "OPEN", "GET = its own way of being switched on")
    D.page, D.trail = "home", {} D.Open("BiSPal:x") click(find("gear")) ok(D.page == D.STORE and find("gear").a.text == "DONE" and find("gear").tip == "Back to the app", "an app without settings: SETTINGS is its page in the store", find("gear").tip) click(find("gear")) ok(D.page == "BiSPal:x", "DONE: back in the app", D.page) click(find("back")) ok(D.page == "home", "and home from there", D.page)
    D.defs["BiSPal:x"], D.sorted = nil, nil D.Store().guests, _G.C_AddOns = was, addons end
  -- one that breaks when it is looked at
  local saidN = #said D.StoreOpen("set:BiSShop:bad") D.Paint() ok(D.defs["BiSShop:bad"].errors == nil and not D.defs["BiSShop:bad"].parked and #said == saidN and D.liveBad:find("needs its addon", 1, true), "it breaks when looked at: not counted, not told", D.liveBad) D.Paint() ok(count("hero") == 0 and not lf.shown, "no picture of it, its words do", count("hero"))
  -- without a page
  D.StoreOpen("set:BiSShop:key") ok(count("hero") == 0 and find("big").a.text == "GET", "no page, no picture") click(find("big")) click(find("big")) ok(D.page == "set:BiSShop:key", "OPEN = its settings") click(find("gear")) ok(D.page == D.STORE, "and DONE is back in the store", D.page)
  -- all of them, the search, the keys
  D.StoreOpen(nil, 2) ok(find("row", 1).a.text == "Bad" and find("row", 2).a.text == "Gold" and side(row("Lamp")).a.text == "OPEN" and side(row("Gold")).a.text == "GET", "all of them A to Z, the key says what it does")
  click(side(row("Gold"))) ok(on.gold and D.page == D.STORE and side(row("Gold")).a.text == "OPEN", "GET in the list") click(side(row("Gold"))) ok(D.page == "BiSShop:gold", "OPEN too", D.page)
  local function hits(w) local o = {} for _, e in ipairs(D.StoreSearch(w)) do o[#o + 1] = e.name end return table.concat(o, " ") end
  ok(hits("LA") == "Lamp Late" and hits("make gold") == "Gold Late" and hits("what nav") == "Nav" and hits("zzz") == "", "typed: a name, what it is for, what it says", hits("LA") .. "/" .. hits("make gold"))
  D.page = "home" D.trail = {} D.StoreOpen(nil, 2) click(find("gear")) ok(D.page == "home", "DONE: home", D.page)
  -- only the settings were asked for
  D.Close() D.OpenSettings(nil, true) for i = 1, count("settile") do if find("settile", i).a.text == "Apps" then click(find("settile", i)) break end end
  ok(D.page == D.STORE and D.visit and D.Store().open == false, "a visit: the store too, and the save does not say open") click(find("back")) ok(D.page == "settings", "back: the settings", D.page) D.StoreOpen(nil, 2) click(find("gear")) ok(not D.frame.shown and not D.visit, "DONE: all of it gone")
  do on.nav = true D.Show() D.Open("BiSShop:nav") D.Paint() ok(find("title").a.text == "Nav" and (find("kicker") == nil or find("kicker").a.text == ""), "an app with nothing to say over its name does not say its name twice", find("kicker") and find("kicker").a.text) D.page, D.trail = "home", {} end
  -- SETTINGS > RESET (25 Dec 2026, Arn: "if they installed too many things they can onboard again as a new person")
  do
    for _, k in ipairs({ "nav", "gold", "lamp", "bad", "key" }) do on[k] = true end
    local st, m, put = D.Store(), D.Mine(), 0
    D.ResetAdd{ key = "w", name = "Windows", about = "x", fn = function() put = put + 100 end } D.ResetAdd{ key = "w", name = "Windows", about = "Where they first stood", tip = "t", fn = function() put = put + 1 end }
    m.shop, st.mine.other = { ready = true, look = true }, { shop = { ready = true }, at = { page = "x" }, past = { 1 } }
    D.trail = {} D.Show() D.OpenSettings("reset") D.page = "set:reset" D.Paint()
    ok(find("title").a.text == "Reset" and count("row") == 5 and row("What you collected stays") and row("Start over") and row("Home screen") and row("Look and settings") and row("Windows"), "Reset: four things, and what stays; an addon's own once", count("row"))
    local function key(name) local w = row(name) return w.v and w.v.shown and w.v.text or w.b.text end
    ok(key("Start over") == "START", "its key", key("Start over"))
    now = now + 50 click(row("Start over")) ok(key("Start over") == "SURE?" and row("Start over").c.text == "Takes 5 apps off the phone" and on.nav, "one press: it asks, and says how many", row("Start over").c.text)
    now = now + 0.2 click(row("Start over")) ok(on.nav and key("Start over") == "SURE?", "a double click is one click")
    click(row("Home screen")) ok(key("Home screen") == "SURE?" and key("Start over") == "START", "another one asks for itself")
    now = now + 6 D.Dirty(true) D.Paint() ok(key("Home screen") == "RESET", "nobody answered: it is over") click(row("Home screen")) ok(key("Home screen") == "SURE?", "and asks again")
    st.apps, st.top, st.cardWhen, st.cardSize, st.outAs, m.hush = { ["BiSShop:nav"] = false }, { "BiSShop:gold" }, { a = "off" }, { a = "L" }, { a = "bar" }, { a = {} } D.WinOut("BiSShop:gold") ok(D.IsOut("BiSShop:gold"), "(one is out)")
    now = now + 1 click(row("Home screen")) ok(next(st.apps) == nil and #st.top == 0 and not st.cardWhen and not st.cardSize and not st.outAs and next(D.Hushes()) == nil and not D.IsOut("BiSShop:gold") and on.nav and key("Home screen") == "DONE", "HOME: pins, hidden words, cards, pop-outs; the apps stay", key("Home screen"))
    now = now + 1 click(row("Windows")) now = now + 1 click(row("Windows")) ok(put == 1, "an addon's own", put)
    D.SetTheme("quiet") D.SetLook("mode", "light") D.SetLook("clear", true) st.sw.signs, st.battery, st.scale, st.headPos, st.easy = false, "bags", 1.2, { 1, 2 }, { speak = true } st.notify, st.ring = { level = { zz = "off" } }, { mute = true } st.portrait = { w = 300, h = 620, pos = { "LEFT", "LEFT", 5, 5 } }
    now = now + 5 click(row("Look and settings")) now = now + 1 click(row("Look and settings"))
    ok(D.Theme().key == "glass" and not st.mode and not D.IsClear() and st.sw.signs == nil and not st.battery and not st.scale and not st.headPos and not st.easy and not (st.ring or {}).mute and not (st.notify and st.notify.level.zz) and not st.portrait.pos and on.nav, "LOOK AND SETTINGS: as on a new phone")
    D.Size(300, 620) D.Paint()
    -- the whole of it
    now = now + 5 click(row("Start over")) now = now + 1 click(row("Start over"))
    ok(not on.nav and not on.gold and not on.lamp and not on.bad and not on.key and D.page == D.STORE and find("title").a.text == "Your look", "START OVER: every app off, and its first step stands there", find("title").a.text)
    ok(not st.mine.other.shop and not st.mine.other.at and st.mine.other.past[1] == 1 and D.StoreNew(), "every character is asked again; what was kept stays")
    click(find("big")) ok(find("title").a.text == "Your phone", "NEXT") D.StoreEnd() ok(D.page == "home" and find("big").a.text == "GET APPS", "left in the middle: home is one big key", find("big") and find("big").a.text)
    -- a fight, a phone that is off
    on.nav = true D.fight = true ok(D.StartOver() == false and D.ResetHome() == false and D.ResetPhone() == false and on.nav, "never in a fight") D.fight = nil
    D.Close() D.OpenSettings("reset", true) D.page = "set:reset" D.Paint() ok(not row("Start over") and row("Home screen") and D.StartOver() == false and on.nav, "the phone is off: nobody starts over") D.Close() D.visit = nil
    D.resets, st.mine.other = {}, nil D.SetTheme("dark") D.Show() D.Size(300, 620)
  end
  -- an old friend is asked nothing; every size
  D.Mine().shop = nil for _, k in ipairs({ "nav", "gold", "lamp", "bad", "key" }) do on[k] = true end D.Show() D.StoreOpen() ok(find("title").a.text == "Store" and D.Mine().shop.ready, "five on already: nobody new")
  D.fight = true ok(D.StoreOpen() == false, "not in a fight") D.fight = nil
  for _, z in ipairs({ { 220, 300 }, { 260, 462 }, { 400, 760 } }) do for _, id in ipairs({ "set:BiSShop:gold", "set:BiSShop:nav" }) do for _, t in ipairs({ "dark", "glass", "cards" }) do D.SetTheme(t) now = now + 5 D.StoreOpen(id) D.Size(z[1], z[2]) ok(find("big") and find("title"), id .. " at " .. z[1] .. " " .. t) end end end
  D.Mine().shop = { look = true, role = "heal" } local keepNew = D.StoreNew D.StoreNew = function() return true, 0 end
  for _, t in ipairs({ "glass", "cards", "quiet" }) do for _, mode in ipairs({ "light", "dark" }) do D.SetTheme(t) D.SetLook("mode", mode) D.Size(300, 620) D.StoreOpen() D.Paint() local r, g, b = D.Kit.rgb("fill")
    ok(seg("Heal").bg.mid.r == r and seg("Heal").a.tone == "onFill" and seg("Tank").a.tone == "ink2", "what you picked is lit like a switch that is on: " .. t .. " " .. mode) end end
  D.StoreNew = keepNew D.Mine().shop = { ready = true } D.SetLook("mode", nil)
  D.SetTheme("dark") D.Size(300, 620) now = now + 5 D.StoreOpen("set:BiSShop:nav") D.Paint()
  if Cost and Cost.Count then local c = Cost.Count(function() for _ = 1, 10 do D.Paint() end end) print(("   cost: ten paints of an app's page in the store = %d calls"):format(c)) ok(c <= 9000, "BUDGET: the look into it is not drawn again each time", c) end
  -- three errors: the store says so, no picture, no OPEN that goes home
  on.gold = true now = now + 5 D.StoreOpen("set:BiSShop:gold") D.Paint() ok(lf.shown and find("big").a.text == "OPEN", "(yours, whole)")
  do local n, p = 0, D.defs["BiSShop:gold"].page local keep = p.rows p.rows = function(...) n = n + 1 return keep(...) end local gone lf.model = { IsShown = function() return true end, Hide = function() gone = true end }
    local UA = UIParent.GetAlpha UIParent.GetAlpha = function() return 0 end D.UiAlpha() ok(gone, "a clean picture: a creature on the look into it goes too") lf.model = nil UIParent.GetAlpha = UA D.UiAlpha() ok(n == 1, "and all of it is drawn again after", n) p.rows = keep end
  D.defs["BiSShop:gold"].parked = true now = now + 5 D.StoreOpen("set:BiSShop:gold") D.Paint() ok(not lf.shown and count("hero") == 0 and find("big") == nil and find("kicker").a.text == "STOPPED" and row("Take it off the phone"), "one that broke three times: it says so, and no key that leads nowhere", find("kicker").a.text) D.defs["BiSShop:gold"].parked = nil
  -- asked for from outside: folded, locked, or never opened yet
  D.StoreOpen("set:BiSShop:gold") D.Fold() ok(not D.frame.shown and D.StoreOpen("set:BiSShop:nav") and D.frame.shown and find("title").a.text == "Nav", "folded on that very page: it comes up")
  D.Close() D.page = "home" D.defs[D.STORE], D.appsIn, D.sorted = nil, nil, nil ok(D.StoreOpen("set:BiSShop:nav") and D.frame.shown and find("title").a.text == "Nav", "never opened since the login: it comes up all the same")
  D.page = "home" D.Paint()
  for k in pairs(D.defs) do D.defs[k] = nil end for k, v in pairs(keepDefs) do D.defs[k] = v end
  _G.GetTime, _G.UnitLevel, D.setFrom, D.Mine().shop, D.sorted, D.setList, D.familyMap = keepT, keepL, keepF, keepShop, nil, nil, nil
end

-- CARD SIZES, DRAWN (Arn, 22 Nov: "smarty size them for live cards")
do
  local t0 = 5000
  _G.GetTime = function() return t0 end
  local pA, pB = 9, 1
  local function mk(key, prio, list, btn) D.Register{ owner = "BiSSize", key = key, name = key:upper(), order = 1, card = { prio = prio, lines = function() return { key:upper(), "", "words of " .. key, "42", "gold", list = list } end, buttons = btn and function() return { { word = "GO", fn = function() end } } end }, page = { rows = function() return {} end } } end
  for id in pairs(D.defs) do D.Store().apps[id] = false end
  mk("a", function() return pA end, { { "one", "1" }, { "two", "2" }, { "three" }, { "four" } }, true)
  mk("b", function() return pB end, { { "x", "y" } }, true)
  for i = 1, 3 do mk("q" .. i, function() return 0.5 end) end
  D.sizeHeld, D.cardSkip = nil, nil
  D.page = "home" D.Show() D.Flip("portrait") D.Size(280, 620)
  local function card(title) for i = 1, count("card") do local w = find("card", i) if w.c.text and w.c.text:find(title, 1, true) then return w end end end
  ok(card("A") and card("A").h > 100 and count("cardline") == 3 and find("cardline", 2).a.text == "two" and find("cardline", 2).b.text == "2", "the urgent one is large, with three of its lines", count("cardline"))
  ok(card("Q1").w < 150 and card("Q1").a.text == "42" and card("Q1").b.text == "", "a quiet one: half a row, its number", card("Q1").a.text)
  -- every piece of a card is inside it and nothing covers another's words
  for _, p in ipairs(D.frame.pieces) do
    if p.shown and (p.kind == "cardline" or p.kind == "cardbtn") then
      local inside = false
      for i = 1, count("card") do local c = find("card", i) local px, py, cx2, cy2 = p.pts[1][4], -p.pts[1][5], c.pts[1][4], -c.pts[1][5] if px >= cx2 and py >= cy2 and px + p.w <= cx2 + c.w + 0.01 and py + p.h <= cy2 + c.h + 0.01 then inside = true end end
      ok(inside, p.kind .. " stays inside its card")
    end
  end
  local lastLine, firstBtn = 0, 9999
  for _, p in ipairs(D.frame.pieces) do if p.shown and p.kind == "cardline" then lastLine = math.max(lastLine, -p.pts[1][5] + p.h) end if p.shown and p.kind == "cardbtn" then firstBtn = math.min(firstBtn, -p.pts[1][5]) end end
  ok(lastLine <= firstBtn, "its lines end above its buttons", lastLine .. " " .. firstBtn)
  -- it does not breathe
  pA, pB = 1, 9 D.Paint()
  ok(card("A").h > 100, "the sizes hold for ten seconds", card("A").h)
  t0 = t0 + 11 D.Paint() t0 = t0 + 11 D.Paint()
  ok(card("B").h > card("A").h, "then the urgent one is the large one", card("B").h .. " " .. card("A").h)
  -- your own pick
  D.StoreOpen("BiSSize:b") D.Size(320, 760)
  for i = 1, count("seg") do local x = find("seg", i) if x and x.a.text == "S" then click(x) break end end
  ok(D.SizePick("BiSSize:b") == "S", "its page in the store: small", D.SizePick("BiSSize:b"))
  D.page = "home" D.Size(280, 620)
  ok(card("B").w < 150, "and it is", card("B").w)
  for _ = 1, 3 do D.SetSize("BiSSize:b", "auto") end
  ok(D.Store().cardSize["BiSSize:b"] == nil, "auto again")
  -- more than fit
  for i = 4, 9 do mk("q" .. i, function() return 4 end) end
  D.sizeHeld = nil D.Paint()
  ok(count("card") <= 6 and count("morecards") == 1 and find("morecards").a.text:find("MORE CARDS", 1, true), "six at most, the rest behind MORE", count("card"))
  local seen = {}
  for _ = 1, 8 do for i = 1, count("card") do seen[find("card", i).c.text] = true end if not find("morecards") or find("morecards").a.text == "BACK TO THE FIRST" then break end click(find("morecards")) end
  local ns = 0 for _ in pairs(seen) do ns = ns + 1 end
  ok(ns == 11, "and all of them can be reached", ns)
  if find("morecards") then click(find("morecards")) end
  ok(D.cardSkip == nil, "BACK TO THE FIRST")
  for _, shape in ipairs({ "landscape", "portrait" }) do D.Flip(shape) for _, s in ipairs({ { 220, 300 }, { 300, 700 }, { 430, 300 }, { 900, 620 } }) do D.W, D.H, D.shape = s[1], s[2], T.DeckShape(s[1], s[2]) local okP, why = pcall(D.Paint) ok(okP, "draws " .. s[1] .. "x" .. s[2], why) end end
  D.shape = "portrait" D.Flip("portrait")
  for id in pairs(D.defs) do if id:find("^BiSSize:") then D.defs[id] = nil end end
  D.sorted, D.sizeHeld, D.cardSkip = nil, nil, nil
  D.Store().apps, D.Store().cardSize = {}, nil
  local clock = 90000
  _G.GetTime = function() clock = clock + 5 return clock end
end

-- THE RADIO (Arn, 22 Nov: "this is going to be fun for fm a radio on the phone ... Make it dope")
do
  local now2, pressed3 = 700, 0
  _G.GetTime = function() return now2 end
  local h = { art = "radio", big = "Ironforge Intro", small = "IRONFORGE", left = "0:20", right = "1:26", frac = 0.25, ticks = 30, at = 12, on = true, fn = function() pressed3 = pressed3 + 1 end, peek = true }
  D.Register{ owner = "BiSRadio", key = "fm", name = "FM", page = { tick = true, hero = function() return h end, rows = function() return { { text = "a song" } } end, big = function() return { word = "STOP", fn = function() end } end } }
  D.Open("BiSRadio:fm") D.Flip("portrait") D.Size(280, 520)
  local w = find("hero")
  ok(w and w.a.text == "Ironforge Intro" and w.c.text == "IRONFORGE" and w.b.text == "0:20  /  1:26", "the radio: the song, where from, the time", w and w.b.text)
  for _, t in pairs(w.bits) do if t.shown then ok(t.pts[1][4] >= 0 and t.pts[1][4] + t.w <= w.w + 0.01 and -t.pts[1][5] >= 0 and -t.pts[1][5] + t.h <= w.h + 0.01, "it stays inside its place", t.pts[1][4] .. " " .. t.pts[1][5]) end end
  local needle = w.bits[3].pts[1][4]
  local eq = {} for i = 1, 9 do eq[i] = w.bits[80 + i].h end
  h.at = 25 now2 = now2 + 1 tick(1.2)
  ok(find("hero").bits[3].pts[1][4] > needle, "another station: the needle moves")
  local moved = 0 for i = 1, 9 do if w.bits[80 + i].h ~= eq[i] then moved = moved + 1 end end
  ok(moved > 3, "it plays: the bars step with the seconds", moved)
  local made0 = #made now2 = now2 + 1 D.Paint() ok(#made == made0, "nothing new is made", #made - made0)
  h.on = false now2 = now2 + 1 D.Paint() local flat = true for i = 1, 9 do if w.bits[80 + i].h ~= 2 then flat = false end end ok(flat, "silent: flat")
  click(find("hero")) ok(pressed3 == 1, "a click on it plays / stops")
  h.ticks, h.at, h.frac, h.big = 1, 99, 7, nil ok(pcall(D.Paint), "odd numbers: no error")
  for _, sz in ipairs({ { 220, 300 }, { 300, 700 }, { 430, 300 }, { 1200, 760 } }) do D.W, D.H, D.shape = sz[1], sz[2], T.DeckShape(sz[1], sz[2]) ok(pcall(D.Paint), "draws " .. sz[1]) end
  D.Flip("portrait")
  D.page = "home" D.Paint()
  local left = 0 for _, p in ipairs(D.frame.pieces) do if p.kind ~= "status" and p.kind ~= "clock" and p.shown then for _, t in pairs(p.bits or {}) do if t.shown then left = left + 1 end end end end
  ok(left == 0, "another page: none of it is left", left)
  D.defs["BiSRadio:fm"] = nil D.sorted = nil
  local clock = 190000
  _G.GetTime = function() clock = clock + 5 return clock end
end

-- THE THEMES (Arn, 22 Nov: the clean dark one first; Ryan-Gosling-mode is one you turn on; "other people can change the theme")
do
  local function hexOf(th, name) return th.hex[name] or T.hex[name] end
  local function lum(h)
    local function c(i) local v = tonumber(h:sub(i, i + 1), 16) / 255 return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
    return 0.2126 * c(1) + 0.7152 * c(3) + 0.0722 * c(5)
  end
  local function ratio(a, b) local x, y = lum(a), lum(b) if x < y then x, y = y, x end return (x + 0.05) / (y + 0.05) end
  local all = {}
  for _, th in ipairs(D.THEMES) do
    all[#all + 1] = th
    if th.shape then
      ok(th.light and th.about, th.name .. ": by day too, and in words")
      for _, x in ipairs({ { true, false }, { false, true }, { true, true } }) do local w = T.DeckLook.Resolve(th.key, x[1], x[2]) all[#all + 1] = { name = th.name .. (x[1] and " by day" or "") .. (x[2] and ", clear" or ""), hex = w.hex, shape = th.shape } end
    end
  end
  for _, th in ipairs(all) do
    if th.shape then
      ok(ratio(hexOf(th, "onFill"), hexOf(th, "fill")) >= 4.5, th.name .. ": the words on the solid button", string.format("%.2f", ratio(hexOf(th, "onFill"), hexOf(th, "fill"))))
      ok(ratio(hexOf(th, "ink"), hexOf(th, "tabOn")) >= 4.5, th.name .. ": the open tab", string.format("%.2f", ratio(hexOf(th, "ink"), hexOf(th, "tabOn"))))
      for name, least in pairs({ accent = 4.5, gold = 4.5, dim = 4.5, good = 4.5, warn = 4.5, red = 4.5 }) do
        local got = ratio(hexOf(th, name), hexOf(th, "accentSoft"))
        ok(got >= least, th.name .. ": " .. name .. " on a soft card can be read", string.format("%.2f", got))
      end
      for _, name in ipairs({ "red", "green", "uncommon", "rare", "epic" }) do
        for _, on in ipairs({ "ground", "card" }) do local got = ratio(hexOf(th, name), hexOf(th, on)) ok(got >= 4.5, th.name .. ": " .. name .. " on " .. on, string.format("%.2f", got)) end
      end
    end
    for _, on in ipairs({ "ground", "card", "sunken" }) do
      for name, least in pairs({ ink = 7, ink2 = 4.5, dim = 4.5, accent = 4.5, good = 4.5, gold = 4.5, warn = 4.5 }) do
        local got = ratio(hexOf(th, name), hexOf(th, on))
        ok(got >= least, th.name .. ": " .. name .. " on " .. on .. " can be read", string.format("%.2f", got))
      end
    end
    ok(ratio(hexOf(th, "ink"), hexOf(th, "accentSoft")) >= 7, th.name .. ": the picked row can be read")
    -- the head's words stand on the sky's bands (the title and the profile, 30 to 54 down)
    for i, hex in ipairs(th.sky or {}) do
      local y = (i - 1) * D.SKY_BAND
      if y < 54 then ok(ratio(hexOf(th, "ink"), hex) >= 7 and (y >= 49 or ratio(hexOf(th, "accent"), hex) >= 4.5), th.name .. ": the words on sky band " .. i .. " can be read", string.format("%.2f", ratio(hexOf(th, "accent"), hex))) end
    end
  end
  ok(T.hex.accent == "b980ff" and T.hex.ground == "08060d", "a theme never changes the family's own colours")
  D.Store().theme = nil D.page = "home" D.Show() D.Flip("portrait") D.Size(260, 462)
  ok(D.Theme().key == "dark" and #(D.frame.sky or {}) == 0, "dark until you change it: no sky")
  D.page = "switches" D.Size(400, 760)
  local function sw(name) for i = 1, count("switch") do local w = find("switch", i) if w.a.text == name then return w end end end
  ok(sw("Dark") and sw("Dark").b.text == "ON" and sw("Dark").lit and sw("Night drive").b.text == "", "the switches: one theme is on, and it says so")
  local ground = D.frame.bg.r
  click(sw("Light"))
  ok(D.Store().theme == "light" and sw("Light").b.text == "ON" and sw("Dark").b.text == "" and D.frame.bg.r > 0.9 and ground < 0.1, "light: at once, the ground too", D.frame.bg.r)
  ok(sw("Light").a.col < 0.2, "and its words are dark", sw("Light").a.col)
  click(sw("Night drive"))
  D.page = "home" D.Paint()
  local shown = 0 for _, t in ipairs(D.frame.sky) do if t.shown then shown = shown + 1 end end
  ok(shown > 8 + 10, "night drive: a sky and roofs on home", shown)
  local same = calls
  local made0 = #made
  D.Paint()
  ok(#made == made0, "painted again: nothing new is made", #made - made0)
  D.Size(400, 700)
  D.Open("BiSTools:bosses")
  shown = 0 for _, t in ipairs(D.frame.sky) do if t.shown then shown = shown + 1 end end
  ok(shown == 0, "never behind a list", shown)
  D.page = "home" D.Flip("landscape")
  for _, t in ipairs(D.frame.sky) do if t.shown then ok(t.pts[1][4] + t.w <= D.W + 0.01, "the sky stays inside", t.pts[1][4] + t.w) end end
  D.Flip("portrait")
  ok(D.SetTheme("nothing") == false and D.Theme().key == "drive", "a name it does not know: no change")
  D.Store().theme = "gone" ok(D.Theme().key == "dark", "a saved theme that is gone: dark")
  D.SetTheme("dark")
  ok(D.Store().theme == nil, "back to dark")
end

-- THE PHONE'S BODY AND ITS LOOKS (23 Dec 2026, BiS> OS step 1): Glass, Cards, Quiet - light, dark, by the clock; nothing changes
-- for who never picks one
do
  local LK, B = T.DeckLook, T.DeckLook.BODY
  local keepDate, hour = _G.date, 12
  _G.date = function(f) return f == "%H" and string.format("%02d", hour) or keepDate and keepDate(f) or "12:00" end
  local classes = _G.RAID_CLASS_COLORS
  _G.RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
  local pressed = 0
  D.Register{ owner = "BiSLook", key = "p", name = "Lookpage", icon = "Lo", about = "x", page = { kicker = function() return "Resto" end, tabs = function() return { "ONE", "TWO", "THREE" } end,
    big = function() return { word = "GET 5", fn = function() pressed = pressed + 1 end } end,
    rows = function() return { { text = "On you", head = true }, { text = "Flask", right = "In bank 1", act = { fn = function() end } }, { text = "Priestess", tint = "PRIEST" }, { text = "Stout", sw = true, act = { fn = function() end } },
      { text = "Later", head = true }, { text = "Gum", pic = "Interface\\Icons\\X" } } end } }
  D.Store().theme, D.Store().mode, D.Store().clear, D.Store().sw = nil, nil, nil, {}
  D.dayNow = nil
  D.Skin()
  D.page = "home" D.Show() D.Flip() D.Size(260, 462)
  local f = D.frame
  ok(D.Theme().key == "dark" and not D.Theme().slots and not f.edge:IsShown() and not f.rim:IsShown() and not f.key.shown and f.bg.R == D.RADIUS.phone, "nobody picked a look: the phone as it was")
  D.Open("BiSLook:p")
  local old = { row = find("row", 2).h, tab = find("tab").pts[1][5], big = find("big").pts[1][5] }
  ok(find("row", 2).h == 24 and old.tab > old.big and find("pill") == nil, "its tabs on top, its button at the foot, no camera")
  -- GLASS by day
  ok(D.SetTheme("glass") and D.Theme().day and D.Theme().hex.ground == "f2f2f7", "Glass at noon: light, by itself")
  ok(f.edge:IsShown() and f.rim:IsShown() and f.key.shown and f.bg.R == B.screen and D.W == 260 and D.H == 462, "the body stands round the screen; the screen is as big as it was")
  ok(f.edge.top.pts[1][5] == B.edge and f.rim.top.pts[1][5] == B.edge + B.rim and f.edge.sub > f.rim.sub and f.bg.sub > f.edge.sub, "outside the frame's own box: rim, edge, screen over each other in that order")
  ok(f.hit == -9 and f.clamp == -9, "held by its edge, and kept on the screen with it", f.hit)
  ok(find("pill") and find("pill").bg.r == 0 and find("close") == nil, "the camera, no x beside it")
  click(find("pill")) ok(D.foot.shown and not f.shown, "pressed: the phone folds") D.Show()
  local big, tab, row = find("big"), find("tab"), find("row", 2)
  ok(big.pts[1][5] > row.pts[1][5] and tab.pts[1][5] < find("row", 6).pts[1][5], "the button under the title, the tabs at the foot")
  ok(big.bg.a == 1 and big.a.tone == "onFill" and big.a.col == 1 and row.h == 32, "a solid button, white words, taller rows", big.a.tone)
  click(big) ok(pressed == 1, "one press, one time")
  ok(tab.bar.shown == false and tab.bg.a == 1 and find("tab", 2).bg.a == 0, "the open tab is the filled one, no bar at its left")
  local boxes = 0 for _, b in ipairs(f.cardBoxes) do if b.shown then boxes = boxes + 1 end end
  ok(boxes == 2 and find("row", 3).hair and find("row", 3).hair.shown and not (row.hair and row.hair.shown), "rows stand in a box each side of a heading, a hairline between two", boxes)
  ok(find("row", 3).a.col < 0.5, "a priest's name is not white on white", find("row", 3).a.col)
  local pr = { LK.Readable(1, 1, 1, "e5e5ea") } ok(pr[1] < 0.5 and pr[1] > 0.3, "only as dark as it must be", pr[1])
  ok(find("row", 4).pill.a.tone == "onFill", "a switch that is on is filled")
  local a = big
  -- the clock: evening
  hour = 20
  D.LookCheck()
  ok(not D.Theme().day and f.bg.r == 0 and find("title").a.col == 1, "at eight in the evening: dark, by itself", f.bg.r)
  ok(find("row", 3).a.col == 1, "and the priest is white again")
  local n0 = D.dirtyN D.LookCheck() ok(D.dirtyN == n0, "nothing changed: nothing painted")
  D.SetLook("mode", "light") ok(D.Theme().day and D.Store().mode == "light", "picked: light, whatever the clock")
  hour = 21 D.LookCheck() ok(D.Theme().day, "and it stays")
  -- a fight holds it
  D.Fight(true)
  local worn = D.worn
  ok(D.SetTheme("quiet") and D.Theme().key == "glass" and D.worn == worn, "in a fight nothing moves")
  D.SetLook("mode", "auto")
  ok(f.key.mouse == false, "nor can the side key be pressed")
  D.Fight(false)
  ok(D.Theme().key == "quiet" and not D.Theme().day and D.Store().mode == nil, "after it: Quiet, and by the clock", D.Theme().key)
  ok(D.Theme().hex.accent == "a9adf8" and D.Theme().hex.fill == "4f52b2", "Quiet is purple")
  boxes = 0 for _, b in ipairs(f.cardBoxes) do if b.shown then boxes = boxes + 1 end end
  ok(boxes == 0 and find("tab").bg.a == 0 and find("tab").fill.shown, "no boxes; the open tab has a line under its word", boxes)
  ok(find("big").pts[1][5] < find("row", 6).pts[1][5], "its button at the foot")
  D.SetTheme("cards") ok(find("big").bg.g and find("big").a.tone == "onFill" and find("row", 2).h == 32, "Cards")
  D.SetLook("clear", true) ok(D.Theme().hex.dim == "ffffff" and D.Theme().hex.ground == "000000", "High contrast on any of them")
  D.SetLook("clear", nil)
  -- every kind of page, every look, day and night: painted without a word on another look's colour
  for _, key in ipairs({ "glass", "cards", "quiet", "wall" }) do for _, mode in ipairs({ "light", "dark" }) do
    D.SetTheme(key) D.SetLook("mode", mode)
    for _, pg in ipairs({ "home", "switches", "settings", "set:look", "BiSLook:p" }) do
      D.page = pg D.Paint()
      for _, w in ipairs(f.pieces) do if w.shown then for _, fs in ipairs({ w.a, w.b, w.c }) do if fs.said and fs.said ~= "" and fs.worn ~= D.worn then ok(false, "a word in the last look's colour", key .. " " .. pg .. " " .. w.kind .. " " .. fs.said) end end end end
    end
  end end
  -- the Look page
  D.SetTheme("dark") D.SetLook("mode", nil)
  D.page = "set:look" D.Dirty(true)
  ok(find("title").a.text == "Look" and count("seg") == 10 and find("seg", 1).a.text == "Glass" and find("seg", 4).a.text == "Wallpaper", "the Look page: the four, and the ones from before", count("seg"))
  click(find("seg", 1)) ok(D.Theme().key == "glass" and count("seg") == 13, "pressed: at once, and now light or dark too", count("seg"))
  click(find("seg", 6)) ok(D.Store().mode == "dark" and find("seg", 6).lit, "dark")
  click(find("seg", 7)) ok(D.Store().mode == nil and find("seg", 7).lit, "auto")
  click(f.key) ok(D.foot.shown and not f.shown, "the side key folds the phone")
  ok(D.foot.bg.R == 20, "the header wears it too", D.foot.bg.R)
  local worn1 = D.worn
  D.SetLook("mode", "light") ok(D.foot.bg.r > 0.9 and D.foot.a.col < 0.6 and D.worn > worn1, "and changes with it: dark words on a light plate", D.foot.a.col)
  ok(T.hex.ground == "08060d" and T.hex.ink == "ece8f6", "the family's own colours are never touched")
  -- ONE OF EACH (25 Dec 2026, Arn: "kinda repetative"): how it looks is on this page, and on no other
  do
    local function words() local t = {} for _, g in ipairs(D.SwitchGroups()) do t[g[1]] = true for _, s in ipairs(g[2]) do t[s[2]] = true end end return t end
    local has = D.HasSettings
    D.HasSettings = function() return true end local w = words()
    ok(not w.THEME and not w.Glass and not w.Dark and not w["Stronger words"] and w["Read aloud"] and w["Live cards"] and w["Faint code line"], "The phone: nothing about its look")
    D.Show() D.page = "switches" D.Size(400, 760) D.Paint()
    local function row(word) for i = 1, count("switch") do local x = find("switch", i) if x.a.text == word then return x end end end
    local n = 0 for _, g in ipairs(D.SwitchGroups()) do n = n + #g[2] end
    ok(row("Live cards") and row("Read aloud") and not row("Glass") and count("switch") <= n, "each row its own words", count("switch") .. " of " .. n)
    click(row("Live cards")) ok(D.Store().sw.cards == false, "and its own switch") click(row("Live cards")) ok(D.Store().sw.cards == nil, "on again")
    D.HasSettings = function() return false end w = words() ok(w.THEME and w.Glass and w["Stronger words"], "a kit alone has no Look page: there they are") D.HasSettings = has
    -- easier to read = one setting, on every look
    D.Store().easy = { strong = true, speak = true } D.SetTheme("glass") ok(D.Theme().strong, "an older save's stronger words: High contrast here")
    D.SetLook("clear", nil) ok(not D.IsClear() and D.Store().easy.strong == nil and D.Store().easy.speak, "Normal: off, whichever way it was on; the rest of it stays")
    D.SetTheme("dark") D.page = "set:look" D.Dirty(true) D.Paint()
    ok(find("seg", 6).a.text == "Stronger words", "an older look has it too", find("seg", 6).a.text) click(find("seg", 6)) ok(D.strong and find("seg", 6).lit, "on") click(find("seg", 5)) ok(not D.strong and find("seg", 5).lit, "off")
    D.Store().easy = {}
    click(f.key) ok(D.foot.shown and not f.shown, "folded again")
  end
  D.SetLook("mode", nil) D.SetTheme("dark")
  ok(D.foot.bg.r == 0 and D.foot.bg.R == D.RADIUS.head, "back to the one from before")
  D.Show() D.Fight(false)
  D.defs["BiSLook:p"], D.sorted = nil, nil
  _G.date, _G.RAID_CLASS_COLORS = keepDate, classes
  D.dayNow = nil D.page = "home" D.Paint()
end

-- AN APP PULLED OUT (Arn, 22 Nov: "i want them to open in the phone like apps ... its only when i drag a window out that it becomes an
-- app in the screen not in the phone, or if i drag a live tile it stays like a tile")
do
  local down, over = true, false
  local keepB = _G.IsMouseButtonDown
  _G.IsMouseButtonDown = function() return down end
  assert(loadfile("DeckWindows.lua"))()
  local words, heard, off = "", 0, false
  D.Register{ owner = "BiSWin", key = "a", name = "Wind", icon = "Wi", order = 0.1, page = { tabs = function() return { "ONE", "TWO" } end,
    find = function() return { get = function() return words end, set = function(v) words = v end } end,
    rows = function(tab) local o = { { text = "T" .. tab .. words, act = { word = "hear", fn = function() heard = heard + 1 end } }, { text = "Go", act = { word = "go", fn = function() D.Open("BiSWin:b") end } },
      { text = "Away", act = { word = "x", fn = function() D.page = "home" end } } } for k = 4, 40 do o[k] = { text = "r" .. k } end return o end,
    hero = function() return { art = "model", creature = 1234, big = "Magra" } end } }
  D.Register{ owner = "BiSWin", key = "b", name = "Other", icon = "Ot", order = 0.2, state = function() return off and "off" or "on" end, page = { text = function() return "other" end } }
  D.Register{ owner = "BiSWin", key = "c", name = "Opens", icon = "Op", order = 0.3, open = function() end }
  D.frame.IsMouseOver = function() return over end
  D.Store().sw, D.Store().off = {}, nil
  D.page = "home" D.Show() D.Flip("portrait") D.Size(300, 620)
  local function icon2(name) for k = 1, count("app") do local w = find("app", k) if w.c.text == name or (w.a.text == name and w.c.text == "") then return w end end end
  local function wfind(s, kind, k) local c = 0 for _, w in ipairs(s.frame.pieces) do if w.shown and w.kind == kind then c = c + 1 if c == (k or 1) then return w end end end end
  ok(icon2("Wind").dragApp == "BiSWin:a" and not icon2("Opens").dragApp, "an app with a page can be dragged out; one that opens its own window can not")
  click(icon2("Wind"))
  ok(D.page == "BiSWin:a" and find("out") and find("model") == nil and D.frame.model and D.frame.model.shown, "an icon opens it IN the phone, with the creature's model")
  do  -- (the wide phone's check went with it, 21 Dec)
    local mo = D.frame.model
    D.Flip("portrait") D.Size(300, 620) D.Paint()
    local hw = find("hero")
    ok(mo.w < hw.w and mo.h >= hw.h - 4, "a low picture: the model at its right, the whole height, as before")
  end
  do  -- a creature never met: asked again, not for ever
    local mo, asks, clock, file, keepT = D.frame.model, 0, 1000, 0, _G.GetTime
    mo.SetCreature = function() asks = asks + 1 end
    mo.GetModelFileID = function() return file end
    _G.GetTime = function() return clock end
    D.frame.modelKey = nil
    for _ = 1, 12 do clock = clock + 1 D.Paint() end
    ok(asks == 6, "a model that does not come is asked six times, then left", asks)
    D.frame.modelKey, asks, file = nil, 0, 77
    for _ = 1, 5 do clock = clock + 1 D.Paint() end
    ok(asks == 1, "one that came is not asked again", asks)
    mo.SetCreature, mo.GetModelFileID, _G.GetTime = nil, nil, keepT
  end
  do  -- A MODEL IGNORES ITS FRAME'S ALPHA (21 Dec, Arn's dungeon shots: the boss stood bright through fights and in BiS Memories' clean shots)
    local mo = D.frame.model
    ok(mo.shown and not D.ModelAway(), "the model stands")
    fire("PLAYER_REGEN_DISABLED")
    ok(mo.shown, "a fight: the model stays, the phone does not fade any more")
    D.Paint() ok(mo.shown, "and at the next paint")
    fire("PLAYER_REGEN_ENABLED") ok(mo.shown and D.frame.modelKey, "after it: back, dressed again")
    UIParent:SetAlpha(0)
    ok(not mo.shown, "the interface faded (BiS Memories' clean shot): gone the same moment, no paint needed")
    D.Paint() ok(not mo.shown, "and kept away while faded")
    UIParent:SetAlpha(0.4) ok(not mo.shown, "still under half: away")
    UIParent:SetAlpha(1) ok(mo.shown and D.frame.modelKey, "the interface back: the model back")
    local p0 = D.paints UIParent:SetAlpha(0.9) ok(D.paints == p0, "an alpha that changes nothing paints nothing")
  end
  click(find("back"))
  ok(not D.frame.model.shown, "home: no model left standing")
  -- dragged out by its icon
  local tile = icon2("Wind")
  cx, cy = 900, 600
  tile.scripts.OnDragStart(tile)
  local s = D.winSurfs["BiSWin:a"]
  ok(s and s.frame.shown and s.frame.isMoving and D.IsOut("BiSWin:a") and D.page == "home" and D.surf == D.mainSurf, "dragged out: under the mouse, the phone stays where it was")
  ok(tile.shown, "and the piece that is dragged is not painted away")
  s.frame.GetPoint = function() return "TOP", UIParent, "BOTTOMLEFT", 900, 614 end
  tile.scripts.OnDragStop(tile)
  ok(not s.frame.isMoving and s.frame.shown and D.Wins()["BiSWin:a"].pos[3] == 900 and D.Wins()["BiSWin:a"].w == nil and s.W == D.WinWide(), "let go: it stands there, kept")
  ok(not wfind(s, "clock") and not wfind(s, "home") and not wfind(s, "railapp") and not wfind(s, "back") and wfind(s, "close") and wfind(s, "size") and wfind(s, "code") and wfind(s, "title").a.text == "Wind", "a window: its name, x, the corner, the faint code")
  ok(s.frame.corner.mouse, "its corner")
  -- its own tab, search, scroll; the phone's own beside it
  click(wfind(s, "tab", 2))
  ok(wfind(s, "row").a.text == "T2" and D.defs["BiSWin:a"].tab ~= 2, "its own tab")
  D.Open("BiSWin:a") ok(D.page == "home" and wfind(s, "row").a.text == "T2" and D.defs["BiSWin:a"].tab ~= 2, "asked for again: no second one on the phone, and its tab stays")
  local e = s.frame.find
  e.text = "bell" e.scripts.OnTextChanged(e, true)
  ok(words == "bell" and D.surf == D.mainSurf, "its own search line")
  D.winRoot.scripts.OnUpdate(D.winRoot, 0.2)
  ok(wfind(s, "row").a.text == "T2bell", "painted at once while typing", wfind(s, "row").a.text)
  words = "" D.WinPaint("BiSWin:a", true)
  local first = wfind(s, "row").a.text
  wheel(s.frame, -1, D.winRoot)
  ok((s.skip or 0) > 0 and (D.skip or 0) == 0, "its own wheel", tostring(s.skip))
  wheel(s.frame, 1, D.winRoot)
  heard = 0 click(wfind(s, "row")) ok(heard == 1, "a row does what it does in the phone")
  -- it opens another app: on the phone
  click(wfind(s, "row", 2))
  ok(D.page == "BiSWin:b" and s.frame.shown and s.page == "BiSWin:a", "another app opens on the phone, the window stays")
  click(find("back"))
  -- resized
  cx, cy, down = 500, 500, true
  s.frame.corner.scripts.OnMouseDown(s.frame.corner, "LeftButton")
  cx, cy = 560, 440
  D.winRoot.scripts.OnUpdate(D.winRoot, 0.06)
  ok(s.W > D.WIN_W and s.H > 0 and not s.hug and D.W == 300, "the corner: this window, not the phone", s.W)
  down = false
  D.winRoot.scripts.OnUpdate(D.winRoot, 0.06)
  ok(D.winGrip == nil and D.Wins()["BiSWin:a"].w == s.W, "let go and never told: kept")
  s.frame.corner.scripts.OnDoubleClick(s.frame.corner) ok(s.W == D.WinWide() and s.hug and s.H <= D.H and D.Wins()["BiSWin:a"].w == nil, "double-click: its normal size")
  -- a beat with nothing new paints nothing
  D.winRoot.scripts.OnUpdate(D.winRoot, 1.1)
  local was = D.paints
  D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) ok(D.paints == was, "nothing new: not painted")
  D.Phone(D.Dirty) D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) ok(D.paints == was + 1, "something new: once")
  -- a fight
  fire("PLAYER_REGEN_DISABLED")
  ok((s.frame.alpha or 1) == 1 and s.frame.mouse and s.frame.strata == D.FIGHT_STRATA and s.frame.corner.mouse, "a fight: as clear as ever, under the bars")
  local any
  for _, w in ipairs(s.frame.pieces) do if w.shown and w.mouse then any = w.kind end end
  ok(any and e.shown, "its pieces take clicks", any)
  ok(s.frame.model and s.frame.model.shown, "and its model stands")
  fire("PLAYER_REGEN_ENABLED") ok((s.frame.alpha or 1) == 1 and s.frame.mouse and s.frame.strata == D.STRATA, "after it: in front again")
  D.WinPaint("BiSWin:a", true) ok(s.frame.model and s.frame.model.shown, "its model back")
  UIParent:SetAlpha(0) ok(not s.frame.model.shown, "the interface faded: the window's model gone at once too")
  UIParent:SetAlpha(1) D.winRoot.scripts.OnUpdate(D.winRoot, 0.2) ok(s.frame.model.shown, "back: painted on the next beat, the model with it")
  D.Store().sw.pinfight = false fire("PLAYER_REGEN_DISABLED") ok(not s.frame.shown, "or gone, with the switch") fire("PLAYER_REGEN_ENABLED") ok(s.frame.shown, "and back")
  D.Store().sw.pinfight = nil
  -- the phone shut: it stays
  D.Hide() ok(s.frame.shown and not D.frame.shown, "the phone shut: the window stays")
  click(wfind(s, "row", 2)) ok(D.frame.shown and D.page == "BiSWin:b", "what it opens opens the phone") click(find("back"))
  -- x, over the phone, home
  click(wfind(s, "close")) ok(not s.frame.shown and not D.IsOut("BiSWin:a"), "x: back into the phone")
  D.KindKeep("BiSWin:a", "hug") D.Open("BiSWin:a") click(find("out")) ok(s.frame.shown and D.page == "home", "OUT: out, the phone goes home")
  down, over = true, true
  s.frame.scripts.OnDragStart(s.frame) s.frame.scripts.OnDragStop(s.frame)
  ok(not s.frame.shown and not D.IsOut("BiSWin:a"), "dropped on the phone: back into it")
  over = false
  -- IT STAYS IN A FIGHT (Arn, 23 Dec: "let me click the move on to next if i am in combat")
  do
    local stay, next1, end1 = true, 0, 0
    D.Register{ owner = "BiSWin", key = "s", name = "Stay", order = 0.4, page = { fight = function() return stay end, big = function() return { word = "NEXT", fight = true, fn = function() next1 = next1 + 1 end } end,
      keys = function() return { { word = "MAP", fn = function() end1 = end1 + 1 end } } end } }
    D.Show() D.Open("BiSWin:s") D.Fight(true)
    local f = D.frame
    ok(f.strata == D.STRATA, "and in front, so the press arrives", f.strata)
    ok(f.mouse and find("big").mouse and find("key").mouse and find("back").mouse, "a fight: every key of it can be pressed")
    click(find("big")) click(find("key")) ok(next1 == 1 and end1 == 1, "pressed in the fight, both", next1 .. "/" .. end1)
    stay = false D.Dirty(true) ok(f.strata == D.FIGHT_STRATA and find("big").mouse, "no trip any more: under the bars like the rest")
    stay = true D.Dirty(true) D.Phone(function() D.page = "BiSWin:b" end) D.Paint() ok(f.strata == D.FIGHT_STRATA, "another page: under the bars")
    D.Fight(false) ok(f.alpha == 1, "after it: as ever")
    D.WinOut("BiSWin:s") local sw = D.winSurfs["BiSWin:s"] D.Fight(true)
    ok(sw.frame.strata == D.STRATA and wfind(sw, "big").mouse, "out of the phone: the same")
    click(wfind(sw, "big")) ok(next1 == 2, "pressed there") stay = false D.WinPaint("BiSWin:s", true) ok(sw.frame.strata == D.FIGHT_STRATA, "and under the bars when it is over")
    D.Fight(false) D.WinClose("BiSWin:s") D.defs["BiSWin:s"], D.sorted = nil, nil D.page = "home" D.Paint()
  end
  -- SEVERAL APPS AT ONCE (Arn, 23 Dec: "need multi app support pop this window out so i can use other apps")
  D.WinOut("BiSWin:a") D.Phone(D.Open, "BiSWin:b")
  ok(find("out").a.text == "POP OUT" and s.frame.shown and D.page == "BiSWin:b" and D.Showing("BiSWin:a") and D.Showing("BiSWin:b") and not D.Showing("BiSWin:c"), "one out, another on the phone: both in front of you")
  s.tab, s.phoneTab = 2, D.defs["BiSWin:a"].tab
  D.winRoot.scripts.OnUpdate(D.winRoot, 1.1)                 -- (a look just went by, nothing is waiting)
  ok(D.Open("BiSWin:a") and D.page == "BiSWin:b" and s.frame.alpha == 0.35 and s.tab == 2, "opened again: its window comes forward, the phone keeps its page, the window its tab")
  D.winRoot.scripts.OnUpdate(D.winRoot, 0.16) ok(s.frame.alpha == 1, "one blink", s.frame.alpha)
  local was = D.defs["BiSWin:a"].tab
  D.defs["BiSWin:a"].tab = was == 1 and 2 or 1 s.tab = was or 2 D.Open("BiSWin:a") ok(s.tab == D.defs["BiSWin:a"].tab, "opened at a tab: the window goes there") D.defs["BiSWin:a"].tab = was
  D.page = "home" D.Hide()
  D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) words = "zz" D.Dirty(true) D.winRoot.scripts.OnUpdate(D.winRoot, 0.16)
  ok(wfind(s, "row", 1).a.said:find("zz", 1, true) and D.Showing("BiSWin:a") and not D.Showing("BiSWin:b"), "the phone shut: what changed is on the window at once", wfind(s, "row", 1).a.said)
  words = "" D.Show() D.WinClose("BiSWin:a")
  D.WinOut("BiSWin:a") click(wfind(s, "row", 3)) ok(not D.IsOut("BiSWin:a") and not s.frame.shown, "it goes home: the window closes")
  -- its tool is switched off: gone, its place kept
  D.WinOut("BiSWin:b") local sb = D.winSurfs["BiSWin:b"]
  ok(sb.frame.shown, "another one out")
  off = true D.Phone(D.Dirty) D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) ok(not sb.frame.shown and D.IsOut("BiSWin:b"), "switched off: gone, its place kept")
  off = false D.Phone(D.Dirty) D.winRoot.scripts.OnUpdate(D.winRoot, 1.1) ok(sb.frame.shown, "on again: back")
  D.Off(true) ok(not sb.frame.shown, "the deck off: nothing of it left") D.Off(false) ok(sb.frame.shown, "on: back")
  D.SetTheme("light") D.SetTheme("dark")
  -- an error in a window's app never leaves the phone on the wrong surface
  D.Register{ owner = "BiSWin", key = "e", name = "Err", order = 0.4, page = { rows = function() error("boom") end } }
  D.WinOut("BiSWin:e") ok(D.surf == D.mainSurf and D.frame ~= D.winSurfs["BiSWin:e"].frame, "an error: the phone is the phone")
  D.WinClose("BiSWin:e") D.WinClose("BiSWin:b")
  D.winRoot.scripts.OnUpdate = D.winRoot.scripts.OnUpdate
  ok(next(D.Wins()) == nil and D.winRoot.scripts.OnUpdate == nil, "none out: no beat")
  for k = #made, 1, -1 do if made[k].secureTemplate then ok(false, "nothing secure") end end
  D.defs["BiSWin:a"], D.defs["BiSWin:b"], D.defs["BiSWin:c"], D.defs["BiSWin:e"] = nil, nil, nil, nil
  _G.IsMouseButtonDown = keepB
  D.page = "home" D.Paint()
end
-- an older copy loading after: refused; a newer one takes over the data and builds its own frame
-- WHAT WAITS FOR THE END OF A FIGHT (Arn, 29 Dec 2026: "leave it movable and just lock anyhting that cant be clicked in combat")
do
  local ran, opened, set = 0, 0, 0
  local keep = D.Store().sw.casts
  D.Register{ owner = "BiSWait", key = "a", name = "Waiter", order = 0.31, page = {
    big = function() return { word = "CAST", spell = "Lesser Heal", tip = "Heals" } end,
    keys = function() return { { word = "MAP", tip = "The map", fn = function() ran = ran + 1 end } } end,
    find = { get = function() return "" end, set = function() end },
    rows = function() return { { text = "Potion", act = { item = "item:13446" } }, { text = "Plain", act = { fn = function() ran = ran + 1 end } }, { text = "Both", act = { fn = function() end }, side = { word = "USE", item = "item:13446" } } } end } }
  D.Register{ owner = "BiSWait", key = "o", name = "Opener", order = 0.32, open = function() opened = opened + 1 end }
  D.Show() D.Open("BiSWait:a") D.Paint()
  local lost = 0
  if D.frame.find then D.frame.find.ClearFocus = function() lost = lost + 1 end end
  GAME.fight = true D.Fight(true)
  ok(lost >= 1, "a pull: the keyboard walks again")
  local big, key = find("big"), find("key")
  ok(big.a.tone == "dim" and big.tip == D.AFTER_FIGHT and big.mouse, "a key that casts: grey, and its tip says why", tostring(big.a.tone) .. " " .. tostring(big.tip))
  ok(key.a.tone ~= "dim" and key.tip == "The map", "a plain one: as ever", key.a.tone)
  click(key) ok(ran == 1, "and it works")
  local r1, r2 = find("row", 1), find("row", 2)
  ok(r1.a.tone == "dim" and r1.tip == D.AFTER_FIGHT and r2.a.tone ~= "dim", "rows the same way", tostring(r1.a.tone) .. " " .. tostring(r2.a.tone))
  click(r2) ok(ran == 2, "a plain row works")
  ok(find("side").tip == D.AFTER_FIGHT and find("side").a.tone == "dim" and find("row", 3).a.tone ~= "dim", "a row's own key that uses a thing waits, the row does not")
  ok(find("gear").tip == D.AFTER_FIGHT, "SETTINGS waits", find("gear").tip)
  local was = D.page click(find("gear")) ok(D.page == was, "and opens nothing", D.page)
  -- its settings stood open when the fight began: nothing on them is switched
  D.page = "switches" D.Paint()
  local dead, seen = 0, 0
  for _, w in ipairs(D.frame.pieces) do if w.shown and w.act and (w.kind == "row" or w.kind == "switch" or w.kind == "key") then seen = seen + 1 if D.Waits(w) then dead = dead + 1 end end end
  ok(seen > 0 and dead == seen, "the switches wait", dead .. "/" .. seen)
  local acted = 0
  for _, w in ipairs(D.frame.pieces) do if w.shown and w.act and D.Waits(w) then w.act = function() acted = acted + 1 end w.scripts.OnClick(w, "LeftButton") end end
  ok(acted == 0, "pressed: nothing happens", acted)
  ok(not D.Waits(find("back") or find("home")) , "the way back does not")
  D.trail = {} D.page = "home" D.Paint()
  ok(D.OpenWaits(D.defs["BiSWait:o"]) and not D.OpenWaits(D.defs["BiSWait:a"]), "an app with a window of its own waits, a page does not")
  D.Open("BiSWait:o") ok(opened == 0, "it is not opened in a fight")
  GAME.fight = false D.Fight(false)
  ok(D.frame.strata == D.STRATA, "after it: in front again", D.frame.strata)
  D.Open("BiSWait:o") ok(opened == 1, "after it: opened")
  D.Open("BiSWait:a") D.Paint()
  ok(find("row", 1).a.tone ~= "dim" and find("big").tip ~= D.AFTER_FIGHT and find("gear").tip ~= D.AFTER_FIGHT and not D.Waits(find("big")), "after it: nothing waits", tostring(find("row", 1).a.tone))
  D.Store().sw.casts = keep
  D.defs["BiSWait:a"], D.defs["BiSWait:o"], D.sorted, D.page, D.trail = nil, nil, nil, "home", {} D.Paint()
end

-- THE BUTTONS THAT CAST (probed by Arn, 22 Nov): on their own root, laid over the drawn ones by numbers, never in a fight
do
  ok(secureMade == 0, "nothing secure so far", secureMade)
  local drivers = {}
  _G.RegisterStateDriver = function(fr, what, cond) drivers[fr] = what .. " " .. cond end
  assert(loadfile("DeckOverlay.lua"))()
  local go, said, bagOk, used = { word = "CAST", spell = "Windfury Weapon" }, nil, true, 0
  D.Register{ owner = "BiSCast", key = "a", name = "Cast", order = 0.1,
    card = { prio = function() return 9 end, lines = function() return { "CAST", "", "x", "" } end, buttons = function() return { { word = "TARGET", macro = "/target party1" } } end },
    page = { big = function() return go end, keys = function() return { { word = "EAT", item = 1234 }, { word = "PLAIN", fn = function() used = used + 1 end } } end,
      rows = function() return { { text = "Totem", act = { word = "cast", spell = "Magma Totem" }, side = { word = "SKIP", fn = function() used = used + 10 end } }, { text = "no" } } end } }
  local def = D.defs["BiSCast:a"]
  -- every piece knows where it stands: its own numbers on the deck's corner
  local function rect(fr, l, t2)
    fr.GetLeft, fr.GetTop = function() return l end, function() return t2 end
    fr.GetHeight = function(self) return self.h end
    fr.IsMouseOver = function() return false end
  end
  local function lay(fr) rect(fr, 100, 900) for _, w in ipairs(fr.pieces) do local p = w.pts[1] if p then rect(w, 100 + (p[4] or 0), 900 + (p[5] or 0)) end end end
  D.Store().sw = {}
  D.Show() D.Flip("portrait") D.Size(300, 620)
  D.Open("BiSCast:a")
  lay(D.frame) D.Paint() lay(D.frame) D.Paint()
  local list = D.overOf[D.mainSurf]
  ok(list and #list == 3 and D.overRoot and drivers[D.overRoot] == "visibility [combat] hide; show", "big, a key and a row: three, on a root a fight hides", list and #list)
  local big
  for _, b in ipairs(list) do if b.piece.kind == "big" then big = b end end
  ok(big and big.attr["*type1"] == "spell" and big.attr["*spell1"] == "Windfury Weapon" and big.parent == D.overRoot and big.pts[1][2] == UIParent, "it casts; it stands on UIParent, not on the deck")
  ok(big.w == find("big").w * (find("big").scale or 1) and find("big").a.text == "CAST" and not find("big").tip, "as big as the drawn one, which is not dim")
  for _, b in ipairs(list) do if b.piece.kind == "key" then ok(b.attr["*type1"] == "item" and b.attr["*item1"] == "item:1234", "an item") elseif b.piece.kind == "row" then ok(b.attr["*spell1"] == "Magma Totem", "a row") end end
  -- ITS OWN KEYS KEEP THEIR ROOM (Arn, 23 Nov: "skip does not hide the item" - the row's secure click lay over SKIP)
  for _, b in ipairs(list) do if b.piece.kind == "row" then ok(b.w == (b.piece.w - 57) * (b.piece.scale or 1), "a row's secure click stops short of its SKIP key", b.w .. " of " .. b.piece.w) end end
  D.Paint() ok(D.overOf[D.mainSurf][1] == list[1] and D.overN == 3, "painted again: the same ones")
  -- a click: the last word, then used
  big.scripts.PreClick(big) big.scripts.PostClick(big)
  ok(big.attr["*type1"] == "spell" and D.Mine().live ~= nil, "pressed: it casts")
  local after = 0
  go = { word = "FIND", macro = "/targetexact Sneed", after = function() after = after + 1 end }
  D.Paint() big.scripts.PostClick(big, "LeftButton", true) big.scripts.PostClick(big, "LeftButton", false)
  ok(after == 1, "what comes after it: once a click", after)
  go = { word = "GIVE", spell = "Innervate", unit = "party2" }
  D.Paint() ok(big.attr["*spell1"] == "Innervate" and big.attr.unit == "party2", "a spell on a groupmate")
  go = { word = "NEXT", spell = "Disenchant", bag = 0, slot = 4, ok = function() return bagOk end }
  D.Paint() ok(big.attr.unit == nil and big.attr["target-bag"] == 0 and big.attr["target-slot"] == 4 and big.attr["*spell1"] == "Disenchant", "a spell on an item in your bags")
  big.scripts.PreClick(big) ok(big.attr["*type1"] == "spell", "still that item: it goes")
  bagOk = false big.scripts.PreClick(big) ok(big.attr["*type1"] == nil, "the item moved: the click does nothing")
  ok(big.attr.type1 == nil and big.attr["shift-type1"] == nil, "(one name for every modifier: \"*type1\" - a Shift-click finds it too)")
  D.Paint() ok(big.attr["*type1"] == "spell", "and the next paint aims again") bagOk = true
  do local b = big bagOk = false big.scripts.PreClick(big) bagOk = true ok(b.latch ~= nil, "(refused: latched)") D.OverlayClear(D.mainSurf) ok(b.latch == nil, "a button put away forgets a refused click's latch (it is used again for another row)") lay(D.frame) D.Paint() big = nil for _, x in ipairs(D.overOf[D.mainSurf] or {}) do if x.piece.kind == "big" then big = x end end end
  -- under the mouse: put away, and back
  D.frame.scripts.OnDragStart(D.frame) ok(D.overN == 0, "the deck is dragged: put away")
  D.frame.scripts.OnDragStop(D.frame) lay(D.frame) D.Paint() ok(D.overN == 3, "let go: back", D.overN)
  D.Hide() ok(D.overN == 0, "the phone shut: none") D.Show() lay(D.frame) D.Paint() ok(D.overN == 3, "open: back")
  -- a fight: nothing secure is touched
  GAME.fight = true
  fire("PLAYER_REGEN_DISABLED")
  local fine, why = pcall(function() D.Paint() D.Hide() D.Show() D.Flip() D.Flip() D.page = "home" D.Paint() end)
  ok(fine, "a fight: the deck does all it does, no secure button is touched", why)
  D.Hide()
  GAME.fight = false
  fire("PLAYER_REGEN_ENABLED")
  for _, m2 in ipairs(made) do if m2.scripts.OnEvent and m2.events.PLAYER_REGEN_ENABLED then m2.scripts.OnEvent(m2, "PLAYER_REGEN_ENABLED") end end
  ok(D.overN == 0, "shut in the fight: nothing left behind after it", D.overN)
  -- the card's button, pulled out
  D.Show() D.Flip("portrait") D.page = "home" lay(D.frame) D.Paint() lay(D.frame) D.Paint()
  local tgt for _, b in ipairs(D.overOf[D.mainSurf] or {}) do if b.attr["*macrotext1"] == "/target party1" then tgt = b end end
  ok(tgt and tgt.piece.kind == "cardbtn", "a live card's secure button", D.overN)
  D.WinOut("BiSCast:a", nil, "bar") local pf = D.winSurfs["BiSCast:a"] lay(pf.frame) D.WinPaint("BiSCast:a", true)
  ok(D.overOf[pf] and #D.overOf[pf] == 1 and D.overOf[pf][1].piece.kind == "barkey", "and on the bar")
  D.WinClose("BiSCast:a") ok(not D.overOf[pf], "back: gone from there") pf.W = nil
  do -- the question lies over the page: nothing secure under it
    D.page = "home" lay(D.frame) D.Paint() local function n1() return D.overOf[D.mainSurf] and #D.overOf[D.mainSurf] or 0 end
    local before = n1() D.Ask("BiSCast:a") D.askFrame.GetLeft, D.askFrame.GetTop, D.askFrame.GetWidth, D.askFrame.GetHeight = function() return 0 end, function() return 5000 end, function() return 5000 end, function() return 9000 end
    D.Paint() ok(before > 0 and n1() == 0, "the question: no secure button under it", before .. " > " .. n1()) D.askFrame.GetLeft, D.askFrame.GetTop, D.askFrame.GetWidth, D.askFrame.GetHeight = nil, nil, nil, nil D.AskEnd() D.Paint() ok(n1() == before, "gone: they are back")
  end
  -- a window, and what it covers
  D.Open("BiSCast:a") lay(D.frame) D.Paint() lay(D.frame) D.Paint()
  D.WinOut("BiSCast:a") local s = D.winSurfs["BiSCast:a"] D.page = "BiSCast:a" s.hug, s.W, s.H = nil, 300, 420 s.frame:SetSize(300, 420) lay(s.frame) D.WinPaint("BiSCast:a", true) lay(s.frame) D.WinPaint("BiSCast:a", true)
  ok(D.overOf[s] and #D.overOf[s] == 3, "a window has its own")
  lay(D.frame) D.Paint() ok(not D.overOf[D.mainSurf] or #D.overOf[D.mainSurf] < 3, "the phone's under it are put away")
  D.WinClose("BiSCast:a") ok(not D.overOf[s], "closed: gone")
  -- the switch
  D.Store().sw.casts = false D.Paint() ok(D.overN == 0 and find("big").tip:find("Switched off"), "the switch: none, and it says why") D.Store().sw.casts = nil
  D.OverlayClear(D.mainSurf)
  D.defs["BiSCast:a"] = nil
  for _, w in ipairs(D.frame.pieces) do w.GetLeft, w.GetTop = nil, nil end
  D.frame.GetLeft, D.frame.GetTop = nil, nil
  D.page = "home" D.Show()
end
-- WHAT A PRESS IS DOING (21 Dec, Arn on Consumes: "I should see the gcd before I can click the next one, a cast bar as I'm applying
-- the oil, and another indicator that I'm eating food and the 10 seconds I need to wait for the buff to apply")
do
  assert(loadfile("DeckAct.lua"))()
  local clock, cds, cast, auras = 500, {}, nil, {}
  local keepS = rawget(_G, "C_Spell")
  local keepT, keepC, keepU, keepA = _G.GetTime, rawget(_G, "C_Container"), rawget(_G, "UnitCastingInfo"), rawget(_G, "C_UnitAuras")
  _G.GetTime = function() return clock end
  _G.C_Container = { GetItemCooldown = function(id) local c = cds[id] if c then return c[1], c[2], 1 end return 0, 0, 1 end }
  _G.UnitCastingInfo = function(u) if u == "player" and cast then return "Brilliant Wizard Oil", "", 1, cast[1], cast[2], false, 7, false, 25123 end end
  _G.C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return auras[id] end }
  D.Register{ owner = "BiSAct", key = "a", name = "Act", order = 0.1, page = { rows = function() return {
    { text = "Flask", act = { word = "USE", item = "item:13512" } },
    { text = "Fish", act = { word = "USE", item = "item:13931", eat = 10 } },
    { text = "Oil", act = { word = "USE", macro = "/use item:20749\n/use 16" } },
    { text = "Plain", act = { word = "go", fn = function() end } } } end } }
  local function rect(fr, l, t2) fr.GetLeft, fr.GetTop = function() return l end, function() return t2 end fr.GetHeight = function(self) return self.h end fr.IsMouseOver = function() return false end end
  local function lay(fr) rect(fr, 100, 900) for _, w in ipairs(fr.pieces) do local p = w.pts[1] if p then rect(w, 100 + (p[4] or 0), 900 + (p[5] or 0)) end end end
  D.Store().sw = {}
  D.Show() D.Flip("portrait") D.Size(300, 620) D.Open("BiSAct:a")
  lay(D.frame) D.Paint() lay(D.frame) D.Paint()
  local function row(name) for k = 1, count("row") do local w = find("row", k) if w.a.text == name then return w end end end
  local function btn(name) for _, b in ipairs(D.overOf[D.mainSurf] or {}) do if b.piece == row(name) then return b end end end
  local function press(name) local b = btn(name) b.scripts.PreClick(b, "LeftButton") b.scripts.PostClick(b, "LeftButton", false) end
  local ev = D.actEv
  local function hear(e, ...) ev.scripts.OnEvent(ev, e, ...) end
  local function run(s) local f = D.actTick local n = 0 while s > 0 and f and f.on do clock = clock + 0.05 s = s - 0.05 f.scripts.OnUpdate(f, 0.05) n = n + 1 end return n end
  local flask, fish, oil = row("Flask"), row("Fish"), row("Oil")
  ok(flask and fish and oil and btn("Flask") and btn("Oil") and D.ActKey(btn("Oil").sec) == "i20749", "three secure rows, the oil known by its macro's item")
  ok(next(ev.events) == nil and not (D.actTick and D.actTick.on), "nothing pressed: nothing heard, nothing running")
  ok(not row("Plain").actKey, "a plain row wears nothing")
  -- THE GCD: the item's own cooldown as the client's sweep over the chip, set once
  cds[13512] = { 499.5, 1.5 }
  D.Paint()
  local cd = flask.actCd
  ok(cd and cd.shown and cd.cdAt == 499.5 and cd.cdDur == 1.5, "the global cooldown: swept over the chip", cd and tostring(cd.cdAt))
  D.Paint() D.Paint() ok(cd.cdSet == 1, "painted again: not set again", cd.cdSet)
  ok(cd.noNumbers == true, "no client numbers over the chip (bigger than the chip)")
  cds[13512] = nil D.Paint() ok(not cd.shown, "over: gone")
  -- an instant use: DONE, then the row's own word
  press("Flask")
  ok(ev.events.UNIT_SPELLCAST_SUCCEEDED == "player" and ev.events.UNIT_SPELLCAST_START == "player", "pressed: its own casts heard, the player's only")
  cds[13512] = { clock, 1.5 }
  hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c1", 17627)
  ok(flask.v.text == "DONE" and flask.actCd.shown, "used: DONE on its chip, the cooldown swept at once", flask.v.text)
  run(3)
  ok(flask.v.text == "USE" and not D.actTick.on and next(ev.events) == nil, "a moment later: its word back, nothing running or heard", flask.v.text)
  cds[13512] = nil D.Paint()
  -- THE OIL: a cast bar on the chip
  press("Oil")
  cast = { clock * 1000, (clock + 3) * 1000 }
  hear("UNIT_SPELLCAST_START", "player", "c2", 25123)
  run(1.5)
  local fill = oil.actFill
  ok(fill and fill.shown and math.abs(fill.w - oil.vb.w * 0.5) < oil.vb.w * 0.05 and oil.v.text == "1.5", "the oil: the chip half full, 1.5 s left", fill and (fill.w .. " of " .. oil.vb.w .. " " .. tostring(oil.v.text)))
  ok(oil.vb.w >= D.ACT_W, "the chip wide enough for its seconds", oil.vb.w)
  ok(fill == oil.vb.actBar and fill.box == oil.vb and not oil.actBar, "the bar is ON the chip, never on the row behind it")
  ok(fill.l.shown and fill.m.shown and not fill.r.shown and fill.l.w == oil.vb.h / 2 and fill.l.w + fill.m.w == fill.w, "half way: its round end and the middle, no corner sticks out", fill.l.w)
  fill:Fill(4) ok(fill.l.shown and fill.l.w == 4 and not fill.m.shown and not fill.r.shown, "just begun: a slice of the round end")
  fill:Fill(oil.vb.w) ok(fill.r.shown and fill.r.w == oil.vb.h / 2 and fill.l.w + fill.m.w + fill.r.w == oil.vb.w, "full: as wide as the chip, both ends round") run(0.1)
  local bp = oil.b.pts[#oil.b.pts]
  ok(bp and bp[1] == "RIGHT" and bp[2] == oil.vb and bp[3] == "LEFT", "the row's own words step left of the wider chip")
  D.Paint() run(0.1) ok(oil.vb.w >= D.ACT_W and oil.actFill.shown, "a paint in the middle keeps the bar", oil.vb.w)
  hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c3", 99) ok(oil.v.text ~= "DONE", "another cast's end is not this one")
  hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c2", 25123)
  ok(oil.v.text == "DONE" and not oil.actFill.shown, "on the weapon: DONE", oil.v.text)
  run(3) cast = nil
  ok(oil.v.text == "USE" and oil.vb.w < D.ACT_W, "and back to its own size and word", oil.vb.w)
  bp = oil.b.pts[#oil.b.pts]
  ok(#oil.b.pts == 1 and bp[2] == oil and bp[3] == "RIGHT", "and its words back in their place")
  press("Oil") cast = { clock * 1000, (clock + 3) * 1000 }
  hear("UNIT_SPELLCAST_START", "player", "c4", 25123) run(1) hear("UNIT_SPELLCAST_INTERRUPTED", "player", "c4", 25123)
  ok(oil.v.text == "STOP", "moved in the middle: STOP", oil.v.text) run(3) cast = nil
  -- THE FISH: eating, ten seconds to the buff
  press("Fish")
  hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c5", 18233)
  run(3)
  ok(fish.v.text == "EAT 7" and fish.actFill.shown, "eating: EAT 7, the bar filling", fish.v.text)
  auras[18233] = { spellId = 18233 } hear("UNIT_AURA", "player")
  run(7.2)
  ok(fish.v.text == "DONE", "ten seconds: DONE", fish.v.text) run(3) auras[18233] = nil
  press("Fish") hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c6", 18233)
  hear("UNIT_AURA", "player") ok(fish.v.text ~= "STOP", "an eating aura never seen is never judged")
  auras[18233] = {} hear("UNIT_AURA", "player") run(2) auras[18233] = nil hear("UNIT_AURA", "player")
  ok(fish.v.text == "STOP", "stood up before the buff: STOP", fish.v.text) run(3)
  -- a press that starts nothing: forgotten
  press("Flask") ok(next(ev.events) ~= nil, "armed") clock = clock + 2 runAfters()
  ok(next(ev.events) == nil and D.actArm == nil, "nothing came: not heard any more")
  -- a fight ends it
  press("Fish") hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c7", 18233) run(1)
  hear("PLAYER_REGEN_DISABLED")
  ok(D.actRun == nil and not D.actTick.on and next(ev.events) == nil, "a pull: all of it put away")
  -- A SMALL ONE, ALWAYS (22 Dec, Arn on Processing: "uses a giant cooldown sweep use a small one like the consume one"): rows whose
  -- right end is SKIP, all the same spell, and the wide button under them
  do
    ok(flask.actCd.over_ == flask.vb and not flask.actBox, "a row with its own chip: swept over the chip, no second one")
    local spells = {}
    _G.C_Spell = { GetSpellCooldown = function(n) local c = spells[n] return c and { startTime = c[1], duration = c[2] } or { startTime = 0, duration = 0 } end }
    local gone
    local function de(k) return { word = "DISENCHANT", spell = "Disenchant", bag = 0, slot = k, guid = "Item-" .. k } end
    D.Register{ owner = "BiSAct", key = "b", name = "Take apart", order = 0.2, page = {
      rows = function() local out = {} for k = gone and 2 or 1, 3 do out[#out + 1] = { pic = 134400, text = "Robe " .. k, right = k == 3 and "BOUND" or "", act = de(k), side = { word = "SKIP", fn = function() end } } end
        out[#out + 1] = { text = "No picture", act = de(9), side = { word = "SKIP", fn = function() end } } return out end,
      big = function() local a = de(gone and 2 or 1) a.word = "NEXT: Robe " .. (gone and 2 or 1) return a end } }
    D.Open("BiSAct:b") lay(D.frame) D.Paint() lay(D.frame) D.Paint()
    local r1, r2, bare, big = row("Robe 1"), row("Robe 2"), row("No picture"), find("big")
    ok(r1 and r2 and bare and big and btn("Robe 1") and not (r1.vb and r1.vb.shown), "secure rows with SKIP: no chip of their own")
    ok(big.w > D.ACT_WIDE and not (big.actBox and big.actBox.shown) and not (r1.actBox and r1.actBox.shown), "nothing cooling: nothing on them")
    spells.Disenchant = { clock, 1.5 }
    D.Paint()
    ok(r1.actCd.shown and r1.actCd.over_ == r1.pic and r1.pic.w <= 28, "the global cooldown: over the row's picture only", r1.pic and r1.pic.w)
    ok(not (r1.actBox and r1.actBox.shown), "and no empty chip beside SKIP")
    ok(bare.actCd.over_ == bare.actBox and bare.actBox.shown and bare.actBox.w == 18, "a row without a picture: a small square")
    local bp2 = bare.actBox.pts[1]
    ok(bp2 and bp2[1] == "RIGHT" and bp2[4] <= -52, "left of SKIP, never on it", bp2 and bp2[4])
    ok(big.actCd.over_ == big.actBox and big.actBox.shown and big.actBox.w == 18 and big.a.text == "NEXT: Robe 1", "the wide button: a small square at its end, its words untouched")
    big.actCd.scripts.OnCooldownDone(big.actCd)
    ok(not big.actCd.shown and not big.actBox.shown, "over: the square goes with it, no paint needed")
    spells.Disenchant = nil D.Paint()
    ok(not r1.actCd.shown and not bare.actBox.shown, "and the others at the next paint")
    press("Robe 1") spells.Disenchant = { clock, 1.5 }
    cast = { clock * 1000, (clock + 3) * 1000 }
    hear("UNIT_SPELLCAST_START", "player", "c9", 13262) run(1.5)
    ok(r1.a.text == "Robe 1" and r2.a.text == "Robe 2", "taking one apart: every name stays", r1.a.text .. " / " .. r2.a.text)
    local bar = r1.actBox and r1.actBox.actFill
    ok(r1.actBox.shown and r1.actBox.w == D.ACT_W and r1.actBox.v.text == "1.5" and bar.shown and math.abs(bar.w - D.ACT_W / 2) < 3, "the one pressed counts, on a small chip", r1.actBox.v.text)
    ok(not (r2.actBox and r2.actBox.shown), "the others do not: another item's press")
    ok(big.actBox.shown and big.actBox.v.text == "1.5" and big.a.text == "NEXT: Robe 1", "the wide button aims at the same one: its small chip counts too")
    local function edge(w) return w.a.pts[#w.a.pts][4] end
    ok(big.w + edge(big) <= big.w - 6 - D.ACT_W, "and its word stands left of it, never under it (Arn: RECALL under STOP)", edge(big))
    D.Paint() ok(edge(big) == -(D.ACT_W + 8), "a paint in between: still", edge(big))
    hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c9", 13262)
    ok(r1.actBox.v.text == "DONE" and not bar.shown, "DONE on it", r1.actBox.v.text)
    spells.Disenchant = nil cast = nil run(3)
    ok(not r1.actBox.shown and not big.actBox.shown, "then the chips are gone")
    ok(edge(big) == -2, "the word back in the middle", edge(big))
    press("Robe 1") cast = { clock * 1000, (clock + 3) * 1000 } hear("UNIT_SPELLCAST_START", "player", "c10", 13262) run(0.5)
    gone = true D.Paint()
    local n = 0 for _, w in ipairs(D.frame.pieces) do if w.shown and w.actBox and w.actBox.shown then n = n + 1 end end
    ok(n == 0, "its item gone in the middle: no chip left on the row that took its place", n)
    gone = nil D.Paint()
    D.Register{ owner = "BiSAct", key = "c", name = "Words", order = 0.3, page = { rows = function() return { { text = "one" }, { text = "two" }, { text = "three" }, { text = "four" } } end } }
    for _, to in ipairs({ "BiSAct:a", "BiSAct:c" }) do
      D.Open("BiSAct:b") lay(D.frame) D.Paint() lay(D.frame) D.Paint()
      ok(D.actRun and row("Robe 1").actBox.shown, "still being taken apart: its chip counts again")
      D.Open(to) lay(D.frame) D.Paint() lay(D.frame) D.Paint()
      for _, w in ipairs(D.frame.pieces) do if w.actBox and w.actBox.shown then n = n + 1 end end
      ok(n == 0, "another page in the middle of it: no chip left on its rows (" .. to .. ")", n)
    end
    D.ActStop() cast = nil D.defs["BiSAct:c"] = nil
    D.Open("BiSAct:a") lay(D.frame) D.Paint() lay(D.frame) D.Paint()
    for _, w in ipairs(D.frame.pieces) do if w.actBox and w.actBox.shown then n = n + 1 end end
    ok(n == 0, "another page: none left behind")
    D.defs["BiSAct:b"] = nil _G.C_Spell = keepS
    flask, fish, oil = row("Flask"), row("Fish"), row("Oil")
  end
  -- LEAN: a second of the bar running asks the client little
  do
    local Cost = dofile("../_bisdev/dev/cost.lua")
    press("Oil") cast = { clock * 1000, (clock + 3) * 1000 } hear("UNIT_SPELLCAST_START", "player", "c8", 25123)
    local nc = Cost.Count(function() run(1) end)
    print(("   cost: a second of a cast bar = %d calls"):format(nc))
    ok(nc <= 60, "a second of a cast bar: the clock and nothing much else", nc)
    hear("UNIT_SPELLCAST_SUCCEEDED", "player", "c8", 25123) run(3) cast = nil
  end
  _G.GetTime, _G.C_Container, _G.UnitCastingInfo, _G.C_UnitAuras = keepT, keepC, keepU, keepA
  D.OverlayClear(D.mainSurf)
  D.defs["BiSAct:a"] = nil
  for _, w in ipairs(D.frame.pieces) do w.GetLeft, w.GetTop = nil, nil end
  D.frame.GetLeft, D.frame.GetTop = nil, nil
  D.page = "home" D.Show()
end
do  -- A PAINTED PICTURE ON TOP (21 Dec 2026, the BiS Tools redo: look A = a painted picture across the phone's top)
  print("== a painted picture on top (hero art = paint)")
  local c = D.Cover(200, 100, 2)
  ok(c[1] == 0 and c[2] == 1 and c[3] == 0 and c[4] == 1, "the picture's own shape: all of it")
  c = D.Cover(100, 100, 2)
  ok(math.abs(c[1] - 0.25) < 1e-9 and math.abs(c[2] - 0.75) < 1e-9 and c[3] == 0 and c[4] == 1, "wider than the slot: its sides go, the middle stays", table.concat(c, " "))
  c = D.Cover(300, 100, 1)
  ok(c[1] == 0 and c[2] == 1 and math.abs(c[4] - c[3] - 1 / 3) < 1e-9 and math.abs(c[3] - 1 / 3) < 1e-9, "taller: its top and foot go", table.concat(c, " "))
  c = D.Cover(100, 100, 2, { 0, 0.5, 0, 1 }, 0)
  ok(c[1] == 0 and math.abs(c[2] - 0.25) < 1e-9, "cut out of its file, kept at the left (focus 0)", table.concat(c, " "))
  c = D.Cover(100, 100, 2, nil, 1)
  ok(math.abs(c[1] - 0.5) < 1e-9 and c[2] == 1, "focus 1: the right side stays", table.concat(c, " "))
  local h = { art = "paint", file = "Interface\\AddOns\\BiSTheme\\Media\\Test", aspect = 1.73, big = "Scholomance", small = "DUNGEON", right = "5 of 8" }
  D.Register{ owner = "BiSPaint", key = "a", name = "Paint", order = 0.1, page = { hero = function() return h end, rows = function() return { { text = "a row" } } end } }
  D.Register{ owner = "BiSPaint", key = "b", name = "Plain", order = 0.2, page = { rows = function() return { { text = "a row" } } end } }
  D.Show() D.Flip("portrait") D.Size(300, 620) D.Open("BiSPaint:a") D.Paint()
  local hw = find("hero")
  local pic = hw and hw.paint
  ok(pic and pic.shown and pic.tex == h.file, "the picture drawn on top", hw and tostring(pic and pic.tex))
  local slot = hw.w / hw.h
  local seen = (pic.crop[2] - pic.crop[1]) * 1.73 / (pic.crop[4] - pic.crop[3])
  ok(math.abs(seen - slot) < 0.01, "COVER: the part shown has the slot's own shape (never stretched)", seen .. " vs " .. slot)
  ok(hw.shade.shown and hw.a.text == "Scholomance" and hw.c.text == "DUNGEON" and hw.b.text == "5 of 8", "its words on a dark band at its foot")
  local ap = hw.a.pts[1]
  ok(ap and ap[1] == "BOTTOMLEFT", "the name at the foot, not the top", ap and ap[1])
  -- THE WORDS' BOX = THE ROOM THEIR SIZE WAS PICKED FOR (25 Dec 2026, the probe on Arn's phone: 31 settings pages, "cut: The book of creatures.")
  do
    local widths, keepW, big, right = dofile("dev/widths.lua"), D.W, h.big, h.right
    _G.MEASURE = widths
    local function R4(p) return type(p[4]) == "number" and p[4] or 0 end
    for _, words in ipairs({ "The book of creatures.", "Marks healers and top killers.", "Rings when your guild needs you.", "A see-through map over the game." }) do
      h.big, h.right, D.W = words, nil, 260 D.Paint()
      local w = find("hero") local room = w.w - R4(w.a.pts[1]) + R4(w.a.pts[2])
      ok(room == w.w - 20 and widths(words, w.a.size) <= room, "a caption with no number beside it: all of the width, whole: " .. words, widths(words, w.a.size) .. " in " .. room)
    end
    h.big, h.right = "Marks healers and top killers.", "5 of 8" D.Paint()
    local w = find("hero") local room = w.w - R4(w.a.pts[1]) + R4(w.a.pts[2])
    ok(widths(h.big, w.a.size) <= room and room + 10 + widths("5 of 8", 11) <= w.w - 10, "with a number: whole, and never over it", widths(h.big, w.a.size) .. " in " .. room)
    _G.MEASURE, D.W, h.big, h.right = nil, keepW, big, right D.Paint() crop = nil
  end
  local crop = pic.crop
  D.Paint() ok(pic.crop == crop, "painted again: the cut is not worked out again")
  h.focus = { x = 0 } D.Paint()
  ok(pic.crop ~= crop and pic.crop[1] == 0, "a new focus: a new cut")
  D.Open("BiSPaint:b") D.Paint()
  local any = false
  for _, w in ipairs(D.frame.pieces) do if w.paint and w.paint.shown then any = true end end
  ok(not any, "another page: no picture left over on a pooled piece")
  h.file = nil D.Open("BiSPaint:a") D.Paint()
  ok(not find("hero").paint.shown and find("hero").a.text == "Scholomance", "no file yet: the words alone, no blank texture")
  -- IT ROLLS UP (Arn, 22 Dec: "after being in the screen for 5 sec auto hide the picture cool animation"; a click on its words rolls it)
  h.file = "Interface\\AddOns\\BiSTheme\\Media\\Test"
  local keepT, now = _G.GetTime, 100
  _G.GetTime = function() return now end
  D.Open("BiSPaint:b") D.Paint() D.Open("BiSPaint:a") D.Paint()
  local full = find("hero").h
  local function topOf(w) local pt = w.pts[#w.pts] return -pt[5] end      -- (a piece sits TOPLEFT of the deck at x, -y)
  local rowY = topOf(find("row"))
  tick(0.02) now = now + D.ROLL_AFTER - 0.05 tick(0.02)
  ok(find("hero").h == full and D.roll and not D.roll.t0, "just opened: the whole picture still", find("hero").h)
  now = now + 0.06 tick(0.02)
  ok(D.roll.t0 and D.roll.to == 1 and D.ROLL_AFTER == 0.25, "a quarter second: it starts to roll up by itself, not a beat later")
  now = now + D.ROLL_SECS / 3 tick(0.02)
  local mid = find("hero").h
  ok(mid < full and mid > 40 and find("hero").paint.alpha < 1 and find("hero").paint.alpha > 1 - D.ROLL_DIM, "a third of the way: rolling, dimming (not a jump)", mid)
  now = now + D.ROLL_SECS tick(0.02)
  local hw2 = find("hero")
  ok(hw2.h == 40 and not D.roll.t0 and math.abs(hw2.paint.alpha - (1 - D.ROLL_DIM)) < 1e-9, "rolled: only its band with the words", hw2.h)
  ok(hw2.a.text == "Scholomance" and topOf(find("row")) == rowY - (full - 40), "its words stay; the page slides up into the room", topOf(find("row")))
  local paints = D.paints
  tick(1) tick(1)
  ok(D.paints - paints <= 2, "rolled and still: no paint a frame")
  ok(hw2.tip == "Click: show the picture", "its tip says a click shows it", hw2.tip)
  hw2.act() now = now + D.ROLL_SECS + 0.1 tick(0.02)
  ok(find("hero").h == full and D.roll.keep, "clicked: the whole picture again")
  now = now + 60 tick(1) tick(1)
  ok(find("hero").h == full, "rolled down by you: it stays this visit")
  find("hero").act() now = now + D.ROLL_SECS + 0.1 tick(0.02)
  ok(find("hero").h == 40, "a click on the words rolls it up at once")
  -- WITH ANOTHER APP OUT (Arn, 23 Dec: "clicking this is not rolling it up"): its window is painted between two paints of the phone
  do
    local login = T.DECK_LOGIN T.DECK_LOGIN = true
    D.WinOut("BiSPaint:b") local sw = D.winSurfs["BiSPaint:b"]
    D.Open("BiSPaint:a") D.Paint() find("hero").act() D.WinPaint("BiSPaint:b", true) now = now + D.ROLL_SECS + 0.1 tick(0.02)
    local was = find("hero").h D.WinPaint("BiSPaint:b", true) D.Paint()
    ok(D.roll and find("hero").h == was, "a window painted: the phone's picture stays as it was", find("hero").h)
    if find("hero").h ~= 40 then find("hero").act() D.WinPaint("BiSPaint:b", true) now = now + D.ROLL_SECS + 0.1 D.Paint() D.WinPaint("BiSPaint:b", true) D.Paint() end
    ok(find("hero").h == 40, "a click rolls it up, whatever is out", find("hero").h)
    D.fly = "x" D.WinPaint("BiSPaint:b", true) ok(D.fly == "x", "nor is a pop-out of the phone shut") D.fly = nil
    D.WinClose("BiSPaint:b") T.DECK_LOGIN = login
  end
  -- a window's own picture rolls too: by itself, and by a click
  do
    local login = T.DECK_LOGIN T.DECK_LOGIN = true
    D.Open("BiSPaint:b") D.Paint() D.WinOut("BiSPaint:a") local sw = D.winSurfs["BiSPaint:a"] D.WinPaint("BiSPaint:a", true)
    local function wh() for _, w in ipairs(sw.frame.pieces) do if w.shown and w.kind == "hero" then return w end end end
    local whole, beat = wh().h, D.winRoot.scripts.OnUpdate
    now = now + D.ROLL_AFTER - 0.05 beat(D.winRoot, 0.02) ok(wh().h == whole and not sw.roll.to, "out, just now: whole")
    now = now + 0.06 beat(D.winRoot, 0.02) ok(sw.roll.to == 1, "then it rolls") now = now + D.ROLL_SECS / 3 beat(D.winRoot, 0.02) local part = wh().h
    now = now + D.ROLL_SECS beat(D.winRoot, 0.02) ok(part < whole and wh().h < part and not sw.roll.t0, "a paint a frame, then still", part .. " " .. wh().h)
    local w = wh() w.scripts.OnClick(w, "LeftButton") now = now + D.ROLL_SECS + 0.1 beat(D.winRoot, 0.02) ok(wh().h == whole, "a click: the picture again", wh().h)
    D.WinClose("BiSPaint:a") T.DECK_LOGIN = login
  end
  -- a pop-out in a window: a cast from it shuts it there, and leaves the phone's alone
  do
    local login = T.DECK_LOGIN T.DECK_LOGIN = true
    D.Register{ owner = "BiSPaint", key = "f", name = "Fly", page = { hero = function() return { art = "number", big = "32" } end, rows = function() return { { text = "a" } } end, icons = function() return { { { pic = 1, word = "Fire", flyKey = "k", fly = { { pic = 2, word = "Nova", act = { word = "n", spell = "Fire Nova Totem" } } } } } } end } }
    D.WinOut("BiSPaint:f") local sw = D.winSurfs["BiSPaint:f"] sw.fly = "BiSPaint:f:k" D.WinPaint("BiSPaint:f", true) D.fly = "mine"
    local nova for _, w in ipairs(sw.frame.pieces) do if w.shown and w.sec and w.sec.after then nova = w end end
    ok(nova and sw.fly == "BiSPaint:f:k", "its pop-out is open") nova.sec.after() ok(sw.fly == nil and D.fly == "mine", "a cast from it: that one is shut", tostring(sw.fly)) D.fly = nil
    D.WinClose("BiSPaint:f") D.defs["BiSPaint:f"], D.sorted = nil, nil T.DECK_LOGIN = login
  end
  do -- (Arn's Messages page, 24 Dec: the strip under the title said "ON Messages" again and cost two rows)
    h.gone = true D.Open("BiSPaint:b") D.Paint() D.Open("BiSPaint:a") D.Paint() ok(find("hero").h == full, "one that only repeats the title: seen as you come in")
    now = now + D.ROLL_AFTER + 0.02 tick(0.02) now = now + D.ROLL_SECS * 0.9 tick(0.02) local w = find("hero") ok(w.h < 40 and w.h >= T.DECK_L.ROLL_LEAST and w.a.text == "" and w.c.text == "", "rolling away: no words cut in half", w.h .. " " .. tostring(w.a.text))
    now = now + D.ROLL_SECS tick(0.02) ok(not find("hero") and not D.roll.t0 and topOf(find("row")) <= rowY - full, "gone, and the page has its room", topOf(find("row")) .. " / " .. rowY)
    local was = D.paints tick(1) tick(1) ok(D.paints - was <= 2, "and still") h.gone = nil
  end
  D.Open("BiSPaint:b") D.Paint() D.Open("BiSPaint:a") D.Paint()
  ok(find("hero").h == full and D.roll.k == 0, "another visit: the whole picture first")
  D.fight = true now = now + 30 tick(1)
  ok(D.roll.to, "in a fight it rolls up too (the client hid its secure keys)")
  local fp = D.paints D.dirty = true tick(1) ok(D.paints > fp, "and does not hold up the page")
  D.fight = nil
  _G.GetTime = keepT
  D.Hide()
end

do  -- FOLDED TO ITS HEADER (Deck MINOR 8, 21 Dec 2026, the BiS Tools redo step 2: "Start in a minimized view of just the header")
  print("== folded to its header (SURVIVOR's look)")
  local prio = 999
  D.Register{ owner = "BiSHead", key = "a", name = "Consumes", icon = "Co", order = 0.1,
    card = { prio = function() return prio end, lines = function() return { "Consumes", "8 missing", "8", "", "warn" } end },
    page = { boxes = function() return { { "on you", 3, "good" }, { "missing", 8, "warn" }, { "low", 1, "gold" }, { "extra", 9 } } end,
      rows = function() return { { text = "a row" } } end } }
  D.Store().headPos = nil
  D.Show() D.Fold()
  local ft = D.foot
  ok(ft.shown and ft.w == D.W and ft.h == D.HEAD.h and D.Store().folded, "folded: the header, its size", ft.w)
  ok(ft.scale == D.frame.scale, "as wide as the phone on screen: its width and its scale (Arn: \"its not the same width\")", tostring(ft.scale))
  ok(D.HeadRoom(260) == 1 and D.HeadRoom(420) == 3 and D.HeadRoom(180) == 0 and D.HeadRoom(900) == 3, "the boxes that fit: 260 = one, 420 = three",
     D.HeadRoom(260) .. " " .. D.HeadRoom(420))
  local keepW = D.W
  D.W = 420 D.Foot()
  ok(ft.a.said == "CONSUMES" and ft.b.said == "8 missing", "the app that wants you: its name and its words", tostring(ft.a.said) .. " / " .. tostring(ft.b.said))
  ok(ft.boxes[1].shown and ft.boxes[1].l.said == "ON YOU" and ft.boxes[1].n.said == "3" and ft.boxes[3].shown and not ft.boxes[4], "up to three of its page's number boxes", #ft.boxes)
  D.W = 260 D.Foot()
  ok(ft.w == 260 and ft.boxes[1].shown and not ft.boxes[2].shown, "a 260 phone: one box, the words keep their room")
  ft.a.GetUnboundedStringWidth = function(self) return #self.text * self.size * 1.2 end
  D.HeadPaint()
  ok(ft.a.said == "CONSUMES" and ft.a.size == 12, "a name too long at 13 px: a size smaller, not cut", ft.a.size)
  D.W = 420 D.Foot()
  ok(ft.a.size == 13, "with room: its own size", ft.a.size)
  D.W = 260 D.Foot()
  ft.a.GetUnboundedStringWidth = nil
  local ra, rb = ft.a.pts[#ft.a.pts], ft.b.pts[#ft.b.pts]
  ok(ra[1] == "RIGHT" and rb[1] == "RIGHT" and ra[4] == rb[4] and 260 + ra[4] - D.HEAD.left >= D.HEAD.words, "its name and words stop before the box", ra[4])
  D.W = keepW D.Foot()
  local keepPW, keepPH = D.W, D.H
  D.Show() D.Size(440, 700) D.Fold()
  ok(ft.w == 440 and ft.boxes[3].shown, "a phone pulled wider folds to a header as wide, room for three boxes", ft.w)
  D.Show() D.Size(keepPW, keepPH) D.Fold()
  ok(ft.w == keepPW, "and narrower again: as narrow", ft.w)
  ok(not ft.open and ft.x.a.said == "x" and ft.x.w >= T.DECK_L.HIT, "one key on it: its x")
  ok(tostring(ft.code.said):find("deck " .. T.DECK_MINOR, 1, true), "the faint code line under it", ft.code.said)
-- THE RECIPES APP'S THREE (22 Dec 2026): a number box you can press, a thin bar in a row, a line of squares
do
  local hit, got, lit = 0, nil, nil
  D.Register{ owner = "BiSSquares", key = "p", name = "Squares", page = {
    boxes = function() return { { "RECIPES", "115 / 225", "ink", fn = function() hit = hit + 1 end, tip = "All of them" }, { "FAVOR", "10" } } end,
    rows = function()
      local inks = {} for i = 1, 15 do inks[i] = i < 4 and "green" or "line2" end
      return { { text = "Boots", sub = "two lines", frac = 0.5, fracInk = "gold" }, { text = "None yet", frac = 0 },
        { squares = inks, pick = function(i) got = i end, lit = lit }, { squares = { "gold", "gold" }, pick = function(i) got = i end }, { text = "after" } } end } }
  D.W, D.H, D.shape, D.page = 260, 462, "portrait", "BiSSquares:p"
  local folded = not D.frame:IsShown()
  if folded then D.Show() D.page = "BiSSquares:p" end
  D.Paint()
  local b1, b2 = find("box"), find("box", 2)
  ok(b1.act and b1.b.text == ">" and b1.tip == "All of them" and b1.mouse and not b2.act and b2.b.text == "", "a box with a press looks like it; a plain one does not")
  click(b1) ok(hit == 1, "and does it", hit)
  D.Paint()
  local r = find("row")
  ok(r.bits[1].shown and r.bits[2].shown and math.abs(r.bits[2].w - r.bits[1].w / 2) < 0.01 and -r.bits[1].pts[1][5] + 3 <= r.h, "half way: half the bar, inside its row", r.bits[2].w)
  ok(r.bits[2].over == 1 and r.bits[1].over == 0, "the fill over its ground, in a sure order", r.bits[2].over)
  r = find("row", 2) ok(r.bits[1].shown and not (r.bits[2] and r.bits[2].shown), "nothing yet: an empty bar")
  local s, size, gap, pad = find("row", 3), T.DeckSquare(find("row", 3).w)
  local n, last = 0, 0
  for i = 1, 15 do if s.bits[i] and s.bits[i].shown then n = n + 1 last = math.max(last, s.bits[i].pts[1][4] + s.bits[i].w) end end
  ok(n == 15 and last <= s.w and size >= 10, "15 squares, all inside the phone", last .. " of " .. s.w)
  ok(s.h == size + 2 and s.b.text == "" and s.a.text == "", "as high as a square, no words", s.h)
  -- the mouse over the 5th, then between nothing and past the end
  local keepL, keepW = s.GetLeft, s.GetWidth
  local at = 0
  local keepCur = _G.GetCursorPosition
  _G.GetCursorPosition = function() return at, 0 end
  s.GetLeft = function() return 100 end s.GetWidth = function() return s.w end s.GetEffectiveScale = function() return 2 end
  at = (100 + pad + 4 * (size + gap) + 2) * 2 click(s) ok(got == 5, "a press picks the square under the mouse (the scale counted)", got)
  got = nil at = 100 * 2 click(s) ok(got == nil, "left of the first: none", got)
  at = (100 + pad + 15 * (size + gap) + 5) * 2 click(s) ok(got == nil, "past the last: none", got)
  _G.GetCursorPosition = keepCur s.GetLeft, s.GetWidth, s.GetEffectiveScale = keepL, keepW, nil
  lit = 5 D.Paint()
  s = find("row", 3)
  ok(s.bits[5].w == size + 2 and s.bits[55].shown and s.bits[55].over == 1 and s.bits[5].over == 0 and not (s.bits[54] and s.bits[54].shown), "the picked one has an edge")
  D.defs["BiSSquares:p"].page.rows = function() return { { text = "a" }, { text = "b" }, { text = "c" } } end
  D.Paint()
  local left = 0
  for _, p in ipairs(D.frame.pieces) do if p.shown and p.kind == "row" then for _, x in pairs(p.bits or {}) do if x.shown then left = left + 1 end end end end
  ok(left == 0, "another page: no square or bar left behind", left)
  D.defs["BiSSquares:p"] = nil D.sorted = nil D.page = "home"
  if folded then D.Fold() end
end

-- coloured right words (Arn, 22 Dec: W green, L red on the PvP page) take only their letters' room
ok(D.Bare("|cff8fe3a8W|r |cffff8a80L|r") == "W L" and D.Bare(nil) == "" and D.Bare("RANK 6") == "RANK 6", "colour codes are measured as nothing", D.Bare("|cff8fe3a8W|r |cffff8a80L|r"))
  local p1 = ft.pts[1]
  ok(p1 and p1[1] == "TOPRIGHT" and p1[2] == D.frame, "the first time: where the phone's top was")
  ft.scripts.OnShow(ft) ft.scripts.OnUpdate(ft, 0.05)
  local mid = ft.pts[1]
  ok(ft.alpha < 1 and mid[5] > 0, "it drops in: faint and a little above, at first", ft.alpha)
  ft.scripts.OnUpdate(ft, 0.3)
  ok(ft.alpha == 1 and ft.pts[1][5] == 0, "then in its place", ft.pts[1][5])
  ft.scripts.OnDragStart(ft) ft.scripts.OnDragStop(ft)
  local hp = D.Store().headPos
  ok(hp and hp[1] == "RIGHT" and hp[3] == -33, "dragged: its own spot, saved")
  D.Show() D.Fold()
  ok(D.foot.pts[1][2] == UIParent and D.foot.pts[1][4] == -33, "folded again: where you left it")
  -- ONE PLACE (25 Dec 2026, Arn: "i drag where i want it click it and it opens the phone in the old place")
  do
    local st, k, gh, at = D.Store(), D.Scale(), UIParent.GetHeight, { 100, 700 }
    local keep = st.portrait and st.portrait.pos
    UIParent.GetHeight = function() return 1000 * k end
    ft.GetLeft, ft.GetTop, ft.GetBottom = function() return at[1] end, function() return at[2] end, function() return at[2] - ft.h end
    local function stands() local p = D.frame.pts[#D.frame.pts] return p[1] .. " " .. p[4] .. " " .. p[5] end
    D.Show() ok(#D.frame.pts == 1 and stands() == "TOPLEFT 100 700" and st.portrait.pos[4] == 700, "opened: its top where the header's was, and kept", stands())
    D.Fold() ok(st.headPos and ft.pts[1][4] == -33, "folded: the header where you left it")
    at = { 40, 90 } D.Show() ok(stands() == "BOTTOMLEFT 40 " .. (90 - ft.h), "a header at the foot of the screen: up from it", stands())
    at = { 300, 800 } D.Paint() D.Show() ok(stands():find("BOTTOMLEFT 40", 1, true), "already open: it stays", stands())
    D.Fold() D.fight = true D.Show() ok(stands():find("300 800", 1, true), "in a fight too: where the header lies", stands()) D.fight = nil
    D.frame.moving = true D.DragEnd() ok(st.headPos == nil, "the phone itself dragged: the header goes with it") D.Fold() ok(ft.pts[1][2] == D.frame, "folded there", ft.pts[1][1])
    at = { 555, 555 } D.Show() ok(not stands():find("555", 1, true), "never dragged by itself: the phone where it was", stands()) D.Fold()
    ft.GetLeft, ft.GetTop, ft.GetBottom, UIParent.GetHeight = nil, nil, nil, gh
    st.headPos, st.portrait.pos = hp, keep D.Place() D.HeadPlace(ft, 0)
  end
  ft.scripts.OnShow(ft) ft.scripts.OnUpdate(ft, 0.05)
  ok(ft.pts[1][4] == -33 and ft.pts[1][5] > 12, "and it drops in to there, from a little above", ft.pts[1][5])
  ft.scripts.OnUpdate(ft, 0.3)
  ok(ft.pts[1][4] == -33 and ft.pts[1][5] == 12, "landing on your spot", ft.pts[1][5])
  do -- (Arn, 24 Dec: "i clicked the x thinkging i was dismissing the card but it closed the phone")
    local c = D.HeadCard() D.page = "home"
    ft.scripts.OnClick(ft)
    ok(D.frame.shown and not ft.shown and D.page == c.def.id, "a click on it: the phone, at that app", D.page)
    D.page = "home" D.Fold() ft.x.scripts.OnClick(ft.x, "LeftButton")
    ok(ft.shown and D.Store().folded and (not D.HeadCard() or D.HeadCard().def.id ~= c.def.id) and D.Hushes()[c.def.id], "its x: that card is put away, the phone stays folded")
    local keep = D.HeadCard D.HeadCard = function() end
    ft.scripts.OnClick(ft) ok(D.frame.shown and D.page == "home", "nothing on it: a click = the phone")
    D.Fold() ft.x.scripts.OnClick(ft.x, "LeftButton") ok(not ft.shown and not D.frame.shown and not D.Store().folded, "nothing on it: x closes") D.HeadCard = keep
    D.HushEnd(c.def.id) D.Dirty(true)
    D.Show() D.Fold() ok(D.HeadCard() and D.HeadCard().def.id == c.def.id, "(it is back)") ft.x.scripts.OnClick(ft.x, "RightButton")
    ok(not ft.shown and not D.frame.shown and not D.Store().folded and not D.Hushes()[c.def.id], "right-click on the x: all of it closed, nothing put away")
  end
  D.Show() D.Fold()
  local keepCards = D.Cards
  D.Cards = function() return { { def = D.defs["BiSHead:a"], p = 1, guess = "town", lines = { "GUESS", "a guess", "", "", "dim" } } } end
  D.HeadPaint()
  ok(ft.a.said == "BiS>", "a guess (no card of its own) never fills the header", ft.a.said)
  D.Cards = function() return {} end
  D.HeadPaint()
  ok(ft.a.said == "BiS>" and ft.b.said == "nothing needs you" and not ft.boxes[1].shown, "nothing wants you: BiS> and no boxes")
  D.Cards = keepCards
  do  -- LEAN: ten seconds of the header showing
    local Cost = dofile("../_bisdev/dev/cost.lua")
    ft.scripts.OnShow(ft)
    local nc = Cost.Count(function() for _ = 1, 300 do ft.scripts.OnUpdate(ft, 1 / 30) end end)
    print(("   cost: ten seconds of the header = %d calls"):format(nc))
    ok(nc <= 2500, "ten seconds of the header: the words once a second, the drop only while it drops", nc)
  end
  fire("PLAYER_REGEN_DISABLED")
  ok(ft.shown and ft.mouse ~= false, "a fight: as ever")
  ft.scripts.OnShow(ft) ft.scripts.OnUpdate(ft, 0.3)
  ok(ft.alpha == 1, "a drop that ends in a fight: as clear as ever")
  fire("PLAYER_REGEN_ENABLED")
  D.defs["BiSHead:a"].parked = true
  D.Store().headPos = nil
  D.Hide()
end
do  -- HOW SOMEBODY IS (Deck MINOR 22, 23 Dec 2026): a light on a row's picture, the kicker in its colour
  local row, ink = { text = "Somebody", pic = 7, dot = "red" }, "red"
  D.Register{ owner = "BiSHow", key = "l", name = "People", hidden = true, page = { title = function() return "People" end, kicker = function() return "In a fight" end, kickInk = function() return ink end, rows = function() return { row } end } }
  local page0 = D.page
  D.page = "BiSHow:l" D.Show() D.Paint()
  local function one(kind) for _, w in ipairs(D.frame.pieces) do if w:IsShown() and w.kind == kind then return w end end end
  local w = one("row")
  ok(w.how and w.how.shown and w.howRim.shown, "a row's dot: a light on its picture")
  row.dot = nil D.Paint() ok(not one("row").how.shown and not one("row").howRim.shown, "none: none")
  row.dot = "good" D.Paint() ok(one("row").how.shown, "and back") row.pic = nil D.Paint() ok(not one("row").how.shown, "no picture: no light in the air")
  D.page = page0 D.Paint() D.defs["BiSHow:l"] = nil
end
do  -- THE APPS AS WORDS, ROUND CORNERS (Deck MINOR 9, 21 Dec 2026, Arn: "i liked the icons but half the time i dont even know what
    -- they do, lets just use words?"; "no more pages of apps only 1 page"; "no more hard corners"; the "*": "i didnt even know it was settings")
  print("== the apps as words, round corners")
  for i = 1, 24 do D.Register{ owner = "BiSWords", key = "w" .. i, name = i == 1 and "Kitbag" or ("Word" .. i), icon = "Wd", order = 300 + i,
    about = i == 1 and "Your raid consumables: on you, missing, low." or nil, badge = i == 1 and function() return 10 end or nil,
    page = { rows = function() return { { text = "x" } } end } } end
  D.Register{ owner = "BiSWords", key = "card", name = "Carded", icon = "Cd", order = 299,
    card = { prio = function() return 9 end, lines = function() return { "CARDED", "", "one card", "", "ink2" } end }, page = { rows = function() return {} end } }
  local others = {}                                        -- (only these: the size of a real phone's list)
  for _, d in pairs(D.defs) do if d.owner ~= "BiSWords" and not d.hidden then others[#others + 1] = d d.hidden = true end end
  D.Store().sw, D.Store().folded, D.appSkip, D.cardSkip = { dock = false }, false, nil, nil      -- (Arn's phone: no dock)
  D.page = "home" D.Show() D.Size(260, 462) D.Paint()
  local n, allWords, cols = count("app"), true, {}
  for i = 1, n do local w = find("app", i) if not w.pts[1] then allWords = false end cols[w.pts[1][4]] = true if w.pic and w.pic.shown then allWords = false end end
  local ncol = 0 for _ in pairs(cols) do ncol = ncol + 1 end
  ok(n >= 25 and not find("appnext") and not find("appinfo"), "every app on ONE screen: no pages (Arn: \"only 1 page\")", n)
  ok(allWords and ncol == 3, "words, three across, no picture", ncol)
  ok(find("card") ~= nil, "and still a live card above them", count("card"))
  D.Size(260, 340) D.Paint()
  ok(find("card") ~= nil and find("appnext") ~= nil, "a short phone: a card stays, and the words take pages before it goes", count("card"))
  D.Size(260, 462) D.Paint()
  local cw
  for i = 1, n do local w = find("app", i) if w.a.text == "Kitbag" then cw = w end end
  ok(cw and cw.b.text == "10" and cw.b.tone == "gold" and cw.a.just == "LEFT", "its name at the left, its number gold at the right", cw and cw.b.text)
  ok(cw and cw.tip:find("Your raid consumables", 1, true), "what it does, under the mouse (Arn: \"i dont even know what they do\")", cw and cw.tip)
  click(cw)
  ok(D.page == "BiSWords:w1", "a word opens its app", D.page)
  D.page = "home" D.Paint()
  local g = find("gear")
  ok(g and g.a.text == "STORE" and g.w >= 60 and g.bg.a and g.bg.a > 0, "the foot of home says STORE, on a button you can see", g and g.a.text)
  click(g)
  ok(D.page == D.STORE and find("gear").a.text == "DONE", "STORE opens it; the same key says DONE", find("gear").a.text)
  click(find("gear"))
  ok(D.page == "home", "and back")
  D.Store().sw.words = false D.Paint()
  local pic = false for i = 1, count("app") do local w = find("app", i) if w.pic and w.pic.shown or w.c.text ~= "" then pic = true end end
  ok(pic, "the switch off: the icons again")
  D.Store().sw.words = nil D.Paint()
  ok(count("app") == n and not (find("app").pic and find("app").pic.shown), "and words again")
  -- round corners: every piece's ground, the phone, the header
  local card = find("card")
  ok(card.bg.rounded and card.bg.R == D.RADIUS.piece and #card.bg.c == 4 and card.bg.c[1].tex == D.DISC, "a card's ground has round corners", card.bg.R)
  ok(card.bg.a == 1 and card.bg.mid.shown ~= false, "in its colour")
  ok(cw.wash.rounded and D.frame.bg.rounded and D.frame.bg.R == D.RADIUS.phone, "the hover light and the phone itself too", D.frame.bg.R)
  ok(D.foot and D.foot.bg.rounded, "and the folded header")
  local fr = CreateFrame("Frame")
  fr.GetWidth, fr.GetHeight = function() return 80 end, function() return 10 end
  local rr = D.Rounded(fr, "BACKGROUND", 6)
  ok(rr.R == 5, "a corner never more than half the short side", rr.R)
  rr:SetColorTexture(0.1, 0.2, 0.3, 0.22)
  ok(rr.a == 0.22 and rr.mid.r == 0.1 and rr.top.r == 0.1 and rr.bot.r == 0.1, "a see-through colour on every part, so it is even")
  rr:SetAlpha(0.5) rr:Hide()
  local hid = true for _, x in ipairs(rr.parts) do if x.shown ~= false and x.shown then hid = false end if x.alpha ~= 0.5 then hid = false end end
  ok(hid and not rr:IsShown(), "hidden and faded as one")
  -- A TO Z, AND PINNED ON TOP (Deck MINOR 10, Arn 21 Dec: "alphabetical order please also somehing to pin to top of the list")
  D.page = "home" D.Paint()
  local function names() local o = {} for i = 1, count("app") do o[i] = find("app", i).a.text end return o end
  local nm = names()
  local az = true for i = 2, #nm do if nm[i - 1]:lower() > nm[i]:lower() then az = false end end
  ok(az and nm[1] == "Carded" and nm[2] == "Kitbag", "the apps A to Z", table.concat(nm, " ", 1, 4))
  local w5 for i = 1, count("app") do if find("app", i).a.text == "Word5" then w5 = find("app", i) end end
  ok(w5 and w5.tip:find("Right-click: pin to the top", 1, true), "a word says how to pin it", w5 and w5.tip)
  w5.scripts.OnClick(w5, "RightButton") D.Paint()
  local top = find("app", 1)
  ok(top.a.text == "Word5" and top.a.tone == "gold" and top.tip:find("Right-click: unpin", 1, true), "right-click: pinned on top, its name gold", top.a.text)
  ok(D.Store().top["BiSWords:w5"] == true and find("app", 2).a.text == "Carded", "kept in the save; the rest still A to Z", find("app", 2).a.text)
  click(top)
  ok(D.page == "BiSWords:w5", "a pinned word still opens its app", D.page)
  D.page = "home" D.Paint()
  ok(D.Store().top["BiSWords:w5"] == true, "pinned")
  D.fight = true find("app", 1).scripts.OnClick(find("app", 1), "RightButton") D.fight = nil D.Paint()      -- (a right-click works in a fight too)
  ok(D.Store().top["BiSWords:w5"] == nil and find("app", 1).a.text == "Carded", "right-click again: back in its place")
  -- a catalogue icon steps aside for the addon's own app of that name (Arn's phone: Gamba, Memories, Nebbinator twice)
  D.Register{ owner = "BiSKit", key = "app", name = "Kitbag", icon = "Kb", catalog = true, about = "the catalogue's", page = { rows = function() return {} end } }
  D.Register{ owner = "BiSLone", key = "app", name = "Lonely", icon = "Lo", catalog = true, about = "nobody else", page = { rows = function() return {} end } }
  D.Paint()
  local kits, lone = 0, false
  for i = 1, count("app") do local x = find("app", i).a.text if x == "Kitbag" then kits = kits + 1 end if x == "Lonely" then lone = true end end
  ok(kits == 1 and lone, "one Kitbag (the addon's own), and a catalogue icon nobody else has stays", kits)
  D.defs["BiSKit:app"].hidden, D.defs["BiSLone:app"].hidden = true, true
  for i = 1, 24 do D.defs["BiSWords:w" .. i].hidden = true end
  D.defs["BiSWords:card"].hidden = true
  for _, d in ipairs(others) do d.hidden = nil end
  D.Hide()
end

local old = D.frame
assert(loadfile("Deck.lua"))()
ok(T.Deck.frame == old, "the same copy again: refused")
T.DECK_MINOR = 0 T.DECK_READY = nil
assert(loadfile("Deck.lua"))()
ok(T.Deck == D and next(D.defs) ~= nil, "a newer copy keeps what was registered")
old.built = 0
D.Show()
ok(D.frame ~= old and not old.shown, "and retires the older frame")
-- a login with each theme kept from last time: the frame is built before it has a size
for _, th in ipairs({ "drive", "light", "contrast", "dark" }) do
  D.SetTheme(th)
  D.frame.built, D.W, D.H, D.page = 0, nil, nil, "home"
  local fine, why = pcall(D.OnEvent, "PLAYER_LOGIN")
  if fine then fine, why = pcall(D.Show) end
  ok(fine and D.W and D.frame.shown, "a login with the theme " .. th, why)
end

-- WHERE YOU USE IT (Arn, 22 Nov: "build infrastructure that infers when it should pop stuff out so i dont have to go through
-- every single one of them"): the deck learns which app you use in which place and brings its card there by itself
do
  local t = 5000
  local keepT, keepDead, keepGroup = _G.GetTime, _G.UnitIsDeadOrGhost, _G.IsInGroup
  _G.GetTime = function() return t end
  local dead = false
  _G.UnitIsDeadOrGhost = function() return dead end
  _G.IsInGroup = function() return false end
  D.Store().sw.guess = nil
  D.Store().apps = {}
  D.Mine().habits, D.Mine().hush = {}, {}
  D.foughtAt, D.diedAt = nil, nil                         -- (earlier checks fought on another clock)
  D.Register{ owner = "BiSShop", key = "vendor", name = "Vendor", order = 90, page = { title = function() return "Vendor" end, rows = function() return {} end },
    card = { when = "use", prio = function(out) return out and 3 or nil end, lines = function() return { "VENDOR", "", "sell the greys", "", "dim" } end } }
  D.Register{ owner = "BiSShop", key = "mute", name = "Mute", order = 93, page = { title = function() return "Mute" end, rows = function() return {} end } }
  local news = false
  D.Register{ owner = "BiSShop", key = "bank", name = "Bank", order = 91, page = { title = function() return "Bank" end, rows = function() return {} end },
    card = { when = "use", prio = function(out) return (news or out) and 4 or nil end, lines = function() return { "BANK", "", "12 slots free", "", "ink2" } end,
      buttons = function() return { { word = "SORT", fn = function() end } } end } }
  local vendor, bank = D.defs["BiSShop:vendor"], D.defs["BiSShop:bank"]
  local function guessed(id) for _, c in ipairs(D.Cards()) do if c.def.id == id then return c end end end
  GAME.inside, GAME.kind, GAME.resting = false, "none", true
  D.MomentsChanged()
  ok(D.Moments().town and not D.Moments().dungeon, "in town: the deck knows")
  ok(not guessed("BiSShop:vendor"), "never used: no card")
  D.Open("BiSShop:vendor") D.Open("BiSShop:vendor")
  ok((D.Habits()["BiSShop:vendor"].n or 0) == 1, "opened twice in a minute: one use")
  for _ = 1, 2 do t = t + 61 D.Open("BiSShop:vendor") end
  local c = guessed("BiSShop:vendor")
  ok(c and c.guess == "town" and c.p == D.GUESS_PRIO and c.lines[3] == "sell the greys" and c.buttons[1].word == "OPEN", "used three times in town: its card comes in town, with OPEN", c and c.lines[3])
  for _ = 1, 3 do t = t + 61 D.Open("BiSShop:mute") end
  ok(D.Guess(D.defs["BiSShop:mute"]) == "town" and not guessed("BiSShop:mute"), "used in town as often, but it has nothing to say: no card (its word is right there)")
  GAME.resting = false
  D.OnEvent("PLAYER_UPDATE_RESTING")
  ok(not guessed("BiSShop:vendor"), "out of town: gone")
  GAME.resting = true
  D.OnEvent("PLAYER_UPDATE_RESTING")
  ok(guessed("BiSShop:vendor"), "back in town: back")
  -- an app with a card of its own: its own words, asked as if pulled out
  for _ = 1, 3 do t = t + 61 D.Open("BiSShop:bank") end
  c = guessed("BiSShop:bank")
  ok(c and c.guess == "town" and c.lines[3] == "12 slots free" and c.buttons[1].word == "SORT", "a card of its own: its own words and buttons", c and c.lines[3])
  news = true
  t = t + 61 D.Press(bank, { word = "SORT", fn = function() end })()
  c = guessed("BiSShop:bank")
  ok(c and not c.guess and c.p == 4, "when it has news of its own, that card - not a guess")
  news = false
  D.EndLive(bank)
  -- x: not here, and it learns
  c = guessed("BiSShop:vendor")
  D.HushOf(c)()
  ok(not guessed("BiSShop:vendor") and (D.Habits()["BiSShop:vendor"].town or 0) < D.GUESS_MIN, "x: gone, and town no longer counts for it")
  -- used everywhere: never guessed (it is not about a place)
  GAME.resting = false D.OnEvent("PLAYER_UPDATE_RESTING")
  D.Mine().habits["BiSShop:vendor"], D.Mine().hush = nil, {}
  for i = 1, 6 do t = t + 61 GAME.resting = i % 2 == 0 D.MomentsChanged() D.Open("BiSShop:vendor") end
  GAME.resting = true D.MomentsChanged()
  ok(not guessed("BiSShop:vendor"), "used half in town, half out: no guess (60% of its uses must be there)")
  -- an app says where it belongs; the moments after dying and after a fight
  D.Register{ owner = "BiSShop", key = "grave", name = "Grave", order = 92, page = { title = function() return "Grave" end, rows = function() return {} end },
    card = { moments = { died = true }, prio = function(out) return out and 2 or nil end, lines = function() return { "GRAVE", "", "Run back", "", "ink2" } end } }
  ok(not guessed("BiSShop:grave"), "alive: nothing")
  dead = true D.OnEvent("PLAYER_DEAD")
  ok(D.Moments().dead and D.Moments().died and guessed("BiSShop:grave"), "you died: the card that says it belongs there comes")
  dead = false D.OnEvent("PLAYER_ALIVE")
  t = t + D.AFTER_DEATH + 1
  ok(not D.Moments().died and not guessed("BiSShop:grave"), "two minutes later: gone by itself")
  D.OnEvent("PLAYER_REGEN_ENABLED")
  ok(D.Moments().fought, "just after a fight")
  t = t + D.AFTER_FIGHT + 1
  ok(not D.Moments().fought, "and thirty seconds later not")
  -- lean: where you are is asked on the deck's events; a paint only reads it
  do
    local Cost = dofile("../_bisdev/dev/cost.lua")
    D.MomentsChanged() D.Moments()
    local nc = Cost.Count(function() for _ = 1, 10 do D.Guess(vendor) D.Guess(bank) end end)
    print(("   cost: 20 guesses between events = %d calls"):format(nc))
    ok(nc <= 40, "20 guesses between events: the clock and who you are, nothing else", nc)
  end
  -- the switch, and its row on the switches page
  D.Store().sw.guess = false
  t = t + 61 dead = true D.OnEvent("PLAYER_DEAD")
  ok(not guessed("BiSShop:grave"), "the switch off: no guessed cards")
  dead = false
  local row
  for _, g in ipairs(D.SWITCHES) do for _, x in ipairs(g[2]) do if x[1] == "guess" then row = x end end end
  ok(row and row[2] == "Cards where you use them", "its switch: HOME, Cards where you use them")
  -- the client hides an answer: no error
  _G.IsResting = function() error("hidden") end
  D.MomentsChanged()
  ok(pcall(D.Moments) and not D.Moments().town, "a refused question: not there, no error")
  _G.IsResting = function() return GAME.resting end
  _G.GetTime, _G.UnitIsDeadOrGhost, _G.IsInGroup = keepT, keepDead, keepGroup
  GAME.resting = false
  D.MomentsChanged()
end

-- THE COLOUR PASS (22 Nov): a class as a name's colour, a class's circle as a row's picture
do
  local keepC, keepT = rawget(_G, "RAID_CLASS_COLORS"), rawget(_G, "CLASS_ICON_TCOORDS")
  _G.RAID_CLASS_COLORS = { SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
  _G.CLASS_ICON_TCOORDS = { SHAMAN = { 0.25, 0.49, 0.25, 0.5 } }
  local pic, co = D.ClassPic("shaman")
  ok(pic == D.CLASS_SHEET and co[1] == 0.25 and co[4] == 0.5 and D.ClassPic("NOBODY") == nil, "a class's picture: the sheet and its corner")
  D.Register{ owner = "BiSPaint", key = "cls", name = "Classes", order = 95, page = { title = function() return "Classes" end,
    rows = function() return { { pic = pic, coords = co, text = "Chainheal", tint = "SHAMAN", sub = "level 60 shaman" }, { pic = 136048, text = "Plain" } } end } }
  D.Store().apps = {}
  D.Show() D.Flip("portrait") D.Size(300, 620) D.Open("BiSPaint:cls")
  local r1, r2 = find("row", 1), find("row", 2)
  ok(r1 and r1.pic.crop[1] == 0.25 and r1.a.tone == "SHAMAN" and r2.pic.crop == D.ICON_CROP, "painted: cut from the sheet, the name in the class's colour; a plain icon trimmed as before",
    r1 and tostring(r1.a.tone))
  _G.RAID_CLASS_COLORS, _G.CLASS_ICON_TCOORDS = keepC, keepT
  D.page = "home"
end

-- EVERY SETTING IN THE PHONE (22 Dec 2026, Arn: "build the tiles one in the phone")
do
  D.setFrom = {}
  D.Store().sw, D.Store().apps = {}, {}
  D.trail, D.page = {}, "home"
  D.Show() D.Size(300, 620)
  ok(not D.HasSettings(), "nobody handed settings in yet")
  D.Open("BiSDeck:settings") ok(D.page == "settings", "the word Settings on home opens the phone's own") click(find("settile", 1)) ok(D.page == "switches", "its switches") click(find("back")) click(find("back")) ok(D.page == "home", "and home again", D.page)
  local onA, sound, look, less = true, false, 2, 5
  D.SettingsFrom("BiSOne", function() return {
    { key = "own", name = "Addon", about = "The addon.", own = true, rows = function() return {} end },
    { key = "a", name = "Alpha", about = "The first.", on = function() return onA end, set = function(v) onA = v end, rows = function() return {
      { text = "Sound", sub = "It rings", sw = sound, right = sound and "ON" or "OFF", flush = true, act = { chip = true, fn = function() sound = not sound end } },
      { text = "Look", sub = "How it looks", right = "two", flush = true, seg = { values = { "one", "two", "three" }, at = look, pick = function(i) look = i end }, act = { chip = true, fn = function() end } },
      { text = "Many", right = tostring(less), flush = true, less = { fn = function() less = less - 1 end }, more = { fn = function() less = less + 1 end } } } end },
  } end)
  D.SettingsFrom("BiSBad", function() error("no list") end)
  local before = #said
  D.page = "home" D.Dirty(true) D.Open("BiSDeck:settings")
  ok(D.page == "settings" and count("settile") == 4 and find("title").a.text == "Settings", "Settings: the phone's own, the addon's, and the way back to the start; a list that breaks takes nothing with it", count("settile"))
  ok(#said == before + 1, "(and is said once)", #said - before)
  ok(find("kicker").a.text == "THE PHONE'S OWN", "whose they are", find("kicker").a.text)
  local own, a = find("settile", 3), find("settile", 4)
  ok(own.a.text == "Addon" and own.a.tone == "gold" and own.b.text == "" and not (own.dot and own.dot.shown) and not own.hush, "the addon's own page: gold, no lamp, nothing to switch")
  ok(a.a.text == "Reset" and not a.hush, "a tool is no tile here, and the store has one door: STORE at the foot of home") D.StoreOpen(nil, 2)
  ok(D.page == D.STORE and find("tab", 2).a.tone ~= nil and D.defs[D.STORE].tab == 2 and count("row") > 3, "to all of them", D.page) click(find("back")) ok(D.page == "settings", "back: the settings", D.page)
  D.StoreOpen(nil, 2) D.storeS.words = "alpha" D.Paint() click(find("row", 1)) ok(find("title").a.text == "Alpha" and find("row", 1).a.text == "Settings", "an app's page there: its settings") click(find("row", 1))
  ok(D.page == "set:BiSOne:a" and find("title").a.text == "Alpha" and count("row") == 4, "a click: its page", D.page)
  local r1, r2, r3 = find("row", 1), find("row", 2), find("row", 3)
  ok(r1.a.text == "Switched on" and r1.pill.shown and r1.pill.a.text == "ON" and r1.b.text == "", "the tool's switch first: a pill, its word on it")
  ok(r2.pill.shown and r2.pill.a.text == "OFF" and r2.c.text == "It rings" and not (r2.v and r2.vb.shown), "a setting with its few words and a pill, no chip")
  ok(count("seg") == 3 and find("seg", 2).lit and not find("seg", 1).lit and r3.a.text == "Look" and r3.b.text == "" and not (r3.v and r3.v.shown), "a choice: all of them in sight, the one that counts lit")
  ok(find("seg", 1).pts[1][5] > r3.pts[1][5] - r3.h and find("seg", 1).level > r3.level, "inside its row, over it")
  click(r2) ok(sound == true and find("row", 2).pill.a.text == "ON", "a press flips it")
  click(find("seg", 3)) ok(look == 3 and find("seg", 3).lit, "a press picks one")
  click(find("plus", 1)) ok(less == 6 and find("row", 4).b.text == "6", "- and + stay")
  click(find("row", 1)) ok(onA == false and find("row", 1).a.text == "Switched off", "the first row switches the tool off")
  onA = true
  -- a piece used for something else keeps nothing of it
  D.Open("BiSTools:bosses")
  local left = 0
  for _, w in ipairs(D.frame.pieces) do if w.shown and (w.pill and w.pill.shown or w.dot and w.dot.shown) then left = left + 1 end end
  ok(left == 0, "no pill or dot left behind on another page", left)
  -- the ways out
  D.page = "set:BiSOne:a" D.Dirty(true)
  click(find("back")) ok(D.page == D.STORE and find("title").a.text == "Alpha", "back: its page in the store, where you came from") click(find("back")) ok(count("row") == 1, "back: the list, as you left it")
  D.OpenSettings("BiSOne:a") click(find("back")) ok(D.page == "settings", "asked for from outside: back to the settings")
  click(find("settile", 1)) ok(D.page == "switches" and find("title").a.text == "The phone", "the first tile: the phone's own switches")
  click(find("back")) ok(D.page == "settings", "back from those: the tiles too")
  click(find("back")) ok(D.page == "home", "back again: home")
  D.page = "set:BiSOne:gone" D.Paint() ok(D.page == "home", "a page nobody hands in any more: home", D.page)
  -- the search
  D.OpenSettings()
  local e = D.frame.find
  e.text = "RINGS" e.scripts.OnTextChanged(e, true) D.Paint()
  ok(count("settile") == 0 and count("row") == 1 and find("row").a.text == "Sound" and find("row").c.text == "Alpha", "a word finds a setting by its few words, whatever the letters' size; its tool under it")
  click(find("row")) ok(sound == false and find("row").pill.a.text == "OFF", "and it works from there")
  click(find("back")) ok(D.page == "home" and D.setWords == nil, "leaving forgets the words")
  -- one tool's page straight away; a visit
  ok(D.OpenSettings("BiSOne:a") and D.page == "set:BiSOne:a" and not D.visit and D.Store().open == true, "straight to one tool")
  D.Close()
  ok(D.OpenSettings(nil, true) and D.visit and D.Store().open == false, "the phone switched off: only its settings, the save does not say open")
  click(find("home")) ok(not D.frame.shown and not D.visit and D.page == "home", "the home bar closes a visit")
  D.OpenSettings(nil, true) click(find("gear")) ok(not D.frame.shown and not D.visit, "so does DONE")
  D.OpenSettings(nil, true) D.Fold() ok(not D.frame.shown and not D.foot.shown, "Escape too, no header left behind")
  GAME.fight = true D.Fight(true) ok(D.OpenSettings() == false and not D.frame.shown, "never in a fight") GAME.fight = false D.Fight(false)
  -- a row that shows something while the mouse is on it
  local seen = {}
  D.SettingsFrom("BiSOne", function() return { { key = "a", name = "Alpha", rows = function() return { { text = "Many", right = "1", over = function(v) seen[#seen + 1] = v end,
    less = { fn = function() end }, more = { fn = function() end } } } end } } end)
  D.OpenSettings("BiSOne:a")
  local w = find("row", 1) w.scripts.OnEnter(w) w.scripts.OnLeave(w)
  w = find("plus") w.scripts.OnEnter(w) w.scripts.OnLeave(w)
  ok(#seen == 4 and seen[1] == true and seen[2] == false and seen[3] == true and seen[4] == false, "told when the mouse comes and goes, on its keys too", #seen)
  D.setFrom, D.setList = {}, nil
  D.page = "home"
end

-- A REAL HEAD ON A ROW (23 Dec 2026, DeckFace.lua: Arn picked B, "Popping out")
do
  assert(loadfile("DeckFace.lua"))()
  local realCF, models, clock, realTime = CreateFrame, {}, 500, GetTime
  GetTime = function() return clock end
  local slow, blind = {}, {}                                 -- (what loads late; units whose body never comes)
  CreateFrame = function(kind, ...)
    local f = realCF(kind, ...)
    if kind == "PlayerModel" then
      models[#models + 1] = f
      f.sets, f.file = 0, 0
      local function dress(what) f.sets, f.what = f.sets + 1, what f.file = f:IsShown() and not slow[what] and not blind[what] and 77 or 0      -- (hidden: loads nothing)
        if f.file > 0 and f.scripts.OnModelLoaded then f.scripts.OnModelLoaded(f) end end      -- (in its memory: the client says so at once, in the middle of our paint)
      f.ClearModel = function() f.what, f.file = nil, 0 end
      f.SetUnit = function(_, u) assert(type(u) == "string") dress(u) end
      f.SetDisplayInfo = function(_, d) assert(type(d) == "number") dress(d) end
      f.GetModelFileID = function() return f.file end
      f.SetPortraitZoom = function(_, z) f.zoom = z end
      f.SetFacing = function(_, y) f.yawSet = y end
      f.SetPaused = function(_, v) f.paused = v end
    end
    return f
  end
  local who, top = {}, nil
  for i = 1, 5 do who[i] = { key = "p" .. i, display = 1000 + i } end
  who[4] = { key = "p4" }
  D.Register{ owner = "BiSFace", key = "f", name = "Faces", order = 0.1, page = { title = function() return "Mo" end, kicker = function() return "Away" end, face = function() return top end,
    rows = function() local o = {} for i, w in ipairs(who) do o[i] = { text = "Name " .. i, sub = "words", pic = "letter", dot = "good", face = w or nil, act = { word = "read", peek = true, fn = function() end } } end return o end } }
  D.Store().sw = {}
  D.Show() D.Flip("portrait") D.Size(260, 462) D.Open("BiSFace:f") D.Paint()
  local function rowsUp() local o = {} for _, w in ipairs(D.frame.pieces) do if w:IsShown() and w.kind == "row" then o[#o + 1] = w end end return o end
  local rs = rowsUp()
  ok(#rs == 5 and #models == 4, "a model a person, none for somebody nobody knows", #models)
  ok(rs[1].head and rs[1].head.what == 1001 and rs[1].head:IsShown() and not rs[1].pic:IsShown(), "their body; the picture steps aside")
  ok(rs[4].head == nil and rs[4].pic:IsShown() and rs[4].room == rs[1].room, "nobody known: the picture, in the same room, so the names stand under each other")
  do -- (Arn, 24 Dec, heads over the names: "smaller in that circle")
    local w, F = rs[1], D.FACE
    local x, y = w.head.pts[1][4], w.head.pts[1][5]
    ok(w.head.h == F.hole and y >= 0 and y + F.hole <= w.h and x == F.room / 2 and x + F.disc / 2 <= F.room, "a small head, all of it inside its row", w.head.h .. " / " .. w.h)
    ok(w.faceBack.shown and w.faceBack.w == F.disc and w.faceBack.pts[1][4] == x and w.faceBack.pts[1][5] == y + F.hole / 2 and F.disc <= w.h, "in the middle of its round frame")
    ok(F.hole * math.sqrt(2) / 2 <= F.disc / 2 + 0.5 and F.title.hole * math.sqrt(2) / 2 <= F.title.disc / 2 + 0.5, "the rim covers the corners of the model")
    ok(w.faceOn:GetFrameLevel() > w.head:GetFrameLevel() and w.howOn:GetFrameLevel() > w.faceOn:GetFrameLevel(), "head, rim, light: one over the other")
    ok(rs[4].faceBack.shown and rs[4].pic.w == F.hole + 1, "somebody nobody knows: the picture, in the same frame", rs[4].pic.w)
  end
  ok(rs[1].how:IsShown() and rs[1].howOn:GetFrameLevel() > rs[1].head:GetFrameLevel(), "the light is over the head, not behind it")
  -- (Arn, 24 Dec: "when i click back its blank for like 2 secongs": a head that was loaded already asked for a paint inside the paint)
  local before = #models for _, v in pairs(D.frame.faces) do v.how = nil end D.dirty, D.soon = nil, nil D.Paint() ok(#rowsUp() == 5 and count("title") == 1 and count("back") == 1, "heads that load in the middle of a paint: every row is there", #rowsUp()) ok(#models == before, "the same heads, dressed again") for _, v in ipairs(models) do v.sets = math.min(v.sets, 1) end
  ok(D.dirty and D.soon and not D.painting, "and what they asked for comes at the next look") D.Paint() ok(not D.dirty and not D.paintAgain, "once")
  do local keep = D.Model D.Model = function() error("bad day") end ok(not pcall(D.Paint) and not D.painting, "a paint that fails does not lock the phone") D.Model = keep D.Paint() ok(#rowsUp() == 5, "the next one paints") end
  do -- who leans far forward looks straight ahead
    local v = rs[3].head who[3].side = 0 v.yaw = nil D.Paint() v.scripts.OnModelLoaded(v) ok(v.yawSet == 0 and rs[1].head.yawSet == D.FACE.side, "a troll: straight ahead; the others turned away", tostring(v.yawSet))
    rs[3].scripts.OnEnter(rs[3]) for _ = 1, 30 do if v.scripts.OnUpdate then v.scripts.OnUpdate(v, 1 / 60) end end rs[3].scripts.OnLeave(rs[3]) for _ = 1, 30 do if v.scripts.OnUpdate then v.scripts.OnUpdate(v, 1 / 60) end end
    ok(v.yawSet == 0 and v.scripts.OnUpdate == nil, "the mouse comes and goes: there it stays") who[3].side = nil D.Paint() v.yaw = nil
  end
  local sets = 0 for _, v in ipairs(models) do sets = sets + v.sets end
  for _ = 1, 5 do D.Paint() end
  local again = 0 for _, v in ipairs(models) do again = again + v.sets end
  ok(again == sets, "painted again: nobody is dressed twice", again)
  -- the list moves: the same model goes along
  local mine = rs[1].head
  table.insert(who, 1, table.remove(who, 5)) D.Paint() rs = rowsUp()
  ok(rs[2].head == mine and mine.sets == 1, "the list moves: the head goes along, not dressed again")
  -- still, until the mouse is on it
  ok(mine.scripts.OnUpdate == nil, "still: nothing runs")
  mine.zoom, mine.yawSet = nil, nil mine.scripts.OnModelLoaded(mine) ok(mine.zoom == D.FACE.zoom and mine.yawSet == D.FACE.side, "loaded: the camera on the head again, turned a little away")
  rs[2].scripts.OnEnter(rs[2]) ok(mine.paused == false and mine.scripts.OnUpdate, "the mouse is on them: awake")
  for _ = 1, 30 do if mine.scripts.OnUpdate then mine.scripts.OnUpdate(mine, 1 / 60) end end
  ok(mine.yawSet == 0 and mine.scripts.OnUpdate == nil and mine.paused == false, "turned to you, then no more ticks, and it breathes", tostring(mine.yawSet))
  rs[2].scripts.OnLeave(rs[2]) for _ = 1, 30 do if mine.scripts.OnUpdate then mine.scripts.OnUpdate(mine, 1 / 60) end end
  ok(mine.yawSet == D.FACE.side and mine.scripts.OnUpdate == nil and mine.paused == true, "the mouse is gone: away again, still")
  -- near: themselves; gone again: they stay themselves
  who[2].unit = "party1" D.Paint() ok(mine.what == "party1", "they come near: their own character")
  who[2].unit = nil D.Paint() ok(mine.what == "party1" and mine:IsShown(), "they walk off: still their own face")
  -- slow to load: the picture until it is there, asked again a few times, then left alone
  slow[2000] = true who[1] = { key = "new", display = 2000 } D.Paint() rs = rowsUp()
  local late = rs[1].head
  ok(rs[1].pic:IsShown() and D.ticking, "not drawn yet: the picture, and it looks again")
  local had = late.sets for _ = 1, 5 do D.Paint() end ok(late.sets == had, "not at every paint", late.sets)
  for _ = 1, 12 do clock = clock + 1 D.Paint() end
  ok(late.sets == 6, "asked again five times at most", late.sets)
  who[1] = { key = "p5", display = 1005 } D.Paint() who[1] = { key = "new", display = 2000 } D.Paint() clock = clock + 1 D.Paint()
  ok(late.sets == 8, "away from the page and back: tried once more", late.sets)
  slow[2000] = nil late.file = 77 D.Paint() ok(not rowsUp()[1].pic:IsShown(), "there at last: the head")
  -- in sight, but the game draws nothing: their race stands in
  blind.raid7 = true who[1] = { key = "blind", unit = "raid7", display = 2001 } D.Paint()
  for _ = 1, 8 do clock = clock + 1 D.Paint() end
  ok(rowsUp()[1].head.what == 2001, "a body that never comes: one of their race", tostring(rowsUp()[1].head.what))
  -- the head over a conversation
  local function left(w) for _, p in ipairs(w.pts) do if p[1] == "TOPLEFT" then return p[4], -p[5] end end end
  for _, look in ipairs({ "dark", "glass", "cards" }) do
    D.SetTheme(look) top = nil D.Paint() local x0 = left(find("title"))
    top = { key = "top", display = 1001 } D.Paint()
    local x1, y1 = left(find("title")) local x2, y2 = left(find("kicker"))
    ok(x1 - x0 == D.FACE.title.room and x2 >= x1 and y2 > y1, look .. ": the name moves over for the head, the line stands under it", x1 - x0)
    local v = D.frame.faces.top
    local lx, ly = v.pts[1][4], v.pts[1][5]
    ok(v:IsShown() and lx - D.FACE.title.disc / 2 >= -D.FACE.title.room and lx + D.FACE.title.disc / 2 <= 0 and ly >= -T.DECK_L.KICK and find("title").faceBack.shown, look .. ": and it stands in that room, in its round frame", lx)
    local first = select(2, left(rowsUp()[1]))
    ok(first >= y2 + T.DECK_L.KICK, look .. ": the first row stands under the line", first)
  end
  D.SetTheme("dark") D.Paint()
  ok(D.FaceDrawn("top") == true and D.FaceDrawn("nobody") == nil, "over a conversation too; and it says who has drawn")
  -- a fight, a clean screenshot: gone, and back
  local f = D.frame
  local function up() local n = 0 for _, v in pairs(f.faces) do if v:IsShown() then n = n + 1 end end return n end
  ok(up() == 5, "five heads up", up())
  D.fight = true D.Paint() ok(up() == 5, "a fight: the heads stay", up()) D.fight = nil D.Paint() ok(up() == 5, "after it: back", up())
  local UA = UIParent.GetAlpha UIParent.GetAlpha = function() return 0 end D.UiAlpha() ok(up() == 0, "the interface faded for a picture: gone at once", up()) UIParent.GetAlpha = UA D.UiAlpha() D.Paint() ok(up() == 5, "and back")
  -- many people: the models are used again, never more than FACE.most
  for r = 1, 8 do for i = 1, 5 do who[i] = { key = "m" .. r .. i, display = 3000 + r * 10 + i } end D.Paint() end
  local n = 0 for _ in pairs(f.faces) do n = n + 1 end
  ok(n <= D.FACE.most and #models <= D.FACE.most + 1 and rowsUp()[3].head.what == 3083, "forty people: the same few models", n .. " / " .. #models)
  -- (a model that was somebody's own body, now somebody else's)
  who[1].unit = "party3" D.Paint() local own = rowsUp()[1].head ok(own.what == "party3", "one of them near")
  local all = {} for r2 = 1, 4 do for i = 1, 5 do who[i] = { key = "n" .. r2 .. i, display = 4000 + r2 * 10 + i } end D.Paint() for _, w in ipairs(rowsUp()) do if w.head == own then all[#all + 1] = own.what end end end
  ok(all[1] and all[1] ~= "party3", "used again: never the last one's face", tostring(all[1]))
  local most = D.FACE.most D.FACE.most = 4 f.faces = {} D.Paint() local heads = {} for _, w in ipairs(rowsUp()) do if w.head then heads[w.head] = (heads[w.head] or 0) + 1 end end
  local n3, two = 0, 0 for _, c in pairs(heads) do n3 = n3 + 1 if c > 1 then two = two + 1 end end ok(n3 == 3 and two == 0 and rowsUp()[5].pic:IsShown(), "more people than models: the rest keep their picture, nobody's is taken", n3 .. " / " .. two) D.FACE.most = most f.faces = {} D.Paint()
  -- a page without heads: the rows stand as they always did
  local far = select(2, left(rowsUp()[2])) - select(2, left(rowsUp()[1]))
  local kept = { unpack(who) } for i = 1, 5 do who[i] = false end D.Paint() local bare = rowsUp()
  ok(bare[1].room == nil and bare[1].head == nil and bare[1].pic:IsShown() and not bare[1].faceBack.shown and not bare[1].faceRim.shown, "no heads: the rows as before, nothing left of the last ones")
  ok(far - (select(2, left(bare[2])) - select(2, left(bare[1]))) == 0, "with heads: the rows stand as close as any", far) for i = 1, 5 do who[i] = kept[i] end D.Paint()
  -- lean: a list that stands asks one thing a head
  local asks = 0 for _, v in pairs(f.faces) do local g = v.GetModelFileID v.GetModelFileID = function(...) asks = asks + 1 return g(...) end end
  D.Paint() ok(asks <= 3 * 6, "a paint: a few questions a head", asks)
  -- another page: none of them left standing
  D.page = "home" D.Paint() ok(up() == 0, "another page: none left behind", up())
  D.defs["BiSFace:f"] = nil CreateFrame, GetTime = realCF, realTime D.Hide()
end

-- THE BIG ARROW (23 Dec 2026, DeckNav.lua: Arn picked "phone 2", one huge arrow and a number)
do
  assert(loadfile("DeckNav.lua"))()
  local turn, asked, big = 0.5, 0, "112 yd"
  local hero = { art = "nav", share = 0.55, file = "Interface\\AddOns\\X\\Media\\NavArrow", big = big, small = "Blood of Heroes",
    turn = function() asked = asked + 1 return turn end,
    look = { file = 203722, icon = 7 } }
  D.Register{ owner = "BiSNav", key = "n", name = "Nav", order = 0.1, page = { hero = function() return hero end,
    boxes = function() return { { "A", "1" } } end, keys = function() return { { word = "END", fn = function() end } } end } }
  D.Store().sw = {}
  D.Show() D.Flip("portrait") D.Size(260, 462) D.Open("BiSNav:n") D.Paint()
  local w = find("hero")
  local v = w and w.nav
  ok(v and v.shown and v.arrow.tex == hero.file and v.a.text == "112 yd" and v.c.text == "Blood of Heroes", "the arrow, the number, the name")
  ok(w.h > 462 * 0.4, "it takes more of the page than a picture does", w.h)
  asked = 0 D.Paint()
  ok(asked == 1, "painted: asked once", asked)
  ok(v.stage.shown and v.icon.shown and v.icon.tex == 7, "a client with no 3D scene: the thing's picture, under the name")
  -- THE THING ITSELF, TURNING (23 Dec 2026: "a 3d model thats rotating so we know what we are looking for")
  local Sc, box, who = nil, nil, nil
  local realCF, made = CreateFrame, 0
  CreateFrame = function(kind, ...)
    local f = realCF(kind, ...)
    if kind == "PlayerModel" then
      who = f
      f.ClearModel = function() end f.SetCreature = function(_, id) f.is = id end f.SetPortraitZoom = function() end f.SetFacing = function(_, y) f.yaw = y end
      f.GetModelFileID = function() return f.drawn end
    end
    return f
  end
  Sc = { SCENE_FIGHT = true, New = function(p, o) made = made + 1 return { f = p, o = o, lens = 0.8, w = 240, h = 90 } end, Camera = function(sc) sc.w, sc.h = v.sizeW, v.sizeH sc.cams = (sc.cams or 0) + 1 end,
    Take = function() return { alpha = 1, dressed = 0 } end, Dress = function(a, x) a.file = x.file a.dressed = a.dressed + 1 end, Box = function() if box then return unpack(box) end end,
    call = function(a, m, x) if m == "SetAlpha" then a.alpha = x end end, Place = function(_, a, x, y, z, yaw, k) a.x, a.y, a.z, a.yaw, a.k = x, y, z, yaw, k end,
    Guard = function(sc) sc.on = not sc.off end }
  local was = T.Scene
  T.Scene, v.sc = Sc, nil D.Paint()
  ok(made == 1 and v.sc.o.fight == true and v.it.file == 203722, "its model asked for, in a scene that stays in a fight")
  ok(v.it.alpha == 0 and v.icon.shown, "not drawn yet: unseen, the picture stands there")
  box = { -2.3, -2.5, 0, 2.5, 2.7, 0.9 }                      -- (Blood of Heroes: a flat pool)
  local tick2 = v.scripts.OnUpdate
  asked = 0 local yaw = v.yaw or 0
  for _ = 1, 60 do tick2(v, 1 / 60) end
  ok(asked <= D.NAV_FPS and asked >= 10, "a second: at most 20 turns", asked)
  ok(v.it.alpha == 1 and not v.icon.shown and v.it.dressed == 1, "drawn: the model, no picture; dressed once")
  ok(v.it.yaw - yaw > 0.4 and v.it.yaw - yaw < 0.8, "it turns, slowly", v.it.yaw - yaw)
  local c, s = math.cos(v.it.yaw), math.sin(v.it.yaw)
  ok(math.abs(v.it.x + 0.1 * c - 0.1 * s) < 0.001 and math.abs(v.it.y + 0.1 * s + 0.1 * c) < 0.001 and math.abs(v.it.z + 0.45) < 0.001, "round its own middle", v.it.x .. "," .. v.it.y)
  local function fits(b)
    local k = D.NavFit(v.sc, unpack(b))
    local H = 2 * D.NAV_DIST * math.tan(0.4)
    local flat, high = math.sqrt((b[4] - b[1]) ^ 2 + (b[5] - b[2]) ^ 2), b[6] - b[3]
    local up, wide = k * (high * math.cos(D.NAV_PITCH) + flat * math.sin(D.NAV_PITCH)) / H, k * flat / (H * v.sc.w / v.sc.h)
    return math.max(up, wide) < 0.9 and math.max(up, wide) > 0.8
  end
  ok(fits(box) and fits({ 0, 0, 0, 0.3, 0.3, 4 }) and fits({ -9, -9, 0, 9, 9, 0.1 }) and fits({ -0.1, -0.1, 0, 0.1, 0.1, 0.1 }), "flat, tall, huge or tiny: it fills its room and stays in it")
  local cams = v.sc.cams
  D.Size(300, 520) D.Paint() ok(v.sc.cams == cams + 1 and v.sc.w == v.stage.w and v.it.dressed == 1, "another size: measured again, not dressed again")
  D.Paint() ok(v.sc.cams == cams + 1, "the same size: nothing asked again") D.Size(260, 462)
  box = nil hero.look = { file = 219437 } D.Paint() ok(v.it.file == 219437 and v.it.alpha == 0 and not v.icon.shown, "another thing: the last one is not left standing there")
  hero.look = { npc = 3323, icon = 9 } D.Paint() ok(who and who.is == 3323 and who.shown and v.sc.on == false and v.icon.shown, "a creature: by its number, and its picture until it is there")
  local cam = {} who.SetCamDistanceScale = function(_, k) cam[#cam + 1] = k end for _ = 1, 10 do tick2(v, 1 / 60) end ok(#cam == 0, "not there yet: the camera waits")
  do local n, real = 0, who.SetCreature who.SetCreature = function(...) n = n + 1 return real(...) end
    for _ = 1, 125 do tick2(v, 1 / 60) end ok(n >= 1 and n <= 3, "never met: asked for again, about once a second", n)
    for _ = 1, 60 * 30 do tick2(v, 1 / 60) end ok(n == D.NAV_ASK - 1, "and not for ever", n) who.SetCreature = real end
  who.drawn = 119 for _ = 1, 10 do tick2(v, 1 / 60) end ok(not v.icon.shown and who.yaw == v.yaw, "there: it turns too")
  ok(#cam == 1 and cam[1] == D.NAV_BACK and who.w == v.stage.h and who.h == v.stage.h, "a square and a step back, asked once: head to feet", #cam)
  D.Size(300, 520) D.Paint() ok(#cam == 2 and who.h == v.stage.h, "another size: asked again", #cam) D.Size(260, 462) D.Paint()
  local before = #cam hero.look = { npc = 3324 } D.Paint() local had = #cam ok(had == before + 1, "the next one gets his own step back", had) for _ = 1, 10 do tick2(v, 1 / 60) end ok(who.is == 3324 and cam[had] and #cam == had, "somebody else: asked for them", #cam)
  hero.look = { file = 203722 } box = { 0, 0, 0, 1, 1, 1 } D.Paint() ok(not who.shown and v.sc.on == true and v.it.alpha == 1, "and back to a thing")
  local side = v.arrow.h
  hero.look = nil D.Paint() ok(not v.stage.shown and v.sc.on == false and v.arrow.h > side, "nothing known: no empty box, a bigger arrow", v.arrow.h .. " > " .. side)
  hero.look = { file = 203722 } CreateFrame, T.Scene, v.sc = realCF, was, false
  turn = nil D.NavTurn(v) ok(v.arrow.alpha == 0.25, "nothing to point at: faint, never a wrong way")
  turn = 0 D.NavTurn(v) ok(v.arrow.alpha == 1, "and back")
  hero.turn = function() error("broken") end D.NavTurn(v) ok(v.arrow.alpha == 0.25, "an addon that breaks does not take the phone with it")
  hero.turn = nil
  D.Size(220, 300) D.Paint()
  w = find("hero")
  if v and w then
    local a = v.arrow
    local ap, np = a.pts[#a.pts], v.a.pts[#v.a.pts]
    local mid, swing = -ap[5], a.h * D.NAV_SWING
    ok(mid - swing >= 3 and ap[1] == "CENTER", "turned any way, it stays under the card's top", mid - swing)
    ok(mid + swing <= -np[5] - v.a.size + 1, "and off its number", mid + swing)
  end
  if w then ok(w.nav.arrow.h + 40 <= w.h, "a small phone: the arrow stays in its card", w.nav.arrow.h .. " in " .. w.h) end
  D.Size(260, 462) D.page = "home" D.Paint()
  for _, x in ipairs(D.frame.pieces) do ok(not (x.shown and x.nav and x.nav.shown), "another page: no arrow left on it") end
  D.defs["BiSNav:n"] = nil
end

-- AN ITEM'S QUALITY IN A KIT WITHOUT THE BiSTheme ADDON (22 Dec 2026: greens and epics came out white in every embedded copy). Last:
-- it loads a kit of its own.
do
  local keep, want = BiSTheme, BiSTheme.hex
  BiSTheme = nil
  for _, x in ipairs({ "Console.lua", "DeckLayout.lua", "Letters.lua", "DeckLook.lua", "Glass.lua", "Deck.lua" }) do assert(loadfile(x))() end
  local h = BiSTheme.hex
  for _, k in ipairs({ "uncommon", "rare", "epic" }) do ok(h[k] and h[k] == want[k], "an embedded kit has the colour of " .. k, h[k]) end
  for _, th in ipairs(BiSTheme.Deck.THEMES) do if th.key == "light" then ok(th.hex.uncommon and th.hex.rare and th.hex.epic, "darker ones on the light theme") end end
  BiSTheme = keep
end

-- THE PHONE RINGS (DeckRing.lua, 23 Dec 2026): a job slides in, counts down, is taken or not; silences; never in a fight
do
  local keepT, keepP, t, rang = _G.GetTime, _G.PlaySound, 5000, 0
  _G.GetTime = function() return t end
  _G.PlaySound = function(id, ch) if type(id) ~= "number" or type(ch) ~= "string" then error("PlaySound", 2) end rang = rang + 1 end
  assert(loadfile("DeckRing.lua"))()
  local R = D.RING
  local how, took = nil, 0
  local function job(id, more)
    local o = { id = id, kind = "jobs", head = "New job", title = "Scholomance", need = "Needs: HEALER, DPS", note = "A name, you go as healer", ink = "gold", secs = 20,
      yes = { word = "ACCEPT", fn = function() took = took + 1 return "Told her" end }, gone = function(h) how = id .. " " .. h end }
    for k, v in pairs(more or {}) do o[k] = v end
    return o
  end
  local f
  local function up() return f.shown and not f.leaving end      -- (shrinking back into the pill is not "up")
  local over = false
  local function near(a, b) return math.abs(a - b) < 0.01 end
  local function pass(s) while s > 1e-6 do local d = math.min(s, 0.05) t = t + d s = s - d if f.shown then f.scripts.OnUpdate(f, d) end end end
  GAME.fight = false D.Fight(false) D.Close()
  ok(D.ringFrame == nil and not select(1, D.Ring{ title = "x" }) and not select(1, D.Ring{ id = 1, title = "" }), "no words or no id: no ring, and no frame before the first one")
  ok(D.Ring(job("a")) == true, "it rings with the phone shut")
  f = D.ringFrame
  f.IsMouseOver = function() return over end
  ok(f.shown and f.parent == UIParent and f.pts[1][1] == "TOP" and f.pts[1][2] == UIParent and f.pts[1][5] == R.TOP and f.title.text == "Scholomance" and f.need.text == "Needs: HEALER, DPS" and f.head.text == "NEW JOB", "the card: what, who is needed", f.title.text)
  ok(f.w == R.PILL_W and f.h == R.PILL_H and f.body.alpha == 0, "it starts as the pill, no words yet", f.w)
  ok(f.yes.shown and f.no.shown and f.yes.a.text == "ACCEPT" and f.no.a.text == "IGNORE" and f.yes.w > f.no.w and f.yes.lines[1].shown == false and f.no.lines[1].shown == false and not f.row[1].shown and not f.quiet[1].shown and f.quiet[1].a.text == "SILENT 5 MIN" and f.quiet[2].a.text == "1 HOUR" and f.quiet[3].a.text == "UNTIL I SAY", "two words, the green one wider; the silences only under the mouse")
  ok(secureMade >= 0 and not f.secure and not f.yes.secure, "nothing secure on it")
  click(f.yes) ok(took == 0 and f.shown, "a click as it grows does nothing (you were clicking something else)")
  pass(0.1) ok(f.w > R.PILL_W and f.w < R.MOST_W and f.h > R.PILL_H and f.body.alpha < 1, "it grows out of the pill", f.w) pass(0.4) ok(f.w == R.MOST_W and f.h == R.HEAD + 88 and f.body.alpha == 1 and f.alpha == 1 and f.r == R.CORNER, "and stands", f.h)
  over = true pass(0.4) ok(f.quiet[1].shown and f.quiet[3].shown and f.h == R.HEAD + 88 + R.QUIET and f.yes.shown, "the mouse on it: the silences, under everything else", f.h)
  over = false pass(0.4) ok(not f.quiet[1].shown and f.h == R.HEAD + 88, "off it: gone again", f.h) t = t - 0.8 D.ringAt = D.ringAt - 0.8
  ok(rang == 2, "two notes", rang) pass(4) ok(rang == 4, "and two more after a while", rang)
  local w = f.bar.w pass(5) ok(f.bar.w < w and f.secs.text == "0:1" .. tostring(math.ceil(20 - (t - D.ringAt)) - 10), "the bar runs out with the seconds", f.secs.text)
  ok(select(2, D.Ring(job("a"))) == "twice", "the same job twice: once")
  click(f.yes) ok(took == 1 and f.need.text == "Told her" and f.h > R.HEAD and not f.yes.shown and not f.no.shown and not f.quiet[1].shown and how == "a yes", "taken: it says what it did", f.need.text)
  click(f.yes) ok(took == 1, "one click, one answer")
  pass(0.3) ok(f.h == R.HEAD, "smaller: only the name and the answer", f.h) pass(R.SAID - 0.25) ok(f.shown and f.leaving and not D.ring and not f.body.shown and f.mouse == false, "then back into the pill") pass(0.3) ok(not f.shown and f.w == R.PILL_W and f.h == R.PILL_H, "and goes", f.w)
  do -- IT REALLY RINGS (minor 11, Arn: "i dont think i heard actual riging"): the addon's own files, a call round after round, cut off with the answer
    local keepF, keepS, keepA, files, stopped, will = _G.PlaySoundFile, _G.StopSound, D.ART.tone, {}, {}, true
    _G.PlaySoundFile = function(f, ch) if type(f) ~= "string" or ch ~= "Master" then error("PlaySoundFile", 2) end files[#files + 1] = f if will then return true, #files end end
    _G.StopSound = function(h) if type(h) ~= "number" then error("StopSound", 2) end stopped[#stopped + 1] = h end
    local which = "harp"
    D.ART.tone = { ring = function() return which end, dial = "dial", job = "chime" }
    local function list() return table.concat(files, " ") end
    local function person(id, more) local o = job(id, more) o.kind, o.call = "calls", true return o end
    rang = 0
    D.Ring(person("t1")) pass(0.1) ok(list() == "harp" and rang == 0, "a call: the ringtone, not the bell", list())
    which = "bell" pass(6) ok(list() == "harp bell bell", "again every so many seconds, whichever is picked now", list())
    local n = #stopped D.RingYes("Hello") ok(stopped[#stopped] == 3 and #stopped > n, "answered: cut off") pass(R.SAID + 1) ok(#files == 3 and not D.ring, "and it stays quiet", list())
    files = {} D.Ring(person("t2")) pass(0.1) D.RingDrop("t2") ok(stopped[#stopped] == 1 and D.toneOn == nil, "they hang up: cut off") pass(1)
    files = {} D.Ring(person("t3")) pass(0.1) n = #stopped D.RingFight(true) ok(#stopped == n + 1, "a fight: cut off") D.RingFight(false) pass(1)
    files = {} D.Ring(job("t4")) pass(9) ok(list() == "chime chime" and rang == 0, "a job: the chime, twice", list()) D.RingDrop("t4") pass(1)
    files = {} D.Ring(person("t5", { rings = 0 })) pass(4) ok(#files == 0 and rang == 0, "told to be quiet: quiet", list()) D.RingDrop("t5") pass(1)
    will = false files = {} D.Ring(person("t6")) pass(3.2) ok(rang == 2, "a file the game cannot play yet: the bell, as often", rang) D.RingDrop("t6") pass(1)
    rang = 0 D.Ring(job("t7")) pass(9) ok(rang == 4, "a job without its file: the four notes of before", rang) D.RingDrop("t7") pass(1)
    will = true files, rang = {}, 0 D.Store().ring.mute = true D.Ring(person("t8")) pass(4) ok(#files == 0 and rang == 0 and D.Tone("dial") == false, "muted: nothing at all", list()) D.Store().ring.mute = nil D.RingDrop("t8") pass(1)
    D.Tone("dial") D.Tone("dial") ok(stopped[#stopped] == 1 and D.toneOn == 2, "one sound at a time") D.ToneStop() D.ToneStop() ok(stopped[#stopped] == 2 and D.toneOn == nil, "")
    D.Ring(person("t9", { hush = false })) pass(0.6) over = true pass(0.4) ok(not f.quiet[1].shown, "hush = false: no silences on it") over = false pass(0.4) D.RingDrop("t9") pass(1)
    _G.PlaySoundFile, _G.StopSound, D.ART.tone = keepF, keepS, keepA
  end
  do -- A MESSAGE (minor 4): a row of answers, no notes of its own, renewed by the next line of the same person
    local read, yes = 0, 0
    local function msg(words, n)
      local row = { { word = "OPEN SHOP", main = true, fn = function() read = read + 1 end }, { word = "YES", fn = function() yes = yes + 1 return "You: Yes" end }, { word = "NO", fn = function() end }, { word = "X" }, { word = "TOO MANY" } }
      for i = #row, n + 1, -1 do row[i] = nil end
      return job("m", { need = words, row = row, rings = 0, renew = true, secs = 15 })
    end
    local before = rang
    ok(D.Ring(msg("hi", 5)) == true and f.row[1].shown and f.row[4].shown and not f.yes.shown and not f.no.shown and f.off.shown, "a row of answers, four at most, in place of the two")
    pass(5) ok(rang == before, "no notes: the game has its own sound for a whisper", rang)
    local w = 0 for i = 1, 4 do w = w + f.row[i].w end ok(w <= f.wide - 32 + 1e-6 and f.row[4].pts[1][4] + f.row[4].w <= f.wide - 16 + 1e-6, "they fit side by side", w)
    ok(D.Ring(msg("you there?", 2)) == true and f.need.text == "you there?", "the next line of the same one: its words now", f.need.text)
    ok(f.row[2].shown and not f.row[3].shown, "and its answers")
    ok(f.row[1].w > f.row[2].w * 1.5, "the button with the long word is the wide one", f.row[1].w)
    f.need.GetUnboundedStringWidth = function(self) return #self.text * self.size * 0.5 end
    local words = ("can you make it "):rep(8) D.Ring(msg(words, 2)) ok(f.need.text == words and f.need.wrap == true and f.h1 == R.HEAD + 3 * 16 + 42, "long words: three lines at most", f.h1)
    D.Ring(msg("you there?", 2)) ok(f.need.wrap == false and f.h1 == R.HEAD + 16 + 42 and f.head.text:find("MESSAGE", 1, true) == nil and f.head.text:find("A name", 1, true), "short ones: one line; the note stands beside the head", f.h1) f.need.GetUnboundedStringWidth = nil
    click(f.row[2]) ok(yes == 0, "not in the moment it changed") pass(0.24) ok(f.secs.text == "0:15" and f.alpha == 1, "the bar is full again, no second slide", f.secs.text)
    click(f.row[2]) ok(yes == 1 and f.need.text == "You: Yes" and not f.row[1].shown, "an answer: it says what went out", f.need.text) pass(R.SAID + 0.1) ok(not up(), "and goes")
    D.Ring(msg("again", 2)) pass(1) click(f.row[1]) ok(read == 1 and not up() and how == "m yes", "one that opens something: away at once", how)
    D.Ring(job("first")) ok(D.Ring(msg("one", 2)) == "waits" and D.Ring(msg("two", 2)) == "waits" and #D.ringLine == 1, "waiting behind a job: only its newest words", #D.ringLine)
    pass(1) click(f.no) ok(up() and f.need.text == "two" and not f.no.shown, "then it comes", f.need.text) D.RingDrop("m") ok(not up(), "read elsewhere: gone")
    D.Ring(job("after")) ok(f.yes.shown and f.no.shown and not f.row[1].shown, "a job after it has its two again") pass(1) click(f.no)
  end
  D.Ring(job("b")) ok(up() and f.yes.shown and not f.off.shown and f.need.text == "Needs: HEALER, DPS", "the next one has its buttons again") pass(1) click(f.no) ok(not up() and how == "b no" and took == 1, "declined", how)
  rang = 0 D.Ring(job("c")) pass(20.2) ok(not up() and how == "c missed" and rang == 4, "nobody answered: missed", how)
  -- what it pays: on the right, and the words on the left make room
  local widthOf = function(self) return #(self.text or "") * (self.size or 12) * 0.55 end      -- (this game's letters, roughly: here the words are measured)
  for _, k in ipairs({ "pay", "paySub", "title", "need" }) do f[k].GetStringWidth, f[k].GetUnboundedStringWidth = widthOf, widthOf end
  local x = job("pay") x.pay, x.paySub, x.title, x.call = "+15g", "51 min", "Lower Blackrock Spire", true D.Ring(x)
  local wide = f.wide - 32
  local function right(s) for i = #s.pts, 1, -1 do if s.pts[i][1] == "TOPRIGHT" then return s.pts[i][4] end end end
  ok(f.pay.text == "+15g" and f.paySub.text == "51 min" and f.need:GetStringWidth() + 8 + f.pay:GetStringWidth() <= wide and right(f.need) == -16 - 8 - f.pay:GetStringWidth(), "the fare and the words side by side", right(f.need))
  ok(f.title.wrap == true and f.title.size == 13 and right(f.title) <= -(12 + 2 * R.BTN + 8), "a long name: two lines, never under the buttons", right(f.title))
  ok(f.yes.w == R.BTN and f.yes.h == R.BTN and f.no.w == R.BTN and f.yes.a.text == "" and f.yes.lines[1].shown and f.no.lines[1].shown, "a person calling: two round telephones, no words")
  pass(1) click(f.yes) ok(f.pay.text == "" and f.paySub.text == "" and right(f.need) == -16, "taken: only the answer") pass(R.SAID + 0.1)
  D.Ring(job("nopay")) ok(f.pay.text == "" and right(f.need) == -16 and f.title.size == 18 and f.title.wrap == false, "no fare: the words have the whole line", f.title.size) pass(1) click(f.no)
  for _, k in ipairs({ "pay", "paySub", "title", "need" }) do f[k].GetStringWidth, f[k].GetUnboundedStringWidth = nil, nil end
  -- a line of them
  D.Ring(job("d")) ok(D.Ring(job("e")) == "waits" and select(2, D.Ring(job("e"))) == "twice" and D.Ring(job("g")) == "waits" and D.Ring(job("h")) == "waits" and select(2, D.Ring(job("i"))) == "full", "one at a time, three wait")
  pass(1) click(f.no) ok(up() and D.ring.id == "e", "then the next") ok(D.RingDrop("g") == true and D.RingDrop("g") == false and #D.ringLine == 1, "a job that is gone leaves the line")
  how = nil ok(D.RingDrop("e") and D.ring.id == "h" and how == nil, "or the screen, without a word")
  -- the silences
  D.Ring(job("k", { kind = "shop" })) D.Ring(job("l"))
  pass(1) click(f.quiet[1]) ok(D.ring and D.ring.id == "k" and how == "l off", "five minutes of silence for that kind alone: the other kind still rings, those waiting go", how)
  ok(D.RingLeft("jobs") == 300 and not D.RingLeft("shop") and D.RingWords("jobs") == "Silent for 5 min" and select(2, D.Ring(job("m"))) == "quiet", "it says how long", D.RingWords("jobs"))
  GAME.now = GAME.now + 299 ok(D.RingLeft("jobs") == 1, "still") GAME.now = GAME.now + 1 ok(D.RingLeft("jobs") == nil and D.RingWords("jobs") == nil, "over by itself")
  pass(1) click(f.quiet[3]) ok(D.RingLeft("shop") == true and D.RingWords("shop") == "Silent until you turn it on", "until I say") GAME.now = GAME.now + 1e6 ok(D.RingLeft("shop") == true, "it stays")
  D.RingQuiet("shop", nil) ok(not D.RingLeft("shop") and D.Ring(job("n", { kind = "shop" })) == true, "turned on again: it rings")
  D.Ring(job("o")) D.RingQuiet(nil, 60) ok(not up() and #D.ringLine == 0 and D.RingLeft("jobs") == 3600 and D.RingLeft("shop") == 3600, "an hour for all of them", D.RingLeft("jobs"))
  D.RingQuiet("jobs", 5) ok(D.RingLeft("jobs") == 3600, "the longer of two silences") D.RingQuiet("jobs", nil) D.RingQuiet(nil, nil)
  GAME.now = GAME.now - 1e6 D.RingQuiet("jobs", 60) GAME.now = GAME.now - 2e5 ok(D.RingLeft("jobs") == nil, "a clock that jumped back never silences for days") GAME.now = GAME.now + 2e5
  D.RingQuiet("jobs", nil)
  -- a fight
  D.Ring(job("p")) D.Ring(job("q")) GAME.fight = true D.Fight(true) ok(not up() and #D.ringLine == 0 and how == "q fight", "a fight: away with them", how)
  ok(select(2, D.Ring(job("r"))) == "fight" and not up(), "and none comes in one") GAME.fight = false D.Fight(false) ok(not up(), "nor back after it")
  -- where it stands
  D.SetTheme("glass") D.Show() D.Ring(job("s")) local p = D.pillAt
  ok(p and f.w == p.w and f.h == p.h and f.pts[1][1] == "TOP" and f.pts[1][2] == D.frame and f.pts[1][4] == p.x and f.pts[1][5] == -p.y and f.alpha == 1, "the phone is open: exactly over its pill", f.pts[1][4])
  pass(1) ok(up() and f.w == f.wide and f.w <= D.W, "never wider than the phone", f.w)
  f.scripts.OnDragStart(f) ok(not f.isMoving, "there it cannot be dragged")
  D.Fold() ok(up() and f.pts[1][2] == D.foot and f.pts[1][3] == "BOTTOM" and f.w == R.MOST_W, "folded while it rings: under the header") D.Show() ok(f.pts[1][2] == D.frame and f.w == f.wide and f.wide < R.MOST_W, "opened: back") click(f.no) pass(1)
  ok(not f.shown, "into the pill")
  D.Close() D.Ring(job("s2")) pass(1) f.GetCenter = function() return 700 end f.GetTop = function() return 800 end UIParent.GetCenter = function() return 500 end UIParent.GetTop = function() return 900 end
  f.scripts.OnDragStart(f) ok(f.isMoving) f.scripts.OnDragStop(f) ok(not f.isMoving and near(D.Store().ring.spot[1], 700 - 500 / f.scale) and near(D.Store().ring.spot[2], 800 - 900 / f.scale), "shut, it can be dragged: it keeps its top middle", D.Store().ring.spot[1]) click(f.no) pass(1)
  D.Ring(job("t")) pass(1) ok(f.pts[1][1] == "TOP" and near(f.pts[1][4], 700 - 500 / f.scale) and near(f.pts[1][5], 800 - 900 / f.scale), "and comes back there") click(f.no) D.Store().ring.spot = nil UIParent.GetCenter, UIParent.GetTop = nil, nil pass(1)
  D.SetTheme("dark") D.Show() D.Ring(job("t2")) ok(D.pillAt == nil and f.w == R.PILL_W and f.pts[1][2] == D.frame and f.pts[1][4] == D.W / 2, "a look with no pill: out of the middle of its top") pass(1) click(f.no) D.Close() pass(1)
  -- a guest's mistake
  local n0 = #said D.Ring(job("u", { yes = { fn = function() error("oops") end } })) pass(1) click(f.yes) ok(#said == n0 + 1 and f.need.text == "Done", "a guest's error is reported, the card goes on") pass(3) ok(not up())
  D.Store().ring.mute = true rang = 0 D.Ring(job("v")) pass(5) ok(rang == 0 and up(), "sound off: the card alone") click(f.no) D.Store().ring.mute = nil
  D.Ring(job("w", { secs = 500 })) ok(D.ring.secs == 59) pass(1) click(f.no) D.Ring(job("x", { secs = "a" })) ok(D.ring.secs == R.SECS, "seconds that make sense") pass(1) click(f.no)
  -- what it costs
  local Cost = dofile("../_bisdev/dev/cost.lua")
  if Cost and Cost.Count then
    D.Ring(job("y")) pass(5)
    local before = calls for _ = 1, 60 do t = t + 1 / 60 f.scripts.OnUpdate(f, 1 / 60) end
    ok(calls - before <= 2, "a second of it: the words set once or twice", calls - before)
    local nc = Cost.Count(function() for _ = 1, 60 do t = t + 1 / 60 f.scripts.OnUpdate(f, 1 / 60) end end)
    ok(nc <= 200, "BUDGET: a second of the ringing card", nc) click(f.no)
  end
  _G.GetTime, _G.PlaySound = keepT, keepP
end

-- SHIFT-CLICK A LINK (23 Dec 2026; Arn: "i cant shift click to link stuff in messages app")
do
  local keepT, keepC = _G.GetTime, _G.C_Timer
  local t, later = 9000, {}
  _G.GetTime = function() return t end
  _G.C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
  local function next_() local l = later later = {} for _, fn in ipairs(l) do fn() end t = t + 1 end
  local put, most, low = "", 200, true
  D.Register{ owner = "BiSLink", key = "w", name = "Writer", order = 1, page = { rows = function() return {} end,
    find = function() return { low = low, max = most, hint = "write", get = function() return put end, set = function(v) put = v end } end } }
  D.Hide() D.lines, D.linkDoor = {}, nil D.frame.find = nil
  local took
  _G.ChatFrameUtil = { InsertLink = function(l) return took and true or false end }
  _G.ChatEdit_InsertLink = _G.ChatFrameUtil.InsertLink
  D.Show() D.Open("BiSLink:w") D.Paint()
  local e = D.frame.find
  local focus = false
  e.HasFocus = function() return focus end e.SetFocus = function() focus = true end e.IsVisible = function() return true end
  e.Insert = function(self, x) self.text = (self.text or "") .. x self.scripts.OnTextChanged(self, false) end    -- (the client: not "typed")
  local LINK = "|cff0070dd|Hitem:18332::::::::60|h[Libram of Rapidity]|h|r"
  ok(#D.lines == 1 and D.linkDoor, "the line is known")
  ChatFrameUtil.InsertLink(LINK) ok(put == "" and #later == 0, "no cursor in it: the click is none of ours")
  focus = true
  ok(ChatFrameUtil.InsertLink(LINK) == false and put == LINK and e.text == LINK, "the cursor in it: the whole link, and the page knows", put)
  ChatEdit_InsertLink(LINK) ok(put == LINK, "one click by both doors: once", put) next_() most = 60 D.Paint()
  ChatEdit_InsertLink("|Hspell:1|h[X]|h") ok(put == LINK, "it does not fit: left out, never half a link", put) next_()
  most = 200 D.Paint() ChatEdit_InsertLink("|Hspell:1|h[X]|h") ok(put == LINK .. "|Hspell:1|h[X]|h", "the old door (other addons) works too, behind what is there", put) next_()
  -- a stack: the split window of the same click is shut, the cursor comes back; one that stood there stays
  local function win(is) local w = { is = is } function w:IsShown() return self.is end function w:Hide() self.is = false end return w end
  _G.StackSplitFrame, _G.EUI_BagsStackSplitFrame = win(false), win(false)
  e.text, put = "", "" ChatFrameUtil.InsertLink("[a]") EUI_BagsStackSplitFrame.is, focus = true, false next_()
  ok(not EUI_BagsStackSplitFrame.is and focus, "the split window is shut, the cursor is back")
  StackSplitFrame.is = true ChatFrameUtil.InsertLink("[b]") focus = false next_() ok(StackSplitFrame.is and not focus, "one that was open before is not ours to shut") StackSplitFrame.is = false
  focus = true ChatFrameUtil.InsertLink("[c]") focus = false next_() ok(not focus, "no split window: the cursor is where you put it")
  -- a search line: the name
  low = nil D.Paint() e = D.frame.find focus = true ChatFrameUtil.InsertLink(LINK) ok(put == "Libram of Rapidity" and e.text == put, "a search line takes the name", put) next_()
  ChatFrameUtil.InsertLink("Healing Wave") ok(put == "Healing Wave", "words without a link as they are", put) next_()
  local keepS = _G.issecretvalue _G.issecretvalue = function(v) return v == LINK end ok(pcall(ChatFrameUtil.InsertLink, LINK) and put == "Healing Wave", "secret: nothing, no error") _G.issecretvalue = keepS
  ChatFrameUtil.InsertLink(nil) ok(put == "Healing Wave", "nothing: nothing")
  D.defs["BiSLink:w"] = nil D.Hide()
  _G.GetTime, _G.C_Timer, _G.StackSplitFrame, _G.EUI_BagsStackSplitFrame, _G.ChatFrameUtil, _G.ChatEdit_InsertLink = keepT, keepC, nil, nil, nil, nil
end

print("== notifications: the quiet rules, one card for many, the list, the light (DeckNotify.lua)")
do
  assert(loadfile("DeckNotify.lua"))()
  local N, R = D.NOTE, D.RING
  local keepT, keepC, keepM = _G.GetTime, _G.C_Timer, D.Moments
  local t, later, now, afk, typing = 90000, {}, {}, false, nil
  _G.GetTime = function() return t end
  _G.C_Timer = { After = function(s, fn) later[#later + 1] = { t + s, fn } end }
  _G.UnitIsAFK = function() return afk end _G.GetCurrentKeyBoardFocus = function() return typing end
  D.Moments = function() return now end
  local function pass(s)
    local till = t + s
    while t < till - 1e-6 do
      t = t + 0.1 GAME.now = GAME.now + 0.1
      for i = #later, 1, -1 do local x = later[i] if x and x[1] <= t then table.remove(later, i) x[2]() end end
      local f = D.ringFrame if f and f.shown then f.scripts.OnUpdate(f, 0.1) end
    end
  end
  local function event(e) D.noteEvents.scripts.OnEvent(D.noteEvents, e) end
  local function up() return D.ring and D.ring.title end
  local function till(most) for _ = 1, most * 10 do if up() then return true end pass(0.1) end end
  local function clean() later, D.noteWait = {}, {} D.RingClear() pass(1) D.notes, D.noteWait, D.noteShown, D.noteHeld = {}, {}, {}, {} D.Mine().past, D.Mine().seen, D.Store().notify = {}, {}, nil now, afk, typing = {}, false, nil later = {} end
  D.SetTheme("glass") D.page = "home" D.Show() clean()
  D.Kind{ key = "a", name = "Alpha", dungeon = true } D.Kind{ key = "b", name = "Beta" } D.Kind{ key = "c", name = "Gamma", town = true } D.Kind{ key = "r", name = "Rings", level = "ring" } D.Kind{ key = "l", name = "Low", level = "list", low = true }
  local went = 0
  local function note(k, x) local n = { kind = k, title = k:upper(), line = "words", yes = { word = "GO", fn = function() went = went + 1 end } } for i, v in pairs(x or {}) do n[i] = v end return D.Notify(n) end
  ok(select(2, D.Notify{ title = "x", kind = "zz" }) == "kind" and select(2, D.Notify{ kind = "a" }) == "words" and not D.Kind({ key = "x" }), "a kind and a title")

  -- one thing
  ok(note("a") == "card" and D.NotifyCount() == 1 and D.light and D.light.shown and D.light.a.text == "1", "it is in the list, the pill lights up", D.light and D.light.a.text)
  ok(D.light.w == D.pillAt.w and D.light.pts[1][4] == D.pillAt.x and D.light.pts[1][5] == -D.pillAt.y, "the light is the pill")
  pass(0.5) ok(up() == "A" and D.ring.small and not D.light.shown, "a moment later its card, the light steps aside") pass(R.SMALL + 1) ok(not up() and D.light.shown, "it goes after its seconds, the light is back")
  ok(note("a") == "list" and D.NotifyCount() == 1, "the same thing again: its words, no second card") D.NotifyDone("a") ok(D.NotifyCount() == 0 and D.Mine().past[1].title == "A" and not D.light.shown, "over: down to EARLIER, the light is out")
  pass(N.GAP) ok(note("a") == "list", "back within the half hour: only the list") ok(#D.Mine().past == 0, "in NOW, so not in EARLIER") D.NotifyDone("a", "drop") ok(#D.Mine().past == 0, "dropped without a trace") pass(N.AGAIN) ok(note("a") == "card", "later: a card again") clean()
  note("a", { again = true }) pass(0.5) D.RingClear() D.NotifyDone("a", "drop") pass(N.GAP) ok(note("a", { again = true }) == "card", "somebody who writes again: no half hour") clean()
  note("a") pass(1) D.RingRow(1) ok(went == 1, "GO") clean() note("a") pass(1) D.RingRow(2) ok(went == 1 and D.NotifyCount() == 1, "LATER: still in the list") clean()

  -- held back
  for _, h in ipairs({ { "raid", function(v) now.raid = v or nil end }, { "battleground", function(v) now.pvp = v or nil end }, { "dead", function(v) now.dead = v or nil end }, { "away", function(v) afk = v end }, { "fight", function(v) D.fight = v end } }) do
    h[2](true) ok(note("a") == "held", h[1] .. ": held") pass(30) ok(not up() and D.NotifyCount() == 1, h[1] .. ": no card, but in the list") note("b") pass(30) h[2](false) event("PLAYER_REGEN_ENABLED") pass(N.TOWN - 1) ok(not up(), "not at once")
    pass(1.5) ok(up() == "2 things waited for you" and D.ring.need:find("A", 1, true), "after the " .. h[1] .. ": one card for all of it", up()) clean()
  end
  typing = {} note("a") pass(5) ok(not up(), "typing: it waits") typing = nil pass(N.RETRY) ok(up() == "A", "and comes by itself") clean()
  now.dungeon = true note("b") pass(5) ok(not up(), "a dungeon: not this kind") note("a") pass(1) ok(up() == "A", "but full bags, yes", up()) pass(20) now.dungeon = nil event("ZONE_CHANGED_NEW_AREA") till(N.GAP + 5) ok(up() == "B", "out of it: the rest", up()) clean()
  note("c") pass(20) ok(not up() and D.NotifyCount() == 1, "a town thing waits for town") now.town = true event("PLAYER_UPDATE_RESTING") pass(6) ok(up() == "C", "there it is") clean()
  now.town = true note("a") note("b") note("c") pass(6) ok(up() == "3 things to do here" and D.ring.number == nil and #D.ring.row == 2, "three in town: one card", up()) pass(1) D.RingRow(1) ok(D.listOpen and D.ringFrame.list.shown, "SEE THEM: the list") D.List(false) clean()

  -- caps
  for i = 1, N.CAP + 2 do note("a", { id = "n" .. i }) pass(1) if up() then D.RingRow(2) end pass(N.GAP + 1) end ok(#D.noteShown == N.CAP, "so many an hour, no more", #D.noteShown) ok(till(N.HOUR) and up() == "2 things for you", "then the rest, as one", up()) clean()
  note("a") pass(1) note("b") pass(R.SMALL + 3) ok(not up(), "one right after the other: a minute apart") till(N.GAP) ok(up() == "B", "a minute later", up()) clean()

  -- it learns
  for i = 1, N.MISS do ok(D.NotifyLevel("a") == "card") note("a", { id = "m" .. i }) pass(N.GAP + 5) end ok(D.NotifyLevel("a") == "list", "ignored three times: the list only") pass(N.GAP)
  local down for _, x in ipairs(D.NotifyList()) do if x.id == "down:a" then down = x end end ok(down and down.yes.word == "UNDO", "it says so") down.yes.fn() ok(D.NotifyLevel("a") == "card" and D.NotifyCount() == N.MISS, "UNDO: as before", D.NotifyCount()) clean()
  for i = 1, N.MISS - 1 do note("a", { id = "m" .. i }) pass(N.GAP + 5) end note("a", { id = "y" }) pass(1) D.RingRow(1) pass(N.GAP) note("a", { id = "z" }) pass(N.GAP + 5) ok(D.NotifyLevel("a") == "card", "a press in between: it starts again") clean()

  -- levels, silence
  D.SetNotifyLevel("a", "list") ok(note("a") == "list" and not D.NotifyPicked("b") and D.NotifyPicked("a"), "list only") pass(5) ok(not up()) D.SetNotifyLevel("a", "off") ok(D.NotifyCount() == 0 and select(2, note("a")) == "off", "off: nowhere") clean()
  D.RingQuiet(nil, 5) note("a") pass(3) ok(not up() and D.NotifyCount() == 1, "quiet: the list has it") D.RingQuiet(nil, nil) pass(5) ok(not up(), "and it does not come after all") clean()
  local rows = D.NotifyRows() local by = {} for _, r in ipairs(rows) do by[r.text] = r end
  ok(#rows == 8 and table.concat(by.Alpha.seg.values, " ") == "Card List Off" and by.Alpha.seg.at == 1 and table.concat(by.Rings.seg.values, " ") == "Ring List Off" and table.concat(by.Low.seg.values, " ") == "List Off", "Settings: each kind, its choices", #rows)
  by.Sound.act.fn() ok(D.Store().ring.mute and D.NotifyRows()[2].sw == false, "Sound: off for a card, a job and a call") D.NotifyRows()[2].act.fn() ok(not D.Store().ring.mute and D.NotifyRows()[2].sw == true, "and on")
  by["Show me one"].act.fn() pass(0.5) ok(up() == "This is a note", "TEST: a pretend one") pass(1) D.RingRow(1) ok(D.NotifyCount() == 0) clean()
  by.Alpha.seg.pick(3) ok(D.NotifyLevel("a") == "off") by["Quiet for"].seg.pick(4) ok(D.RingLeft() == true and D.NotifyRows()[1].seg.at == 4, "until I say") by["Quiet for"].seg.pick(1) ok(not D.RingLeft()) clean()
  local tiles = 0 for _, x in ipairs(D.SettingTiles and D.SettingTiles() or {}) do if x.key == "notify" then tiles = tiles + 1 end end

  ok(note("a", { quiet = true }) == "list") pass(3) ok(not up(), "quiet this once: only the list") clean()
  -- "until I say" of one kind IS its line in Settings > Notifications, both ways round
  D.RingQuiet("a", true) ok(D.NotifyLevel("a") == "list" and D.RingLeft("a") == true and D.RingWords("a") == "Silent until you turn it on" and D.Store().ring.quiet.a == nil, "off by the bell: the line says List") D.RingQuiet("a", nil) ok(D.NotifyLevel("a") == "card" and not D.NotifyPicked("a") and not D.RingLeft("a"), "on by the bell")
  D.SetNotifyLevel("a", "off") ok(D.RingLeft("a") == true, "off by the line: the bell says so") D.RingQuiet("a", 5) ok(D.NotifyLevel("a") == "card" and D.RingLeft("a") == 300, "five minutes instead") D.RingQuiet("a", nil)
  D.Store().ring.quiet.a = true D.SetNotifyLevel("a", "card") ok(not D.RingLeft("a"), "an old silence goes with the line") D.SetNotifyLevel("a", nil)
  D.RingQuiet("a", 5) note("a") note("b") pass(3) ok(up() == "B", "one kind silenced: the other comes alone", up()) D.RingQuiet("a", nil) clean()
  note("a") pass(1) ok(D.ringFrame.r == math.min(R.CORNER, math.floor(D.ringFrame.h / 2))) D.NotifyDone("a") ok(not up(), "it is over while its card is up: the card goes") pass(0.15) ok(D.ringFrame.r <= D.ringFrame.h / 2, "round to the last") clean()
  note("a") pass(1) D.ringFrame.IsMouseOver = function() return true end pass(20) ok(up() == "A", "the mouse on a card: it stays while you read") D.ringFrame.IsMouseOver = function() return false end pass(R.SMALL + 1) ok(not up()) clean()

  -- its time is over, it is not so any more
  local so = true note("a", { alive = function() return so end }) note("b", { ends = GAME.now + 10 }) pass(12) D.NotifyList() ok(D.NotifyCount() == 1, "its time is over") so = false D.NotifyList() ok(D.NotifyCount() == 0 and #D.Mine().past == 2, "not so any more", #D.Mine().past) clean()
  for i = 1, N.KEEP + 20 do note("a", { past = true, title = "p" .. i }) end ok(#D.Mine().past == N.KEEP and D.NotifyCount() == 0, "EARLIER keeps so many", #D.Mine().past) GAME.now = GAME.now + N.DAY + 5 note("a", { past = true, title = "new" }) ok(#D.Mine().past == 1, "and a day") clean()

  -- THE LIST
  for i = 1, 14 do note("l", { id = "x" .. i, title = "Thing " .. i }) end D.Paint() ok(D.light.a.text == "14") D.light.scripts.OnClick(D.light) local f = D.ringFrame local l = f.list
  ok(D.listOpen and f.w == D.pillAt.w and not D.light.shown, "press the light: the list grows out of the pill", f.w) pass(1) ok(f.h == f.tall and f.h <= D.H and f.h > 200, "down to the foot at most", f.h)
  ok(l.rows[1].title.text == "NOW" and l.rows[2].title.text == "Thing 14" and l.rows[2].yes.shown and l.rows[2].yes.a.text == "GO" and l.name.text:find("more", 1, true), "the newest first", l.name.text)
  for _ = 1, 40 do f.scripts.OnMouseWheel(f, -1) end local lastw for _, w in ipairs(l.rows) do if w.shown and w.note then lastw = w end end ok(lastw.title.text == "Thing 1" and not l.name.text:find("more", 1, true), "the wheel: down to the last, no further", lastw.title.text)
  local high = 0 for _, w in ipairs(l.rows) do if w.shown then high = math.max(high, -w.pts[1][5] + w.h) end end ok(high <= f.tall - D.LIST.FOOT + 0.01, "no line runs into the silences", high)
  for _ = 1, 40 do f.scripts.OnMouseWheel(f, 1) end l.rows[2].x.scripts.OnClick(l.rows[2].x) ok(D.NotifyCount() == 13 and D.Mine().past[1].title == "Thing 14" and l.rows[2].title.text == "Thing 13", "x: down to EARLIER")
  went = 0 l.rows[2].yes.scripts.OnClick(l.rows[2].yes) ok(went == 1 and not D.listOpen and f.leaving, "its button: done, the list goes up") pass(1) ok(not f.shown)
  D.List(true) pass(1) l.quiet[1].scripts.OnClick(l.quiet[1]) ok(D.RingLeft() == 300 and l.quiet[3].a.text == "RING AGAIN" and not l.quiet[1].shown, "quiet from the list") l.quiet[3].scripts.OnClick(l.quiet[3]) ok(not D.RingLeft() and l.quiet[1].shown, "and back")
  D.Paint() do local g for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == "size" then g = w end end ok(g and not (g.fill and g.fill.shown), "the corner you size it by steps aside") end
  ok(l.clear.shown and l.clear.level > l.up.level and l.name.pts[1][1] == "TOPLEFT", "CLEAR ALL stands beside the name, over the strip that shuts it", l.clear.level)
  do -- (Arn, 24 Dec: "need a clear all")
    local was, id = D.NotifyCount(), D.notes[1].id
    GAME.fight = true l.clear.scripts.OnClick(l.clear) ok(D.NotifyCount() == 0, "in a fight too") GAME.fight = false
    l.clear.scripts.OnClick(l.clear) ok(was > 5 and D.NotifyCount() == 0 and #D.Mine().past == 0 and not D.listOpen, "CLEAR ALL: every one of them, and the list goes up", was .. " " .. D.NotifyCount() .. " " .. #D.Mine().past)
    -- ONE PRESS AND IT IS OVER (Arn, 24 Dec, on PUT IT ON: "i put it on and the notification still does not go away")
    do
      local did, works = 0, true
      local function once(id) return D.Notify{ kind = "phone", id = id, title = "New wallpaper", line = id, once = true, quiet = true, yes = { word = "PUT IT ON", fn = function() did = did + 1 if not works then return false end end } } end
      local function n(id) for _, x in ipairs((D.NotifyList())) do if x.id == id then return x end end end
      once("w1") once("w1") D.ListDo(n("w1"), "yes") ok(did == 1 and not n("w1") and D.NotifyCount() == 0 and (not D.light or not D.light.shown), "pressed: it did it once, the note and the red light are gone", did)
      works = false once("w2") D.ListDo(n("w2"), "yes") ok(n("w2"), "it did not work: the note stays") D.NotifyDone("w2", "drop")
      D.Notify{ kind = "phone", id = "w3", title = "Repair", quiet = true, yes = { word = "GO", fn = function() end } } D.ListDo(n("w3"), "yes") ok(n("w3"), "one that is still so stays until its app says it is over") D.NotifyDone("w3", "drop")
      local function town(line) return D.Notify{ kind = "phone", id = "w4", title = "In town", line = line, seen = true, quiet = true, open = function() did = did + 1 end, yes = { word = "SHOW ME", fn = function() did = did + 1 end } } end
      did = 0 town("two") D.ListDo(n("w4"), "yes") ok(did == 1 and not n("w4") and town("two") == "away", "one that only shows: seen, and the next look does not bring it back") town("three") ok(n("w4"), "something new does")
      D.ListDo(n("w4"), "open") ok(did == 2 and not n("w4"), "a press on its line is seen too") D.NotifyDone("w4", "drop") D.Mine().past = {}
    end
    ok(D.Mine().away[id] ~= nil, "put away: the same one does not come back at the next look") pass(1)
    do -- HIS LIST, 25 Dec: the whole sheet of class signs in one little circle
      local SHEET, real = "Interface\\TargetingFrame\\UI-Classes-Circles", rawget(_G, "SetPortraitTextureFromCreatureDisplayID")
      D.Mine().past = {}
      _G.SetPortraitTextureFromCreatureDisplayID = nil
      local cut = { 0.25, 0.5, 0.25, 0.5 }
      note("a", { id = "w9", title = "Somebody", pic = SHEET, coords = cut, face = { unit = "party1", display = 5705 }, past = true })
      note("a", { id = "w10", title = "A friend", pic = SHEET, coords = cut, face = { display = 5706, once = true }, past = true })
      local p2, p1 = D.Mine().past[1], D.Mine().past[2]
      ok(p1.coords[1] == 0.25 and p1.coords[4] == 0.5 and p1.coords ~= cut and p1.face.display == 5705 and not p1.face.unit and p2.coords and not p2.face, "EARLIER keeps which part of the picture, and whose body unless told not to")
      table.insert(D.Mine().past, { id = "old", title = "Kept before", line = "x", pic = SHEET, at = GAME.now })
      local at = {}
      D.List(true) pass(1)
      for _, w in ipairs(l.rows) do if w.shown and w.note and w.note.title then at[w.note.title] = w.face end end
      local seen, set = nil, at.Somebody.pic.SetTexCoord
      at.Somebody.pic.SetTexCoord = function(_, a, b, c, d) seen = { a, b, c, d } end
      D.ListPaint()
      ok(at.Somebody.pic.shown and seen and seen[1] == 0.25 and seen[2] == 0.5 and seen[3] == 0.25, "drawn cut to the one sign", seen and seen[1])
      ok(not at["Kept before"].pic.shown and at["Kept before"].letter.text == "K", "one kept before that: its letter, never the sheet", at["Kept before"].letter.text)
      local who
      _G.SetPortraitTextureFromCreatureDisplayID = function(_, id) who = id end
      D.ListPaint() ok(who == 5705, "with a body: their face", who)
      at.Somebody.pic.SetTexCoord, _G.SetPortraitTextureFromCreatureDisplayID = set, real
      D.List(false) pass(1)
    end
    D.Mine().past = { { id = "o", title = "Old one", line = "x", at = 1 } } D.List(true) pass(1)
    ok(l.clear.shown and l.rows[1].title.text == "EARLIER" and l.rows[2].age.text ~= "", "what was") l.clear.scripts.OnClick(l.clear) pass(1) ok(#D.Mine().past == 0, "that too")
    D.List(true) pass(1) ok(l.empty.text == "Nothing waits for you" and not l.clear.shown and l.name.pts[1][1] == "TOP", "nothing: no button")
  end
  D.Ring{ id = "j", kind = "r", title = "Job", yes = { word = "ACCEPT", fn = function() end } } ok(not D.listOpen and up() == "Job" and not l.shown and f.body.shown, "somebody rings: the list makes room") ok(D.List(true) == false, "it does not come over a call") D.RingEnd("no") pass(1)
  D.List(true) pass(1) D.Fight(true) ok(not D.listOpen and not f.shown, "a pull: away at once") ok(D.List(true) and D.listOpen, "pulled down by you in it: there") D.List(false) pass(1) D.Fight(false)
  D.light.SetParent = function(self, p) self.parent = p end
  D.List(true) D.Fold() ok(not D.listOpen and not f.shown, "folded: the list is gone") note("a") ok(D.light.shown and D.light.parent == D.foot, "the light sits on the header") D.light.scripts.OnClick(D.light) ok(D.frame:IsShown() and D.listOpen, "a press: the phone and its list") D.List(false) clean()
  local pill, clockw for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == "pill" then pill = w elseif w.shown and w.kind == "clock" then clockw = w end end
  ok(pill and pill.act and clockw and clockw.act, "the pill and the clock can be pressed") clockw.act() ok(D.listOpen, "the clock: the list, waiting or not") clockw.act() ok(not D.listOpen, "again: up") pass(1)
  pill.act() ok(not D.listOpen and not D.frame.shown and D.foot.shown, "nothing waits: the pill folds the phone, as it always did") D.Show() note("a", { quiet = true }) pill.act() ok(D.listOpen and D.frame.shown, "something waits: it pulls down") l.up.scripts.OnClick(l.up, "LeftButton") ok(not D.listOpen and D.frame.shown) pass(1)
  D.light.scripts.OnClick(D.light, "RightButton") ok(not D.frame.shown and D.foot.shown and not D.listOpen, "right-click on the light: folded") D.Show() D.List(true) l.up.scripts.OnClick(l.up, "RightButton") ok(not D.frame.shown and not D.listOpen, "on the open list too") D.Show() clean()
  note("a") D.Close() ok(not D.light.shown, "the phone shut: no light") clean()

  -- an app in front of you shows its own
  D.Register{ id = "BiSNote:app", owner = "BiSNote", key = "app", name = "Own", icon = "x", page = { rows = function() return { { text = "x" } } end } }
  D.Kind{ key = "o", name = "Own", app = "BiSNote:app" } D.page = "BiSNote:app" D.Show() D.Paint() note("o") pass(3) ok(not up() and D.NotifyCount() == 1, "its app is open: no card") clean()
  D.Ring{ id = "j", kind = "r", app = "BiSNote:app", title = "Job", secs = 10, yes = { word = "ACCEPT", fn = function() return "Told" end } } local o, s = D.RingIn("r") ok(o and s == 10 and not D.RingIn("a") and f.alpha == 0 and f.mouse == false and not f.body.shown, "a ring in its own app: the page has it", s)
  ok(D.RingAnswer(true) == false, "not at once") pass(1) ok(D.RingAnswer(true) and select(3, D.RingIn("r")) == "Told", "taken there") pass(R.SAID + 0.2) ok(not D.RingIn("r") and not f.shown, "and gone")
  D.Ring{ id = "j2", kind = "r", app = "BiSNote:app", title = "Job", secs = 10 } pass(3) D.page = "home" pass(0.6) ok(not D.RingIn("r") and f.shown and f.body.shown and f.alpha == 1 and f.mouse, "you leave the app: out of the pill") pass(8) ok(not D.ring, "its time runs on") pass(1)
  D.Ring{ id = "j3", kind = "r", app = "BiSNote:app", title = "Job", secs = 20 } pass(1) ok(f.body.shown) D.page = "BiSNote:app" pass(0.5) ok(D.RingIn("r") and not f.body.shown and f.alpha == 0, "you open the app: it moves in") D.RingAnswer(false) ok(not f.shown and not D.ring, "DECLINE: away at once") D.page = "home"
  local Cost = dofile("../_bisdev/dev/cost.lua")
  if Cost and Cost.Count then
    clean() note("l") local nc = Cost.Count(function() pass(60) end) ok(nc <= 5, "BUDGET: a minute with something waiting costs nothing", nc)
    D.List(true) pass(1) nc = Cost.Count(function() for _ = 1, 60 do t = t + 1 / 60 D.RingTick(1 / 60) end end) ok(nc <= 130, "BUDGET: a second of the open list", nc) D.List(false) pass(1)
  end
  clean() for _, k in ipairs({ "a", "b", "c", "r", "l", "o" }) do D.kinds[k] = nil end D.defs["BiSNote:app"] = nil
  D.Moments = keepM D.SetTheme("dark") D.Close()
  _G.GetTime, _G.C_Timer, _G.UnitIsAFK, _G.GetCurrentKeyBoardFocus = keepT, keepC, nil, nil
end

-- RIGHT-CLICK PUTS A ROW AWAY, AND WHERE YOU WERE
do
  local keepT, clock = _G.GetTime, 5000
  _G.GetTime = function() return clock end
  local gone, went = {}, 0
  local function def(key) D.Register{ owner = "BiSBack", key = key, name = "Back " .. key, page = { tabs = function() return { "One", "Two" } end, rows = function(tab) return {
    { text = "a" .. tab, tip = "words", gone = function() gone[#gone + 1] = "a" end, act = { word = "GO", peek = true, fn = function() went = went + 1 end } }, { text = "b" }, { text = "c", gone = function() error("broken") end } } end } } end
  def("x") D.fight = nil D.Phone(function() D.Open("BiSBack:x") end) D.Paint()
  local w = find("row", 1) ok(w.hush and w.tip == "words\nRight-click: put it away" and find("row", 3).tip == "Right-click: put it away" and not find("row", 2).hush, "a row that can be put away says so", w.tip)
  ok(find("row", 3).mouse ~= false, "and hears the mouse though it does nothing else")
  local np = D.paints w.scripts.OnClick(w, "RightButton") ok(#gone == 1 and went == 0 and D.paints > np, "right-click: away, not pressed, painted again") w = find("row", 1) w.scripts.OnClick(w, "LeftButton") ok(went == 1 and #gone == 1, "left: its press")
  D.fight = true w.scripts.OnClick(w, "RightButton") ok(#gone == 2, "put away in a fight too") D.fight = nil
  -- the page over a /reload
  local function reload() D.OnEvent("PLAYER_LOGOUT") D.page, D.back = "home", nil local d = D.defs["BiSBack:x"] if d then d.tab = nil end end
  D.defs["BiSBack:x"].tab = 2 D.Show() reload() ok(D.Mine().at.page == "BiSBack:x" and D.Mine().at.tab == 2, "written down per character")
  D.OnEvent("PLAYER_LOGIN") ok(D.page == "BiSBack:x" and find("row", 1).a.text == "a2" and D.back == nil, "a /reload: the same app, the same tab", D.page)
  D.Fold() reload() D.OnEvent("PLAYER_LOGIN") ok(D.Store().folded and not D.frame:IsShown()) clock = clock + 500 D.Show() ok(D.page == "BiSBack:x", "folded over it: there when you open it", D.page)
  D.page = "switches" reload() D.OnEvent("PLAYER_LOGIN") D.Show() ok(D.page == "switches", "the phone's own pages too", D.page)
  D.page = "home" reload() ok(D.Mine().at == nil) D.OnEvent("PLAYER_LOGIN") D.Show() ok(D.page == "home" and D.back == nil, "home: home")
  D.Mine().at = { page = "BiSBack:late" } D.OnEvent("PLAYER_LOGIN") D.Show() ok(D.page == "home", "its addon is not there yet: home") clock = clock + 3 def("late") D.Paint() ok(D.page == "BiSBack:late", "a moment later: there")
  D.page = "home" D.back = { page = "BiSBack:later" } D.Paint() clock = clock + D.BACK + 1 def("later") D.Paint() ok(D.page == "home" and not D.back, "too late: your phone is not taken from you")
  D.back = { page = "BiSBack:never" } D.page = "switches" D.Paint() def("never") D.page = "home" D.Paint() ok(D.page == "home", "you went somewhere by yourself: the same")
  D.back = { page = "BiSBack:latest" } D.Paint() D.Open("BiSBack:x") def("latest") D.page = "home" D.Paint() ok(D.page == "home", "you opened something: that ends it")
  D.Mine().at = "junk" D.OnEvent("PLAYER_LOGIN") ok(D.back == nil, "a broken save: home") D.Mine().at = { page = 5 } D.OnEvent("PLAYER_LOGIN") ok(D.back == nil)
  D.page, D.visit = "BiSBack:x", true D.Leave() ok(D.Mine().at == nil, "only its settings were asked for: not where you were") D.visit = nil
  -- the list: right-click on a line = not now
  D.page = "home" D.Show() D.Kind{ key = "bk", name = "Bk", level = "list" } local opened = 0 D.Notify{ kind = "bk", id = "b1", title = "Thing", open = function() opened = opened + 1 end } D.List(true)
  local l, line = D.ringFrame.list, nil for _, r in ipairs(l.rows) do if r.note and r.note.id == "b1" then line = r end end
  line.scripts.OnClick(line, "RightButton") local still for _, x in ipairs((D.NotifyList())) do still = still or x.id == "b1" end ok(opened == 0 and not still, "right-click: down to EARLIER, not opened") D.List(false)
  -- PUT AWAY STAYS AWAY (Arn's picture: the same line in NOW and in EARLIER - put away, and the next look brought it back)
  do
    local function n(o) o = o or {} o.kind, o.id, o.title = "bk", o.id or "b2", o.title or "2 things" return D.Notify(o) end
    local function now(id) for _, x in ipairs((D.NotifyList())) do if x.id == (id or "b2") then return true end end return false end
    local function was(t) local c = 0 for _, x in ipairs(D.Mine().past) do if x.title == t then c = c + 1 end end return c end
    local function x() for _, v in ipairs((D.NotifyList())) do if v.id == "b2" then D.ListDo(v, "x") end end end
    D.Mine().past, D.Mine().away = {}, nil
    n() x() ok(not now() and was("2 things") == 1, "x: down to EARLIER") ok(n() == "away" and not now() and was("2 things") == 1, "still so at the next look: it stays there")
    ok(n{ title = "3 things" } == "list" and now() and was("2 things") == 0, "something new to say: in NOW, and only there") ok(n{ title = "3 things", line = "a" } == "list") x() ok(n{ title = "3 things", line = "b" } == "list", "a new line is news too")
    D.NotifyDone("b2") ok(n{ title = "3 things", line = "b" } == "list" and was("3 things") == 0, "over by itself, and so again: it comes")
    x() D.NotifyDone("b2", "drop") ok(n{ title = "3 things", line = "b" } == "list", "over while it was away: new again") x() ok(n{ title = "3 things", line = "b", again = true } == "list", "`again`: always")
    D.NotifyDone("b2", "drop") n{ look = { "a", "b" } } x() ok(n{ title = "1 thing", look = { "b" } } == "away", "one less of them is no news") ok(n{ look = { "b", "c" } } == "list", "one more is")
    x() D.Mine().away.b2.at = D.Mine().away.b2.at - D.NOTE.DAY - 1 D.Mine().away.old = 5 ok(n{ look = { "b" } } == "list" and next(D.Mine().away) == nil, "not for ever, and nothing piles up")
    x() n{ title = "4 things" } ok(n{ look = { "b" } } == "list" and D.NotifyList()[1].title == "2 things", "once it came again it is a line like any other")
    for i = 1, 2 do n{ id = "p" .. i, title = "Same words", past = true } end ok(was("Same words") == 1, "the same words once in EARLIER")
    n{ id = "b3", title = "Other" } D.ListDo((D.NotifyList())[1], "x") ok(was("Other") == 1 and now() and not now("b3"), "each for itself") D.NotifyDone("b2", "drop") D.Mine().past, D.Mine().away = {}, {}
  end
  _G.GetTime = keepT D.page = "home"
end

print("== the list glides, gives at its ends and comes back (DeckScroll.lua)")
do
  local G, keepT, now = D.GLIDE, _G.GetTime, 50000
  _G.GetTime = function() return now end
  local asked, casts, rows = 0, false, {}
  for i = 1, 30 do rows[i] = { text = "Row " .. i, sub = "under " .. i, act = { word = "GO", fn = function() end } } end
  rows[4].less, rows[4].more, rows[4].act = { fn = function() end }, { fn = function() end }, nil
  local tab2 = { { text = "one" }, { text = "two" } }
  D.Register{ owner = "BiSGlide", key = "a", name = "Glide", page = { tabs = { "A", "B" }, big = function() return { word = "BIG", fn = function() end } end, rows = function(tab) asked = asked + 1 return tab == 2 and tab2 or rows end } }
  local id = "BiSGlide:a"
  D.fight = nil D.Hide() D.Show() D.Size(260, 462) D.Open(id) D.defs[id].tab = 1 D.Paint()
  local f = D.frame
  local function frame(s) now = now + (s or 1 / 60) f.scripts.OnUpdate(f, s or 1 / 60) end
  local function rest() for _ = 1, 200 do frame() end end
  local function notch(d) f.scripts.OnMouseWheel(f, d) end
  local function all() local t = {} for _, w in ipairs(f.pieces) do if w.shown and w.kind == "row" then t[#t + 1] = w end end table.sort(t, function(a, b) return a.pts[1][5] > b.pts[1][5] end) return t end
  local function txt(i) local t = all() return t[i < 0 and #t + 1 + i or i].a.text end
  local l = D.list
  local c = f.list
  local ds = D.dirty rest() l = D.list
  -- how it stands
  ok(l and l.n == 30 and l.px == 0 and l.max > 800 and c.clips == true and c.shown and c.body.parent == c and c.parent == f, "a window of its own that cuts, a sheet in it", l and l.max)
  ok(all()[1].parent == c.body and find("big").parent == f and find("less").parent == c.body, "rows and their keys on the sheet, the rest on the phone")
  local last = all()[#all()] local at = -last.pts[1][5]
  ok(at < l.y + l.h and at + last.h > l.y + l.h and find("big").pts[1][5] <= -(l.y + l.h), "the last one is cut by the edge: no hole over the button", at + last.h - l.y - l.h)
  ok(math.abs(last.hitB - (at + last.h - l.y - l.h)) < 1e-6 and (last.hitT or 0) == 0 and (all()[1].hitB or 0) == 0 and not (find("big").hitB and find("big").hitB > 0), "what is cut off is not pressed either", last.hitB)
  -- one notch
  D.dirty = nil frame(1) l = D.list
  local asks, paints, y1 = asked, D.paints, all()[1].pts[1][5]
  notch(-1) ok(D.glide and txt(1) == "Row 1" and c.off == 0, "a notch: nothing jumps") frame()
  local o1 = c.off ok(o1 > 1 and o1 < G.notch / 2 and all()[1].pts[1][5] == y1 and D.paints == paints, "a frame later a little way: the sheet moves, nothing is painted", o1)
  frame() ok(D.list.px + c.off > o1 and c.bar.shown and c.bar.alpha == G.bar.shown and c.bar.h >= G.bar.least and c.bar.h < l.h, "on it goes, with the little bar") ok(asked == asks, "no app is asked on the way")
  local most, was = 0, D.paints for _ = 1, 60 do local p0 = D.paints frame() most = math.max(most, D.paints - p0) end
  ok(not D.glide and math.abs(D.list.px - G.notch) < 1 and D.list.px % 1 == 0 and c.off == 0 and D.skip > 0.5 and D.skip < 2, "it stands a notch further, on a whole pixel", D.list.px)
  ok(most == 1 and D.paints - was == 1, "one paint, when it stands", D.paints - was) rest()
  ok(not c.bar.shown and D.barAt == nil, "the bar fades") paints = D.paints local pts = 0 local sp = c.body.SetPoint c.body.SetPoint = function(...) pts = pts + 1 return sp(...) end for _ = 1, 30 do frame() end ok(pts == 0 and D.paints - paints <= 1, "at rest: nothing runs") c.body.SetPoint = nil
  -- quick notches push harder, slow ones are a notch each
  local function spin(n, s) D.skip = 0 D.Paint() for _ = 1, n do notch(-1) for _ = 1, math.max(1, math.floor(s * 60)) do frame() end end rest() return D.list.px end
  local calm, wild = spin(4, 0.5), spin(4, 0.03) ok(math.abs(calm - 4 * G.notch) < 1 and wild > 1.5 * calm, "slow: a notch each; a spin: further", calm .. " " .. wild)
  local kn = G.notch G.notch = 57.3 D.skip = 0 D.Paint() notch(-1) rest() ok(D.list.px == 57, "on a whole pixel, whatever a notch is", D.list.px) G.notch = kn
  -- it never skips a row on the way, however fast
  local gap = false
  local function holes()
    for _ = 1, 120 do
      frame() local t, L = all(), D.list
      local top, bot = -t[1].pts[1][5] - c.off, -t[#t].pts[1][5] + t[#t].h - c.off
      if L.first > 1 and top > L.y + 2.01 or L.last < 30 and bot < L.y + L.h - 2.01 then gap = true end
    end
  end
  D.skip = 20 D.Paint() for _ = 1, 9 do notch(1) now = now + 0.03 end holes() ok(not gap and D.list.px < 200, "no hole on the way up", D.list.px) D.skip = 0 D.Paint()
  for _ = 1, 14 do notch(-1) now = now + 0.03 end
  holes() ok(not gap, "no hole at an edge while it flies") ok(D.list.px > 14 * G.notch, "quick notches push harder", D.list.px) rest()
  -- the ends
  for _ = 1, 30 do notch(-1) now = now + 0.03 end local far = 0 for _ = 1, 150 do frame() far = math.min(far, D.list.max - D.list.px - c.off) end
  ok(far < -10 and far > -40, "past the end: it gives a little", far) ok(not D.glide and D.list.px == math.floor(D.list.max + 0.5) or math.abs(D.list.px - D.list.max) < 1, "and comes back to it", D.list.px - D.list.max)
  ok(txt(-1) == "Row 30" and all()[#all()].hitB == 0, "the last row whole") notch(-1) frame() frame() ok(c.off > 0 and c.bar.shown, "pushed again there: it gives again")
  local slow = c.off for _ = 1, 4 do frame() end rest() ok(c.off == 0 and D.glide == nil, "back again")
  for _ = 1, 60 do notch(1) now = now + 0.03 end far = 0 for _ = 1, 150 do frame() far = math.min(far, c.off + D.list.px) end ok(far < -10 and far > -40 and D.list.px == 0 and D.skip == 0 and txt(1) == "Row 1" and c.off == 0, "the top too", far)
  -- held there: it waits for your hand
  notch(1) for _ = 1, 4 do frame() end local o = c.off for _ = 1, 40 do notch(1) frame() end ok(c.off < o and c.off > -40 and D.glide.to >= -G.far, "pulled on and on: less and less, never off", c.off) rest()
  -- the other way counts at once
  for _ = 1, 5 do notch(-1) now = now + 0.02 end frame() local down = D.glide.raw notch(1) ok(D.glide.to < down, "the other way: at once") rest()
  -- an app puts it somewhere; another tab; another page
  notch(-1) frame() D.skip = 0 frame() ok(not D.glide and D.list.px == 0 and c.off == 0, "an app says the top: the top") notch(-1) frame() D.skip = 0 D.Paint() ok(not D.glide and D.list.px == 0, "painted before the next frame: the same")
  D.skip = 2 D.Paint() ok(txt(1) == "Row 3" and all()[1].hitT == 0 and not all()[1].cut, "a whole number is that many rows, as ever", txt(1)) D.skip = 99 D.Paint() ok(txt(-1) == "Row 30", "too far: the end")
  notch(1) frame() D.defs[id].tab = 2 D.Paint() ok(not D.glide and D.skip == 0 and txt(1) == "one" and D.list.max == 0, "another tab: its top") notch(-1) for _ = 1, 4 do frame() end ok(c.off > 0 and not c.bar.shown, "a short list gives too, without a bar") rest() ok(c.off == 0 and txt(1) == "one")
  D.defs[id].tab = 1 D.Paint() notch(1) D.defs[id].tab = 2 D.Paint() ok(not D.glide, "pulled at the top, then another tab: that one stands")
  D.page = "home" D.Paint() ok(not D.list and not c.shown, "home: no list") D.Scroll(1) ok(not D.glide) D.Open(id) D.defs[id].tab = 1 D.Paint()
  -- fresh words on the way
  notch(-1) frame() asks = asked rows[1].text = "New" D.Paint() ok(asked == asks + 1 and txt(1) == "New" and D.glide and c.off + D.list.px > 1, "something changed on the way: its new words, still gliding") rows[1].text = "Row 1" rest() D.skip = 0
  -- in a fight the wheel turns it too
  D.fight = true notch(-1) ok(D.glide, "in a fight too") rest() D.skip = 0 D.Paint() D.fight = nil
  -- a box round rows goes on past the edge
  for i = 1, 30 do rows[i].card = "k" end D.skip = 3.5 D.Paint() local b = f.cardBoxes[1] ok(b.parent == c.body and -b.pts[1][5] < D.list.y - 15 and -b.pts[1][5] + b.h > D.list.y + D.list.h + 15, "a box of many rows: no round corner in the middle of it")
  D.skip = 3 D.Paint() ok(-b.pts[1][5] < D.list.y - 15, "cut between two rows: the same", -b.pts[1][5] - D.list.y)
  local L2 = D.list D.skip = D.ListSkip(L2, L2.tops[12] + L2.high[12] - L2.h) D.Paint() ok(D.list.last == 12 and -b.pts[1][5] + b.h > D.list.y + D.list.h + 15, "at the foot too", D.list.last)
  D.skip = 0 D.Paint() ok(-b.pts[1][5] >= D.list.y - G.edge, "at the top: its own corners") for i = 1, 30 do rows[i].card = nil end
  -- ONLY WHAT COMES IN IS DRAWN: a row that stands in sight keeps its piece and its words; the ones that left give theirs
  do
    D.skip = 0 D.Paint() local owner, moved, bad, high = {}, 0, nil, #f.pieces
    for _ = 1, 5 do notch(-1) for _ = 1, 9 do
      frame() local L2, t, mine = D.list, all(), {}
      for i, w in ipairs(t) do
        local n = tonumber(w.a.text:match("%d+")) mine[n] = w
        if n ~= L2.first + i - 1 then bad = bad or w.a.text .. " at " .. i end
        if owner[n] and owner[n] ~= w then moved = moved + 1 end
      end
      if #t ~= L2.last - L2.first + 1 then bad = bad or #t .. " rows for " .. L2.first .. "-" .. L2.last end
      owner = mine
    end end
    ok(not bad and moved == 0 and D.list.first > 3, "row after row, each once, each on its own piece while it is in sight", tostring(bad) .. " " .. moved) ok(#f.pieces - high <= 6, "no pile of pieces", #f.pieces - high)
    local L2, drawn, come = D.list, 0, D.list.draw L2.draw = function(o) drawn = drawn + 1 return come(o) end
    local a, z = L2.first, L2.last notch(-1) for _ = 1, 12 do frame() end ok(L2 == D.list and L2.last > z and drawn == L2.last - z, "a row drawn for a row come in, not one more", drawn) rest()
  end
  -- the boxes round rows go along
  do
    for i = 1, 30 do rows[i].card = "k" .. math.floor((i - 1) / 2) end D.skip = 0 D.Paint() local bad = nil
    for _ = 1, 4 do notch(-1) for _ = 1, 9 do
      frame() local L2, n, want = D.list, 0, {} for i = L2.first, L2.last do want[math.floor((i - 1) / 2)] = true end local w = 0 for _ in pairs(want) do w = w + 1 end
      for _, b in ipairs(f.cardBoxes) do if b.shown then n = n + 1 end end if n ~= w then bad = bad or n .. " for " .. w end
    end end
    ok(not bad and D.list.first > 2, "their boxes come and go with them", bad) rest() for i = 1, 30 do rows[i].card = nil end D.skip = 0 D.Paint()
  end
  -- a press on what has slid under the edge is not for it
  do
    local hits, over = 0, false for i = 1, 30 do if rows[i].act then rows[i].act.fn = function() hits = hits + 1 end end end
    D.Paint() c.IsMouseOver = function() return over end local w = all()[1] w.scripts.OnClick(w, "LeftButton") local still = hits
    ok(still == 1, "standing: a row is pressed as ever", still) notch(-1) frame() w = all()[2] w.scripts.OnClick(w, "LeftButton") ok(hits == still, "moving, the mouse outside the list: not") over = true w.scripts.OnClick(w, "LeftButton") ok(hits == still + 1, "on it: yes") over = false
    local big = find("big") ok(D.InSight(big), "the button under the list: always") c.IsMouseOver = nil rest() D.skip = 0 D.Paint()
  end
  -- whole pixels of your screen, all the way
  do
    local kp, off = rawget(_G, "PixelUtil"), nil _G.PixelUtil = { GetPixelToUIUnitFactor = function() return 0.6 end } f.GetEffectiveScale = function() return 0.8 end      -- (a pixel = 0.75)
    notch(-1) for _ = 1, 20 do frame() local x = c.off / 0.75 if math.abs(x - math.floor(x + 0.5)) > 1e-6 then off = x end end ok(not off, "the sheet stands on whole pixels", off) rest() local x = D.list.px / 0.75 ok(D.list.px > 50 and math.abs(x - math.floor(x + 0.5)) < 1e-3, "and stops on one", x)
    _G.PixelUtil, f.GetEffectiveScale = kp, nil D.skip = 0 D.Paint()
  end
  -- softer on the way back than on the way there; the game's tooltip does not hang over a moving list
  do
    local function back(k) local kk = G.back G.back = k notch(1) notch(1) for _ = 1, 8 do frame() end local n = 0 while D.glide and n < 300 do frame() n = n + 1 end G.back = kk return n end
    ok(back(8) > back(15) and back(15) > back(40), "how stiff it comes back is a number") rest()
    local hid, kt = 0, GameTooltip _G.GameTooltip = setmetatable({ Hide = function() hid = hid + 1 end }, { __index = kt }) notch(-1) _G.GameTooltip = kt ok(hid == 1, "the tooltip goes") rest() D.skip = 0 D.Paint()
  end
  -- EVEN (24 Dec 2026): a hand turns a wheel with a notch every 0.10 to 0.14 s, never quite the same: the list may not go four times as fast for it
  do
    local step = 1 / 100
    local function turn(gaps, n)                           -- -> where it ended, its slowest and fastest px a second on the way
      D.skip = 0 D.Paint() rest() local at, due, k, was, lo, hi = 0, 0, 0, D.list.px + c.off, 1e9, 0
      while k < n or at < due - 0.1 do
        if at >= due - 1e-6 then notch(-1) due = due + gaps[k % #gaps + 1] k = k + 1 end
        frame(step) at = at + step local p = D.list.px + c.off if at > 0.5 and at < due - 0.15 then lo, hi = math.min(lo, (p - was) / step), math.max(hi, (p - was) / step) end was = p
      end
      return D.glide.to, lo, hi
    end
    local a, b, d = turn({ 0.10 }, 8), turn({ 0.13 }, 8), turn({ 0.16 }, 8)
    ok(a > b and b > d - 1 and a < 1.6 * b and b < 1.3 * d and math.abs(d - 8 * G.notch) < 1, "a little faster by hand: a little further, no border anywhere", math.floor(a) .. " " .. math.floor(b) .. " " .. math.floor(d))
    local far, lo, hi = turn({ 0.14 }, 12) ok(lo > 0.55 * hi, "one notch runs into the next", math.floor(lo) .. " " .. math.floor(hi)) far, lo, hi = turn({ 0.10, 0.13, 0.11, 0.15, 0.12 }, 14) ok(lo > 0.5 * hi, "an uneven hand too", math.floor(lo) .. " " .. math.floor(hi))
    ok(D.glide.k < 13, "soft while it turns", D.glide.k) for _ = 1, 45 do frame(step) end ok(not D.glide or D.glide.k > 13, "and firm again after", D.glide and D.glide.k) rest()
    D.skip = 0 D.Paint() rest() notch(-1) ok(D.glide.k == G.run and D.glide.mult == 1, "the first notch: at once") for _ = 1, 5 do frame(step) end now = now + G.spin notch(-1) ok(D.glide.mult == 1 and D.glide.stiff == G.run, "a new turn of the hand starts afresh") rest()
    -- notch by notch: nothing is painted between them; one paint when your hand is off it, and not two in that frame
    D.skip = 0 D.Paint() rest() local p0 = D.paints for _ = 1, 5 do notch(-1) for _ = 1, 40 do D.dirty = true frame(step) end end ok(D.glide and D.glide.stood and D.paints == p0, "it stands between two notches: not painted", D.paints - p0)
    local most = 0 for _ = 1, 60 do D.dirty = true local q = D.paints frame(step) most = math.max(most, D.paints - q) end ok(not D.glide and most == 1 and math.abs(D.list.px - 5 * G.notch) < 1, "then once", most .. " " .. D.list.px)
    most = 0 for _ = 1, 12 do notch(-1) for _ = 1, 90 do local q = D.paints frame(step) most = math.max(most, D.paints - q) end frame(1) end ok(most == 1, "and never twice in one frame, whatever the slow beat had waiting", most)
    -- how hard and how soft change little by little
    D.skip = 0 D.Paint() rest() notch(-1) for _ = 1, 5 do frame(step) end notch(-1) ok(D.glide.mult > 1.3 and D.glide.mult < 0.6 * G.most, "the second quick notch is not at once the hardest", D.glide.mult) rest()
    D.skip = 0 D.Paint() rest() notch(-1) for _ = 1, 14 do frame(step) end notch(-1) frame(step) ok(D.glide.k < G.run and D.glide.k > G.run - 2, "nor the spring at once the softest", D.glide.k) rest()
    -- a list in a window of its own: its beat waits
    D.dirty = nil D.WinOut(id) local s = D.winSurfs[id] local tick, wp, n = D.winRoot.scripts.OnUpdate, D.WinsPaint, 0 D.On(s, function() D.skip = 0 D.Paint() end) D.WinsPaint = function(...) n = n + 1 return wp(...) end
    local function wframe() now = now + step tick(D.winRoot, step) end for _ = 1, 105 do wframe() end ok(n == 1, "a window: its beat", n)
    for _ = 1, 20 do s.frame.scripts.OnMouseWheel(s.frame, -1) for _ = 1, 10 do wframe() end end ok(n == 1 and s.glide, "none while its list moves", n) for _ = 1, 300 do wframe() end ok(n >= 2 and not s.glide, "and again after", n)
    D.WinsPaint = wp D.WinClose(id) D.Open(id) D.skip = 0 D.Paint() rest()
  end
  -- STEPS: the one you are on is where it opens; the wheel goes on from there
  do
    local st = {} for i = 1, 24 do st[i] = { phase = "P", text = "Step " .. i, done = i < 10 } end
    D.Register{ owner = "BiSGlide", key = "s", name = "Steps", page = { steps = function() return st end } } D.Open("BiSGlide:s") D.Paint()
    local function first() local t = {} for _, w in ipairs(f.pieces) do if w.shown and w.kind == "step" then t[#t + 1] = w end end table.sort(t, function(a, b) return a.pts[1][5] > b.pts[1][5] end) return t[1] and t[1].a.text, #t end
    local L2 = D.list ok(L2 and L2.base > 0 and L2.px == L2.tops[L2.base + 1], "steps glide too, and open where you are", first()) local px = L2.px notch(-1) for _ = 1, 3 do frame() end ok(D.glide and D.list.px + c.off > px and D.list.px + c.off < px + G.notch, "a notch from there, no jump", D.list.px + c.off - px)
    local mid = D.list.px + c.off D.Paint() ok(D.glide and math.abs(D.list.px + c.off - mid) < 1, "painted afresh on the way: it stands where it was", D.list.px + c.off - mid) ok(math.abs(D.list.px - mid) < 2, "and the rows are the ones in sight there", D.list.px - mid)
    rest() ok(math.abs(D.list.px - px - G.notch) < 1, "a notch further", D.list.px - px) for _ = 1, 40 do notch(1) now = now + 0.03 end rest() ok(D.list.px == 0 and first():find("Step 1"), "up to the first", first()) D.Open(id) D.skip = 0 D.Paint()
  end
  -- a head that sticks out is not seen
  if D.Face then
    for i = 1, 30 do rows[i].face, rows[i].pic = { key = "f" .. i, display = 10 + i }, "Interface\\Icons\\x" end D.skip = 0 D.Paint()
    local heads, whole = 0, 0 for _ in pairs(D.list.heads or {}) do heads = heads + 1 end for _, w in ipairs(all()) do whole = whole + ((w.hitB or 0) == 0 and 1 or 0) end local v = D.list.heads and D.list.heads[1]
    ok(v and v.parent == c.body and v.alpha == 1 and heads == whole and D.list.last < 30, "heads on the sheet; the row that is cut has its picture", heads .. " of " .. #all() .. " " .. tostring(v and v.alpha) .. tostring(v and v.parent == c.body))
    D.skip = 5.5 D.Paint() heads, whole = 0, 0 for _ in pairs(D.list.heads) do heads = heads + 1 end for _, w in ipairs(all()) do whole = whole + ((w.hitB or 0) + (w.hitT or 0) == 0 and 1 or 0) end ok(heads == whole and whole < #all() and all()[1].pic.shown, "half a row: its picture, no head", heads .. " " .. #all())
    for i = 1, 30 do if i % 3 == 0 then rows[i].sub = nil end end D.skip = 1.5 D.Paint()      -- (rows of one height keep in step with the window: some air between some)
    local wrong, over, under = 0, 0, 0                     -- (on the way, up and down: a head that sticks out at the top / under the foot)
    for _, d in ipairs({ -1, 1 }) do
      for _ = 1, 6 do
        notch(d)
        for _ = 1, 9 do
          frame() local L2 = D.list
          for i, h in pairs(L2.heads or {}) do if h.shown then
            local y, s = L2.y + L2.tops[i] - L2.px - c.off, math.max(0, (L2.high[i] - D.FACE.hole) / 2)      -- (s: the head stands in the middle of its row)
            local up, dn = L2.y - G.edge - (y + s), y + L2.high[i] - s - (L2.y + L2.h + G.edge)
            over, under = over + (up > 0 and 1 or 0), under + (dn > 0 and 1 or 0)
            if math.abs(h.alpha - math.max(0, 1 - math.max(up, dn, 0) / G.fade)) > 1e-6 then wrong = wrong + 1 end
          end end
        end
      end
    end
    ok(wrong == 0 and over > 0 and under > 0, "a head fades as it goes over an edge, the others stand", wrong .. " " .. over .. " " .. under) rest()
    for i = 1, 30 do rows[i].face, rows[i].pic = nil, nil end D.skip = 0 D.Paint()
  end
  -- (the button over a row that is cut covers only what is in sight; none while the list moves)
  do
    local w = { sec = { spell = "Fire" }, up = 5, down = 7, IsShown = function() return true end, GetEffectiveScale = function() return 1 end, GetLeft = function() return 100 end, GetTop = function() return 500 end, GetWidth = function() return 200 end, GetHeight = function() return 40 end, GetFrameLevel = function() return 3 end }
    local g2, kr, kl, kv = { pieces = { w }, IsShown = function() return true end }, rawget(_G, "RegisterStateDriver"), T.DECK_LOGIN, D.overNo
    _G.RegisterStateDriver, T.DECK_LOGIN, D.overNo = function() end, true, nil
    D.OverlayClear(D.surf) local n1 = D.OverlayPaint(D.surf, g2) local bb = D.overOf[D.surf] and D.overOf[D.surf][1]
    ok(n1 == 1 and bb and bb.pts[1][5] == 495 and bb.h == 28, "the casting button over a row cut by the edge: only what is in sight", bb and bb.h)
    notch(-1) ok(D.OverlayPaint(D.surf, g2) == 0 and not D.overOf[D.surf], "none while it moves") ok(D.OverlayPaint("card", g2) == 1, "a card on your screen keeps its own") D.OverlayClear("card") rest() D.skip = 0
    _G.RegisterStateDriver, T.DECK_LOGIN, D.overNo = kr, kl, kv
  end
  -- what casts: away while it moves, laid again over what is in sight
  do
    local oc, op = D.OverlayClear, D.OverlayPaint local cleared, held = 0, nil
    D.OverlayClear = function(o) cleared = cleared + (o == D.surf and 1 or 0) end D.OverlayPaint = function() held = D.glide ~= nil end
    notch(-1) ok(cleared == 1, "what casts goes away at the first push") notch(-1) ok(cleared == 1, "(once)") rest() ok(held == false, "and is laid again when it stands") D.OverlayClear, D.OverlayPaint = oc, op D.skip = 0 D.Paint()
  end
  -- a client that cannot cut: rows jump, as they did
  f.list, D.listNo = nil, true D.Paint() ok(not D.list and all()[1].parent == f and all()[1].pts[1][2] == f, "no cutting: on the phone itself") D.Scroll(1) ok(D.skip == 1 and not D.glide, "a row at a time") f.list, D.listNo = c, nil D.skip = 0 D.Paint() ok(D.list and all()[1].parent == c.body)
  D.defs[id], D.sorted = nil, nil D.page = "home" D.Paint() _G.GetTime = keepT
end

-- THE WALLPAPER AND THE LOCKED PHONE (23 Dec 2026, DeckWall.lua)
print("== the wallpaper, the glass, the locked phone (DeckWall.lua)")
do
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local keepT, now, mine, waits = _G.GetTime, 70000, { b = false }, 0
  _G.GetTime = function() return now end
  assert(loadfile("DeckWall.lua"))() assert(loadfile("DeckGallery.lua"))() assert(loadfile("DeckShow.lua"))()
  D.Register{ owner = "BiSWall", key = "p", name = "Wallpage", icon = "Wa", about = "x", page = { tabs = function() return { "ONE", "TWO" } end, big = function() return { word = "GET 5", fn = function() end } end,
    rows = function() local t = {} for i = 1, 30 do t[i] = { text = "Flask " .. i, right = "In bank", act = { fn = function() end } } end return t end } }
  local W, f = D.LOCK, D.frame
  D.fight = nil D.SetTheme("dark") D.SetLook("mode", "dark") D.Hide() D.Store().sw = {} D.page = "home" D.Show() D.Flip() D.Size(260, 462)
  local notes = D.NotifyCount D.NotifyCount = function() return waits end
  local function beat(s) for _ = 1, math.floor((s or 1) * 60 + 0.5) do now = now + 1 / 60 f.scripts.OnUpdate(f, 1 / 60) end end
  local function home() return find("home") end
  local function three(gap) for _ = 1, 3 do click(home()) now = now + (gap or 0.1) end end
  -- none: the phone as ever
  ok(#D.WallRows() == 0 and not D.Lock() and not D.Locked() and home().tip == "Home", "no wallpaper: nothing to lock with, no word of it")
  -- what is not whole is not taken
  local C = { "1d1440", "50367a", "ffb25c" }
  local function bad(o) local r, why = D.Wall(o) return r == nil and why end
  ok(bad(nil) == "words" and bad{ key = "x", name = "X" } == "words" and bad{ key = "x", name = "X", layers = { "clock" }, c = { "1d1440", "zz", "ffb25c" } } == "colours", "words and colours are asked for")
  ok(bad{ key = "x", name = "X", c = C, layers = {} } == "layers" and bad{ key = "x", name = "X", c = C, layers = { { "a" } } } == "layers" and bad{ key = "x", name = "X", c = C, layers = { { "a", a = 1, w = 1 } } } == "layers" and #D.walls == 0, "a layer without its shape: not taken")
  D.WallCorner("Interface\\corner", "Interface\\mask")
  D.Wall{ key = "a", name = "First", c = C, dir = "Interface\\", glass = "a-glass", layers = { { "a-back", a = 0.66, d = 4 }, "clock", { "a-front", a = 0.66, d = 10, w = 1.1, x = 0.5, top = 0.1, race = { Troll = "a-troll", OrcFemale = "a-orc-f" } } } }
  D.Wall{ key = "b", name = "Second", c = { "07192c", "1b4a73", "ffb24d" }, dir = "Interface\\", glass = "b-glass", how = "Do it", got = function() return mine.b, "3 of 5" end, layers = { { "b-back", a = 0.66, d = 4 }, "clock" } }
  D.Wall{ key = "c", name = "Third", c = { "35210e", "7d5426", "ffd27d" }, dir = "Interface\\", glass = "c-glass", clock = "low", layers = { { "c-back", a = 0.66, d = 6, zoom = 1.5, fx = 0, fy = 0 }, "clock" } }
  ok(D.WallNow().key == "a" and D.SetWall("b") == false and D.WallNow().key == "a", "the first one that is yours; one that is not is refused")
  D.visit = true local rows = D.WallRows() ok(#rows == 4 and rows[1].act.word == "LOCK" and rows[2].right == "ON" and rows[3].text == "Third" and rows[4].right == "LOCKED" and rows[4].sub == "Do it: 3 of 5" and not rows[4].act, "yours first; the list says what earns the rest, and how far you are", rows[4].sub)
  D.walls[2].hint = "Be kind" rows = D.WallRows() ok(rows[4].text == "A secret one" and rows[4].sub == "Be kind" and not rows[4].tip:find("Do it", 1, true), "a secret one: only its hint", rows[4].text) D.walls[2].hint = nil D.visit = nil
  -- two clicks
  D.Paint() ok(home().tip:find("Two quick clicks"), "the bar says so") D.Open("BiSWall:p") D.defs["BiSWall:p"].tab = 2 D.Paint()
  three(1) ok(D.page == "home" and not D.locked, "three slow ones are three times home") D.Open("BiSWall:p") D.defs["BiSWall:p"].tab = 2 D.Paint()
  click(home()) ok(D.page == "home", "the first one goes home at once") D.Paint() now = now + 0.1 ok(not D.locked, "one is not two") click(home())
  ok(D.Locked() and D.Mine().locked and D.page == "BiSWall:p", "the second locks it, and it remembers the app you were in", D.page)
  local k = f.lock
  local function kinds() local t = {} for _, w in ipairs(f.pieces) do if w.shown then t[#t + 1] = w.kind end end table.sort(t) return table.concat(t, ",") end
  ok(k.shown and kinds() == "home,pill" and f.edge:IsShown() and f.rim:IsShown(), "the picture, the pill, the bar - and a body round it in a look without one", kinds())
  ok(k.alpha < 0.1, "it comes in", k.alpha) beat(W.in_ + 0.05) ok(k.alpha == 1 and not D.lockRun, "and is there", k.alpha)
  ok(k.clip.clips == true and k.sheet.parent == k.clip and k.pics[1].tex == "Interface\\a-back" and k.pics[2].tex == "Interface\\a-front" and k.pics[1].layer ~= "ARTWORK", "its two pictures, cut at the screen's edge")
  ok(k.time.text == "20:48" and k.time.size == math.floor(260 * W.clock) and k.wait.text == "", "the clock, a third of it wide; nothing waits")
  ok(D.Showing("BiSWall:p") == false, "no app is in front of you")
  waits = 1 D.Paint() ok(k.wait.text == "1 thing waiting", "one thing") waits = 3 D.Paint() ok(k.wait.text == "3 things waiting", "three things")
  local page, skip = D.page, D.skip or 0 D.Scroll(1) ok(D.page == page and not D.glide and (D.skip or 0) == skip and D.PadTab(1) == false, "the wheel and the pad's tabs turn nothing behind it")
  -- it moves: with the mouse, and by itself; it always covers the screen
  local function spot(i) local p = k.pics[i].pts[1] return p[4], p[5] end
  local x0 = spot(2) beat(2) ok(spot(2) ~= x0, "it drifts by itself")
  f.IsMouseOver = function() return true end f.GetLeft = function() return 100 end f.GetTop = function() return 700 end
  local worst = -99
  for _, at in ipairs({ { 100, 700 }, { 360, 700 }, { 100, 238 }, { 360, 238 } }) do
    cx, cy = at[1], at[2] beat(3)
    local x, y = spot(1) worst = math.max(worst, x, -y, 260 - (x + k.pics[1].w), 462 - (-y + k.pics[1].h))
  end
  ok(worst <= 0, "whichever corner you point at, the back picture covers the screen", worst)
  cx, cy = 100, 469 beat(3) local a1, b1 = spot(1), spot(2) cx = 360 beat(3) local a2, b2 = spot(1), spot(2)
  ok(a2 < a1 and (b1 - b2) > 2 * (a1 - a2), "what is in front moves more: depth", (b1 - b2) / (a1 - a2))
  f.IsMouseOver = nil
  if Cost and Cost.Count then
    local nc = Cost.Count(function() for _ = 1, 60 do now = now + 1 / 60 D.LockTick(1 / 60) end end)
    ok(nc <= 200, "BUDGET: a second of the locked phone, two pictures", nc)
    local moved, set = 0, k.pics[1].SetSize k.pics[1].SetSize = function(...) moved = moved + 1 return set(...) end for _ = 1, 60 do now = now + 1 / 60 D.LockTick(1 / 60) end k.pics[1].SetSize = set ok(moved >= 28 and moved <= 31, "thirty looks a second, whatever the screen draws", moved)
    D.fight = true nc = Cost.Count(function() for _ = 1, 60 do D.LockTick(1 / 60) end end) D.fight = nil ok(nc == 0, "BUDGET: in a fight it stands", nc)
  end
  do                                                       -- (painted again: the pictures are not put on again, and nobody is asked each time)
    local put, asked, set, b = 0, 0, k.pics[1].SetTexture, D.walls[2] local got = b.got
    k.pics[1].SetTexture = function(...) put = put + 1 return set(...) end b.got = function() asked = asked + 1 return got() end D.Store().wall = "b" D.Paint() put, asked = 0, 0 for _ = 1, 20 do D.Paint() end
    ok(put == 0 and asked == 0, "twenty paints: nothing put on again, nobody asked", put .. " " .. asked) k.pics[1].SetTexture, b.got = set, got D.SetWall("a") D.Paint()
  end
  -- A HEAP THAT GROWS, AND YOU ON IT (25 Dec 2026; Arn: "C. That's a nice polish")
  do
    local r = D.HeapRows(90) local n, mount = 0, true for i, c in ipairs(r) do n = n + c if i > 1 and c > r[i - 1] then mount = false end end
    ok(n == 90 and mount and r[1] == 19 and #D.HeapRows(0) == 0 and #D.HeapRows(1) == 1 and table.concat(D.HeapRows(3), ",") == "3" and table.concat(D.HeapRows(4), ",") == "3,1", "a mountain, never a tower", table.concat(r, ","))
    local cf, me, set, worn, asks, freshes, count, sink, anim, many = _G.CreateFrame, nil, 0, 0, 0, 0, 100, nil, 67, 30
    _G.CreateFrame = function(kind, ...)
      local x = cf(kind, ...) x.CreateMaskTexture = function() return x:CreateTexture() end
      if kind == "DressUpModel" then
        me = x x.SetScript = function(s, e, fn) s.scripts[e] = fn end
        x.SetUnit = function(s, u) s.unit = u worn = worn + 1 if s.scripts.OnModelLoaded then s.scripts.OnModelLoaded(s) end end      -- (in its memory: at once, in the middle of our paint)
        x.SetAnimation = function(s, a) if type(a) ~= "number" then error("SetAnimation wants a number", 2) end s.anim = a end
        x.SetCamDistanceScale = function(s, v) s.cam = v end x.SetPortraitZoom = function(s, v) s.zoom = v end
      end
      return x
    end
    local broken
    D.Wall{ key = "h", name = "Heap", c = C, dir = "Interface\\", glass = "h-glass", layers = { { "h-back", a = 0.66, d = 3 }, "clock" }, heap = function(fresh)
      asks = asks + 1 if fresh then freshes = freshes + 1 end if broken then error("theirs") end
      local p = {} for i = 1, many do p[i] = 1000 + i % 3 end return { pics = p, count = count, word = count .. " in the heap", anim = anim, sink = sink } end }
    D.SetWall("h") D.Paint()
    local h = k.heap
    local function lying() local t = {} for _, x in ipairs(h.pieces) do if x.shown ~= false then t[#t + 1] = x end end return t end
    local function at(x) local p = x.pts[#x.pts] return p[4], p[5] end
    ok(h and h.shown and #lying() == 30 and h.word.text == "100 in the heap" and lying()[1].tex == 1001 and lying()[1].round, "thirty round pieces, and its words", h and #lying())
    local lo, hi, top = 0, 0, 0 for _, x in ipairs(lying()) do local a, b = at(x) lo, hi, top = math.min(lo, a - x.w / 2), math.max(hi, a + x.w / 2), math.max(top, b) end
    ok(lo >= -130 and hi <= 130 and math.abs(lo + hi) < 14 and lying()[1].pts[1][5] == W.heap.floor, "in the middle, inside the screen, on the floor", lo .. " " .. hi)
    ok(me and me.unit == "player" and me.anim == 67 and me.zoom == 0 and me.cam == 1.1 and worn == 1 and me.mouse == false, "your whole self, waving; the mouse goes through", me and me.anim)
    local foot = me.pts[1][5] + me.h * W.heap.feet
    ok(foot > top and foot < top + 20 and me.w / me.h == W.heap.wide and me.pts[1][5] + me.h < 462, "your feet on the highest piece: never in the air", foot .. " " .. top)
    ok(h.level > k.sheet.level and me.level > h.level and k.top.level > h.front.level and h.front.level > me.level, "over the clock, you before the heap, the words over all of it")
    local t1 = lying()[1] local puts, st = 0, t1.SetTexture t1.SetTexture = function(...) puts = puts + 1 return st(...) end
    worn = 0 for _ = 1, 20 do D.Paint() end ok(puts == 0 and worn == 0, "twenty paints: nothing built again", puts .. " " .. worn) t1.SetTexture = st
    -- it grows: what came in falls onto it, and lies
    worn = 0 count, many, anim = 103, 31, 68 D.Paint() ok(worn == 0, "(you are not dressed again for it)")
    local gone = 0 for i = 1, 31 do if h.pieces[i].shown == false then gone = gone + 1 end end
    ok(gone == 3 and h.falls and #h.falls == 3 and me.anim == 68 and h.word.text == "103 in the heap", "three more: three are on their way, and you cheer", gone)
    local one = h.falls[1] local _, y0 = one.hx, one.hy beat(0.1) local _, y1 = at(one) beat(0.15) local _, y2 = at(one)
    ok(one.shown and y1 > y0 + 100 and y2 < y1 and y2 > y0, "it falls", y1 .. " " .. y2 .. " " .. y0) beat(1) local _, y3 = at(one)
    ok(not h.falls and y3 == y0 and #lying() == 31, "and lies in its place", y3)
    count, many = 500, 60 D.Paint() ok(#h.falls == W.heap.drop, "at most eight at once", #h.falls) D.fight = true beat(0.1) ok(not h.falls and #lying() == 60, "a fight: they lie at once") D.fight = nil
    count = 400 D.Paint() ok(not h.falls, "fewer (another character's book): nothing falls")
    -- it all moves as one
    if Cost and Cost.Count then local nc = Cost.Count(function() for _ = 1, 60 do now = now + 1 / 60 D.LockTick(1 / 60) end end) ok(nc <= 230, "BUDGET: a second of it, whatever lies there", nc) end
    f.IsMouseOver = function() return true end cx, cy = 100, 469 beat(3) local x1 = h.pts[#h.pts][4] cx = 360 beat(3) local x2 = h.pts[#h.pts][4] f.IsMouseOver = nil ok(x1 > x2 and x1 - x2 < 2 * W.heap.d, "it moves with the mouse, you with it", x1 .. " " .. x2)
    -- in it to the waist
    local dry = me.pts[#me.pts][5] sink = true D.Paint() local sp = 0 for _, x in ipairs(h.spill) do if x.shown ~= false then sp = sp + 1 end end
    ok(me.pts[#me.pts][5] < dry - 30 and me.level < h.level and sp == W.heap.spill and h.front.level > h.level, "in it to the waist: behind the heap, pieces before you", sp)
    sink = nil D.Paint() sp = 0 for _, x in ipairs(h.spill) do if x.shown ~= false then sp = sp + 1 end end ok(sp == 0 and me.level > h.level, "out again")
    -- locked anew: it is asked with fresh, and you are dressed again; what came in meanwhile falls
    freshes, worn = 0, 0 D.Unlock(true) count = 402 D.Lock() ok(freshes == 1 and worn == 1 and h.falls and #h.falls == 2, "locked again: dressed again, and what came in while it was open falls", freshes .. " " .. worn) beat(2)
    -- a model does not fade with its frame: away by hand in a fight, in a clean picture, while the phone opens
    worn = 0 D.Fight(true) ok(me.shown ~= false and h.shown, "a fight: you stay on it") for _ = 1, 3 do D.Paint() end ok(me.shown ~= false and worn == 0, "nor dressed anew at the next paint")
    D.Fight(false) ok(me.shown ~= false and worn == 0, "over: the same", worn)
    local UA = UIParent.GetAlpha UIParent.GetAlpha = function() return 0 end D.UiAlpha() ok(me.shown == false, "a clean picture is taken: away at once") UIParent.GetAlpha = UA D.UiAlpha() ok(me.shown ~= false, "and back")
    D.Unlock() ok(D.lockRun and D.lockRun.out and me.shown == false and h.shown, "the phone opens: gone at once, the picture fades") D.Lock() ok(me.shown ~= false, "locked again on its way: you are on it")
    beat(1) D.Unlock(true) count, many = 440, 60 D.Lock() ok(h.falls and D.lockRun, "locked, and some of it is new") beat(0.35) ok(not D.lockRun and k.alpha == 1 and h.falls, "the picture is there: what falls still falls") beat(2) ok(not h.falls and #lying() == 60, "until it lies")
    -- a heap of nothing, one that breaks, another wallpaper
    many = 0 count = 0 D.Paint() ok(#lying() == 0 and math.abs(me.pts[#me.pts][5] + me.h * W.heap.feet - W.heap.floor) < 1, "nothing in it: you stand on the floor")
    many = 200 count = 9000 D.Paint() beat(2) ok(#lying() == W.heap.most, "never more than ninety", #lying())
    broken = true D.Paint() ok(h.shown == false and h.word.shown == false and D.Locked(), "theirs breaks: the picture alone") broken = nil D.Paint() ok(h.shown, "and back")
    D.Wall{ key = "h2", name = "Another", c = C, dir = "Interface\\", glass = "h-glass", layers = { { "h-back", a = 0.66, d = 3 } }, heap = function() return { pics = { 1, 2 }, count = 99999 } end }
    D.SetWall("h2") D.Paint() ok(#lying() == 2 and not h.falls and h.word.text == "", "another addon's heap: nothing falls onto it")
    D.Gallery(true) local g, mine2 = D.gallery, 0 for _, c in ipairs(g.cells) do if c.x and c.x.w.heap and c.me.shown then mine2 = mine2 + 1 end end ok(g.level > k.top.level and g.level > h.front.level and mine2 >= 1, "all of them: over the heap; your face on this one", g.level .. " " .. k.top.level) D.Gallery(false)
    D.SetWall("a") D.Paint() ok(h.shown == false and h.word.shown == false and not h.on, "another wallpaper: gone")
    _G.CreateFrame = cf for i = #D.walls, 1, -1 do if D.walls[i].key == "h" or D.walls[i].key == "h2" then table.remove(D.walls, i) end end D.WallWear() D.LockRest() D.Paint()
  end
  do -- one key, another picture ("Last kill": the next boss in another room): an open phone wears it too
    local th = D.Store().theme
    local function wall(glass, c) D.Wall{ key = "room", name = "Room", c = c, dir = "Interface\\", glass = glass, layers = { { "h-back", a = 0.66 } } } end
    wall("one", { "103010", "20a020", "ffffff" }) D.SetWall("room") D.SetTheme("wall") D.Unlock(true) D.Paint() local r1, g1 = D.Kit.rgb("accent") local t1 = f.glass and f.glass[1].tex
    wall("two", { "301010", "c02020", "ffd0a0" }) D.Paint() local r2, g2 = D.Kit.rgb("accent")
    ok(tostring(t1):find("one") and tostring(f.glass[1].tex):find("two") and (r1 ~= r2 or g1 ~= g2), "the same wallpaper in another room: its glass and its colours go along", tostring(t1) .. " " .. tostring(f.glass and f.glass[1].tex))
    for i = #D.walls, 1, -1 do if D.walls[i].key == "room" then table.remove(D.walls, i) end end D.SetTheme(th or "dark") D.SetWall("a")
    D.page = D.STORE D.Paint() D.Lock() ok(D.Locked() and D.StoreOpen(nil, 2) and not D.Locked() and D.page == D.STORE, "locked with the store in front: asked for from outside, it opens") D.page = "home" D.Lock() D.LockRest() D.Paint()
  end
  -- SOMETHING LIVE ON IT (DeckShow.lua, 25 Dec 2026): a board, somebody on his feet, a poster
  do
    local S, cf, was = D.SHOW, _G.CreateFrame, T.Scene
    local C = { "101010", "202020", "ffffff" }
    local what, asked, freshes, broken, box, scale, faces, dressed = nil, 0, 0, nil, nil, nil, 0, 0
    _G.CreateFrame = function(kind, ...) local m = cf(kind, ...) if kind == "PlayerModel" then faces = faces + 1 m.SetDisplayInfo = function(_, d) m.disp = d end m.ClearModel = function() end m.SetPortraitZoom = function() end m.SetFacing = function() end m.GetModelFileID = function() return m.drawn end end return m end
    local Sc = { New = function(p, o) return { f = p, o = o, cam = {}, lens = 0.8 } end, Take = function() return { alpha = 1 } end, Camera = function() end, Aim = function() end, Anim = function() end,
      Dress = function(a, x) dressed = dressed + 1 a.disp = x.display end, Box = function() if box then return unpack(box) end end, Project = function() return 130, S.stand.floor - 9 end,
      call = function(a, m, v) if m == "SetAlpha" then a.alpha = v end end, Place = function(_, a, x, y, z, yaw, s) a.x, a.y, a.z, a.yaw, a.s = x, y, z, yaw, s end, Guard = function(sc) sc.guards = (sc.guards or 0) + 1 end }
    T.Scene = Sc
    D.Wall{ key = "sh", name = "Live", c = C, dir = "Interface\\", glass = "h-glass", layers = { { "h-back", a = 0.66, d = 3 }, "clock" }, sign = "Interface\\Icons\\Sign",
      show = function(fresh) asked = asked + 1 if fresh then freshes = freshes + 1 end if broken then error("theirs") end return what end }
    D.SetWall("sh") D.Lock() D.LockRest() D.Paint()
    local k = f.lock local s = k.show
    ok(D.Locked() and asked > 0 and not (s and s.on), "nothing to show: the painting alone", asked)
    -- the board
    what = { board = { { "The tower", "240 yd", "dim", head = true }, { "Undercity", "leaves in 0:43", "good" }, { "Grom'gol", "2:12", "gold" } }, name = "not with a board" }
    D.Paint() s = k.show local b = s.board
    ok(b.shown and b.h == 3 * S.board.row + 2 * S.board.pad and b.w == 260 - 2 * S.board.side and b.rows[2].right.text == "leaves in 0:43" and b.rows[1].left.text == "The tower", "three lines on it", b.h)
    ok(s.name.shown == false and b.level > k.sheet.level and b.pts[1][5] == S.board.up, "no name beside it; over the picture, over the line of what waits", b.level)
    local r2 = b.rows[2] local free = r2.left.w r2.right.GetStringWidth = function() return 90 end D.Paint() ok(free - r2.left.w == 90, "the left words leave the right ones their room", r2.left.w)
    asked = 0 local sets, st = 0, r2.right.SetText r2.right.SetText = function(...) sets = sets + 1 return st(...) end
    now = now + 0.4 D.LockTick(0.1) ok(asked == 0, "not a second yet: not asked", asked)
    now = now + 0.7 D.LockTick(0.1) ok(asked == 1 and sets == 0, "a second later: asked, and nothing written that is the same", asked .. " " .. sets)
    what.board[2][2] = "leaves in 0:42" what.board[3] = nil now = now + 1.1 D.LockTick(0.1)
    ok(sets == 1 and r2.right.text == "leaves in 0:42" and b.rows[3].left.shown == false and b.h == 2 * S.board.row + 2 * S.board.pad, "it counts down; a line less, a smaller board", sets) r2.right.SetText = st
    local many = {} for i = 1, 20 do many[i] = { "To " .. i } end what = { board = many } D.Paint() ok(#b.rows == S.board.most, "never more lines than fit", #b.rows)
    -- somebody on his feet
    what = { stand = { display = 11121 }, name = "Ragnaros", line = "down 23:41" } D.Paint()
    local a = s.him
    ok(b.shown == false and s.stage.shown and a.disp == 11121 and a.alpha == 0 and s.shade.shown == false, "another thing: the board goes; not drawn yet = not seen, no shadow of nobody")
    ok(s.name.shown and s.name.text == "Ragnaros" and s.line.text == "down 23:41" and s.name.pts[1][5] > s.line.pts[1][5], "his name, and under it when")
    box = { -1, -2, 0, 1, 2, 5 } now = now + 0.1 D.LockTick(0.1)
    ok(a.alpha == 1 and a.z == 0 and s.shade.shown and dressed == 1, "drawn: there at the next look, his own ground on the ground", dressed)
    ok(a.s * 5 * s.yard <= 462 * S.stand.high + 1 and a.s * 5 * s.yard > 100, "as high as half the phone, not more", a.s * 5 * s.yard)
    ok(s.low == 9 and s.stage.pts[#s.stage.pts][5] >= 9 - S.stand.d and s.shade.pts[#s.shade.pts][5] + s.low == S.stand.floor, "the ground came out lower: the whole stage is moved by that, the shadow stays under his feet", s.low)
    box = { -10, -20, 0, 10, 20, 2 } what.stand.display = 7 D.Paint() ok(a.disp == 7 and a.s * 40 * s.yard <= 260 * S.stand.wide * 1.3 and dressed == 2, "a wide one: inside the phone", a.s * 40 * s.yard)
    box = { 4, 6, -1, 6, 10, 5 } what.stand.display = 8 D.Paint() ok(a.x == 0 and math.abs(a.y + 8 * math.cos(S.stand.yaw) * a.s) < 0.001 and a.z == 0, "one who reaches farther to one side goes half of it the other way, never nearer or farther", a.y)
    box = { -9, -4, 0, 3, 4, 5 } what.stand.display = 18 D.Paint() ok(a.x == 0 and a.y == 0, "a long tail behind him moves nobody", a.y)
    box = nil what.stand = { display = 9, tall = 0.5 } D.Paint() ok(not s.fit, "(not drawn yet)") box = { -1, -1, 0, 1, 1, 5 } now = now + 0.1 D.LockTick(0.1) ok(s.fit and a.s * 5 * s.yard <= 462 * S.stand.high * 0.5 + 1, "drawn a moment later: still half as high as they asked", a.s * 5 * s.yard)
    what.stand.display = nil D.Paint() ok(s.stage.shown == false and s.sc.off == true and s.name.shown, "nobody knows how he looks: the painting and the words, never a hole")
    -- the poster
    what = { poster = { word = "WANTED", display = 51, icon = "Interface\\Icons\\ClassIcon_rogue", name = "Stabbington", line = "killed you 7 times" } } D.Paint()
    local p = s.poster
    ok(p.shown and p.head.text == "WANTED" and p.name.text == "Stabbington" and p.face.disp == 51 and p.icon.shown ~= false and p.rim.shown == false and not s.name.shown, "the poster; until the head has drawn, the class")
    p.face.drawn = 1 D.Paint() ok(p.icon.shown == false and p.face.shown and faces == 1, "drawn: the head alone, one model")
    D.Fight(true) ok(p.face.shown and p.shown, "a fight: the head stays") D.Fight(false) ok(p.face.shown and p.face.disp == 51, "and after it")
    local UA = UIParent.GetAlpha UIParent.GetAlpha = function() return 0 end D.UiAlpha() ok(p.face.shown == false, "nor in a clean picture") UIParent.GetAlpha = UA D.UiAlpha() ok(p.face.shown, "and back again")
    ok(p.pts[#p.pts][5] + p.h < 462 * (1 - S.poster.top) + S.poster.d + 1 and p.over.level > p.face.level and p.face.level > p.level, "under the clock; the stamp over the head", p.h)
    what.poster.stamp = "GOT THEM" D.Paint() ok(p.rim.shown and p.stamp.text == "GOT THEM" and p.rim.w <= p.w, "stamped", p.rim.w) local gw = p.stamp.GetStringWidth p.stamp.GetStringWidth = function() return 77 end what.poster.stamp = "GOT THEM TWICE" D.Paint() p.stamp.GetStringWidth = gw ok(p.rim.w == 103, "other words, another frame round them", p.rim.w)
    what.poster.stamp, what.poster.display = nil, nil D.Paint() ok(p.rim.shown == false and p.face.shown == false and p.icon.shown and p.icon.tex:find("rogue"), "the next one, whose looks nobody knows: the class")
    -- it moves with the mouse, and costs little
    local st2 = 0 for _, m in ipairs({ p.head, p.name, p.line }) do local o = m.SetText m.SetText = function(...) st2 = st2 + 1 return o(...) end end
    for _ = 1, 20 do D.Paint() end ok(st2 == 0, "twenty paints: nothing written again", st2)
    if Cost and Cost.Count then local nc = Cost.Count(function() for _ = 1, 60 do now = now + 1 / 60 D.LockTick(1 / 60) end end) ok(nc <= 230, "BUDGET: a second of it", nc) end
    -- theirs breaks; the list of all; it opens; another wallpaper
    broken = true D.Paint() ok(p.shown == false and D.Locked(), "theirs breaks: the painting alone") broken = nil D.Paint() ok(p.shown, "and back")
    D.Gallery(true) D.Paint() ok(p.shown == false, "the list of all of them: away")
    local sign for _, c in ipairs(D.gallery.cells) do if c.x and c.x.w.key == "sh" then sign = c.me end end ok(sign and sign.shown and tostring(sign.tex):find("Sign"), "there it wears its mark") D.Gallery(false) D.Paint() ok(p.shown, "back from the list: there again")
    freshes = 0 D.Unlock() now = now + 0.05 D.LockTick(0.05) ok(p.shown == false, "the phone opens: away at once, a model does not fade") D.LockRest() D.Lock() D.LockRest() D.Paint() ok(freshes >= 1 and p.shown, "locked anew: told so", freshes)
    D.SetWall("a") D.Paint() ok(p.shown == false and not s.on, "another wallpaper: gone")
    T.Scene, _G.CreateFrame = was, cf for i = #D.walls, 1, -1 do if D.walls[i].key == "sh" then table.remove(D.walls, i) end end D.WallWear() D.LockRest() D.Paint()
  end
  -- ALL OF THEM (DeckGallery.lua; Arn: "maybe hold right click to see all wallpapers")
  do
    local G, late, pressed, after = D.GALLERY, {}, true, C_Timer.After
    C_Timer.After = function(s, fn) late[#late + 1] = { s, fn } end IsMouseButtonDown = function() return pressed end
    local function hold() k.scripts.OnMouseDown(k, "RightButton") local l = late[#late] ok(l[1] == G.hold, "the hold is measured") l[2]() end
    local now0 = D.WallNow().key
    k.scripts.OnMouseDown(k, "RightButton") k.scripts.OnMouseUp(k, "RightButton") k.scripts.OnClick(k, "RightButton") late[#late][2]() ok(not D.wallAll and D.WallNow().key ~= now0, "a short one is the next wallpaper, and nothing comes late") D.SetWall(now0) D.Paint()
    hold() local g = D.gallery ok(D.wallAll and g.shown and D.Locked() and k.held and k.time.alpha == 0, "held: all of them, the clock steps out")
    for name, two in pairs({ gallery = { g.clip, g }, wallpaper = { k.clip, k } }) do ok(two[1]:GetFrameLevel() > two[2]:GetFrameLevel(), name .. ": a frame that cuts stands over the ground it lies on (24 Dec: his small pictures were behind the dark)") end
    k.scripts.OnMouseUp(k, "RightButton") k.scripts.OnClick(k, "RightButton") ok(D.wallAll and D.WallNow().key == now0, "letting go changes nothing") D.Gallery(false) ok(not g.shown and D.Locked() and k.time.alpha == 1, "shut: the picture and its clock")
    pressed = false k.scripts.OnMouseDown(k, "RightButton") late[#late][2]() ok(not D.wallAll, "let go outside: nothing") pressed = true
    mine.b = false D.walls[2].small = "b-small" now = now + W.ask + 1 hold()
    local function cells() local t = {} for _, c in ipairs(g.cells) do if c.shown then t[#t + 1] = c end end return t end
    local c = cells() ok(#c == 3 and c[1].x.w.key == "a" and c[2].x.w.key == "c" and c[3].x.w.key == "b" and g.count.text == "2 of 3 yours", "yours first, and how many", g.count.text)
    ok(c[1].ring.shown and not c[2].ring.shown and c[3].pic.tex == "Interface\\b-small" and c[1].pic.tex == "Interface\\a-glass", "the one that is on has a rim; its small picture, else its glass")
    ok(not c[3].me.shown, "no face where it is not yours to show") D.walls[2].face = true for _, x in ipairs(g.cells) do x.is = nil end g.key = nil D.GalleryPaint(k) ok(c[3].me.shown, "your face: you stand in it") D.walls[2].face = nil
    D.walls[2].pop = true c[3].is = nil g.key = nil D.GalleryPaint(k) ok(c[3].me.shown and c[3].pic.tex ~= "Interface\\b-small", "pop art: you on its colour, not the picture it borrowed") D.walls[2].pop = nil c[3].is = nil g.key = nil D.GalleryPaint(k)
    c[3].scripts.OnEnter(c[3]) ok(g.name.text == "Second" and g.how.text == "Do it: 3 of 5", "under the mouse: what earns it", g.how.text) c[3].scripts.OnClick(c[3], "LeftButton") ok(D.wallAll and D.WallNow().key == "a", "a press on one that is not yours: it stays open")
    c[3].scripts.OnLeave(c[3]) ok(g.how.text == "Click one to put it on" and not c[3].ring.shown, "and away again")
    c[2].scripts.OnClick(c[2], "LeftButton") ok(not D.wallAll and D.Locked() and D.WallNow().key == "c" and k.wait.text == "Third", "yours: it is on, in front of you, with its name", k.wait.text)
    hold() D.LockOpen() ok(not D.wallAll and D.Locked(), "the bar: back to the picture first") D.lockedAt = nil
    hold() c = cells() c[1].scripts.OnClick(c[1], "RightButton") ok(not D.wallAll and D.Locked(), "right-click: back too")
    hold() D.fight = true D.Paint() ok(not g.shown and not D.wallAll, "a fight: gone") D.fight = nil D.Paint()
    -- many: only what is in sight, and it glides
    local n0 = #D.walls for i = 1, 60 do D.Wall{ key = "m" .. i, name = "Many " .. i, c = C, dir = "Interface\\", small = "m" .. i, layers = { { "a-back", a = 0.66 }, "clock" } } end
    hold() local made = #g.cells ok(made <= 15 and #cells() <= 15 and g.most > 1000, "sixty more: as many small phones as before", made .. " " .. tostring(g.most))
    g.scripts.OnMouseWheel(g, -1) for _ = 1, 90 do if g.scripts.OnUpdate then g.scripts.OnUpdate(g, 1 / 60) end end ok(g.at == g.each and g.sheet.pts[1][5] == g.each and not g.scripts.OnUpdate, "a notch is a row, and then nothing runs", g.at)
    for _ = 1, 40 do g.scripts.OnMouseWheel(g, -1) end for _ = 1, 200 do if g.scripts.OnUpdate then g.scripts.OnUpdate(g, 1 / 60) end end c = cells() ok(g.at == g.most and c[#c].x.w.key == "b", "the foot: the last one, and no further", c[#c].x.w.key)
    local low = -c[#c].pts[1][5] + c[#c].h - g.at ok(low <= 462 - G.head - G.foot, "all of the last one is in sight", low)
    if Cost and Cost.Count then g.to = 0 g.scripts.OnMouseWheel(g, 1) g.scripts.OnMouseWheel(g, -1) local nc = Cost.Count(function() for _ = 1, 60 do if g.scripts.OnUpdate then g.scripts.OnUpdate(g, 1 / 60) end end end) ok(nc <= 3600, "BUDGET: a second of gliding", nc) nc = Cost.Count(function() for _ = 1, 60 do now = now + 1 / 60 D.LockTick(1 / 60) end end) ok(nc <= 200, "BUDGET: open and still", nc) end
    D.Gallery(false) while #D.walls > n0 do table.remove(D.walls) end
    -- the line that says so
    beat(1) ok(not (k.hint and k.hint.shown), "nobody there: no words") f.IsMouseOver = function() return true end beat(0.2) ok(k.hint.shown and k.hint.text:find("Hold: all"), "the mouse comes: it says so") beat(G.hint + 0.2) ok(not k.hint.shown, "and goes again")
    f.IsMouseOver = nil beat(0.2) f.IsMouseOver = function() return true end beat(0.2) ok(k.hint.shown, "each time it comes") f.IsMouseOver = nil beat(0.2)
    -- from anywhere, one wallpaper only, unlocked while open
    D.Unlock(true) ok(D.Gallery(true) and D.Locked() and g.shown, "from the settings: locked first") D.Unlock(true) ok(not D.wallAll, "opened: over") D.Lock("BiSWall:p") beat(W.in_ + 0.05)
    local all = D.walls D.walls = { all[1] } D.wallIs = nil D.Paint() k.scripts.OnMouseDown(k, "RightButton") k.scripts.OnMouseUp(k, "RightButton") k.scripts.OnClick(k, "RightButton") ok(D.wallAll, "only one: a right-click shows what there is") D.Gallery(false) D.walls = all D.wallIs = nil
    local rows = D.WallRows() ok(#rows == 2 and rows[2].act.word == "SEE" and rows[2].sub:find("2 of 3 yours", 1, true), "the Look page: one line for all of them", rows[2].sub)
    D.walls[2].small = nil mine.b = false now = now + W.ask + 1 D.SetWall("a") D.Paint() C_Timer.After, IsMouseButtonDown = after, nil
  end
  -- the next one
  k.scripts.OnClick(k, "RightButton") ok(D.WallNow().key == "c" and k.wait.text == "Third" and k.pics[1].tex == "Interface\\c-back" and not k.pics[2].shown, "right-click: the next one that is yours, and its name", k.wait.text)
  ok(D.Locked() and k.date.pts[1][5] < -200, "still locked; its clock is at the foot", k.date.pts[1][5])
  local px, py = spot(1) ok(px <= 0 and py >= 0, "a picture cut from its corner covers too", px .. " " .. py)
  beat(W.say + 0.2) ok(k.wait.text == "3 things waiting", "the name goes, what waits is back", k.wait.text)
  mine.b = true now = now + W.ask + 1 D.WallNext() ok(D.WallNow().key == "a", "round again") D.WallNext() ok(D.WallNow().key == "b", "earned now: it is in the round")
  mine.b = false now = now + W.ask + 1 ok(D.WallNow().key == "a", "not yours any more: the first one") mine.b = true now = now + W.ask + 1
  D.SetWall("a")
  -- a painting that grows
  do
    local have, asked = { true, false }, 0
    D.Wall{ key = "g", name = "Grows", c = C, dir = "Interface\\", glass = "g-glass", got = function() return true, "1 of 2" end, has = function(i) asked = asked + 1 return have[i] end,
      layers = { { "g-back", a = 0.66 }, "clock", { "g-1", a = 0.3, w = 0.3, x = 0.3, top = 0.3, part = 1 }, { "g-2", a = 0.3, w = 0.3, x = 0.7, top = 0.3, part = 2 } } }
    D.SetWall("g") D.Paint() for i = 1, 3 do k.pics[i].SetVertexColor = function(t, r) t.tone = r end end k.is = nil D.Paint() local function dark(i) return k.pics[i].tone end
    ok(k.pics[3].tex == "Interface\\g-2" and dark(2) == 1 and dark(3) < 0.1 and dark(1) == 1, "a part that is not yours yet is a dark shape", tostring(dark(2)) .. " " .. tostring(dark(3)))
    asked = 0 for _ = 1, 20 do D.Paint() end ok(asked == 0, "twenty paints: nobody asked again", asked)
    have[2] = true now = now + W.ask + 1 D.Paint() ok(dark(3) == 1, "earned: it is there")
    D.visit = true local r for _, x in ipairs(D.WallRows()) do if x.text == "Grows" then r = x end end D.visit = nil ok(r and r.sub == "1 of 2" and r.act, "the list says how much of it you have")
    table.remove(D.walls) D.SetWall("a") D.Paint()
  end
  -- a sign at the foot, the name under it
  do
    D.Wall{ key = "s", name = "High Warlord", badge = "Interface\\sign", c = C, dir = "Interface\\", glass = "s-glass", layers = { { "s-back", a = 0.66 }, "clock" } }
    ok(not k.badge.shown and not k.title.shown and k.wait.pts[1][5] == W.wait, "no sign on one without") D.SetWall("s") waits = 0 D.Paint()
    ok(k.badge.shown and k.badge.tex == "Interface\\sign" and k.title.shown and k.title.text == "High Warlord" and k.badge.pts[1][5] >= k.title.pts[1][5] + W.badge.font and k.title.pts[1][5] >= k.wait.pts[1][5] + 15, "a sign, its word under it, what waits under both", k.title.text)
    D.lockSaid, D.lockSaidAt = "High Warlord", now D.Paint() ok(k.wait.text == "", "its name is not said twice", k.wait.text) waits = 3 D.lockSaid = nil D.Paint() ok(k.wait.text == "3 things waiting", "what waits is")
    D.Wall{ key = "s", name = "Grunt", badge = "Interface\\other", c = C, dir = "Interface\\", glass = "s-glass", layers = { { "s-back", a = 0.66 }, "clock" } } D.Paint() ok(k.badge.tex == "Interface\\other" and k.title.text == "Grunt", "the same key handed in again: drawn again", k.title.text)
    table.remove(D.walls) D.SetWall("a") D.Paint() ok(not k.badge.shown and not k.title.shown and k.wait.pts[1][5] == W.wait, "and gone with it")
  end
  -- seen in the studio's pictures (24 Dec): the 3D head's square corner beside the phone's round one, the date on two of the pop art heads
  do
    local cf = CreateFrame
    local head CreateFrame = function(kind, ...) local x = cf(kind, ...) if kind == "PlayerModel" then head = x end return x end
    D.Wall{ key = "me", name = "Me", c = C, dir = "Interface\\", glass = "g", face = true, layers = { { "a-back", a = 0.66 }, "clock" } } D.SetWall("me") D.Paint() CreateFrame = cf
    local R, B = T.DeckLook.BODY.screen, T.DeckLook.BODY.edge      -- (the screen's own corner, and how much black there is outside of it)
    local up = (k.face or head).pts[1][5]
    ok(up > 0 and R * R + (R - up) ^ 2 <= (R + B) ^ 2, "the head's square corners are behind the phone's black edge", up .. " / " .. B)
    D.Wall{ key = "pop", name = "Pop", c = C, pop = true, clock = "mid", dir = "Interface\\", glass = "g", layers = { "clock" } } D.SetWall("pop") D.Paint()
    local clash, heads = nil, 0
    local top = -k.date.pts[1][5] local foot = top + 13 + 2 + (k.time.size or 0)
    for i = 2, 8, 2 do
      local p = k.pics[i] local y, s = -p.pts[1][5], p.h
      heads = heads + 1
      if y - s / 2 < foot and y + s / 2 > top then clash = i end
      if y - s / 2 < 40 or y + s / 2 > D.H - 26 then clash = i .. " off" end
    end
    ok(heads == 4 and not clash, "pop art: no head under the date or the clock, the pill or the bar", tostring(clash) .. " " .. top .. "-" .. foot)
    table.remove(D.walls) table.remove(D.walls) D.SetWall("a") D.Paint()
  end
  -- your race stands in front
  local ur, us, race, sex = _G.UnitRace, _G.UnitSex, "Troll", 2
  _G.UnitRace, _G.UnitSex = function() return race, race end, function() return sex end
  local function front(r, s) race, sex = r, s k.is = nil D.Paint() return k.pics[2].tex end
  ok(front("Troll", 3) == "Interface\\a-troll" and front("Orc", 3) == "Interface\\a-orc-f" and front("Orc", 2) == "Interface\\a-front", "a front painted for your race, for a woman of it, else the first one")
  _G.UnitRace, _G.UnitSex = ur, us
  -- open again
  f.scripts.OnUpdate(f, 0.01)
  k.scripts.OnClick(k, "LeftButton")
  ok(not D.Locked() and not D.Mine().locked and D.page == "BiSWall:p" and D.defs["BiSWall:p"].tab == 2, "a click opens it where you were, on the tab you were on", D.page)
  local big = find("big") ok(big and big.alpha < 0.05 and big.pts[1][5] < -big.at[3] - W.rise * 0.9 and k.shown, "what was there comes up from under", big and big.alpha)
  beat(0.25) ok(big.alpha > 0 and big.alpha < 1 and k.alpha < 0.5, "on its way", big.alpha .. " " .. k.alpha) D.Paint() ok(big.alpha < 1, "painted on the way: still on its way", big.alpha)
  beat(0.6) local wrong = 0 for _, w in ipairs(f.pieces) do if w.shown and (w.alpha ~= 1 or w.pts[1][4] ~= w.at[2] or w.pts[1][5] ~= -w.at[3]) then wrong = wrong + 1 end end
  ok(wrong == 0 and not k.shown and not D.lockRun, "all of it stands where it belongs, the picture is gone", wrong)
  -- (the game stutters: one long frame from the middle to the end)
  D.Lock() beat(1) D.Unlock() beat(0.15) now = now + 1 f.scripts.OnUpdate(f, 1) wrong = 0 for _, w in ipairs(f.pieces) do if w.shown and (w.alpha ~= 1 or w.pts[1][5] ~= -w.at[3]) then wrong = wrong + 1 end end ok(wrong == 0 and not D.lockRun, "one long frame: everything stands where it belongs", wrong)
  -- (a fight on the way: at once)
  D.Lock() beat(1) D.Paint() ok(not f.corner:IsShown(), "locked: no corner to pull") D.Unlock() beat(1) D.Paint() ok(f.corner:IsShown(), "open again: there")
  D.Lock() beat(1) D.Unlock() beat(0.1) D.Fight(true) beat(0.1) wrong = 0 for _, w in ipairs(f.pieces) do if w.shown and w.alpha ~= 1 then wrong = wrong + 1 end end ok(wrong == 0 and not D.lockRun and not k.shown, "a fight on the way: it is there at once", wrong)
  ok(D.Lock() and D.Locked() and D.LockOpen() == false, "in a fight it locks too") D.Unlock() D.Fight(false)
  D.Lock() beat(1) D.Fight(true) ok(k.mouse ~= false, "locked, in a fight") k.scripts.OnClick(k, "LeftButton") ok(not D.Locked(), "a click opens it") D.Fight(false) D.Lock() beat(1)
  -- something opens an app: open
  D.Open("BiSWall:p") ok(not D.Locked() and not k.shown and D.Showing("BiSWall:p") and find("big").alpha == 1, "an app that is opened opens the phone, at once")
  D.Lock() beat(1) D.PadBack() ok(not D.Locked(), "the pad's B opens") beat(1)
  D.Lock() beat(1) click(home()) ok(not D.Locked(), "so does the bar") beat(1)
  -- one click too many: a third does not open what the second locked, a second does not take the opened phone home
  D.Open("BiSWall:p") D.Paint() click(home()) now = now + 0.1 click(home()) ok(D.Locked(), "two lock it") now = now + 0.1 click(home()) ok(D.Locked(), "a third one from the old habit: still locked")
  k.scripts.OnClick(k, "LeftButton") ok(D.Locked(), "on the picture too") beat(W.tap + 0.05) click(home()) ok(not D.Locked() and D.page == "BiSWall:p", "a click of its own opens it, where you were", D.page)
  now = now + 0.1 click(home()) now = now + 0.1 click(home()) ok(D.page == "BiSWall:p" and not D.Locked(), "opened with two or three: it stays where you were", D.page)
  beat(W.tap + 0.05) click(home()) ok(D.page == "home", "after that the bar is home again", D.page) beat(1) D.Open("BiSWall:p") D.Paint()
  D.Close() D.Lock() ok(f.shown and D.Locked(), "locked while it was shut: it shows") D.Unlock(true)
  -- the look: its colours, its ground, the panes
  ok(not (f.glass and f.glass.on), "another look: no glass") D.SetTheme("wall") D.Paint()
  local g = f.glass ok(g and g.on and g[1].tex == "Interface\\a-glass" and g[1].shown and not g[2].shown, "the wallpaper soft behind the words", g and g[1].tex)
  ok(D.Theme().hex.fill == "ffb25c" and find("big").bg.a == 1 and find("tab", 2).bg.a == D.Shape().pane.tabOn[1], "the button is the wallpaper's bright colour, the rest a pane it shows through", find("tab", 2).bg.a)
  D.SetWall("b") D.Paint() ok(D.Theme().hex.fill == "ffb24d" and g[1].tex == "Interface\\b-glass", "another wallpaper: its colours, its glass")
  D.SetLook("mode", "light") D.Paint() ok(g[2].shown and find("tab", 2).bg.a == D.Shape().pane.tabOn[2] and D.Theme().hex.ink ~= "ffffff", "by day a veil over it, dark words")
  D.SetLook("clear", true) D.Paint() ok(not g.on and not g[1].shown and find("tab", 2).bg.a == 1, "high contrast: no picture, solid grounds") D.SetLook("clear", nil) D.SetLook("mode", "dark")
  for _, w in ipairs(D.walls) do
    for _, day in ipairs({ false, true }) do
      local h, low = T.DeckLook.WallHex(w.c, day), 99
      for _, ink in ipairs({ "ink", "ink2", "dim", "accent", "good", "green", "gold", "warn", "red", "uncommon", "rare", "epic" }) do for _, on in ipairs({ "ground", "card", "sunken" }) do low = math.min(low, T.DeckLook.Contrast(h[ink], h[on])) end end
      ok(low >= 4.5 and T.DeckLook.Contrast(h.ink, h.ground) >= 7 and T.DeckLook.Contrast(h.onFill, h.fill) >= 4.5, w.name .. (day and " by day" or "") .. ": every word can be read", low)
    end
  end
  -- it stands: nothing more is made or asked
  D.Paint() local m0 = #made D.Paint() D.Lock() beat(1) D.Unlock() beat(1) local m1 = #made D.Lock() beat(1) D.Unlock() beat(1) ok(#made == m1 and m1 >= m0, "locked and opened again: nothing new is made", #made - m1)
  D.Lock() D.locked = nil fire("PLAYER_LOGIN") ok(D.Locked(), "locked before a /reload: still") D.Unlock(true)
  D.SetWall("a") D.NotifyCount = notes D.walls, D.wallIs = {}, nil T.DeckLook.wall = nil D.SetTheme("dark") D.SetLook("mode", nil) D.defs["BiSWall:p"], D.sorted = nil, nil D.page = "home" D.Paint() _G.GetTime = keepT
end
-- FIRST HOW IT LOOKS (25 Dec 2026, Arn: "have them select a theme wallpaper at onboard like store")
do
    local keepNew2, shop2, page2, size2 = D.StoreNew, D.Mine().shop, D.page, { D.W, D.H }
    local function row(s) for i = 1, count("row") do local x = find("row", i) if x.a.text == s then return x end end end
    local function seg(s) for i = 1, count("seg") do local x = find("seg", i) if x.a.text == s then return x end end end
    D.StoreNew = function() return true, 0 end D.Mine().shop = nil D.Unlock(true) D.fight = nil D.Show()
    local keepWalls, theme, mode, wall = D.walls, D.Store().theme, D.Store().mode, D.Store().wall
    D.walls = {} D.wallIs = nil
    for i = 1, 6 do D.walls[i] = { key = "w" .. i, name = "Wall " .. i, c = { "2a1538", "743262", "ffb45e" }, glass = "g" .. i, small = "s" .. i, layers = { { "g" .. i, a = 0.6, d = 3 } }, got = function() return i ~= 2 end } end
    D.SetTheme("glass") D.SetLook("mode", "dark") D.Size(260, 462)
    D.page = "home" D.Dirty(true) click(find("big"))
    ok(D.page == D.STORE and find("title").a.text == "Your look" and find("kicker").a.text:upper() == "1 OF 2" and find("big").a.text == "NEXT" and count("tab") == 0, "GET APPS: first how it looks", find("title").a.text)
    local g = D.wallFew
    ok(g and g:IsShown() and #g.cells == 4 and g.cells[4].shown and g.cells[1].x.w.key == "w1" and g.cells[2].x.w.key == "w3", "four that are yours, as small phones")
    ok(find("text").a.text == "1 more are earned by playing.", "and how many are earned", find("text").a.text)
    ok(seg("Glass").lit and seg("Cards") and seg("Quiet") and seg("Wallpaper") and seg("Light") and seg("Dark").lit and seg("Auto"), "the looks and light or dark, the ones of the Look page")
    local hero = find("hero") local c1, c4 = g.cells[1], g.cells[4]
    ok(g.parent == hero and c1.w * 4 + 24 <= hero.w and c1.h <= hero.h and c1.w >= 40 and c1.pts[1][4] >= 3 and c4.pts[1][4] + c4.w <= hero.w - 3, "they fit in their place", c1.w .. " x " .. c1.h .. " in " .. hero.w .. " x " .. hero.h)
    ok(not c1.ring.shown, "Glass: none of them is lit")
    c4.scripts.OnClick(c4, "LeftButton") D.Paint()
    ok(D.Theme().key == "wall" and D.WallNow().key == "w5" and c4.ring.shown and seg("Wallpaper").lit, "a press: the phone wears it", D.Theme().key)
    c1.scripts.OnClick(c1, "RightButton") ok(D.WallNow().key == "w5", "the right button does nothing here")
    click(seg("Quiet")) ok(D.Theme().key == "quiet" and D.WallNow().key == "w5" and not c4.ring.shown, "another look: the wallpaper stays for the locked phone")
    D.SetWall("w6") D.Dirty(true) D.Paint() ok(g.cells[4].x.w.key == "w6", "the one that is on is always among them")
    D.fight = true c1.scripts.OnClick(c1, "LeftButton") ok(D.WallNow().key == "w6", "nothing in a fight") D.fight = nil D.Paint()
    for _, z in ipairs({ { 220, 300 }, { 300, 620 }, { 400, 760 } }) do for _, t in ipairs({ "glass", "cards", "quiet", "wall", "dark" }) do D.SetTheme(t) D.Size(z[1], z[2]) D.Paint() ok(find("big") and find("title"), "step 1 at " .. z[1] .. " " .. t) end end
    D.SetTheme("glass") D.Size(300, 620)
    local pad = T.PadOn T.PadOn = function() return true end D.Dirty(true) D.Paint() ok(row("Wall 1") and row("Wall 6"), "a gamepad: their names") click(row("Wall 3")) ok(D.WallNow().key == "w3" and row("Wall 3").b.text == "ON", "and a press on one") T.PadOn = pad D.Dirty(true) D.Paint()
    click(find("big")) ok(find("title").a.text == "Your phone" and find("kicker").a.text:upper() == "2 OF 2" and not g:IsShown(), "NEXT: who you are", find("title").a.text)
    click(find("back")) ok(find("title").a.text == "Your look" and g:IsShown(), "back: the look again") click(find("big"))
    D.StoreEnd() ok(D.page == "home") click(find("big")) ok(find("title").a.text == "Your phone", "left and come again: not asked twice")
    D.walls, D.wallIs = keepWalls, nil D.SetLook("mode", mode) D.SetTheme(theme or "dark") D.Store().wall = wall
    D.StoreNew, D.Mine().shop = keepNew2, shop2 D.StoreEnd() D.page = page2 D.Size(size2[1], size2[2]) D.Paint()
end

-- GOING AFK LOCKS IT (24 Dec 2026)
do
  local keepA, afk = _G.UnitIsAFK, false
  _G.UnitIsAFK = function(u) if u ~= "player" then error("UnitIsAFK", 2) end return afk end
  local ev = D.awayEvents
  local function flags(v) afk = v ev.scripts.OnEvent(ev, "PLAYER_FLAGS_CHANGED", "player") end
  ok(ev.events.PLAYER_FLAGS_CHANGED == "player" and ev.events.PLAYER_REGEN_ENABLED, "it hears you go")
  D.Wall{ key = "z", name = "Z", c = { "101010", "804020", "ffb25c" }, dir = "Interface\\", glass = "z", layers = { { "z", a = 0.66 } } }
  D.SetTheme("dark") D.page = "home" D.Show()
  flags(true) ok(D.Locked(), "AFK: locked")
  D.Unlock(true) flags(true) ok(not D.Locked(), "opened while away: it stays open")
  flags(false) ok(not D.Locked(), "back: as it is") flags(true) ok(D.Locked(), "the next time: locked again") flags(false) ok(D.Locked(), "coming back opens nothing") D.Unlock(true)
  D.Fold() flags(true) ok(D.foot.shown and not D.frame.shown and not D.Locked(), "a folded one stays folded") flags(false)
  D.Close() flags(true) ok(not D.frame.shown and not D.Locked(), "a shut one stays shut") flags(false) D.Show()
  D.Fight(true) flags(true) ok(not D.Locked(), "not in a fight") D.Fight(false) ev.scripts.OnEvent(ev, "PLAYER_REGEN_ENABLED") ok(D.Locked(), "after it, still away") flags(false) D.Unlock(true)
  D.Store().sw.away = false flags(true) ok(not D.Locked(), "switched off: never") D.Store().sw.away = nil flags(false)
  _G.UnitIsAFK = nil ok(pcall(D.AwayLook) and not D.Locked(), "a game without the question: nothing") _G.UnitIsAFK = keepA
  D.walls, D.wallIs = {}, nil T.DeckLook.wall = nil D.Paint()
end

-- WHAT GOES ON, IN THE PILL (DeckLive.lua, 24 Dec 2026)
do
  local keepT, t = _G.GetTime, 9000
  _G.GetTime = function() return t end
  local notes, waits = D.NotifyCount, 0
  D.NotifyCount = function() return waits end
  assert(loadfile("DeckLive.lua"))()
  local L, R = D.LIVE, D.RING
  local function pass(s) while s > 1e-6 do local d = math.min(s, 0.05) t = t + d s = s - d if D.liveBeat and D.liveBeat.shown then D.liveBeat.scripts.OnUpdate(D.liveBeat, d) end end end
  local function near(a, b) return math.abs(a - b) < 0.01 end
  local opened, rad, left, asked = 0, 0.5, "98 yd", 0
  D.Register{ owner = "BiSLive", key = "nav", name = "Nav", order = 3, page = { rows = function() return { { text = "x" } } end } }
  D.Register{ owner = "BiSLive", key = "dead", name = "Recap", order = 3, page = { rows = function() return { { text = "x" } } end } }
  local trip = { id = "trip", order = 20, app = "BiSLive:nav", look = function() asked = asked + 1 return left and { word = left, sub = "Mailbox", turn = function() return rad end, arrow = "Interface\\Arrow" } end }
  D.ringLine, D.ring, D.listOpen = {}, nil, nil D.RingMove()
  D.Store().ring = D.Store().ring or {} local kept = D.Store().ring.spot D.Store().ring.spot = nil
  D.SetTheme("glass") D.page = "home" D.Close()
  ok(D.liveFrame == nil and D.LiveNow() == nil and D.Live({ id = "x" }) == nil and D.Live("x") == nil and D.liveBeat == nil, "nothing goes on: no frame, no beat; no words: refused")
  ok(D.Live(trip) == true and D.liveBeat.shown, "a trip starts") pass(0.05)
  local f = D.liveFrame
  f.a.GetStringWidth = function(self) return #(self.text or "") * self.size * 0.55 end f.a.GetUnboundedStringWidth = f.a.GetStringWidth f.b.GetStringWidth, f.b.GetUnboundedStringWidth = f.a.GetStringWidth, f.a.GetStringWidth
  D.LivePaint()
  ok(f.shown and D.LiveNow() == "trip" and f.parent == UIParent and f.pts[1][1] == "TOP" and f.pts[1][5] == R.TOP, "the phone shut: at the top of the screen, where the cards come", f.pts[1][5])
  ok(f.w < f.w1 * 0.7 and f.a.alpha < 1, "it grows out of a dot", f.w) pass(0.4) ok(f.w == f.w1 and f.w > 90 and f.w <= L.most and f.h == L.h and f.a.alpha == 1, "and stands", f.w)
  ok(f.a.text == "98 yd" and f.b.text == "Mailbox" and f.pic.shown and f.pic.tex == "Interface\\Arrow", "how far, to what, the arrow", f.a.text .. " " .. f.b.text)
  local function at(s) return s.pts[1][4] end
  ok(at(f.pic) >= 8 and at(f.a) >= at(f.pic) + L.pic and at(f.b) >= at(f.a) + f.a:GetStringWidth() + 4 and at(f.b) + f.b:GetStringWidth() <= f.w - 8, "side by side, nothing on anything", at(f.b))
  local turned f.pic.SetRotation = function(_, r) if type(r) ~= "number" then error("SetRotation", 2) end turned = r end
  rad = 1 pass(0.1) ok(turned == 1 and f.pic.alpha == 1, "it turns with you", turned) turned = nil pass(0.5) ok(turned == nil, "the same way: not written again") rad = nil pass(0.1) ok(f.pic.alpha < 1, "no way known: faint") rad = 0.5
  left = "97 yd" pass(0.3) ok(f.a.text == "97 yd", "nearer", f.a.text)
  left = ("a very long name "):rep(6) pass(0.7) ok(f.w <= L.most and at(f.a) + math.min(f.a.w or 999, f.a:GetStringWidth()) <= f.w, "long words stay inside", f.w) left = "98 yd" pass(0.7)
  if Cost and Cost.Count then
    local b, tick = D.liveBeat, D.liveBeat.scripts.OnUpdate
    local nc = Cost.Count(function() for _ = 1, 60 do t = t + 1 / 60 rad = rad + 0.01 tick(b, 1 / 60) end end)
    ok(nc <= 700, "BUDGET: a second of a trip, turning all the time", nc)
  end
  -- its app in front of you
  D.Open("BiSLive:nav") D.LivePaint() ok(not f.shown and D.LiveNow() == nil and D.liveBeat.shown, "its app in front: nothing to add")
  -- on the phone: in the phone's own pill
  D.page = "home" D.Paint() pass(0.3)
  local p = D.pillAt
  ok(f.shown and f.parent == D.frame and f.pts[1][3] == "TOPLEFT" and near(f.pts[1][4], p.x) and near(f.pts[1][5], -p.y) and f.w == p.w and f.h == p.h, "on the phone: on its pill, as big as that", f.w)
  ok(f.mouse == true and f.a.text == "98 yd" and f.b.text == "" and f.a.alpha == 1, "only how far, and it can be clicked", f.a.text)
  ok(at(f.pic) >= 2 and at(f.a) + math.min(f.a.w or 999, f.a:GetStringWidth()) <= f.w, "it fits in", at(f.a))
  waits = 3 pass(0.3) ok(f.dot.shown and at(f.dot) + 6 <= at(f.pic) and at(f.a) + math.min(f.a.w or 999, f.a:GetStringWidth()) <= f.w, "something waits too: the red light beside it", at(f.dot)) waits = 0 pass(0.3) ok(not f.dot.shown, "and off")
  D.Live(trip) pass(0.1) ok(f.shown, "handed in again: the same one")
  -- a card, the list: it steps aside
  waits = 1 ok(D.Ring{ id = "r", kind = "k9", title = "Scholomance", secs = 10 } == true and not f.shown, "a card grows there: it steps aside") D.RingDrop("r") for _ = 1, 10 do t = t + 0.05 if D.ringFrame.shown then D.ringFrame.scripts.OnUpdate(D.ringFrame, 0.05) end end pass(0.3) ok(f.shown, "gone: back")
  D.List(true) ok(not f.shown, "the list too") D.List(false) for _ = 1, 10 do t = t + 0.05 if D.ringFrame.shown then D.ringFrame.scripts.OnUpdate(D.ringFrame, 0.05) end end pass(0.3) ok(f.shown, "and back") waits = 0
  -- folded: under the header
  D.Fold() pass(0.4) ok(f.shown and f.pts[1][2] == D.foot and f.mouse == true and f.b.text == "Mailbox", "folded: under the header, all its words", f.b.text)
  local hc = D.HeadCard D.HeadCard = function() return { def = D.defs["BiSLive:nav"], lines = {} } end pass(0.3) ok(not f.shown, "the header says it already: not twice") D.HeadCard = hc
  D.Close() pass(0.4)
  -- dragged
  f.GetCenter = function() return 700 end f.GetTop = function() return 900 end f.GetLeft = function() return 600 end
  local ux, uy = UIParent.GetCenter, UIParent.GetTop UIParent.GetCenter = function() return 960 end UIParent.GetTop = function() return 1350 end
  f.scripts.OnDragStart(f) ok(f.isMoving, "it can be dragged") f.scripts.OnDragStop(f) ok(not f.isMoving and D.Store().ring.spot and near(D.Store().ring.spot[2] < 0 and 1 or 0, 1) and near(f.pts[1][4], D.Store().ring.spot[1]), "and stays there, the cards with it", f.pts[1][4]) D.Store().ring.spot = nil UIParent.GetCenter, UIParent.GetTop = ux, uy f.host = nil D.LivePaint()
  -- clicks
  local r0 = f.w click(f) ok(D.Showing("BiSLive:nav") and not f.shown, "a click opens its app") D.Close() pass(0.4)
  trip.open = function() opened = opened + 1 end click(f) ok(opened == 1, "or what it says")
  f.scripts.OnClick(f, "RightButton") ok(not f.shown and D.LiveNow() == nil, "right-click: put away") pass(1) D.Live(trip) pass(0.3) ok(not f.shown, "and it stays away until it is over") D.LiveDone("trip") ok(not D.liveBeat.shown and not next(D.lives), "over: nothing runs") D.Live(trip) pass(0.3) ok(f.shown, "the next one shows")
  D.Off(true) pass(0.3) ok(not f.shown and not D.liveBeat.shown, "the phone switched off: no pill of it, nothing asked") D.Off(false) pass(0.3) ok(f.shown and D.LiveNow() == "trip", "on again: it still goes on")
  -- two of them
  local boat = "0:58"
  D.Live{ id = "ride", order = 10, app = "BiSLive:rides", look = function() return boat and { word = "Undercity", sub = boat, pic = "Interface\\boat" } end } pass(0.3) ok(D.LiveNow() == "trip", "the higher one")
  left = nil pass(0.4) ok(D.LiveNow() == "ride" and f.a.text == "Undercity" and f.pic.tex == "Interface\\boat" and turned ~= nil, "it has nothing to say: the other", f.a.text) left = "98 yd" pass(0.3) ok(D.LiveNow() == "trip", "and back") D.LiveDone("ride")
  -- a last word
  D.LiveDone("trip", { word = "There", sub = "Mailbox", ink = "good" }) ok(f.shown and f.a.text == "There" and f.mouse == false and not f.pic.shown, "over: it says so for a moment", f.a.text) opened = 0 click(f) ok(opened == 0, "nothing to click") pass(L.last + 0.4) ok(not f.shown and not next(D.lives) and not D.liveBeat.shown, "then it goes, and nothing runs")
  -- a fight
  D.Live(trip) pass(0.3) local ic, dg = _G.InCombatLockdown, _G.UnitIsDeadOrGhost local lies = false _G.UnitIsDeadOrGhost = function() return lies end
  D.Fight(true) pass(0.3) ok(f.shown and f.mouse ~= false, "in a fight it stays") opened = 0 click(f) ok(opened == 1, "and can be pressed")
  D.Live{ id = "death", order = 30, dead = true, app = "BiSLive:dead", look = function() return lies and { word = "Hogger", sub = "1,234", ink = "red" } or nil end } lies = true pass(0.3)
  ok(D.LiveNow() == "death" and f.mouse == true, "you died in it: this one can be clicked") click(f) ok(D.Showing("BiSLive:dead"), "and opens")
  D.Fight(false) D.page = "home" D.Paint() pass(0.3) ok(D.LiveNow() == "death" and f.mouse == true and f.parent == D.frame, "on the phone's own pill too") f.scripts.OnClick(f, "RightButton") pass(0.3) ok(D.LiveNow() == "trip" and f.mouse == true, "put away: the trip again")
  opened = 0 click(f) ok(opened == 1, "a click on the phone's own pill: its app (Arn: \"click pill open app pls\")") D.page = "home" D.Paint() pass(0.3)
  D.LiveDone("death") lies = false
  D.SetTheme("dark") D.Paint() pass(0.3) ok(not D.pillAt and f.shown and f.parent == D.frame and f.w == R.PILL_W and near(f.pts[1][4], D.W / 2), "a look without a pill: at the top of the phone all the same", f.w)
  -- a broken one never takes the phone along
  D.Live{ id = "bad", order = 99, look = function() error("x") end } ok(pcall(D.LiveTick, 1) and D.LiveNow() == "trip", "one that breaks: skipped") D.LiveDone("bad")
  asked = 0 pass(1) ok(asked <= 6, "asked a few times a second, not each frame", asked)
  local m0 = #made for _ = 1, 30 do D.LivePaint() end ok(#made == m0, "nothing new is made") D.LiveDone("trip") ok(not f.shown and D.LiveDone("trip") == false, "gone")
  _G.InCombatLockdown, _G.UnitIsDeadOrGhost = ic, dg D.NotifyCount = notes D.Store().ring.spot = kept
  for _, k in ipairs({ "BiSLive:nav", "BiSLive:dead" }) do D.defs[k] = nil end D.sorted = nil D.page = "home" D.Paint() _G.GetTime = keepT
end

-- SOMEBODY ON THE LINE: THE PILL STAYS WIDE (DeckTalk.lua, 24 Dec 2026)
do
  print("== a call in the pill, the green telephone, who listens to the notes")
  local keepT, t = _G.GetTime, 12000
  _G.GetTime = function() return t end
  local ic = _G.InCombatLockdown
  assert(loadfile("DeckTalk.lua"))()
  local L, R = D.TALK, D.RING
  local function pass(s) while s > 1e-6 do local d = math.min(s, 0.05) t = t + d s = s - d if D.talkBeat and D.talkBeat.shown then D.talkBeat.scripts.OnUpdate(D.talkBeat, d) end if D.ringFrame and D.ringFrame.shown then D.ringFrame.scripts.OnUpdate(D.ringFrame, d) end end end
  local function near(a, b) return math.abs(a - b) < 0.01 end
  D.Register{ owner = "BiSTalk", key = "a", name = "Alpha", order = 3, page = { title = function() return "Alpha" end, rows = function() return { { text = "x", tel = true, verb = "CALL", act = { fn = function() end } }, { text = "y", verb = "GO", act = { fn = function() end } } } end,
    keys = function() return { { word = "CALL", tel = true, fn = function() end }, { word = "INVITE", fn = function() end } } end } }
  D.ringLine, D.ring, D.listOpen = {}, nil, nil
  D.Store().ring = D.Store().ring or {} local kept = D.Store().ring.spot D.Store().ring.spot = nil
  D.Unlock(true) D.fight = nil D.SetTheme("glass") D.Show() D.page = "BiSTalk:a" D.Paint()
  local f0 = D.frame
  local function title() for _, w in ipairs(f0.pieces) do if w.shown and w.kind == "title" then return w.at[3] end end end
  local y0 = title()
  local muted, hung, secs = true, 0, 42
  local o = { name = "Totemguy", letter = "T", sub = function() return ("0:%02d"):format(secs), "ink2" end, key = function() return muted and "UNMUTE" or "MUTE" end, press = function() muted = not muted end, hang = function() hung = hung + 1 end }
  ok(D.TalkRoom() == nil and not D.TalkUp() and D.TalkDone() == false and D.talkFrame == nil, "nobody on the line: nothing at all")
  ok(D.Talk({ name = "x" }) == nil and D.Talk("x") == nil and D.Talk({ hang = print }) == nil and D.talk == nil, "no name, no way to hang up: refused")
  ok(D.Talk(o) == true and D.TalkUp(), "somebody is on the line") D.Paint()
  local f = D.talkFrame
  ok(f.parent == D.frame and f.w >= R.LEAST_W and f.w <= D.W - 4 and f.h == L.h and near(f.pts[1][4], D.pillAt.x) and near(f.pts[1][5], -D.pillAt.y), "on the phone: from its pill, nearly as wide as it", f.w)
  ok(f.a.said == "Totemguy" and f.b.said == "0:42" and f.key.a.said == "UNMUTE" and f.key.shown and #f.hang.lines == 5, "who, how long, the microphone, the telephone", f.b.said)
  ok(f.hang:GetFrameLevel() > f:GetFrameLevel() and f.key:GetFrameLevel() > f:GetFrameLevel() and f:GetFrameLevel() > D.frame:GetFrameLevel(), "its keys stand over its ground")
  ok(title() >= D.pillAt.y + L.h and title() - y0 == D.TalkRoom(), "the page begins under it", title())
  ok(L.pad + L.pic + 8 + f.a.w + 8 + L.key + 6 + L.btn + L.pad <= f.w + 0.01, "nothing on anything", f.a.w)
  click(f.key) click(f.hang) ok(muted and hung == 0, "a key does nothing in the first moment") pass(0.6)
  click(f.key) ok(not muted and f.key.a.said == "MUTE", "MUTE / UNMUTE says what it does next", f.key.a.said) secs = 43 pass(0.3) ok(f.b.said == "0:43", "the time goes on", f.b.said)
  o.name = ("Averylongname "):rep(4) D.TalkPaint() ok(f.a.w <= f.w - 130, "a long name stays in its room") o.name = "Totemguy"
  -- a fight: it stays, both keys work, the rest lets the mouse through
  D.fight = true _G.InCombatLockdown = function() return true end pass(0.3) ok(D.TalkUp() and f.mouse ~= false, "a fight: it stays")
  click(f.hang) ok(hung == 1, "hanging up never waits for a fight to end") D.fight = nil _G.InCombatLockdown = ic pass(0.3)
  -- a card and the list go in front
  ok(D.Ring{ id = "r9", kind = "k9", title = "Scholomance", secs = 10 } == true, "a card") pass(0.3) ok(not f.shown, "steps in front of it") local yr = title() D.Paint() ok(title() == yr, "and the page does not jump") D.RingDrop("r9") pass(1) ok(f.shown, "gone: the call again")
  D.List(true) pass(0.3) ok(not f.shown, "the list too") D.List(false) pass(1) ok(f.shown, "and back")
  -- what goes on (DeckLive) waits
  D.Live{ id = "tt", order = 1, look = function() return { word = "98 yd" } end } if D.liveBeat then D.liveBeat.scripts.OnUpdate(D.liveBeat, 1) end ok(D.LiveNow() == nil, "a trip steps aside for a call") D.LiveDone("tt")
  -- folded, shut
  D.Fold() pass(0.3) ok(f.shown and f.pts[1][2] == D.foot and f.w == L.w and f.mouse, "folded: under the header") ok(D.TalkRoom() == nil, "no room asked for")
  D.Close() pass(0.3) ok(f.shown and f.parent == _G.UIParent and f.pts[1][5] == R.TOP, "the phone shut: at the top of the screen", f.pts[1][5])
  D.Show() pass(0.3) ok(f.parent == D.frame, "open again: back on it")
  D.SetTheme("dark") D.Paint() pass(0.3) ok(f.shown and title() >= 3 + L.h, "a look without a pill: the page under it too", title()) D.SetTheme("glass") D.Paint() pass(0.3)
  o.key = function() return nil end pass(0.3) ok(not f.key.shown, "no voice: no microphone key")
  o.sub = function() error("x") end ok(pcall(D.TalkTick, 1) and f.b.said == "", "one that breaks takes nothing along")
  local m0 = #made for _ = 1, 30 do D.TalkPaint() end ok(#made == m0, "nothing new is made")
  if Cost and Cost.Count then
    o.sub = function() return "1:00" end pass(0.3)
    local nc = Cost.Count(function() for _ = 1, 60 do t = t + 1 / 60 D.talkBeat.scripts.OnUpdate(D.talkBeat, 1 / 60) end end)
    ok(nc <= 400, "BUDGET: a second of a call", nc)
  end
  ok(D.TalkDone() and not f.shown and not D.talkBeat.shown, "hung up: gone, nothing runs") D.Paint() ok(title() == y0, "the page is where it was", title())
  -- the green telephone, and it is gone from the piece when something else stands there
  local function tels() local n = 0 for _, w in ipairs(f0.pieces) do if w.shown and w.lines_ and w.lines_[1].shown and w.kind == "key" then n = n + 1 end if w.shown and w.vb and w.vb.shown and w.vb.lines_ and w.vb.lines_[1].shown then n = n + 100 end end return n end
  ok(tels() == 101, "a telephone on the key and one on the row, none on the others", tels()) D.page = "home" D.Paint() ok(tels() == 0, "none left behind", tels())
  -- beside the name: in every look, on the phone, as a window of each kind
  do
    local pressed, can = 0, true
    local def = D.defs["BiSTalk:a"]
    def.page.tel = function() return can and { fn = function() pressed = pressed + 1 end, tip = "Call Alpha" } or nil end
    def.page.kicker = function() return "Undercity" end def.page.keys = nil
    local function look(g, what)
      local by = {} for _, w in ipairs(g.pieces) do if w.shown then by[w.kind] = w end end
      local w, ti = by.tel, by.title
      ok(w and w.lines_ and w.lines_[1].shown and w.w == T.DECK_L.TEL and w.h == T.DECK_L.HIT and w.mouse, what .. ": the green telephone", w and w.w)
      if not w then return end
      ok(ti.at[2] + ti.w <= w.at[2] and ti.w >= 60, what .. ": the name beside it", ti.w)
      for k, o in pairs(by) do if o ~= w and k ~= "hero" then ok(o.at[2] >= w.at[2] + w.w - 0.01 or o.at[2] + o.w <= w.at[2] + 0.01 or o.at[3] >= w.at[3] + w.h - 0.01 or o.at[3] + o.h <= w.at[3] + 0.01, what .. ": not on it: " .. k) end end
      return w
    end
    for _, th in ipairs({ "glass", "cards", "quiet", "dark" }) do
      D.SetTheme(th) D.page = "BiSTalk:a" D.Paint()
      local w = look(f0, th) click(w)
    end
    ok(pressed == 4, "a press calls", pressed)
    can = false D.Paint() ok(tels() == 100, "nobody to ring: no telephone, the title as it was", tels()) can = true
    D.SetTheme("glass")
    for _, kind in ipairs({ "phone", "hug" }) do
      D.Store().outAs = D.Store().outAs or {} D.Store().outAs["BiSTalk:a"] = kind
      D.PopOut("BiSTalk:a")
      local win = D.winSurfs["BiSTalk:a"]
      if ok(win ~= nil, "out as " .. kind) ~= false and win then look(win.frame, "out as " .. kind) end
      D.WinClose("BiSTalk:a") D.page = "BiSTalk:a" D.Show()
    end
    def.page.tel = nil
  end
  -- who listens
  local heard = {}
  D.NoteTap(function(...) heard[#heard + 1] = { ... } end) D.NoteTap(function() error("x") end) local eh = _G.geterrorhandler _G.geterrorhandler = nil
  D.Kind{ key = "tapk", name = "Tap", level = "list" }
  D.Notify{ id = "t1", kind = "tapk", title = "One" } ok(#heard == 1 and heard[1][1] == "note" and heard[1][2].title == "One", "a note: told", #heard)
  D.NotifyDone("t1") ok(#heard == 2 and heard[2][1] == "done" and heard[2][2] == "t1" and heard[2][3] == nil, "over: told")
  D.Notify{ id = "t2", kind = "tapk", title = "Two" } D.NotifyDone("t2", "away") ok(heard[4][3] == "away", "put away: told how") D.NotifyDone("nobody") ok(#heard == 4, "one that is not there: nothing")
  D.noteTaps = {} _G.geterrorhandler = eh
  D.defs["BiSTalk:a"] = nil D.sorted = nil D.kinds.tapk = nil D.Store().ring.spot = kept D.page = "home" D.Paint() _G.GetTime = keepT
end

-- THE SIZE CAN BE CHANGED, NOTHING STANDS BETWEEN ITS LAYERS (24 Dec 2026, Arn: "why are the phones different sizes") -------------------------------------
do
  print("== the size keys, the layers, no corner on a locked phone")
  local f, st = D.frame, D.Store()
  local function near(a, b) return math.abs(a - b) < 0.01 end
  local keepPos, keepScale = st.portrait and st.portrait.pos, st.scale
  D.Unlock(true) D.fight = nil st.scale = nil D.page = "switches" D.Size(260, 462) D.Show() D.Paint()
  local UP = _G.UIParent
  local uw, uh = UP.GetWidth, UP.GetHeight
  UP.GetWidth, UP.GetHeight = function() return 1600 end, function() return 900 end
  local function at(l, b) f.GetLeft, f.GetRight, f.GetBottom, f.GetTop = function() return l end, function() return l + D.W end, function() return b end, function() return b + D.H end end
  local function nudge(g, i) for _, w in ipairs(f.pieces) do if w.shown and w.kind == "nudge" and w.tip and (g == 1) == (w.tip:find("Everything") ~= nil) and (i == 1) == (w.a.text == "-") then return w end end end
  ok(nudge(1, 1) and nudge(1, 2) and nudge(2, 1) and nudge(2, 2), "SIZE and HEIGHT: a key less, a key more")
  at(10, 12) st.headPos = { "TOPLEFT", "BOTTOMLEFT", 100, 200 } st.ring = st.ring or {} local spot = st.ring.spot st.ring.spot = { 50, -20 }
  click(nudge(1, 1))
  local k = 1 / 0.95
  ok(st.scale == 0.95 and near(f.scale, 1.25 * 0.95) and find("slider", 1), "a key less = 5% smaller", tostring(st.scale) .. " " .. tostring(f.scale))
  local p = st.portrait.pos ok(p[1] == "BOTTOMLEFT" and near(p[3], 10 * k) and near(p[4], 12 * k), "at the bottom left: that corner stays", p[1] .. " " .. p[3] .. " " .. p[4])
  ok(near(st.headPos[3], 100 * k) and near(st.headPos[4], 200 * k) and near(st.ring.spot[1], 50 * k), "the header and the cards keep their places on the screen", st.headPos[3])
  at(1000, 400) click(nudge(1, 2)) p = st.portrait.pos
  ok(st.scale == nil and f.scale == D.SCALE and p[1] == "TOPRIGHT" and near(p[3], (1000 + D.W) * 0.95), "back to its normal size, from the other corner", p[1] .. " " .. p[3])
  for _ = 1, 60 do D.SetScale((st.scale or 1) + 0.05) end ok(st.scale == D.SCALES.most, "never over the most", st.scale)
  for _ = 1, 60 do D.SetScale((st.scale or 1) - 0.05) end ok(st.scale == D.SCALES.least, "never under the least", st.scale)
  D.fight = true ok(D.SetScale(1) ~= false and st.scale ~= D.SCALES.least, "in a fight too") D.fight = nil D.SetScale(1)
  -- ONE SIZE: dots of the screen, whatever the UI scale is
  local gps, ues = _G.GetPhysicalScreenSize, UP.GetEffectiveScale
  local high, ui = 1440, 768 / 1440
  _G.GetPhysicalScreenSize = function() return high * 16 / 9, high end UP.GetEffectiveScale = function() return ui end
  local function dots() return D.Scale() * ui * high / 768 end
  ok(near(D.Scale(), 1.25) and near(dots(), 1.25), "his main: as it was", D.Scale())
  ui = 0.64 ok(near(dots(), 1.25), "the other account: the same size on the screen", dots())
  ok(D.ScaleLook() and near(f.scale, D.Scale()) and not D.ScaleLook(), "the UI scale changed: the phone goes along, once", f.scale)
  ui = 1 D.fight = true ok(not D.ScaleLook(), "not in a fight") D.fight = nil D.OnEvent("PLAYER_UPDATE_RESTING") ok(near(f.scale, D.Scale()), "seen at the next rare event", f.scale)
  high = 1080 ok(near(dots(), 1.1), "a smaller screen: never under what can be read", dots())
  high = 2160 ok(near(dots(), 1.875), "a big one: the same share of it", dots())
  st.scale = 1.2 ok(near(dots(), 1.875 * 1.2), "your own SIZE on top", dots()) st.scale = nil
  high = nil _G.GetPhysicalScreenSize = function() end ok(D.Scale() == D.SCALE, "the screen not told: as before")
  _G.GetPhysicalScreenSize, UP.GetEffectiveScale = gps, ues D.Place()
  local h = D.H D.Paint() click(nudge(2, 1)) ok(D.H < h, "HEIGHT: shorter", D.H) D.Paint() click(nudge(2, 2)) ok(D.H == h, "and taller", D.H)
  ok(f.level == D.LEVEL and D.LEVEL >= 60, "its own block of layers", f.level)
  -- a class's name at night
  local LK = T.DeckLook
  local function con(r, g, b, on) return LK.Contrast(("%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)), on) end
  local r, g, b = LK.Readable(0, 0.44, 0.87, LK.WALL_LIT, true) ok(con(r, g, b, LK.WALL_LIT) >= 2.95 and b > r, "a shaman's blue on the wallpaper: lighter, still blue", con(r, g, b, LK.WALL_LIT))
  r, g, b = LK.Readable(1, 1, 1, LK.WALL_LIT, true) ok(r == 1 and g == 1 and b == 1, "white stays white")
  local keepC = _G.RAID_CLASS_COLORS _G.RAID_CLASS_COLORS = { SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
  D.SetTheme("wall") D.SetLook("mode", "dark") r = D.Kit.rgb("SHAMAN") ok(r > 0.2, "on the phone too", r)
  D.SetTheme("dark") D.SetLook("mode", nil) r = D.Kit.rgb("SHAMAN") ok(r == 0, "the phone from before: as it was", r)
  D.SetTheme("drive") r = D.Kit.rgb("SHAMAN") ok(r == 0, "Night drive too", r) D.SetTheme("dark")
  _G.RAID_CLASS_COLORS = keepC
  UP.GetWidth, UP.GetHeight = uw, uh f.GetLeft, f.GetRight, f.GetTop, f.GetBottom = nil, nil, nil, nil
  st.headPos, st.ring.spot, st.scale = nil, spot, keepScale st.portrait.pos = keepPos D.Place() D.page = "home" D.Paint()
end

-- A CLEANER LOOK (Deck MINOR 37, 24 Dec 2026, Arn: "no more jagged lines", "more cleaner look", "there is a lot of redundancy")
do
  local st, art, gps, ues, dots = D.Store(), D.ART, _G.GetPhysicalScreenSize, UIParent.GetEffectiveScale, nil
  local near = function(a, b) return math.abs(a - b) < 0.001 end
  st.sw, st.apps = {}, {} D.setFrom, D.setList, D.trail, D.page = {}, nil, {}, "home" D.SetTheme("dark") D.Show() D.Flip("portrait") D.Size(300, 620)
  _G.GetPhysicalScreenSize = function() return 3440, 1440 end UIParent.GetEffectiveScale = function() return 768 / 1440 end
  D.Rescale() D.Paint()
  ok(near(D.Dots(), 1.25), "dots in a unit", D.Dots())
  ok(near(D.Px(1) * 1.25, 1) and near(D.Px(2) * 1.25, 3) and near(D.Px(0.1) * 1.25, 1), "a thin line is whole dots, one at least", D.Px(1) .. " " .. D.Px(2))
  st.scale = 2 D.Rescale() ok(near(D.Dots(), 2.5) and near(D.Px(1) * 2.5, 3), "another SIZE: asked again", D.Dots()) st.scale = nil D.Rescale()
  -- the round picture just big enough
  ok(D.Disc(10) == D.DISC, "no pictures handed in: the game's")
  D.ART = { disc = { [8] = "d8", [16] = "d16", [32] = "d32" } }
  ok(D.Disc(6) == "d8" and D.Disc(6.5) == "d16" and D.Disc(20) == "d32" and D.Disc(90) == "d32", "the next above it, the biggest for more", D.Disc(6.5))
  local fr, side = CreateFrame("Frame"), 80
  fr.GetWidth, fr.GetHeight = function() return side end, function() return side end
  local rr = D.Rounded(fr, "BACKGROUND", 12) rr:Fit()
  ok(rr.c[1].tex == "d16" and rr.c[4].tex == "d16", "all four corners", rr.c[1].tex)
  side = 10 rr:Fit() ok(rr.c[1].tex == "d8", "smaller: a smaller one", rr.c[1].tex)
  D.ART = { wifi = "w", bed = "b", battery = "bat" }
  D.page = "home" D.Dirty(true) D.Paint()
  local s = find("status") ok(s and s.bits[12] and tostring(s.bits[12].tex):match("^w[0-3]$") and s.bits[6].tex == "bat" and not (s.bits[8] and s.bits[8].shown), "the signs are pictures", s and s.bits[12] and s.bits[12].tex)
  D.ART = art

  -- one SETTINGS, one way out to the old window
  local opened, on = 0, true
  local function app(key, tabs, setTab) D.Register{ owner = "BiSClean", key = key, name = "Clean " .. key, page = { settings = "BiSClean:" .. key, setTab = setTab, tabs = tabs and function() local t = {} for i, x in ipairs(tabs) do t[i] = x end return t end,
    rows = function() return { { text = "One", sub = "two lines", act = { word = ">", chip = true, fn = function() end } }, { text = "Two", verb = "FIND", act = { word = "FIND", chip = true, fn = function() end } }, { text = "Three", less = { fn = function() end }, more = { fn = function() end } } } end,
    keys = function() return { { word = "POP OUT", old = true, tip = "the old one", fn = function() opened = opened + 1 end }, { word = "GO", fn = function() end } } end } } end
  app("a", { "ONE", "TWO", "SETTINGS" }, true) app("b", { "ONE", "SETTINGS" }, true) app("c", { "ONE", "TWO" })
  D.page = "BiSClean:a" D.Dirty(true) D.Paint()
  ok(count("tab") == 3 and count("key") == 2, "no settings handed in: nothing is taken away", count("tab") .. " " .. count("key"))
  D.SettingsFrom("BiSClean", function() local o = {} for i, k in ipairs({ "a", "b" }) do o[i] = { key = k, name = "Clean " .. k, on = function() return on end, set = function(v) on = v end, rows = function() return { { text = "Loud", sw = true, flush = true } } end } end return o end)
  D.Dirty(true) D.Paint()
  ok(count("tab") == 2 and find("tab", 2).a.text == "TWO", "the SETTINGS tab is the word at the foot", count("tab"))
  ok(count("key") == 1 and find("key").a.text == "GO", "no second POP OUT", count("key"))
  D.defs["BiSClean:a"].tab = 2 D.Paint() click(find("gear"))
  ok(D.page == "set:BiSClean:a" and find("gear").a.text == "DONE", "SETTINGS in an app: that app's own", D.page)
  local big for i = 1, count("row") do local w = find("row", i) if w.a.text == "The big window" then big = w end end
  ok(big ~= nil, "the old window stands there") if big then click(big) end ok(opened == 1, "and opens", opened)
  click(find("gear")) ok(D.page == "BiSClean:a" and D.defs["BiSClean:a"].tab == 2, "DONE: back in the app, on its tab", D.page)
  click(find("gear")) click(find("back")) ok(D.page == "BiSClean:a", "back too", D.page)
  click(find("gear")) on = false D.Dirty(true) D.Paint() click(find("gear")) on = true ok(D.page == "BiSClean:a" or D.page == "settings" or D.page == "home", "switched off meanwhile: no error", D.page)
  D.page = "BiSClean:b" D.Dirty(true) D.Paint() ok(count("tab") == 0, "one tab left: none", count("tab"))
  D.page = "BiSClean:c" D.Dirty(true) D.Paint() ok(count("tab") == 2 and count("key") == 2, "an app without settings keeps what it has", count("tab"))
  click(find("gear")) ok(D.page == D.STORE and find("title").a.text == "Clean c", "its SETTINGS = its page in the store", D.page) D.setApp = "BiSClean:a"
  D.OpenSettings(nil) ok(D.setApp == nil, "asked for from outside: no app to go back to") D.page = "home"

  -- rows
  D.SetTheme("glass") D.SetLook("mode", "dark") D.page = "BiSClean:b" D.Dirty(true) D.Paint()
  local r1, r2, r3 = find("row", 1), find("row", 2), find("row", 3)
  ok(r1.a.pts[1][1] == "LEFT" and r1.a.pts[1][5] == D.PAIR and r1.c.pts[1][5] == -D.PAIR, "two lines stand together round the middle")
  ok(r1.v.text == ">" and r1.vb.bg.shown == false and r2.vb.bg.shown ~= false, "a plain > has no ground, a word has one")
  ok(r2.vb.pts[1][4] <= -6 and r2.vb.bg.rounded, "a round key, off the edge", r2.vb.pts[1][4])
  local src = io.open("DeckAct.lua"):read("*a") ok(src:find("or 1) + 2)", 1, true) and r2.vb.level == r2.level + 1, "what a press is doing lies over the round key", r2.vb.level)
  local l = find("less") ok(l and l.h * (l.scale or 1) <= 24.01 and l.h < r3.h + 0.01, "- and + are small keys, not blocks", l and l.h)
  D.SetTheme("dark") D.Paint() ok(find("row", 1).vb.bg.shown ~= false, "the looks from before keep their >")
  for _, k in ipairs({ "a", "b", "c" }) do D.defs["BiSClean:" .. k] = nil end
  D.setFrom, D.setList, D.setApp, D.page = {}, nil, nil, "home"
  _G.GetPhysicalScreenSize, UIParent.GetEffectiveScale = gps, ues D.Rescale() D.Paint()
end

-- LOGGING OUT SWITCHES THE PHONE OFF (DeckOff.lua, 24 Dec 2026, Arn: "a shutting down animation cancel if stop logging out")
do
  D.setFrom, D.setList, D.trail, D.page, D.fight = {}, nil, {}, "home", nil
  assert(loadfile("DeckOff.lua"))()
  local O, ev = D.POWER, D.offEvents
  local function say(e) ev.scripts.OnEvent(ev, e) end
  D.Close() say("PLAYER_CAMPING") ok(not D.offOn and not (D.frame and D.frame:IsShown()), "a shut phone stays shut")
  D.Register{ owner = "BiSOff", key = "a", name = "Off", page = { rows = function() return { { text = "x" } } end, big = function() return { word = "CAST", spell = "Windfury Weapon" } end } }
  D.Show() D.page = "BiSOff:a" D.Dirty(true) D.Paint()
  D.fight = true ok(D.PowerOff() == false, "not in a fight") D.fight = nil
  local cleared, keepC = nil, D.OverlayClear
  D.OverlayClear = function(o) cleared = o return keepC and keepC(o) end
  say("PLAYER_CAMPING")
  local k = D.frame.off
  ok(D.offOn and k and k.shown and k.alpha == 0 and cleared == D.mainSurf, "camping: it begins to go dark, its secure buttons away", k and k.alpha) D.OverlayClear = keepC
  ok(k.level > D.frame.level + 14 and k.level < D.LEVEL + 40, "over all of the phone, under its pulled-out windows", k.level)
  ok(k.bg.rounded and k.bg.radius == D.frame.bg.radius and k.word.text == O.word, "as round as the phone", k.bg.radius)
  local function pass(s) while s > 1e-6 and k.scripts.OnUpdate do local d = math.min(s, 0.05) s = s - d k.scripts.OnUpdate(k, d) end end
  pass(O.dark / 2) ok(k.alpha > 0.3 and k.alpha < 0.7, "half dark", k.alpha)
  pass(1) ok(k.alpha == 1 and k.top.alpha == 1, "dark, the ring turns", k.top.alpha)
  local function lit() local b, at = 0, nil for i, t in ipairs(k.dots) do local a = t.vc and t.vc[4] or t.a or 0 if a > b then b, at = a, i end end return at, b end
  local l = k.lit pass(O.turn / O.dots * 2) ok(k.lit ~= l, "it goes round", k.lit)
  -- stopped
  say("LOGOUT_CANCEL") ok(D.offOn and k.shown and k.out, "stopped: it wakes") pass(O.wake / 2) ok(k.alpha < 0.9 and k.alpha > 0.1, "on its way", k.alpha)
  say("LOGOUT_CANCEL") pass(O.wake) ok(not D.offOn and not k.shown and D.page == "BiSOff:a" and k.scripts.OnUpdate == nil, "awake, where it was", D.page)
  -- to the end
  say("PLAYER_QUITING") pass(O.black + O.gone + 0.5) ok(k.shown and k.alpha == 1 and k.top.alpha == 0, "the last moment: black", k.top.alpha)
  k.scripts.OnClick(k, "LeftButton") pass(1) ok(not D.offOn and not k.shown, "a click wakes it")
  say("PLAYER_CAMPING") pass(2) say("PLAYER_REGEN_DISABLED") ok(not D.offOn and not k.shown, "a fight: gone at once")
  say("PLAYER_CAMPING") pass(2) D.Close() say("LOGOUT_CANCEL") ok(not D.offOn and not k.shown, "shut meanwhile, then stopped: nothing is left behind")
  ok(D.PowerOn() == false, "nothing to stop")
  -- NEVER STUCK (live, 24 Dec: Arn moved, the game said nothing, the phone stayed black for good)
  do
    local keepV, up = _G.StaticPopup_Visible, nil
    local function off(e) D.Show() D.Paint() up = nil say(e or "PLAYER_CAMPING") pass(1) end
    off() ok(ev.events == nil or ev.events.PLAYER_STARTED_MOVING, "moving is listened for while it is dark") say("PLAYER_STARTED_MOVING") pass(1)
    ok(not D.offOn and not k.shown and D.offBy == "PLAYER_STARTED_MOVING", "you moved: awake", tostring(D.offBy)) ok(ev.events == nil or not ev.events.PLAYER_STARTED_MOVING, "and not listened for after")
    _G.StaticPopup_Visible = function(w) if w == up then return w end end
    off() up = "CAMP" pass(3) ok(D.offOn, "the game counts: it stays dark") up = nil pass(1.2) ok(not D.offOn and D.offBy == "countdown gone", "its window is gone: awake", tostring(D.offBy))
    off("PLAYER_QUITING") up = "QUIT" pass(3) ok(D.offOn, "the same for /quit") pass(O.black - 4 + 0.1) up = nil pass(2) ok(D.offOn, "in the last moment the window goes by itself: still dark")
    pass(O.over) ok(not D.offOn and D.offBy == "still here", "still here after the count: awake, whatever the game said", tostring(D.offBy))
    _G.StaticPopup_Visible = function() error("no such window") end off() pass(5) ok(D.offOn, "a game that cannot say: it waits") pass(O.over) ok(not D.offOn, "but never for good")
    _G.StaticPopup_Visible = nil off() pass(O.over + 2) ok(not D.offOn and D.offBy == "still here", "no such question at all: the same")
    off() D.frame.off.scripts.OnHide(k) ok(not D.offOn, "put away meanwhile: an ordinary phone when it is opened again")
    _G.StaticPopup_Visible = keepV D.PowerOn(true) D.Show()
  end
  if Cost and Cost.Count then D.Show() D.PowerOff() pass(2) local nc = Cost.Count(function() for _ = 1, 60 do if k.scripts.OnUpdate then k.scripts.OnUpdate(k, 1 / 60) end end end) ok(nc <= 700, "BUDGET: a second of the ring", nc) D.PowerOn(true) end
  -- THE SIDE KEY HELD: SLIDE TO POWER OFF (26 Dec 2026, Arn: "if i hold the side button itll bring the slide to shut down, which just is the /camp or /logout command")
  do
    local G, key, keepT, waits, keepC = T.Glass, D.frame.key, _G.C_Timer, {}, D.OverlayClear
    _G.C_Timer = { After = function(s, fn) waits[#waits + 1] = { s, fn } end }
    local folds, keepF, wiped = 0, D.Fold, nil D.Fold = function() folds = folds + 1 end D.OverlayClear = function(o) wiped = o return keepC and keepC(o) end
    local function down(b) waits = {} key.scripts.OnMouseDown(key, b or "LeftButton") end
    local function up() key.scripts.OnMouseUp(key, "LeftButton") key.scripts.OnClick(key, "LeftButton") end
    D.Show() D.page = "BiSOff:a" D.Paint()
    down() ok(#waits == 1 and waits[1][1] == D.KEYHOLD and not G.slide, "pressed: nothing yet") up() waits[1][2]() ok(folds == 1 and not G.slide, "let go at once: folded, as ever", folds)
    down("RightButton") ok(#waits == 0, "only the left button")
    down() waits[1][2]() local v = G.slide ok(v and v.shown and D.slideOn and wiped == D.mainSurf, "held: the slide, and its secure buttons away") up() ok(folds == 1 and G.slide == v, "letting go then does not fold it")
    local c = G.slideCatch
    ok(v.level > D.frame.level + 14 and v.bg.radius == D.frame.bg.radius and v.word.text == G.SLIDE.word and v.at == 0, "over the phone, as round as it", v.level)
    ok(c.secure and c.shown and c.strata == "DIALOG" and c.attr.useOnKeyDown == false and c.attr.type1 == nil, "the game's own button lies on the screen and does nothing")
    -- where the track is: 100 .. 100 + w, the hand on the knob
    local t = v.track t.GetLeft = function() return 100 end t.GetBottom = function() return 50 end
    local function pass(s) while s > 1e-6 and G.slide do local d = math.min(s, 0.05) s = s - d v.scripts.OnUpdate(v, d) end end
    pass(0.05) ok(v.l == 100 and c.pts[1][4] == 100 and c.pts[1][5] == 50 and c.w == t.w, "laid over the track", c.pts[1][4])
    local out                                               -- (what the client's button would do at this click)
    local function let() c.scripts.OnMouseUp(c, "LeftButton") c.scripts.PreClick(c, "LeftButton", false) out = c.attr.type1 and c.attr.type1 .. " " .. c.attr.macrotext1 c.scripts.PostClick(c, "LeftButton", false) return out end
    cx, cy = 100 + G.SLIDE.pad + 10, 60 c.scripts.OnMouseDown(c, "LeftButton") cx = cx + v.way * 0.5 pass(0.05) ok(math.abs(v.at - 0.5) < 0.01 and v.word.text == G.SLIDE.word, "it goes with the hand", v.at)
    ok(let() == nil and G.slide == v, "let go half way: nobody is logged out") pass(0.3) ok(v.at == 0 and c.attr.type1 == nil, "and it slides back", v.at)
    cx = 100 + v.way * 0.7 c.scripts.OnMouseDown(c, "LeftButton") cx = cx + 400 pass(0.1) ok(v.at == 0 and let() == nil, "pressed beside the knob: nothing moves")
    cx = 100 + G.SLIDE.pad + 10 c.scripts.OnMouseDown(c, "LeftButton") cx = cx + 900 pass(0.05) ok(v.at == 1 and v.word.text == G.SLIDE.go and v.word.alpha == 1, "at the end: let go", v.word.text)
    ok(let() == "macro /logout" and not G.slide and not v.shown and not c.shown and c.attr.type1 == nil and not D.slideOn, "let go there: the game's /logout, once, and it is away", out)
    _G.SLASH_LOGOUT1 = "/abmelden" ok(D.PowerAsk() and G.slide == v and v.at == 0, "again: from the start, the same one") pass(0.05) cx = 110 c.scripts.OnMouseDown(c, "LeftButton") cx = 900 pass(0.05) ok(let() == "macro /abmelden", "in the client's own words", out) _G.SLASH_LOGOUT1 = nil
    c.scripts.PreClick(c, "LeftButton", false) ok(c.attr.type1 == nil, "a press when there is no slide: nothing") c.scripts.PostClick(c, "LeftButton", false)
    -- away without logging out
    D.PowerAsk() v.scripts.OnClick(v) ok(not G.slide and not c.shown and not D.slideOn, "a press beside it") D.PowerAsk() v.stay.scripts.OnClick(v.stay) ok(not G.slide, "Cancel")
    D.PowerAsk() pass(G.SLIDE.idle + 1) ok(not G.slide, "nobody touches it: gone by itself") D.PowerAsk() ok(not (v.events and v.events.PLAYER_REGEN_DISABLED), "it signs up for nothing when it opens (the gamepad's \"blocked\")") G.slideEar.scripts.OnEvent(G.slideEar, "PLAYER_REGEN_DISABLED") ok(not G.slide and not c.shown, "a fight begins")
    D.PowerAsk() v.scripts.OnHide(v) ok(not G.slide and not c.shown, "the phone goes away under it")
    D.fight = true ok(D.PowerAsk() == false, "no log-out slide in a fight") down() ok(#waits == 0, "and the key does not begin") D.fight = nil GAME.fight = true ok(D.PowerAsk() == false and not D.slideOn, "nor while the client says fight") GAME.fight = false
    D.PowerOff() ok(D.PowerAsk() == false, "it is switching off already") D.PowerOn(true)
    if Cost and Cost.Count then D.PowerAsk() local nc = Cost.Count(function() for _ = 1, 60 do v.scripts.OnUpdate(v, 1 / 60) end end) ok(nc <= 1500, "BUDGET: a second of the slide", nc) G.SlideAway() end
    _G.C_Timer, D.Fold, D.OverlayClear, cx, cy = keepT, keepF, keepC, 0, 0
  end
  D.defs["BiSOff:a"] = nil D.page = "home" D.Show() D.Paint()
end

-- THE SEARCH LINE'S BRAIN (26 Dec 2026, Arn: "it powers up the search bar" - "powered by pws")
do
  D.setFrom, D.setList, D.trail, D.page, D.fight, D.appFind, D.brain = {}, nil, {}, "home", nil, nil, nil
  local asked, said = {}, {}
  local function app(key, name) D.Register{ owner = "BiSBr", key = key, name = name, icon = "X", about = "a word about nothing", page = { rows = function() return { { text = "x" } } end } } end
  app("gold", "Goldmine") app("maps", "Zzmap")
  D.Register{ owner = "BiSBr", key = "ask", name = "Ask it", icon = "?", hidden = true, page = { last = function() return "talk" end, rows = function() return said end,
    find = function() return { low = true, hint = "ask", get = function() return "" end, set = function() end, enter = function() end } end } }
  D.Paint() local e = D.frame.find
  local function typed(w) D.page = "home" D.Paint() e.text = w e.scripts.OnTextChanged(e, true) D.Paint() end
  ok(e.hint.text == "search your apps" and not e.by.shown, "nobody: as it was") typed("mats for x") ok(count("app") == 0, "and what is no app is nothing") e.scripts.OnEnterPressed(e) ok(D.page == "home", "Enter: nothing")
  e.text = "" e.scripts.OnTextChanged(e, true)
  ok(select(2, D.Brain({})) == "id and ask" and D.Brain{ id = "BiSBr:none", ask = print } and D.BrainNow() == nil, "one without a page is none")
  ok(D.Brain{ id = "BiSBr:ask", hint = "search or ask", by = "powered by X", ask = function(w) asked[#asked + 1] = w said = { { bubble = "blue", text = w } } end }, "handed in") D.Paint()
  ok(e.hint.text == "search or ask" and e.hint.shown and e.by.text == "powered by X" and e.by.shown, "the line says so", e.by.text)
  local hid = true for i = 1, count("app") do if (find("app", i).tip or ""):find("Ask it", 1, true) then hid = false end end ok(hid, "it is no icon of its own")
  typed("m") ok(not e.by.shown and not e.hint.shown, "typed: the words have the line")
  typed("goldm") ok(count("app") == 2 and (find("app").tip or ""):find("Goldmine", 1, true) and (find("app", 2).tip or ""):find("Ask it", 1, true), "the app first, asking last", count("app"))
  e.scripts.OnEnterPressed(e) ok(D.page == "BiSBr:gold" and #asked == 0, "Enter on an app's name opens it", D.page)
  typed("mats for x") ok(count("app") == 1, "no app is called that: only asking") e.scripts.OnEnterPressed(e) ok(D.page == "BiSBr:ask" and asked[1] == "mats for x" and D.appFind == nil and find("row").bubble == "blue", "Enter asks, and there is its page", tostring(asked[1]))
  typed("about nothing") e.scripts.OnEnterPressed(e) ok(D.page == "BiSBr:ask" and asked[2] == "about nothing", "words that only stand in what an app says of itself: asked")
  typed("goldm") click(find("app", 2)) ok(D.page == "BiSBr:ask" and asked[3] == "goldm", "or the last line pressed", tostring(asked[3]))
  D.page = "home" D.Paint() e.scripts.OnEnterPressed(e) ok(D.page == "BiSBr:ask" and #asked == 3, "nothing typed: nothing asked, its page as you left it") D.page = "home" D.Open("BiSBr:ask") ok(#asked == 3 and D.page == "BiSBr:ask", "opened by its name: as you left it")
  D.fight = true ok(D.AskBrain("x") ~= false and #asked == 4, "in a fight too") D.fight = nil
  D.brain.ask = function() error("theirs") end ok(D.AskBrain("y") and D.page == "BiSBr:ask", "an error in theirs: the phone stands")
  D.brain = nil for _, k in ipairs({ "gold", "maps", "ask" }) do D.defs["BiSBr:" .. k] = nil end D.page, D.trail = "home", {} D.Show() D.Paint()
end

-- A PULLED-OUT WINDOW: AS WIDE AS THE PHONE, AS HIGH AS WHAT IS IN IT (24 Dec 2026, Arn: "these are both defaut size and differnt sizes", "the pop out window has a lot of empty space")
do
  D.setFrom, D.setList, D.trail, D.page, D.fight = {}, nil, {}, "home", nil
  local n, hero = 2, nil
  D.SetTheme("glass")
  D.Register{ owner = "BiSHug", key = "a", name = "Rides", page = { title = function() return "Rides" end, kicker = function() return "by your guild" end,
    boxes = function() return { { "NEXT", "1:18" }, { "DOCK", "0" }, { "TIMED", "2" } } end, hero = function() return hero end,
    rows = function() local t = {} for i = 1, n do t[i] = { mark = tostring(i), text = "Ride " .. i, sub = "zeppelin", right = "1:0" .. i % 10 } end return t end } }
  D.Show() D.Paint() D.WinOut("BiSHug:a")
  local s = D.winSurfs["BiSHug:a"]
  local function kinds(k) local t = {} for _, w in ipairs(s.frame.pieces) do if w.shown and w.kind == k then t[#t + 1] = w end end return t end
  local function low() local h = 0 for _, w in ipairs(s.frame.pieces) do if w.shown and w.kind ~= "size" and w.kind ~= "code" and w.at then h = math.max(h, w.at[3] + w.h) end end return h end
  ok(s.W == D.WinWide() and s.H < 220 and s.frame.w == s.W and s.frame.h == s.H, "two rows: a low window, as wide as the phone", s.W .. "x" .. s.H)
  ok(#kinds("row") == 2 and #kinds("box") == 3 and kinds("title")[1].a.text == "Rides" and #kinds("size") == 1, "nothing of it is missing")
  ok(s.H - low() < 45 and s.H - low() > 15, "its foot right under the last row", s.H - low())
  ok(kinds("row")[1].flush, "words over words: no empty place at the left for a number nobody draws")
  local two = s.H n = 4 D.WinPaint("BiSHug:a", true) ok(s.H > two and #kinds("row") == 4, "more rows: higher", s.H)
  n = 60 D.WinPaint("BiSHug:a", true) ok(s.H == D.H and s.list and s.list.max > 0, "a long list: as high as the phone, and it rolls", s.H)
  n = 0 D.WinPaint("BiSHug:a", true) ok(s.H >= T.DECK_L.HUG_H and s.H < two, "nothing in it: lower still", s.H)
  n = 2 D.WinPaint("BiSHug:a", true) ok(s.H == two, "and back", s.H)
  -- a page that fills its room keeps it; a conversation too
  local L = T.DECK_L
  local function hug(v) return T.DeckHug(v, 260, 462, {}, nil) end
  ok(hug{ kind = "page", win = true, boxes = 0, tabs = 0, rows = 0, keys = 0, hero = true, titleN = 4, kickN = 0 } == 462, "a picture takes all there is")
  ok(hug{ kind = "page", win = true, boxes = 0, tabs = 0, rows = 1, keys = 0, find = true, write = true, titleN = 4, kickN = 0 } == 462, "a conversation: the line to write on stays at the foot")
  local v = { kind = "page", win = true, boxes = 3, tabs = 2, rows = 3, keys = 2, titleN = 4, kickN = 0 }
  local at = hug(v) ok(at < 300, "tabs, boxes, rows and keys at the foot: the band between them goes", at)
  ok(T.DeckShape(500, 100) == "landscape", "and nothing else is measured differently after it")
  -- its top stays where it is, however it was put down
  local f, setp = s.frame, {}
  f.GetPoint = function() return "CENTER", UIParent, "CENTER", 5, 5 end f.GetLeft = function() return 111 end f.GetTop = function() return 777 end
  local keepSP = f.SetPoint f.SetPoint = function(self, ...) setp = { ... } return keepSP(self, ...) end
  n = 5 D.WinPaint("BiSHug:a", true) ok(setp[1] == "TOPLEFT" and setp[3] == "BOTTOMLEFT" and setp[4] == 111 and setp[5] == 777, "higher: held at its top left corner", tostring(setp[1]))
  f.GetPoint, f.GetLeft, f.GetTop, f.SetPoint = nil, nil, nil, keepSP n = 2 D.WinPaint("BiSHug:a", true)
  -- pulled at: that size stays; the old normal size in a save was never pulled at
  D.Wins()["BiSHug:a"] = { w = 340, h = 390 } s.W, s.hug = nil, nil D.WinPaint("BiSHug:a", true) ok(s.W == 340 and s.H == 390 and not s.hug, "a size of your own is yours", s.W .. "x" .. s.H)
  D.Wins()["BiSHug:a"] = { w = 300, h = 420 } s.W = nil D.WinPaint("BiSHug:a", true) ok(s.W == D.WinWide() and s.H == two, "the old normal size: the new one", s.W .. "x" .. s.H)
  -- the corner lights up
  local c = f.corner c.scripts.OnEnter(c) ok(c.wash:IsShown(), "its corner lights up under the mouse") c.scripts.OnLeave(c) ok(not c.wash:IsShown(), "and goes out")
  local pc = D.frame.corner pc.scripts.OnEnter(pc) ok(pc.wash:IsShown() and pc.wash.rounded, "the phone's too, round") pc.scripts.OnLeave(pc)
  -- the word on home says where it is
  local function tile(name) for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == "app" and w.a.text == name then return w end end end
  D.page = "home" D.Dirty(true) D.Paint() local t = tile("Rides") ok(t and t.b.text == "OUT" and t.tip:find("Out on your screen", 1, true), "its word says OUT", t and t.b.text)
  f.call = nil D.Open("BiSHug:a") ok(D.page == "home" and f.alpha == 0.35, "pressed: its window answers")
  -- (with the client's animations: it lights up in the accent)
  local played = 0
  local cf = _G.CreateFrame _G.CreateFrame = function(...) local x = cf(...) x.CreateAnimationGroup = function() local g = { SetScript = function(self, _, fn) self.done = fn end, Play = function() played = played + 1 end, Stop = function() end }
    g.CreateAnimation = function() return { SetFromAlpha = function() end, SetToAlpha = function() end, SetDuration = function() end } end x.g = g return g end return x end
  f.call = nil D.Open("BiSHug:a") _G.CreateFrame = cf ok(played == 1 and f.call.shown, "and lights up") f.call.g.done() ok(not f.call.shown, "for a moment")
  if Cost and Cost.Count then local nc = Cost.Count(function() D.WinPaint("BiSHug:a", true) end) ok(nc <= 4000, "BUDGET: a paint of a window that measures itself", nc) end
  D.WinClose("BiSHug:a") D.Paint() ok(tile("Rides").b.text ~= "OUT", "back in the phone: a word like the others") D.defs["BiSHug:a"], D.sorted = nil, nil D.SetTheme("dark")
end

-- A FEW APPS UNDER ONE WORD (DeckFamily.lua, 24 Dec 2026, Arn: "yes fold to 15")
do
  D.setFrom, D.setList, D.trail, D.page, D.fight, D.appFind = {}, nil, {}, "home", nil, nil
  local keepDefs = {} for k, v in pairs(D.defs) do keepDefs[k] = v end
  for k in pairs(D.defs) do D.defs[k] = nil end
  local st = D.Store()
  assert(loadfile("DeckFamily.lua"))()
  local state = { nav = "on", rides = "on", farm = "on", map = "off" }
  local titles = { farm = "Scarlet Monastery" }
  for i, k in ipairs({ "nav", "rides", "farm", "map" }) do
    D.Register{ owner = "Fm", key = k, name = k:sub(1, 1):upper() .. k:sub(2), about = "What " .. k .. " does", order = i, quietOff = true, state = function() return state[k] end,
      badge = function() return k == "nav" and 2 or k == "farm" and 3 or nil end,
      page = { title = function() return titles[k] or k:sub(1, 1):upper() .. k:sub(2) end, kicker = function() return k == "rides" and "RIDES" or k == "nav" and "ON THE WAY" or "pick a mob" end, rows = function() return { { text = "row of " .. k } } end } }
  end
  D.Register{ owner = "Fm", key = "bank", name = "Bank", page = { title = function() return "Bank" end } }
  st.top = { ["Fm:farm"] = true } st.familyPin, st.familyAt = nil, nil
  local function home() local o = {} D.page = "home" for _, a in ipairs(D.Model().apps) do o[#o + 1] = a.name end return table.concat(o, " ") end
  ok(home() == "Farm Bank Nav Rides", "before: a word each", home())
  D.Family{ owner = "Fm", key = "maps", name = function() return "Maps" end, about = "Nav, Rides, Farm, Map.", of = { "Fm:nav", { "Fm:rides", "Boats" }, "Fm:farm", "Fm:map", "Fm:nobody" } }
  local fam = D.defs["Fm:maps"]
  ok(home() == "Maps Bank", "one word for them, and pinned as one of them was", home())
  st.top["Fm:maps"] = nil ok(home() == "Bank Maps", "unpinned stays unpinned", home())
  ok(D.Call(fam, "badge", fam.badge) == 5, "its number: theirs together")
  do -- (Arn, 24 Dec: "maps dont open anyhting" - "because i poped out the rides" - "no idication that thats why")
    st.familyAt = { ["Fm:maps"] = "Fm:rides" } D.Show()
    D.WinOut("Fm:rides") D.page = "home" D.Open("Fm:maps") ok(D.page == "Fm:nav", "the part you used last is out on the screen: the word opens the next one", D.page)
    D.Paint() local said, w = nil, nil for _, x in ipairs(D.frame.pieces) do if x.shown and x.kind == "part" and tostring(x.a.text):find("Boats", 1, true) then said, w = x.a.text, x end end
    ok(said == "Boats out" and w.tip:find("Out on your screen", 1, true), "and the bar says which one is out", said) ok(not D.AppOut(fam), "the word itself is not out")
    for _, k in ipairs({ "nav", "farm" }) do D.WinOut("Fm:" .. k) end D.page = "home" ok(D.AppOut(fam), "all of them out: it is") D.Open("Fm:maps") ok(D.page == "home", "then the last one's window answers", D.page)
    for _, k in ipairs({ "nav", "rides", "farm" }) do D.WinClose("Fm:" .. k) end D.page = "home" D.Open("Fm:maps") ok(D.page == "Fm:rides" or D.page == "Fm:nav", "back in: as ever", D.page) D.page, st.familyAt = "home", nil
  end
  local function names(l) local o = {} for _, a in ipairs(l or {}) do o[#o + 1] = a.name end return table.concat(o, " ") end
  ok(names(D.Find("farm")) == "Farm" and names(D.Find("map")) == "Map Maps" and names(D.Find("does")) == "Farm Map Nav Rides", "typed: the part itself", names(D.Find("map")))
  local listed, part for _, e in ipairs(D.StoreList()) do if e.name == "Maps" then listed = true elseif e.name == "Nav" then part = true end end
  ok(part and not listed, "the store has the parts, not the family")
  -- opened: the first, then the one you used last
  D.Show() D.Open("Fm:maps") ok(D.page == "Fm:nav", "opens its first part", D.page)
  local m = D.Model() ok(#m.parts == 3 and m.partAt == 1 and m.parts[2].word == "Boats" and m.kicker == "ON THE WAY", "the parts that are on, in their order", m.parts and #m.parts)
  D.Paint()
  local got = { find("part", 1), find("part", 2), find("part", 3) }
  ok(got[1] and got[2] and got[3] and got[1].fill2.shown and not got[1].act and got[2].act and not (got[2].fill2 and got[2].fill2.shown) and got[2].a.text == "Boats", "a bar at the foot: where you are has the line over it, and no key")
  ok(count("title") == 1 and find("title").a.text == "Nav" and count("part") == 3 and count("kicker") == 1, "the title is the app's, like any other's")
  do -- (their signs: the addon's own, in the ink of the word; else the app's icon; else the word alone)
    local keep, d = D.ART.sign, D.defs["Fm:farm"]
    ok(not (got[1].pic and got[1].pic.shown) and got[1].a.pts[#got[1].a.pts][1] == "RIGHT", "no pictures: words")
    D.ART.sign, fam.family[1], d.art = "Sg/", type(fam.family[1]) == "table" and { fam.family[1][1], fam.family[1][2], "Nav" } or { "Fm:nav", nil, "Nav" }, "farm.blp" D.familyMap = nil D.Dirty(true) D.Paint()
    local a1, a3 = find("part", 1), find("part", 3)
    ok(a1.pic.shown and a1.pic.art == "Sg/Nav" and a1.tinted and a1.pic.crop == D.WHOLE and a1.a.pts[#a1.a.pts][1] == "BOTTOMRIGHT", "its sign over its word", a1.pic and a1.pic.art)
    ok(a3.pic.shown and a3.pic.art == "farm.blp" and not a3.tinted, "no sign: its own icon")
    local reset for _, w in ipairs(D.frame.pieces) do if w == a1 then reset = w end end
    D.page = "home" D.Paint() ok(not reset.tinted, "the ink is not left on the next picture") D.page = "Fm:nav"
    ok(a3.b and a3.act, "still a key") D.ART.sign, d.art = keep, nil D.Dirty(true) D.Paint() got = { find("part", 1), find("part", 2), find("part", 3) }
    ok(got[1].b.text == "2" and got[3].b.text == "3", "its number at its corner", got[1].b.text)
  end
  D.trail = { { id = "Fm:bank" } }
  got[3].act() ok(D.page == "Fm:farm" and #D.trail == 1 and D.trail[1].id == "Fm:bank", "another part: like a tab, back still goes where you came from", D.page)
  m = D.Model() ok(m.title == "Scarlet Monastery" and m.kicker == "pick a mob", "a title of its own stays: the bar says which app", m.title)
  D.Back() ok(D.page == "Fm:bank", "back") D.Open("Fm:maps") ok(D.page == "Fm:farm", "the word opens the one you used last", D.page)
  D.FamilyGo("Fm:rides") ok(D.Model().kicker == "", "a kicker that only says the name: gone", D.Model().kicker)
  state.rides = "off" D.page = "home" D.Open("Fm:maps") ok(D.page == "Fm:nav", "the last one is off: the first", D.page)
  state.farm = "off" ok(not D.Model().parts and D.Model().title == "Nav", "one left: its own title")
  state.nav = "off" ok(home() == "Bank" and #D.Find("maps") == 0, "none left: no word", home()) ok(D.Open("Fm:maps") == false, "and nothing to open")
  state.nav, state.rides, state.farm, state.map = "on", "on", "on", "on"
  -- PvP in PvP: typed, it is there once; another addon's app that wants in
  D.Family{ owner = "Fm", key = "b", name = "Bank", of = { "Fm:bank" } } ok(names(D.Find("bank")) == "Bank" and D.Find("bank")[1].id == "Fm:bank", "called like its own part: once")
  D.defs["Fm:b"], D.familyMap, D.sorted = nil, nil, nil
  D.Register{ owner = "Zz", key = "z", name = "Zed", within = "maps", page = { title = function() return "Zed" end } }
  local ps = D.FamilyParts(fam) ok(#ps == 5 and ps[5].def.id == "Zz:z" and home() == "Bank Maps", "within: it stands after ours", #ps)
  -- the layout: in any width and look, as wide as each other, over the foot and under everything else
  local LAY = T.DeckLayout
  for _, w in ipairs({ 220, 260, 320, 420 }) do
    for n = 0, 5 do
      for _, body in ipairs({ true, false }) do
        for _, kind in ipairs({ "page", "steps" }) do
          local v = { kind = kind, boxes = 2, tabs = 2, rows = 30, steps = 30, keys = 2, big = true, apps = 0, out = true, titleN = 4, kickN = 6, parts = n > 0 and n or nil }
          local b = LAY(v, w, 460, st.sw, body and { body = true, pad = 14, row = 32, title = 30, letter = 11, big = 40, bigTop = true, tabs = 34 } or nil)
          local ps, footY, low, bad = {}, 1e9, 0, nil
          for _, o in ipairs(b) do
            if o.kind == "part" then ps[#ps + 1] = o elseif o.kind == "home" or o.kind == "gear" then footY = math.min(footY, o.y) end
          end
          for _, o in ipairs(b) do if #ps > 0 and o.kind ~= "part" and o.y < ps[1].y then low = math.max(low, o.y + o.h) end end
          for i, p in ipairs(ps) do
            if p.w ~= ps[1].w or p.y ~= ps[1].y or p.w < 38 or p.h < T.DECK_L.HIT or p.x < 0 or p.x + p.w > w + 0.01 or p.y + p.h > footY + 0.01 or i > 1 and math.abs(p.x - ps[i - 1].x - p.w) > 0.01 then bad = "part " .. i end
          end
          if #ps > 0 and low > ps[1].y + 0.01 then bad = "something reaches into it: " .. low .. " / " .. ps[1].y end
          ok(#ps == (n > 1 and n or 0) and not bad, ("the bar of %d at %d, %s"):format(n, w, kind), bad or #ps)
        end
      end
    end
  end
  for k in pairs(D.defs) do D.defs[k] = nil end for k, v in pairs(keepDefs) do D.defs[k] = v end
  D.sorted, D.familyMap, D.trail, D.page = nil, nil, {}, "home" st.top, st.familyAt, st.familyPin = {}, nil, nil D.Dirty(true) D.Paint()
end

-- ONE WAY BACK, ONE WHISPER ONE BUBBLE (24 Dec 2026, his picture of a conversation: "<" beside the name and "< Back" under it; his one whisper in two bubbles)
do
  D.SetTheme("glass")
  local inn, went, long = true, 0, ("word "):rep(50)
  D.Register{ owner = "BiSBack", key = "a", name = "Inner", page = { title = function() return "Inner" end, rows = function()
    if not inn then return { { text = "The list" }, { text = "More" } } end
    return { { mark = "<", text = "Back", act = { word = "back", fn = function() inn = nil went = went + 1 end } }, { bubble = "green", text = long }, { bubble = "them", text = "ok" } } end } }
  D.Show() D.Open("BiSBack:a") D.Paint()
  ok(count("row") == 2 and count("back") == 1 and find("row", 1).bubble == "green", "the row that says back is not drawn: the title's own < is it", count("row"))
  local b = find("row", 1) ok(b.h > T.DECK_L.ROW + 5 * T.DECK_L.LINE2 and b.most >= 7 and b.a.text == long, "250 letters: one bubble, as high as its words", b.h .. " " .. tostring(b.most))
  do                                                       -- (27 Dec: a bubble of two lines had room for three)
    local before, words, row = MEASURE, "gl big pumper i want to see you in the top 10 in the world", T.DECK_L
    local real = long
    MEASURE = function(t, px) return #(t or "") * px * 0.42 end
    long = words D.Paint() b = find("row", 1)
    local room = math.floor(b.w * D.BUBBLE) - 20
    local want, line = 1, "" for x in words:gmatch("%S+") do local more = line == "" and x or line .. " " .. x if #more * 13 * 0.42 <= room then line = more else want, line = want + 1, x end end
    ok(want >= 2 and b.h == find("row", 2).h + (want - 1) * row.LINE2, "a bubble is as high as its words are, not as their letters might be", b.h .. " for " .. want)
    ok(b.a.text == words and (D.frame.ruler.text or "") == "" and D.frame.ruler ~= b.a, "measured beside it, nothing left there")
    local asked = 0 MEASURE = function(t, px) asked = asked + 1 return #(t or "") * px * 0.42 end
    D.BubbleLines(words, b.w) ok(asked == 0, "measured once", asked)
    ok(D.BubbleLines(("x"):rep(200), 200) == math.ceil(200 * 13 * 0.42 / 140), "one word longer than a line is broken anywhere", D.BubbleLines(("x"):rep(200), 200)) ok(D.BubbleLines("ok", 200) == 1 and D.BubbleLines("ok", 10) == nil, "short: one; no room: no answer")
    for i = 1, 320 do D.BubbleLines("line " .. i, 200) end ok(D.BubbleLines(words, 200) >= 2, "the book of them starts again, it does not grow for ever")
    MEASURE = function() return 0 end ok(D.BubbleLines("not there yet", 200) == nil, "a client that says nothing (its letters come late): guessed, not kept")
    MEASURE, long = before, real D.Paint() ok(D.BubbleLines("still nothing", 200) == nil and find("row", 1).h == b.h, "and guessed as before")
  end
  click(find("back")) ok(went == 1 and D.page == "BiSBack:a" and find("row", 1).a.text == "The list", "< goes to the list first") click(find("back")) ok(D.page == "home" and went == 1, "then home")
  inn = true D.WinOut("BiSBack:a") local s = D.winSurfs["BiSBack:a"]
  local function wf(k) for _, w in ipairs(s.frame.pieces) do if w.shown and w.kind == k then return w end end end
  ok(wf("back") and wf("title").at[2] >= wf("back").at[2] + wf("back").w, "a window: its page inside has one too, beside the name") click(wf("back")) ok(went == 2 and s.frame.shown and D.page == "home", "and it goes back in that window")
  D.WinPaint("BiSBack:a", true) ok(not wf("back") and wf("row").a.text == "The list", "none on the first page of a window")
  D.WinClose("BiSBack:a") D.defs["BiSBack:a"], D.sorted = nil, nil D.page = "home" D.SetTheme("dark") D.Paint()
end

-- THE BEST CHOICE GLOWS (24 Dec 2026, Arn: "it should glow the best choice")
do
  D.setFrom, D.setList, D.trail, D.page, D.fight, D.appFind = {}, nil, {}, "home", nil, nil
  local best, played = 1, 0
  D.Register{ owner = "BiSBest", key = "a", name = "Bestie", order = 3, page = { title = function() return "Bestie" end, fight = function() return true end,
    keys = function() return { { word = "RECALL", fn = function() end, best = best == 1 }, { word = "FLY", fn = function() end, best = best == 2 }, { word = "END", fight = true, fn = function() end } } end } }
  local cf = _G.CreateFrame _G.CreateFrame = function(...) local x = cf(...) x.CreateAnimationGroup = function() local g = { SetScript = function() end, SetLooping = function(self, how) self.loop = how end, Play = function() played = played + 1 end, Stop = function() end }
    g.CreateAnimation = function() return { SetFromAlpha = function() end, SetToAlpha = function() end, SetDuration = function() end } end return g end return x end
  local function key(word) for _, w in ipairs(D.frame.pieces) do if w.shown and w.kind == "key" and w.a.text == word then return w end end end
  local function lit(word) local w = key(word) return w and w.halo and w.halo:IsShown() and true or false end
  local function lum(r, g, b) local function c(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end return 0.2126 * c(r) + 0.7152 * c(g) + 0.0722 * c(b) + 0.05 end
  for _, look in ipairs{ "dark", "glass", "cards", "quiet", "light" } do
    D.SetTheme(look) D.page = "BiSBest:a" D.Paint()
    do local w = key("RECALL") local on, ink = lum(w.bg.r, w.bg.g, w.bg.b), lum(D.Kit.rgb(w.a.tone)) local c = on > ink and on / ink or ink / on ok(w.bg.a == 1 and c >= 3, look .. ": its word stands clear on it", ("%.1f"):format(c)) end
    ok(lit("RECALL") and not lit("FLY") and not lit("END"), look .. ": the best one glows, no other")
    ok(key("RECALL").halo:GetFrameLevel() < key("RECALL"):GetFrameLevel(), look .. ": the light is behind it, its word clear")
  end
  local h = key("RECALL").halo ok(h.anim and h.anim.loop == "BOUNCE", "it breathes by the client's own animation")
  local was = played D.Paint() D.Paint() ok(h:IsShown() and played == was, "painted again: it goes on, never starts over", played - was)
  do local real, paints = D.Paint, 0 D.Paint = function(...) paints = paints + 1 return real(...) end
    for _ = 1, 5 do D.Scroll(1) D.Scroll(-1) end D.Paint = real ok(paints == 10 and (D.skip or 0) == 0, "the wheel on a page with nothing to scroll: a fresh number every notch (his fidget)", paints) end
  best = 2 D.Paint() ok(lit("FLY") and not lit("RECALL"), "another is best now: the light goes there")
  best = 0 D.Paint() ok(not lit("FLY") and not lit("RECALL"), "none is: no light")
  best = 1 D.Fight(true) D.Paint() ok(key("RECALL") and not lit("RECALL"), "a fight: it cannot be pressed, it does not glow") D.Fight(false) D.Paint() ok(lit("RECALL"), "after it: again")
  D.page = "home" D.Paint() local left = 0 for _, w in ipairs(D.frame.pieces) do if w.shown and w.halo and w.halo:IsShown() then left = left + 1 end end ok(left == 0, "another page: none left standing", left)
  _G.CreateFrame = cf D.defs["BiSBest:a"], D.sorted = nil, nil D.SetTheme("dark") D.Paint()
end

-- THE REELS (24 Dec 2026, Arn: "spin sooo much and it turns to a casino roulet where match 3")
do
  D.setFrom, D.setList, D.trail, D.page, D.fight, D.appFind = {}, nil, {}, "home", nil, nil
  local clock, keepT, keepS, heard = 1000, _G.GetTime, _G.PlaySound, {}
  _G.GetTime, _G.PlaySound = function() return clock end, function(id) heard[#heard + 1] = id return true end
  local big, reels = "12,582 yd", true
  D.Register{ owner = "BiSReel", key = "n", name = "Reely", order = 0.1, page = { hero = function() return { art = "nav", share = 0.55, file = "arrow", big = big, small = "Somebody", turn = function() return 0 end, reels = reels } end, keys = function() return { { word = "END", fn = function() end } } end } }
  D.SetTheme("dark") D.Show() D.Size(260, 462) D.page = "BiSReel:n" D.Paint()
  local v for _, w in ipairs(D.frame.pieces) do if w.shown and w.nav and w.nav.shown then v = w.nav end end
  local function notches(k, gap) for _ = 1, k do clock = clock + (gap or 0.05) D.Scroll(1) end end
  notches(40) ok(not v.reel and v.a.shown ~= false, "no pictures handed in: no game")
  D.REELS = function() local t = {} for i = 1, 7 do t[i] = { "pic" .. i, 0.1, 0.9, 0.2, 0.6 } end return t end
  reels = nil D.Paint() notches(40) ok(not v.reel, "a page that does not ask for it: none") reels = true D.Paint() v.notch = 0 clock = clock + 5
  notches(D.REEL.notches - 1) ok(not v.reel, "a hand that only plays with the number: nothing yet")
  clock = clock + 2 notches(D.REEL.notches - 1) ok(not v.reel, "a rest: counted from the start")
  notches(1) local s = v.reel ok(s and s.on and s.shown and s.n == 5 and not v.a.shown and not v.arrow.shown and not v.c.shown, "like mad: as many reels as digits, the number away", s and s.n)
  ok(s.size * 5 + D.REEL.gap * 4 <= v.wide and s.size >= 30, "they fit", s.size)
  local at = s.at notches(40, 0.001) ok(s.at == at, "turning already: not begun again")
  D.Paint() ok(s.shown and not v.a.shown, "painted in between: they go on")
  do local was = s.size D.Size(330, 500) D.Paint() ok(s.size > was, "the phone pulled wider: they follow", was .. " > " .. s.size) D.Size(260, 462) D.Paint() ok(s.size == was, "and back", s.size) end
  -- to a known end
  local function run(want) D.ReelSpin(v, want) heard = {} local t0 = clock while not s.over and clock < t0 + 30 do clock = clock + 1 / 60 D.ReelTick(v) end return clock - t0 end
  local secs = run({ 3, 3, 1, 3, 2 }) ok(secs < 4, "over in some seconds", secs)
  for i, k in ipairs({ 3, 3, 1, 3, 2 }) do ok(s[i].a.tex == "pic" .. k and math.abs(s[i].a.pts[#s[i].a.pts][5]) < 0.001, "reel " .. i .. " stands on its picture, straight", s[i].a.tex) end
  ok(s.words.text == "THREE ALIKE" and s[1].alpha == 1 and s[3].alpha < 1 and heard[#heard] == D.REEL.win and #heard == 6, "three alike: won, the others faint", s.words.text)
  run({ 2, 2, 2, 2, 2 }) ok(s.words.text == "JACKPOT" and heard[#heard] == D.REEL.jack, "all alike", s.words.text)
  run({ 1, 2, 1, 3, 4 }) ok(s.words.text == "A pair. Again?" and s[2].alpha == 1 and #heard == 5, "two are no win", s.words.text)
  run({ 1, 2, 3, 4, 5 }) ok(s.words.text == "Nothing. Again?" and D.Store().reels.n == 4 and D.Store().reels.best == 5, "none, and counted", D.Store().reels.n)
  D.Store().mute = true run({ 2, 2, 2, 2, 2 }) ok(#heard == 0, "sounds off: quiet") D.Store().mute = nil
  clock = clock + D.REEL.show + 0.1 D.ReelTick(v) ok(not s.shown and v.a.shown and v.arrow.shown and v.a.text == "12,582 yd", "the number is back")
  -- chance: every picture, about as often
  local many = {} for _ = 1, 700 do D.ReelSpin(v) for i = 1, 5 do many[s[i].stop] = (many[s[i].stop] or 0) + 1 end end
  local least, most = 9999, 0 for i = 1, 7 do least, most = math.min(least, many[i] or 0), math.max(most, many[i] or 0) end ok(least > 380 and most < 620, "no picture is favoured", least .. " - " .. most)
  D.Fight(true) D.ReelTick(v) ok(not s.on and v.a.shown, "a fight: the number at once") notches(40) ok(not s.on, "and no game in one") D.Fight(false)
  big = "43 yd" D.Paint() D.ReelSpin(v) ok(s.n == 3 and not s[4].shown, "two digits: three reels", s.n) big = "Arrived" D.Paint() D.ReelSpin(v) ok(s.n == 3, "no digits: three")
  if Cost and Cost.Count then local nc = Cost.Count(function() clock = clock + 1 / 60 D.ReelTick(v) end) ok(nc <= 250, "BUDGET: a frame of them", nc) end
  _G.GetTime, _G.PlaySound, D.REELS, D.Store().reels = keepT, keepS, nil, nil D.defs["BiSReel:n"], D.sorted, D.page = nil, nil, "home" D.Paint()
end

-- A ROW'S WORDS FIT THEIR ROOM (25 Dec 2026, the probe on Arn's phone: seven lines ended in "..."), measured with the real letters
do
  local widths = dofile("dev/widths.lua")
  local keepW, keepTheme = D.W, D.Store().theme
  _G.MEASURE = widths
  local list = {}
  D.Register{ owner = "BiSFit", key = "p", name = "Fit", page = { rows = function() return list end } }
  local full = "Hunter, Stranglethorn Vale and the Arena, seen 11 min"
  local function press() return { word = "look", peek = true, fn = function() end } end
  do                                                       -- A LINE BESIDE A SWITCH IS SAID WHOLE (D.Deep, 1 Jan 2027)
    local long, brief = "Without it, people who do not have Gamba cannot play", "It rings"
    local function sw(words, whole) return { text = "Write in chat", sub = words, whole = whole, flush = true, sw = true, right = "ON", act = press() } end
    list = { sw(long, true), sw(brief, true), sw(long), { text = "Last call", sub = long, whole = true, flush = true, right = "10 s", less = press(), more = press() } }
    D.Show() D.Open("BiSFit:p") D.Paint()
    local a, b, c, d = find("row", 1), find("row", 2), find("row", 3), find("row", 4)
    ok(D.Deep(list[1]) and not D.Deep(list[2]) and not D.Deep(list[3]) and D.Deep(list[4]), "long and asked for: two lines; short, or a row from before: as it was")
    ok(a.h == T.DECK_L.ROW + 2 * T.DECK_L.LINE2 and b.h == T.DECK_L.ROW + T.DECK_L.LINE2 and c.h == b.h and d.h == a.h, "so much higher, and only those", a.h .. " " .. b.h .. " " .. c.h .. " " .. d.h)
    ok(a.c.text == long and a.c.wraps and not b.c.wraps and not c.c.wraps, "all its words, broken where it needs to be")
    ok(b.pts[1][5] <= a.pts[1][5] - a.h, "nothing lies over the next row")
    list = { sw(brief, true), { text = "plain" } } D.Paint() ok(not find("row", 1).c.wraps and not find("row", 2).c.wraps, "a piece used again keeps nothing of it")
    local asked, was = 0, _G.MEASURE list = { sw(long, true) } D.Deep(list[1]) _G.MEASURE = function(...) asked = asked + 1 return was(...) end D.Deep(list[1]) ok(asked == 0, "measured once", asked)
    _G.MEASURE = function() return nil end ok(D.Deep(sw(long .. " at all", true)) and not D.Deep(sw("Short one", true)), "a client that does not say: guessed") _G.MEASURE = was
    for i = 1, 320 do D.Deep(sw("line " .. i, true)) end ok(D.Deep(sw(long, true)), "the book of them does not grow for ever")
    D.page = "home" list = {}
  end
  local function draw(r) list = { r, { text = "Other", sub = "x" } } D.page = "BiSFit:p" D.Dirty(true) D.Paint() return find("row", 1) end
  -- where the client puts them: the words' left end, the word at the right with its key, 6 between them
  local function over(w) local x for _, q in ipairs(w.c.pts) do if q[1] == "LEFT" then x = q[4] end end
    local e for _, q in ipairs(w.b.pts) do if q[1] == "RIGHT" then e = q[4] end end
    local room = w.w + e - (w.b.text ~= "" and widths(w.b.text, w.b.size) or 0) - 6 - x
    return math.max(widths(w.c.text, w.c.size), widths(w.a.text, w.a.size)) - room, room end
  for _, theme in ipairs({ "dark", "glass", "cards", "quiet" }) do
    D.SetTheme(theme)
    D.W = 260
    local w = draw{ text = "Longname Withsurnames", sub = full, bits = { "Hunter", "Stranglethorn Vale and the Arena", "seen 11 min" }, right = "GRIEFER", tip = "What it is", act = press() }
    ok(w.c.text == "Hunter" or w.c.text == "Hunter, Stranglethorn Vale and the Arena", theme .. ": the last parts go, whole", w.c.text)
    ok(over(w) <= 0, theme .. ": and what is left fits", over(w))
    ok(w.tip == full .. "\nWhat it is", theme .. ": the whole line is under the mouse", w.tip)
    w = draw{ text = "Some Name", sub = full, bits = { "Hunter", "Stranglethorn Vale and the Arena", "seen 11 min" }, right = "PAL", tip = "What it is", side = { word = "REMOVE", fn = function() end } }
    ok(over(w) <= 0 and w.c.text ~= full, theme .. ": a key of its own at the right takes room too", over(w))
    w = draw{ text = "Some Name", sub = "level 58, trinket, you wear 1", bits = { "level 58", "trinket", "you wear 1" }, tip = "Blue", act = press() }
    ok(w.c.text == "level 58, trinket, you wear 1" and w.c.size == 11 and w.tip == "Blue", theme .. ": with room nothing changes", w.c.text .. " " .. w.c.size)
    w = draw{ text = "Longname Withsurnames", sub = full, right = "GRIEFER", act = press() }
    ok(w.c.text == full and w.c.size == 11, theme .. ": a line that is one piece stays itself (the client ends it in ...)", w.c.size)
  end
  ok(not find("row", 1).c.dots and draw{ text = "A", sub = full, dots = true }.c.dots and not draw{ text = "A", sub = full }.c.dots, "a line that may end in dots says so, and only that one")
  -- just too wide at 11: a size down, nothing left out
  local w, seen for n = 20, 110 do
    w = draw{ text = "Some Name", sub = ("i"):rep(n) .. " end", bits = { ("i"):rep(n), "end" }, right = "NOW", act = press() }
    if w.c.size == 10 then seen = w.c.text == ("i"):rep(n) .. " end" and over(w) <= 0 break end
  end
  ok(seen, "a size smaller before anything is left out")
  _G.MEASURE, D.W = nil, keepW
  D.defs["BiSFit:p"], D.sorted, D.page = nil, nil, "home" D.SetTheme(keepTheme or "dark") D.Paint()
end

-- THE GUARD KNOWS ITS OWN NUMBER (24 Dec 2026: DeckLayout stepped aside for any copy from 18 on and called itself 21)
for line in io.lines("BiSTheme.toc") do
  local file = line:match("^(Deck%w*%.lua)")
  if file then
    local h = io.open(file) local s = h:read("*a") h:close()
    local a, b = s:match("_MINOR or 0%) >= (%d+) then return end"), s:match("\nT%.DECK%w*_MINOR = (%d+)")
    ok(a == b, file .. ": the number it steps aside for is its own", tostring(a) .. " / " .. tostring(b))
  end
end

-- ONE NAME, ONE FUNCTION (24 Dec 2026: D.Off and D.Fold were each written a second time in a new file and broke the first one)
do
  local seen = {}
  for line in io.lines("BiSTheme.toc") do
    local file = line:match("^(Deck%w*%.lua)")
    for l in (file and io.lines(file) or function() end) do
      local name = l:match("^function (D[%.:][%w_]+)%s*%(")
      if name then ok(not seen[name] or seen[name] == file, name .. " is written in one file only", (seen[name] or "") .. " and " .. file) seen[name] = file end
    end
  end
  ok(seen["D.Fold"] == "Deck.lua", "the names are read")
end

print("== the phone's look for every other window (Glass.lua)")
do
  local G = T.Glass
  local st, host, th = D.Store(), D.HOST, D.Store().theme
  D.HOST = nil
  local keepDate = _G.date
  _G.date = function() return "12" end
  ok(G.Look().key == "glass" and G.Look().day == true, "no phone: Glass, by the clock")
  _G.date = function() return "23" end
  ok(G.Look().day == false and G.Hex("ground") == "000000", "at night its dark half")
  for _, w in ipairs(T.DeckLook.THEMES or {}) do                -- (a look from before has no key colour of its own: gold, and what is written on it can be read)
    if type(w) == "table" and w.hex and not w.hex.onFill then
      local real = G.Look
      G.Look = function() return w end
      ok(T.DeckLook.Contrast(G.Hex("onFill"), G.Hex("fill")) >= 4.5, tostring(w.key) .. ": the words on its keys can be read")
      G.Look = real
    end
  end
  _G.date = keepDate
  D.HOST = "BiSTools"
  D.SetTheme("cards") D.SetLook("mode", "light")
  ok(G.Look() == D.Theme() and G.Look().day, "the phone is here: what the phone wears")
  ok(G.Look(true).key == "cards" and not G.Look(true).day, "night = its dark half")
  local t, seen, heard = { SetVertexColor = function(self, r, g, b, a) self.c = { r, g, b, a } self.n = (self.n or 0) + 1 end }, nil, 0
  local tn = { SetVertexColor = t.SetVertexColor }
  G.OnLook(function() heard = heard + 1 end)
  G.Repaint() heard = 0
  G.Wear(t, "tint", "accent", 0.5) G.Wear(tn, "tint", "accent", 0.5, true)
  G.Wear(t, "tint", "accent", 0.5)
  ok(t.n == 1, "the same colour is not laid on twice", t.n)
  D.SetLook("mode", "dark")
  ok(t.n == 2 and heard == 1, "the look changed: it asks again, by itself", t.n .. " " .. heard)
  local r, g, b = G.rgb("accent")
  ok(t.c[1] == r and t.c[2] == g and t.c[3] == b and t.c[4] == 0.5, "and wears the new one")
  ok(G.Repaint() == false and t.n == 2, "nothing changed: nothing is touched")
  D.SetTheme("light")
  ok(G.Look(true).key ~= "light" and T.DeckLook.Contrast(G.Hex("ink", true), G.Hex("ground", true)) > 7, "a look that only knows day: the dark one over a game")
  for _, x in ipairs(T.DeckLook.THEMES) do
    D.SetTheme(x.key)
    for _, night in ipairs({ false, true }) do
      for _, p in ipairs({ { "ink", "ground", 7 }, { "ink", "card", 7 }, { "dim", "card", 4.5 }, { "accent", "card", 4.4 }, { "onFill", "fill", 4.4 }, { "good", "card", 4.4 }, { "gold", "card", 4.4 }, { "red", "card", 4.4 } }) do
        local c = T.DeckLook.Contrast(G.Hex(p[1], night), G.Hex(p[2], night))
        if x.shape or p[1] ~= "onFill" then ok(c >= p[3], x.key .. (night and " night" or "") .. ": " .. p[1] .. " is read on " .. p[2], c) end
      end
    end
  end
  D.SetTheme(th or "dark") D.SetLook("mode", nil)
  D.HOST = host
  -- as big on everybody's screen
  local ps, ue = _G.GetPhysicalScreenSize, UIParent.GetEffectiveScale
  _G.GetPhysicalScreenSize = function() return 3440, 1440 end
  for _, ui in ipairs({ 0.5333, 0.64, 1 }) do
    UIParent.GetEffectiveScale = function() return ui end
    ok(math.abs(G.Base() * ui * 1440 / 768 - 1.25) < 0.001, "1.25 dots a unit at UI scale " .. ui, G.Base())
  end
  _G.GetPhysicalScreenSize, UIParent.GetEffectiveScale = ps, ue
  -- a round ground: straight on the side it stands against
  local f = CreateFrame("Frame", nil, UIParent) f:SetSize(100, 40)
  local o, set = G.Rounded(f, "BACKGROUND", 12), {}
  for i, x in ipairs(o.c) do x.SetTexture = function(_, file) set[i] = file end end
  local function square() local s = 0 for i = 1, 4 do if set[i] == G.WHITE then s = s + 1 end end return s end
  o:Flat("BOTTOM") ok(square() == 2, "straight at the foot: two corners", square())
  o:Flat("ALL") ok(square() == 4, "the middle of a stack: no round corner")
  o:Flat(nil) ok(square() == 0 and o.flat == nil, "and round all over again")
  o:SetColorTexture(1, 0, 0, 0.5) ok(o.r == 1 and o.a == 0.5, "it knows what it wears")
  -- a key: its kind, its word, the light under the mouse
  local went, b = 0
  b = G.Key(f, { word = "GO", fn = function() went = went + 1 end })
  local fr = { G.rgb("fill") }
  b:Kind("fill") ok(b.ground.r == fr[1] and b.ground.b == fr[3], "the picked key is the filled one")
  b:Kind("quiet") ok(not b.ground:IsShown(), "a quiet one has no ground")
  b:Kind("card") ok(b.ground:IsShown(), "and has it back")
  local function run(w, what, ...) local fn = w.scripts and w.scripts[what] or w.GetScript and w:GetScript(what) assert(fn, what) return fn(w, ...) end
  ok(not b.wash:IsShown(), "dark until the mouse is on it") run(b, "OnEnter") ok(b.wash:IsShown(), "it lights up") run(b, "OnLeave") ok(not b.wash:IsShown(), "and goes dark")
  run(b, "OnClick") ok(went == 1, "a press is one press")
  -- a window: its place, the whole screen, the x
  local kept, big, sized, shut = nil, nil, 0, 0
  local w = G.Window{ title = "T", w = 400, h = 300, min = { 200, 150 }, place = function(p) kept = p end, max = function(on) big = on end, size = function() sized = sized + 1 end, close = function() shut = shut + 1 end }
  ok(not w:IsShown(), "made shut")
  w:Place({ "TOPLEFT", "TOPLEFT", 10, -20, 50, 60 })
  ok(w:GetWidth() == 200 and w:GetHeight() == 150, "never smaller than its least", w:GetWidth() .. " x " .. w:GetHeight())
  ok(sized == 1, "its addon lays it out for the size")
  w.GetPoint = function() return "TOPLEFT", UIParent, "TOPLEFT", 10, -20 end
  w:Keep() ok(kept and kept[1] == "TOPLEFT" and kept[3] == 10 and kept[4] == -20 and kept[5] == 200, "where it stands, handed over", kept and table.concat(kept, " "))
  w:Max(true) ok(big == true and w.big.sign == "window" and not w.grip:IsShown(), "the whole screen: no corner to pull")
  w:Max(false) ok(big == false and w.big.sign == "max" and w.grip:IsShown(), "and back")
  run(w.x, "OnClick") ok(shut == 1, "the x is its addon's to answer")
  -- a picture: cut to its box, never stretched, its corners round (minor 2)
  local slot = CreateFrame("Frame", nil, UIParent) slot:SetSize(200, 100)
  local p, cut = G.Picture(slot, "BORDER", 10), {}
  for i, x in ipairs(p.parts) do x.SetTexCoord = function(_, ...) cut[i] = { ... } end end
  p:Cover("Interface\\AddOns\\X\\a", 1.6)
  local top, foot = cut[2][3], cut[3][4]
  ok(math.abs(cut[1][1]) < 1e-9 and math.abs(cut[1][2] - 1) < 1e-9 and math.abs((foot - top) - 0.8) < 1e-9, "wider than the painting: its whole width, a band of its height", foot - top)
  ok(math.abs(top + foot - 1) < 1e-9, "from the middle")
  slot:SetSize(100, 100) p:Fit()
  ok(math.abs(cut[1][2] - cut[1][1] - 1 / 1.6) < 1e-9 and cut[2][3] == 0 and math.abs(cut[3][4] - 1) < 1e-9, "narrower: all its height", cut[1][2] - cut[1][1])
  ok(math.abs(cut[4][1] - cut[1][1]) < 1e-9 and math.abs(cut[7][2] - cut[1][2]) < 1e-9 and math.abs(cut[4][2] - cut[2][1]) < 1e-9, "the corners go on where the bands stop")
  -- what is painted ends before its file does (the phone's headers are 800 of 1024 wide): nothing of the empty rest is shown (minor 4)
  p:Cover("Interface\\AddOns\\X\\a", 1.6, 0.5, 0.5, { 0, 0.75, 0.1, 0.9 })
  ok(math.abs(cut[2][3] - 0.1) < 1e-9 and math.abs(cut[3][4] - 0.9) < 1e-9 and cut[1][1] > 0 and cut[1][2] < 0.75 and math.abs(cut[1][2] - cut[1][1] - 0.75 / 1.6) < 1e-9, "only the painted part of a file", cut[1][1] .. " " .. cut[1][2])
  slot:SetSize(400, 100) p:Fit()
  ok(cut[1][1] == 0 and math.abs(cut[1][2] - 0.75) < 1e-9 and cut[2][3] > 0.1 and cut[3][4] < 0.9, "and wider than it: to the paint's own edge, no further", cut[1][2])
  -- a window inside a window: the desktop of a laptop (minor 2)
  local host, at, set, par = CreateFrame("Frame", nil, UIParent), nil, nil, nil
  host:SetSize(1000, 700)
  host.GetFrameStrata, host.GetLeft, host.GetTop = function() return "MEDIUM" end, function() return 300 end, function() return 900 end
  local d = G.Window{ title = "D", w = 400, h = 300, min = { 200, 150 }, at = { "TOP", 5, -6 }, place = function(p) kept = p end }
  d.SetParent, d.SetPoint = function(_, p) par = p end, function(_, ...) set = { ... } end
  d.SetFrameStrata, d.SetScale = function(_, s) at = s end, function(self, k) self.k = k end
  d:Into(host, { 640, -44 })
  ok(par == host and at == "MEDIUM" and d.k == 1, "inside: its host's layer and size")
  d:Place(nil) ok(set[1] == "TOPLEFT" and set[2] == host and set[4] == 600 and set[5] == -44, "never over the host's edge", tostring(set[4]) .. " " .. tostring(set[5]))
  d:Place({ "TOPLEFT", "TOPLEFT", 10, -500, 1200, 200 }) ok(d:GetWidth() == 1000 and set[4] == 0 and set[5] == -500, "nor wider than it", d:GetWidth() .. " " .. set[4] .. " " .. set[5])
  d:Place({ "TOPLEFT", "TOPLEFT", 10, -20, 400, 300 }) ok(set[4] == 10 and set[5] == -20, "where it was left")
  run(d.head, "OnDragStart")
  d.GetLeft, d.GetTop, d.GetPoint = function() return 350 end, function() return 700 end, function() return set[1], set[2], set[3], set[4], set[5] end
  run(d.head, "OnDragStop") ok(set[2] == host and set[4] == 50 and set[5] == -200 and kept[3] == 50 and kept[4] == -200, "dropped: pinned to its host again, and kept", tostring(set[4]) .. " " .. tostring(set[5]))
  run(d, "OnShow") ok(d.k == 1, "shown: still its host's size")
  do                                                       -- who is in front: our own order, answered at once
    host.GetFrameLevel = function() return 5 end
    local a, b = G.Window({ title = "a", w = 100, h = 80 }), G.Window({ title = "b", w = 100, h = 80 })
    for _, w in ipairs({ a, b }) do w.GetFrameLevel = function(s) return s.level or 0 end end
    a:Into(host, { 0, 0 }) b:Into(host, { 0, 0 })
    local st = host.stack
    ok(#st == 3 and st[1] == d and st[3] == b and b.level == 5 + 3 * G.STEP and a.level == 5 + 2 * G.STEP, "a window that comes stands before the others", #st)
    a:Front() ok(st[3] == a and st[2] == b and #st == 3 and a.level == 5 + 3 * G.STEP and b.level == 5 + 2 * G.STEP, "brought to the front: the last of the row, the others under it in their order")
    a:Front() ok(#st == 3 and st[3] == a, "again: nothing changes")
    a:Into(nil) ok(#st == 2 and st[2] == b, "out on the screen: no longer in the row")
    b:Into(nil)
  end
  d:Into(nil) ok(par == UIParent and at == "HIGH" and d.k == G.Base(), "out on the screen again")
  do -- THE LINE THAT ROLLS (minor 10; Arn, 1 Jan 2027: "the header looks like a real terminal that changes depending on what the game is doing")
    local par = CreateFrame("Frame", nil, UIParent)
    local l = G.Line(par, 13, {})
    local seen, wid, runs = true, 500, nil
    l.IsVisible, l.GetWidth = function() return seen end, function() return wid end
    l.SetScript = function(_, k, fn) if k == "OnUpdate" then runs = fn end end
    local function of(list) local t = {} for i, p in ipairs(list) do t[i] = p.s end return table.concat(t, "|") end
    ok(l:Say({ "last call, ", { 5, "gold" } }) and l.said == "last call, 5" and runs == nil, "the first words are just there", l.said)
    ok(not l:Say({ "last call, ", { 5, "gold" } }), "the same again: nothing")
    local head = l.now[1].fs
    ok(l:Say({ "last call, ", { 4, "gold" } }) and runs and of(l.old) == "5" and l.now[2].new and not l.now[1].new and l.now[1].fs == head, "only the number rolls", of(l.old))
    runs(l, G.LINE.secs / 2)
    ok(l.now[1].y == 0 and l.now[2].y < 0 and l.old[1].y > 0, "half way: the old one up, the new one from below", l.now[2].y .. " " .. l.old[1].y)
    runs(l, 1) ok(runs == nil and #l.old == 0 and l.now[2].y == 0 and #l.free == 1, "then it stands, and nothing runs", #l.free)
    l:Say("roll now") ok(of(l.old) == "last call,|4" and of(l.now) == "roll now" and runs, "other words: the whole line rolls", of(l.old))
    l:Say({ "waiting on ", { "Brakka", "gold" } }) ok(#l.old == 1 and of(l.old) == "roll now", "the next one while it rolls: it is where it was going, and goes on from there", of(l.old))
    runs(l, 1)
    l:Say({ "waiting on ", { "Brakka", "good" } }) ok(of(l.old) == "Brakka", "another colour is another piece") runs(l, 1)
    seen = false l:Say("hidden") ok(runs == nil and l.said == "hidden" and l.now[1].y == 0, "nobody looks: no motion") seen = true
    wid = 90 l:Say({ "waiting on ", { "Brakkanar, Vexilion", "gold" }, " and more" }, true)
    ok(l.cut and #l.now == 1 and l.said == "waiting on Brakkanar, Vexilion and more" and l.endAt - 2 <= 90, "no room for one more letter: it ends before it, what it says is kept whole", l.endAt)
    wid = 150 l:Say({ "waiting on ", { "Brakkanar, Vexilion", "gold" }, " or more" }, true)
    ok(l.cut and #l.now == 2 and l.now[2].fs:GetText() == "Brakka..." and l.endAt - 2 <= 150, "a little room: cut at its edge", l.now[2] and l.now[2].fs:GetText())
    l:Say("")
    local fine = true for i = 1, 40 do l:Say({ i % 3 == 0 and "a" or "b ", { i, "gold" } }) if runs then runs(l, 1) end fine = fine and #l.free + #l.now <= 5 end
    ok(fine, "forty changes: the same few letters' frames over and over", #l.free)
    local w = G.Window({ says = true, w = 300, h = 80 })
    ok(w.line and w:Say("hello") and w.line.said == "hello" and w.title:GetText() == "BiS>", "a window that talks: BiS> and its line", w.title:GetText())
    ok(G.Window({ title = "q", w = 300, h = 80 }).line == nil, "one that does not: as before")
  end
  do -- the UI scale comes after the window (Arn, 26 Dec: "how come they are differnet size?")
    local ps, ue, at0, fits, after = _G.GetPhysicalScreenSize, UIParent.GetEffectiveScale, _G.C_Timer, 0, {}
    _G.GetPhysicalScreenSize = function() return 3440, 1440 end
    local function ui(n) UIParent.GetEffectiveScale = function() return n end end
    ui(0.64)
    local w = G.Window({ title = "late", w = 100, h = 80 })
    local k, prot = w.GetScale and w:GetScale() or nil, false
    w.SetScale = function(_, s) k = s end w.GetScale = function() return k end w.SetScale(w, G.Base())
    w.IsShown = function() return true end w.IsProtected = function() return prot end
    local fit = w.Fit w.Fit = function(s) fits = fits + 1 return fit(s) end
    local small = k
    ok(G.ScaleLook() == 0 and fits == 0, "nothing changed: nothing done")
    ui(768 / 1440)
    ok(G.ScaleLook() >= 1 and k == G.Base() and k > small * 1.19 and fits == 1, "the scale came late: as big as on every other screen", k)
    local lock = _G.InCombatLockdown
    ui(1) prot = true _G.InCombatLockdown = function() return true end
    G.ScaleLook() ok(k ~= G.Base(), "a window with secure things in it, in a fight: later") _G.InCombatLockdown = lock G.ScaleLook() ok(k == G.Base(), "after it")
    w.host = {} ui(0.64) local was = k G.ScaleLook() ok(k == was, "a window in a window: its host's size") w.host = nil
    w.IsShown = function() return false end G.ScaleLook() ok(k == was, "put away: when it is shown")
    _G.C_Timer = { After = function(s, fn) after[#after + 1] = { s, fn } end }
    G.lookAt = nil G.ScaleSoon() G.ScaleSoon() ok(#after == 1, "asked twice: one look") after[1][2]() G.ScaleSoon() ok(#after == 2, "and again the next time")
    G.scaleEv:GetScript("OnEvent")(G.scaleEv, "PLAYER_ENTERING_WORLD") ok(#after == 3 and after[3][1] == 3, "a loading screen: once more some seconds later", #after)
    G.lookAt, _G.C_Timer = nil, at0
    G.scaled[w] = nil
    _G.GetPhysicalScreenSize, UIParent.GetEffectiveScale = ps, ue
  end
  d:Place(nil) ok(set[1] == "TOP" and set[2] == UIParent and set[4] == 5, "at its place there")
end

print("== the letters: every line written in one place, picked by the player, never cut while a smaller size would do (Letters.lua)")
;(function()
  local L, was, D = T.Letters, _G.C_Timer, T.Deck
  local A, B = "Interface\\AddOns\\X\\A.ttf", "Interface\\AddOns\\X\\B.ttf"
  local jobs = {}
  _G.C_Timer = { After = function(s, fn) jobs[#jobs + 1] = fn end }
  local function run() local j = jobs jobs = {} for _, fn in ipairs(j) do fn() end return #j end
  local st, keepHost = D.Store(), D.HOST
  D.HOST = "BiSTools"
  L.ready = true
  local host = CreateFrame("Frame")
  local fs, win, own = host:CreateFontString(), nil, nil
  ok(L.Now() == nil and L.face == nil and #L.List() == 1, "no font file is here: as it was, one in the list", #L.List())
  L.Set(fs, 13) ok(fs.file == L.NARROW and fs.size == 13, "the phone's line as it was drawn", fs.size)
  win = T.Glass.Text(host, 13, "ink") ok(win.file == L.GAME and win.size == 13, "a window's line in the game's own, as it was", win.file)
  own = T.Glass.Text(host, 13, "ink", { font = "Interface\\mine.ttf" }) ok(own.file == "Interface\\mine.ttf", "a font of its own")

  -- A FILE COMES IN LATE
  _G.FONTS = { [A] = 2, [B] = 999 }
  local told, n0 = 0, L.n
  L.OnChange(function() told = told + 1 end)
  L.Add({ key = "atkinson", file = A })
  ok(L.Now() == L.Face("atkinson") and L.face == nil and fs.file == L.NARROW and told == 0, "his pick is the first one, but its file is not there: nothing is written in it", fs.file)
  ok(run() == 1 and L.face == nil, "asked again, one timer") run()
  ok(L.face == L.Face("atkinson") and fs.file == A and win.file == A and own.file == "Interface\\mine.ttf" and told == 1 and L.n > n0, "there: every line changes over at once, a line with its own font does not", tostring(fs.file))
  ok(run() == 0, "and nobody asks any more")
  ok(fs.size == 12 and win.size == 13, "wider letters are drawn a step smaller on the phone; a window has the room", fs.size .. " " .. win.size)
  for size = 7, L.KEEP do L.Set(fs, size) ok(fs.size == size, "small words stay as large as they were: " .. size, fs.size) end
  for _, f in ipairs(L.FACES) do local last = 0 for size = 6, 60 do local v = L.Size(f, size) ok(v <= size and v >= last and (size <= L.KEEP or v >= L.KEEP), "never larger, in order: " .. f.key, size) last = v end end
  ok(T.DECK_L.WIDER == L.Wider() and L.Wider() > 1, "the pages guess with the new width", T.DECK_L.WIDER)

  -- HIS OWN CHOICE
  ok(D.SetLook("letters", "narrow") and st.letters == "narrow" and L.face == L.Face("narrow") and fs.file == L.NARROW and win.file == L.NARROW, "Narrow is picked: everywhere, windows too", win.file)
  L.Add({ key = "slim", file = B })
  D.SetLook("letters", "slim")
  ok(st.letters == "slim" and L.face == L.Face("narrow") and fs.file == L.NARROW, "one whose file never comes: the words stay readable in what was on")
  local tries = 0 for _ = 1, 200 do if run() == 0 then break end tries = tries + 1 end
  ok(tries <= L.MOST, "asked " .. L.MOST .. " times at most", tries)
  D.SetLook("letters", "nonsense") ok(L.Now() == L.Face("atkinson"), "a name nobody knows = the first one")
  st.letters = nil L.Look() ok(L.face == L.Face("atkinson"), "no choice = the first one")

  -- IT FITS, OR IT GETS SMALLER
  local W = 60
  _G.MEASURE = function(s, size) return #(s or "") * size * 0.5 end
  fs.GetWidth = function() return W end
  L.Set(fs, 13) fs.said = "0123456789" fs:SetText(fs.said)
  ok(L.Fit(fs) and fs.size == 12, "it fits: left alone", fs.size)
  W = 50 ok(L.Fit(fs) and fs.size == 10 and fs.less == 2, "less room: just as much smaller as it needs", fs.size)
  local sets, set = 0, fs.SetFont fs.SetFont = function(...) sets = sets + 1 return set(...) end
  L.Fit(fs) ok(sets == 0, "the same again: nothing is measured or written", sets)
  W = 60 L.Fit(fs) ok(fs.size == 12, "room again: large again", fs.size)
  W = 20 ok(L.Fit(fs) == false and fs.size == L.LEAST and L.lost[fs.said], "never under the least; what is lost is written down", fs.size)
  fs.dots = true sets = 0 L.Fit(fs) ok(sets == 0, "somebody's own words may end in dots") fs.dots = nil
  L.Set(fs, 7) L.Fit(fs) ok(fs.size == 7, "smaller than that to begin with: not smaller still", fs.size)
  fs.wraps, fs.cut = true, true L.Set(fs, 13) L.Fit(fs) ok(fs.size == L.LEAST, "words on several lines: cut = smaller too", fs.size) fs.wraps, fs.cut = nil, nil
  fs.GetUnboundedStringWidth = function() return "SECRET" end L.Set(fs, 13) ok(L.Fit(fs) and fs.size == 12, "a width the client does not say: left alone", fs.size)
  fs.GetUnboundedStringWidth = function(s) return #s.text * s.size * (s.file == L.NARROW and 0.35 or 0.5) end W = 30
  L.Set(fs, 13) ok(L.Fit(fs) and fs.file == L.NARROW and fs.size == 8 and not L.lost["x"], "too wide at the smallest: this line in the narrow letters (Nebbinator in Mono, PLAY #30)", fs.size)
  W = 60 ok(L.Fit(fs) and fs.file ~= L.NARROW and fs.size == 12, "room again: its own letters again", fs.file)
  W = 30 L.Fit(fs) L.Set(fs, 13) ok(fs.file ~= L.NARROW and fs.size == 12, "written anew: its own letters", fs.file)
  local no = node("FontString", UIParent) local real = no.SetFont no.SetFont = function(s, file, px) if file ~= L.NARROW then return false end return real(s, file, px) end
  L.Set(no, 13) no:SetText("") ok(no.file == L.NARROW and no.size == 13 and L.fell > 0, "a font the client refuses: never a line without any", no.size)
  _G.MEASURE = nil

  -- THE LOOK PAGE: every font by its name, in its own letters
  local r for _, x in ipairs(D.LookRows()) do if x.text == "Letters" then r = x end end
  ok(r and r.seg.values[r.seg.at] == "Atkinson" and #r.seg.values == #L.List() and r.seg.one[1] == "atkinson" and r.sub:find("slash"), "the row: which is on, what it is", r and r.sub)
  r.seg.pick(#r.seg.values) ok(st.letters == L.List()[#L.List()].key, "a press picks", st.letters)

  -- THE FILES (the kit's part "letters"): handed in by whoever carries them, from its own folder; all of them are there, each a plain font of a size to ship
  do
    local got, add = {}, L.Add
    L.Add = function(x) got[x.key] = x.file end
    assert(loadfile("LettersFiles.lua"))("BiSTools")
    local n = 0
    for key, file in pairs(got) do
      n = n + 1
      local name = file:match("^Interface\\AddOns\\BiSTools\\Libs\\BiSKit\\(.+)$")
      local h = name and io.open(name, "rb") local bytes = h and h:read("*a") or "" if h then h:close() end
      ok(L.Face(key) and #bytes > 15000 and #bytes < 60000 and bytes:sub(1, 4) == "\0\1\0\0", "a font file that is there: " .. key, tostring(name) .. " " .. #bytes)
    end
    ok(n == 3, "three of them", n)
    got, T.LETTERSFILES_MINOR = {}, nil assert(loadfile("LettersFiles.lua"))("BiSTheme") ok(got.atkinson == "Interface\\AddOns\\BiSTheme\\BiSLettersA.ttf", "the library by itself: beside it", got.atkinson)
    got = {} assert(loadfile("LettersFiles.lua"))("BiSShell") ok(next(got) == nil, "a second addon with the same files: the first ones do")
    L.Add = add
  end

  -- as it was
  for _, f in ipairs(L.FACES) do if f.key ~= "narrow" then f.file = nil end end
  _G.C_Timer, _G.FONTS, st.letters = was, nil, nil
  L.Look() D.HOST = keepHost ok(L.face == nil, "no files: as it was again")
end)()
;(function()
-- WHAT YOU MAY MEAN, UNDER THE SEARCH LINE (DeckFind.lua, 30 Dec 2026)
  local keep, keepG = { D.setFrom, D.brain, D.frame.find }, {}
  for _, k in ipairs({ "GetNumGuildMembers", "GetGuildRosterInfo", "C_PartyInfo" }) do keepG[k] = rawget(_G, k) end
  assert(loadfile("Ask.lua"))() assert(loadfile("DeckFind.lua"))()
  local Q, st = T.Ask, D.Store()
  st.find, st.used = nil, nil
  D.setList, D.trail, D.page, D.fight, D.appFind, D.brain = nil, {}, "home", nil, nil, nil
  local alerts, mode, asked, invited = true, 1, {}, {}
  D.setFrom = { BiSFd = function() return { { key = "riv", name = "Rivals", about = "Who you fight.", on = function() return true end, set = function() end, rows = function() return {
    { text = "Griefer alerts", sw = alerts, act = { fn = function() alerts = not alerts end } },
    { text = "Marks", seg = { values = { "Skull", "Cross" }, at = mode, pick = function(i) mode = i end } },
    { text = "Keep for", ask = false, seg = { values = { "Short", "Long" }, at = 1, pick = function() error("only on its page") end } }, { text = "Farthest", less = { fn = print }, more = { fn = print } }, { text = "Wipe it all", act = { fn = function() error("never from a line") end } } } end } } end }
  _G.GetNumGuildMembers = function() return 2 end
  _G.GetGuildRosterInfo = function(i) return i == 1 and "Grisela Holt" or "Kestra Dawn", nil, nil, nil, nil, nil, nil, nil, true end
  _G.C_PartyInfo = { InviteUnit = function(n) invited[#invited + 1] = n end }
  D.Register{ owner = "BiSFd", key = "grip", name = "Gripbook", icon = "G", page = { tabs = function() return { "ONE", "TWO 3", "GRIPBOOK", "SETTINGS" } end, rows = function() return {} end } }
  D.Show() D.Paint()
  local e = D.frame.find
  local function typed(w) D.page = "home" D.Paint() e.text = w e.scripts.OnTextChanged(e, true) D.Paint() end
  local function line() return e:GetText() end
  local function topOf(w) return -w.pts[#w.pts][5] end
  local function row(s) for i = 1, count("row") do if find("row", i).a.text == s then return find("row", i) end end end
  typed("gri")
  ok(count("app") == 1 and count("row") >= 2 and row("Griefer alerts"), "the apps as icons, then the rest in a list", count("app") .. "/" .. count("row"))
  ok(topOf(row("Griefer alerts")) > topOf(find("app")) and row("Griefer alerts").c.text == "Rivals, now on", "under them, with what it is now", row("Griefer alerts") and row("Griefer alerts").c.text)
  ok(e.ghost.shown and e.ghost.text == "pbook", "the grey letters finish the app that begins so", e.ghost.text) ok(e.wide.alpha == 0, "the word that only measures is never seen", e.wide.alpha)
  e.scripts.OnTabPressed(e) D.Paint() ok(line() == "Gripbook" and D.page == "home", "Tab writes it, no more", line())
  -- a sentence: the setting itself, with its key, on the line's own page
  typed("how do i turn off the griefer alerts") local g = row("Griefer alerts") ok(g and tostring(g.aloud):find(", on", 1, true) and D.page == "home", "a sentence finds the setting it means, as the switch it is", g and g.aloud)
  local was = alerts click(g) D.Paint() ok(alerts == not was and tostring(row("Griefer alerts").aloud):find(", off", 1, true) and line() == "how do i turn off the griefer alerts", "pressed there: done, and the row says so", tostring(alerts)) click(row("Griefer alerts")) D.Paint() ok(alerts == was, "and back")
  typed("make the phone bigger") local sc = st.scale or 1 ok(row("Phone size") ~= nil, "the phone's own size") click(find("plus")) D.Paint() ok((st.scale or 1) > sc, "one step bigger", st.scale) click(find("less")) D.Paint() ok(math.abs((st.scale or 1) - sc) < 0.001, "and one back", st.scale) D.SetScale(sc) typed("why did we wipe on that") ok(not row("Phone size") and count("row") <= 1, "nothing meant: nothing offered", count("row"))
  typed("gri")
  typed("griefer") ok(e.ghost.text == " alerts ", "and any other thing", e.ghost.text) e.scripts.OnTabPressed(e) D.Paint()
  ok(line() == "Griefer alerts " and alerts and row("off"), "then what can stand behind it", line())
  e.scripts.OnArrowPressed(e, "DOWN") D.Paint() ok(row("on").lit and not row("off").lit, "the arrows") e.scripts.OnArrowPressed(e, "DOWN") D.Paint() ok(row("off").lit and not row("on").lit and e.ghost.text == "off", "one further", e.ghost.text)
  local jobs, keepT = {}, _G.C_Timer _G.C_Timer = { After = function(s, fn) jobs[#jobs + 1] = { s, fn } end }
  local function later() local l = jobs jobs = {} for _, j in ipairs(l) do j[2]() end D.Paint() return l[1] and l[1][1] end
  e.scripts.OnTabPressed(e) D.Paint() ok(line() == "Griefer alerts off" and alerts == true and D.page == "home", "Tab only writes it") ok(not e.ghost.shown, "nothing left to finish")
  e.scripts.OnEnterPressed(e) D.Paint() ok(alerts == false and row("Griefer alerts: off."), "Enter on the whole line does it", tostring(alerts)) alerts = true
  typed("griefer alerts ") e.scripts.OnArrowPressed(e, "UP") D.Paint() ok(row("off").lit, "stood on") e.scripts.OnEnterPressed(e) D.Paint() ok(alerts == false and row("Griefer alerts: off."), "Enter on an offer that is all there is to say: done, no second Enter", tostring(alerts))
  D.fight = true D.Paint() ok(row("Griefer alerts: off.") and not row("Griefer alerts: off.").act, "in a fight there is no UNDO: nothing is switched there") D.fight = nil D.Paint()
  click(row("Griefer alerts: off.")) D.Paint() ok(alerts == true and line() == "" and D.appFind == nil, "UNDO")
  typed("gripb") later() ok(line() == "gripb" and D.appFind == "gripb", "the answer before it is long gone: what you type now stays", line())
  typed("griefer alerts off") e.scripts.OnEnterPressed(e) D.Paint() ok(row("Griefer alerts: off."), "said") ok(later() == D.FIND.UNDO and D.FIND.UNDO > D.FIND.SHOWN and line() == "" and D.appFind == nil and not row("Griefer alerts: off."), "with an UNDO it stands longer, then home by itself", line()) alerts = true
  typed("marks cross") e.scripts.OnEnterPressed(e) ok(mode == 2, "a choice by its name")
  typed("wipe") ok(not row("Wipe it all"), "a row that only does something is not offered") typed("keep for") e.scripts.OnEnterPressed(e) ok(D.page == "set:BiSFd:riv", "a row that keeps itself off the line: its page", D.page) typed("farthest") e.scripts.OnEnterPressed(e) ok(D.page == "set:BiSFd:riv", "a number: its page", D.page)
  typed("rivals sett") click(row("Rivals settings")) ok(D.page == "set:BiSFd:riv" and D.appFind == nil, "one click: its settings page", D.page)
  typed("gripbook ") ok(not row("Gripbook gripbook") and not row("Gripbook settings"), "no page twice") typed("gripbook tw") e.scripts.OnTabPressed(e) e.scripts.OnEnterPressed(e) ok(D.page == "BiSFd:grip" and D.defs["BiSFd:grip"].tab == 2, "a page inside an app", D.page)
  typed("invite gri") ok(row("Grisela Holt") and #invited == 0, "a name") e.scripts.OnTabPressed(e) D.Paint() ok(line() == "Invite Grisela Holt" and #invited == 0, "written", line()) e.scripts.OnEnterPressed(e) D.Paint() ok(invited[1] == "Grisela Holt" and row("Asked Grisela Holt into your group."), "and asked, by your Enter")
  -- Arn, 31 Dec: "i click the box and its left at theis window then i have to click enter after i click enter it stays at this window"
  jobs = {} typed("invite kes") click(row("Kestra Dawn")) D.Paint() ok(#invited == 2 and invited[2] == "Kestra Dawn" and row("Asked Kestra Dawn into your group."), "one click on the name asks them", tostring(invited[2]))
  ok(later() == D.FIND.SHOWN and line() == "" and D.appFind == nil and not row("Asked Kestra Dawn into your group.") and D.page == "home", "two seconds later home is back by itself", line())
  typed("invit") click(row("Invite")) D.Paint() ok(line() == "Invite " and #invited == 2 and row("Grisela Holt"), "half a line waits for its name", line())
  do local real = _G.C_PartyInfo.InviteUnit _G.C_PartyInfo.InviteUnit = function() error("no") end jobs = {} typed("invite kes") click(row("Kestra Dawn")) D.Paint() ok(row("Invite did not answer.") and #jobs == 0, "what did not work stays there") _G.C_PartyInfo.InviteUnit = real table.remove(invited) end
  T.Ask.Sign{ owner = "BiSTx", order = 90, title = "x", list = function() return { { key = "ad", name = "Gridad", about = "send it", care = "press", run = function() error("only by Enter") end } } end } typed("grida") click(row("Gridad")) D.Paint() ok(line() == "Gridad" and row("Gridad did not answer.") == nil, "a bare command is written first: it may send something", line())
  ok(D.FindWhole({ value = "all", x = { e = {} } }) and not D.FindWhole({ value = "all", x = { e = { written = true } } }), "an entry that says so is written first, whatever stands behind it") T.Ask.by.BiSTx = nil T.Ask.Old()
  typed("invite nobody") e.scripts.OnEnterPressed(e) ok(#invited == 1, "nobody called that: nobody asked")
  typed("zzz") ok(row("Nothing is called that."), "it says when there is nothing")
  _G.C_Timer = keepT
  -- with somebody to ask behind it
  D.Register{ owner = "BiSFd", key = "ask", name = "Ask it", icon = "?", hidden = true, page = { rows = function() return {} end } }
  D.Brain{ id = "BiSFd:ask", hint = "search or ask", by = "powered by X", ask = function(w) asked[#asked + 1] = w end }
  typed("griefer") click(row('Ask "griefer"')) ok(asked[1] == "griefer", "the last line asks", tostring(asked[1]))
  typed("griefer a lot") e.scripts.OnEnterPressed(e) ok(asked[2] == "griefer a lot" and alerts == true, "a line nobody here knows whole: asked, never guessed") D.brain = nil
  -- his picks as switches
  st.find = { look = "list" } typed("gri") ok(count("app") == 0 and row("Gripbook") and row("Griefer alerts"), "one list") click(row("Gripbook")) ok(D.page == "BiSFd:grip", "an app there opens")
  st.find = { look = "keys" } typed("gri") ok(count("key") >= 2 and not row("Griefer alerts") and count("app") >= 1, "small keys", count("key")) for i = 1, count("key") do if find("key", i).a.text == "Griefer alerts" then click(find("key", i)) break end end ok(line() == "Griefer alerts ", "press one", line())
  st.find = { look = "apps" } typed("gri") ok(count("row") == 0 and count("app") == 1, "apps only") typed("griefer alerts off") e.scripts.OnEnterPressed(e) ok(alerts == true, "and it does nothing else")
  st.find = { ghost = false } typed("griefer") ok(not e.ghost.shown, "no grey letters") e.scripts.OnTabPressed(e) ok(line() == "Griefer alerts ", "Tab still writes") st.find = nil
  local rows = D.FindRows() rows[1].seg.pick(2) ok(D.FindHow().look == "list", "a pick is kept") rows[1].seg.pick(1) ok(D.FindHow().look == nil, "the first one = nothing to keep") rows[2].act.fn() ok(D.FindHow().ghost == false, "grey letters off") D.FindRows()[2].act.fn() ok(D.FindHow().ghost == nil, "and on") rows[3].seg.pick(2) ok(D.FindHow().first == "near", "who is closest") rows[3].seg.pick(1)
  local has for _, x in ipairs(D.SettingsList()) do if x.id == "set:find" then has = true end end ok(has, "its page in the settings")
  -- it learns; it keeps nothing; a fight
  typed("griefer") e.scripts.OnTabPressed(e) ok(next(st.used.did) ~= nil, "what you took is counted") rows[4].act.fn() ok(next(st.used.did) == nil, "until you say forget")
  typed("griefer") ok(D.findMemo ~= nil, "typed: asked once") typed("") ok(D.findMemo == nil and Q.index == nil, "an empty line: nothing kept")
  typed("griefer") D.fight = true D.FindRest() D.Paint() ok(count("row") == 0 and not e.ghost.shown, "no offers in a fight") e.scripts.OnTabPressed(e) D.fight = nil
  -- every size: nothing over the foot, nothing over another
  for _, s in ipairs({ { 220, 300 }, { 220, 360 }, { 260, 462 }, { 325, 577 }, { 600, 420 } }) do
    for _, v in ipairs({ { kind = "home", find = true, apps = 4, rows = 6 }, { kind = "home", find = true, apps = 0, rows = 8 }, { kind = "home", find = true, apps = 9, chips = 6, cards = 2 } }) do
      for _, sw in ipairs({ {}, { words = false } }) do
        local n_ = 0 for a, x in ipairs((T.DeckLayout(v, s[1], s[2], sw))) do
          if x.kind == "row" then n_ = n_ + 1 end
          if x.y + x.h > s[2] + 0.5 or x.x + x.w > s[1] + 0.5 then ok(false, "off the page: " .. x.kind, s[1] .. "x" .. s[2]) end
          for b, y in ipairs((T.DeckLayout(v, s[1], s[2], sw))) do if a < b and (x.kind == "row" or x.kind == "key") and not y.under and y.x < x.x + x.w - 0.5 and y.x + y.w > x.x + 0.5 and y.y < x.y + x.h - 0.5 and y.y + y.h > x.y + 0.5 then ok(false, x.kind .. " over " .. y.kind, s[1] .. "x" .. s[2]) end end
        end
        if v.rows and s[2] >= 462 then ok(n_ >= 5, "room for five", n_ .. " at " .. s[1] .. "x" .. s[2]) end
      end
    end
  end
  for _, k in ipairs({ "grip", "ask" }) do D.defs["BiSFd:" .. k] = nil end
  for _, k in ipairs({ "GetNumGuildMembers", "GetGuildRosterInfo", "C_PartyInfo" }) do _G[k] = keepG[k] end
  D.setFrom, D.brain, D.setList, D.sorted, D.appFind, D.page, st.find, st.used = keep[1], keep[2], nil, nil, nil, "home", nil, nil
end)()
print(string.format("== deck skin %s (%d checks)", fails == 0 and "ok" or ("FAILED " .. fails), n))
os.exit(fails == 0 and 0 or 1)
