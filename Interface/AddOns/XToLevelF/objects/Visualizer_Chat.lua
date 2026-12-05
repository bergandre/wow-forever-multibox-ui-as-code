local addonName, ns = ...
ns = ns or (XToLevel and XToLevel._ns) or {}
local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end,
})
local LT = ns.LT or function(k, fb) return fb or k end
local VZ = XToLevel.Visualizer

function VZ:SanitizeChatString(str)
    if XToLevel and XToLevel.Lib and XToLevel.Lib.SanitizeChatString then
        return XToLevel.Lib:SanitizeChatString(str)
    end
    if not str then return "" end
    str = tostring(str)
    if XToLevel.Lib and XToLevel.Lib.StripColors then
        str = XToLevel.Lib:StripColors(str)
    end
    
    str = str:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|n", " ")
    
    str = str:gsub("[\r\n\t]+", " ")
    
    str = str:gsub("||", "|"):gsub("|", "||")
    if #str > 254 then
        local limit = 251
        
        while limit > 0 do
            local nextByte = str:byte(limit + 1)
            if nextByte and nextByte >= 128 and nextByte <= 191 then
                limit = limit - 1
            else
                break
            end
        end
        
        local trailingPipes = 0
        local idx = limit
        while idx > 0 and str:byte(idx) == 124 do
            trailingPipes = trailingPipes + 1
            idx = idx - 1
        end
        if (trailingPipes % 2) == 1 then
            limit = limit - 1
        end
        str = string.sub(str, 1, limit) .. "..."
    end
    return str
end

function VZ:InsertTextIntoChat(text)
    if not text or text == "" then return false end
    text = self:SanitizeChatString(text)

    local editBox = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if editBox and editBox.IsVisible and editBox:IsVisible() and editBox.Insert then
        editBox:Insert(text)
        return true
    end
    if ChatEdit_InsertLink and ChatEdit_InsertLink(text) then
        return true
    end
    if ChatFrame_OpenChat then
        ChatFrame_OpenChat(text)
        return true
    end
    return false
end

function VZ:FormatRunSummary(charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local s = self:GetRunSummaryForChar(charKey)
    if not s then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalT = math.max(1, s.activeTime or 1)
    local pace = math.floor(((s.totalXP or 0) / totalT) * 3600)
    local soloPct = math.max(0, math.min(100, math.floor(((s.soloTime or 0) / totalT) * 100)))
    local rangeStr = (s.minLevel and s.maxLevel)
        and ((s.minLevel == s.maxLevel) and ("Lv " .. s.minLevel) or string.format("Lv %d-%d", s.minLevel, s.maxLevel))
        or "All Levels"

    local goldStr = (XToLevel.Lib and XToLevel.Lib.FormatMoneyText and XToLevel.Lib:FormatMoneyText(s.netGoldEarned or 0)) or "0c"
    local msg = string.format(
        LT("Chat Run Summary", "[XToLevelF] %s Full Run (%s): %s | Pace: %s XP/h | %d%% Solo / %d%% Group | Quests: %d | Deaths: %d | Net Gold: %s"),
        charName,
        rangeStr,
        XToLevel.Lib:TimeFormat(totalT),
        XToLevel.Lib:NumberFormat(pace),
        soloPct,
        100 - soloPct,
        s.totalQuests or 0,
        s.totalDeaths or 0,
        goldStr
    )
    return self:SanitizeChatString(msg)
end

function VZ:FormatLevelSummary(lvl, charKey)
    if lvl == "Summary" then
        return self:FormatRunSummary(charKey)
    end
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local deathsCount = (data.deaths and #data.deaths) or data.totalDeaths or 0

    if lvl == "Active" or (data.isActive and (not lvl or lvl == "Active")) then
        local currXP = (XToLevel.Player and XToLevel.Player.currentXP) or 0
        local maxXP = math.max(1, (XToLevel.Player and XToLevel.Player.maxXP) or 1)
        local xpPct = math.floor((currXP / maxXP) * 100)
        local totalT = math.max(1, data.activeTime or data.totalTime or 1)
        local totalXP = (data.soloXP or 0) + (data.partyXP or 0)
        local pace = math.floor((totalXP / totalT) * 3600)
        local soloPct = math.max(0, math.min(100, math.floor(((data.soloTime or 0) / totalT) * 100)))
        local currLvl = (UnitLevel and UnitLevel("player")) or data.level or 1

        local msg = string.format(
            L["Chat Active Level Summary"],
            charName, currLvl,
            XToLevel.Lib:NumberFormat(currXP), XToLevel.Lib:NumberFormat(maxXP), xpPct,
            XToLevel.Lib:TimeFormat(totalT),
            string.format("%s XP/h", XToLevel.Lib:NumberFormat(pace)),
            soloPct, 100 - soloPct, deathsCount
        )
        return self:SanitizeChatString(msg)
    else
        local histLvl = tonumber(lvl) or data.level or 1
        local totalT = math.max(1, data.activeTime or data.totalTime or 1)
        local totalXP = data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1
        local pace = math.floor((totalXP / totalT) * 3600)
        local soloPct = math.max(0, math.min(100, math.floor(((data.soloTime or 0) / totalT) * 100)))
        local cumT = data.cumulativeRuntime or data.cumulativeTime or 0
        local cumStr = (cumT > 0) and XToLevel.Lib:TimeFormat(cumT) or "--"

        local pbBadge = ""
        if data.isGoldSplit then
            pbBadge = " [PB]"
        elseif data.splitDelta and data.splitDelta ~= 0 then
            pbBadge = " [" .. XToLevel.Lib:FormatDeltaTime(data.splitDelta) .. "]"
        end
        if data.isGoldClassSplit then
            pbBadge = pbBadge .. " [PBc]"
        end

        local msg = string.format(
            L["Chat Level Summary"],
            charName, histLvl,
            XToLevel.Lib:TimeFormat(totalT), cumStr,
            string.format("%s XP/h", XToLevel.Lib:NumberFormat(pace)),
            soloPct, 100 - soloPct, deathsCount, pbBadge
        )
        return self:SanitizeChatString(msg)
    end
end

function VZ:FormatSplitsSummary(lvl, charKey)
    if lvl == "Summary" then
        return self:FormatRunSummary(charKey)
    end
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalT = math.max(1, data.activeTime or data.totalTime or 1)
    local totalXP = data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1
    local paceStr = string.format("%s XP/h", XToLevel.Lib:NumberFormat(math.floor((totalXP / totalT) * 3600)))
    local timeStr = XToLevel.Lib:TimeFormat(totalT)

    local vsPB = L["Dashboard No Prior PB"]
    if data.isGoldSplit then
        vsPB = L["Dashboard PB New"]
    elseif data.splitDelta and data.splitDelta ~= 0 then
        vsPB = XToLevel.Lib:FormatDeltaTime(data.splitDelta) .. " vs PB"
    elseif data.pbDuration then
        vsPB = "PB " .. XToLevel.Lib:TimeFormat(data.pbDuration)
    end

    local cumT = data.cumulativeRuntime or data.cumulativeTime or 0
    local cumStr = (cumT > 0) and XToLevel.Lib:TimeFormat(cumT) or "--"
    local classPB = (data.pbCumulative and data.pbCumulative > 0) and (" (Class PB: " .. XToLevel.Lib:TimeFormat(data.pbCumulative) .. ")") or ""

    local recordBadge = (data.isGoldSplit and " [PB]" or "") .. (data.isGoldClassSplit and " [PBc]" or "")
    local msg = string.format(L["Chat Splits Summary"], charName, tostring(lvl or data.level or ""), timeStr, vsPB, cumStr, classPB, paceStr, recordBadge)
    return self:SanitizeChatString(msg)
end

function VZ:FormatPlaystyleSummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalT = math.max(1, data.activeTime or data.totalTime or 1)
    local soloT = data.soloTime or 0
    local partyT = data.partyTime or 0
    local soloPct = math.max(0, math.min(100, math.floor((soloT / totalT) * 100)))

    local maxM = data.wasInPartyMax or 0
    if data.groupTime then
        for s = 5, 2, -1 do
            if (data.groupTime[s] or 0) > 0 or (data.groupXP and (data.groupXP[s] or 0) > 0) then
                maxM = math.max(maxM, s)
                break
            end
        end
    end
    local peakStr = L["Dashboard Solo No Group"]
    if maxM >= 2 then
        peakStr = (maxM > 5) and string.format(L["Dashboard Raid Party"], maxM) or string.format(L["Dashboard Man Party"], math.min(5, maxM))
    end

    local bestPace, bestLabel = 0, ""
    local groupTiers = { { 1, "Solo" }, { 2, "Duo" }, { 3, "3-man" }, { 4, "4-man" }, { 5, "5-man" } }
    for _, tier in ipairs(groupTiers) do
        local s = tier[1]
        local t = (data.groupTime and data.groupTime[s]) or (s == 1 and soloT) or 0
        local xp = (data.groupXP and data.groupXP[s]) or (s == 1 and (data.soloXP or 0)) or 0
        if t > 0 and xp > 0 then
            local p = math.floor((xp / t) * 3600)
            if p > bestPace then bestPace, bestLabel = p, tier[2] end
        end
    end
    if bestPace == 0 then
        local totalXP = (data.soloXP or 0) + (data.partyXP or 0)
        bestPace = math.floor((totalXP / totalT) * 3600)
        bestLabel = ((100 - soloPct) > 0) and "Group" or "Solo"
    end
    local bestStr = string.format("%s (%s XP/h)", bestLabel, XToLevel.Lib:NumberFormat(bestPace))

    local lvlStr = (lvl == "Summary") and "All" or tostring(lvl or data.level or "")
    local msg = string.format(L["Chat Playstyle Summary"], charName, lvlStr, XToLevel.Lib:TimeFormat(soloT), soloPct, XToLevel.Lib:TimeFormat(partyT), 100 - soloPct, peakStr, bestStr)
    return self:SanitizeChatString(msg)
end

function VZ:FormatXPSourcesSummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalXP = math.max(1, data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1)
    local questsXP = data.questsXP or 0
    local killsXP = data.killsXP or 0
    local questsPct = math.max(0, math.min(100, math.floor((questsXP / totalXP) * 100)))
    local killsPct = math.max(0, math.min(100, math.floor((killsXP / totalXP) * 100)))

    local dungPart = ((data.dungeonsXP or 0) > 0) and string.format(" | Dung: %s (%d%%)", XToLevel.Lib:NumberFormat(data.dungeonsXP), math.floor((data.dungeonsXP / totalXP) * 100)) or ""
    local craftPart = ((data.tradeskillXP or 0) > 0) and string.format(" | Craft: %s (%d%%)", XToLevel.Lib:NumberFormat(data.tradeskillXP), math.floor((data.tradeskillXP / totalXP) * 100)) or ""
    local restedPart = ((data.restedXPConsumed or 0) > 0) and string.format(" | Rested: %s", XToLevel.Lib:NumberFormat(data.restedXPConsumed)) or ""

    local lvlStr = (lvl == "Summary") and "All" or tostring(lvl or data.level or "")
    local msg = string.format(L["Chat XP Sources Summary"], charName, lvlStr, XToLevel.Lib:NumberFormat(totalXP), XToLevel.Lib:NumberFormat(questsXP), questsPct, XToLevel.Lib:NumberFormat(killsXP), killsPct, dungPart, craftPart, restedPart)
    return self:SanitizeChatString(msg)
end

function VZ:FormatEconomySummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName, charClass = self:GetCharacterDisplayName(charKey)
    charName = charName or (UnitName and UnitName("player")) or "Player"
    local currGold = data.goldAtDing or 0
    local netGold = data.netGoldEarned or 0
    local goldStr = (XToLevel.Lib and XToLevel.Lib.FormatMoneyText and XToLevel.Lib:FormatMoneyText(currGold)) or tostring(currGold)
    local netSign = (netGold >= 0) and "+" or "-"
    local netGoldStr = netSign .. ((XToLevel.Lib and XToLevel.Lib.FormatMoneyText and XToLevel.Lib:FormatMoneyText(math.abs(netGold))) or tostring(math.abs(netGold)))

    local charLvl = (lvl == "Summary" and (data.maxLevel or 1))
        or (lvl == "Active" and UnitLevel and UnitLevel("player"))
        or tonumber(lvl) or 1

    local mountStatus
    if self.FormatMountFundStatus then
        local txt = self:FormatMountFundStatus(charLvl, charClass, currGold)
        mountStatus = XToLevel.Lib:StripColors(txt)
    else
        mountStatus = (charLvl >= 40) and "Achieved" or (math.floor((currGold / 1000000) * 100) .. "% Funded")
    end

    local lvlStr = (lvl == "Summary") and "All" or tostring(lvl or data.level or "")
    local msg = string.format(L["Chat Economy Summary"], charName, lvlStr, goldStr, netGoldStr, mountStatus)
    return self:SanitizeChatString(msg)
end

function VZ:FormatDeathIncident(death, charName)
    if not death then return "" end
    local killer = death.killerName or death.hazard or death.cause or "Unknown"
    local loc = death.subzone or death.zone or "Unknown"
    local lvlPart = death.deathLevel and (" [Lv " .. tostring(death.deathLevel) .. "]") or ""
    local coordPart = ""
    if type(death.coords) == "table" and death.coords.x and death.coords.y then
        coordPart = string.format(" (%.1f, %.1f)", death.coords.x, death.coords.y)
    end
    local msg = string.format("[XToLevelF] %s%s died to %s in %s%s", charName or "Player", lvlPart, killer, loc, coordPart)
    return self:SanitizeChatString(msg)
end
