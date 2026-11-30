-- WritPath: what happened on a run (1.21.0), for finding out why a route changed or led somewhere odd.
--
-- Kept with the run while you ride it, for the last KEEP runs, and only in /writs export: text you choose to copy. It's
-- never passed on in game. No character names, gold, items, chat or other players: your setup, the route, where you
-- rode. Every record is a short line of text, starting with its kind and the run's start (Share.lua checks each one):
--   G,start,version,SPF version,faction,class,level,mount yd/s x10,follow roads,road detour,safe,hearth,RestedXP,state
--        state: f = finished, u = still under way when exported (made at export)
--   F,start,t,source,ids          flight paths known (w: seen by WritPath, r: RestedXP's word) or added on the way (n)
--   R,start,t,reason,map,x,y,old quest,new quest,seconds saved,switched,flights known,writs left   a re-plan
--   K,start,t,end,step,kind,how,map,x,y,quest      a guide step: when it was the current one, and how it ended
--   A,start,t,step before,step,map,x,y,bearing before,after,led before,led after   the arrow swung round as you moved
--        led: j = Shortest Path Forever's journey, w = its ground path, r = a traced road, s = straight
--   B,start,t,map,x y,x y,...     where you were, every 10 seconds while moving on the ground
--   L,start,combat,dead,ship,flying   seconds
-- t is seconds since the run started.

local KEEP = 5                                 -- runs whose trace is kept
local MAX = { R = 60, K = 200, A = 40, F = 60, B = 120 }   -- records of a kind per run (the oldest B go first)
local EVERY, POINTS = 10, 14                   -- seconds between points of the trail; points in one record
local SWING, MOVED, FAR = 120, 5, 30           -- degrees the arrow turns, yards you moved, yards to what it points at
local DOCK = 100                               -- yards from the dock that count as waiting for the ship

local S = {}      -- this session's state: { run, route, n, since, mark, bx, ... }
WritPath_TraceState = S   -- for tests

local function Run()   -- the run under way (nil for one started by an older WritPath)
  local run = WritPathNav and WritPathNav.run
  return run and run.trace and run or nil
end
local function Tr(run)
  run.trace = type(run.trace) == "table" and run.trace or {}
  return run.trace
end
local function T(run) return math.max(0, time() - (run.start or time())) end
local function Put(run, k, rec)
  local tr = Tr(run)
  tr[k] = tr[k] or {}
  if #tr[k] >= MAX[k] then
    if k ~= "B" then return end
    table.remove(tr[k], 1)
  end
  table.insert(tr[k], rec)
end
local function Spot()   -- "map,x,y", or "-,-,-" where the game shows no position
  local W = WritPath_Travel
  local ok, p = pcall(function() return W.PlayerPoint() end)
  if not (ok and p and p.map and p.x and p.y) then return "-,-,-", nil end
  if p.x < 0 or p.x > 100 or p.y < 0 or p.y > 100 then return "-,-,-", nil end
  return ("%d,%.1f,%.1f"):format(p.map, p.x, p.y), p
end
local function Word(s) s = tostring(s or ""):gsub("[^%w%. %-]", " "); return s == "" and "-" or s:sub(1, 24) end
local function Flying() return WritPath_Open(UnitOnTaxi, "player") and true or false end

local function AddOnVersion(name)
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  local ok, v = pcall(function() return get(name, "Version") end)
  return ok and v or nil
end
local function Setup(run)
  local W, db = WritPath_Travel, ShortestPathForeverDB or {}
  local _, class = UnitClass("player")
  local speed = W and W.MountSpeed and W.MountSpeed()
  local follow = db.followRoads
  return ("G,%d,%s,%s,%s,%s,%d,%d,%s,%d,%d,%d,%d"):format(run.start, Word(WritPath_VERSION), Word(AddOnVersion("ShortestPathForever")),
    (WritPath_Open(UnitFactionGroup, "player") == "Horde") and "H" or "A", Word(WritPath_Text(class)), WritPath_Open(UnitLevel, "player") or 0,
    math.floor((speed or 0) * 10 + 0.5), follow == nil and "-" or follow and "1" or "0", math.floor(tonumber(db.roadDetour) or 50),
    W and W.SafeOn and W.SafeOn() and 1 or 0, (WritPathChar and WritPathChar.noHearth) and 0 or 1, RXPCData and 1 or 0)
end

local function PutIds(run, src, ids)
  table.sort(ids)
  for i = 1, #ids, 25 do
    Put(run, "F", ("F,%d,%d,%s,%s"):format(run.start, T(run), src, table.concat(ids, " ", i, math.min(#ids, i + 24))))
  end
end
local function Flights(run, first)
  local W = WritPath_Travel
  local ok, C = pcall(function() return W.CharFlightPaths() end)
  if not ok or type(C) ~= "table" then return end
  local own, rxp, new, n = {}, {}, {}, 0
  -- the ones already written down, read back from the records (so a /reload doesn't write them again)
  if not S.fp then
    S.fp = {}
    for _, r in ipairs(not first and Tr(run).F or {}) do
      for id in (r:match("^F,%d+,%d+,%a,(.*)$") or ""):gmatch("%d+") do S.fp[tonumber(id)] = true end
    end
  end
  for id, v in pairs(C) do
    n = n + 1
    if type(id) == "number" and not S.fp[id] then
      S.fp[id] = true
      local l = not first and new or (type(v) == "table" and v.src == "restedxp") and rxp or own
      l[#l + 1] = id
    end
  end
  if #own > 0 then PutIds(run, "w", own) end
  if #rxp > 0 then PutIds(run, "r", rxp) end
  if #new > 0 then PutIds(run, "n", new) end
  S.fpN = n
end

---------------------------------------------------------------- steps
local function Kind(s)
  local d = s and s.done or {}
  if d.ready then return "buy" elseif d.quests then return "turnin" elseif d.taxiMap then return "learn" elseif d.taxi then return "fly"
  elseif d.sail then return "ship" elseif d.via then return "via" elseif s and s.teleport then return "teleport" elseif s and s.way then return "road" end
  return "travel"
end
local function Same(a, b)
  if not (a and b) or Kind(a) ~= Kind(b) then return false end
  if a.writ ~= b.writ then return false end
  if not (a.at and b.at) then return a.at == b.at end
  return a.at[1] == b.at[1] and math.abs(a.at[2] - b.at[2]) < 0.1 and math.abs(a.at[3] - b.at[3]) < 0.1
end
local function EndStep(run, s, n, how, since)
  local at = s.at
  local q = s.done and s.done.quests and s.done.quests[1]
  Put(run, "K", ("K,%d,%d,%d,%d,%s,%s,%s,%d"):format(run.start, since, T(run), n, Kind(s), how,
    at and at[2] and at[2] >= 0 and at[2] <= 100 and at[3] >= 0 and at[3] <= 100 and ("%d,%.1f,%.1f"):format(at[1], at[2], at[3]) or "-,-,-",
    Kind(s) == "turnin" and q or 0))
end
-- a step ticked off by hand, or passed because you were already further on (said before the step changes)
function WritPath_TraceMark(i, how) if Run() then S.mark = S.mark or {}; S.mark[i] = how end end
-- the guide's current step changed (or the route did): every step from the last one to it has ended
function WritPath_TraceStep(n)
  local run = Run()
  if not run then S.run = nil; return end
  local route = WritPath_CurrentRoute and WritPath_CurrentRoute()
  if S.run == run and S.route and S.n then
    if S.route ~= route then
      if Same(S.route[S.n], route and route[n]) then S.route, S.n, S.mark = route, n, nil; return end   -- rebuilt, the same step
      if S.route[S.n] then EndStep(run, S.route[S.n], S.n, "replan", S.since) end
    elseif n > S.n then
      for i = S.n, n - 1 do
        if route[i] then EndStep(run, route[i], i, S.mark and S.mark[i] or "done", i == S.n and S.since or T(run)) end
      end
    elseif n < S.n then
      if route[S.n] then EndStep(run, route[S.n], S.n, "back", S.since) end
    else return end
  end
  S.run, S.route, S.n, S.since, S.mark = run, route, n, T(run), nil
end

---------------------------------------------------------------- re-plans
-- called by Planner.lua: why, the quest that was next and the one that is now, seconds saved, whether the order changed
function WritPath_TraceReplan(why, oldq, newq, saved, switched, left)
  local run = Run()
  if not run then return end
  Flights(run, false)
  Put(run, "R", ("R,%d,%d,%s,%s,%d,%d,%d,%d,%d,%d"):format(run.start, T(run), Word(why), (Spot()), oldq or 0, newq or 0,
    math.max(-99999, math.min(99999, math.floor((saved or 0) + 0.5))), switched and 1 or 0, S.fpN or 0, left or 0))
end

---------------------------------------------------------------- the trail, the arrow, lost time
local function FlushTrail(run)
  if S.pts and #S.pts > 0 then Put(run, "B", ("B,%d,%d,%d,%s"):format(run.start, S.ptsT, S.ptsMap, table.concat(S.pts, ","))) end
  S.pts = nil
end
local function Trail(run, p, flying)
  if not p or flying then FlushTrail(run); S.last = nil; return end
  if S.last and S.last.map == p.map and math.abs(S.last.x - p.x) < 0.1 and math.abs(S.last.y - p.y) < 0.1 then
    FlushTrail(run); return   -- standing still: the next point starts a new record, with its own time
  end
  S.last = { map = p.map, x = p.x, y = p.y }
  if S.pts and (S.ptsMap ~= p.map or #S.pts >= POINTS) then FlushTrail(run) end
  if not S.pts then S.pts, S.ptsT, S.ptsMap = {}, T(run), p.map end
  S.pts[#S.pts + 1] = ("%.1f %.1f"):format(p.x, p.y)
end
local function Arrow(run, p)
  local a = WritPathArrow
  local now = GetTime()
  if not (a and p and p.wx and a.aimAt and now - a.aimAt < 1 and a.aim and (a.aimDist or 0) > FAR) then S.aim = nil; return end
  local was = S.aim
  if was and was.inst == p.inst and now - was.t <= 3 and (p.wx - was.x) ^ 2 + (p.wy - was.y) ^ 2 >= MOVED ^ 2 then
    local d = math.abs((a.aim - was.aim + math.pi) % (2 * math.pi) - math.pi) * 180 / math.pi
    if d >= SWING and now - (S.swung or -99) >= 5 then
      S.swung = now
      local function Deg(r) return math.floor(r * 180 / math.pi + 0.5) % 360 end
      Put(run, "A", ("A,%d,%d,%d,%d,%s,%d,%d,%s,%s"):format(run.start, T(run), was.n, WritPathNav.step or 1, (Spot()), Deg(was.aim), Deg(a.aim), was.led, a.led or "s"))
    end
  end
  S.aim = { aim = a.aim, led = a.led or "s", n = WritPathNav.step or 1, t = now, x = p.wx, y = p.wy, inst = p.inst }
end
local function Lost(run, p, flying, dt)
  local tr = Tr(run)
  local L = tr.L or { c = 0, d = 0, s = 0, f = 0 }; tr.L = L
  if WritPath_Open(UnitIsDeadOrGhost, "player") then L.d = L.d + dt
  elseif flying then L.f = L.f + dt
  elseif WritPath_Open(InCombatLockdown) then L.c = L.c + dt
  else
    local route = WritPath_CurrentRoute and WritPath_CurrentRoute()
    local s = route and route[WritPathNav.step or 1]
    if s and s.done and s.done.sail and s.at and p and p.wx then
      local ok, q = pcall(WritPath_Travel.Point, s.at[1], s.at[2], s.at[3])
      if ok and q and q.wx and q.inst == p.inst and (q.wx - p.wx) ^ 2 + (q.wy - p.wy) ^ 2 <= DOCK ^ 2 then L.s = L.s + dt end
    end
  end
end

-- a run begins (Planner.lua's StartRun, after its route is set)
function WritPath_TraceStart(run)
  S.run, S.route, S.n, S.since, S.mark, S.fp, S.pts, S.last, S.aim, S.swung = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
  run.trace = {}
  run.trace.G = Setup(run)
  Flights(run, true)
  WritPath_TraceStep(WritPathNav.step or 1)
end
-- a run is over (Planner.lua's CloseRun, the run already taken off WritPathNav.run)
function WritPath_TraceEnd(run, reason)
  if not run then return end
  if S.run == run then
    if S.route and S.route[S.n or 0] then EndStep(run, S.route[S.n], S.n, reason and "ended" or "done", S.since) end
    FlushTrail(run)
    S.run, S.route, S.n, S.fp, S.last, S.aim = nil, nil, nil, nil, nil, nil
  end
  local runs = WritPathNav and WritPathNav.runs or {}
  for i = 1, #runs - KEEP do runs[i].trace = nil end   -- the older ones keep their times only
end

local acc, since = 0, EVERY
local function Tick(dt)
  local run = Run()
  if not run then return end
  local flying = Flying()
  local _, p = Spot()
  Lost(run, p, flying, dt)
  if flying then S.aim = nil else Arrow(run, p) end
  since = since + dt
  if since >= EVERY then since = 0; Trail(run, p, flying) end
end
WritPath_TraceTick = Tick   -- for tests
local f = CreateFrame("Frame")
f:SetScript("OnUpdate", WritPath_Timed("run trace", function(_, e)
  acc = acc + e
  if acc < 1 then return end
  local dt = acc; acc = 0
  Tick(dt)
end))
f:RegisterEvent("PLAYER_LOGOUT")
f:SetScript("OnEvent", function() local run = Run(); if run then FlushTrail(run) end end)

---------------------------------------------------------------- for the export
-- a run's records, oldest kind first (open: still under way)
function WritPath_TraceRecords(run, open)
  local tr = run and run.trace
  if type(tr) ~= "table" then return {} end
  if open and S.run == run then FlushTrail(run) end
  local out = {}
  if tr.G then out[1] = tr.G .. "," .. (open and "u" or "f") end
  for _, k in ipairs({ "F", "R", "K", "A", "B" }) do for _, r in ipairs(tr[k] or {}) do out[#out + 1] = r end end
  local L = tr.L
  if L then out[#out + 1] = ("L,%d,%d,%d,%d,%d"):format(run.start, math.floor(L.c + 0.5), math.floor(L.d + 0.5), math.floor(L.s + 0.5), math.floor(L.f + 0.5)) end
  -- the step you're on now
  if open and S.run == run and S.route and S.route[S.n or 0] then
    local s, at = S.route[S.n], S.route[S.n].at
    out[#out + 1] = ("K,%d,%d,%d,%d,%s,open,%s,%d"):format(run.start, S.since, T(run), S.n, Kind(s),
      at and at[2] >= 0 and at[2] <= 100 and at[3] >= 0 and at[3] <= 100 and ("%d,%.1f,%.1f"):format(at[1], at[2], at[3]) or "-,-,-",
      Kind(s) == "turnin" and s.done.quests[1] or 0)
  end
  return out
end
