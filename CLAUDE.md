Read ../_bisdev/CLAUDE.md first.

## Layout (BiSTheme only)

- `BiSTheme.toc`: `## Interface: 20506`, `## Version: 1.3.1`, `## X-Category: Library`. It has no SavedVariables, no dependencies and no slash commands. Load order: `BiSTheme.lua`, `Console.lua`, `Options.lua`. The TOC notes say it should load first and that other addons list it under OptionalDeps.
- This addon holds the master copies. `Console.lua` and `Options.lua` are what `../_bisdev/sync.ps1` copies byte for byte into every other addon's `Libs\BiSTheme\`. Change them here and sync out, never the other way. There is no `Libs/` folder in this addon.
- `BiSTheme.lua` (118 lines): the palette, in the global `BiSTheme` (usually `local T`).
  - `T.hex` (dark, the default) and `T.hexLight`: named colours stored as hex. The ground colours are `bg`, `surface`, `sunken`, `line`, `line2`. The text colours are `ink`, `ink2`, `muted`. The accent is `accent`/`accentSoft`. The meaning colours are `good`, `warn`, `gold`, `slate`, `dim`. Item quality colours are `epic`, `rare` and so on.
  - Helpers: `T.rgb`, `T.rgba`, `T.text` (wraps text in a `|cff…|r` colour code), `T.classRGB`, `T.pctColor`, `T.skin(frame)`. An unknown colour name falls back to `ink`.
- `Console.lua` (230 lines): the `BiS> _` prompt shown in window headers. It skips loading if an equal or newer copy already ran (`CONSOLE_MINOR`, currently 4).
  - Its own palette fallback, used only when `BiSTheme.lua` never ran, i.e. when the file ships embedded in another addon.
  - `T.CONSOLE` defaults (`cycle`, `hold`, `fade`, `size`, `prompt`) and `T.Fit(fs, text, width)` (shortens text with an ellipsis until it fits).
  - `T.Console(fs, opts)` returns an object with `Set` (slots that rotate), `Say` (queued one-off lines), `Clear`, `Paint` (call it from a ticker), and `Text`/`Width` for tests. The words and the cursor are each their own FontString, and the cursor blinks by alpha.
- `Options.lua` (464 lines): the options window every BiS addon shares. It uses the same load guard (`OPTIONS_MINOR`, currently 3: Escape closes the window; windows dodge each other, are 1.43:1, and carry a help strip). It must load after `Console.lua`. It uses the prompt if `T.Console` exists and falls back to a plain title if not. It carries its own copies of the palette fallback and `T.Fit`. Sections are split by `----` banners:
  - `T.OPTIONS`: the size constants (`W` 230, `ROW`, `HEADER`, `CTL` and others). A local `SHADE` table holds the window's own dark shades.
  - primitives: `tex`, `fs`, `border`, `flat`, `box`, exported as `T.OptionsPrimitives`.
  - the four control kinds `toggle`, `seg`, `step`, `button` (`T.OptionKinds`). Anything else must be a slash command, and an unknown kind throws an error. The stepper itself keeps values within `min`/`max`, so setters don't have to.
  - the window: `T.Options(name, w, title)` returns a frame with `Section`, `Row`, `AddRow`, `Fit`, `Paint`, `Toggle`, `Recenter`, `Say` and an `onChange` hook. The frame starts hidden.
- **THE FAMILY RULE (Arn, 8 Nov 2026: "if we ever make a new addon itll look the same and its a theme"): every BiS
  addon's BiS> page is `T.Dashboard`** (Settings.lua minor 3) - never a hand-drawn page. `T.Dashboard(body, { entries
  = { {key, title, desc, options, db, switch = {get, set}, open = {label, func}, usage} }, list = "SECTIONS", idle,
  onChange = function(entry, opt) })` answers `d` (`d:Paint()`, `d:Select(key)`); register with `build = function(body)
  d = T.Dashboard(body, model) end, refresh = function() d:Paint() end`. Sections left (lamp, ON/off, right-click
  switches), the picked one right (switch, window button beside it, words, ONE column of `T.DashControl` rows -
  shorter when many, never two columns - the command at the foot), `T.DashHelp` along the bottom. A look change is
  made HERE, once, and every addon follows. Lamps/bars are anchored, never `SetAllPoints` + `SetPoint`.
- `Settings.lua` (SETTINGS_MINOR 3, 8 Nov 2026; minor 2 the same day, minor 1 was 7 Nov, the Forever 1.0 round): ONE "BiS>" entry in the game's own options (Esc > Options > AddOns) - Blizzard's Settings.RegisterCanvasLayoutCategory/Subcategory, made by whichever BiS addon asks first. `T.SettingsPage(addon, {title, about, status(), build(body) + refresh(body) | window(), open = {label, func}, api = {name, about}})` adds "BiS> <title>" under it. Minor 2 (Arn, first live look: "dont just shrink remake them all"): a page NEVER takes the options window in. `build` draws a DASHBOARD over the whole body once, `refresh` paints it on every show; a page with only `window` shows what is on plus a big button that closes the game's options and shows the window as it always was. The DASHBOARD KIT: `T.DashPanel(parent, title)`, `T.DashHelp(parent, idle)` (`:Say`/`:Idle`), `T.DashButton` (raised: light top edge, dark bottom), `T.DashSwitch` (lamp + ON/OFF, `:Set(on)`), `T.DashControl(parent, opt, db, ctx)` - the same option tables as Options.lua (toggle/seg/step/button; a fifth kind throws; the stepper clamps), a 32 px row that POPS and reads its help into `ctx.help`, `:Paint()`, `:SetDim(off)`, `ctx.onChange(opt)`. The front page lists every page with its version and `status()`, the shared channel's on/off with what it is for, and each addon's API table. `T.OpenSettings(addon)` opens a page. No Settings panel = nil/false everywhere. Synced to every addon like the others. Minimap.lua minor 5: left = `opts.onLeft` (the main window, `leftLabel` in the tooltip; the menu when none), right = `opts.onRight` (the addon's OWN options window, a toggle - Arn 7 Nov live), its BiS> page only when it has no onRight.
- `Pad.lua` (PAD_MINOR 1, 15 Nov 2026; spec = `_bisdev/docs/gamepad-audit.md` "The shared piece"): Xbox pad nav for any
  BiS window. `T.PadOn()` (C_GamePad.IsEnabled via pcall), `T.EscapeCloses(name)` (the one road onto UISpecialFrames,
  skipped while a pad is in use), `T.PadNav(frame, {items, back, tabs = {prev, next}, alt, extra, scroll})`: D-pad =
  nearest item by GetCenter (asked only on a press), A = `:Click("LeftButton")`, B = back (default Hide), X/Y = alt/extra,
  LB/RB = tabs, LT/RT = scroll. Secure (IsProtected) and disabled widgets are never focused. Focus = the widget's own
  OnEnter/OnLeave + an accent corner bracket. A stack: only the top-most shown nav window has EnableGamePadButton(true);
  who holds never changes in a fight (`T.PAD.COMBAT_SAFE` false until probed) - it waits for PLAYER_REGEN_ENABLED,
  registered once at load. Never the sticks (Forever keeps walking; no SetPropagateGamePadInput), never a timer, no
  OnUpdate. Load order: after Console.lua, before Options.lua. Not yet in `sync.ps1`'s list - add it there to ship it.
- `Motion.lua` (MOTION_MINOR 1, 17 Dec 2026; Arn's motion ten + the UI/UX tip videos): small motions built ONCE for
  every BiS window, `T.Motion`. Host-driven: no frame, no OnUpdate - the window's own loop hands it the time (a game's
  clock, so a pause pauses them). `Mo.Roller(set)` (`:To(v, now)` rolls over `Mo.ROLL` 0.4 s, the first value and
  `:Snap` go straight there, `:At(now)`), `Mo.Pulse()` (`:Go(now)`, `:At(now)` = a scale, 1 when still), `Mo.Stack(o)`
  (short lines piling up, newest on top, older ones slide down and dim, each fades after `hold`; the same line again
  only restarts its clock; `rows[1].fs` = the newest). Every write only on a change. In `sync.ps1`'s list.
- `Scene.lua` (SCENE_MINOR 1, 21 Dec 2026; the BiS Tools redo): ONE ModelScene per screen, `T.Scene`. The camera math is
  BiS Shell's (`Survivor3D.lua` `G.Scene3D.K`: `Sc.Lens` MEASURES the lens and corrects the ask - Forever gave half of a
  SetCameraFieldOfView; `Sc.Aim` asks the pitch's way once; `Sc.Project` / `Sc.Unproject`), copied here as canon - Shell
  moves onto it after its open engine PRs land. Actors: `Sc.New(parent, o)`, per paint `Sc.Begin` / `Sc.Take(sc, key)` /
  `Sc.End` (not taken = PARKED alpha 0 and pooled, never Hide + re-dress), `Sc.Dress` only on a change, `Sc.Fit` measured
  once per display at scale 1 (nil = not drawn yet, the host asks again), `Sc.Place` / `Sc.Anim` written on a change.
  GUARD: hidden in a fight (one event frame, the two REGEN events) or while UIParent's alpha < 0.5 (post-hook), `sc.off` =
  the host's own "not now". No ticker. After Motion.lua in the TOC.
- Deck.lua MINOR 7 (21 Dec): `hero.art = "paint"` - a painted picture on an app page's top, `D.Cover` (COVER: cut to the
  slot, never stretched; `cut` = where it sits in its file, `focus`), words on a dark band at its foot, a creature on it.
- Deck.lua MINOR 8 (21 Dec, the redo's step 2: "Start in a minimized view of just the header"): FOLDED = THE HEADER. `D.Foot()`
  (names kept: `D.foot` = `BiSDeckFoot`, `D.FOOT_H`) is BiS Shell's SURVIVOR header look, `D.HEAD` sizes: black plate, 3 px
  accent edge, the top live card's app (`D.HeadCard`: not a slot, not a guess) - picture, name, words, up to 3 of its page's
  `boxes` - OPEN + x, the faint code line (clock, place, kit). Dragged = `st.headPos`; first time at the phone's top right
  (`D.HeadPlace`). Drops in (Mo.Out) by its one OnUpdate, words once a second (`D.HeadPaint`), Cost.Count in dev/deck.lua.
  ONE SHAPE (same day, Arn: "i dont like the wide view i think we can just remove it, we can resize the other tall view"):
  the phone is always tall - no tall/wide key, `D.Place()` / `D.Flip()` = the tall phone (a wide save comes back tall),
  `D.Size` stops at a square. DeckLayout's landscape code stays for the pulled-out windows (DeckWindows).
- Deck.lua MINOR 9 (21 Dec, Arn: "i liked the icons but half the time i dont even know what they do, lets just use words?",
  "no more pages of apps only 1 page", "no more hard corners lets do rounded corners"; picked A of the sketch page): THE APPS AS
  WORDS - DeckLayout (DECKLAYOUT_MINOR 2) `wordGrid`: word tiles `L.WORD_W` x `L.WORD_H` (70 x 24), 3 across on a 260 phone (up
  to `WORD_MAX` 4), EVERY app before any card; only one small card (+ MORE when there are more) is kept, then words take pages.
  `D.WordTile`: the name left, its number gold (or OFF/GET/DEV) right, `about` in the tooltip. Switch `words` off = the icons.
  The foot's "*" is the word SETTINGS (DONE on the switches page), `L.GEAR_W` 72. ROUND CORNERS: `D.Rounded(owner, layer,
  radius)` = a ground that answers like a texture (SetColorTexture / SetAlpha / Show / Hide; points always the owner's), a middle
  band + two strips + a quarter of `D.DISC` (the game's TempPortraitAlphaMask) per corner, radius capped at half the short side
  (`RR:Fit`). Used for every piece's ground and hover light, the phone, the header and its boxes/buttons, pulled-out windows and
  pins (DeckWindows / DeckPins minor 2). `D.RADIUS` = the radii. A piece's left bar stops short of the corners.
- Deck.lua MINOR 10 (21 Dec, Arn: "alphabetical order please also somehing to pin to top of the list"): `D.Icons` answers the
  apps PINNED first, then the rest, each A to Z by name (gray ones where their name puts them). Right-click a word or an icon (the
  pad's X too) = `D.TogglePin(id)`, kept in `st.top` (`D.TopList`, `D.Pinned`); a pinned name is gold, the tooltip says how. A
  CATALOGUE icon (DeckApps MINOR 4 marks them `catalog = true`) steps aside when the addon handed in its own app of the same name
  (Arn's phone showed Gamba, Memories and Nebbinator twice).
- Deck.lua MINOR 15 (22 Dec 2026, Arn: "build the tiles one in the phone"): EVERY SETTING IN THE PHONE. An addon hands its list in:
  `D.SettingsFrom(owner, fn)`, fn() -> `{ { key, name, about, own, on, set, rows, hero }, ... }`. The foot's SETTINGS opens page
  "settings" (word tiles, `tiles` of a page; green dot = on, the word OFF; click = "set:<owner>:<key>", right-click = on / off; the
  search line looks through every tool's rows, `D.FindSettings`); the first tile is the phone's own "switches". Nobody handed a list
  in = SETTINGS is the switches, as before. These pages are pseudo-defs (`D.SetPage`), never in `D.defs`. `D.OpenSettings(key,
  visit)`: visit = the phone itself is off, so DONE / home / Escape close it all and the save never says open. New on any row:
  `sw` = true / false (a pill, `D.Pill`), `seg = { values, at, pick }` (every choice in sight, DeckLayout 6 `L.SEG`), `flush`
  (words from the left edge), `over(bool)` (told when the mouse is on it or its keys).
- `DeckLook.lua` (DECKLOOK_MINOR 1, 23 Dec 2026; BiS> OS step 1): THE LOOKS. A look = four small tables: `hex` (dark; `light` = by day), `shape.r`
  (corners per kind of piece), `shape.faces` (grounds per kind), `shape.slots` (where the parts stand; DeckLayout minor 8 takes them). Pages say
  WHAT, the look says how: no "is this Glass?" anywhere else. Dark / Night drive / Light / High contrast have no shape and draw as before;
  Glass, Cards, Quiet (purple) are the new ones, each light, dark or by the PC's clock (`K.DAY` 7 to 19), each with a High contrast layer.
  Deck minor 18: `D.SetTheme(key)`, `D.SetLook("mode" / "clear", v)` (a fight holds a change), `D.LookCheck()` (day became night), `D.Shape()`,
  `D.Rad(kind)`, `D.RowGroup` (plain rows stand in one box in a look with `group`), `D.worn` (counts looks: every word asks for its colour again),
  the BODY (black edge, rim, side key, camera - outside the frame's own box, so the screen keeps its size), the Look page (`set:look`).
  Colours on the phone come from `D.Kit.rgb`, never `T.rgb`. Never write into `T.hex`.
- `dev/picture.lua`: the phone drawn by its real code into an HTML page (`lua dev/picture.lua out.html`), every look: look before you ship a look. `... out.html chat` = a conversation, its list and the message card.
- Deck.lua MINOR 19 / DeckLayout 9 / DeckLook 2 (23 Dec 2026): A CONVERSATION. A row's `bubble` = "blue" | "green" (yours) | "them" | "note" | "time" (`mine = true` = a note under yours); the bubble is a box as wide as its words (`D.BUBBLE` of the
  page at most), its colours `K.CHAT`. A page's `find` with `low = true` is a line to WRITE on at the foot, `max` = its letters, the keys go over it on two lines. `page.last = fn -> key` opens at the end and stays there when a line comes in.
- Deck.lua MINOR 20 / DeckLayout 10 / DeckWindows 3 (23 Dec 2026, Arn: "need multi app support pop this window out so i can use other apps"): the OUT key says POP OUT; an app that is out is ONE app -
  `D.Open(id)` brings its window forward with a blink (`D.WinFront`; a tab put in `def.tab` first goes along) and the phone keeps its page. `D.Showing(id)` = in front of your eyes, on the phone or as a window.
  An app that changed calls `D.Dirty(true)` WITHOUT asking whether the phone is open: its window or card may be out while the phone is shut.
- Deck.lua MINOR 21 / DeckWindows 4 (23 Dec 2026, Arn: "let me click the move on to next if i am in combat"): `page.fight = fn -> true` = this page does not fade in a fight, and its `big` / `keys` with `fight = true`
  can be pressed (`D.Stays`, `D.FightAlpha`); everything else on it lets the mouse through. Only for what is used WHILE fighting (Nav on a trip). Plain keys only, never a secure one. `page.two = true` (DeckLayout 11) = keys that do not fit beside each other take a second line (else the last ones are left out). DeckLayout 12: words over a list that does not all fit stand close (`L.TIGHT`), so a row is not lost to air. What a page remembers between two paints belongs in `SURF` (Deck.lua), one set per surface: a value kept in D alone is wiped by the next window's paint (roll, fly, lastAt were).
- Deck.lua MINOR 22 (23 Dec 2026): a row's `dot` = a colour on its picture's corner (how somebody is; needs a `pic`), `page.kickInk = fn` = the kicker's colour.
- Deck.lua MINOR 24 (23 Dec 2026, Arn: "i cant shift click to link stuff in messages app"): `D.TakeLink(link)`, heard AFTER the game's `ChatFrameUtil.InsertLink` and the old `ChatEdit_InsertLink` (`D.LinkDoor`, hooked once, never replaced): the phone's EditBox with the cursor takes it - whole on a line to write on (`find.low`), its name on a search line. The game answers "false" for boxes that are not its own, so a stack opens the split window in the same click: shut on the next frame (`D.SPLIT`), the cursor back.
- Deck.lua MINOR 25 (23 Dec 2026, Arn: "yeah need tool tip"): a bubble's `link` ("item:18332:...") = the game's own tooltip under the mouse, your worn one beside it, `tip` as its last line; a link the game refuses = `tip` alone.
- `DeckFace.lua` (DECKFACE_MINOR 1, 23 Dec 2026; Deck MINOR 23, DeckLayout 13): A REAL HEAD ON A ROW. A two-line row's `face = { key = who, unit = , display = }`: a PlayerModel standing up out of its row (`D.FACE` = every size, the only place to tune it), `pic` stands there until it has drawn and in a fight; a `face` with only a key = the picture in the same room, so the names stay in line. `page.face = fn` = the same left of the title, the kicker under it. One model a PERSON (`f.faces`, at most `D.FACE.most`), so a list that moves dresses nobody again; still, only the one under the mouse turns (its own OnUpdate, `D.FACE.turn` s). `D.FaceDrawn(key)`. A model is over every texture: what must lie on it stands on a frame of its own (`w.howOn`).
- DeckRing MINOR 4: `row = { { word, fn, main }, ... }` up to four answers in place of ACCEPT / DECLINE (fn -> words to show, nil = away), `rings = 0` no notes, `renew = true` the same id again brings its new words.
- DeckRing MINOR 5 / Deck.lua MINOR 26 (23 Dec 2026, Arn: "build it out of the black pill", "phone call that black pill becomes"): THE ISLAND. Everything that comes in grows out of the phone's black pill
  (`D.pillAt`, written by PAINT.pill) and shrinks back into it; folded = under the header, shut = the top of the screen (dragged: `store().spot`). One frame `BiSDeckRing`, own colours `HEX` (black in every look), its body faded in as
  it grows. Shapes: a CALL (no `row`: face, name, round red and green buttons), a MESSAGE (`row`), a small card (`small = true`, 8 s, holds while the mouse is on it), the LIST (`D.List(on)`, nil = the other way). The silences show only under the mouse. `D.Light()` =
  the red light and the count on the pill, breathing by the client's own animation. `app = "<def id>"` (Arn: "if in the jobs app come in regular in the app"): while that page is in front of you nothing grows, the page
  draws it itself: `D.RingIn(kind)` -> ring, seconds, answer; `D.RingAnswer(yes)`.
- `DeckNotify.lua` (DECKNOTIFY_MINOR 1, 23 Dec 2026): WHAT WAITS, AND WHEN YOU HEAR OF IT. `D.Kind`, `D.Notify`, `D.NotifyDone`, `D.NotifyLevel` / `D.SetNotifyLevel`, `D.NotifyRows` (Settings > Notifications); the quiet rules are in its header
  and all its numbers in `D.NOTE`. A card never shows in a fight, a raid, a battleground, dead, away, typing; what was held comes as one card. Never hand in whisper words (EARLIER is on disk, `D.Mine().past`).
- DeckRing MINOR 6 / DeckNotify MINOR 2 / Deck.lua MINOR 27 (23 Dec 2026, Arn: "a job is not a answer decline thing, more of a accept ignore"): `call = true` = a PERSON on the line (round red and green telephones beside the
  name); anything else to take or leave = two words under it, IGNORE and a wide green ACCEPT (`no.word` / `yes.word`). THE PILL (Arn: "that is also how i minimized the phone"): red light = it pulls the list down, no light =
  it folds the phone; right-click on the light or the open list folds too; the clock always pulls down.
- Deck.lua MINOR 28 / DeckRing 7 / DeckNav 5 / DeckWindows 5 (23 Dec 2026): a row's `gone = fn` = right-click puts it away (its tooltip says so; Arn: "right click these to dismiss"), a line of the list too; WHERE YOU WERE: the page and its tab, per character, written at PLAYER_LOGOUT (`D.Leave`), taken up at login (`D.Return`, `D.BACK` s for an addon that hands its app in late); an app's picture rolls up after `D.ROLL_AFTER` 0.25 s (`D.RollDue`, asked every frame while it waits); the arrow's person stands in a square frame, a step back (the client fits a model to the frame's DIAGONAL).
- DeckNotify MINOR 3 (23 Dec 2026): PUT AWAY STAYS AWAY. The x / right-click = `D.NotifyDone(id, "away")`: a caller that hands the same note in at every look gets "away" back until its title, line or a new key of `look = {}` says something new, or it was over in between, or a day went by. What is in NOW is never in EARLIER too.
- `DeckScroll.lua` (DECKSCROLL_MINOR 2, 23 Dec 2026; Deck 30, DeckLayout 16; Arn: "ios style scrolling with that bounce"): A LIST OF ROWS GLIDES. Rows, their keys, boxes and heads stand on a sheet (`f.list.body`) in a window that cuts (`f.list`, SetClipsChildren); a notch pushes the sheet (`D.GLIDE` = every number), past an end it gives and comes back. `D.skip` is still "rows over the top" but may be 2.4; an app's `D.skip = 0` is the top. The layout by the pixel: `v.smooth` -> `v.list` (tops, high, px, max, first, last), a row's box has `glides` and `cut`. LEAN: one SetPoint a frame; a row that comes in is drawn ALONE on the pieces of one that left (`l.come` / `l.leave` / `l.boxes`, made by D.Paint; painting the whole phone for it was 900 calls in one frame = the stutter), one full paint at rest. A spring whose speed never jumps (`D.GLIDE.run` / `back`); the sheet on whole pixels of the screen; a head fades over an edge (`fade`), never blinks out; `D.InSight(w)` = a press on a row that slid under the edge is not for it. `f.pieces` is NOT in row order any more: sort by y. Secure buttons are away while it moves and cover only what is in sight. Rows, steps and switches (one column). Not yet: settings tiles, the pulled-down list. A test turns the wheel with `wheel(f, n)`.
  DECKSCROLL_MINOR 3 (24 Dec 2026; Deck 32, DeckWindows 7; Arn: "a little polish before bed like catching the scrolling smoothness"): AN EVEN SPEED. Measured with a hand's uneven notches on the real code: the push follows the hand (`even` / gap, eased; was 4x or 1x with the border at 0.12 s = 2000 px a second against 400), the spring is softer while the wheel turns (`soft`, `blend`), the full paint waits until the list stood `rest` 0.2 s (it was 22,000 calls after every single notch), no second paint in that frame, a window's beat waits too.
- `DeckWall.lua` (DECKWALL_MINOR 1, 23 Dec 2026; Deck 31, DeckLook 3; Arn: "the lock screen looks so good that when I open the phone it feels a little underwhelming"): THE WALLPAPER. `D.Wall{...}` (its header has the shape; the kit ships none), `D.WallNow` / `D.SetWall` / `D.WallNext`, `got` = earned.
  The look "Wallpaper" (key `wall`): its colours worked out from the wallpaper's three (`K.WallHex`, every word pushed to 4.5:1), its grounds panes of white (`shape.pane`, through `ground()` in Deck.lua, never `rgb()`), the soft dark picture behind them (`D.Glass`; the client cannot blur). THE LOCKED PHONE: `D.Lock` / `D.Unlock` / `D.Locked`, two quick
  clicks on the home bar (`D.LockTap`; Arn, 24 Dec: "2 clicks to lock phone"; one click too many within `D.LOCK.tap` does nothing: `D.LockOpen`), right-click = the next one; `D.page` stays the app you left. While locked D.Paint draws only the pill and the bar (`D.LockBoxes`) over `f.lock`. One look 30 times a second only while locked and in sight; `D.lockRun` = the way in or out, `D.LockRest` = all of it at once. `D.LOCK` = every number.
  DECKWALL_MINOR 2 (24 Dec 2026): a layer's `part = n` + the wall's `has(n)` = a painting that grows (a part not yours = a dark shape; asked with WallNow's 5 s, never at a paint); `hint` = a secret one (no name in the list); the list shows yours first.
  DECKWALL_MINOR 3 (24 Dec 2026): `badge` = a texture at the foot of the locked phone, the wallpaper's name under it in its bright colour (`D.LOCK.badge` = where; what waits stands lower then).
- `DeckLive.lua` (DECKLIVE_MINOR 1, 24 Dec 2026; DeckRing 8 `D.RingKit`): WHAT GOES ON, IN THE BLACK PILL: `D.Live{ id, order, app, look, open, tip, dead }`, `D.LiveDone(id, last)`, `D.LiveNow()`; the header has the shape, `D.LIVE` every number. Nothing runs while `D.lives` is empty.
- 24 Dec 2026: DeckWall 5 `D.AwayLook` = going AFK locks an open phone (switch `away`); DeckNotify 4 / DeckRing 8: CLEAR ALL in the pulled-down list (`D.NotifyClear` = what waits is put away too).
- `DeckFace.lua` MINOR 3 (24 Dec 2026, Arn: "lets make the contact picuter smaller in that circle"): A SMALL HEAD IN A ROUND FRAME. This replaces "standing up out of its row" above. The client cannot cut a model round: it is a square `D.FACE.hole` wide, `D.FaceRound` lays a rim (`D.FACE.rim`, a file the addon hands in) over its corners. No extra room between rows.
- Deck 35 / DeckLayout 17 (24 Dec 2026): `hero.gone = true` = a painted picture whose words only say the title again: rolled up = gone (not the band), the page has the room (Arn: "phone room is precious").
- `dev/picture.lua out.html walls ../BiSTools/Tools/WallData.lua` = every wallpaper locked, opening, home, an app (needs `walls/<file>.png` beside out.html).
- `dev/picture.lua out.html isle` = the pill in every shape and look.
- `DeckNav.lua` (DECKNAV_MINOR 4, 23 Dec 2026): THE BIG ARROW, a hero with `art = "nav"` (BiS Tools' Nav app; Arn picked phone 2): an arrow that turns (`turn` = fn -> radians, + = left, nil = faint), a number, a name, and the thing itself turning under them (`look = { file = model file | npc = creature id, icon = its picture until the model has drawn }`; Arn: "the little map under is kinda meh ... a 3d model thats rotating"; `D.NavFit` = any shape fills its room; Scene minor 2: `Sc.Box`, `o.fight` = a scene that stays in a fight). Its own frame turns it, only while shown (`D.NAV_FPS` 20). `hero.share` = its part of the page (DeckLayout 7).
- `DeckRing.lua` (DECKRING_MINOR 1, 23 Dec 2026): THE PHONE RINGS (Arn: "like someone getting a doordash pick up"). `D.Ring{ id, kind, head, title, need, note, secs, yes, no, gone }` = a card with a draining bar, ACCEPT / DECLINE and SILENCE 5 MIN / 1 HOUR / OFF; one at a time, the rest wait; never in a fight. `D.RingQuiet(kind, minutes / true / nil)`, `D.RingDrop(id)` (the job is gone), `D.RingClear(kind)` (the tool goes off). ACCEPT runs the caller's fn in your click; nothing answers by itself.
- `DeckAct.lua` (DECKACT_MINOR 2: the sweep and the count are ALWAYS small, 22 Dec - a row whose right end is a key of its own (SKIP) is swept over its picture and counts on a small chip beside the key, a button wider than D.ACT_WIDE on a small chip at its right end; a spell aimed at a bag slot is its own press, so one Disenchant does not count on every row. 21 Dec 2026; Arn on Consumes: the GCD, the oil's cast bar, eating's 10 s): WHAT A PRESS IS
  DOING, on every secure item / spell piece of the deck with no app code - the item's (spell's) cooldown as the client's own
  Cooldown sweep over the chip (`D.ActCool`, set only on a change), a cast that starts right after a press as a fill + seconds,
  `eat = <s>` on a button = "EAT 7" counting to the buff (getting up = STOP, judged only on an eating aura once seen), DONE/STOP
  for `D.ACT_SHOW` s. Item id from `watch`, `item` or the macro's "item:<id>" (`D.ActKey`). LEAN: DeckOverlay's PostClick calls
  `D.ActArm` (armed `D.ACT_ARM` s); UNIT_SPELLCAST_* / UNIT_AURA registered for "player" ONLY while armed or running; one
  OnUpdate only while a bar or a word shows (`D.ACT_FPS`); a pull = `D.ActStop`. `D.ActPaint(f)` is called by
  `D.OverlayPaint` (DeckOverlay minor 4) on every surface. After DeckOverlay.lua in the TOC.
- `README-Console.md`: the console's rules, API, the five steps to add it to a window, and the traps in headless testing. It ends with a pasted copy of `Console.lua`'s source, which has to be refreshed whenever `Console.lua` changes.
- `dev/tests.lua` (134 lines): the only suite. There is no options, theme, stress, harness or release file. It does not read the TOC: it `loadfile`s a hard-coded list. First it loads `Console.lua` alone to test the fallback, then `BiSTheme.lua` followed by `Console.lua`. It covers the palette, `Fit`, the load guard, slot rotation, `Say`, fades and cursor blink. It never loads or tests `Options.lua`. It must run from the addon folder, with a mock clock and mock FontStrings.
- There is no `dev/release.ps1` and no CurseForge project id anywhere in this folder.
- `.github/workflows/check.yml`: calls the shared CI workflow in `blankfer/bisdev` with `addon: BiSTheme`.
- `.gitattributes` forces LF line endings, except `*.ps1` which get CRLF. `.gitignore` excludes `*.zip` and `release/`.
