-- WritPath money: logs each writ turn-in with what it cost and what its Coin Pouch paid.
-- A pouch is matched to money when a Coin Pouch leaves your bags and your gold goes up
-- within a few seconds of it. The payout goes to the oldest unpaid turn-in of that tier.
-- the header's money button prints the log

-- what each writ cost you (writ + item, Auctionator scan 2026-11-14 16:43), in copper
local WRITS = {
  [94288] = { "Mithril Frag Bomb", "Expert", 5869 },
  [94290] = { "Mechanical Repair Kit", "Expert", 7032 },
  [94259] = { "Nature Protection Potion", "Expert", 7210 },
  [94265] = { "Goblin Rocket Fuel", "Expert", 7868 },
  [94283] = { "Goblin Land Mine", "Expert", 8190 },
  [94286] = { "Flash Bomb", "Expert", 8214 },
  [94263] = { "Fire Protection Potion", "Expert", 8300 },
  [94275] = { "Solid Sharpening Stone", "Expert", 8336 },
  [94256] = { "Frost Protection Potion", "Expert", 7700 },   -- scan 2026-11-14 18:23
}
local POUCHES = { [284584] = "Journeyman", [284585] = "Expert", [284586] = "Artisan" }
-- (1.23.9) the most a pouch pays (the one-time patch: up to 1g / 2g 50s / 6g). More gold than that within seconds
-- of a pouch is something else (an auction sale taken from the mail, say), not its payout.
WritPath_POUCH_MAX = { Journeyman = 10000, Expert = 25000, Artisan = 60000 }

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99WritPath|r " .. msg) end

local function Coins(c, signed)
  local neg = c < 0; c = math.abs(math.floor(c + 0.5))
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local t = {}
  if g > 0 then t[#t + 1] = g .. "g" end
  if s > 0 or g > 0 then t[#t + 1] = s .. "s" end
  t[#t + 1] = k .. "c"
  local str = table.concat(t, " ")
  if signed then return (neg and "|cFFFF5722-" or "|cFF00FF25+") .. str .. "|r" end
  return (neg and "-" or "") .. str
end

local function Count(id) return WritPath_BagCount(id) end   -- in your bags, not worn (WritPath.lua)

local function Totals()
  local got, spent, unpaid = 0, 0, 0
  for _, e in ipairs(WritPathMoney.log) do
    got = got + (e.paid or 0) + (e.questMoney or 0)
    spent = spent + (e.cost or 0)
    if e.turnedIn and not e.paid then unpaid = unpaid + 1 end
  end
  return got, spent, got - spent, unpaid
end

-- the plan you're running: what it cost when you started it (writs and items to buy; your own writs count
-- as nothing) against the pouches from its turn-ins so far. WritPathMoney.session is set by Start route.
local REP = setmetatable({}, { __index = function(_, tier) return WritPath_RepFor(tier) end })   -- with your rep bonuses
local atAH = false   -- the auction house is open
local function SessionTotals()
  local s = WritPathMoney.session
  if not s then return nil end
  local got, unpaid, handedCost, handed = 0, 0, 0, 0
  for _, e in ipairs(WritPathMoney.log) do
    if (e.t or 0) >= s.start and e.turnedIn then
      got = got + (e.paid or 0) + (e.questMoney or 0)
      if not e.paid then unpaid = unpaid + 1 end
      handedCost, handed = handedCost + (e.cost or 0), handed + 1
    end
  end
  -- Before you've bought anything, the cost is the plan's estimate. Once you have: at the auction house it's
  -- what you've paid plus the planned price of what's still on the list; when you leave, it's just what you
  -- paid (whatever you didn't buy costs nothing), and buying more later adds to it.
  -- A finished route WritPath never saw you buy for: the planned price of the writs you handed in.
  local cost, rem = s.cost or 0, 0
  local active = WritPath_RouteActive and WritPath_RouteActive()
  if s.spent then
    rem = active and WritPath_ShopRemaining and WritPath_ShopRemaining() or 0
    cost = atAH and (s.spent + rem) or s.spent
  elseif not active then
    cost = handed > 0 and handedCost or 0
  end
  return got, cost, got - cost, unpaid, (s.spent or not active) and (s.cost or 0) or nil, rem
end

---------------------------------------------------------------- footer under the guide window
local guide = WritPathGuide
local footer = CreateFrame("Frame", nil, guide, "BackdropTemplate")
footer:SetHeight(22)
footer:SetPoint("TOPLEFT", guide, "BOTTOMLEFT", 0, 2); footer:SetPoint("TOPRIGHT", guide, "BOTTOMRIGHT", 0, 2)
footer:SetBackdrop({ bgFile = "Interface/BUTTONS/WHITE8X8", edgeFile = "Interface/BUTTONS/WHITE8X8", edgeSize = 1,
                     insets = { left = 1, right = 1, top = 1, bottom = 1 } })
footer:SetBackdropColor(0.11, 0.10, 0.09, 1); footer:SetBackdropBorderColor(0, 0, 0, 1)
if EllesmereUI and EllesmereUI.RegisterSkin then EllesmereUI.RegisterSkin("WritPathMoney", function(S) S.Panel(footer, { inset = true }) end) end
-- one text that wraps to the footer's width; the footer grows to fit, so nothing is ever cut off
local ftext = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
ftext:SetJustifyH("LEFT"); ftext:SetJustifyV("TOP"); ftext:SetWordWrap(true); ftext:SetSpacing(2)
ftext:SetPoint("TOPLEFT", 8, -6); ftext:SetPoint("RIGHT", footer, "RIGHT", -8, 0)
WritPath_FooterText = ftext   -- Nav.lua gives it the EllesmereUI font

-- rep from the writs handed in since this plan started (the guide's last line)
function WritPath_SessionRep()
  local s = WritPathMoney and WritPathMoney.session
  if not s then return nil end
  local rep = 0
  for _, e in ipairs(WritPathMoney.log) do
    if (e.t or 0) >= s.start and e.turnedIn then rep = rep + (REP[e.tier] or 0) end
  end
  return rep
end

local function Update()
  local got, cost, net, unpaid, planned, rem = SessionTotals()
  -- (1.23.9) a pouch that isn't in your bags isn't waiting to be opened, whatever the log matched
  if unpaid and unpaid > 0 then
    local inBags = 0
    for id in pairs(POUCHES) do inBags = inBags + Count(id) end
    unpaid = math.min(unpaid, inBags)
  end
  if not got then
    ftext:SetText("|cFFAAAAAANo plan running. Start one from the planner to track its cost and pouches here.|r")
  else
    local extra = ""
    if planned then
      extra = (" |cFFAAAAAA(planned %s%s)|r"):format(Coins(planned), (rem or 0) > 0 and (", ~" .. Coins(rem) .. " still to buy") or "")
    end
    ftext:SetText(("|TInterface/MONEYFRAME/UI-GoldIcon:0|t This plan: cost %s%s |cFFAAAAAA·|r pouches %s |cFFAAAAAA·|r net %s%s"):format(
      Coins(cost), extra, Coins(got), Coins(net, true),
      unpaid > 0 and ("\n|cFFFCDC00" .. unpaid .. (unpaid == 1 and " pouch" or " pouches") .. " not opened yet|r") or ""))
  end
  ftext:SetWidth(math.max(100, (footer:GetWidth() or 300) - 16))
  footer:SetHeight(ftext:GetStringHeight() + 14)
end
footer:SetScript("OnSizeChanged", function() Update() end)

WritPath_SessionTotals = SessionTotals   -- for the test harness
WritPath_MoneyUpdate = function() Update() end   -- the buyer calls this after each purchase

-- Start route opens a session with the plan's cost; clearing the plan closes it
-- Planning again for a bigger target used to start a new money session, forgetting what was bought for the plan
-- before (fixed in 1.11.2). Once, at login: purchases from the 6 hours before the session started are put back into
-- it, when no writ was handed in between (so they were for the same trip, not an earlier one).
function WritPath_MoneyRestore()
  local s = WritPathMoney and WritPathMoney.session
  if not s or s.restored then return end
  s.restored = true
  local first, sum, n = s.start, 0, 0
  for _, p in pairs(WritPathNav and WritPathNav.paidFor or {}) do
    if p.t and p.t < s.start and p.t >= s.start - 6 * 3600 and (p.paid or 0) > 0 then
      sum, n = sum + p.paid, n + 1
      if p.t < first then first = p.t end
    end
  end
  if n == 0 then return end
  for _, e in ipairs(WritPathMoney.log or {}) do
    if e.turnedIn and (e.t or 0) >= first and (e.t or 0) < s.start then return end   -- an earlier trip: leave it
  end
  s.spent, s.cost, s.start = (s.spent or 0) + sum, (s.cost or 0) + sum, first - 1
  Update()
  Print(("Restored %d purchases (%s) to this plan's money; it now starts at %s."):format(n, Coins(sum), date and date("%H:%M", first) or "the first of them"))
end

function WritPath_StartMoneySession(cost, rep)
  WritPathMoney.session = cost and { start = time(), cost = cost, rep = rep } or nil
  Update()
end

---------------------------------------------------------------- matching pouches to money
local lastMoney, counts = 0, {}
-- (1.23.9) queues: several pouches opened in a row each get their own payout (one waiting pouch and one waiting gain
-- lost all but the last, and those hand-ins showed as "not opened" for good)
local pouchQ, gainQ = {}, {}   -- { tier, t } and { amount, t }, waiting to be paired, oldest first

local function Record(tier, amount)
  local entry
  for _, e in ipairs(WritPathMoney.log) do
    if e.turnedIn and not e.paid and e.tier == tier then entry = e; break end
  end
  if not entry then   -- a pouch from a turn-in made before tracking started
    entry = { name = "Earlier " .. tier .. " writ", tier = tier, turnedIn = true, t = time() }
    table.insert(WritPathMoney.log, entry)
  end
  entry.paid = amount
  local _, _, net = SessionTotals()
  Print(("Coin Pouch: %s for %s.%s"):format(Coins(amount), entry.name,
    net and (" This plan's net so far: " .. Coins(net, true)) or ""))
  Update()
end

local function TryMatch()
  local now = GetTime()
  while pouchQ[1] and now - pouchQ[1].t > 10 do table.remove(pouchQ, 1) end
  while gainQ[1] and now - gainQ[1].t > 10 do table.remove(gainQ, 1) end
  while pouchQ[1] and gainQ[1] do
    local pouch, gain = pouchQ[1], gainQ[1]
    -- money right after the pouch left the bags, or just before (the two events can come in either order)
    if gain.amount > (WritPath_POUCH_MAX[pouch.tier] or math.huge) then table.remove(gainQ, 1)   -- too much: not a pouch
    elseif (gain.t >= pouch.t and gain.t - pouch.t <= 10) or (pouch.t > gain.t and pouch.t - gain.t <= 2) then
      table.remove(pouchQ, 1); table.remove(gainQ, 1)
      Record(pouch.tier, gain.amount)
    elseif gain.t < pouch.t then table.remove(gainQ, 1)   -- money from something else, before the pouch
    else table.remove(pouchQ, 1) end
  end
end
WritPath_MoneyInternals = { TryMatch = TryMatch, Pouches = pouchQ, Gains = gainQ }   -- for tests

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("QUEST_TURNED_IN")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_MONEY")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:SetScript("OnEvent", WritPath_Timed("money events", function(_, event, a1, _, a3)
  if event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_CLOSED" then
    atAH = event == "AUCTION_HOUSE_SHOW"; Update(); return
  end
  if event == "PLAYER_LOGIN" then
    C_Timer.After(3, WritPath_MoneyRestore)
    if not WritPathMoney then
      -- seeded with what was known before tracking: Mithril Frag Bomb's pouch paid 80s
      WritPathMoney = { log = { { q = 94288, name = "Mithril Frag Bomb", tier = "Expert", cost = 5869,
                                  turnedIn = true, paid = 8000, t = time() } } }
    end
    -- payouts reported by hand before tracking ran (2026-11-14); added once each
    for _, m in ipairs({ { 94265, 6800 }, { 94286, 6800 } }) do
      local have = false
      for _, e in ipairs(WritPathMoney.log) do if e.q == m[1] then have = true end end
      if not have then
        local w = WRITS[m[1]]
        table.insert(WritPathMoney.log, { q = m[1], name = w[1], tier = w[2], cost = w[3],
                                          turnedIn = true, paid = m[2], t = time() })
      end
    end
    -- 1.23.0: writs went one-time and their pouches pay more; the planner's pouch estimate counts only pouches from
    -- writs handed in from the first login with this version on
    WritPathMoney.oneTimeSince = WritPathMoney.oneTimeSince or time()
    -- (1.23.9) payouts logged before the cap that are more than a pouch pays: other gold, matched by mistake
    local cleared = 0
    for _, e in ipairs(WritPathMoney.log) do
      local max = WritPath_POUCH_MAX[e.tier]
      if e.paid and max and e.paid > max then e.notPouch, e.paid = e.paid, nil; cleared = cleared + 1 end
    end
    if cleared > 0 then Print(("Cleared %d pouch payout%s that %s more than a pouch pays (other gold taken at the same moment)."):format(cleared, cleared == 1 and "" or "s", cleared == 1 and "was" or "were")) end
    lastMoney = GetMoney()
    for id in pairs(POUCHES) do counts[id] = Count(id) end
    Update()

  elseif event == "QUEST_TURNED_IN" then
    local qid, money = a1, a3
    -- what this writ cost: the writ and its item, from what you paid (or today's price where WritPath
    -- didn't see the purchase); the old fixed table only for a writ the planner doesn't know
    local w
    if WritPath_WritByQuest then
      local nm, tier, cost, writ, item, est = WritPath_WritByQuest(qid)
      if nm then w = { nm, tier, cost, writ, item, est } end
    end
    w = w or WRITS[qid]
    local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(qid)
    if w or (title and title:find("Craftsman's Writ")) then
      table.insert(WritPathMoney.log, {
        q = qid, name = w and w[1] or title:gsub("Craftsman's Writ: ", ""), tier = w and w[2] or "Expert",
        cost = w and w[3], writCost = w and w[4], itemCost = w and w[5], est = w and w[6] or nil, turnedIn = true, questMoney = (money or 0) > 0 and money or nil, t = time() })
      Update()
    end

  elseif event == "BAG_UPDATE_DELAYED" then
    for id, tier in pairs(POUCHES) do
      local c = Count(id)
      for _ = 1, (counts[id] or 0) - c do pouchQ[#pouchQ + 1] = { tier = tier, t = GetTime() } end
      counts[id] = c
    end
    TryMatch()

  elseif event == "PLAYER_MONEY" then
    local m = GetMoney()
    if m > lastMoney then gainQ[#gainQ + 1] = { amount = m - lastMoney, t = GetTime() } end
    lastMoney = m
    TryMatch()
  end
end))

function WritPath_MoneyReport()
  Print("Writ report:")
  for _, e in ipairs(WritPathMoney.log) do
    local paid = e.paid and Coins(e.paid) or "|cFFFCDC00not opened|r"
    local cost = e.cost and Coins(e.cost) or "?"
    if e.cost and (e.writCost or e.itemCost) then
      cost = cost .. (" |cFFAAAAAA(writ %s + item %s%s)|r"):format(Coins(e.writCost or 0), Coins(e.itemCost or 0), e.est and ", partly today's price" or "")
    end
    local net = (e.paid and e.cost) and ("  net " .. Coins(e.paid + (e.questMoney or 0) - e.cost, true)) or ""
    Print(("  %s (%s): cost %s, pouch %s%s"):format(e.name, e.tier, cost, paid, net))
  end
  local got, spent, net = Totals()
  -- lifetime: every writ hand-in WritPath has seen, and the rep it earned
  local n, rep = 0, 0
  for _, e in ipairs(WritPathMoney.log) do if e.turnedIn then n, rep = n + 1, rep + (REP[e.tier] or 0) end end
  local per = rep > 0 and (" (%s%.1fc per rep)"):format(net >= 0 and "+" or "", net / rep) or ""
  Print(("Total: %d writs, |cFF00FF25%d rep|r · pouches %s, spent %s, net %s%s"):format(n, rep, Coins(got), Coins(spent), Coins(net, true), per))
end
