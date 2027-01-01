--[[
  BiSTheme / DeckHub.lua  --  THE PHONE LISTENS (1 Jan 2027): every addon that says what it has (Hub.lua) is an app here, in the phone's own look.

  This file is the only place that knows how a person, a debt, a choice, a switch look on the phone. An addon never does: no row, no colour, no
  class picture, no Back, no card of its own. Made here for everybody: the card (it comes when something is asked of you, NOT NOW puts that one
  away), the number on the icon, a page behind a row and the way back, SETTINGS at the foot, the door to the addon's own window.

  OURS AND ANYBODY'S (Arn: "our special sauce is that we controll the bis os and pws and the apps that go in it so we can make them extra better but someone
  that just makes an addon can see how we want infomation presented and bis os and phone os will get them 90% of the way there"). The same labels for both.
  ANOTHER AUTHOR'S app stands in the STORE until the player presses GET, says "from <addon>", its card never comes before ours, and no colour code or
  picture of its own gets through. OURS may add what only this phone has: page.extra = { phone = { hero = fn, find = fn, face = fn, steps = fn } }.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D, Hub = T.Deck, T.Hub
if not D or not T.DECK_READY or not Hub or not Hub.Listen then return end
if (T.DECKHUB_MINOR or 0) >= 1 then return end
T.DECKHUB_MINOR = 1

local INK = { good = "good", bad = "warn", wait = "gold", you = "accent", quiet = "ink2", gold = "gold" }
local function caps(s) return s and tostring(s):upper() or nil end
local function Cap(s) s = tostring(s or "") return s:sub(1, 1):upper() .. s:sub(2):lower() end

local EXTRA = { "hero", "find", "face", "steps", "bar" }
local GUEST_PRIO, GUEST_APPS = 5, 2
--- Another author's words: no colour, no picture, no link in them, and not without end.
local function clean(v, most)
  if type(v) ~= "string" then return v end
  return (v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|[TAHhtnK].-|[tah]", ""):gsub("[|%c]", " "):sub(1, most or 60))
end

local phone
local function build(app)
  local guest = D.Ours and not D.Ours(app.owner) or false
  if guest then
    local n = 0
    for _, d in pairs(D.defs or {}) do if d.hub and d.owner == app.owner and d.key ~= app.key then n = n + 1 end end
    if n >= GUEST_APPS then return end
  end
  local id = app.owner .. ":" .. app.key
  local trail, later = {}, nil                             -- the pages behind rows, last = the one you see; the ask you said NOT NOW to
  local def
  local function pages() return Hub.Pages(app) end
  local function at(tab) return trail[#trail] or pages()[tab or 1] or pages()[1] or {} end
  local function go(key) for i, p in ipairs(pages()) do if p.key == key then trail = {} def.tab = i end end end
  local function button(d)
    if not d or not d.fn then return nil end
    return { word = caps(d.word), tip = d.why, peek = d.looks, fn = function() d.fn() if d.go then go(d.go) end end }
  end

  -- a page is laid out once a paint: the phone asks for its title, its boxes, its rows one after the other
  local kept, keptAt, keptTab
  local function plan(tab)
    tab = tab or def and def.tab or 1
    local page = at(tab)
    if not kept or keptAt ~= D.paints or keptTab ~= page or not D.paints then
      kept, keptAt, keptTab = Hub.Meet(phone, app, page), D.paints, page
      if guest then
        for _, k in ipairs({ "title", "under", "words", "wait", "empty" }) do kept[k] = clean(kept[k], k == "empty" and 400 or 60) end
        for _, l in ipairs({ kept.facts, kept.things, kept.more }) do for _, t in ipairs(l) do for k, v in pairs(t) do if type(v) == "string" and k ~= "is" then t[k] = clean(v, k == "what" and 120 or 60) end end t.icon = nil end end
      end
    end
    return kept
  end

  local ROW = {}
  function ROW.person(t, i)
    local pic, co
    if not t.place then pic, co = D.ClassPic(t.class) end
    local cls = t.class and Cap(t.class)
    local note = t.note or t.won and "won" or t.lost and "lost" or t.you and not t.place and "you" or nil
    return { text = t.you and t.place and "You" or t.name, pic = pic, coords = co, mark = not pic and t.place and tostring(t.place) or nil, sub = cls and note and cls .. ", " .. note or note or cls,
      tint = t.won and "good" or t.lost and "warn" or t.you and t.place and "accent" or not t.place and t.class or nil, right = t.say, ink = INK[t.tone or t.own] or "ink2" }
  end
  function ROW.debt(t) return { text = Hub.Owes(t), sub = t.note, right = t.say, ink = t.you == "owe" and "warn" or t.you == "get" and "good" or "ink2" } end
  function ROW.head(t) return { head = true, text = caps(t.word), right = t.say or "" } end
  function ROW.line(t) return { text = tostring(t.word or ""), sub = t.note, right = t.say, ink = INK[t.tone or t.own] or "ink2" } end
  function ROW.deed(t) return { text = t.word, sub = t.what, flush = true } end
  function ROW.switch(t)
    local is = t.get() and true or false
    return { text = t.word, sub = t.what, flush = true, sw = is, right = is and "ON" or "OFF", ink = is and "good" or "dim", act = { word = "switch", chip = true, peek = true, fn = function() t.set(not is) end } }
  end
  function ROW.step(t)
    return { text = t.word, sub = t.what, flush = true, right = Hub.Say(t.get()) or "-", ink = "gold", less = { word = "-", peek = true, fn = function() t.set(-1) end }, more = { word = "+", peek = true, fn = function() t.set(1) end } }
  end
  function ROW.choice(t)
    local names, is, v = {}, nil, t.get()
    for i, c in ipairs(t.choices) do names[i] = c[2] if c[1] == v then is = i end end
    return { text = t.word, sub = t.what, flush = true, card = t.word, seg = { values = names, at = is, pick = function(i) t.set(t.choices[i][1]) end } }
  end
  --- AN ORDER MADE BY HAND. The phone's list has no drag yet: what is in stands numbered (a press takes it out, UP moves it), the rest under it.
  local function picks(t, out)
    local function pic(x)
      if x.icon then return x.icon end
      if x.item and C_Item and C_Item.GetItemIconByID then return Hub.Ask(app, "item", C_Item.GetItemIconByID, x.item) end
      if x.spell and C_Spell and C_Spell.GetSpellTexture then return Hub.Ask(app, "spell", C_Spell.GetSpellTexture, x.spell) end
    end
    out[#out + 1] = { head = true, text = caps(t.word), right = t.most and #t.chosen .. " of " .. t.most or tostring(#t.chosen) }
    for i, x in ipairs(t.chosen) do
      out[#out + 1] = { text = x.name, pic = pic(x), mark = not pic(x) and tostring(i) or nil, right = pic(x) and tostring(i) or nil, tip = "Press: out of the list", act = { word = "take out", peek = true, fn = function() t.take(x.key) end },
        side = i > 1 and { word = "UP", peek = true, fn = function() t.place(x.key, i - 1) end } or nil }
    end
    if #t.rest > 0 then out[#out + 1] = { head = true, text = "NOT IN IT", right = "" } end
    local full = t.most and #t.chosen >= t.most
    for _, x in ipairs(t.rest) do
      out[#out + 1] = { text = x.name, pic = pic(x), mark = not pic(x) and "+" or nil, tint = full and "dim" or nil, act = not full and { word = "put in", peek = true, fn = function() t.place(x.key, #t.chosen + 1) end } or nil }
    end
  end
  local function row(t, i)
    local r = ROW[t.is](t, i)
    local open = t.opens and { word = "open", peek = true, fn = function() local p = Hub.Ask(app, "opens", t.opens) if type(p) == "table" then p.key = p.key or "opened" trail[#trail + 1] = p end end }
    local key = button(t.key)
    r.tip = r.tip or t.why
    if open then r.act, r.side = open, key elseif key then r.act, r.verb = key, key.word end
    return r
  end
  local function rows(things)
    local out = {}
    for i, t in ipairs(things) do
      local ok, r
      if t.is == "picks" then ok, r = pcall(picks, t, out) else ok, r = pcall(row, t, i) end
      if ok and t.is == "picks" then r = nil
      elseif ok then out[#out + 1] = r else Hub.Ask(app, "a " .. tostring(t.is), function() error(r, 0) end) end
    end
    return out
  end

  -- the card: only when something is asked of you, or when you pulled it out
  local function asks()
    local n = Hub.Now(app)
    if n.ask == "invite" and later ~= nil and n.id == later then n.ask = nil end
    return n
  end
  local card = app.now and {
    tick = true,
    prio = function(out) local n = asks() local k = Hub.ASK[n.ask or ""] or (out and 1) or nil return k and guest and math.min(k, GUEST_PRIO) or k end,
    lines = function()
      local n, list = asks(), {}
      local nx = type(n.next) == "table" and n.next or {}
      local v, tone = Hub.Say(n.value)
      for _, f in ipairs(n.facts or {}) do if #list < 3 then list[#list + 1] = { f.word, (Hub.Say(f.value)) or "-" } end end
      return { caps(app.name), "", clean(n.words or nx.word or app.about or ""), clean(v or ""), INK[n.tone or tone] or "ink2", hot = not guest and (n.ask == "turn" or n.ask == "invite") or nil, list = list }
    end,
    buttons = function()
      local n = asks()
      local nx = n.ask and n.ask ~= "here" and n.next and not n.next.off and button({ word = Hub.Fit(n.next, phone.room.word), why = n.next.why, fn = n.next.fn, go = n.next.go })
      if nx and n.ask == "invite" then return { nx, { word = "NOT NOW", peek = true, fn = function() later = n.id or false end } } end
      return { nx or { word = "OPEN", peek = true, fn = function() D.Open(id) end } }
    end,
  } or nil

  def = { owner = app.owner, key = app.key, name = clean(app.name, 16), icon = clean(app.icon or app.name, 2), order = guest and 500 or app.order, about = clean(app.about, 120), card = card, hub = true,
    guest = guest or nil, shop = guest and {} or nil,
    badge = app.now and function() local a = asks().ask return (a == "turn" or a == "invite") and 1 or nil end or nil,
    page = {
      tick = true, settings = app.settings and id or nil,
      title = function() return plan().title end,
      kicker = function() return plan().under or guest and "from " .. app.owner or nil end,
      tabs = function() local out = {} 
        local all = pages()
        for i, p in ipairs(all) do out[i] = caps(#all > 3 and p.short or Hub.Fit({ word = p.name or p.key, short = p.short }, phone.room.name)) end      -- (four side by side: the short one)
        return out
      end,
      boxes = function(tab) local out = {} for i, f in ipairs(plan(tab).facts) do out[i] = { caps(f.word), f.value, INK[f.tone] } end return out end,
      rows = function(tab)
        local out = rows(plan(tab).things)
        if #trail > 0 then table.insert(out, 1, { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() trail[#trail] = nil end } }) end
        return out
      end,
      text = function(tab) return plan(tab).empty end,
      say = function(tab) local p = plan(tab) return p.wait or p.words end,
      big = function(tab) return button(plan(tab).next) end,
      keys = function(tab)
        local p, out = plan(tab), {}
        for _, d in ipairs(p.more) do out[#out + 1] = button(d) end
        return out
      end,
    } }
  for _, k in ipairs(guest and {} or EXTRA) do               -- ours only: what no label says yet
    for _, p in ipairs(type(app.pages) == "table" and app.pages or {}) do
      if p.extra and p.extra.phone and p.extra.phone[k] then
        def.page[k] = function(tab) local e = at(tab or def.tab).extra e = e and e.phone and e.phone[k] return e and Hub.Ask(app, k, e, tab) or nil end
      end
    end
  end
  D.Register(def)
  if app.settings then
    D.hubSets = D.hubSets or {}
    D.hubSets[app.owner] = D.hubSets[app.owner] or {}
    D.hubSets[app.owner][app.key] = { key = app.key, name = app.name, about = app.about, plain = true, rows = function()
      local out = {}
      for _, g in ipairs(Hub.Settings(app)) do
        out[#out + 1] = { head = true, text = caps(g.name), right = "" }
        local l = {}
        for i, t in ipairs(g.things) do local o = {} for k, v in pairs(t) do o[k] = v end o.what = Hub.Under(t.what, phone.room.what) if o.what ~= t.what then o.why = t.what end if t.key then o.key = { word = Hub.Fit(t.key, phone.room.word), why = t.key.why, fn = t.key.fn } end l[i] = o end
        for _, r in ipairs(rows(l)) do if r.act then r.act.peek = true end out[#out + 1] = r end
      end
      return out
    end }
    D.SettingsFrom(app.owner, function() local out = {} for _, e in pairs(D.hubSets[app.owner]) do out[#out + 1] = e end table.sort(out, function(a, b) return a.key < b.key end) return out end)
  end
end

phone = Hub.Listen{ key = "phone", off = false, room = { word = 16, facts = 4, more = 3, name = 11, what = 48 },
  kinds = { person = true, debt = true, choice = true, switch = true, step = true, picks = true, deed = true, head = true },
  take = build, changed = function() D.Dirty() end }

--- FOR ANOTHER ADDON'S AUTHOR: BiSDeckAPI.Tell("MyAddon", { key, name, about, now, pages, settings, window }) -> handle with Changed(), or nil and why.
--- The words are in Hub.lua's head and in docs/hub.md. Nothing else of ours has to be touched.
if _G.BiSDeckAPI then
  function _G.BiSDeckAPI.Tell(addon, app)
    if type(addon) ~= "string" or type(app) ~= "table" then return nil, "words" end
    if D.Ours and D.Ours(addon) or addon:find("^BiS") then return nil, "ours" end
    local mine = {}
    for k, v in pairs(app) do mine[k] = v end
    mine.owner = addon
    return Hub.Tell(mine)
  end
end
