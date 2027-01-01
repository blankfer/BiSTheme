-- BiSTheme / dev / picture.lua -- the phone drawn without the game, by its real code: every texture and word where the kit puts it.
--   cd BiSTheme && lua5.1 dev/picture.lua out.html      then open it (or: msedge --headless --screenshot=x.png file:///...)
-- A look at the looks, not a test: letters are the PC's Arial Narrow, pictures are plain squares.
local ROOT = { kind = "root", x = 0, y = 0, w = 1800, h = 1200 }
local all = {}
local AT = { TOPLEFT = { 0, 0 }, TOP = { 0.5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { 0.5, 1 }, BOTTOMRIGHT = { 1, 1 } }
local NARROW = 0.44
local function node(kind, parent)
  local f = { kind = kind, parent = parent, shown = true, pts = {}, alpha = 1, level = parent and (parent.level or 0) + (kind == "Texture" and 0 or 1) or 1, scripts = {}, born = #all + 1, px = 12 }
  all[#all + 1] = f
  local M = {}
  function M:Show() if not self.shown then self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end end
  function M:Hide() if self.shown then self.shown = false if self.scripts.OnHide then self.scripts.OnHide(self) end end end
  function M:SetShown(v) if v then self:Show() else self:Hide() end end
  function M:IsShown() return self.shown end
  function M:IsVisible() local p = self while p do if p.shown == false then return false end p = p.parent end return true end
  function M:SetScript(k, fn) self.scripts[k] = fn end
  function M:GetScript(k) return self.scripts[k] end
  function M:SetPoint(p, rel, rp, x, y)
    if type(rel) == "number" then x, y, rel, rp = rel, rp, nil, nil elseif type(rp) == "number" then x, y, rp = rp, x, nil end
    self.pts[p] = { rel or self.parent or ROOT, rp or p, x or 0, y or 0 }
  end
  function M:ClearAllPoints() self.pts = {} end
  function M:SetAllPoints(to) self.pts = { TOPLEFT = { to or self.parent, "TOPLEFT", 0, 0 }, BOTTOMRIGHT = { to or self.parent, "BOTTOMRIGHT", 0, 0 } } end
  function M:SetSize(w, h) self.w, self.h = w, h end
  function M:SetWidth(w) self.w = w end
  function M:SetHeight(h) self.h = h end
  function M:GetWidth() return self.w or 0 end
  function M:GetHeight() return self.h or 0 end
  function M:SetAlpha(a) self.alpha = a end
  function M:GetAlpha() return self.alpha end
  function M:SetScale(k) self.drawnAt = k end
  function M:GetScale() return 1 end
  function M:GetEffectiveScale() return 1 end
  function M:SetFrameLevel(l) self.level = l end
  function M:GetFrameLevel() return self.level end
  function M:StartMoving() end function M:StopMovingOrSizing() end
  function M:SetColorTexture(r, g, b, a) self.col, self.solid, self.tex = { r, g, b, a or 1 }, true, nil end
  function M:CreateMaskTexture() local m = node("Mask", self) return m end
  function M:AddMaskTexture(m) self.mask = m end
  function M:SetVertexColor(r, g, b, a) self.col = { r, g, b, a or 1 } end
  function M:SetTexture(t) self.tex = t end
  function M:SetRotation(r) self.rot = r end
  function M:SetTexCoord(a, b, c, d) self.co = { a, b, c, d } end
  function M:SetDrawLayer(l, s) self.layer, self.sub = l, s or 0 end
  function M:SetFont(_, s) self.px = s end
  function M:SetTextColor(r, g, b) self.col = { r, g, b, 1 } end
  function M:SetText(t) self.text = t end
  function M:GetText() return self.text end
  function M:SetJustifyH(j) self.just = j end
  function M:SetJustifyV(j) self.justV = j end
  function M:SetWordWrap(v) self.wrap = v end
  function M:GetStringWidth() local s = tostring(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") local _, caps = s:gsub("[%u%d]", "") return (#s * NARROW + caps * 0.09) * self.px + 2 end
  function M:IsTruncated() return false end
  M.GetUnboundedStringWidth = M.GetStringWidth
  function M:SetParent(p) self.parent = p end
  function M:SetClipsChildren(v) self.clips = v end
  function M:GetParent() return self.parent end
  function M:CreateTexture(_, layer, _, sub) local x = node("Texture", self) x.layer, x.sub = layer or "ARTWORK", sub or 0 return x end
  function M:CreateFontString(_, layer) local x = node("FontString", self) x.layer, x.sub, x.col = layer or "OVERLAY", 0, { 1, 1, 1, 1 } return x end
  function M:CreateLine() local x = node("Line", self) x.layer, x.sub = "OVERLAY", 0 return x end
  function M:SetStartPoint(p, _, x, y) self.p1, self.low, self.mid = { x, y }, p == "BOTTOMLEFT", p == "CENTER" end
  function M:SetEndPoint(_, _, x, y) self.p2 = { x, y } end
  function M:SetThickness(t) self.thick = t end
  function M:SetGradient(_, a, b) self.grad = { a, b } end
  function M:HasFocus() return false end
  return setmetatable(f, { __index = function(_, k) return M[k] or (type(k) == "string" and k:match("^%u") and function() end) or nil end })
end
function CreateFrame(kind, name, parent) local f = node(kind, parent or ROOT) if kind == "PlayerModel" then local h = f:CreateTexture(nil, "ARTWORK") h:SetTexture("head") h:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0) h:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0) f.GetModelFileID = function() return 1 end end if name then _G[name] = f end return f end
UIParent = ROOT ROOT.GetWidth = function() return 1800 end ROOT.GetHeight = function() return 1200 end ROOT.shown = true
UISpecialFrames, issecretvalue = {}, nil
function GetTime() return 100 end
function GetCursorPosition() return 500, 500 end
function GetServerTime() return 1000 end
function InCombatLockdown() return false end
function UnitGUID() return "p" end
date = function(f) return f == "%H" and "20" or f:find("%A", 1, true) and "Wednesday, December 23" or "16:16" end
RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }

for _, f in ipairs({ "BiSTheme.lua", "Hub.lua", "Console.lua", "Motion.lua", "Pad.lua", "DeckLayout.lua", "Letters.lua", "DeckLook.lua", "Glass.lua", "Deck.lua", "DeckScroll.lua", "DeckNav.lua", "DeckFace.lua", "DeckFamily.lua", "DeckStatus.lua", "DeckRing.lua", "DeckLive.lua", "DeckTalk.lua", "DeckNotify.lua", "DeckWall.lua", "DeckShow.lua", "DeckPins.lua", "DeckWindows.lua", "DeckAPI.lua", "DeckStore.lua", "DeckStorePage.lua", "DeckHub.lua" }) do assert(loadfile(f))() end
local T = BiSTheme
local D = T.Deck
local store = {}
local function nop() end
for _, x in ipairs({ "Consumes:9", "Flipper", "Gold", "Processing:4", "PvP", "Recipes", "Shop", "Apps", "BG", "Bosses", "Farm", "FM", "Gamba", "Healing", "Innervate", "Jobs", "Map", "Memories", "Nebbinator:53", "Party", "Rides", "Run:1", "Shell", "Social", "Tools", "XP" }) do
  local name, n = x:match("^(%a+):?(%d*)$")
  D.Register{ owner = "Pic", key = name, name = name, store = function() return store end, badge = n ~= "" and function() return tonumber(n) end or nil, about = "x", page = { rows = function() return {} end },
    card = name == "Consumes" and { prio = function() return 6 end, lines = function() return { "CONSUMES", "", "5 in your bank", "9", "red", hot = true } end, buttons = function() return { { word = "GET", fn = nop } } end } or nil }
end
local function item(n, r, ink) return { text = n, right = r, ink = ink, pic = "x", act = { chip = false, fn = nop } } end
D.Register{ owner = "Pic", key = "con", name = "Consumes", hidden = true, page = { kicker = function() return "Resto, 9 missing" end, tabs = function() return { "TONIGHT", "AUCTION", "SETTINGS" } end,
  boxes = function() return { { "ON YOU", 1, "good" }, { "LOW", 0 }, { "IN BAGS", 0 }, { "MISSING", 9, "red" } } end,
  big = function() return { word = "TARGET AND MARK", fn = nop } end, keys = function() return { { word = "SKIP", fn = nop }, { word = "PRICES", fn = nop } } end,
  rows = function() return { { text = "FLASK AND ELIXIRS", head = true }, item("Flask of Distilled Wisdom", "In bank 1", "gold"), item("Mageblood Elixir", "In bank 26", "gold"), item("Kreeg's Stout", "Missing", "red"),
    { text = "HABITS", head = true }, { text = "Cheaper ones count", sw = true, act = { fn = nop } }, { text = "Eat before the pull", sw = false, act = { fn = nop } }, { text = "Priestess", tint = "PRIEST", right = "helps", act = { fn = nop } }, { text = "Totemguy", tint = "SHAMAN", right = "helps" } } end } }
D.Register{ owner = "Pic", key = "nav", name = "Nav", hidden = true, page = { kicker = function() return "Stop 12 of 81" end, tabs = function() return { "GO", "LIST", "SETTINGS" } end,
  hero = function() return { art = "nav", share = 0.5, big = "43 yd", small = "Blood of Heroes", file = "arrow", turn = function() return 0 end, look = { icon = "blood" } } end,
  big = function() return { word = "NOTHING THERE", fn = nop } end, keys = function() return { { word = "RECALL", fn = nop, best = true }, { word = "LINES OFF", fn = nop }, { word = "END", fn = nop } } end, rows = function() return { { text = "Got", right = "0" } } end } }
D.SettingsFrom("Pic", function() return { { key = "a", name = "Consumes", on = function() return true end, set = nop }, { key = "b", name = "Rivals", on = function() return false end, set = nop } } end)
if D.FACE then D.FACE.rim = "rim" end
T.DECK_LOGIN = true

local out = {}
local LAYER = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3, HIGHLIGHT = 4 }
local function eff(f) local k = 1 while f and f ~= ROOT do k = k * (f.drawnAt or 1) f = f.parent end return k end      -- (only a page in the store is drawn smaller; the phone's own SIZE is not)
local box
function box(f)
  if f == ROOT or not f.pts then return ROOT.x, ROOT.y, ROOT.w, ROOT.h end
  local l, r, t, b, cx, cy
  local s = eff(f)
  for p, a in pairs(f.pts) do
    local x, y, w, h = box(a[1])
    local ax, ay = x + w * AT[a[2]][1] + a[3] * s, y + h * AT[a[2]][2] - a[4] * s
    local k = AT[p]
    if k[1] == 0 then l = ax elseif k[1] == 1 then r = ax else cx = ax end
    if k[2] == 0 then t = ay elseif k[2] == 1 then b = ay else cy = ay end
  end
  local w, h = (tonumber(f.w) or 0) * s, (tonumber(f.h) or 0) * s      -- (a piece may keep something of its own under that name)
  if f.kind == "FontString" then w, h = l and r and r - l or f:GetStringWidth() * s, t and b and b - t or f.px * 1.15 * s end
  if l and r then w = r - l elseif l then r = l + w elseif r then l = r - w else l = (cx or 0) - w / 2 end
  if t and b then h = b - t elseif t then b = t + h elseif b then t = b - h else t = (cy or 0) - h / 2 end
  return l, t, w, h
end
local function rgba(c, a) return ("rgba(%d,%d,%d,%.3f)"):format(c[1] * 255, c[2] * 255, c[3] * 255, (c[4] or 1) * a) end
local function esc(s) return (tostring(s):gsub("|c%x%x(%x%x%x%x%x%x)", ""):gsub("|r", ""):gsub("&", "&amp;"):gsub("<", "&lt;")) end
local function under(f, root) local a, p = 1, f while p do if p.shown == false then return nil end a = a * (p.alpha or 1) if p == root then return a end p = p.parent end end
local function draw(root, ox, oy, name)
  local list = {}
  for _, f in ipairs(all) do if f.kind == "Texture" or f.kind == "FontString" or f.kind == "Line" then local a = under(f, root) if a and a > 0 then list[#list + 1] = { f, a } end end end
  -- (a frame that cuts is drawn whole at its own level, before what else stands on that level: Arn's dark wallpapers, 24 Dec)
  local function on(f) local at, p = f.parent.level, f.parent while p and p ~= root do if p.clips and p.level <= at then at = p.level - 0.5 + math.min(0.4, (f.parent.level - p.level) * 0.01) end p = p.parent end return at end
  local function rank(f) return on(f), LAYER[f.layer] or 2, f.kind == "FontString" and 99 or f.sub or 0, f.born end
  table.sort(list, function(x, y) local a, b, c, d = rank(x[1]) local e, g, h, i = rank(y[1]) if a ~= e then return a < e end if b ~= g then return b < g end if c ~= h then return c < h end return d < i end)
  local rx, ry = box(root)
  local function put(s) out[#out + 1] = s end
  put(('<div style="position:absolute;left:%dpx;top:%dpx;color:#fff;font:600 15px Arial">%s</div>'):format(ox, oy - 36, name))
  for _, x in ipairs(list) do
    local f, a = x[1], x[2]
    if f.kind == "Line" then
      local px, py, pw, ph = box(f.parent)
      if f.low then py = py + ph elseif f.mid then px, py = px + pw / 2, py + ph / 2 end
      if f.p1 and f.p2 then put(('<svg style="position:absolute;left:0;top:0;overflow:visible" width="1" height="1"><line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="%.1f"/></svg>'):format(px - rx + ox + f.p1[1], py - ry + oy - f.p1[2], px - rx + ox + f.p2[1], py - ry + oy - f.p2[2], rgba(f.col or { 1, 1, 1, 1 }, a), f.thick or 1)) end
    else
      local l, t, w, h = box(f)
      local at = ("position:absolute;left:%.2fpx;top:%.2fpx;width:%.2fpx;height:%.2fpx;"):format(l - rx + ox, t - ry + oy, w, h)
      local cut = f.parent while cut and cut ~= root and not cut.clips do cut = cut.parent end      -- (a window that cuts: DeckScroll.lua)
      if cut and cut.clips then
        local cl, ct, cw, ch = box(cut)
        if f.tex and tostring(f.tex):find("^walls/") then at = at .. ("clip-path:inset(%.2fpx %.2fpx %.2fpx %.2fpx);"):format(math.max(0, ct - t), math.max(0, l + w - cl - cw), math.max(0, t + h - ct - ch), math.max(0, cl - l)) end
        if at:find("clip%-path") then
        elseif t + h <= ct or t >= ct + ch then at = at .. "display:none;" .. "visibility:hidden;"
        elseif t < ct or t + h > ct + ch then at = at .. ("clip-path:inset(%.2fpx -99px %.2fpx -99px);"):format(math.max(0, ct - t), math.max(0, t + h - ct - ch)) end
      end
      if f.kind == "FontString" then
        if f.text and f.text ~= "" then
          put(('<div style="%sdisplay:flex;align-items:%s;justify-content:%s;color:%s;font:%.1fpx \'Arial Narrow\',Arial;line-height:1.15;white-space:%s;overflow:%s;text-align:%s"><span>%s</span></div>'):format(at, f.justV == "TOP" and "flex-start" or "center",
            f.just == "RIGHT" and "flex-end" or f.just == "LEFT" and "flex-start" or "center", rgba(f.col, a), f.px * eff(f), f.wrap and "normal" or "nowrap", (f.wrap or not (l and r)) and "visible" or "hidden", (f.just or "center"):lower(), esc(f.text)))
        end
      elseif f.tex and tostring(f.tex):find("^walls/") then    -- (a real picture: its cut, or turned over)
        local c = f.co or { 0, 1, 0, 1 }
        local u, v = math.abs(c[2] - c[1]), math.abs(c[4] - c[3])
        local u0, v0 = math.min(c[1], c[2]), math.min(c[3], c[4])
        if f.mask and not at:find("clip%-path") then at = at .. "clip-path:inset(0 round 20px);" elseif f.mask then at = at:gsub("clip%-path:inset%((.-)%);", "clip-path:inset(%1 round 20px);") end
        put(('<div style="%sopacity:%.3f;background:url(%s.png);background-size:%.2f%% %.2f%%;background-position:%.2f%% %.2f%%;transform:scale(%d,%d);%s"></div>'):format(at, a * (f.col and f.col[4] or 1), f.tex, 100 / u, 100 / v,
          u < 0.999 and u0 / (1 - u) * 100 or 0, v < 0.999 and v0 / (1 - v) * 100 or 0, c[1] > c[2] and -1 or 1, c[3] > c[4] and -1 or 1, (f.tex == "walls/corner" or f.col and f.col[1] < 0.2) and "filter:brightness(" .. (f.col and f.tex ~= "walls/corner" and f.col[1] * 1.3 or 0) .. ")" or ""))
      elseif f.grad then
        put(('<div style="%sbackground:linear-gradient(to top,%s,%s)"></div>'):format(at, rgba(f.grad[1], a), rgba(f.grad[2], a)))
      elseif f.tex == "rim" then                              -- (DeckFace.lua: the round frame's rim, a hole of 0.71)
        put(('<div style="%sborder-radius:50%%;background:radial-gradient(closest-side,transparent 70%%,%s 72%%)"></div>'):format(at, rgba(f.col, a)))
      elseif f.col and w > 0 and h > 0 and (f.solid or f.tex) and not tostring(f.tex or ""):find("^art/") then
        local round = ""
        if f.tex == D.DISC then
          local c = f.co
          if c and c[2] - c[1] < 0.9 then local k = (c[1] == 0 and (c[3] == 0 and "top-left" or "bottom-left") or (c[3] == 0 and "top-right" or "bottom-right")) round = ("border-%s-radius:%.2fpx;"):format(k, w) else round = "border-radius:50%;" end
        elseif f.tex == "arrow" then round = "clip-path:polygon(50% 5%,85% 90%,50% 70%,15% 90%);" .. (f.rot and ("transform:rotate(%.2frad);"):format(-f.rot) or "") end
        put(('<div style="%s%sbackground:%s"></div>'):format(at, round, rgba(f.col, a)))
      elseif f.tex and tostring(f.tex):find("^art/") then     -- (a sign: white with a soft edge, in its colour; needs art/<name>.png beside out.html)
        local c = f.co or { 0, 1 }
        put(('<div style="%s-webkit-mask:url(%s.png) 0 0/%.1f%% 100%% no-repeat;background:%s"></div>'):format(at, f.tex, 100 / math.max(0.01, c[2] - c[1]), rgba(f.col or { 1, 1, 1 }, a)))
      elseif f.tex == "head" then put(('<div style="%s"><i style="position:absolute;left:26%%;top:4%%;width:48%%;height:62%%;border-radius:46%%;background:#b98a6a"></i><i style="position:absolute;left:6%%;top:64%%;width:88%%;height:36%%;border-radius:45%% 45%% 0 0;background:#5a6b8c"></i></div>'):format(at))
      elseif f.tex then put(('<div style="%sborder-radius:3px;background:linear-gradient(135deg,#3b8f6b,#22406b);opacity:%.2f"></div>'):format(at, a)) end
    end
  end
end
-- a conversation as BiS Tools' Messages hands it over (`lua dev/picture.lua out.html chat`)
local function talk(mine)
  return { { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() end } }, { bubble = "time", text = "Wed 19:42" },
    { bubble = "them", text = "hey, you an enchanter?" }, { bubble = mine, text = "Yes, what do you need?" }, { bubble = "note", mine = true, text = "Read" },
    { bubble = "them", text = "can you make the 15 agi on gloves? i have the mats, i am in org by the bank" },
    { text = "Gloves Greater Agility", sub = "Wants an enchant", verb = "SHOP", card = "offer", cardInk = "gold", act = { word = "SHOP", peek = true, fn = function() end } },
    { bubble = mine, text = "omw" }, { bubble = "note", mine = true, text = "Test: likes it", ink = "gold" }, { bubble = "them", text = ". . ." } }
end
local function chat(key, mine)
  D.Register{ owner = "Pic", key = key, name = "Messages", hidden = true, page = { title = function() return "Test Friend" end, kicker = function() return mine == "blue" and "In a fight, Tirisfal Glades" or "Away, Orgrimmar" end, kickInk = function() return mine == "blue" and "red" or "gold" end, face = function() return mine == "blue" and { key = "t", unit = "target" } or nil end,
    last = function() return key end, rows = function() return talk(mine) end, keys = function() return { { word = "YES", fn = print }, { word = "5 MIN", fn = print }, { word = "NO", fn = print }, { word = "INVITE", fn = print } } end,
    find = function() return { low = true, max = 500, hint = "write to Test Friend", get = function() return "" end, set = function() end, enter = function() end } end } }
end
chat("blue", "blue") chat("green", "green")
D.Register{ owner = "Pic", key = "list", name = "Messages", hidden = true, page = { kicker = function() return "3 new" end, find = function() return { hint = "a name, or words", get = function() return "" end, set = function() end } end,
  rows = function() local o = {} for i, x in ipairs({ { "Totemguy Storm", "can you get me 20 candles?", "NEW 2" }, { "Test Friend", "You: omw", "now" }, { "Priestess Light", "ty!", "12 min" }, { "Mike", "you on tonight?", "3 h" }, { "Somebody Withalongname", "lf crusader, my mats, 10g tip if you can do it now", "2 d" } }) do
    o[i] = { text = x[1], sub = x[2], right = x[3], ink = i == 1 and "gold" or "dim", pic = "Interface\\Icons\\INV_Letter_15", dot = ({ "red", "good", "gold", "dim" })[i], verb = ">", face = { key = x[1], display = i ~= 4 and 5486 or nil }, act = { word = "read", peek = true, fn = print } } end return o end } }
local can = D.WinCan
D.WinCan = function(id) local d = D.defs[id] return d and d.page and d or nil end      -- (these pages are hidden ones, and still show POP OUT)
D.ART.wifi, D.ART.bed, D.ART.battery, D.ART.sign = "art/Wifi", "art/Bed", "art/Battery", "art/Sign"      -- (BiSTools' Media/Phone, as png)
D.OnEvent("PLAYER_LOGIN")
D.StatusMark("link", { art = "art/Link", tip = function() return "Linked with Test Friend" end })
-- `hub <file>`: an addon's own words (Hub.lua), frozen by its tests (GAMBA_TELL), laid out by the phone: one phone a page
local HUB = {}
if arg[2] == "hub" then
  local function alive(list)
    for _, t in ipairs(list) do
      if t.is == "choice" or t.is == "switch" or t.is == "step" then local v = t.was t.get = function() return v end t.set = nop end
      if t.opens then t.opens = nop end
    end
    return list
  end
  D.Ours = function() return true end
  for i, s in ipairs(dofile(arg[3])) do
    local a = { owner = "BiSPic", key = "h" .. i, name = "Gamba" }
    if s.settings then
      for _, g in ipairs(s.settings) do alive(g.things) end
      a.pages, a.settings = { { key = "x", name = "x" } }, s.settings
    else
      alive(s.page.things)
      s.page.now = s.window and true or nil
      a.window, a.pages = s.window, { s.page }
      for _, n in ipairs({ "Table", "Duel", "Debts", "Board" }) do if n ~= s.page.name and not (n == "Duel" and s.page.name == "Deathroll") then a.pages[#a.pages + 1] = { key = n, name = n } end end
    end
    T.Hub.Tell(a)
    HUB[i] = { s.settings and "set:BiSPic:h" .. i or "BiSPic:h" .. i, s.name }
  end
end
-- `family`: the fifteen words, and the title rows of the families (DeckFamily.lua)
if arg[2] == "family" then
  for id in pairs(D.defs) do if id:find("^Pic:%u") then D.defs[id] = nil end end
  local function app(n, kick, badge)
    D.Register{ owner = "Pic", key = "F" .. n, name = n, about = "x", store = function() return store end, badge = badge and function() return badge end or nil, page = { kicker = function() return kick or "" end,
      boxes = function() return { { "ONE", 1 }, { "TWO", 2 } } end, rows = function() return { item("A line of " .. n, "12"), item("Another line", "Missing", "red"), item("One more", "3") } end, big = function() return { word = "GO", fn = nop } end } }
  end
  local fams = { { "Maps", "Nav:ON THE WAY", "Rides:timed by your guild", "Farm:farming", "Map:Orgrimmar" }, { "Workshop", "Shop:ENCHANTING", "Recipes:WHAT TO GET NEXT", "Flipper:auction house flips", "Processing:enchanting" },
    { "Dungeon", "Bosses:Scholomance", "Run", "Codex:the book of creatures" }, { "Contacts", "Party:6 on", "Summon", "Social:thanking for buffs" }, { "Health", "Consumes:Restoration", "XP:levelling", "Recap:what killed you" },
    { "PvP", "PvP:Horde", "BG:not in a battleground", "Rivals:who you hunt, who you like" }, { "Shaman", "Totems:imbue + totems", "Windfury", "Innervate:who gives" } }
  for _, f in ipairs(fams) do
    local of = {}
    for i = 2, #f do local n, k = f[i]:match("^(%w+):?(.*)$") app(n, k, n == "Consumes" and 10 or n == "Shop" and 1 or nil) of[#of + 1] = { "Pic:F" .. n, nil, n } end
    D.Family{ owner = "Pic", key = "G" .. f[1], name = f[1], about = "x", of = of }
  end
  for _, n in ipairs({ "Alts", "Bank", "Gold", "Jobs", "Mail", "Messages", "Sounds", "Town", "Apps", "FM", "Gamba", "Guild", "Healing", "Memories", "Nebbinator" }) do app(n) end
  D.Store().top = { ["Pic:GMaps"] = true, ["Pic:GWorkshop"] = true, ["Pic:GHealth"] = true, ["Pic:GPvP"] = true, ["Pic:FGold"] = true }
end
local pages = arg[2] == "family" and { { "home", "Home" }, { "Pic:FNav", "Maps" }, { "Pic:FProcessing", "Workshop" }, { "Pic:FBosses", "Dungeon" }, { "Pic:FWindfury", "Shaman" }, { "Pic:FPvP", "PvP" } } or arg[2] == "chat" and { { "Pic:list", "The list" }, { "Pic:blue", "Two phones" }, { "Pic:green", "Everybody else" } } or { { "home", "Home" }, { "Pic:con", "Consumes" }, { "Pic:nav", "Nav" }, { "set:look", "Look" }, { "settings", "Settings" }, { "switches", "The phone" } }
if arg[2] == "reset" then                                    -- (Settings > Reset, asked and not, and its neighbours)
  D.ResetAdd({ key = "windows", name = "Windows", about = "Where they first stood", fn = function() end })
  if D.Kind then D.Kind({ key = "a", name = "Whispers", level = "card" }) end
  pages = { { "settings", "Settings" }, { "set:reset", "Reset" }, { "set:reset", "Reset, pressed", function() for _, r in ipairs(D.ResetRows()) do if r.text == "Start over" then r.act.fn() end end end }, { "set:notify", "Notifications" } }
end
local y = 60
for _, l in ipairs({ { "dark" }, { "glass", "dark" }, { "glass", "light" }, { "cards", "dark" }, { "cards", "light" }, { "quiet", "dark" }, { "quiet", "light" } }) do
  D.SetTheme(l[1]) D.SetLook("mode", l[2])
  for i, p in ipairs(pages) do
    D.page = p[1] D.Show() if p[3] then p[3]() end D.Paint()
    draw(D.frame, 30 + (i - 1) * 300, y, l[1] .. " " .. (l[2] or "") .. " - " .. p[2])
  end
  if arg[2] == "chat" and D.Ring then
    local function b(w, main) return { word = w, main = main, fn = print } end
    D.Ring{ id = l[1] .. tostring(l[2]), kind = "messages", head = "Message", title = "Test Friend", need = "can you make the 15 agi on gloves? i have the mats", note = "has the phone", ink = "accent", rings = 0, secs = 15,
      row = { b("OPEN SHOP", true), b("READ"), b("YES"), b("5 MIN") } }
    D.ringFrame:SetAlpha(1)
    draw(D.ringFrame, 960, y, "The card")
    D.RingNext()
  end
  y = y + 530
end
-- the black pill (`lua dev/picture.lua out.html isle`): the light, a call, a message, a note, the list; on the phone, folded, shut
if arg[2] == "isle" then
  out = {}
  local clock = 100
  function GetTime() return clock end
  local function b(w, main) return { word = w, main = main, fn = nop } end
  local function pass(s) for _ = 1, 10 do clock = clock + s / 10 if D.ringFrame and D.ringFrame.shown then D.RingTick(s / 10) end end end
  for _, k in ipairs({ { "repair", "Worn gear" }, { "bags", "Bags almost full" }, { "messages", "Whispers" }, { "jobs", "Guild jobs", "ring" }, { "consumes", "Raid consumables" } }) do D.Kind{ key = k[1], name = k[2], level = k[3], about = "A few words on it." } end
  local function fill()
    D.notes = {}
    D.Notify{ kind = "repair", title = "Repair", line = "Worst piece", number = "28%", yes = b("GO") }
    D.Notify{ kind = "bags", title = "Bags almost full", line = "2 slots free", yes = b("VENDOR") }
    D.Notify{ kind = "messages", title = "Test Friend", line = "2 messages", yes = b("READ") }
    D.NotifyClear()
    D.Notify{ kind = "jobs", title = "Lower Blackrock Spire", line = "Totemguy Storm, no answer", past = true } D.Notify{ kind = "repair", title = "Repaired", line = "All of it", past = true }
  end
  local job = { id = "j", kind = "jobs", head = "New trip", title = "Scholomance", need = "Needs: HEALER, DPS", note = "Totemguy Storm  -  You go as: HEALER", ink = "gold", secs = 20, pay = "+15g", paySub = "51 min", pic = "x", yes = b("ACCEPT"), no = b("IGNORE") }
  local long = {} for k, v in pairs(job) do long[k] = v end long.title, long.need = "Lower Blackrock Spire", "Needs: TANK, HEALER, DPS"
  local call = { id = "c", kind = "calls", call = true, head = "Calling", title = "Totemguy Storm", secs = 20, pic = "x", yes = b("ACCEPT"), no = b("DECLINE") }
  local msg = { id = "m", kind = "messages", head = "Message", title = "Test Friend", need = "can you make the 15 agi on gloves? i have the mats, i am in org by the bank", note = "has the phone", ink = "accent", secs = 15, rings = 0, pic = "x", row = { b("OPEN SHOP", true), b("READ"), b("YES"), b("5 MIN") } }
  local note = { id = "n", kind = "repair", small = true, title = "Repair", need = "Worst piece of gear", number = "28%", row = { b("GO", true), b("LATER") } }
  local y = 60
  for _, l in ipairs({ { "glass", "dark" }, { "cards", "light" }, { "quiet", "dark" }, { "dark" } }) do
    D.SetTheme(l[1]) D.SetLook("mode", l[2])
    fill()
    for i, x in ipairs({ { "The light" }, { "A call", call }, { "A trip", job }, { "Long, with the mouse on it", long, true }, { "Somebody writes", msg }, { "A note", note }, { "Pulled down", "list" }, { "On its way", job, nil, 0.1 } }) do
      D.page = "home" D.Show() D.Paint()
      if x[2] == "list" then D.List(true) elseif x[2] then D.Ring(x[2]) end
      if D.ringFrame then D.ringFrame.IsMouseOver = function() return x[3] end end
      pass(x[4] or 1) pass(x[4] and 0.001 or 1)
      local ox = 30 + (i - 1) * 300
      draw(D.frame, ox, y, l[1] .. " " .. (l[2] or "") .. " - " .. x[1])
      if x[2] then local fx, fy = box(D.ringFrame) local px, py = box(D.frame) draw(D.ringFrame, ox + fx - px, y + fy - py, "") end
      D.List(false) D.RingClear() if D.ringFrame then D.ring = nil D.ringFrame.leaving = nil D.ringFrame:Hide() end
    end
    y = y + 540
  end
  D.SetTheme("glass") D.page = "set:notify" D.Show() D.Paint() draw(D.frame, 700, y, "Settings") D.page = "settings" D.Paint() draw(D.frame, 1000, y, "Settings")
  D.Fold() D.Light() draw(D.foot, 30, y + 20, "Folded, something waits") D.Ring(job) pass(1) draw(D.ringFrame, 350, y, "Folded or shut: it drops from the header or the screen's top")
end
-- somebody on the line (`lua dev/picture.lua out.html talk`): on a conversation, folded, shut, in a fight
if arg[2] == "talk" then
  out = {}
  local clock = 100
  function GetTime() return clock end
  local y = 60
  D.Register{ owner = "Pic", key = "talk", name = "Test Friend", page = { title = function() return "Test Friend" end, kicker = function() return "in Orgrimmar" end, tel = function() return { fn = nop, tip = "Call" } end, face = function() return { key = "x" } end,
    rows = function() return { { text = "Another Friend", sub = "Undercity", verb = "CALL", tel = true, act = { fn = nop } }, { text = "Third Friend", sub = "Offline", verb = "WRITE", act = { fn = nop } } } end,
    keys = function() return { { word = "YES", fn = nop }, { word = "5 MIN", fn = nop }, { word = "INVITE", fn = nop } } end } }
  for _, l in ipairs({ { "glass", "dark" }, { "cards", "light" }, { "quiet", "dark" }, { "dark" } }) do
    D.SetTheme(l[1]) D.SetLook("mode", l[2])
    for i, x in ipairs({ "nobody", "UNMUTE", "MUTE", "home" }) do
      D.page = x == "home" and "home" or "Pic:talk" D.Show()
      if i > 1 then D.Talk{ name = i == 3 and "Averyverylong Lastnameperson" or "Totemguy Storm", pic = "x", letter = "T", sub = function() return i == 4 and "Ringing..." or "0:42" end, key = i < 4 and function() return x end or nil, press = nop, hang = nop } end
      D.Paint() if i > 1 then D.TalkPaint() end
      local ox = 30 + (i - 1) * 300
      draw(D.frame, ox, y, l[1] .. " " .. x)
      if i > 1 then local fx, fy = box(D.talkFrame) local px, py = box(D.frame) draw(D.talkFrame, ox + fx - px, y + fy - py, "") end
      D.TalkDone()
    end
    y = y + 540
  end
end
-- the wallpapers (`lua dev/picture.lua out.html walls <WallData.lua>`, walls/<file>.png beside out.html): locked, home, an app, on the way; by day
if arg[2] == "walls" then
  out = {}
  function CreateColor(r, g, b, a) return { r, g, b, a } end
  local ns = {}
  assert(loadfile(arg[3]))("x", ns)
  D.WallCorner("walls/corner", "walls/mask")
  for _, w in ipairs(ns.WallData) do w.dir = "walls/" D.Wall(w) end
  D.Wall{ key = "self", name = "Your face", c = ns.WallData[2].c, dir = "walls/", glass = "road-glass", face = true, layers = { { "road", a = 0.625, d = 4 }, "clock" } }
  function SetPortraitTexture(t) t:SetTexture(D.DISC) end
  D.Wall{ key = "pop", name = "Pop art", c = { "2a1033", "7a2f6a", "ffd23f" }, pop = true, clock = "mid", layers = { "clock" }, dir = "walls/", glass = "dragon-glass" }
  D.NotifyCount = function() return 2 end
  local clock, y = 100, 60
  function GetTime() return clock end
  D.SetTheme("wall")
  for i, w in ipairs(D.walls) do
    for _, mode in ipairs(i == 1 and { "dark", "light" } or { "dark" }) do
      D.SetLook("mode", mode) D.SetWall(w.key)
      D.page = "home" D.Show() D.Lock() D.LockRest() D.LockPaint(D.frame)
      draw(D.frame, 30, y, w.name .. " " .. mode)
      D.Unlock() for _ = 1, 5 do clock = clock + 0.04 D.LockTick(0.04) end
      draw(D.frame, 330, y, "opening") D.LockRest()
      for j, p in ipairs({ "home", "Pic:con", "Pic:nav", "settings", "set:look" }) do D.page = p D.Paint() draw(D.frame, 330 + j * 300, y, p) end
      y = y + 530
    end
  end
end
-- a heap and you on it (`lua dev/picture.lua out.html hoard`; walls/dust-back.png, hoard-glass.png, fig.png = you, ic-<number>.png = icons): small, big, in it, on its way
if arg[2] == "hoard" then
  out = {}
  function CreateColor(r, g, b, a) return { r, g, b, a } end
  local cf = CreateFrame
  function CreateFrame(kind, ...) local f = cf(kind, ...) if kind == "DressUpModel" then local h = f:CreateTexture(nil, "ARTWORK") h:SetTexture("walls/fig") h:SetAllPoints(f) end return f end
  D.WallCorner("walls/corner", "walls/mask")
  local clock, count, sink = 100, 130, nil
  function GetTime() return clock end
  local ICONS = { 132855, 132859, 132857, 132876, 132875, 132864, 132869, 132858, 132881, 132870 }
  D.Wall{ key = "hoard", name = "Your hoard", c = { "160a2c", "522a82", "eeb0ff" }, dir = "walls/", glass = "hoard-glass", layers = { { "dust-back", a = 0.6667, d = 3 }, "clock" }, heap = function()
    local pics, n = {}, math.min(90, math.ceil(3 * math.sqrt(count)))
    local r = 7 for i = 1, n do r = (r * 75 + 74) % 65537 pics[i] = "walls/ic-" .. ICONS[r % #ICONS + 1] end
    return { pics = pics, count = count, word = count .. " in the heap", sink = sink }
  end }
  D.NotifyCount = function() return 2 end
  D.SetTheme("wall") D.SetLook("mode", "dark") D.SetWall("hoard") D.page = "home" D.Show() D.Lock() D.LockRest() D.LockPaint(D.frame)
  draw(D.frame, 30, 60, "130 things")
  count = 1073 D.LockPaint(D.frame) D.LockRest() draw(D.frame, 330, 60, "1073")
  count = 1081 D.LockPaint(D.frame) for _ = 1, 13 do clock = clock + 0.04 D.LockTick(0.04) end draw(D.frame, 630, 60, "eight more fall") D.LockRest()
  sink = true D.LockPaint(D.frame) draw(D.frame, 930, 60, "the joke")
  D.Unlock(true) D.page = "home" D.Paint() draw(D.frame, 1230, 60, "home")
end
-- the three that show something live (`lua dev/picture.lua out.html show`; walls/ship.png, dead-back.png, <scene>-back.png, boss.png, rival.png, paper.png)
if arg[2] == "show" then
  out = {}
  function CreateColor(r, g, b, a) return { r, g, b, a } end
  local cf, img = CreateFrame, nil
  function CreateFrame(kind, ...) local f = cf(kind == "PlayerModel" and "Frame" or kind, ...) if kind == "PlayerModel" then f.GetModelFileID = function() return 1 end local h = f:CreateTexture(nil, "ARTWORK") h:SetTexture("walls/rival") h:SetAllPoints(f) end return f end
  -- (a stand-in for the 3D scene: a picture as big and where the real one puts him)
  local Sc = {} BiSTheme.Scene = Sc
  function Sc.New(p) img = p:CreateTexture(nil, "ARTWORK") img:SetTexture("walls/boss") return { f = p, cam = {}, lens = 0.8 } end
  function Sc.Take() return {} end function Sc.Camera() end function Sc.Aim() end function Sc.Dress() end function Sc.Anim() end function Sc.call() end function Sc.Guard() end
  function Sc.Project() return 0, D.SHOW.stand.floor end
  function Sc.Box() return -1, -2.2, 0, 1, 2.2, 5 end
  function Sc.Place(_, _, _, _, _, _, k) local y = D.H / (2 * D.SHOW.stand.dist * math.tan(0.4)) img:SetSize(4.8 * k * y, 5 * k * y) img:SetPoint("BOTTOM", img:GetParent(), "BOTTOM", 0, D.SHOW.stand.floor - 6) end
  D.WallCorner("walls/corner", "walls/mask")
  D.NotifyCount = function() return 2 end
  local x = 30
  local function one(w, title) w.dir = "walls/" D.Wall(w) D.SetTheme("wall") D.SetLook("mode", "dark") D.SetWall(w.key) D.page = "home" D.Show() D.Lock() D.LockRest() D.LockPaint(D.frame)
    for _, f in ipairs(all) do if f.tex == "Interface\\QuestFrame\\QuestBG" then f.tex = "walls/paper" end end
    draw(D.frame, x, 60, title) x = x + 345 D.Unlock(true) end
  one({ key = "dep", name = "Departures", c = { "35210e", "7d5426", "ffd27d" }, glass = "ship-glass", layers = { { "ship", a = 0.625, d = 5 }, "clock" }, show = function() return { board = {
    { "Orgrimmar's zeppelin tower", "240 yd", "dim", head = true }, { "Undercity", "leaves in 0:43", "good" }, { "Grom'gol", "2:12", "gold" }, { "Ratchet's pier", head = true }, { "Booty Bay", "about 4:05", "dim" } } } end }, "departures")
  one({ key = "rag", name = "Last kill", c = { "160806", "6a1e0a", "ffa03a" }, glass = "rag-glass", layers = { { "rag-back", a = 0.6667, d = 3 }, "clock" }, show = function() return { stand = { display = 11121 }, name = "Ragnaros", line = "down 23:41, second kill" } end }, "last kill")
  one({ key = "mc", name = "Last kill", c = { "06201a", "2a5a3a", "d0f08a" }, glass = "priest-glass", layers = { { "priest-back", a = 0.6667, d = 3 }, "clock" }, show = function() return { name = "Princess Theradras", line = "down 24 Dec, 18:05, first kill" } end }, "nobody knows his looks")
  local got
  local function want() return { poster = { word = "WANTED", display = 5705, name = "Stabbington", line = got and "settled 00:14" or "killed you 7 times", stamp = got and "GOT THEM" or nil } } end
  one({ key = "want", name = "Wanted", c = { "14100e", "443a34", "d8c8b0" }, glass = "dead-glass", layers = { { "dead-back", a = 0.6667, d = 3 }, "clock" }, show = want }, "wanted") got = true
  one({ key = "want", name = "Wanted", c = { "14100e", "443a34", "d8c8b0" }, glass = "dead-glass", layers = { { "dead-back", a = 0.6667, d = 3 }, "clock" }, show = want }, "stamped")
end
-- all of them on the locked phone (`lua dev/picture.lua out.html gallery ../BiSTools/Tools/WallData.lua`)
if arg[2] == "gallery" then
  out = {}
  function CreateColor(r, g, b, a) return { r, g, b, a } end
  local ns = {}
  assert(loadfile(arg[3]))("x", ns)
  assert(loadfile("DeckGallery.lua"))()
  D.WallCorner("walls/corner", "walls/mask")
  D.NotifyCount = function() return 2 end
  for i, w in ipairs(ns.WallData) do w.dir = "walls/" w.how = "Do a hard thing" w.got = function() return i % 3 ~= 0, "3 of 5" end if i == 9 then w.hint = "Be kind" end D.Wall(w) end
  D.SetTheme("wall") D.SetLook("mode", "dark") D.SetWall("explorer") D.page = "home" D.Show() D.Lock() D.LockRest() D.LockPaint(D.frame)
  D.GalleryHint(D.frame.lock, true) draw(D.frame, 30, 60, "the mouse comes")
  D.Gallery(true) draw(D.frame, 330, 60, "held")
  D.gallery.cells[5].scripts.OnEnter(D.gallery.cells[5]) draw(D.frame, 630, 60, "one of yours")
  D.gallery.to = D.gallery.most * 0.8 D.gallery.at = D.gallery.to D.GalleryPaint(D.frame.lock) D.gallery.cells[5].scripts.OnEnter(D.gallery.cells[5]) draw(D.frame, 930, 60, "further down")
end
-- every wallpaper small, locked and home, eight a line; one that grows also with only its first part (`lua dev/picture.lua out.html sheet ../BiSTools/Tools/WallData.lua`)
if arg[2] == "sheet" then
  out = {}
  function CreateColor(r, g, b, a) return { r, g, b, a } end
  local ns, n = {}, 0
  assert(loadfile(arg[3]))("x", ns)
  D.WallCorner("walls/corner", "walls/mask")
  local clock, all = 100, true
  function GetTime() return clock end
  D.NotifyCount = function() return 0 end
  for _, w in ipairs(ns.WallData) do w.dir = "walls/" w.badge = w.rank and ("walls/rank%02d"):format(w.rank) w.has = function(i) return all or i == 1 end D.Wall(w) end
  D.SetTheme("wall") D.SetLook("mode", "dark")
  local function one(w, page)
    D.SetWall(w.key) D.page = "home" D.Show()
    if page then D.Unlock(true) D.page = page D.Paint() else D.Lock() D.LockRest() D.LockPaint(D.frame) end
    draw(D.frame, 20 + n % 8 * 280, 50 + math.floor(n / 8) * 520, w.name .. (page and " - " .. page or all and "" or " - one part"))
    n = n + 1
  end
  for _, w in ipairs(D.walls) do
    if w.layers[3] and w.layers[3].part then all = false clock = clock + 99 one(w) all = true clock = clock + 99 end
    one(w)
  end
  n = math.ceil(n / 8) * 8
  for _, w in ipairs(D.walls) do one(w, "home") end
end
-- the list on its way (`lua dev/picture.lua out.html glide`): at the top, half a row on, past the top, at the end
if arg[2] == "glide" then
  out = {}
  local y = 60
  for _, l in ipairs({ { "glass", "dark" }, { "cards", "light" }, { "dark" } }) do
    D.SetTheme(l[1]) D.SetLook("mode", l[2])
    for i, at in ipairs({ 0, 0.5, 1.4, 99, "past" }) do
      D.page = "Pic:con" D.glide, D.barAt = nil, nil D.skip = 0 D.Show() D.Paint()
      if at == "past" then D.GlideBy(-1) D.glide.raw = -40 D.ListSlide(D.frame) else D.skip = at D.Paint() D.GlideBy(1) D.ListSlide(D.frame) end
      draw(D.frame, 30 + (i - 1) * 300, y, l[1] .. " - " .. at .. " rows on")
    end
    y = y + 540
  end
end
if arg[2] == "hub" then
  out = {}
  D.Size(300, 560)
  for i, h in ipairs(HUB) do
    D.SetTheme("glass") D.SetLook("mode", "dark")
    D.page = h[1] D.skip = 0 D.Show() D.Paint()
    draw(D.frame, 40 + (i - 1) % 4 * 430, 60 + math.floor((i - 1) / 4) * 790, h[2])
  end
end
-- the pop-outs: the question, and one app as each kind (`lua dev/picture.lua out.html kinds`)
if arg[2] == "kinds" then
  out = {}
  D.ART.wifi = nil
  D.Register{ owner = "Pic", key = "rides", name = "Rides", store = function() return store end,
    card = { prio = function() return 5 end, lines = function() return { "ZEPPELIN IN", "", "To Undercity", "0:58", "gold" } end },
    page = { settings = "Pic:a", kicker = function() return "timed by your guild" end, boxes = function() return { { "NEXT", "0:58", "gold" }, { "AT THE DOCK", 0 }, { "TIMED", "2 / 3", "accent" } } end,
      rows = function() return { { text = "To Undercity", sub = "zeppelin, 88% sure", right = "0:58", ink = "accent" }, { text = "To Grom'gol Base Camp", sub = "zeppelin, 91% sure", right = "2:58", ink = "accent" }, { text = "To Ratchet", sub = "boat", right = "?", ink = "dim" } } end } }
  -- (25 Dec 2026: the farm arrow and the shop's ticket, as Tools/FarmArrow.lua and Tools/Apps/Shop.lua say them)
  D.Register{ owner = "Pic", key = "farmbar", name = "Farm", hidden = true, page = { rows = function() return {} end, bar = function() return { text = "Rare Lion", right = "0:41, 43 yd", ink = "gold", turn = function() return -0.6 end, arrow = "arrow", pic = "skull", button = { word = "TARGET", fn = nop } } end } }
  D.Register{ owner = "Pic", key = "shopbar", name = "Shop", hidden = true, page = { rows = function() return {} end, bar = function() return { text = "Test: Fiery Weapon", right = "Their mats are in: press", frac = 5 / 7, button = { word = "ENCHANT", fn = nop } } end } }
  local y = 60
  for _, l in ipairs({ { "glass", "dark" }, { "cards", "light" }, { "dark" }, { "quiet", "dark" } }) do
    D.SetTheme(l[1]) D.SetLook("mode", l[2])
    for id in pairs(D.Wins()) do D.WinClose(id) end
    D.page = "Pic:rides" D.Show() D.Paint() D.Ask("Pic:rides") D.Paint()
    draw(D.frame, 30, y, l[1] .. ": the question") D.AskEnd()
    local x = 370
    for _, k in ipairs(D.KINDS) do
      D.WinOut("Pic:rides", nil, k) local s = D.winSurfs["Pic:rides"] D.WinPaint("Pic:rides", true) draw(s.frame, x, y, D.KIND[k]) x = x + s.W + 40
      D.WinClose("Pic:rides")
    end
    for i, id in ipairs({ "Pic:con", "Pic:nav", "Pic:blue", "Pic:farmbar", "Pic:shopbar" }) do
      D.WinOut(id, nil, "bar") D.WinPaint(id, true) draw(D.winSurfs[id].frame, x - 360, y + 70 + i * 78, id) D.WinClose(id)
    end
    D.WinOut("Pic:nav", nil, "phone") D.WinPaint("Pic:nav", true) draw(D.winSurfs["Pic:nav"].frame, x, y, "Maps, a phone") D.WinClose("Pic:nav")
    D.WinOut("Pic:rides", true) D.WinDrop() draw(D.winSurfs["Pic:rides"].frame, x + 340, y, "dragged out: asked") D.AskEnd() D.WinClose("Pic:rides")
    y = y + 600
  end
end
-- the store (`lua dev/picture.lua out.html store`): the tools' own words and facts, a few real-looking pages, every step of it
if arg[2] == "store" then
  out = {}
  for id, d in pairs(D.defs) do if d.owner == "Pic" then D.defs[id] = nil end end
  local NS = { DeckPages = {}, Registry = {} }
  assert(loadfile("../BiSTools/Tools/Store.lua"))("BiSTools", NS)
  assert(loadfile("../BiSTools/Tools/PhoneSettings.lua"))("BiSTools", NS)
  local NAME = { nav = "Nav", rides = "Rides", farm = "Farm", map = "Map", gold = "Gold", flip = "Flipper", recipes = "Recipes", shop = "Shop", processing = "Processing", mail = "Mail", bank = "Bank", consumes = "Consumes", bosses = "Bosses", codex = "Codex", recap = "Recap",
    innervate = "Innervate", windfury = "Windfury", pvp = "PvP", bg = "BG", rivals = "Rivals", xp = "XP", messages = "Messages", jobs = "Jobs", party = "Party", social = "Social", alts = "Alts", sounds = "Sounds", town = "Town" }
  local on, PAGE = {}, {
    nav = { kicker = function() return "on the way" end, boxes = function() return { { "YARDS", 412 }, { "LEFT", "1:10" }, { "STOPS", "3 / 5", "accent" } } end, rows = function() return { item("Mailbox", "120 yd", "accent"), item("Innkeeper", "160 yd"), item("Flight master", "240 yd") } end, big = function() return { word = "GO", fn = nop } end },
    gold = { kicker = function() return "an hour" end, boxes = function() return { { "TODAY", "84g", "gold" }, { "AN HOUR", "31g", "gold" }, { "RUNS", 4 } } end, rows = function() return { item("Scarlet Monastery", "38g", "gold"), item("Maraudon", "29g", "gold"), item("Zul'Farrak", "22g", "gold"), item("Sold at the auction house", "51g", "gold") } end },
    rides = { kicker = function() return "timed by your guild" end, boxes = function() return { { "NEXT", "0:58", "gold" }, { "AT THE DOCK", 0 }, { "TIMED", "2 / 3", "accent" } } end, rows = function() return { { text = "To Undercity", sub = "zeppelin", right = "0:58", ink = "accent" }, { text = "To Grom'gol", sub = "zeppelin", right = "2:58" }, { text = "To Ratchet", sub = "boat", right = "?" } } end },
    messages = { find = function() return { hint = "a name, or words", get = function() return "" end, set = nop } end, rows = function() return { { text = "Test Friend", sub = "can you make the 15 agi on gloves?", right = "now", face = { key = "a", display = 1 }, act = { fn = nop } }, { text = "Little Gnomeface", sub = "You: omw", right = "3 h", face = { key = "b", display = 1 }, act = { fn = nop } }, { text = "Tall Elfperson", sub = "ty!", right = "1 day", face = { key = "c", display = 1 }, act = { fn = nop } } } end },
  }
  local keys = {} for k in pairs(NAME) do keys[#keys + 1] = k end table.sort(keys)
  for _, k in ipairs(keys) do
    local p = PAGE[k] or { kicker = function() return "x" end, rows = function() return { item("One line of it", "12"), item("Another", "3") } end }
    p.title = function() return NAME[k] end
    D.Register{ owner = "BiSTools", key = k, name = NAME[k], about = (NS.DeckPages.WORDS[k] or {})[2], quietOff = true, state = function() return on[k] and "on" or "off" end, page = p, card = k == "gold" and { when = "news", lines = function() return { "GOLD" } end } or nil }
  end
  D.SettingsFrom("BiSTools", function() local l = { { key = "general", name = "Addon", own = true, rows = function() return {} end } }
    for _, k in ipairs(keys) do l[#l + 1] = { key = k, name = NAME[k], about = (NS.DeckPages.WORDS[k] or {})[2], on = function() return on[k] end, set = function(v) on[k] = v end, rows = function() return { { text = "Loud", sw = true, flush = true } } end, app = function() return "BiSTools:" .. k end, shop = NS.Store.FACTS[k] } end return l end)
  BiSDeckAPI.Register("FishLog", { key = "main", name = "Fish Log", about = "Every catch you made, and where.", page = { rows = function() return { { text = "Oily Blackmouth", right = "31" }, { text = "Firefin Snapper", right = "12" } } end },
    store = { wants = { "gold", "level" }, needs = "Fishing", tells = "Nothing", news = "Counts the pools you fished." } })
  function UnitLevel() return 60 end
  D.StoreHand()
  D.WinCan, D.setFrom["Pic"] = can, nil
  D.sorted, D.setList, D.familyMap = nil, nil, nil
  local clock = 100 function GetTime() return clock end
  local y = 60
  for _, l in ipairs({ { "glass", "dark" }, { "glass", "light" }, { "cards", "light" }, { "dark" }, { "quiet", "dark" } }) do
    D.SetTheme(l[1]) D.SetLook("mode", l[2])
    for k in pairs(on) do on[k] = nil end
    D.Mine().shop, D.page, D.trail = nil, "home", {}
    local x = 30
    local function shot(name) clock = clock + 10 D.Dirty(true) D.Paint() D.Paint() draw(D.frame, x, y, name) x = x + 345 end
    D.Show() shot(l[1] .. " " .. (l[2] or "") .. " - just installed")
    if l[1] == "glass" and l[2] == "dark" and arg[3] then     -- (the wallpapers too: `... store ../BiSTools/Tools/WallData.lua`)
      function CreateColor(r, g, b, a) return { r, g, b, a } end
      function SetPortraitTexture(t) t:SetTexture(D.DISC) end
      local ns = {} assert(loadfile(arg[3]))("x", ns) assert(loadfile("DeckGallery.lua"))() D.WallCorner("walls/corner", "walls/mask")
      for i, w in ipairs(ns.WallData) do w.dir = "walls/" w.got = function() return w.key == "road" or w.key == "fire" end D.Wall(w) end
      D.Wall{ key = "self", name = "Your face", c = ns.WallData[2].c, dir = "walls/", glass = "road-glass", small = "road-small", face = true, layers = { { "road", a = 0.625, d = 4 }, "clock" } }
      D.Wall{ key = "pop", name = "Pop art", c = { "2a1033", "7a2f6a", "ffd23f" }, pop = true, clock = "mid", layers = { "clock" }, dir = "walls/", glass = "dragon-glass" }
    end
    D.StoreOpen() shot("GET APPS: how it looks")
    if arg[3] then D.SetTheme("wall") D.Dirty(true) shot("a wallpaper pressed") D.SetTheme(l[1]) end
    D.Mine().shop = { look = true, role = "heal", wants = { gold = true, way = true, people = true } } shot("picked")
    for _, e in ipairs(D.StorePicks(true)) do on[e.key] = true end D.Mine().shop.ready = true
    D.page = "home" shot("GET ALL: home")
    on.nav, on.rides = nil, nil
    D.StoreOpen(nil, 1) shot("the next time: STORE")
    D.StoreOpen(nil, 2) shot("all of them")
    D.StoreOpen("set:BiSTools:gold") shot("an app you have")
    on.messages = nil D.StoreOpen("set:BiSTools:messages") shot("one you do not")
    D.StoreOpen("FishLog:main") shot("somebody else's app")
    D.page = "settings" shot("Settings, on home")
    y = y + 660
  end
end
local fh = assert(io.open(arg[1] or "picture.html", "w"))
fh:write('<!doctype html><meta charset="utf-8"><body style="margin:0;background:#5b4632;position:relative">' .. table.concat(out, "\n") .. "</body>")
fh:close()
print("drawn: " .. #out .. " parts")
