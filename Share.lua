-- WritPath: sharing what's learned while travelling with the WritPath author's collector, by way of other players.
--
-- What's shared: road crossings, winding paths, boat and zeppelin trips, flight times, writ customers' spots from
-- hand-ins and from the map pins of opened writs, the road steps of writ routes (50-yard hexes) and trouble spots
-- on them. Nothing else: no gold, no items, no character names. Each player's records travel under a random id
-- (made once, kept in the saved data).
--
-- The web: every copy asks the WritPath players it can reach (guild, party/raid, instance chat, online friends)
-- every half hour, keeps what they send (checked, capped, expiring) and passes it on when asked, so the author's
-- collector hears from friends of friends of friends, not only the players it can reach itself.
--   "R"   the collector asks: answered in full (up to 100 messages); confirmed records aren't sent to it again
--   "RR"  another player asks: answered smaller and less often (see the limits below)
--   "X:<id>:rec;rec" the records of one contributor; "E:<count>" ends an answer; "A:<n>" confirms it
-- /writs share turns all of this off (and back on).

local PREFIX = "WritPathData"
local MAXLEN = 240               -- one message carries several records, under the 255-character limit

local function Round(v) return math.floor((v or 0) * 10 + 0.5) / 10 end
local function Clean(s) return (tostring(s or ""):gsub("[|,;:\r\n]", " ")) end   -- characters that would break a record

-- every record this player learned themselves, as short text ("C,1448,1440,54.8,92.9")
local function Records()
  local L, out = WritPathLearned or {}, {}
  for _, c in ipairs(L.crossings or {}) do
    if not c.src then out[#out + 1] = ("C,%d,%d,%s,%s,%d"):format(c.from, c.to, Round(c.x), Round(c.y), c.n or 1) end
  end
  for _, p in ipairs(L.paths or {}) do
    local via = {}
    for _, v in ipairs(p.via or {}) do via[#via + 1] = Round(v[1]) .. " " .. Round(v[2]) end
    out[#out + 1] = ("P,%d,%d,%s,%s,%d,%s"):format(p.from, p.to, Round(p.x), Round(p.y), p.n or 1, table.concat(via, " / "))
  end
  -- boat trips and flight times aren't shared any more (2026-11-21): Polestar's timetables and the recorded
  -- flight times WritPath ships are exact, and a portal or summon taken for a ship did harm
  for id, v in pairs(L) do   -- customer spots from hand-ins (writ pins are keyed by item id)
    if type(id) == "number" and type(v) == "table" and v.src == "turnin" and v.map then
      out[#out + 1] = ("N,%d,%d,%s,%s,%s"):format(id, v.map, Round(v.x), Round(v.y), Clean(v.npc))
    elseif type(id) == "number" and type(v) == "table" and v.map and v.x and v.checked and v.src ~= "turnin" then
      -- 1.19.1: the map pin read when a writ is opened, so a customer nobody has handed in to yet is known as soon
      -- as anyone opens their writ (a hand-in spot, N, is better and wins when there is one)
      out[#out + 1] = ("M,%d,%d,%s,%s"):format(id, v.map, Round(v.x), Round(v.y))
    end
  end
  -- (road steps, H records, aren't shared since 1.18.1: roads are no longer learned from rides)
  local R = L.roads
  if R and R.cells then
    -- spots where someone died or swam on a route, or hostile mobs were seen from the road:
    -- Q,hex,deaths,swims,map,x,y,mob lowest,mob highest,flags (s: a "??" mob, e: an elite),died lowest,died highest,
    -- the faction that saw the mobs (A, H, AH; - not known: 1.17.3+)
    for key, c in pairs(R.cells) do
      if (c.d or 0) > 0 or (c.w or 0) > 0 or c.h or c.s then
        out[#out + 1] = ("Q,%s,%d,%d,%d,%s,%s,%d,%d,%s,%d,%d,%s"):format(key, c.d or 0, c.w or 0, c.m, Round(c.x), Round(c.y),
          c.l or 0, c.h or 0, (c.s and "s" or "") .. (c.e and "e" or "") .. "-", c.dl or 0, c.dh or 0, c.f or "-")
      end
    end
  end
  table.sort(out)
  return out
end
WritPath_ShareRecords = Records   -- for tests

-- sending: queued at about 800 characters a second, the pace ChatThrottleLib (used by most addons) keeps to stay
-- clear of the server's flood limits; much slower inside instances, where whispers are throttled.
local CPS = 800
local queue, sending = {}, false
local whispered = {}   -- [name] = when WritPath last whispered them (its hidden addon messages)
local function Short(name) return name and (Ambiguate and Ambiguate(name, "none") or name:match("^[^-]+")) or nil end
function WritPath_NoteWhisper(to) if to then whispered[Short(to)] = GetTime() end end   -- the version check uses it too
local function Pump()
  local m = table.remove(queue, 1)
  if not m then sending = false; return end
  if (m.dist or "WHISPER") == "WHISPER" then WritPath_NoteWhisper(m.to) end
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, m.text, m.dist or "WHISPER", m.to) end
  local inside = IsInInstance and IsInInstance()
  C_Timer.After(inside and 1.5 or math.max(0.3, (#m.text + #PREFIX) / CPS), Pump)
end
local function Queue(to, text, dist)
  queue[#queue + 1] = { to = to, text = text, dist = dist }
  if not sending then sending = true; C_Timer.After(0.1, Pump) end
end

-- a player who logs off while an answer to them is still going out: drop the rest, or every remaining message
-- prints "No player named X is currently playing." And those lines, for WritPath's own whispers, aren't shown.
local function Pattern(fmt, fallback)
  fmt = type(fmt) == "string" and fmt or fallback
  return "^" .. fmt:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)") .. "$"
end
local NOT_FOUND = Pattern(ERR_CHAT_PLAYER_NOT_FOUND_S, "No player named '%s' is currently playing.")
local OFFLINE = Pattern(ERR_FRIEND_OFFLINE_S, "%s has gone offline.")
local function Gone(name)
  name = Short(name)
  for i = #queue, 1, -1 do
    local m = queue[i]
    if (m.dist or "WHISPER") == "WHISPER" and Short(m.to) == name then table.remove(queue, i) end
  end
end
local function Ours(msg)   -- a "no player named" line caused by WritPath's own whisper in the last minute
  msg = WritPath_Text(msg)   -- nil when the game hides the line (a secret): then it isn't ours to judge
  local who = msg and msg:match(NOT_FOUND)
  local at = who and whispered[Short(who)]
  return at and GetTime() - at < 60, who
end
WritPath_ShareGone = Gone   -- for tests
WritPath_ShareOurs = Ours
if ChatFrame_AddMessageEventFilter then
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, msg) return (Ours(msg)) end)
end

---------------------------------------------------------------- limits
local FULL, RELAY_MSGS = 100, 40       -- messages in one answer: to the collector, to another player
local RELAY_EVERY = 900                -- the same player is answered at most once in 15 minutes...
local RELAY_PER, RELAY_WINDOW = 4, 600 -- ...and at most 4 players in 10 minutes
local ASK_EVERY = 1800                 -- asking around: every half hour
local KEEP, KEEP_DAYS = 5000, 21       -- records passed on to you: at most 5000, each for 3 weeks after last heard
local PER_ID, PER_SENDER = 3000, 2000  -- at most 3000 kept from one contributor; 2000 accepted from one player a day

---------------------------------------------------------------- your id
local function MyId()
  WritPathNav = WritPathNav or {}
  if not WritPathNav.shareId then
    local t = {}
    for i = 1, 8 do t[i] = ("%x"):format(math.random(0, 15)) end
    WritPathNav.shareId = table.concat(t)
  end
  return WritPathNav.shareId
end
WritPath_ShareId = MyId

---------------------------------------------------------------- checking a record before it's kept or passed on
local function N(v, lo, hi) v = tonumber(v); return v ~= nil and v >= lo and v <= hi end
local function Map(v) return N(v, 1, 5000) end
local function XY(x, y) return N(x, 0, 100) and N(y, 0, 100) end
local function Hex(k)
  local i, q, r = (k or ""):match("^(%d+):(%-?%d+):(%-?%d+)$")
  if not i then return nil end
  return tonumber(q), tonumber(r)
end
local CHECK = {
  C = function(f) return #f == 6 and Map(f[2]) and Map(f[3]) and XY(f[4], f[5]) and N(f[6], 1, 999) end,
  P = function(f) return (#f == 6 or #f == 7) and Map(f[2]) and Map(f[3]) and XY(f[4], f[5]) and N(f[6], 1, 999)
                     and (f[7] or ""):match("^[%d%. /]*$") ~= nil end,
  -- S (boat trips) and F (flight times) from older versions are refused: not kept, not passed on
  N = function(f) return (#f == 5 or #f == 6) and N(f[2], 1, 999999) and Map(f[3]) and XY(f[4], f[5]) end,
  M = function(f) return #f == 5 and N(f[2], 1, 999999) and Map(f[3]) and XY(f[4], f[5]) end,   -- a writ's map pin (1.19.1)
  -- H (road steps) from older versions are refused since 1.18.1: not kept, not passed on
  Q = function(f)
    if not (#f == 12 or (#f == 13 and (f[13] == "A" or f[13] == "H" or f[13] == "AH" or f[13] == "-"))) then return false end
    return Hex(f[2]) ~= nil and N(f[3], 0, 99) and N(f[4], 0, 99) and Map(f[5]) and XY(f[6], f[7])
       and N(f[8], 0, 63) and N(f[9], 0, 63) and (f[10] or ""):match("^[se%-]+$") ~= nil and N(f[11], 0, 63) and N(f[12], 0, 63)
  end,
}
local function Valid(rec)
  if type(rec) ~= "string" or #rec > 200 or rec:find("[|;]") then return false end
  local f = {}
  for part in (rec .. ","):gmatch("([^,]*),") do f[#f + 1] = part end
  local c = CHECK[f[1]]
  return (c and c(f)) and true or false
end
WritPath_ShareValid = Valid   -- for tests

---------------------------------------------------------------- what others passed on to you
local function Relay()
  WritPathLearned = WritPathLearned or {}
  local R = WritPathLearned.relay
  if not R then R = { recs = {}, n = 0, perId = {} }; WritPathLearned.relay = R end
  R.perId = R.perId or {}
  return R
end
-- deep (at login): also drops kinds no longer shared, which means reading every record. room (the store is full):
-- drops down to ROOM, so the next records have space instead of every one of them pruning again (1.16.1: a full store
-- pruned all 5000 records for each record that came in, and an answer from another player lagged the game).
local ROOM = math.floor(KEEP * 0.9)
local function Prune(R, deep, room)
  local cut = time() - KEEP_DAYS * 86400
  local n, list, per = 0, {}, {}
  if deep then for rec in pairs(R.recs) do if not Valid(rec) then R.recs[rec] = nil end end end   -- kinds no longer shared
  for rec, e in pairs(R.recs) do
    for id, t in pairs(e.by) do if t < cut then e.by[id] = nil end end
    if next(e.by) == nil then R.recs[rec] = nil else n = n + 1; list[#list + 1] = { rec, e.last or e.t or 0 } end
  end
  local target = room and ROOM or KEEP
  if n > target then   -- too many: drop the ones heard longest ago
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for i = 1, n - target do R.recs[list[i][1]] = nil end
    n = target
  end
  for _, e in pairs(R.recs) do for id in pairs(e.by) do per[id] = (per[id] or 0) + 1 end end
  R.n, R.perId = n, per
end
WritPath_SharePrune = function(deep, room) Prune(Relay(), deep ~= false, room) end   -- for tests
local fromToday = {}   -- [sender] = { day, n }: records accepted from each player today
local function Keep(sender, id, rec)
  if id == MyId() or not id:match("^%x%x%x%x%x%x%x%x$") or not Valid(rec) then return false end
  local day = date and date("%Y%m%d") or "0"
  local s = fromToday[sender]
  if not s or s.day ~= day then s = { day = day, n = 0 }; fromToday[sender] = s end
  if s.n >= PER_SENDER then return false end
  local R = Relay()
  local e = R.recs[rec]
  if not (e and e.by[id]) and (R.perId[id] or 0) >= PER_ID then return false end
  if not e then
    if (R.n or 0) >= KEEP then Prune(R, false, true) end
    e = { t = time(), by = {} }; R.recs[rec] = e; R.n = (R.n or 0) + 1
  end
  if not e.by[id] then R.perId[id] = (R.perId[id] or 0) + 1 end
  e.by[id], e.last = time(), time()
  s.n = s.n + 1
  return true
end

---------------------------------------------------------------- answering
-- what's waiting for confirmation, per asker
local pending, pendingAt, relayAt, relayRecent = {}, {}, {}, {}
local function Answer(to, full)
  if WritPathNav and WritPathNav.noShare then return end
  local now = GetTime()
  if pending[to] and now - (pendingAt[to] or 0) < 120 then return end   -- an answer is already on its way
  if not full then
    if relayAt[to] and now - relayAt[to] < RELAY_EVERY then return end
    local recent = 0
    for i = #relayRecent, 1, -1 do if now - relayRecent[i] < RELAY_WINDOW then recent = recent + 1 else table.remove(relayRecent, i) end end
    if recent >= RELAY_PER then return end
  end
  WritPathNav.sharedTo = WritPathNav.sharedTo or {}
  local done = WritPathNav.sharedTo[to] or {}
  -- your own records first, then what others passed on (most recently heard first), grouped by contributor
  local me, items = MyId(), {}
  for _, r in ipairs(Records()) do if not done[me .. r] then items[#items + 1] = { me, r } end end
  local R = WritPathLearned and WritPathLearned.relay
  if R and R.recs then
    local list = {}
    for rec, e in pairs(R.recs) do for id in pairs(e.by) do if not done[id .. rec] then list[#list + 1] = { id, rec, e.last or 0 } end end end
    table.sort(list, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end; if a[1] ~= b[1] then return a[1] < b[1] end; return a[2] < b[2] end)
    -- grouped by contributor within the order, so one message carries one id
    local byId, ids = {}, {}
    for _, x in ipairs(list) do if not byId[x[1]] then byId[x[1]] = {}; ids[#ids + 1] = x[1] end; table.insert(byId[x[1]], x[2]) end
    for _, id in ipairs(ids) do for _, rec in ipairs(byId[id]) do items[#items + 1] = { id, rec } end end
  end
  if #items == 0 then return end
  local cap = full and FULL or RELAY_MSGS
  local sent, msgs, cur, body = {}, 0, nil, ""
  local function Flush() if body ~= "" then Queue(to, "X:" .. cur .. ":" .. body); msgs = msgs + 1; body = "" end end
  for _, it in ipairs(items) do
    local id, r = it[1], it[2]
    if id ~= cur or #body + #r + 12 > MAXLEN then Flush(); cur = id end
    if msgs >= cap - 1 then break end   -- enough for one answer; the rest goes next time
    body = body == "" and r or (body .. ";" .. r)
    sent[#sent + 1] = id .. r
  end
  Flush()
  if #sent == 0 then return end
  pending[to], pendingAt[to] = sent, now
  if not full then relayAt[to] = now; relayRecent[#relayRecent + 1] = now end
  Queue(to, "E:" .. #sent)
end

---------------------------------------------------------------- asking around
local got = {}   -- [sender] = records received in the current answer
local function Ask()
  if WritPathNav and WritPathNav.noShare then return end
  if IsInGuild and IsInGuild() then Queue(nil, "RR", "GUILD") end
  local instance = LE_PARTY_CATEGORY_INSTANCE
  if instance and IsInGroup and IsInGroup(instance) then Queue(nil, "RR", "INSTANCE_CHAT") end
  local home = LE_PARTY_CATEGORY_HOME
  if IsInRaid and IsInRaid(home) then Queue(nil, "RR", "RAID") elseif IsInGroup and IsInGroup(home) then Queue(nil, "RR", "PARTY") end
  if C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex then
    for i = 1, C_FriendList.GetNumFriends() do
      local f = C_FriendList.GetFriendInfoByIndex(i)
      if f and f.connected and f.name then Queue(f.name, "RR") end
    end
  end
end
WritPath_ShareAsk = Ask   -- for tests

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:RegisterEvent("CHAT_MSG_SYSTEM")
ev:SetScript("OnEvent", WritPath_Timed("sharing", function(_, event, prefix, msg, _, sender)
  if event == "CHAT_MSG_SYSTEM" then
    local text = WritPath_Text(prefix) or ""   -- a system line's text comes first (the game can hide it: a secret)
    local who = text:match(NOT_FOUND) or text:match(OFFLINE)
    if who then Gone(who) end
    return
  end
  if event == "PLAYER_LOGIN" then
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
    -- the random id's seed. The game's math.random is already seeded randomly and it has no math.randomseed (calling
    -- it errored here and stopped everything below: no asking around). Outside the game (the tests), seed with the
    -- clock plus a hash of this character's name and realm, so two players logging in at once get different ids.
    if math.randomseed then
      local salt = 0
      for c in ((UnitName and UnitName("player") or "") .. (GetRealmName and GetRealmName() or "")):gmatch(".") do salt = (salt * 31 + c:byte()) % 2147483647 end
      math.randomseed(math.floor(((time and time() or 0) + (GetTime and GetTime() or 0) * 1000 + salt) % 2147483647))
    end
    MyId()
    Prune(Relay(), true)
    -- ask around a little after logging in (spread out, so a whole guild logging in doesn't ask at once), then every
    -- half hour
    C_Timer.After(90 + math.random(0, 120), Ask)
    if C_Timer.NewTicker then C_Timer.NewTicker(ASK_EVERY + math.random(0, 300), Ask) end
    return
  end
  if not (WritPath_Text(prefix) and WritPath_Text(msg) and WritPath_Text(sender)) or prefix ~= PREFIX then return end
  local me = UnitName("player")
  local short = Ambiguate and Ambiguate(sender, "none") or sender
  if short == me then return end
  if msg == "R" then
    Answer(sender, true)                              -- the author's collector asks: send what's new
  elseif msg == "RR" then
    Answer(sender, false)                             -- another player asks: a smaller answer, now and then
  elseif msg:sub(1, 2) == "X:" then
    if WritPathNav and WritPathNav.noShare then return end
    local id, body = msg:match("^X:(%x+):(.*)$")      -- records passed on to you: checked, then kept
    if id and body then
      for r in body:gmatch("[^;]+") do if Keep(sender, id, r) then got[sender] = (got[sender] or 0) + 1 end end
    end
  elseif msg:sub(1, 2) == "E:" then
    local n = got[sender] or 0
    got[sender] = nil
    if n > 0 then Queue(sender, "A:" .. n) end        -- confirm, so they don't send those again
  elseif msg:sub(1, 2) == "A:" then
    local list = pending[sender]                      -- they got it all: don't send those again
    if list then
      WritPathNav.sharedTo = WritPathNav.sharedTo or {}
      local done = WritPathNav.sharedTo[sender] or {}
      for _, r in ipairs(list) do done[r] = true end
      WritPathNav.sharedTo[sender] = done
      pending[sender] = nil
    end
  end
end))

---------------------------------------------------------------- exporting, to paste in the Discord (1.19.5)
-- For players the collector's web doesn't reach: /writs export shows everything this copy would share (what you
-- learned under your id, and what others passed on to you under theirs) as text, selected for Ctrl+C, to paste in
-- the WritPath Discord's #share-your-data. The author's tools/import.js reads it. Same records, same anonymity: random
-- ids, no names, no gold, no items.
--   WritPath export <version> <time>
--   X:<id>:rec;rec;...   (one contributor's records, lines kept short)
--   E:<count>            (every record above; a paste cut short is told apart by it)
-- Your finished runs (1.19.7), export only: never passed on in game. U = a run, S = one of its stops in the planned
-- order: when it was handed in (k-th, 0 = not), the planner's seconds for the leg to it and the real ones.
-- U,start,mode,writs,done,est,travel,buying,pace version,from map,x,y
-- S,start,i,k,quest,map,x,y,est,real,teleport
local MODES = { cheap = true, optimized = true, fast = true, mine = true, quick = true }   -- every mode a run can have (Planner.lua StartRun)
local function W(v) return v ~= nil and #v <= 24 and v:match("^[%w%. %-]+$") ~= nil end
local function Flag(v, unknown) return v == "0" or v == "1" or (unknown and v == "-") or false end
local function Spot(f, i) return (f[i] == "-" and f[i + 1] == "-" and f[i + 2] == "-") or (Map(f[i]) and XY(f[i + 1], f[i + 2])) or false end
local RUNCHECK
RUNCHECK = {
  U = function(f) return #f == 12 and N(f[2], 1, 4e9) and MODES[f[3]] and N(f[4], 0, 99) and N(f[5], 0, 99) and N(f[6], 0, 1e6)
                     and N(f[7], 0, 1e6) and (f[8] == "-" or N(f[8], 0, 1e6)) and N(f[9], 0, 99)
                     and ((f[10] == "-" and f[11] == "-" and f[12] == "-") or (Map(f[10]) and XY(f[11], f[12]))) end,
  S = function(f) return #f == 11 and N(f[2], 1, 4e9) and N(f[3], 1, 99) and N(f[4], 0, 99) and N(f[5], 1, 999999)
                     and Map(f[6]) and XY(f[7], f[8]) and N(f[9], 0, 1e6) and (f[10] == "-" or N(f[10], 0, 1e6))
                     and (f[11] == "-" or f[11]:match("^%w+$") ~= nil) end,
  -- the run's trace (1.21.0, Trace.lua says what each one holds), export only too
  G = function(f) return #f == 14 and N(f[2], 1, 4e9) and W(f[3]) and W(f[4]) and (f[5] == "A" or f[5] == "H") and W(f[6]) and N(f[7], 0, 99)
                     and N(f[8], 0, 9999) and Flag(f[9], true) and N(f[10], 0, 1000) and Flag(f[11]) and Flag(f[12]) and Flag(f[13])
                     and (f[14] == "f" or f[14] == "u") end,
  F = function(f) return #f == 5 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and f[4]:match("^[wrn]$") ~= nil and f[5]:match("^[%d ]+$") ~= nil end,
  R = function(f) return #f == 13 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and W(f[4]) and Spot(f, 5) and N(f[8], 0, 999999) and N(f[9], 0, 999999)
                     and N(f[10], -99999, 99999) and Flag(f[11]) and N(f[12], 0, 999) and N(f[13], 0, 99) end,
  K = function(f) return #f == 11 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and N(f[4], 0, 1e7) and N(f[5], 1, 999) and f[6]:match("^%l+$") ~= nil
                     and f[7]:match("^%l+$") ~= nil and Spot(f, 8) and N(f[11], 0, 999999) end,
  A = function(f) return #f == 12 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and N(f[4], 1, 999) and N(f[5], 1, 999) and Spot(f, 6)
                     and N(f[9], 0, 360) and N(f[10], 0, 360) and f[11]:match("^[jwrs]$") ~= nil and f[12]:match("^[jwrs]$") ~= nil end,
  B = function(f)
    if not (#f >= 5 and #f <= 24 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and Map(f[4])) then return false end
    for i = 5, #f do
      local x, y = f[i]:match("^([%d%.]+) ([%d%.]+)$")
      if not XY(x, y) then return false end
    end
    return true
  end,
  -- legs (1.21.1): what was recommended and what you did
  D = function(f)
    if not (#f == 26 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and N(f[4], 0, 1e7) and f[5]:match("^%l+$") and N(f[6], 1, 999999)
            and Map(f[7]) and XY(f[8], f[9]) and Map(f[10]) and XY(f[11], f[12]) and (f[19] == "-" or f[19]:match("^%l+$"))) then return false end
    for i = 13, 18 do if not (f[i] == "-" and f[13] == "-" or N(f[i], 0, 1e6)) then return false end end
    for i = 20, 26 do if not N(f[i], 0, 1e6) then return false end end
    return true
  end,
  E = function(f) return #f == 6 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and N(f[4], 0, 99999) and #f[5] <= 60 and f[5]:match("^[%l%.%-]+$") ~= nil
                     and (f[6] == "-" or N(f[6], 0, 1e6)) end,
  W = function(f) return RUNCHECK.B(f) end,
  L = function(f) return #f == 6 and N(f[2], 1, 4e9) and N(f[3], 0, 1e7) and N(f[4], 0, 1e7) and N(f[5], 0, 1e7) and N(f[6], 0, 1e7) end,
}
local function ValidRun(rec)
  if type(rec) ~= "string" or #rec > 200 or rec:find("[|;]") then return false end
  local f = {}
  for part in (rec .. ","):gmatch("([^,]*),") do f[#f + 1] = part end
  local c = RUNCHECK[f[1]]
  return (c and c(f)) and true or false
end
WritPath_ShareValidRun = ValidRun   -- for tests and the collector's import
local function RunRecords()
  local out = {}
  local runs = {}
  for _, r in ipairs(WritPathNav and WritPathNav.runs or {}) do runs[#runs + 1] = r end
  -- the run still under way, with what it has so far (its G record says it isn't finished) (1.21.0)
  local cur = WritPathNav and WritPathNav.run
  if cur and cur.trace then runs[#runs + 1] = cur else cur = nil end
  for _, r in ipairs(runs) do
    if r.stops and #r.stops > 0 and r.start then
      out[#out + 1] = ("U,%d,%s,%d,%d,%d,%d,%s,%d,%s"):format(r.start, r.quick and "quick" or (r.mode or "cheap"), r.writs or 0,
        r.done or 0, math.floor((r.est or 0) + 0.5),
        math.floor((r.travel or math.max(0, (r.last or time()) - (r.boughtAt or r.start) - (r.last and r.idleAtLast or r.idle or 0))) + 0.5),
        r.boughtAt and tostring(r.boughtAt - r.start) or "-", r.pv or 0, r.from or "-,-,-")
      for i, st in ipairs(r.stops) do
        if st.map and st.x and st.y then
          out[#out + 1] = ("S,%d,%d,%d,%d,%d,%.1f,%.1f,%d,%s,%s"):format(r.start, i, st.k or 0, st.q or 0, st.map, st.x, st.y,
            st.est or 0, st.real and tostring(math.floor(st.real + 0.5)) or "-", st.tp or "-")
        end
      end
      for _, rec in ipairs(WritPath_TraceRecords and WritPath_TraceRecords(r, r == cur) or {}) do out[#out + 1] = rec end
    end
  end
  return out
end

local function ExportText()
  local lines, count = { ("WritPath export %s %d"):format(WritPath_VERSION or "?", time()) }, 0
  local function Add(id, list)
    local body = ""
    for _, r in ipairs(list) do
      if Valid(r) then
        if body ~= "" and #body + #r + 1 > MAXLEN then lines[#lines + 1] = "X:" .. id .. ":" .. body; body = "" end
        body = body == "" and r or body .. ";" .. r
        count = count + 1
      end
    end
    if body ~= "" then lines[#lines + 1] = "X:" .. id .. ":" .. body end
  end
  Add(MyId(), Records())
  local R, by = Relay(), {}
  for rec, e in pairs(R.recs) do for id in pairs(e.by) do by[id] = by[id] or {}; table.insert(by[id], rec) end end
  local ids = {}
  for id in pairs(by) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do table.sort(by[id]); Add(id, by[id]) end
  -- your runs, on T: lines (an older import reads only X: lines and the E: count, which leaves them out)
  local body, runs = "", 0
  for _, r in ipairs(RunRecords()) do
    if ValidRun(r) then
      if body ~= "" and #body + #r + 1 > MAXLEN then lines[#lines + 1] = "T:" .. MyId() .. ":" .. body; body = "" end
      body = body == "" and r or body .. ";" .. r
      if r:sub(1, 1) == "U" then runs = runs + 1 end
    end
  end
  if body ~= "" then lines[#lines + 1] = "T:" .. MyId() .. ":" .. body end
  lines[#lines + 1] = "E:" .. count
  return table.concat(lines, "\n"), count, runs
end
WritPath_ShareExportText = ExportText   -- for tests

local exWin, exBox, exText
local function BuildExport()
  if exWin then return end
  exWin = CreateFrame("Frame", "WritPathExport", UIParent, "BackdropTemplate")
  exWin:SetSize(460, 300); exWin:SetPoint("CENTER", 0, 80)
  exWin:SetFrameStrata("DIALOG"); exWin:SetToplevel(true); exWin:EnableMouse(true); exWin:SetClampedToScreen(true)
  exWin:SetMovable(true); exWin:RegisterForDrag("LeftButton")
  exWin:SetScript("OnDragStart", exWin.StartMoving); exWin:SetScript("OnDragStop", exWin.StopMovingOrSizing)
  local bg = exWin:CreateTexture(nil, "BACKGROUND", nil, -8); bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.06, 0.07, 1)
  exWin:Hide()
  tinsert(UISpecialFrames, "WritPathExport")   -- Escape closes it
  local note = exWin:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  note:SetPoint("TOP", 0, -12); note:SetWidth(430)
  note:SetText("Press |cFFFFD100Ctrl+C|r to copy, then paste it in the WritPath Discord's |cFFFFD100#share-your-data|r.\nIt has where you rode on your last 5 routes, with no character name. The channel is public.")
  exWin.note = note
  local scroll = CreateFrame("ScrollFrame", nil, exWin, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 14, -62); scroll:SetPoint("BOTTOMRIGHT", -32, 14)
  exBox = CreateFrame("EditBox", nil, scroll)
  exBox:SetMultiLine(true); exBox:SetMaxLetters(0); exBox:SetAutoFocus(false)
  exBox:SetFontObject(ChatFontSmall or GameFontHighlightSmall); exBox:SetWidth(410)
  scroll:SetScrollChild(exBox)
  -- selectable but not editable; Escape closes it
  exBox:SetScript("OnTextChanged", function(self, user) if user then self:SetText(exText or ""); self:HighlightText() end end)
  exBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  exBox:SetScript("OnMouseUp", function(self) self:HighlightText() end)
  exBox:SetScript("OnEscapePressed", function() exWin:Hide() end)
  exWin:SetScript("OnHide", function() exBox:ClearFocus() end)
  local S = WritPath_Skin and WritPath_Skin()
  if S then
    S.Shell(exWin); S.Font(note)
  else
    exWin:SetBackdrop({ bgFile = "Interface/BUTTONS/WHITE8X8", edgeFile = "Interface/BUTTONS/WHITE8X8", edgeSize = 1 })
    exWin:SetBackdropColor(0.06, 0.06, 0.07, 0.97); exWin:SetBackdropBorderColor(0, 0, 0, 1)
  end
end

function WritPath_ShareExport()
  local text, n, runs = ExportText()
  local P = function(m) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99WritPath|r " .. m) end
  if n == 0 and runs == 0 then P("Nothing to export yet: WritPath hasn't learned any roads, paths or customer spots on this account."); return end
  BuildExport()
  exText = text
  exBox:SetText(text)
  exWin:Show(); exWin:Raise()
  exBox:SetFocus(); exBox:HighlightText()
  P(("%d records%s are selected: press |cFFFFD100Ctrl+C|r, then paste them in the WritPath Discord's |cFFFFD100#share-your-data|r (Discord makes a long paste a file, which is fine). No names, gold or items are in it."):format(n,
    runs > 0 and (" and %d run%s (each stop's planned and real time, and where you rode)"):format(runs, runs == 1 and "" or "s") or ""))
end
WritPath_ShareExportInternals = { Win = function() return exWin end, Box = function() return exBox end }   -- for tests
