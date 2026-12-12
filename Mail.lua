-- WritPath: writs and their items left in the mailbox (1.22.0), for players with little bag space.
--
--   * reads the mailbox while it's open: every mail the game has loaded (by number, whatever page is on show), the
--     writs and the items writs ask for; kept per character, so plans count them
--   * a route whose things don't all fit in your bags gets mailbox stops, where they cost the least time: each takes
--     the writs, each with all its items, for the customers up to the next stop
--   * the Collect button by the mailbox takes exactly those, one at a time
-- Cash on delivery mail, money and everything else in the mail are left alone, and no mail is ever deleted.

local M = {}
WritPath_Mail = M
local RESERVE = 2          -- bag slots kept spare when a run is planned (coin pouches, loot); see Reserve
local STOP_SECS = 60       -- seconds a mailbox stop takes, with getting to it (a detour must be worth it)
local NEAREST = 4          -- mailboxes tried near each end of a leg
local OLD = 20             -- learned mailboxes closer than this many yards to a known one are the same

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99WritPath|r " .. msg) end
local function Plain(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function InLog(q) return C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q) ~= nil end
local function Done(q) return C_QuestLog.IsQuestFlaggedCompleted(q) end
local function Bag(id) return id and WritPath_BagCount(id) or 0 end
local function Name(id) return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and (GetItemInfo(id))) or ("item " .. id) end
local function Stack(id)
  local st = C_Item and C_Item.GetItemMaxStackByID and C_Item.GetItemMaxStackByID(id)
  if not st and GetItemInfo then st = select(8, GetItemInfo(id)) end
  return type(st) == "number" and st > 0 and st or 20
end
local function Free()
  local get = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
  if not get then return nil end
  local free = 0
  for bag = 0, NUM_BAG_SLOTS or 4 do
    local n, family = get(bag)
    if n and (family or 0) == 0 then free = free + n end
  end
  return free
end
M.Free = Free
-- bag slots `n` more of an item take (they top up a stack you already have first)
local function NewSlots(id, n)
  local st, have = Stack(id), Bag(id)
  return math.ceil((have + n) / st) - math.ceil(have / st)
end
-- coin pouches from hand-ins, not opened yet: each is in the way of what the next stretch needs
local POUCHES = { 284584, 284585, 284586 }
local function Pouches()
  local n = 0
  for _, id in ipairs(POUCHES) do n = n + Bag(id) end
  return n
end
local function OpenPouches(n) return n == 1 and "Open your Coin Pouch" or ("Open your %d Coin Pouches"):format(n) end
-- the mailbox step's pouch line, from your bags now (nil when there are none)
function M.PouchLine()
  local n = Pouches()
  return n > 0 and ("{item} |cFFFCDC00" .. OpenPouches(n) .. "|r first, for the bag space.") or nil
end

---------------------------------------------------------------- what's in the mail
local relevant
local function Relevant(id)
  if not relevant then
    relevant = {}
    for wid, w in pairs(WritPath_Writs or {}) do relevant[wid] = true; if w.req then relevant[w.req] = true end end
  end
  return relevant[id]
end
-- every attachment the game has loaded: f(mail, slot, item id, count, days left). Not cash on delivery.
local function Each(f)
  if not (GetInboxNumItems and GetInboxItem and GetInboxHeaderInfo) then return 0, 0 end
  local n, total = GetInboxNumItems()
  n, total = tonumber(Plain(n)) or 0, tonumber(Plain(total)) or 0
  for i = 1, n do
    local _, _, _, _, _, cod, days = GetInboxHeaderInfo(i)
    cod, days = tonumber(Plain(cod)) or 0, tonumber(Plain(days)) or 30
    if cod == 0 then
      for a = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
        local _, id, _, count = GetInboxItem(i, a)
        id, count = Plain(id), tonumber(Plain(count)) or 1
        if type(id) == "number" and Relevant(id) and f(i, a, id, count, days) then return n, total end
      end
    end
  end
  return n, total
end
local isOpen, warned = false, false
function M.Read()
  local items, soon = {}, {}
  local n, total = Each(function(_, _, id, count, days)
    items[#items + 1] = { id = id, n = count, exp = time() + math.floor(days * 86400) }
    if days < 1 then soon[Name(id)] = true end
  end)
  WritPathChar = WritPathChar or {}
  WritPathChar.mail = { t = time(), loaded = n, total = math.max(n, total), items = items }
  if next(soon) and not warned then
    warned = true
    local l = {}; for k in pairs(soon) do l[#l + 1] = k end
    table.sort(l)
    Print("|cFFFF5555Expires from your mailbox within a day:|r " .. table.concat(l, ", ") .. ".")
  end
end
-- mails the mailbox has but isn't showing: it shows the newest 50 (1.23.7)
local function Hidden()
  local m = WritPathChar and WritPathChar.mail
  return m and (m.total or 0) > (m.loaded or 0) and m.total - m.loaded or nil
end
M.Hidden = Hidden
-- how many of an item were in the mailbox when you last had it open (not since expired)
local counted = { by = {} }   -- added up once a minute, and after each read (the planner asks for every writ)
function WritPath_MailCount(id)
  local m = WritPathChar and WritPathChar.mail
  if not m then return 0 end
  local now = time()
  if counted.m ~= m or now - (counted.t or -99) >= 60 or now < counted.t then
    counted = { m = m, t = now, by = {} }
    for _, it in ipairs(m.items or {}) do if (it.exp or 0) > now then counted.by[it.id] = (counted.by[it.id] or 0) + it.n end end
  end
  return counted.by[id] or 0
end
-- yours, wherever it is: in your bags, seen in the mailbox, or bought at the auction house and not collected yet
function WritPath_Owned(id)
  return Bag(id) + math.max(WritPath_MailCount(id), WritPath_InMail and WritPath_InMail(id) or 0)
end

---------------------------------------------------------------- mailboxes
local boxes
local function Boxes()
  if boxes then return boxes end
  local T = WritPath_Travel
  boxes = {}
  local mine = UnitFactionGroup("player") == "Horde" and "H" or "A"
  local function Add(b)
    if b[4] ~= mine and b[4] ~= "AH" then return end
    local p = T.Point(b[1], b[2], b[3])
    if p and p.wx then p.name = b[5]; boxes[#boxes + 1] = p end
  end
  for _, b in ipairs(WritPath_Data and WritPath_Data.mailboxes or {}) do Add(b) end
  for _, b in ipairs(WritPathLearned and WritPathLearned.mailboxes or {}) do Add(b) end
  return boxes
end
M.Boxes = Boxes
function M.ResetBoxes() boxes = nil end
-- where you opened a mailbox WritPath doesn't know: kept, for your faction
local function LearnBox()
  local T = WritPath_Travel
  local ok, p = pcall(function() return T.PlayerPoint() end)
  if not (ok and p and p.wx and not p.sea) then return end
  for _, b in ipairs(Boxes()) do if b.inst == p.inst and T.Dist(b, p) <= OLD then return end end
  WritPathLearned = WritPathLearned or {}
  local L = WritPathLearned.mailboxes or {}; WritPathLearned.mailboxes = L
  if #L >= 100 then return end
  local info = C_Map.GetMapInfo and C_Map.GetMapInfo(p.map)
  L[#L + 1] = { p.map, math.floor(p.x * 10 + 0.5) / 10, math.floor(p.y * 10 + 0.5) / 10,
                UnitFactionGroup("player") == "Horde" and "H" or "A", info and info.name or "town" }
  boxes = nil
end
M.LearnBox = LearnBox

---------------------------------------------------------------- where a route needs the mailbox
-- what each stop of a plan still needs from the mail, the bag slots that takes, and the slots it frees on hand-in
local function Loads(route)
  local left = {}
  local function Left(id) if left[id] == nil then left[id] = Bag(id) end return left[id] end
  local out, total = {}, 0
  for i, p in ipairs(route) do
    local s = { p = p, slots = 0, frees = 0, items = 0 }
    if InLog(p.w.q) then s.scroll = false
    elseif Left(p.id) > 0 then left[p.id] = left[p.id] - 1; s.scroll = false; s.frees = 1
    else s.scroll = true; s.slots = 1; s.items = 1 end
    local req, n = p.w.req, p.w.n or 1
    if req then
      local have = math.min(Left(req), n)
      local st, before = Stack(req), left[req]
      left[req] = before - have
      s.from = n - have
      s.frees = s.frees + math.ceil(before / st) - math.ceil(left[req] / st)   -- (a stack writs share: freed by the last)
      if s.from > 0 then s.slots = s.slots + math.ceil(s.from / Stack(req)); s.items = s.items + s.from end
    else s.from = 0 end
    out[i] = s; total = total + s.slots
  end
  return out, total
end
-- the mailbox that costs least between a and b (a: where you are, or a customer), and the seconds it adds. Both legs are
-- timed from the customers' side, whose shortest times are already worked out for the route.
local function Gap(a, b, secs)
  local T = WritPath_Travel
  local best, at = math.huge, nil
  local base = secs(a, b)
  local tried = {}
  for _, p in ipairs({ a, b }) do
    local near = {}
    for _, m in ipairs(Boxes()) do if m.inst == p.inst then near[#near + 1] = { m, T.Dist(m, p) } end end
    table.sort(near, function(x, y) return x[2] < y[2] end)
    for k = 1, math.min(NEAREST, #near) do
      local m = near[k][1]
      if not tried[m] then
        tried[m] = true
        local d = secs(a, m) + secs(b, m) - base
        if d < best then best, at = d, m end
      end
    end
  end
  return at and math.max(0, best) + STOP_SECS or math.huge, at
end
M.Gap, M.Loads = Gap, Loads   -- for tests
-- How many slots to leave spare: 2 when a run is planned. On the way, slots lost since then (a pouch, loot) come out of
-- those 2, so the stops stay as planned; more than 2 lost, or more room than before, and it's planned afresh.
local function Reserve(free, held, keep)
  local room = free + held   -- the slots the run has: free ones, and those its own things are in
  local was = WritPathChar and WritPathChar.mailRoom
  if not keep and not (WritPath_RouteActive and WritPath_RouteActive()) then return RESERVE end
  local lost = was and was - room
  if not lost or lost < 0 or lost > RESERVE then
    if keep then WritPathChar = WritPathChar or {}; WritPathChar.mailRoom = room end
    return RESERVE
  end
  return RESERVE - lost
end
M.Reserve = Reserve   -- for tests
-- The mailbox stops of a plan, or nil when it needs none: everything's in your bags, or it all fits and none of it was
-- seen in the mailbox (then it's collected before you leave, as always). { [stop] = { m, list, items, secs } }, with
-- count and secs for the whole route. The customers keep their order: the best places to refill are found for it.
-- keep: this plan becomes the route, so its room is remembered (WritPathChar.mailRoom).
function M.Layout(plan, secs, keep)
  local route = plan and plan.route
  if not route or #route == 0 or not plan.start or (WritPathNav and WritPathNav.noMailStops) then return nil end
  local free = Free(); if not free then return nil end
  for _, p in ipairs(route) do if not p.pos then return nil end end
  local load, total = Loads(route)
  if total == 0 then return nil end
  local held = 0
  for _, s in ipairs(load) do held = held + s.frees end
  local cap, known = math.max(1, free - Reserve(free, held, keep)), false
  for _, s in ipairs(load) do
    if s.scroll and WritPath_MailCount(s.p.id) > 0 or s.from > 0 and WritPath_MailCount(s.p.w.req) > 0 then known = true end
  end
  if total <= cap and not known then return nil end
  local n = #route
  local D, from, freed, gap = { [0] = 0 }, {}, { [0] = 0 }, {}
  for i = 1, n do freed[i] = freed[i - 1] + load[i].frees end
  for j = 1, n do
    D[j] = math.huge
    local sum = 0
    for i = j, 1, -1 do
      sum = sum + load[i].slots
      if sum > cap + freed[i - 1] and i < j then break end   -- (one writ too big for your bags still gets its own stop)
      local ex = 0
      if sum > 0 then
        if not gap[i] then gap[i] = { Gap(i == 1 and plan.start or route[i - 1].pos, route[i].pos, secs) } end
        ex = gap[i][1]
      end
      if D[i - 1] + ex < D[j] then D[j], from[j] = D[i - 1] + ex, i end
    end
  end
  if D[n] == math.huge then return nil end
  local out, j = { count = 0, secs = D[n] }, n
  while j > 0 do
    local i, list, items = from[j], {}, 0
    for k = i, j do
      local s = load[k]
      if s.slots > 0 then
        list[#list + 1] = { id = s.p.id, q = s.p.w.q, req = s.p.w.req, n = s.p.w.n or 1, name = s.p.w.name }
        items = items + s.items
      end
    end
    if #list > 0 then
      out[i] = { m = gap[i][2], list = list, items = items, secs = gap[i][1] }
      out.count = out.count + 1
    end
    j = i - 1
  end
  return out.count > 0 and out or nil
end

-- what a list of writs ({ id, q, req, n }) still needs in your bags. Writs with nothing missing are left out; a writ
-- whose things aren't all in the mailbox now waits (its scroll isn't taken without its items).
-- inMail(id) = how many the open mailbox has (nil: don't ask)
function M.Missing(list, inMail)
  local bagLeft, mailLeft, todo, waits = {}, {}, {}, {}
  local function L(t, id, f) if t[id] == nil then t[id] = f(id) end return t[id] end
  for _, e in ipairs(list or {}) do
    if not Done(e.q) then
      local takes = {}
      if not InLog(e.q) then
        if L(bagLeft, e.id, Bag) > 0 then bagLeft[e.id] = bagLeft[e.id] - 1 else takes[#takes + 1] = { e.id, 1 } end
      end
      if e.req then
        local have = math.min(L(bagLeft, e.req, Bag), e.n)
        bagLeft[e.req] = bagLeft[e.req] - have
        if have < e.n then takes[#takes + 1] = { e.req, e.n - have } end
      end
      if #takes > 0 then
        local ok = true
        if inMail then for _, t in ipairs(takes) do if L(mailLeft, t[1], inMail) < t[2] then ok = false end end end
        if ok then
          if inMail then for _, t in ipairs(takes) do mailLeft[t[1]] = mailLeft[t[1]] - t[2] end end
          todo[#todo + 1] = { e = e, takes = takes }
        else waits[#waits + 1] = { e = e, takes = takes } end
      end
    end
  end
  return todo, waits
end
-- a mailbox step is done when all its writs are in your bags (or opened, or handed in) with their items
function M.StepDone(list) return #(M.Missing(list)) == 0 end
-- the guide's lines for a mailbox stop
function M.Lines(r)
  local G = "|cFF00FF25"
  local lines = { ("{mail} At the mailbox in %s%s|r take:"):format(G, (r.m.name or "town")) }
  lines[#lines + 1] = "{pouch}"   -- (1.23.9) filled in as the guide draws: gone once your pouches are open
  for _, t in ipairs((M.Missing(r.list))) do
    local what = {}
    for _, x in ipairs(t.takes) do what[#what + 1] = x[1] == t.e.id and "writ" or (Name(x[1]) .. (x[2] > 1 and (" x" .. x[2]) or "")) end
    lines[#lines + 1] = "{item} |cFF00BCD4" .. t.e.name .. "|r: " .. table.concat(what, ", ")
  end
  lines[#lines + 1] = "|cFFAAAAAAThe Collect button by the mailbox takes these. Leave the rest there.|r"
  return lines
end

---------------------------------------------------------------- collecting
-- what to take now: the next mailbox step, once the customers before it are done (their things are still in your bags,
-- and taking more would use the room kept for pouches); for a route that all fits, everything it needs
function M.Want()
  local route = WritPath_CurrentRoute and WritPath_CurrentRoute()
  local n = WritPathNav and WritPathNav.step or 1
  if not route or #route == 0 then return nil end
  for i = n, #route do
    local d = route[i].done
    if d and not (WritPathNav.manual or {})[i] then
      if d.mail then return d.mail end
      for _, q in ipairs(d.quests or {}) do
        if not Done(q) then   -- a customer first: nothing to take, if this route has mailbox steps at all
          for k = 1, #route do if route[k].done and route[k].done.mail then return nil end end
        end
      end
    end
  end
  local s = route[n]
  local rd = s and s.done and s.done.ready
  if not rd then return nil end
  local list = {}
  for i, q in ipairs(rd.quests or {}) do
    local it = rd.items and rd.items[i] or {}
    local w = rd.writs and WritPath_Writs[rd.writs[i]]
    if w then list[#list + 1] = { id = rd.writs[i], q = q, req = it[1], n = it[2] or 1, name = w.name } end
  end
  return list
end
local function Inbox(id)
  local n = 0
  Each(function(_, _, iid, c) if iid == id then n = n + c end end)
  return n
end
-- the attachment to take for `need` more of an item: just enough, else the smallest that's more, else the biggest
local function Pick(id, need)
  local best, bi, ba, bc
  Each(function(i, a, iid, c)
    if iid == id then
      local score = c == need and 0 or c > need and c or 1e6 - c
      if not best or score < best then best, bi, ba, bc = score, i, a, c end
    end
  end)
  return bi, ba, bc
end
local job   -- { want = list, id, had, at, taken }
local btn
local Update
local function Stop(msg)
  local taken = job and job.taken or 0
  job = nil
  if msg then Print(msg) elseif taken > 0 then Print(("Collected %d from the mailbox."):format(taken)) end
  if Update then Update() end
end
local function Slots(t)
  local n = 0
  for _, x in ipairs(t.takes) do n = n + NewSlots(x[1], x[2]) end
  return n
end
local function Full(need, free, writs)
  local n = Pouches()
  Stop(("Your bags are full (%d more slot%s needed): %d of the writs for this stretch %s still in the mailbox.%s"):format(
    need - free, need - free == 1 and "" or "s", writs, writs == 1 and "is" or "are",
    n > 0 and (" " .. OpenPouches(n) .. " and press Collect again.") or ""))
end
local function Step()
  if not job then return end
  if not isOpen then Stop("Mailbox closed: collecting stopped."); return end
  if C_Mail and C_Mail.IsCommandPending and C_Mail.IsCommandPending() then return end
  if job.id then   -- waiting for the one asked for
    if Bag(job.id) > job.had then job.id = nil; job.taken = job.taken + 1
    elseif GetTime() - job.at > 6 then
      Stop(("The mailbox didn't hand over %s (are your bags full?): collecting stopped."):format(Name(job.id))); return
    else return end
  end
  local todo, waits = M.Missing(job.want, Inbox)
  local t = todo[1]
  if not t then
    local n = job.taken
    if #waits > 0 then
      local l = {}; for _, w in ipairs(waits) do l[#l + 1] = w.e.name end
      Stop(Hidden() and ("Collected %d. Not loaded yet: %s. The mailbox shows only the newest 50 mails (%d more are"
        .. " waiting): take other mail, then close and reopen it."):format(n, table.concat(l, ", "), Hidden())
        or ("Collected %d. Not all in the mailbox yet: %s."):format(n, table.concat(l, ", ")))
    else Stop() end
    return
  end
  -- a writ is only begun when all of it fits
  local free = Free() or 0
  if job.q ~= t.e.q and Slots(t) > free then Full(Slots(t), free, #todo); return end
  job.q = t.e.q
  local id, need = t.takes[1][1], t.takes[1][2]
  local i, a, count = Pick(id, need)
  if not i then Stop("The mailbox changed: press Collect again."); return end
  if NewSlots(id, count) > free then Full(NewSlots(id, count), free, #todo); return end   -- (a bigger stack than needed)
  job.id, job.had, job.at = id, Bag(id), GetTime()
  TakeInboxItem(i, a)
end
M.Step = Step   -- for tests
function M.Collect()
  if job then Stop("Collecting stopped."); return end
  local want = isOpen and M.Want()
  if not want then return end
  job = { want = want, taken = 0 }
  Step(); if Update then Update() end
end
function M.Busy() return job ~= nil end

local function Build()
  if btn then return end
  btn = CreateFrame("Button", "WritPathCollect", UIParent, "UIPanelButtonTemplate")
  btn:SetSize(250, 24); btn:SetFrameStrata("HIGH"); btn:SetClampedToScreen(true); btn:Hide()
  btn:SetScript("OnClick", function() M.Collect() end)
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText("WritPath: collect")
    local todo, waits = M.Missing(M.Want(), Inbox)
    for _, t in ipairs(todo) do
      local l = {}
      for _, x in ipairs(t.takes) do l[#l + 1] = x[1] == t.e.id and "writ" or (Name(x[1]) .. " x" .. x[2]) end
      GameTooltip:AddDoubleLine(t.e.name, table.concat(l, ", "), 0, 0.74, 0.83, 1, 1, 1)
    end
    for _, t in ipairs(waits) do GameTooltip:AddDoubleLine(t.e.name, "not all in the mailbox yet", 0.6, 0.6, 0.6, 1, 0.5, 0.2) end
    local m = WritPathChar and WritPathChar.mail
    if m and m.total > m.loaded then GameTooltip:AddLine(("The mailbox shows only the newest 50 mails: %d more aren't loaded yet. They come in as you empty some (close and reopen the mailbox)."):format(m.total - m.loaded), 1, 0.82, 0, true) end
    GameTooltip:AddLine("Takes only these, one at a time. Cash on delivery mail, money and everything else stay.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local S = WritPath_Skin and WritPath_Skin()
  if S and S.Button then S.Button(btn) end
end
function Update()
  if not isOpen then if btn then btn:Hide() end return end
  local want = M.Want()
  local todo, waits = M.Missing(want, Inbox)
  if not want or (#todo == 0 and #waits == 0 and not job) then if btn then btn:Hide() end return end
  Build()
  btn:ClearAllPoints()
  -- below the mail window, or mid-screen when it isn't really on screen (a UI suite showing its own, 1.23.12)
  if WritPath_OnScreen(MailFrame) then btn:SetPoint("TOP", MailFrame, "BOTTOM", 0, -104) else btn:SetPoint("CENTER", UIParent, "CENTER", 0, -220) end
  local items = 0
  for _, t in ipairs(todo) do for _, x in ipairs(t.takes) do items = items + x[2] end end
  btn:SetText(job and "Collecting... (click to stop)"
    or #todo > 0 and ("WritPath: collect %d writ%s (%d items)"):format(#todo, #todo == 1 and "" or "s", items)
    or (Hidden() and ("WritPath: %d writ%s not loaded (mailbox shows 50)") or ("WritPath: %d writ%s not in the mail yet")):format(#waits, #waits == 1 and "" or "s"))
  btn:Show()
end
M.Update = Update

-- (1.23.8) Mailbox stops fit the bag room you had when they were laid out: full bags, one writ per stop. When your
-- free slots (less the 2 kept spare) would now carry at least one more writ and its item than the biggest stop ahead
-- takes, the rest of the route is laid out again, so the stops take more at a time. It needs no record of the room the
-- route was planned with (so a route planned before this works too), and it isn't done again until 4 more slots are
-- free. Away from the mailbox, out of combat, never on a flight.
local REGROUP = 4
-- the mailbox stops ahead: how many, and the most bag slots one of them fills
function M.StopsAhead()
  local route = WritPath_CurrentRoute and WritPath_CurrentRoute()
  if not route then return 0, 0 end
  local n, most = 0, 0
  for i = (WritPathNav and WritPathNav.step) or 1, #route do
    local d = route[i].done
    if d and d.mail and not (WritPathNav.manual or {})[i] then
      n = n + 1
      local slots = 0
      for _, e in ipairs(d.mail) do slots = slots + 1 + (e.req and math.ceil((e.n or 1) / Stack(e.req)) or 0) end
      most = math.max(most, slots)
    end
  end
  return n, most
end
local regroupFree, regroupAt = nil, 0
local function Regroup()
  if not (WritPath_RouteActive and WritPath_RouteActive() and WritPath_RerouteNow) then return end
  if isOpen or job or (InCombatLockdown and InCombatLockdown()) or (UnitOnTaxi and UnitOnTaxi("player")) then return end
  if WritPathNav and WritPathNav.noMailStops then return end
  local free = Free()
  if not free or GetTime() - regroupAt < 30 then return end
  if regroupFree and free - regroupFree < REGROUP then return end   -- tried with about this much room already
  local n, most = M.StopsAhead()
  if n < 2 or free - RESERVE < most + 2 then return end
  regroupFree, regroupAt = free, GetTime()
  Print(("%d bag slots free: the mailbox stops ahead are laid out again to take more at a time."):format(free))
  WritPath_RerouteNow("more bag room")
end
M.Regroup = Regroup   -- for tests
function M.ResetRegroup() regroupFree, regroupAt = nil, 0 end   -- for tests
local regroupSoon = false
local function RegroupSoon()
  if regroupSoon then return end
  regroupSoon = true
  C_Timer.After(3, function() regroupSoon = false; Regroup() end)
end

local f, acc = CreateFrame("Frame"), 0
for _, e in ipairs({ "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "BAG_UPDATE_DELAYED", "MAIL_FAILED",
                     "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do pcall(f.RegisterEvent, f, e) end
-- the game ending the mailbox interaction counts as closing it too: a UI suite with its own mail window can keep
-- MAIL_CLOSED from coming, and the Collect button stayed on screen after you walked off (1.23.12)
local MAILBOX = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo
f:SetScript("OnEvent", WritPath_Timed("mailbox", function(_, event, a1)
  if event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
    if not (isOpen and MAILBOX and a1 == MAILBOX) then return end
    event = "MAIL_CLOSED"
  end
  if event == "MAIL_SHOW" then isOpen = true; LearnBox(); M.Read(); Update()
    -- once more a moment later: a UI suite may move the mail window away after the game shows it
    if C_Timer then C_Timer.After(0.3, function() if isOpen then Update() end end) end
  elseif event == "MAIL_CLOSED" then isOpen = false; if job then Stop("Mailbox closed: collecting stopped.") end; Update(); RegroupSoon()
  elseif event == "MAIL_INBOX_UPDATE" then if isOpen then M.Read(); Update() end
  elseif event == "MAIL_FAILED" then if job and job.id then Stop("The mailbox refused: collecting stopped.") end
  elseif isOpen then Update()
  elseif event == "BAG_UPDATE_DELAYED" then RegroupSoon() end
end))
f:SetScript("OnUpdate", WritPath_Timed("mailbox collecting", function(_, e)
  if not job then return end
  acc = acc + e
  if acc < 0.25 then return end
  acc = 0
  Step()
end))
