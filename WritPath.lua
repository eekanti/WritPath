-- WritPath: finds the map pin for every Craftsman's Writ quest in the log.
-- /writs prints them and saves them to WritPathDB (written to disk on /reload).

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99WritPath|r " .. msg) end

-- The game can hand an addon a "secret" value (a speed, a level, a reaction) that may not be compared, added or
-- tested; touching one is an error. WritPath_Open(fn, ...) calls fn and gives back its first result, or nil when
-- that result is secret (or fn is missing), so callers treat it as "not known".
function WritPath_Open(fn, ...)
  if type(fn) ~= "function" then return nil end
  local v = fn(...)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
-- WritPath_Timed(name, fn) is a hook for a CPU meter used while developing WritPath; it never ships. Without the
-- meter, it hands fn back unchanged, so the release build runs exactly as before.
WritPath_Timed = WritPath_Timed or function(_, fn) return fn end

-- rep a writ gives, by tier, with your bonuses (1.22.8): Diplomat, a WoW: Forever legacy talent (2% a rank, read from
-- its text), and the human racial Diplomacy (10%). Kept for 30 s: the planner asks for it in its inner loops.
-- 1.23.0: WoW: Forever made writs one-time quests (each writ once, ever), raised their rep (was 75 / 125 / 200) and
-- gave Expert and Artisan writs a level requirement.
local WRIT_REP = { Journeyman = 175, Expert = 225, Artisan = 300 }
local WRIT_LEVEL = { Expert = 20, Artisan = 35 }
local DIPLOMAT, DIPLOMACY = 1225485, 20599
local repMult, repAt = nil, -100
function WritPath_RepBonus()
  local now = GetTime and GetTime() or 0
  if repMult and now - repAt < 30 then return repMult end
  local function knows(id) return (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id)) or false end
  local pct, sure = 0, true
  if knows(DIPLOMAT) then
    local d = WritPath_Open(C_Spell and C_Spell.GetSpellDescription, DIPLOMAT)   -- nil until the game has loaded it
    local n = type(d) == "string" and tonumber(d:match("by (%d+)%%")) or nil
    pct, sure = pct + (n or 10), n ~= nil   -- not loaded yet: full rank, asked again next time
  end
  if knows(DIPLOMACY) then pct = pct + 10 end
  repMult, repAt = 1 + pct / 100, sure and now or -100
  return repMult
end
function WritPath_RepFor(tier)
  local r = WRIT_REP[tier]
  return r and math.floor(r * WritPath_RepBonus()) or nil
end
-- the level a writ of this tier needs, when you're below it (nil: you can hand it in)
function WritPath_TooLow(tier)
  local need = WRIT_LEVEL[tier]
  local lvl = UnitLevel and UnitLevel("player") or 0
  return need and (lvl or 0) > 0 and lvl < need and need or nil
end
-- each writ once, ever: how many of each tier you've handed in, out of how many, and the rep the rest would give
local TIERS = { "Journeyman", "Expert", "Artisan" }
function WritPath_WritsDone()
  local by, left = {}, {}
  for _, t in ipairs(TIERS) do by[t] = { done = 0, total = 0, rep = 0 } end
  for id, w in pairs(WritPath_Writs or {}) do
    local b = by[w.tier]
    if b then
      b.total = b.total + 1
      if C_QuestLog.IsQuestFlaggedCompleted(w.q) then b.done = b.done + 1
      else b.rep = b.rep + (WritPath_RepFor(w.tier) or 0); left[#left + 1] = id end
    end
  end
  table.sort(left, function(x, y) return (WritPath_Writs[x].name or "") < (WritPath_Writs[y].name or "") end)
  return by, left, TIERS
end
-- one line: "Writs done: Journeyman 10/45 · Expert 23/60 · Artisan 5/45 · 12,400 rep left"
function WritPath_WritsDoneLine()
  local by, _, tiers = WritPath_WritsDone()
  local parts, rep = {}, 0
  for _, t in ipairs(tiers) do
    parts[#parts + 1] = ("%s %d/%d"):format(t, by[t].done, by[t].total); rep = rep + by[t].rep
  end
  local r = tostring(rep):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
  return ("Writs done: %s · %s rep left"):format(table.concat(parts, " · "), r)
end
-- /writs done: the count, then the writs you haven't handed in yet, by tier
function WritPath_PrintWritsDone()
  local P = function(m) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99WritPath|r " .. m) end
  P(WritPath_WritsDoneLine() .. " (each writ can be handed in once).")
  local by, left, tiers = WritPath_WritsDone()
  for _, t in ipairs(tiers) do
    local names = {}
    for _, id in ipairs(left) do if WritPath_Writs[id].tier == t then names[#names + 1] = WritPath_Writs[id].name end end
    if #names > 0 then
      local low = WritPath_TooLow(t)
      P(("|cFFFFD100%s|r, %d left%s: %s"):format(t, #names, low and (" |cFFAAAAAA(needs level " .. low .. ")|r") or "", table.concat(names, ", ")))
    end
  end
end

-- (1.23.12) is a stock window WritPath sits beside (the mailbox, the auction house) really on screen? UI suites like
-- Daylight UI keep it open but move it off the screen (or make it see-through) and show their own window instead;
-- docked to it, WritPath's button and panels went off the screen with it. Most of it in view, and not see-through.
function WritPath_OnScreen(f)
  if not (f and f.IsShown and f:IsShown() and f.GetLeft) then return false end
  if f.GetEffectiveAlpha and (f:GetEffectiveAlpha() or 1) < 0.05 then return false end
  local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
  if not (l and r and t and b) or r - l < 1 or t - b < 1 then return false end
  local s = (f.GetEffectiveScale and f:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
  local W, H = UIParent:GetWidth(), UIParent:GetHeight()
  local w = math.min(r * s, W) - math.max(l * s, 0)
  local h = math.min(t * s, H) - math.max(b * s, 0)
  return w >= 0.6 * (r - l) * s and h >= 0.6 * (t - b) * s
end

-- a writ's item tooltip: a red line at the bottom when you've already handed that writ in (each writ once, ever)
function WritPath_WritTooltip(tip, id)
  local w = id and WritPath_Writs and WritPath_Writs[id]
  if w and w.q and C_QuestLog.IsQuestFlaggedCompleted(w.q) then
    tip:AddLine("This writ has been completed", 1, 0.2, 0.2); tip:Show()
  end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data)
    local id = data and data.id
    if issecretvalue and issecretvalue(id) then return end
    if tip and tip.AddLine then WritPath_WritTooltip(tip, id) end
  end)
elseif GameTooltip and GameTooltip.HookScript then
  local function OnItem(tip)
    local link = tip.GetItem and select(2, tip:GetItem())
    WritPath_WritTooltip(tip, link and tonumber(link:match("item:(%d+)")))
  end
  for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do if tip then tip:HookScript("OnTooltipSetItem", OnItem) end end
end

-- an event's text, or nil when the game hid it as a secret (a chat line can be; comparing or matching one errors)
function WritPath_Text(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return type(v) == "string" and v or nil
end

---------------------------------------------------------------- what's in your bags
-- How many of an item are IN your bags: not what you're wearing, and not the bags themselves (a quiver or ammo
-- pouch is a bag in a bag slot, and the game's item count includes it). Read once per bag change, then looked up.
local bagCounts
local function ReadBags()
  local C = C_Container
  local numSlots = (C and C.GetContainerNumSlots) or GetContainerNumSlots
  local itemID = (C and C.GetContainerItemID) or GetContainerItemID
  local info = (C and C.GetContainerItemInfo) or GetContainerItemInfo
  if not (numSlots and itemID and info) then return nil end
  local t = {}
  local last = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
  for bag = 0, last do
    for slot = 1, numSlots(bag) or 0 do
      local id = itemID(bag, slot)
      if id then
        local i = info(bag, slot)
        local n = type(i) == "table" and i.stackCount or select(2, info(bag, slot)) or 1
        t[id] = (t[id] or 0) + (n or 1)
      end
    end
  end
  return t
end
function WritPath_BagCount(id)
  if not id then return 0 end
  if not bagCounts then bagCounts = ReadBags() end
  if bagCounts then return bagCounts[id] or 0 end
  -- no bag API (never on a real client): the game's own count
  if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
  return GetItemCount and GetItemCount(id) or 0
end
local bagWatch = CreateFrame("Frame")
for _, e in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" }) do
  bagWatch:RegisterEvent(e)
end
bagWatch:SetScript("OnEvent", function() bagCounts = nil end)

local function WritQuests()
  local out = {}
  if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader and info.title and info.title:find("Craftsman's Writ") then
        out[info.questID] = info.title
      end
    end
  elseif GetNumQuestLogEntries then
    for i = 1, GetNumQuestLogEntries() do
      local title, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(i)
      if title and not isHeader and title:find("Craftsman's Writ") then out[questID] = title end
    end
  end
  return out
end

local function MapName(mapID)
  local info = mapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  return info and info.name or ("map " .. tostring(mapID))
end

local function Locate(quests)
  local found = {}
  -- 1) the waypoint API, where the client has it
  if C_QuestLog and C_QuestLog.GetNextWaypoint then
    for qid in pairs(quests) do
      local ok, mapID, x, y = pcall(C_QuestLog.GetNextWaypoint, qid)
      if ok and mapID and x then found[qid] = { mapID = mapID, x = x, y = y, how = "waypoint" } end
    end
  end
  -- 2) scan every zone map for the quest's pin
  if C_QuestLog and C_QuestLog.GetQuestsOnMap then
    for mapID = 1, 5000 do
      local ok, pins = pcall(C_QuestLog.GetQuestsOnMap, mapID)
      if ok and pins then
        for _, p in ipairs(pins) do
          if quests[p.questID] and p.x then
            local info = C_Map.GetMapInfo(mapID)
            WritPathAll = WritPathAll or {}
            WritPathAll[p.questID] = WritPathAll[p.questID] or {}
            table.insert(WritPathAll[p.questID], { mapID = mapID, name = info and info.name,
              mapType = info and info.mapType, parent = info and info.parentMapID,
              x = math.floor(p.x * 1000 + 0.5) / 10, y = math.floor(p.y * 1000 + 0.5) / 10 })
            local isZone = info and Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Zone
            local cur = found[p.questID]
            if not cur or (isZone and not cur.zone) then
              found[p.questID] = { mapID = mapID, x = p.x, y = p.y, how = "map pin", zone = isZone or nil }
            end
          end
        end
      end
    end
  end
  -- 3) the quest's own map, as a last resort
  if GetQuestUiMapID then
    for qid in pairs(quests) do
      if not found[qid] then
        local ok, mapID = pcall(GetQuestUiMapID, qid)
        if ok and mapID and mapID > 0 then found[qid] = { mapID = mapID, how = "quest map only" } end
      end
    end
  end
  return found
end

local function Run()
  local quests = WritQuests()
  WritPathAll = {}
  local found = Locate(quests)
  WritPathDB = { time = time(), writs = {}, all = WritPathAll }
  local pmap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local ppos = pmap and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(pmap, "player")
  WritPathDB.player = { mapID = pmap, zone = MapName(pmap), x = ppos and ppos.x and ppos.x * 100, y = ppos and ppos.y and ppos.y * 100 }
  local n = 0
  for qid, title in pairs(quests) do
    n = n + 1
    local f = found[qid]
    local row = { questID = qid, title = title }
    if f then
      row.mapID, row.zone, row.how = f.mapID, MapName(f.mapID), f.how
      if f.x then row.x, row.y = math.floor(f.x * 1000 + 0.5) / 10, math.floor(f.y * 1000 + 0.5) / 10 end
      Print(("%s: %s %s (%s)"):format((title:gsub("Craftsman's Writ: ", "")), row.zone,
        row.x and ("%.1f, %.1f"):format(row.x, row.y) or "", f.how))
    else
      Print(title .. ": no location found")
    end
    table.insert(WritPathDB.writs, row)
  end
  if n == 0 then Print("No Craftsman's Writ quests in your log. Right-click each writ to accept it first.")
  else Print(n .. " writs. Type /reload so I can read them.") end
end

WritPath_Scan = Run   -- reads the map pins of accepted writs (done by itself as you accept them)

---------------------------------------------------------------- a newer WritPath is out
-- WritPath users tell each other which version they have: hidden addon messages to your guild, your group and
-- your online friends, at login and when your group changes. Someone with a newer version means there's an
-- update: a line in chat says so (once a session, and again at each login until you have it).
local PREFIX = "WritPath"
-- the version, kept here as well as in WritPath.toc: the game reads the .toc only when it starts, so after an
-- update and a /reload the .toc's number is still the old one (the release check makes sure the two match)
WritPath_VERSION = "1.23.12"
local MINE = WritPath_VERSION
local function Parts(v) local t = {}; for n in tostring(v):gmatch("%d+") do t[#t + 1] = tonumber(n) end; return t end
local function Newer(a, b)   -- is version a newer than version b?
  local x, y = Parts(a), Parts(b)
  for i = 1, math.max(#x, #y) do
    local p, q = x[i] or 0, y[i] or 0
    if p ~= q then return p > q end
  end
  return false
end
local told = {}
local function Notice(v)
  if told[v] then return end
  told[v] = true
  -- one quiet line in chat, the way addons usually say it
  Print(("A newer version (%s) is available. You have %s."):format(v, MINE))
end
local function Seen(v)
  if not (v and Newer(v, MINE)) then return end
  WritPathNav = WritPathNav or {}
  if not WritPathNav.latest or Newer(v, WritPathNav.latest) then WritPathNav.latest = v end
  Notice(WritPathNav.latest)
end
local function Send(dist, target)
  if dist == "WHISPER" and WritPath_NoteWhisper then WritPath_NoteWhisper(target) end   -- its "no player named" line is hidden
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, "V:" .. MINE, dist, target) end
end
local function ToGroup()
  if IsInRaid and IsInRaid() then Send("RAID") elseif IsInGroup and IsInGroup() then Send("PARTY") end
end
local function Announce()
  if IsInGuild and IsInGuild() then Send("GUILD") end
  ToGroup()
  if C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex then
    for i = 1, C_FriendList.GetNumFriends() do
      local f = C_FriendList.GetFriendInfoByIndex(i)
      if f and f.connected and f.name then Send("WHISPER", f.name) end
    end
  end
end
local replied, lastGroup = {}, 0
local ver = CreateFrame("Frame")
ver:RegisterEvent("PLAYER_LOGIN")
ver:RegisterEvent("CHAT_MSG_ADDON")
ver:RegisterEvent("GROUP_ROSTER_UPDATE")
ver:SetScript("OnEvent", WritPath_Timed("version check", function(_, event, prefix, msg, _, sender)
  if event == "PLAYER_LOGIN" then
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
    -- one line at every login and /reload: which version is running
    C_Timer.After(2, function() Print("v" .. MINE .. " |cFFAAAAAA· /writs help|r") end)
    C_Timer.After(15, Announce)
    -- heard about a newer version before and still don't have it
    if WritPathNav and WritPathNav.latest and Newer(WritPathNav.latest, MINE) then
      local v = WritPathNav.latest
      C_Timer.After(8, function() Notice(v) end)
    end
  elseif event == "GROUP_ROSTER_UPDATE" then
    if GetTime() - lastGroup > 60 then lastGroup = GetTime(); C_Timer.After(5, ToGroup) end
  elseif event == "CHAT_MSG_ADDON" and WritPath_Text(prefix) and WritPath_Text(msg) and WritPath_Text(sender) and prefix == PREFIX then
    local v = msg:match("^V:(.+)$")
    if not v then return end
    local who = Ambiguate and Ambiguate(sender or "", "none") or sender
    if who == UnitName("player") then return end
    Seen(v)
    -- they're behind: tell them (once a minute at most per player)
    if Newer(MINE, v) and who and (not replied[who] or GetTime() - replied[who] > 60) then
      replied[who] = GetTime()
      Send("WHISPER", who)
    end
  end
end))
WritPath_Version = { Mine = MINE, Newer = Newer }   -- for tests
