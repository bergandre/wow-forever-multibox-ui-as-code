

console = { }
function console:log(message)
    if XToLevel and XToLevel.Messages and XToLevel.Messages.Debug then
        XToLevel.Messages:Debug(message)
    end
end

XToLevel.Lib = { }

XToLevel.Lib.CAPS = {
    unitName            = type(UnitName) == "function",
    unitLevel           = type(UnitLevel) == "function",
    unitClassification  = type(UnitClassification) == "function",
    unitIsPlayer        = type(UnitIsPlayer) == "function",
    unitIsFriend        = type(UnitIsFriend) == "function",
    unitThreatSituation = type(UnitThreatSituation) == "function",
    getUnitSpeed        = type(GetUnitSpeed) == "function",
    mapWorldSize        = (C_Map ~= nil and type(C_Map.GetMapWorldSize) == "function"),
}

function XToLevel.Lib:HasCap(name)
    return self.CAPS[name] == true
end

function XToLevel.Lib:IsSecret(value)
    if value == nil then
        return false
    end
    if canaccessvalue then
        local ok, accessible = pcall(canaccessvalue, value)
        if ok then
            return not accessible
        end
    end
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, value)
        if ok and secret then
            return true
        end
    end
    if issecrettable and type(value) == "table" then
        local ok, secretTable = pcall(issecrettable, value)
        if ok and secretTable then
            return true
        end
    end
    return false
end

function XToLevel.Lib:SafeBool(func, ...)
    if type(func) ~= "function" then return false end
    local ok, res = pcall(func, ...)
    if ok and not self:IsSecret(res) and res == true then
        return true
    end
    return false
end

function XToLevel.Lib:SafeString(func, ...)
    if type(func) ~= "function" then return nil end
    local ok, res = pcall(func, ...)
    if ok and not self:IsSecret(res) and type(res) == "string" and res ~= "" then
        return res
    end
    return nil
end

function XToLevel.Lib:SafeNumber(func, ...)
    if type(func) ~= "function" then return nil end
    local ok, res = pcall(func, ...)
    if ok and not self:IsSecret(res) and type(res) == "number" then
        return res
    end
    return nil
end

local CLASS_FALLBACK_COLORS = {
    WARRIOR     = { 0.78, 0.61, 0.43 },
    MAGE        = { 0.25, 0.78, 0.92 },
    HUNTER      = { 0.67, 0.83, 0.45 },
    DRUID       = { 1.00, 0.49, 0.04 },
    PRIEST      = { 1.00, 1.00, 1.00 },
    PALADIN     = { 0.96, 0.55, 0.73 },
    SHAMAN      = { 0.00, 0.44, 0.87 },
    ROGUE       = { 1.00, 0.96, 0.41 },
    WARLOCK     = { 0.53, 0.53, 0.93 },
    MONK        = { 0.00, 1.00, 0.60 },
    DEMONHUNTER = { 0.64, 0.19, 0.79 },
    DEATHKNIGHT = { 0.77, 0.12, 0.23 },
    EVOKER      = { 0.20, 0.58, 0.50 },
}
local NEUTRAL_CLASS_COLOR = { 0.85, 0.85, 0.85 }

function XToLevel.Lib:GetClassColor(classToken)
    local token = (not self:IsSecret(classToken) and type(classToken) == "string") and classToken:upper() or nil
    if token and token ~= "" then
        local blizzard = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[token] or nil
        if type(blizzard) == "table"
            and type(blizzard.r) == "number"
            and type(blizzard.g) == "number"
            and type(blizzard.b) == "number" then
            
            
            if not self:IsSecret(blizzard.r) and not self:IsSecret(blizzard.g)
                and not self:IsSecret(blizzard.b) then
                return blizzard.r, blizzard.g, blizzard.b
            end
        end
        local fallback = CLASS_FALLBACK_COLORS[token]
        if fallback then
            return fallback[1], fallback[2], fallback[3]
        end
    end
    return NEUTRAL_CLASS_COLOR[1], NEUTRAL_CLASS_COLOR[2], NEUTRAL_CLASS_COLOR[3]
end

function XToLevel.Lib:GetClassColorHex(classToken)
    local r, g, b = self:GetClassColor(classToken)
    return string.format("|cFF%02X%02X%02X|r", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end

function XToLevel.Lib:GetClassColorRGBA(classToken)
    local r, g, b = self:GetClassColor(classToken)
    return { r, g, b, 1 }
end

function XToLevel.Lib:AssertAccessible(value, context)
    if self:IsSecret(value) then
        local debug = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general
            and XToLevel.db.profile.general.showDebug
        if debug and DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF Debug] Blocked access to secret value: " .. tostring(context or "unknown") .. "|r")
        end
        return false
    end
    return true
end

function XToLevel.Lib:ShouldPoll()
    local profile = XToLevel.db and XToLevel.db.profile
    if not profile then return false end

    
    if profile.general and profile.general.lowFootprint then return false end

    
    if XToLevel.Player and XToLevel.Player.level and XToLevel.Player.GetMaxLevel then
        if XToLevel.Player.level >= XToLevel.Player:GetMaxLevel() then return false end
    end

    return true
end

function XToLevel.Lib:strcount(needle, heystack)
    if type(needle) ~= "string" or needle == "" or type(heystack) ~= "string" then
        return 0
    end
    local index = 1
    local count = 0
    local startPos, endPos = strfind(heystack, needle, 1, true)
    while endPos ~= nil and count < 10000 do 
        count = count + 1
        index = endPos + 1
        startPos, endPos = strfind(heystack, needle, index, true)
    end
    return count
end

function XToLevel.Lib:ConvertGlobalToRegexp(input)
    if type(input) ~= "string" then return nil end
    local raw = string.gsub(input, "%%(%d+)%$([sd])", "%%%2")
    local escaped = string.gsub(raw, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local reg = string.gsub(escaped, "%%%%d", "(%%d+)")
    reg = string.gsub(reg, "%%%%s", "(.+)")
    return reg
end

function XToLevel.Lib:GetFactionInfoByName(searchName)
    if not GetNumFactions or not GetFactionInfo then return nil end
    local factionIndex = 1
    while factionIndex <= GetNumFactions() do
        local name, description, standingId, bottomValue, topValue, earnedValue, atWarWith,
              canToggleAtWar, isHeader, isCollapsed, hasRep, isWatched, isChild = GetFactionInfo(factionIndex)
        if isHeader == nil and name == searchName then
            local repAmountPerLevel = nil
            if bottomValue < 0 then
                repAmountPerLevel = math.abs(tonumber(bottomValue)) + tonumber(topValue)
            else
                repAmountPerLevel = tonumber(topValue) - tonumber(bottomValue)
            end
            
            return description, bottomValue, repAmountPerLevel, earnedValue, atWarWith, isWatched
        elseif isHeader and isCollapsed and ExpandFactionHeader then
            ExpandFactionHeader(factionIndex)
        end
        factionIndex = factionIndex + 1
    end
end

function XToLevel.Lib:GetRepLevelName(currentRep)
    local repLevels = (XToLevel.Tables and XToLevel.Tables.REP_LEVELS) or (XToLevelF and XToLevelF.REP_LEVELS)
    if not repLevels then return nil end
    for index, value in ipairs(repLevels) do
        if value[2] <= currentRep and (value[2] + value[3]) > currentRep then
            local currentName = value[1]
            local upName = nil
            local downName = nil
            if index > 1 then
                downName = repLevels[index - 1][1]
            end
            if index < #repLevels then
                upName = repLevels[index + 1][1]
            end
            return currentName, upName, downName
        end
    end
end

function XToLevel.Lib:GetRepGainsToLevel(gain, lvlStart, lvlAmount, currentRep)
    if not gain or gain == 0 then return nil end
    return math.ceil(((lvlStart + lvlAmount) - currentRep) / gain)
end

function XToLevel.Lib:GetRepGainsToTarget(gain, currentRep, targetName)
    if not gain or gain == 0 then return nil end
    local targetLower = nil
    local repLevels = (XToLevel.Tables and XToLevel.Tables.REP_LEVELS) or (XToLevelF and XToLevelF.REP_LEVELS)
    if not repLevels then return nil end
    for _, value in ipairs(repLevels) do
        if targetName == value[1] then
            targetLower = value[2]
            break
        end
    end
    if not targetLower then
        return nil
    elseif gain > 0 and targetLower <= currentRep then
        return nil
    elseif gain < 0 and targetLower >= currentRep then
        return nil
    else
        return math.ceil((targetLower - currentRep) / gain)
    end
end

function XToLevel.Lib:ZoneID()
    if C_Map and C_Map.GetBestMapForUnit then
        local mapID = C_Map.GetBestMapForUnit("player")
        if not mapID or self:IsSecret(mapID) then return nil end
        if C_Map.GetMapInfo then
            local mapInfo = C_Map.GetMapInfo(mapID)
            return mapInfo and mapInfo.mapID or mapID
        end
        return mapID
    end
    return nil
end

function XToLevel.Lib:IsPlayerRafEligable()
    if not IsInGroup or not IsInGroup() then
        return false
    end
    local numMembers = GetNumGroupMembers and GetNumGroupMembers() or 0
    for i = 1, numMembers do
        local member = "party" .. i
        if UnitExists(member) and UnitIsVisible(member) and IsReferAFriendLinked and IsReferAFriendLinked(member) then
            return true
        end
    end
    return false
end

function XToLevel.Lib:GetXpRateModifier()
    local rate = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.xpRateModifier
    if type(rate) ~= "number" or rate <= 0 then
        return 1.0
    end
    return rate
end

function XToLevel.Lib:IsRafApplied()
    return false
end

function XToLevel.Lib:ZeroDifference(charLevel)
    local zdTable = (XToLevel.Tables and XToLevel.Tables.ZD_Table) or (XToLevelF and XToLevelF.ZD_Table)
    if zdTable then
        for _, v in ipairs(zdTable) do
            if charLevel >= v[1] and charLevel <= v[2] then
                return v[3]
            end
        end
    end
    return 16 
end

function XToLevel.Lib:GetCurrentBattlegroundName()
    local bgName = nil
    if GetMaxBattlefieldID and GetBattlefieldStatus then
        for index = 1, GetMaxBattlefieldID() do
            local status, name = GetBattlefieldStatus(index)
            if status == "active" and name and not self:IsSecret(name) and name ~= "" then
                bgName = name
                break
            end
        end
    end
    if not bgName and GetRealZoneText then
        local currentZone = GetRealZoneText()
        local bgList = (XToLevel.Tables and XToLevel.Tables.BATTLEGROUND_NAMES) or (XToLevelF and XToLevelF.BATTLEGROUND_NAMES)
        if bgList and currentZone and not self:IsSecret(currentZone) and currentZone ~= "" then
            for _, val in ipairs(bgList) do
                if val == currentZone then
                    bgName = currentZone
                    break
                end
            end
        end
    end
    return bgName
end

function XToLevel.Lib:IsInBattleground()
    return self:GetCurrentBattlegroundName() ~= nil
end

function XToLevel.Lib:ShowBattlegroundData()
    return ((XToLevel.db.profile.ldb.tooltip.showBGInfo and XToLevel.Player.level >= 10) and (XToLevel.Player.level < XToLevel.Player.maxLevel or (#XToLevel.db.char.data.bgList) > 0))
end

function XToLevel.Lib:ShowDungeonData()
    return ((XToLevel.db.profile.ldb.tooltip.showDungeonInfo) and (XToLevel.Player.level < XToLevel.Player.maxLevel or (#XToLevel.db.char.data.dungeonList) > 0))
end

function XToLevel.Lib:MobXP(mobNameOrLevel, mobLevel)
    local mobName = nil
    local charLevel = nil
    local safePlayerLevel = self:SafeNumber(UnitLevel, "player") or (XToLevel.Player and XToLevel.Player.level) or 1

    if not self:IsSecret(mobNameOrLevel) and type(mobNameOrLevel) == "string" then
        mobName = mobNameOrLevel
        charLevel = safePlayerLevel
    elseif not self:IsSecret(mobNameOrLevel) and type(mobNameOrLevel) == "number" and mobNameOrLevel > 0 then
        charLevel = mobNameOrLevel
    else
        charLevel = safePlayerLevel
    end

    if type(charLevel) ~= "number" or charLevel <= 0 then
        charLevel = safePlayerLevel
    end
    if self:IsSecret(mobLevel) or type(mobLevel) ~= "number" or mobLevel <= 0 then
        mobLevel = charLevel
    end

    
    if mobName and mobName ~= "" and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and type(XToLevel.db.char.data.npcXP) == "table" then
        local npcXPList = XToLevel.db.char.data.npcXP
        if type(XToLevel.npcXPIndex) ~= "table" and XToLevel.BuildNpcXpIndex then
            XToLevel:BuildNpcXpIndex()
        end

        if type(XToLevel.npcXPIndex) == "table" then
            local key = mobName .. "\0" .. tostring(mobLevel)
            local idx = XToLevel.npcXPIndex[key]
            local mobData = idx and npcXPList[idx]
            if mobData and mobData.name == mobName and mobData.level == mobLevel and mobData.xp and mobData.xp > 0 then
                return mobData.xp, "exact"
            end
        else
            for _, mobData in ipairs(npcXPList) do
                if mobData and mobData.name == mobName and mobData.level == mobLevel and mobData.xp and mobData.xp > 0 then
                    return mobData.xp, "exact"
                end
            end
        end
    end

    
    local grayLevel = 0
    if charLevel < 6 then
        grayLevel = 0
    elseif charLevel < 40 then
        grayLevel = charLevel - floor(charLevel / 10) - 5
    elseif charLevel < 60 then
        grayLevel = charLevel - floor(charLevel / 5) - 1
    else
        grayLevel = charLevel - 9
    end

    if mobLevel <= grayLevel then
        return 0, "exact"
    end

    
    local addValue = 45 
    local baseXP = (charLevel * 5) + addValue
    local levelDelta = mobLevel - charLevel
    local XP = baseXP

    if levelDelta > 0 then
        
        local maxDelta = levelDelta
        if maxDelta > 4 then maxDelta = 4 end
        XP = baseXP * (1 + (0.05 * maxDelta))
    elseif levelDelta < 0 then
        
        local divider = 5
        local zTable = (XToLevel.Tables and XToLevel.Tables.XP_CLASSIC_ZERO_DIFFERENCE) or (XToLevelF and XToLevelF.XP_CLASSIC_ZERO_DIFFERENCE)
        if zTable then
            for _, loop in ipairs(zTable) do
                if loop.level <= charLevel then
                    divider = loop.divider
                else
                    break
                end
            end
        else
            divider = self:ZeroDifference(charLevel)
        end
        local modifier = 1 / divider
        local multiplier = (modifier * levelDelta) + 1
        if multiplier < 0 then multiplier = 0 end
        XP = baseXP * multiplier
    end

    local finalXP = floor((XP * (1 + self:GetHeirloomXpBonus())) + 0.5)
    return finalXP, "estimate"
end

function XToLevel.Lib:GetDifficultyColor(targetLevel, playerLevel)
    if not targetLevel or not playerLevel or self:IsSecret(targetLevel) or self:IsSecret(playerLevel) then
        return { r = 1.0, g = 1.0, b = 1.0, hex = "|cffffffff" }
    end
    targetLevel = tonumber(targetLevel)
    playerLevel = tonumber(playerLevel)
    if not targetLevel or not playerLevel then
        return { r = 1.0, g = 1.0, b = 1.0, hex = "|cffffffff" }
    end

    local diff = targetLevel - playerLevel
    if diff >= 5 then
        return { r = 1.00, g = 0.13, b = 0.13, hex = "|cffff2020" } 
    elseif diff >= 3 then
        return { r = 1.00, g = 0.50, b = 0.25, hex = "|cffff8040" } 
    elseif diff >= -2 then
        return { r = 1.00, g = 1.00, b = 0.00, hex = "|cffffff00" } 
    else
        local grayDiff = -self:ZeroDifference(playerLevel)
        if diff <= grayDiff then
            return { r = 0.50, g = 0.50, b = 0.50, hex = "|cff808080" } 
        else
            return { r = 0.25, g = 0.75, b = 0.25, hex = "|cff40c040" } 
        end
    end
end

function XToLevel.Lib:EstimateMobLevel(playerLevel, xp)
    if not playerLevel or not xp or self:IsSecret(playerLevel) or self:IsSecret(xp) or xp <= 0 then return nil end
    playerLevel = tonumber(playerLevel)
    xp = tonumber(xp)
    if not playerLevel or not xp or xp <= 0 then return nil end

    local bestLvl = playerLevel
    local bestDiff = math.huge
    local minLvl = math.max(1, playerLevel - 10)
    local maxLvl = playerLevel + 10

    for lvl = minLvl, maxLvl do
        local expectedXP = self:MobXP(playerLevel, lvl)
        if expectedXP and expectedXP > 0 then
            local d = math.abs(expectedXP - xp)
            if d < bestDiff then
                bestDiff = d
                bestLvl = lvl
            end
            
            local dRested = math.abs((expectedXP * 2) - xp)
            if dRested < bestDiff then
                bestDiff = dRested
                bestLvl = lvl
            end
        end
    end

    return bestLvl
end

local heirloom_slot_values = { [3] = 0.1, [5] = 0.1, [11] = 0.05, [12] = 0.05 }
local cachedHeirloomBonus = nil
local cachedHeirloomExpiry = 0

function XToLevel.Lib:InvalidateHeirloomCache()
    cachedHeirloomBonus = nil
    cachedHeirloomExpiry = 0
end

function XToLevel.Lib:GetHeirloomXpBonus()
    local now = (GetTime and GetTime()) or 0
    if cachedHeirloomBonus ~= nil and now > 0 and now < cachedHeirloomExpiry then
        return cachedHeirloomBonus
    end

    local output = 0
    for slot, value in pairs(heirloom_slot_values) do
        local quality
        if GetInventoryItemQuality then
            quality = GetInventoryItemQuality("player", slot)
            if self:IsSecret(quality) then quality = nil end
        end
        if not quality then
            local sID = GetInventoryItemID and GetInventoryItemID("player", slot)
            if sID and not self:IsSecret(sID) then
                if C_Item and C_Item.GetItemQualityByID then
                    quality = C_Item.GetItemQualityByID(sID)
                elseif C_Item and C_Item.GetItemInfo then
                    local _, _, q = C_Item.GetItemInfo(sID)
                    quality = q
                elseif GetItemInfo then
                    local _, _, q = GetItemInfo(sID)
                    quality = q
                end
                if self:IsSecret(quality) then quality = nil end
            end
        end
        if quality == 7 or (Enum and Enum.ItemQuality and quality == Enum.ItemQuality.Heirloom) then
            output = output + value
        end
    end

    cachedHeirloomBonus = output
    cachedHeirloomExpiry = now + 1.0
    return output
end

function XToLevel.Lib:ResolveItemLink(item)
    if not item or self:IsSecret(item) then return nil, nil, false end
    if type(item) ~= "string" and type(item) ~= "number" then return nil, nil, false end

    local str = tostring(item)
    
    local linkID, linkName = str:match("|Hitem:(%d+).-|h%[(.-)%]|h")
    if linkID and linkName and linkName ~= "" then
        return str, linkName, false
    end

    
    local itemID = nil
    local lookupKey = nil

    local rawID = str:match("^item:(%d+)")
    if rawID then
        itemID = tonumber(rawID)
        lookupKey = str
    else
        local fallbackID = str:match("^Item%s+(%d+)$")
        if fallbackID then
            itemID = tonumber(fallbackID)
            lookupKey = itemID
        elseif type(item) == "number" or str:match("^%d+$") then
            itemID = tonumber(str)
            lookupKey = itemID
        end
    end

    if not itemID then
        
        return nil, nil, false
    end

    
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local name, link, quality = nil, nil, nil
    if getItemInfo then
        name, link, quality = getItemInfo(lookupKey)
        if (not link or link == "") and itemID and lookupKey ~= itemID then
            name, link, quality = getItemInfo(itemID)
        end
    end

    if link and not self:IsSecret(link) and link ~= "" and name and not self:IsSecret(name) and name ~= "" then
        return link, name, false
    end

    if name and not self:IsSecret(name) and name ~= "" then
        local hex = "|cffffffff"
        if quality and not self:IsSecret(quality) and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] and ITEM_QUALITY_COLORS[quality].hex then
            hex = ITEM_QUALITY_COLORS[quality].hex
        end
        local formatted = string.format("%s|Hitem:%d:::::::::::|h[%s]|h|r", hex, itemID, name)
        return formatted, name, false
    end

    
    if C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    elseif C_Item and C_Item.RequestLoadItemDataByItemInfo and lookupKey then
        pcall(C_Item.RequestLoadItemDataByItemInfo, lookupKey)
    end

    local L = XToLevel and XToLevel.L
    local fallbackLabel = (L and L["Dashboard Item ID"] and string.format(L["Dashboard Item ID"], itemID)) or ("Item " .. tostring(itemID))
    local fallbackLink = string.format("|cffffffff|Hitem:%d:::::::::::|h[%s]|h|r", itemID, fallbackLabel)
    return fallbackLink, fallbackLabel, true
end

function XToLevel.Lib:PetXP(playerLevel, petLevel, mobLevel)
    if playerLevel == nil then
        playerLevel = self:SafeNumber(UnitLevel, "player") or 1
    end
    if petLevel == nil then
        petLevel = playerLevel - 1
    end
    if mobLevel == nil then
        mobLevel = playerLevel
    end
    return self:MobXP(playerLevel, playerLevel + (mobLevel - petLevel))
end

function XToLevel.Lib:SanitizeText(str)
    if not str or self:IsSecret(str) or type(str) ~= "string" then return "Unknown" end
    
    str = str:gsub("[\r\n\t]+", " ")
    
    str = str:gsub("^%s+", ""):gsub("%s+$", "")
    if str == "" then return "Unknown" end
    return str
end

local REGEXP_COMBATLOG_KILL = nil
local REGEXP_COMBATLOG_QUEST = nil
local REGEXP_KILL_MOB_FIRST = true

local function CompileCombatLogPattern(globalFmt, hasMobToken)
    if type(globalFmt) ~= "string" or globalFmt == "" then return nil, true end
    local raw = globalFmt:gsub("%%(%d+)%$([sd])", "%%%2")
    local mobFirst = true
    if hasMobToken then
        mobFirst = (raw:find("%%s.*%%d") ~= nil)
    end
    
    local escaped = raw:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local pat = escaped:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
    return "^" .. pat, mobFirst
end

function XToLevel.Lib:ParseChatXPMessage(message)
    if not message or self:IsSecret(message) or type(message) ~= "string" then
        return nil, nil
    end

    
    if not REGEXP_COMBATLOG_KILL and COMBATLOG_XPGAIN_FIRSTPERSON and not self:IsSecret(COMBATLOG_XPGAIN_FIRSTPERSON) then
        REGEXP_COMBATLOG_KILL, REGEXP_KILL_MOB_FIRST = CompileCombatLogPattern(COMBATLOG_XPGAIN_FIRSTPERSON, true)
    end

    if REGEXP_COMBATLOG_KILL then
        local first, second = strmatch(message, REGEXP_COMBATLOG_KILL)
        if first and second then
            local xp = REGEXP_KILL_MOB_FIRST and second or first
            local mob = REGEXP_KILL_MOB_FIRST and first or second
            return xp, mob
        end
    end

    
    if not REGEXP_COMBATLOG_QUEST and COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED and not self:IsSecret(COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED) then
        REGEXP_COMBATLOG_QUEST = CompileCombatLogPattern(COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED, false)
    end

    if REGEXP_COMBATLOG_QUEST then
        local xp = strmatch(message, REGEXP_COMBATLOG_QUEST)
        if xp then
            return xp, nil
        end
    end

    return nil, nil
end

function XToLevel.Lib:round(input, precision, roundDown)
    if input == nil then
        return nil
    end

    precision = 10 ^ (precision or 2)
    local altered = input * precision
    if roundDown then
        return math.floor(altered) / precision
    else
        if altered - math.floor(altered) >= 0.5 then
            return math.ceil(altered) / precision
        else
            return math.floor(altered) / precision
        end
    end
end

function XToLevel.Lib:NumberFormat(input)
    if input == nil then return "0" end
    local strVersion = tostring(input)
    local sign, intPart, fracPart = strVersion:match("^([%-]?)(%d+)(%.?%d*)$")
    if not intPart then
        return strVersion
    end
    local formatted = intPart:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return sign .. formatted .. fracPart
end

local numberUnits = {"", "K", "M", "B"}
function XToLevel.Lib:ShrinkNumber(input)
    input = tonumber(input)
    if not input then return "0" end
    if math.abs(input) < 10000 then
        return XToLevel.Lib:NumberFormat(input)
    else
        local index = 1
        local output = input
        while math.abs(output) >= 1000 and index < #numberUnits do
            output = output / 1000
            index = index + 1
        end
        local absOut = math.abs(output)
        local precision = 2
        if absOut < 10 then
            precision = 2
        elseif absOut < 100 then
            precision = 1
        else
            precision = 0
        end
        return XToLevel.Lib:NumberFormat(tostring(XToLevel.Lib:round(output, precision, true))) .. numberUnits[index]
    end
end

function XToLevel.Lib:DecToHex(IN, minChars)
    local num = math.max(0, math.floor(tonumber(IN) or 0))
    local width = tonumber(minChars)
    if width and width > 0 then
        return string.format("%0" .. math.floor(width) .. "X", num)
    end
    return string.format("%X", num)
end

XToLevel.Lib.progressColor = { pro = -1, hex = "FF0000", rgb = { r = 255, g = 0, b = 0 } }
function XToLevel.Lib:GetProgressColor(pro)
    local p = tonumber(pro) or 0
    if p < 0 then p = 0 elseif p > 100 then p = 100 end
    if self.progressColor.pro ~= p then
        local lh = p <= 50
        self.progressColor.pro = p
        self.progressColor.rgb.r = math.floor((lh and 255) or (255 - (((p - 50) / 50) * 255)))
        self.progressColor.rgb.g = math.floor((lh and ((p / 50) * 255)) or 255)
        self.progressColor.rgb.b = 0
        self.progressColor.hex = string.format("%02X%02X00", self.progressColor.rgb.r, self.progressColor.rgb.g)
    end
    return self.progressColor.hex, self.progressColor.rgb
end

XToLevel.Lib.progressColorS = { pro = 0, proa = 0, hex = 0, rgb = { r = 0, g = 0, b = 0 } }
function XToLevel.Lib:GetProgressColor_Soft(progress)
    local pro = tonumber(progress) or 0
    if pro < 0 then pro = 0 elseif pro > 100 then pro = 100 end
    local proa = math.abs(pro - 50)
    local rgb = {
        r = math.floor((pro <= 66 and 255) or (255 - (153 * ((pro - 66) / 34)))),
        g = math.floor((pro >= 50 and 255) or (255 - (153 * ((50 - pro) / 50)))),
        b = math.floor((proa >= 16 and 102) or (102 * (proa / 16))),
    }
    local hex = string.format("%02X%02X%02X", rgb.r, rgb.g, rgb.b)
    return hex, rgb
end

function XToLevel.Lib:GetBGObjectiveMinXP()
    if XToLevel.Player.level > 10 then
        local bgMin = {
            ["Alterac Valley"] = 750,
            ["Isle of Conquest"] = 250,
            ["Strand of the Anchients"] = 500,
            ["Eye of the Storm"] = 500,
            ["Arathi Basin"] = 250,
            ["Warsong Gulch"] = 250,
        }
        local zone = GetRealZoneText()
        local zoneMin = 500

        if zone and not self:IsSecret(zone) then
            for name, value in pairs(bgMin) do
                if name == zone then
                    zoneMin = value
                    break
                end
            end
        end

        local denom = XToLevel.Player.maxLevel - 10
        if denom <= 0 then return 0 end
        local playerMultiplier = (XToLevel.Player.level - 10) / denom

        return (XToLevel.Lib:round(zoneMin * playerMultiplier, 0))
    else
        return 0
    end
end

function XToLevel.Lib:FindAnchor(frame)
    local xcenter, ycenter = frame:GetCenter()
    if not xcenter or not ycenter then
        return "TOPLEFT", "BOTTOMLEFT"
    end
    local hor = (xcenter > UIParent:GetWidth() * 2 / 3) and "RIGHT" or (xcenter < UIParent:GetWidth() / 3) and "LEFT" or ""
    local ver = (ycenter > UIParent:GetHeight() / 2) and "TOP" or "BOTTOM"
    return ver .. hor, frame, (ver == "BOTTOM" and "TOP" or "BOTTOM") .. hor
end

function XToLevel.Lib:ReverseAnchor(anchor)
    if string.find(anchor, "TOP", 1, true) ~= nil then
        anchor = string.gsub(anchor, "TOP", "BOTTOM")
    else
        anchor = string.gsub(anchor, "BOTTOM", "TOP")
    end
    if string.find(anchor, "LEFT", 1, true) ~= nil then
        anchor = string.gsub(anchor, "LEFT", "RIGHT")
    else
        anchor = string.gsub(anchor, "RIGHT", "LEFT")
    end
    return anchor
end

function XToLevel.Lib:Split(str, delim, maxNb)
    if type(str) ~= "string" then return { "" } end
    if type(delim) ~= "string" or delim == "" then return { str } end
    if maxNb == nil or maxNb < 1 then
        maxNb = 0 
    end
    local escapedDelim = delim:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local result = {}
    local pat = "(.-)" .. escapedDelim .. "()"
    local nb = 0
    local lastPos = 1
    for part, pos in string.gmatch(str, pat) do
        nb = nb + 1
        result[nb] = part
        lastPos = pos
        if nb == maxNb then break end
    end
    
    if nb ~= maxNb then
        result[nb + 1] = string.sub(str, lastPos)
    end
    if #result == 0 then
        result[1] = str
    end
    return result
end

function XToLevel.Lib:TimeFormat(time)
    if type(time) == "number" then
        if time ~= time or time == math.huge or time == -math.huge then
            return "NaN"
        end
        if time <= 0 then return "0s" end
        local d = math.floor(time / 86400)
        local h = math.floor((time % 86400) / 3600)
        local m = math.floor((time % 3600) / 60)
        local s = math.floor(time % 60)

        local output = ""
        if d > 0 then output = output .. d .. "d " end
        if h > 0 then output = output .. h .. "h " end
        if m > 0 then output = output .. m .. "m " end
        if s > 0 or output == "" then output = output .. s .. "s" end

        return strtrim(output)
    else
        return "NaN"
    end
end

function XToLevel.Lib:GetPlayerCoordinates()
    if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition then
        local mapID = C_Map.GetBestMapForUnit("player")
        if mapID and not self:IsSecret(mapID) then
            local pos = C_Map.GetPlayerMapPosition(mapID, "player")
            if pos and not self:IsSecret(pos) then
                local x, y = pos:GetXY()
                if x and y and not self:IsSecret(x) and not self:IsSecret(y) and x > 0 and y > 0 then
                    return math.floor(x * 1000) / 10, math.floor(y * 1000) / 10, mapID
                end
            end
            return nil, nil, mapID
        end
    end
    if GetPlayerMapPosition then
        local x, y = GetPlayerMapPosition("player")
        if x and y and not self:IsSecret(x) and not self:IsSecret(y) and (x > 0 or y > 0) then
            return math.floor(x * 1000) / 10, math.floor(y * 1000) / 10, nil
        end
    end
    return nil, nil, nil
end

function XToLevel.Lib:FormatDeltaTime(delta)
    if type(delta) ~= "number" or delta ~= delta or delta == math.huge or delta == -math.huge then return "" end
    local sign = (delta <= 0) and "-" or "+"
    local color = (delta <= 0) and "|cFF00FF00" or "|cFFFF3333"
    local absT = math.abs(delta)
    local m = math.floor(absT / 60)
    local s = math.floor(absT % 60)
    return string.format("%s[%s%02d:%02d]|r", color, sign, m, s)
end

function XToLevel.Lib:FormatMoney(copper)
    if type(copper) ~= "number" or copper ~= copper then return "0c" end
    local isNeg = copper < 0
    copper = math.abs(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = math.floor(copper % 100)

    local str = ""
    if g > 0 then str = str .. string.format("|cFFFFD100%dg|r ", g) end
    if s > 0 or g > 0 then str = str .. string.format("|cFFE6E6E6%ds|r ", s) end
    str = str .. string.format("|cFFC79C6E%dc|r", c)
    if isNeg then str = "- " .. str end
    return strtrim(str)
end

function XToLevel.Lib:FormatMoneyText(copper)
    if type(copper) ~= "number" or copper ~= copper then return "0c" end
    local isNeg = copper < 0
    copper = math.abs(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = math.floor(copper % 100)

    local str = ""
    if g > 0 then str = str .. string.format("%dg ", g) end
    if s > 0 or g > 0 then str = str .. string.format("%ds ", s) end
    str = str .. string.format("%dc", c)
    if isNeg then str = "- " .. str end
    return strtrim(str)
end

function XToLevel.Lib:StripColors(text)
    if not text or self:IsSecret(text) then return "" end
    local s = tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn%a+:", ""):gsub("|r", "")
    return s
end

function XToLevel.Lib:GetUnitFullName(unit)
    unit = unit or "player"
    local first, last = UnitName(unit)
    if self:IsSecret(first) or not first or first == "" or first == "Unknown" or first == "Unknown Being" then
        return nil
    end
    local realm = GetRealmName and GetRealmName() or nil
    if not self:IsSecret(last) and last and last ~= "" and last ~= realm and not first:find("%s") then
        return first .. " " .. last
    end
    return first
end

function XToLevel.Lib:InitStringDictionary()
    local globalDict = (XToLevel.db and XToLevel.db.global and XToLevel.db.global.dict)
                    or (_G["XToLevelFDB"] and _G["XToLevelFDB"].global and _G["XToLevelFDB"].global.dict)
    if not globalDict then return end
    if not XToLevel.dictLookup or next(XToLevel.dictLookup) == nil then
        XToLevel.dictLookup = {}
        for id, str in ipairs(globalDict) do
            if type(str) == "string" and not (self.IsSecret and self:IsSecret(str)) then
                XToLevel.dictLookup[str] = id
            end
        end
    end
end

function XToLevel.Lib:InternString(str)
    if not str or type(str) ~= "string" or str == "" or (self.IsSecret and self:IsSecret(str)) then return 0 end
    self:InitStringDictionary()
    if XToLevel.dictLookup and XToLevel.dictLookup[str] then
        return XToLevel.dictLookup[str]
    end
    local globalDict = (XToLevel.db and XToLevel.db.global and XToLevel.db.global.dict)
                    or (_G["XToLevelFDB"] and _G["XToLevelFDB"].global and _G["XToLevelFDB"].global.dict)
    if not globalDict then return 0 end
    local id = #globalDict + 1
    globalDict[id] = str
    if XToLevel.dictLookup then
        XToLevel.dictLookup[str] = id
    end
    return id
end

function XToLevel.Lib:ResolveString(id)
    if not id or id == 0 then return "" end
    local globalDict = (XToLevel.db and XToLevel.db.global and XToLevel.db.global.dict)
                    or (_G["XToLevelFDB"] and _G["XToLevelFDB"].global and _G["XToLevelFDB"].global.dict)
    return (globalDict and globalDict[id]) or "Unknown"
end

function XToLevel.Lib:CompressLevelPayload(events, snapshots)
    if not (XToLevel and XToLevel.compressdata) then
        return nil
    end

    local AceSerializer = LibStub and LibStub("AceSerializer-3.0", true)
    local LibDeflate = LibStub and LibStub("LibDeflate", true)
    if not (AceSerializer and LibDeflate) then
        return nil
    end

    self:InitStringDictionary()

    local processedEvents = {}
    if events and type(events) == "table" then
        for idx, ev in ipairs(events) do
            if type(ev) == "table" then
                processedEvents[idx] = {
                    typeId = ev.typeId or self:InternString(ev.type),
                    nameId = ev.nameId or self:InternString(ev.name),
                    xp = ev.xp or 0,
                    timestamp = ev.timestamp or 0,
                    t = ev.t or 0,
                    targetLevel = ev.targetLevel,
                    playerLevel = ev.playerLevel,
                }
            end
        end
    end

    local payload = {
        events = processedEvents,
        snapshots = snapshots or {}
    }

    local serialized = AceSerializer:Serialize(payload)
    if not serialized then return nil end

    local compressed = LibDeflate:CompressDeflate(serialized, { level = 9 })
    if not compressed then return nil end

    return LibDeflate:EncodeForPrint(compressed)
end

function XToLevel.Lib:DecompressLevelPayload(compressedStr)
    if not compressedStr or type(compressedStr) ~= "string" or compressedStr == "" then
        return nil, nil
    end

    local AceSerializer = LibStub and LibStub("AceSerializer-3.0", true)
    local LibDeflate = LibStub and LibStub("LibDeflate", true)
    if not (AceSerializer and LibDeflate) then
        return nil, nil
    end

    local decoded = LibDeflate:DecodeForPrint(compressedStr)
    if not decoded then return nil, nil end

    local decompressed = LibDeflate:DecompressDeflate(decoded)
    if not decompressed then return nil, nil end

    local success, payload = AceSerializer:Deserialize(decompressed)
    if not success or type(payload) ~= "table" then return nil, nil end

    local restoredEvents = payload.events or {}
    for _, ev in ipairs(restoredEvents) do
        if type(ev) == "table" then
            if ev.nameId and not ev.name then
                ev.name = self:ResolveString(ev.nameId)
            end
            if ev.typeId and not ev.type then
                ev.type = self:ResolveString(ev.typeId)
            end
        end
    end

    return restoredEvents, payload.snapshots or {}
end

function XToLevel.Lib:MigrateLegacyLevel(lvlData)
    if not (XToLevel and XToLevel.compressdata) then return false end
    if not lvlData or type(lvlData) ~= "table" then return false end
    if lvlData.isCompressed then return false end
    if (lvlData.events and #lvlData.events > 0) or (lvlData.snapshots and #lvlData.snapshots > 0) then
        local compressed = self:CompressLevelPayload(lvlData.events, lvlData.snapshots)
        if compressed then
            lvlData.isCompressed = true
            lvlData.dataCompressed = compressed
            lvlData.events = nil
            lvlData.snapshots = nil
            return true
        end
    end
    return false
end

function XToLevel.Lib:MigrateAllLegacyLevels(callback)
    if not (XToLevel and XToLevel.compressdata) then return false end

    local queue = {}
    local seen = {}
    local function enqueueHistory(hist)
        if type(hist) ~= "table" then return end
        for lvlNum, lvlData in pairs(hist) do
            if type(lvlNum) == "number" and type(lvlData) == "table" and not lvlData.isCompressed then
                local key = tostring(lvlData)
                if not seen[key] then
                    seen[key] = true
                    queue[#queue + 1] = lvlData
                end
            end
        end
    end

    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char)
                or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    if type(svChar) == "table" then
        for _, charEntry in pairs(svChar) do
            if charEntry and charEntry.data then enqueueHistory(charEntry.data.levelHistory) end
        end
    end
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
        enqueueHistory(XToLevel.db.char.data.levelHistory)
    end

    local index = 0
    local function processNext()
        index = index + 1
        if queue[index] then
            self:MigrateLegacyLevel(queue[index])
            if C_Timer and C_Timer.After then
                C_Timer.After(0, processNext)
            else
                processNext()
            end
        elseif callback then
            callback()
        end
    end
    processNext()
    return true
end
