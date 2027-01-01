-- BiSTheme / dev / hub_tests.lua -- WHERE AN ADDON AND A DEVICE MEET (Hub.lua, DeckHub.lua), without the game.   cd BiSTheme && lua5.1 dev/hub_tests.lua
-- The apps here are made up, one of each label; what is asked of them: do they come out whole on a device that never heard of them?
local n, fails = 0, 0
local function ok(c, what, seen) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. what .. (seen ~= nil and ("  [" .. tostring(seen) .. "]") or "")) end end
local errors = {}
geterrorhandler = function() return function(e) errors[#errors + 1] = tostring(e) end end
local SECRET = setmetatable({}, { __tostring = function() error("a secret was read") end })
issecretvalue = function(v) return v == SECRET end
BiSTheme = {}
assert(loadfile("Hub.lua"))()
local Hub = BiSTheme.Hub
for _, o in ipairs({ "BiSSample", "BiSBad", "BiSLate" }) do Hub.OURS[o] = true end

-- AN ADDON AS ITS AUTHOR WRITES IT: everything there is, and not a word about a phone
local state = { roll = "Hi-Lo", loud = 5, on = true, order = { "a", "b" }, pressed = nil, join = false }
local ITEMS = { a = "Blue Trinket", b = "Red Trinket", c = "Green Trinket" }
local function items(list) local o = {} for i, k in ipairs(list) do o[i] = { key = k, name = ITEMS[k] } end return o end
local function rest() local o = {} for _, k in ipairs({ "a", "b", "c" }) do local is for _, x in ipairs(state.order) do is = is or x == k end if not is then o[#o + 1] = k end end return o end
local function take(k) for i, x in ipairs(state.order) do if x == k then table.remove(state.order, i) end end end
local function press(w) return function() state.pressed = w end end
local function app(owner)
  return { owner = owner, key = "main", name = "Sample", about = "One of everything", window = { word = "Big window", why = "Its own", fn = press("window") },
    now = function()
      return { ask = not state.join and "invite" or nil, id = "t1", words = "Somebody asks", value = { gold = 1500 }, facts = { { word = "In", value = 7 }, { word = "Ends in", value = { secs = 95 } } },
        next = not state.join and { word = "Join", fn = function() state.join = true end } or { word = "Waiting for the others", off = true }, more = { { word = "Call the 12 missing", why = "once", fn = press("call") }, { word = "End", fn = press("end") } } }
    end,
    pages = {
      { key = "now", name = "Now", now = true, things = function()
        return { { is = "head", word = "People", value = 3 }, { is = "person", name = "Ann", class = "MAGE", you = true, value = { change = -1420 } }, { is = "person", name = "Bob", class = "ROGUE", won = true, value = 70,
            opens = function() return { title = "Bob", things = function() return { { is = "line", word = "Since", value = "May" }, { is = "deed", word = "Whisper", what = "says hello", key = { word = "Say", fn = press("say") } } } end } end },
          { is = "debt", from = "Ann", to = "Bob", gold = 40, you = "owe", key = { word = "Pay", why = "opens a trade", fn = press("pay") } }, { is = "debt", from = "Bob", to = "Cid", gold = 3 } } end },
      { key = "set", name = "Everything else", short = "Else", facts = { { word = "a", value = 1 }, { word = "b", value = 2 }, { word = "c", value = 3 }, { word = "d", value = 4 }, { word = "fifth", value = { gold = 5 } } }, things = function()
        return { { is = "choice", word = "Kind", what = "who wins", choices = { { "Hi-Lo", "High" }, { "Lo-Hi", "Low" } }, get = function() return state.roll end, set = function(v) state.roll = v end },
          { is = "switch", word = "Sound", what = "it beeps", get = function() return state.on end, set = function(v) state.on = v end },
          { is = "step", word = "Loudness", what = "how loud", get = function() return state.loud end, set = function(by) state.loud = state.loud + by end },
          { is = "picks", word = "Trinkets", chosen = items(state.order), rest = items(rest()), most = 3, place = function(k, i) take(k) table.insert(state.order, i, k) end, take = take },
          { is = "hologram", word = "From the year 2030", value = "42" } } end },
      { key = "empty", name = "Empty", things = {}, empty = "Nothing here yet" } },
    settings = function() return { { name = "Sound", things = { { is = "switch", word = "Beep", what = "at a roll", get = function() return state.on end, set = function(v) state.on = v end }, { is = "deed", word = "Forget", what = "all of it", key = { word = "Forget", fn = press("forget") } } } } } end }
end

-- whoever comes first
local met = {}
local A = app("BiSSample")
local h = Hub.Tell(A)
local changed = 0
local tab = Hub.Listen{ key = "tablet", kinds = Hub.KINDS, room = { word = 12, facts = 4, more = 2 }, take = function(a) met[#met + 1] = a end, changed = function() changed = changed + 1 end }
ok(#met == 1 and met[1] == A, "the addon was first: the device meets it")
Hub.Tell{ owner = "BiSLate", key = "x", name = "Late" }
ok(#met == 2, "the device was first: it meets the addon")
Hub.Tell(A)
ok(#met == 2, "the same again: no second meeting")
h.Changed()
ok(changed == 1, "something changed: the device is told")
ok(Hub.Tell{ owner = "x", name = "no key" } == nil and Hub.Listen{ key = "x" } == nil, "half a word is refused")

-- THE MIDDLE: what has no room goes down, a word too long takes its short form, an unknown kind is a line
local function page(dev, key) for _, p in ipairs(Hub.Pages(A)) do if p.key == key then return Hub.Meet(dev, A, p) end end end
local m = page(tab, "now")
ok(m.next.word == "Join" and m.words == "Somebody asks" and m.facts[2].value == "1:35" and m.facts[2].tone == "wait", "what goes on now is on the page that asks for it", m.facts[2].value)
ok(m.more[1].word == "Call 12" and #m.more == 2, "the key's word fits", m.more[1].word)
ok(m.things[1].is == "deed" and m.things[1].word == "Big window" and m.things[2].is == "head", "no room for the third key: first in the list", m.things[1].word)
ok(m.things[3].say == "-1,420g" and m.things[3].own == "bad", "gold lost, with its commas and its colour", m.things[3].say)
m = page(tab, "set")
ok(#m.facts == 4 and m.things[1].is == "line" and m.things[1].word == "fifth" and m.things[1].say == "5g", "five facts, room for four: the fifth goes down")
local last = m.things[#m.things]
ok(last.is == "line" and last.word == "From the year 2030" and last.say == "42", "a kind nobody knows yet: a plain line")
ok(page(tab, "empty").empty == "Nothing here yet", "an empty page says so")
state.join = true
m = page(tab, "now")
ok(m.next == nil and m.wait == "Waiting for the others", "nothing to press: its word says what is waited for")
state.join = false
local plain = Hub.Listen{ key = "plain", take = function() end }
m = page(plain, "set")
local said = {}
for _, t in ipairs(m.things) do ok(t.is == "line", "a device that knows only lines gets lines") said[#said + 1] = t.word .. "=" .. tostring(t.say) end
said = table.concat(said, " ")
ok(said:find("Kind=High", 1, true) and said:find("Sound=on", 1, true) and said:find("Trinkets=Blue Trinket, Red Trinket", 1, true), "and nothing is lost", said)
ok(Hub.Fit({ word = "Call the 3 missing" }, 16) == "Call 3 missing" and Hub.Fit({ word = "A long one", short = "Long" }, 5) == "Long" and Hub.Fit({ word = "Unbelievable" }, 4) == "Unbe", "words made to fit")

ok(Hub.Under("It opens. Off: it stays shut until you open it yourself", 30) == "It opens" and Hub.Under("One sentence that goes on and on and on", 20) == "One sentence..." and Hub.Under("Short", 20) == "Short", "a line under something: its first sentence, or cut at a word", Hub.Under("One sentence that goes on and on and on", 20))
ok(select(2, Hub.Say({ gold = 0 })) == "quiet", "no gold does not shine")
do                                                         -- what stands beside a switch may be longer where the device gives it two lines
  local long = "Without it, people who do not have Gamba cannot play"
  local function at(room) local m = Hub.Meet({ key = "x", kinds = { switch = true, line = true }, room = room }, { owner = "BiSX", key = "x", name = "X", wrong = {} },
    { key = "p", things = function() return { { is = "switch", word = "Chat", what = long, get = function() end, set = function() end }, { is = "line", word = "L", note = long } } end }) return m.things[1].what, m.things[2].note end
  local a, b = at({ word = 16, facts = 4, more = 3, name = 11, what = 48, beside = 62 })
  ok(a == long and b ~= long, "beside a switch: whole; under a line: cut", a)
  ok(Hub.Listen{ key = "two", take = function() end, room = { beside = 62 } }.room.beside == 62, "a device that listens keeps what it said of it")
  Hub.devices.two = nil
  a = at({ word = 16, facts = 4, more = 3, name = 11, what = 48 }) ok(a ~= long, "a device that says nothing of it: as before", a)
end

-- AN ADDON THAT BREAKS, AND THE GAME'S SECRETS
local bad = { owner = "BiSBad", key = "x", name = "Bad", pages = { { key = "p", name = "P", things = function() error("oops") end, facts = function() return SECRET end, words = function() return SECRET end } } }
Hub.Tell(bad)
for _ = 1, 9 do local r = Hub.Meet(tab, bad, bad.pages[1]) ok(#r.things == 0 and r.words == nil, "a broken page is an empty page") end
ok(#errors == 1 and errors[1]:find("BiSBad", 1, true), "said once, with its name", #errors)
ok(Hub.Say(SECRET) == nil, "a hidden value is nothing, and nobody looks at it")

-- THE PHONE: every button pressed (the stand-in of _bisdev/dev/phone.lua)
local f = io.open("../_bisdev/dev/phone.lua")
if f then
  f:close()
  local P = dofile("../_bisdev/dev/phone.lua").New()
  BiSTheme.Deck, BiSTheme.DECK_READY = P.Deck, true
  assert(loadfile("DeckHub.lua"))()
  local def = P.defs["BiSSample:main"]
  ok(def and not def.guest and P.settings.BiSSample, "ours is on the phone")
  local function back() while def.page.rows(1)[1].text == "Back" do def.page.rows(1)[1].act.fn() end end
  local r = P:Press("BiSSample:main", { fresh = function() back() state.roll, state.loud, state.on, state.order, state.pressed, state.join = "Hi-Lo", 5, true, { "a", "b" }, nil, false end, may = { JOIN = "x" } })
  for _, w in ipairs(r.wrong) do if not w:find("nothing came of it", 1, true) then ok(false, w) end end      -- (the sample's keys only note that they were pressed)
  ok(r.pressed > 12, "buttons", r.pressed)
  back()
  local function find(t, text) for _, x in ipairs(def.page.rows(t)) do if x.text == text then return x end end end
  state.order = { "a", "b" }
  ok(find(2, "Red Trinket").side.word == "UP" and find(2, "Blue Trinket").side == nil, "an order by hand: UP on all but the first")
  find(2, "Red Trinket").side.fn() ok(state.order[1] == "b", "moved up")
  find(2, "Green Trinket").act.fn() ok(state.order[3] == "c", "put in") find(2, "Blue Trinket").act.fn() ok(#state.order == 2, "taken out")
  find(1, "Bob").act.fn()
  ok(def.page.title() == "Bob" and def.page.rows(1)[1].text == "Back" and find(1, "Since"), "a row opens, and there is a way back") back()
  ok(def.card.prio() == 8 and def.card.lines().hot and def.badge() == 1, "asked: the card comes, the icon has its number")
  ok(def.card.lines()[4] == "1,500g" and def.card.buttons()[2].word == "NOT NOW", "what for, and NOT NOW", def.card.lines()[4])
  def.card.buttons()[2].fn() ok(def.card.prio() == nil and def.badge() == nil, "not now: gone, for this one")
  -- anybody's addon: the same page, its own place
  local g = app("SomeAddon") g.name = "|cffff0000Red|r" g.pages[1].words = "|TInterface\\x:0|t see |cff00ff00this|r"
  g.pages[1].extra = { phone = { hero = function() return { art = "paint" } end } } A.pages[1].extra = g.pages[1].extra
  Hub.Tell(g) local gd = P.defs["SomeAddon:main"]
  ok(gd.guest and gd.name == "Red" and gd.page.kicker() == "from SomeAddon" and gd.order == 500, "another author's: from the store, its name on it", gd.page.kicker())
  ok(gd.page.say(1) == " see this" and gd.card.prio() == 5 and not gd.card.lines().hot and not gd.page.hero, "no colours, no pictures, never before ours", gd.page.say(1))
  ok(#gd.page.rows(1) == #def.page.rows(1), "and laid out the same")
  local A2 = app("BiSSample") A2.pages[1].extra = g.pages[1].extra Hub.Tell(A2)
  ok(P.defs["BiSSample:main"].page.hero(1).art == "paint" and P.defs["BiSSample:main"].page.hero(2) == nil, "ours may add what only the phone has, on that page only")
  BiSDeckAPI = {} BiSTheme.DECKHUB_MINOR = nil assert(loadfile("DeckHub.lua"))()
  ok(select(2, BiSDeckAPI.Tell("BiSGamba", app("x"))) == "ours" and BiSDeckAPI.Tell("Fishing", app("x")) and P.defs["Fishing:main"].guest, "the door for everybody: under their own name only")
  Hub.Tell{ owner = "BiSSample", key = "small", name = "Small", now = function() return { words = "fine" } end, things = function() return { { is = "line", word = "All of it", value = 1 } } end }
  local sd = P.defs["BiSSample:small"]
  ok(sd and sd.page.rows(1)[1].text == "All of it" and sd.page.say(1) == "fine", "no pages: what stands in the app is its one page")
  for i = 2, 3 do local x = app("SomeAddon") x.key = "k" .. i Hub.Tell(x) end
  ok(P.defs["SomeAddon:k2"] and not P.defs["SomeAddon:k3"], "two apps an addon")
else print("(no _bisdev beside this folder: the phone was not pressed)") end
print(("== the hub %s (%d checks)"):format(fails == 0 and "ok" or "FAILED " .. fails, n))
os.exit(fails == 0 and 0 or 1)
