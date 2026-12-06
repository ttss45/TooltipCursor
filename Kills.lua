-- Tooltip Cursor: a small kill counter. Counts the mobs you and your group kill, per kind of mob,
-- and adds "Kill Count:  42 kills" to the mob's tooltip.
--
-- The combat log is closed to addons on this client, so kills come from the PARTY_KILL event
-- (attacker GUID, target GUID), which fires when you, your pet or a group member kills a unit.
-- Inside instances the game hides which mob it was (the GUID is a secret value), so those kills
-- can't be counted; world kills count normally.
local _, ns = ...
local Kills = {}
ns.Kills = Kills

local LABEL = { 1.0, 0.82, 0.0 }

-- Midnight-era clients can hand addons "secret" values. Never store or compare them.
local function safe(v)
    if v == nil then return false end
    if issecretvalue and issecretvalue(v) then return false end
    return true
end

local function number(n)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

local function kills(n)
    return number(n) .. (n == 1 and " kill" or " kills")
end

-- "Creature-0-1465-0-2105-448-000043F59F" -> 448. Only creatures (and vehicles) have a kind to count.
function Kills.NpcID(guid)
    if not safe(guid) or type(guid) ~= "string" then return end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

local function db()
    TooltipCursorDB = type(TooltipCursorDB) == "table" and TooltipCursorDB or {}
    TooltipCursorDB.kills = TooltipCursorDB.kills or {} -- [npcID] = how many killed on this account
    return TooltipCursorDB.kills
end

function Kills:Count(npcID)
    local k = npcID and TooltipCursorDB and TooltipCursorDB.kills
    return k and k[npcID] or 0
end

-- GUIDs of you, your pet and your group.
local GROUP_UNITS = { "player", "pet" }
for i = 1, 4 do GROUP_UNITS[#GROUP_UNITS + 1] = "party" .. i; GROUP_UNITS[#GROUP_UNITS + 1] = "partypet" .. i end
for i = 1, 40 do GROUP_UNITS[#GROUP_UNITS + 1] = "raid" .. i; GROUP_UNITS[#GROUP_UNITS + 1] = "raidpet" .. i end

local function isOurs(guid)
    if not safe(guid) then return false end
    for _, unit in ipairs(GROUP_UNITS) do
        local g = UnitGUID(unit)
        if safe(g) and g == guid then return true end
    end
    return false
end

-- The same corpse is only counted once, even if the event comes twice.
local seen, seenN = {}, 0

function Kills:OnKill(attacker, target)
    local id = Kills.NpcID(target)
    if not id or not isOurs(attacker) then return end
    if seen[target] then return end
    seen[target] = true
    seenN = seenN + 1
    if seenN > 500 then seen, seenN = { [target] = true }, 1 end
    local k = db()
    k[id] = (k[id] or 0) + 1
    self.session = (self.session or 0) + 1
end

local function addLines(tooltip, data)
    local guid = data and data.guid
    if not safe(guid) then
        local _, unit = tooltip:GetUnit()
        guid = safe(unit) and unit and UnitGUID(unit)
    end
    local n = Kills:Count(Kills.NpcID(guid))
    if n > 0 then
        tooltip:AddDoubleLine("Kill Count:", kills(n), LABEL[1], LABEL[2], LABEL[3], 1, 1, 1)
    end
end

-- One line for the minimap button's tooltip.
function ns.KillSummary()
    if Kills.listening == false then return "Kill counter: not available in this game client" end
    local total = 0
    for _, n in pairs(TooltipCursorDB and TooltipCursorDB.kills or {}) do total = total + n end
    return "Kill counter: " .. kills(total) .. " (" .. number(Kills.session or 0) .. " this session)"
end

-- Kills counted while the counter lived in Forever Ledger move over once, the first time.
local function moveFromForeverLedger()
    local old = type(ForeverLedgerDB) == "table" and ForeverLedgerDB.kills
    if type(old) ~= "table" then return end
    local k = db()
    for id, n in pairs(old) do
        if type(id) == "number" and type(n) == "number" then k[id] = (k[id] or 0) + n end
    end
    ForeverLedgerDB.kills = nil
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PARTY_KILL" then
        local ok, err = pcall(Kills.OnKill, Kills, ...)
        if not ok then geterrorhandler()(err) end
    elseif event == "PLAYER_LOGIN" then
        db()
        pcall(moveFromForeverLedger)
    end
end)
frame:RegisterEvent("PLAYER_LOGIN")
Kills.listening = pcall(frame.RegisterEvent, frame, "PARTY_KILL") -- missing on clients without it

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
    and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, data)
        if tooltip ~= GameTooltip then return end
        local ok, err = pcall(addLines, tooltip, data)
        if not ok then geterrorhandler()(err) end
    end)
end
