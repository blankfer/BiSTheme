import subprocess
s=open('dev/deck.lua',encoding='utf-8').read(); i=s.index('  -- how it stands\n  ok(l and l.n == 30')
sim='''
  for i = 31, 60 do rows[i] = { text = "Row " .. i, sub = "under " .. i, act = { word = "GO", fn = function() end } } end
  local Cost = dofile("../_bisdev/dev/cost.lua")
  local fps = 90
  local function calls(fn) local n = 0 debug.sethook(function() n = n + 1 end, "c") fn() debug.sethook() return n end
  local function where() return D.list.px + c.off end
  local function run(name, gaps, n, theme)
    if theme then D.SetTheme(theme) end
    D.glide = nil D.skip = 0 D.Paint() rest() D.skip = 0 D.Paint()
    local due, k, tt, v, costs, p0 = 0, 0, 0, {}, {}, where()
    while tt < 6 do
      if k < n and tt >= due then notch(-1) k = k + 1 due = due + gaps[(k - 1) % #gaps + 1] end
      costs[#costs + 1] = calls(function() frame(1 / fps) end) tt = tt + 1 / fps
      local p = where() v[#v + 1] = { tt, (p - p0) * fps } p0 = p
      if k >= n and not D.glide then break end
    end
    local a, z, sum, m, jerk = 0.35, due - 0.15, 0, 0, 0
    for i, x in ipairs(v) do if x[1] > a and x[1] < z then sum = sum + x[2] m = m + 1 end end
    local mean, sd, lo, hi = sum / m, 0, 1e9, 0
    for i, x in ipairs(v) do if x[1] > a and x[1] < z then sd = sd + (x[2] - mean) ^ 2 lo = math.min(lo, x[2]) hi = math.max(hi, x[2]) end end
    local when = "" for i, x in ipairs(costs) do if x > 1500 then when = when .. (" %.2f:%d"):format(i / fps, x) end end
    table.sort(costs)
    print(("SIM %-26s mean %5.0f px/s  slowest %5.0f  fastest %5.0f  ripple %3.0f%%  tail %.2f s  far %5.0f | calls: middle %d, 95%% %d, most %d | %s"):format(name, mean, lo, hi, 100 * math.sqrt(sd / m) / mean, tt - due, where(), costs[math.ceil(#costs / 2)], costs[math.ceil(#costs * 0.95)], costs[#costs], when))
  end
  run("steady 0.10 s", { 0.10 }, 14) run("steady 0.14 s", { 0.14 }, 14) run("steady 0.20 s", { 0.2 }, 14)
  run("a hand, 0.10 to 0.15", { 0.10, 0.13, 0.11, 0.15, 0.115, 0.125 }, 14) run("fast 0.05", { 0.05, 0.04, 0.06 }, 14)
  run("one notch at a time 0.4", { 0.4 }, 5)
  run("wallpaper look, a hand", { 0.10, 0.13, 0.11, 0.15, 0.115, 0.125 }, 14, "wall")
  os.exit(0)
'''
open('dev/_sim.lua','w',encoding='utf-8',newline='').write(s[:i]+sim+'end\n')
r=subprocess.run(['lua.exe','dev/_sim.lua'],capture_output=True,text=True,errors='replace',timeout=60)
print('\n'.join(l for l in (r.stdout+r.stderr).split('\n') if 'SIM' in l or 'lua:' in l))
import os; os.remove('dev/_sim.lua')
