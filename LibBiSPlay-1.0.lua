--[[
  LibBiSPlay-1.0  --  THE MULTIPLAYER BACKEND FOR EVERY GAME (22 Nov 2026).

  Arn, 22 Nov: "an easier way to start multiplayer battles, maybe we api the multiplayer thing, im thinking the infrastructures api
  it so we dont have to keep building it into the games we infrastructure the connectivity backend like battle.net and steam does
  for their games". STRIKE, MADNESS and NACHT each grew their own ask / yes / no / version / card / bye; a game now hands itself in
  and gets a SESSION.

  WHAT A GAME DOES - all of it:
    LibBiSPlay:Game{ key = "chess", name = "Chess", owner = "MyAddon", ver = 1,
      start = function(s) ... end,                      -- both sides: s.me = 1 (who asked) or 2, s.foe, s.opts, s.info
      can = function() return true end,                 -- may it start now? (nil, "why" = no)
      opts = function() return "a:1" end,               -- what the asker decides (a seed ...), at most 100 plain characters
      info = function() return "Horde" end }            -- what the one who says yes adds
    s:Send(text)      arrives once, in order, or the session ends       s.onMessage = function(text) end
    s:Fast(text)      arrives soon or never (positions)                 s.onFast = function(text) end
    s:Hold(true)      "I am in a fight" (they wait longer)              s.onHold = function(on) end
    s:Result("win" | "loss" | "draw")   kept in both records when the two agree
    s:Leave()         s.onEnd = function(why) end   why = left | lost | gone | broke | you
    s.ping            seconds there and back
  WHAT A PLAYER GETS: People() - who is here and what they can play (asked when somebody looks, never by itself), Invite, Answer,
  Queue (find me a match), Block, the switches `visible` and `dnd`, Record.

  HOW IT TALKS (measured, _bisdev/docs/solved.md): a group or guild line costs the one message a second every BiS addon shares, so
  only WHO goes there, through LibBiSComm's queue; everything else is an addon WHISPER by the whole name (about 20 a second, half a
  second there and back). A chat lockdown (some raid fights) stops all of it: a session waits, then says lost.

  RULES: a line from the wire is never trusted (lengths, numbers, who sent it); strangers are not answered; nobody is asked in a
  fight; a sender past the flood limit is deaf to us; every callback is pcalled; nothing ticks with nothing on.
  LibBiSPlay.New(env) makes one for the tests: env = { me, now, send, shout, fight, known, rand, db }.
]]
local MAJOR, MINOR = "LibBiSPlay-1.0", 1
local old = _G.LibBiSPlay
if old and (old.MINOR or 0) >= MINOR then return end

local PROTO = "1"
local K = {
  ASK_WAIT = 60, LOOK_EVERY = 10, HERE_EVERY = 5, PEOPLE_KEEP = 180, QUEUE_FOR = 300,
  SILENT = 60, HELD = 180, BEAT = 5, RTO = 1.5, RTO_MOST = 8, WINDOW = 64, ACK_WAIT = 0.25,
  TEXT = 190, OPTS = 100, FLOOD_N = 40, FLOOD_S = 5, FLOOD_SESSION = 200, INVITES = 3,
}

local function bare(n) return (tostring(n or ""):gsub("%-[^%s]*$", "")) end       -- "Name Surname-Realm" -> "Name Surname"
local function same(a, b) return a ~= nil and b ~= nil and bare(a) == bare(b) end
--- A short plain word or text safe on the wire ("|" is the separator).
local function clean(s, most)
  s = tostring(s == nil and "" or s):gsub("[|%c]", " ")
  return s:sub(1, most)
end
local function key(s) return type(s) == "string" and s:match("^[%w_]+$") and #s <= 16 and s or nil end

local function New(env)
  local P = { MAJOR = MAJOR, MINOR = MINOR, K = K, games = {}, people = {}, out = {}, inn = {}, block = {}, hear = {}, floods = {}, visible = true, dnd = false, openTo = "known" }
  local function now() return env.now() end
  local function me() return bare(env.me()) end
  local function fight() return env.fight and env.fight() and true or false end
  local function send(to, ...)
    local parts = { PROTO, ... }
    for i = 1, #parts do parts[i] = tostring(parts[i]) end
    local line = table.concat(parts, "|")
    if #line > 250 then return false, "too long" end
    return env.send(line, to)
  end
  local function fire(event, ...)
    for _, fn in pairs(P.hear[event] or {}) do
      local ok, err = pcall(fn, ...)
      if not ok and geterrorhandler then pcall(geterrorhandler(), "LibBiSPlay " .. event .. ": " .. tostring(err)) end
    end
    if env.wake then env.wake() end
  end
  --- INVITE(inv) INVITE_GONE(inv, why) ANSWER(out, yes, why) SESSION(s) END(s, why) PEOPLE() QUEUE(key | nil) RECORD(foe, game, word)
  function P:On(event, owner, fn) P.hear[event] = P.hear[event] or {} P.hear[event][owner] = fn end

  -- GAMES ------------------------------------------------------------------------------------------------------------
  function P:Game(def)
    if type(def) ~= "table" or not key(def.key) or type(def.start) ~= "function" then return nil, "key (letters, digits, _) and start" end
    if type(def.owner) ~= "string" or def.owner == "" then return nil, "owner" end
    local ver = tonumber(def.ver) or 1
    local had = P.games[def.key]
    if had and had.owner ~= def.owner then return nil, "taken" end
    P.games[def.key] = { key = def.key, name = clean(def.name or def.key, 30), owner = def.owner, ver = ver, start = def.start, can = def.can, opts = def.opts, info = def.info, line = def.line }
    return P.games[def.key]
  end
  --- My games as they go on the wire: "chess:1,strike:3".
  local function blob()
    local out, n = {}, 0
    local keys = {}
    for k in pairs(P.games) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
      local w = k .. ":" .. P.games[k].ver
      if n + #w + 1 > 150 then break end
      n = n + #w + 1
      out[#out + 1] = w
    end
    return table.concat(out, ",")
  end

  -- PEOPLE -----------------------------------------------------------------------------------------------------------
  function P:State()
    if P.session then return "playing" end
    if fight() then return "fight" end
    return P.dnd and "dnd" or "free"
  end
  --- Ask who is here (the guild and the group in one line each, at most every LOOK_EVERY seconds).
  function P:Look()
    local t = now()
    if P.lookedAt and t - P.lookedAt < K.LOOK_EVERY then return false, "just looked" end
    P.lookedAt = t
    return env.shout and env.shout("WHO") and true or false
  end
  local function here(to) return send(to, "HERE", P:State(), P.queue or "-", blob()) end
  --- Somebody asked who is here (through LibBiSComm or a whisper). Answered to people I know, when I am visible.
  function P:OnWho(sender)
    if not P.visible or same(sender, me()) or P.block[bare(sender)] or not env.known(sender) then return false end
    P.told = P.told or {}
    local t = now()
    if P.told[bare(sender)] and t - P.told[bare(sender)] < K.HERE_EVERY then return false end
    P.told[bare(sender)] = t
    here(sender)
    return true
  end
  --- Who is here: { name, to, state, games = { key = ver }, queue, where, seen }, the free ones first.
  function P:People()
    local out, t = {}, now()
    for n, p in pairs(P.people) do if t - p.seen <= K.PEOPLE_KEEP then out[#out + 1] = p else P.people[n] = nil end end
    table.sort(out, function(a, b)
      if (a.state == "free") ~= (b.state == "free") then return a.state == "free" end
      return a.name < b.name
    end)
    return out
  end
  --- The games we both have, in the same version: { game, ... }; second list: theirs or mine is older.
  function P:Common(name)
    local p = P.people[bare(name)]
    local yes, no = {}, {}
    for k, g in pairs(P.games) do
      local v = p and p.games[k]
      if v == g.ver then yes[#yes + 1] = g elseif v then no[#no + 1] = g end
    end
    local function byName(a, b) return a.name < b.name end
    table.sort(yes, byName) table.sort(no, byName)
    return yes, no
  end
  function P:Block(name, on) P.block[bare(name)] = on and true or nil if env.db then env.db.block = P.block end end

  -- INVITES ----------------------------------------------------------------------------------------------------------
  local function newId()
    P.ids = (P.ids or 0) + 1
    return ("%d%03d%d"):format(math.floor(now()) % 100000, env.rand(1000) - 1, P.ids)
  end
  --- Ask somebody. The invite's id, or nil and why.
  function P:Invite(name, gameKey, auto)
    local g = P.games[gameKey]
    if not g then return nil, "no such game" end
    if not name or bare(name) == "" then return nil, "nobody" end
    if same(name, me()) then return nil, "yourself" end
    if P.session then return nil, "playing" end
    if fight() then return nil, "in a fight" end
    local n = 0
    for _, o in pairs(P.out) do
      n = n + 1
      if same(o.to, name) then return nil, "already asked" end
    end
    if n >= K.INVITES then return nil, "too many asked" end
    if g.can then
      local ok, can, why = pcall(g.can)
      if not ok or not can then return nil, ok and why or "cannot start" end
    end
    local p = P.people[bare(name)]
    if p and p.games[gameKey] and p.games[gameKey] ~= g.ver then return nil, "version" end
    local id = newId()
    local opts = ""
    if g.opts then local ok, o = pcall(g.opts) opts = ok and clean(o, K.OPTS) or "" end
    local sent, why = send(name, "INV", id, gameKey, g.ver, auto and "1" or "0", opts)
    if not sent then return nil, why or "did not leave" end
    P.out[id] = { id = id, to = name, game = gameKey, opts = opts, at = now(), auto = auto }
    fire("ASKED", P.out[id])
    return id
  end
  function P:Cancel(id)
    local o = P.out[id]
    if not o then return false end
    P.out[id] = nil
    send(o.to, "OUT", id)
    fire("ANSWER", o, false, "cancelled")
    return true
  end
  local function gone(inv, why) P.inn[inv.id] = nil fire("INVITE_GONE", inv, why) end

  -- SESSIONS ---------------------------------------------------------------------------------------------------------
  local Session = {}
  Session.__index = Session
  local function begin(id, gameKey, mine, partner, opts, info)
    local g = P.games[gameKey]
    local s = setmetatable({ id = id, game = gameKey, name = g.name, me = mine, foe = bare(partner), to = partner, opts = opts or "", info = info or "", at = now(),
      outN = 0, inN = 0, unacked = {}, waiting = {}, heard = now(), sentAt = now(), seen = {} }, Session)
    P.session = s
    P.queue = nil
    for oid, o in pairs(P.out) do if oid ~= id then P.out[oid] = nil send(o.to, "OUT", oid) end end
    for _, inv in pairs(P.inn) do if inv.id ~= id then send(inv.from, "NO", inv.id, "busy") gone(inv, "busy") end end
    fire("SESSION", s)
    local ok, err = pcall(g.start, s)
    if not ok then
      if geterrorhandler then pcall(geterrorhandler(), "LibBiSPlay " .. gameKey .. ": " .. tostring(err)) end
      s:Leave("broke")
    end
    return s
  end
  local function call(s, field, ...)
    local fn = s[field]
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok and geterrorhandler then pcall(geterrorhandler(), "LibBiSPlay " .. s.game .. " " .. field .. ": " .. tostring(err)) end
  end
  local function over(s, why)
    if s.over then return end
    s.over = why
    if P.session == s then P.session = nil end
    call(s, "onEnd", why)
    fire("END", s, why)
  end
  local function sendM(s, n)
    local u = s.unacked[n]
    if not u then return end
    u.at, u.tries = now(), u.tries + 1
    s.ackDue, s.sentAt = nil, now()
    send(s.to, "M", s.id, n, s.inN, u.text)
  end
  --- Arrives once and in order. True, or nil and why ("over", "too long", "full" - they stopped answering).
  function Session:Send(text)
    if self.over then return nil, "over" end
    text = tostring(text or "")
    if #text > K.TEXT or text:find("%c") then return nil, "too long" end
    local n = 0
    for _ in pairs(self.unacked) do n = n + 1 end
    if n >= K.WINDOW then return nil, "full" end
    self.outN = self.outN + 1
    self.unacked[self.outN] = { text = text, at = now(), tries = 0 }
    sendM(self, self.outN)
    if env.wake then env.wake() end
    return true
  end
  --- Arrives soon or never.
  function Session:Fast(text)
    if self.over then return nil, "over" end
    text = tostring(text or "")
    if #text > K.TEXT or text:find("%c") then return nil, "too long" end
    self.sentAt = now()
    return send(self.to, "F", self.id, text)
  end
  function Session:Hold(on)
    if self.over then return end
    self.holding = on and true or nil
    send(self.to, "HOLD", self.id, on and "1" or "0")
  end
  local FITS = { win = "loss", loss = "win", draw = "draw" }
  local function settle(s)
    if not (s.mine and s.theirs) or s.settled then return end
    s.settled = true
    if FITS[s.mine] ~= s.theirs then return end             -- the two do not agree: no record
    if env.db then
      env.db.record = type(env.db.record) == "table" and env.db.record or {}
      local r = env.db.record
      r[s.foe] = type(r[s.foe]) == "table" and r[s.foe] or {}
      local g = type(r[s.foe][s.game]) == "table" and r[s.foe][s.game] or { win = 0, loss = 0, draw = 0 }
      r[s.foe][s.game] = g
      g[s.mine] = (g[s.mine] or 0) + 1
    end
    fire("RECORD", s.foe, s.game, s.mine)
  end
  function Session:Result(word)
    if not FITS[word] or self.mine then return nil end
    self.mine = word
    if not self.over then send(self.to, "RES", self.id, word) end
    settle(self)
    return true
  end
  function Session:Leave(why)
    if self.over then return end
    send(self.to, "BYE", self.id, clean(why or "left", 12))
    over(self, why == "broke" and "broke" or "you")
  end
  --- Is the partner silent longer than they may be?
  local function stepSession(s)
    local t = now()
    local quiet = t - s.heard
    if quiet > (s.theyHold and K.HELD or K.SILENT) then
      send(s.to, "BYE", s.id, "lost")
      return over(s, "lost")
    end
    local lowest
    for n, u in pairs(s.unacked) do
      if t - u.at > math.min(K.RTO_MOST, K.RTO * 2 ^ math.min(3, u.tries - 1)) and (not lowest or n < lowest) then lowest = n end
    end
    if lowest then for n = lowest, lowest + 3 do if s.unacked[n] and (n == lowest or t - s.unacked[n].at > K.RTO) then sendM(s, n) end end end
    if s.ackDue and t >= s.ackDue then
      s.ackDue, s.sentAt = nil, t
      send(s.to, "A", s.id, s.inN)
    end
    if t - s.sentAt >= K.BEAT then
      s.sentAt = t
      s.beat = (s.beat or 0) + 1
      s.beats = { [s.beat] = t }
      send(s.to, "HB", s.id, s.beat)
    end
  end

  --- Say yes or no to an invite. The session, or nil and why.
  function P:Answer(id, yes)
    local inv = P.inn[id]
    if not inv then return nil, "gone" end
    if not yes then
      send(inv.from, "NO", id, "no")
      gone(inv, "no")
      return nil, "no"
    end
    if fight() then return nil, "in a fight" end
    local g = P.games[inv.game]
    local ok, can, why = true, true, nil
    if g and g.can then ok, can, why = pcall(g.can) end
    if not (g and ok and can) then
      send(inv.from, "NO", id, "cannot")
      gone(inv, "cannot")
      return nil, ok and why or "cannot start"
    end
    local info = ""
    if g.info then local ok2, i = pcall(g.info) info = ok2 and clean(i, K.OPTS) or "" end
    if not send(inv.from, "YES", id, info) then gone(inv, "did not leave") return nil, "did not leave" end
    P.inn[id] = nil
    fire("INVITE_GONE", inv, "yes")
    return begin(id, inv.game, 2, inv.from, inv.opts, info)
  end

  -- FIND ME A MATCH --------------------------------------------------------------------------------------------------
  --- Stand in line for a game (nil = out of it). Whoever is in the same line and knows me is matched, no card.
  function P:Queue(gameKey)
    if gameKey and not P.games[gameKey] then return nil, "no such game" end
    if gameKey and P.session then return nil, "playing" end
    P.queue, P.queuedAt = gameKey, gameKey and now() or nil
    fire("QUEUE", gameKey)
    if gameKey then
      P.lookedAt = nil
      P:Look()
      for _, p in ipairs(P:People()) do P:Match(p) end
    end
    return true
  end
  function P:Match(p)
    if not P.queue or p.queue ~= P.queue or P.session or p.games[P.queue] ~= P.games[P.queue].ver then return end
    if me() < p.name then
      for _, o in pairs(P.out) do if same(o.to, p.name) then return end end
      P:Invite(p.to, P.queue, true)
    else
      P.nudged = P.nudged or {}
      if not P.nudged[p.name] or now() - P.nudged[p.name] > K.LOOK_EVERY then P.nudged[p.name] = now() here(p.to) end
    end
  end

  -- THE WIRE ---------------------------------------------------------------------------------------------------------
  local W = {}
  local function mine(id, sender) local s = P.session if s and s.id == id and same(sender, s.to) then s.heard = now() return s end end
  --- A line for a session I do not have: tell them once, so their side ends too.
  local function stray(id, sender)
    P.strays = P.strays or {}
    if type(id) ~= "string" or #id > 20 then return end
    local k2 = bare(sender) .. id
    if P.strays[k2] and now() - P.strays[k2] < K.BEAT then return end
    P.strays[k2] = now()
    send(sender, "BYE", id, "gone")
  end
  function W.WHO(sender) P:OnWho(sender) end
  function W.HERE(sender, f)
    if P.block[bare(sender)] or not env.known(sender) then return end
    local games = {}
    local n = 0
    for k, v in tostring(f[3] or ""):gmatch("([%w_]+):(%d+)") do
      n = n + 1
      if n > 30 then break end
      if key(k) then games[k] = tonumber(v) end
    end
    local st = f[1]
    if st ~= "free" and st ~= "playing" and st ~= "fight" and st ~= "dnd" then st = "free" end
    local p = { name = bare(sender), to = sender, state = st, queue = key(f[2]), games = games, where = env.known(sender), seen = now() }
    P.people[p.name] = p
    fire("PEOPLE")
    P:Match(p)
  end
  function W.INV(sender, f)
    local id, gameKey, ver, auto = f[1], key(f[2]), tonumber(f[3]), f[4] == "1"
    if not (id and id:match("^%d+$") and #id <= 20 and gameKey and ver) then return end
    if P.block[bare(sender)] or (P.openTo ~= "anyone" and not env.known(sender)) then return end
    local g = P.games[gameKey]
    if not g then return send(sender, "NO", id, "game") end
    if g.ver ~= ver then return send(sender, "NO", id, "version") end
    if P.session then return send(sender, "NO", id, "busy") end
    if fight() then return send(sender, "NO", id, "fight") end
    if P.dnd and not (auto and P.queue == gameKey) then return send(sender, "NO", id, "dnd") end
    local n = 0
    for _, x in pairs(P.inn) do
      n = n + 1
      if same(x.from, sender) then P.inn[x.id] = nil fire("INVITE_GONE", x, "again") n = n - 1 end
    end
    if n >= K.INVITES then return send(sender, "NO", id, "busy") end
    local inv = { id = id, from = sender, name = bare(sender), game = gameKey, title = g.name, opts = clean(f[5], K.OPTS), at = now(), auto = auto }
    P.inn[id] = inv
    if auto and P.queue == gameKey then return P:Answer(id, true) end
    fire("INVITE", inv)
  end
  function W.YES(sender, f)
    local o = P.out[f[1] or ""]
    if not (o and same(o.to, sender)) then return stray(f[1], sender) end
    P.out[o.id] = nil
    if P.session then return send(sender, "BYE", o.id, "busy") end
    fire("ANSWER", o, true)
    begin(o.id, o.game, 1, sender, o.opts, clean(f[2], K.OPTS))
  end
  function W.NO(sender, f)
    local o = P.out[f[1] or ""]
    if not (o and same(o.to, sender)) then return end
    P.out[o.id] = nil
    fire("ANSWER", o, false, clean(f[2], 12))
  end
  function W.OUT(sender, f)
    local inv = P.inn[f[1] or ""]
    if inv and same(inv.from, sender) then gone(inv, "cancelled") end
  end
  function W.M(sender, f)
    local s = mine(f[1], sender)
    if not s then return stray(f[1], sender) end
    local n, ack, text = tonumber(f[2]), tonumber(f[3]), f[4] or ""
    if not (n and ack) or n % 1 ~= 0 or n < 1 then return end
    for k2 in pairs(s.unacked) do if k2 <= ack then s.unacked[k2] = nil end end
    if not s.ackDue then s.ackDue = now() + K.ACK_WAIT end
    if n <= s.inN or n > s.inN + K.WINDOW then return end
    s.waiting[n] = text
    while s.waiting[s.inN + 1] and not s.over do
      s.inN = s.inN + 1
      local t = s.waiting[s.inN]
      s.waiting[s.inN] = nil
      call(s, "onMessage", t)
    end
  end
  function W.A(sender, f)
    local s = mine(f[1], sender)
    if not s then return stray(f[1], sender) end
    local ack = tonumber(f[2])
    if ack then for k2 in pairs(s.unacked) do if k2 <= ack then s.unacked[k2] = nil end end end
  end
  function W.F(sender, f) local s = mine(f[1], sender) if s then call(s, "onFast", f[2] or "") else stray(f[1], sender) end end
  function W.HB(sender, f) local s = mine(f[1], sender) if s then send(sender, "HBA", s.id, tonumber(f[2]) or 0) else stray(f[1], sender) end end
  function W.HBA(sender, f)
    local s = mine(f[1], sender)
    local t = s and s.beats and s.beats[tonumber(f[2]) or -1]
    if t then s.ping = now() - t end
  end
  function W.HOLD(sender, f)
    local s = mine(f[1], sender)
    if s then s.theyHold = f[2] == "1" or nil call(s, "onHold", s.theyHold and true or false) end
  end
  function W.RES(sender, f)
    local s = P.session
    if not (s and s.id == f[1] and same(sender, s.to)) then s = P.lastSession and P.lastSession.id == f[1] and same(sender, P.lastSession.to) and P.lastSession or nil end
    if s and FITS[f[2] or ""] and not s.theirs then s.theirs = f[2] s.heard = now() settle(s) end
  end
  function W.BYE(sender, f)
    local o = P.out[f[1] or ""]
    if o and same(o.to, sender) then P.out[o.id] = nil fire("ANSWER", o, false, clean(f[2], 12)) end
    local s = mine(f[1], sender)
    if s then over(s, f[2] == "lost" and "lost" or f[2] == "gone" and "gone" or "left") end
  end
  P:On("END", P, function(s) P.lastSession = s end)

  --- How many lines this sender sent lately; past the limit they are not heard.
  local function flooded(sender, inSession)
    local k2 = bare(sender)
    local f = P.floods[k2]
    local t = now()
    if not f or t - f.at > K.FLOOD_S then f = { at = t, n = 0 } P.floods[k2] = f end
    f.n = f.n + 1
    return f.n > (inSession and K.FLOOD_SESSION or K.FLOOD_N)
  end
  function P:OnLine(line, sender)
    if type(line) ~= "string" or type(sender) ~= "string" or #line > 255 or same(sender, me()) then return end
    local proto, cmd, rest = line:match("^(%d+)|(%u+)|?(.*)$")
    if proto ~= PROTO or not W[cmd] then return end
    if flooded(sender, P.session and same(sender, P.session.to)) then return end
    local f = {}
    local most = cmd == "M" and 4 or cmd == "F" and 2 or cmd == "INV" and 5 or 9      -- (the last field may hold anything but a control)
    local at = 1
    while #f < most - 1 do
      local i = rest:find("|", at, true)
      if not i then break end
      f[#f + 1] = rest:sub(at, i - 1)
      at = i + 1
    end
    f[#f + 1] = rest:sub(at)
    W[cmd](sender, f)
    if env.wake then env.wake() end
  end

  -- THE BEAT ---------------------------------------------------------------------------------------------------------
  --- Is there anything to tick for?
  function P:Busy() return (P.session or P.queue or next(P.out) or next(P.inn)) and true or false end
  function P:Tick()
    local t = now()
    for id, o in pairs(P.out) do if t - o.at > K.ASK_WAIT then P.out[id] = nil send(o.to, "OUT", id) fire("ANSWER", o, false, "no answer") end end
    for _, inv in pairs(P.inn) do if t - inv.at > K.ASK_WAIT then gone(inv, "late") end end
    if P.session then stepSession(P.session) end
    if P.queue then
      if t - (P.queuedAt or t) > K.QUEUE_FOR then P:Queue(nil)
      elseif not P.lookedAt or t - P.lookedAt > 30 then P:Look() end
    end
    return P:Busy()
  end
  --- { foe = { game = { win, loss, draw } } }, a copy.
  function P:Record()
    local out = {}
    for foe, games in pairs(env.db and type(env.db.record) == "table" and env.db.record or {}) do
      out[foe] = {}
      for g, r in pairs(type(games) == "table" and games or {}) do out[foe][g] = { win = r.win or 0, loss = r.loss or 0, draw = r.draw or 0 } end
    end
    return out
  end
  --- The saved table (block list, records): an addon lends it at load.
  function P:Keep(db)
    if type(db) ~= "table" then return end
    env.db = db
    db.record = type(db.record) == "table" and db.record or {}
    db.block = type(db.block) == "table" and db.block or {}
    P.block = db.block
    if db.visible == false then P.visible = false end
    if db.dnd == true then P.dnd = true end
  end
  function P:SetVisible(on) P.visible = on and true or false if env.db then env.db.visible = not on and false or nil end end
  function P:SetDND(on) P.dnd = on and true or false if env.db then env.db.dnd = on and true or nil end end
  return P
end

-- IN THE CLIENT ----------------------------------------------------------------------------------------------------------

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok then return plain(a) end
end
local PREFIX = "BiSPlay"
local frame
local env = {
  me = function() return ask(GetUnitName, "player", false) or ask(UnitName, "player") or "?" end,
  now = function() return ask(GetTime) or 0 end,
  rand = function(n) return math.random(n) end,
  fight = function() return ask(InCombatLockdown) == true end,
  send = function(line, to)
    local fn = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
    if type(fn) ~= "function" then return false, "none" end
    if C_ChatInfo and ask(C_ChatInfo.InChatMessagingLockdown) == true then return false, "lockdown" end
    local ok, code = pcall(fn, PREFIX, line, "WHISPER", to)
    code = plain(code)
    return ok and (code == nil or code == true or code == 0) or false, tostring(code)
  end,
  shout = function()
    local lib = rawget(_G, "LibBiSComm")
    if type(lib) ~= "table" or not lib.SendTo then return false end
    local a = ask(lib.SendTo, lib, "GUILD", "PLAY", "WHO")
    local b = ask(lib.Send, lib, "PLAY", "WHO")
    return (a or b) and true or false
  end,
  known = function(name)
    local lib = rawget(_G, "LibBiSComm")
    local n = bare(name)
    if type(lib) == "table" then
      if lib.Peer and ask(lib.Peer, lib, n) then return "group" end
      if lib.InGuild and ask(lib.InGuild, lib, n) then return "guild" end
    end
    if C_FriendList and ask(C_FriendList.IsFriend, n) then return "friend" end
    local info = C_FriendList and ask(C_FriendList.GetFriendInfo, n)
    if type(info) == "table" then return "friend" end
    return nil
  end,
}
local P = New(env)
P.New = New
P.PREFIX = PREFIX
_G.LibBiSPlay = P

if CreateFrame then
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
  frame = CreateFrame("Frame")
  P.frame = frame
  local acc = 0
  local function beat(_, el)
    acc = acc + (el or 0)
    if acc < 0.1 then return end
    acc = 0
    if not P:Tick() then frame:SetScript("OnUpdate", nil) frame.on = nil end
  end
  --- Something is on: tick until nothing is.
  env.wake = function() if not frame.on and P:Busy() then frame.on = true frame:SetScript("OnUpdate", beat) end end
  frame:RegisterEvent("CHAT_MSG_ADDON")
  frame:RegisterEvent("PLAYER_LOGIN")
  frame:SetScript("OnEvent", function(_, event, prefix, msg, _, sender)
    if event == "PLAYER_LOGIN" then
      local lib = rawget(_G, "LibBiSComm")
      if type(lib) == "table" and lib.RegisterGuildMod and lib.RegisterHandler then
        pcall(lib.RegisterGuildMod, lib, "PLAY")
        pcall(lib.RegisterHandler, lib, "PLAY", "WHO", function(who) P:OnWho(who) end)
      end
      return
    end
    if plain(prefix) ~= PREFIX then return end
    msg, sender = plain(msg), plain(sender)
    if msg and sender then P:OnLine(msg, sender) env.wake() end
  end)
end
