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
local Compat = ns.Compat or (XToLevel and XToLevel.Compat)
local VZ = XToLevel.Visualizer

local function Wipe(t)
    if Compat and Compat.Wipe then return Compat.Wipe(t) end
    if wipe then return wipe(t) elseif table.wipe then return table.wipe(t) end
    for k in pairs(t) do t[k] = nil end
    return t
end

local function IsSecretVal(v)
    if Compat and Compat.IsSecret then return Compat.IsSecret(v) end
    return issecretvalue and issecretvalue(v) or false
end

function VZ:FormatMountFundStatus(charLvl, classToken, currCopper)
    charLvl = tonumber(charLvl) or 1
    currCopper = tonumber(currCopper) or 0
    local cls = type(classToken) == "string" and classToken:upper() or ""
    local isFreeLv40Class = (cls == "PALADIN" or cls == "WARLOCK")

    local REGULAR_COST = 1000000  
    local EPIC_COST    = 10000000 

    if charLvl < 40 and not isFreeLv40Class then
        if currCopper >= REGULAR_COST then
            return "|cFF33FF33" .. L["Dashboard Mount Complete"] .. "|r", { 0.2, 0.9, 0.2, 1 }
        end
        local pctFunded = math.floor((currCopper / REGULAR_COST) * 100)
        local avgPerLvl = currCopper / math.max(1, charLvl)
        if avgPerLvl > 0 then
            local projLvl = math.min(60, math.floor(charLvl + ((REGULAR_COST - currCopper) / avgPerLvl)))
            return string.format(L["Dashboard Mount Projected"], projLvl, pctFunded),
                (projLvl <= 40) and { 0.2, 0.9, 0.2, 1 } or { 1.0, 0.8, 0.2, 1 }
        end
        return string.format(L["Dashboard Mount Funded"], pctFunded), { 1, 1, 1, 1 }
    end

    
    local prefix = (charLvl < 40 and isFreeLv40Class) and (LT("Dashboard Class Mount Prefix", "Lv 40 Class Mount | Epic: ")) or (LT("Dashboard Epic Mount Prefix", "Lv 60 Epic (1000g): "))
    if currCopper >= EPIC_COST then
        return "|cFF33FF33" .. prefix .. LT("Dashboard Epic Mount Funded", "Funded (1000g+)") .. "|r", { 0.2, 0.9, 0.2, 1 }
    end
    local pctEpic = math.floor((currCopper / EPIC_COST) * 100)
    if charLvl < 60 then
        local avgPerLvl = currCopper / math.max(1, charLvl)
        if avgPerLvl > 0 then
            local projLvl = math.floor(charLvl + ((EPIC_COST - currCopper) / avgPerLvl))
            if projLvl <= 60 then
                return string.format("%s%d%% (Est. Lv %d)", prefix, pctEpic, projLvl), { 0.2, 0.9, 0.2, 1 }
            end
        end
    end
    return string.format("%s%d%% Funded", prefix, pctEpic), { 1.0, 0.8, 0.2, 1 }
end

local AcquirePanelPool = function(self, ...) return self:AcquirePanelPool(...) end

local function CreateCard(pool, y, height, title, accentColor, onShiftClick, onLeftClick, clickHint)
    local LAYOUT = VZ.LAYOUT
    local bg = pool:GetTexture("BACKGROUND", { 0.05, 0.07, 0.10, 0.75 })
    bg:SetSize(LAYOUT.cardW, height)
    bg:SetPoint("TOPLEFT", pool.frame, "TOPLEFT", 0, y)

    local accent = pool:GetTexture("BORDER", accentColor or { 1.0, 0.82, 0.0, 0.9 })
    accent:SetSize(LAYOUT.cardW, 2)
    accent:SetPoint("TOPLEFT", bg, "TOPLEFT", 0, 0)

    local titleFs = pool:GetString("GameFontNormalSmall", { 1.0, 0.82, 0.0, 1 })
    titleFs:SetPoint("TOPLEFT", bg, "TOPLEFT", 8, -6)
    titleFs:SetText(title)

    if (onShiftClick or onLeftClick) and pool.GetButton then
        local cardBtn = pool:GetButton()
        cardBtn:SetSize(LAYOUT.cardW, height)
        cardBtn:SetPoint("TOPLEFT", bg, "TOPLEFT", 0, 0)
        if cardBtn.EnableMouse then cardBtn:EnableMouse(true) end
        if cardBtn.EnableMouseWheel then cardBtn:EnableMouseWheel(true) end
        cardBtn:SetScript("OnEnter", function(btnFrame)
            if GameTooltip then
                GameTooltip:SetOwner(btnFrame, "ANCHOR_RIGHT")
                GameTooltip:ClearLines()
                GameTooltip:AddLine(title, 1, 0.82, 0)
                if clickHint then
                    GameTooltip:AddLine(clickHint, 0.4, 0.85, 1.0)
                end
                if onShiftClick then
                    GameTooltip:AddLine(LT("Dashboard Tip Shift Click Chat", "Shift-Click to paste into chat"), 0.2, 1, 0.2)
                end
                if GameTooltip.Show then GameTooltip:Show() end
            end
        end)
        cardBtn:SetScript("OnLeave", function()
            if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
        end)
        cardBtn:SetScript("OnClick", function()
            if onShiftClick and (IsShiftKeyDown() or (IsModifiedClick and IsModifiedClick("CHATLINK"))) then
                onShiftClick()
            elseif onLeftClick then
                onLeftClick()
            end
        end)
        cardBtn:SetScript("OnMouseWheel", function(_, delta)
            local scroll = pool.scrollFrame or (VZ and VZ.overviewScroll)
            if scroll and scroll.GetVerticalScroll and scroll.SetVerticalScroll then
                local cur = scroll:GetVerticalScroll()
                local maxS = (scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()) or 0
                scroll:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 20))))
            end
        end)
    end

    return bg, y - height - 8
end

local function AddCardRow(pool, parentBg, yRel, leftText, rightText, leftColor, rightColor)
    local LAYOUT = VZ.LAYOUT
    local leftFs = pool:GetString("GameFontHighlightSmall", leftColor or { 0.8, 0.8, 0.8, 1 })
    leftFs:SetPoint("TOPLEFT", parentBg, "TOPLEFT", 10, yRel)
    leftFs:SetText(leftText or "")

    local rightFs = pool:GetString("GameFontHighlightSmall", rightColor or { 1, 1, 1, 1 })
    rightFs:SetPoint("TOPRIGHT", parentBg, "TOPLEFT", LAYOUT.cardW - 10, yRel)
    rightFs:SetJustifyH("RIGHT")
    rightFs:SetText(rightText or "")

    return leftFs, rightFs
end

function VZ:AcquireTimelineRow(parent)
    local LAYOUT = self.LAYOUT
    local r = table.remove(self.timelineRowPool) or CreateFrame("Frame", nil, parent)
    r:SetSize(LAYOUT.contentW, 18)
    if not r.text then
        local text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", r, "LEFT", 5, 0)
        text:SetPoint("RIGHT", r, "RIGHT", -5, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        r.text = text
    end
    self:ApplyFont(r.text, "GameFontHighlightSmall")
    r:Show()
    table.insert(self.usedTimelineRows, r)
    return r
end

function VZ:WipeTimelineRows()
    for _, r in ipairs(self.usedTimelineRows) do
        r:Hide()
        r.itemLink = nil
        r:EnableMouse(false)
        r:SetScript("OnEnter", nil)
        r:SetScript("OnLeave", nil)
        r:SetScript("OnMouseUp", nil)
        r:SetScript("OnMouseWheel", nil)
        table.insert(self.timelineRowPool, r)
    end
    Wipe(self.usedTimelineRows)
end

function VZ:OnGetItemInfoReceived()
    if not self.hasPendingTimelineItems then return end
    if not (self.frame and self.frame:IsShown() and self.activeTab == 5) then return end
    if self.itemRedrawPending then return end

    self.itemRedrawPending = true
    local timerFn = (C_Timer and C_Timer.After) or function(_, cb) cb() end
    timerFn(0.25, function()
        self.itemRedrawPending = false
        if self.frame and self.frame:IsShown() and self.activeTab == 5 then
            self:RenderDetails()
        end
    end)
end

local function OpenMapForDeath(death)
    if not death then return end
    local mapID = death.mapID
    if not mapID and death.zone and XToLevel.DeathMarks and XToLevel.DeathMarks.GetMapIDForZone then
        mapID = XToLevel.DeathMarks:GetMapIDForZone(death.zone)
    end
    if not mapID then return end

    local x, y = nil, nil
    if type(death.coords) == "table" then
        x, y = tonumber(death.coords.x), tonumber(death.coords.y)
    end
    local label = (death.killerName or death.hazard or "Death") .. " (" .. (death.subzone or death.zone or "") .. ")"

    if XToLevel.DeathMarks and XToLevel.DeathMarks.OpenMapToDeath then
        XToLevel.DeathMarks:OpenMapToDeath(mapID, x, y, label)
        return
    end
    if WorldMapFrame then
        if not WorldMapFrame:IsShown() and ToggleWorldMap then
            pcall(ToggleWorldMap)
        end
        if WorldMapFrame.SetMapID then
            pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapID)
        end
    end
end

local function RenderPlaystyleCard(self, pool, yPos, data, lvl)
    local LAYOUT = self.LAYOUT
    local totalT = math.max(1, data.activeTime or data.totalTime or 1)
    local totalXP = math.max(1, data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1)
    local soloR = math.max(0.001, math.min(1, (data.soloTime or 0) / totalT))
    local elapsedReal = (data.endTime and data.startTime) and (data.endTime - data.startTime) or totalT
    if elapsedReal < totalT then elapsedReal = totalT end

    local groupTiers = {
        { id = 1, label = L["Dashboard Tier 1"], color = { 0.2, 0.8, 0.2, 1 } },
        { id = 2, label = L["Dashboard Tier 2"], color = { 0.3, 0.7, 1.0, 1 } },
        { id = 3, label = L["Dashboard Tier 3"], color = { 0.4, 0.6, 1.0, 1 } },
        { id = 4, label = L["Dashboard Tier 4"], color = { 0.6, 0.5, 1.0, 1 } },
        { id = 5, label = L["Dashboard Tier 5"], color = { 0.8, 0.4, 1.0, 1 } },
    }

    local activeTiers, maxGroupPace, activeGroupCount = {}, 0, 0
    for _, tier in ipairs(groupTiers) do
        local s = tier.id
        local t = (data.groupTime and data.groupTime[s]) or (s == 1 and (data.soloTime or 0)) or 0
        local xp = (data.groupXP and data.groupXP[s]) or (s == 1 and (data.soloXP or 0)) or 0
        if not data.groupTime and s == 1 and (data.partyTime or 0) == 0 then
            t, xp = totalT, totalXP
        end
        local pace = (t > 0 and xp > 0) and math.floor((xp / t) * 3600) or 0
        if s == 1 or t > 0 or xp > 0 then
            table.insert(activeTiers, {
                id = s, label = tier.label, color = tier.color,
                time = t, xp = xp, pace = pace,
                pct = math.floor((t / totalT) * 100),
            })
            if s > 1 and (t > 0 or xp > 0) then activeGroupCount = activeGroupCount + 1 end
            if pace > maxGroupPace and t >= 30 then maxGroupPace = pace end
        end
    end

    local showSoloOnlyNotice = (activeGroupCount == 0 and (data.partyTime or 0) == 0)
    local showLegacyGroupRow = (activeGroupCount == 0 and (data.partyTime or 0) > 0 and not data.groupTime)
    local eatSec = math.floor((tonumber(data.eatingTime) or 0) + 0.5)
    local drinkSec = math.floor((tonumber(data.drinkingTime) or 0) + 0.5)
    local consumptionRows = (eatSec >= 1 and 1 or 0) + (drinkSec >= 1 and 1 or 0)
    local numRows = #activeTiers + ((showSoloOnlyNotice or showLegacyGroupRow) and 1 or 0) + consumptionRows
    local cardTitle = data.isSummary and LT("Dashboard Card Run Playstyle", "Run-Wide Playstyle & Group Dynamics") or L["Dashboard Card Playstyle"]

    local card2, nextY2 = CreateCard(pool, yPos, 106 + (numRows * 16), cardTitle, { 0.3, 0.7, 1.0, 0.9 }, function()
        self:InsertTextIntoChat(self:FormatPlaystyleSummary(lvl, self:GetSelectedCharacterKey()))
    end)

    local soloBarBg = pool:GetTexture("BACKGROUND", { 0.08, 0.08, 0.08, 0.9 })
    soloBarBg:SetSize(LAYOUT.barW, 12)
    soloBarBg:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, -24)

    local soloBar = pool:GetTexture("ARTWORK", { 0.2, 0.8, 0.2, 1.0 })
    soloBar:SetSize(math.max(1, LAYOUT.barW * soloR), 12)
    soloBar:SetPoint("LEFT", soloBarBg, "LEFT", 0, 0)

    local partyBar = pool:GetTexture("ARTWORK", { 0.2, 0.5, 1.0, 1.0 })
    partyBar:SetSize(math.max(1, LAYOUT.barW * (1 - soloR)), 12)
    partyBar:SetPoint("LEFT", soloBar, "RIGHT", 0, 0)

    local soloPct = math.floor(soloR * 100)
    AddCardRow(pool, card2, -42,
        string.format(L["Dashboard Solo Play"], XToLevel.Lib:TimeFormat(data.soloTime or 0), soloPct),
        string.format(L["Dashboard Group Play"], XToLevel.Lib:TimeFormat(data.partyTime or 0), 100 - soloPct))

    local curY = -58
    local cW = LAYOUT.cardW
    local tblCols = {
        { x = 10,                    w = math.floor(cW * 0.33), align = "LEFT" },
        { x = math.floor(cW * 0.36), w = math.floor(cW * 0.20), align = "RIGHT" },
        { x = math.floor(cW * 0.57), w = math.floor(cW * 0.20), align = "RIGHT" },
        { x = math.floor(cW * 0.77), w = math.max(60, cW - math.floor(cW * 0.77) - 10), align = "RIGHT" },
    }
    local hdrTexts = { L["Dashboard Col Pacing"], L["Dashboard Col TimePct"], L["Dashboard Col XPGained"], L["Dashboard Col AvgPace"] }
    for ci, col in ipairs(tblCols) do
        local hdrFs = pool:GetString("GameFontHighlightSmall", (ci == 1) and { 1.0, 0.82, 0.0, 1 } or { 0.6, 0.6, 0.6, 1 })
        hdrFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
        if hdrFs.SetWidth then hdrFs:SetWidth(col.w) end
        hdrFs:SetJustifyH(col.align)
        hdrFs:SetText(hdrTexts[ci])
    end

    local hdrSep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
    hdrSep:SetSize(LAYOUT.barW, 1)
    hdrSep:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, curY - 12)
    curY = curY - 16

    for _, entry in ipairs(activeTiers) do
        local fastestBadge, paceColor = "", { 0.53, 0.53, 0.53, 1 }
        if entry.pace > 0 and entry.pace == maxGroupPace and #activeTiers > 1 and entry.time >= 30 then
            fastestBadge, paceColor = " [*]", { 0.2, 1.0, 0.2, 1 }
        elseif entry.pace > 0 then
            paceColor = { 1.0, 1.0, 0.53, 1 }
        end
        local rowData = {
            { "  " .. entry.label, entry.color },
            { string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(entry.time), entry.pct), { 0.8, 0.8, 0.8, 1 } },
            { string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(entry.xp)), { 0.8, 0.8, 0.8, 1 } },
            { ((entry.pace > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(entry.pace)) or "--") .. fastestBadge, paceColor },
        }
        for ci, col in ipairs(tblCols) do
            local cellFs = pool:GetString("GameFontHighlightSmall", rowData[ci][2])
            cellFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
            if cellFs.SetWidth then cellFs:SetWidth(col.w) end
            cellFs:SetJustifyH(col.align)
            cellFs:SetText(rowData[ci][1])
        end
        curY = curY - 16
    end

    if showSoloOnlyNotice then
        local soloNotice = { L["Dashboard Group Play 2-5"], "--", "0%", L["Dashboard Pure Solo"] }
        for ci, col in ipairs(tblCols) do
            local cellFs = pool:GetString("GameFontHighlightSmall", { 0.5, 0.5, 0.5, 1 })
            cellFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
            if cellFs.SetWidth then cellFs:SetWidth(col.w) end
            cellFs:SetJustifyH(col.align)
            cellFs:SetText(soloNotice[ci])
        end
        curY = curY - 16
    elseif showLegacyGroupRow then
        local legacyPace = (data.partyTime > 0 and (data.partyXP or 0) > 0) and math.floor(((data.partyXP or 0) / data.partyTime) * 3600) or 0
        local legacyRow = {
            { L["Dashboard Group Play Legacy"], { 0.3, 0.7, 1.0, 1 } },
            { string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(data.partyTime), 100 - soloPct), { 0.8, 0.8, 0.8, 1 } },
            { string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(data.partyXP or 0)), { 0.8, 0.8, 0.8, 1 } },
            { (legacyPace > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(legacyPace)) or "--", { 1, 1, 0.53, 1 } },
        }
        for ci, col in ipairs(tblCols) do
            local cellFs = pool:GetString("GameFontHighlightSmall", legacyRow[ci][2])
            cellFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
            if cellFs.SetWidth then cellFs:SetWidth(col.w) end
            cellFs:SetJustifyH(col.align)
            cellFs:SetText(legacyRow[ci][1])
        end
        curY = curY - 16
    end

    local maxM = data.wasInPartyMax or 0
    if data.groupTime then
        for s = 5, 2, -1 do
            if (data.groupTime[s] or 0) > 0 or (data.groupXP and (data.groupXP[s] or 0) > 0) then
                maxM = math.max(maxM, s)
                break
            end
        end
    end
    local groupComp = L["Dashboard Solo No Group"]
    if maxM >= 2 then
        groupComp = (maxM > 5) and string.format(L["Dashboard Raid Party"], maxM) or string.format(L["Dashboard Man Party"], math.min(5, maxM))
    end
    AddCardRow(pool, card2, curY, L["Dashboard Row Peak Party"], groupComp, nil, { 0.3, 0.7, 1.0, 1 })
    curY = curY - 16
    AddCardRow(pool, card2, curY, L["Dashboard Row Calendar Duration"], XToLevel.Lib:TimeFormat(elapsedReal), nil, { 0.7, 0.7, 0.7, 1 })
    if eatSec >= 1 then
        curY = curY - 16
        local eatPct = math.floor((eatSec / totalT) * 100)
        AddCardRow(pool, card2, curY, L["Dashboard Row Eating Time"], string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(eatSec), eatPct), nil, { 1.0, 0.65, 0.25, 1 })
    end
    if drinkSec >= 1 then
        curY = curY - 16
        local drinkPct = math.floor((drinkSec / totalT) * 100)
        AddCardRow(pool, card2, curY, L["Dashboard Row Drinking Time"], string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(drinkSec), drinkPct), nil, { 0.35, 0.75, 1.0, 1 })
    end
    return nextY2
end

function VZ:RenderOverviewTab(charRuns, selectedChars, lvl)
    local LAYOUT = self.LAYOUT
    self.overviewPanel:Show()
    local pool = AcquirePanelPool(self, "overviewPool", self.overviewContent, self.overviewScroll)
    local isSummary = (lvl == "Summary")
    local primaryRun = charRuns[1]
    local primaryData = primaryRun.data or (charRuns[2] and charRuns[2].data) or (charRuns[3] and charRuns[3].data)
    local yPos = -5

    if #selectedChars == 1 then
        local data = primaryData
        local totalT = math.max(1, data.activeTime or data.totalTime or 1)
        local totalXP = math.max(1, data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1)

        if isSummary then
            
            local rangeStr = (data.minLevel and data.maxLevel)
                and ((data.minLevel == data.maxLevel) and ("Lv " .. data.minLevel) or string.format("Lv %d-%d", data.minLevel, data.maxLevel))
                or LT("Dashboard All Levels", "All Levels")
            local c1Title = string.format(LT("Dashboard Card Run Summary", "Full Run Summary (%s)"), rangeStr)
            local card1, nextY = CreateCard(pool, yPos, 142, c1Title, { 1.0, 0.82, 0.0, 0.9 }, function()
                self:InsertTextIntoChat(self:FormatRunSummary(self:GetSelectedCharacterKey()))
            end)
            yPos = nextY

            local trackedStr = data.includesActive
                and string.format("%d completed + active (%s)", data.completedCount, rangeStr)
                or string.format("%d completed (%s)", data.completedCount, rangeStr)
            AddCardRow(pool, card1, -24, LT("Dashboard Run Levels Tracked", "Levels Tracked:"), trackedStr, nil, { 1, 1, 1, 1 })
            AddCardRow(pool, card1, -40, LT("Dashboard Run Total Time", "Total Active Time:"), XToLevel.Lib:TimeFormat(totalT), nil, { 1.0, 0.82, 0.0, 1 })
            AddCardRow(pool, card1, -56, L["Dashboard Row Cumulative"], XToLevel.Lib:TimeFormat(data.cumulativeTime or totalT), nil, { 0.4, 0.8, 1.0, 1 })

            local overallPace = math.floor((totalXP / totalT) * 3600)
            AddCardRow(pool, card1, -72, L["Dashboard Row Avg Pace"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(overallPace)), nil, { 0.2, 0.9, 0.2, 1 })

            local fastStr = data.fastestLevel
                and string.format("Lv %d (%s)", data.fastestLevel.level, XToLevel.Lib:TimeFormat(data.fastestLevel.time))
                or "--"
            AddCardRow(pool, card1, -88, LT("Dashboard Run Fastest Level", "Fastest Level Split:"), fastStr, nil, { 0.3, 1.0, 0.3, 1 })

            local slowStr = data.slowestLevel
                and string.format("Lv %d (%s)", data.slowestLevel.level, XToLevel.Lib:TimeFormat(data.slowestLevel.time))
                or "--"
            AddCardRow(pool, card1, -104, LT("Dashboard Run Slowest Level", "Slowest Level Split:"), slowStr, nil, { 1.0, 0.65, 0.3, 1 })

            local bestPaceStr = data.bestPaceLevel
                and string.format("Lv %d (%s XP/h) | PBs: %d", data.bestPaceLevel.level, XToLevel.Lib:NumberFormat(data.bestPaceLevel.pace), data.pbSplitsCount or 0)
                or string.format("PB Splits: %d", data.pbSplitsCount or 0)
            AddCardRow(pool, card1, -120, LT("Dashboard Run Peak Level Pace", "Peak Level Pace:"), bestPaceStr, nil, { 1.0, 0.82, 0.0, 1 })
        else
            
            local card1, nextY = CreateCard(pool, yPos, 126, L["Dashboard Card Splits"], { 1.0, 0.82, 0.0, 0.9 }, function()
                self:InsertTextIntoChat(self:FormatSplitsSummary(lvl, self:GetSelectedCharacterKey()))
            end)
            yPos = nextY
            AddCardRow(pool, card1, -24, L["Dashboard Row Active Playtime"], XToLevel.Lib:TimeFormat(totalT), nil, { 1, 1, 1, 1 })

            local pbTime = data.pbDuration or data.bestSplit
            local pbStatus, pbColor = L["Dashboard No Prior PB"], { 0.7, 0.7, 0.7, 1 }
            if data.isGoldSplit then
                pbStatus, pbColor = "|cFFFFD100" .. L["Dashboard PB New"] .. "|r", { 1.0, 0.82, 0.0, 1 }
            elseif data.splitDelta and data.splitDelta ~= 0 then
                pbStatus = XToLevel.Lib:FormatDeltaTime(data.splitDelta) .. (pbTime and string.format(L["Dashboard PB Value"], XToLevel.Lib:TimeFormat(pbTime)) or "")
            elseif pbTime then
                pbStatus = L["Dashboard PB Prefix"] .. XToLevel.Lib:TimeFormat(pbTime)
            end
            AddCardRow(pool, card1, -40, L["Dashboard Row Split vs PB"], pbStatus, nil, pbColor)

            local cumDuration = data.cumulativeRuntime or data.cumulativeTime
            local cumStr = (cumDuration and cumDuration > 0) and XToLevel.Lib:TimeFormat(cumDuration) or L["Dashboard Not Available"]
            if data.estimated and cumDuration and cumDuration > 0 then
                cumStr = string.format(L["Dashboard Row Class PB Est"], cumStr)
            end
            AddCardRow(pool, card1, -56, L["Dashboard Row Cumulative"], cumStr, nil, { 0.4, 0.8, 1.0, 1 })

            local pbcTime = data.pbCumulative
            local pbcText, pbcColor, pbcLabelColor
            if pbcTime and pbcTime > 0 then
                local pbcClass = data.pbClass
                pbcColor = XToLevel.Lib:GetClassColorRGBA(pbcClass)
                pbcLabelColor = { pbcColor[1] * 0.72, pbcColor[2] * 0.72, pbcColor[3] * 0.72, 1 }
                pbcText = XToLevel.Lib:TimeFormat(pbcTime)
                if data.pbEstimated then pbcText = string.format(L["Dashboard Row Class PB Est"], pbcText) end
            else
                pbcText, pbcColor, pbcLabelColor = L["Dashboard Row Class PB None"], { 0.55, 0.55, 0.55, 1 }, nil
            end
            AddCardRow(pool, card1, -72, L["Dashboard Row Class PB"], pbcText, pbcLabelColor, pbcColor)

            local pace = math.floor((totalXP / totalT) * 3600)
            AddCardRow(pool, card1, -88, L["Dashboard Row Avg Pace"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(pace)), nil, { 0.2, 0.9, 0.2, 1 })
            AddCardRow(pool, card1, -104, LT("Dashboard Row Source", "Data Source"), data.source or "XToLevelF", nil, { 0.7, 0.85, 1.0, 1 })
        end

        
        yPos = RenderPlaystyleCard(self, pool, yPos, data, lvl)

        
        local xpCardHeight = 64
        if (data.dungeonsXP or 0) > 0 then xpCardHeight = xpCardHeight + 16 end
        if (data.tradeskillXP or 0) > 0 then xpCardHeight = xpCardHeight + 16 end
        if (data.explorationXP or 0) > 0 then xpCardHeight = xpCardHeight + 16 end
        if (data.restedXPConsumed or 0) > 0 then xpCardHeight = xpCardHeight + 16 end
        if isSummary then xpCardHeight = xpCardHeight + 16 end

        local card3, nextY3 = CreateCard(pool, yPos, xpCardHeight, L["Dashboard Card XpSources"], { 0.4, 0.9, 0.4, 0.9 }, function()
            self:InsertTextIntoChat(self:FormatXPSourcesSummary(lvl, self:GetSelectedCharacterKey()))
        end)
        yPos = nextY3

        local curY = -24
        if isSummary then
            AddCardRow(pool, card3, curY, LT("Dashboard Run Total XP", "Total XP Earned:"), string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(totalXP)), nil, { 1.0, 0.82, 0.0, 1 })
            curY = curY - 16
        end
        AddCardRow(pool, card3, curY, L["Dashboard Row Kills XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.killsXP or 0), math.floor(((data.killsXP or 0) / totalXP) * 100)))
        curY = curY - 16
        AddCardRow(pool, card3, curY, L["Dashboard Row Quests XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.questsXP or 0), math.floor(((data.questsXP or 0) / totalXP) * 100)))
        curY = curY - 16
        if (data.dungeonsXP or 0) > 0 then
            AddCardRow(pool, card3, curY, L["Dashboard Row Dungeons XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.dungeonsXP), math.floor((data.dungeonsXP / totalXP) * 100)), nil, { 0.3, 0.6, 1.0, 1 })
            curY = curY - 16
        end
        if (data.tradeskillXP or 0) > 0 then
            AddCardRow(pool, card3, curY, L["Dashboard Row Crafting XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.tradeskillXP), math.floor((data.tradeskillXP / totalXP) * 100)), nil, { 0.5, 1.0, 0.7, 1 })
            curY = curY - 16
        end
        if (data.explorationXP or 0) > 0 then
            AddCardRow(pool, card3, curY, LT("Dashboard Row Exploration XP", "Exploration XP:"), string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.explorationXP), math.floor((data.explorationXP / totalXP) * 100)), nil, { 0.6, 0.85, 1.0, 1 })
            curY = curY - 16
        end
        if (data.restedXPConsumed or 0) > 0 then
            AddCardRow(pool, card3, curY, L["Dashboard Row Rested XP"], string.format(L["Dashboard XP Plain Colored"], XToLevel.Lib:NumberFormat(data.restedXPConsumed)), nil, { 0.2, 0.9, 0.2, 1 })
        end

        
        local card4, nextY4 = CreateCard(pool, yPos, 80, L["Dashboard Card Economy"], { 1.0, 0.7, 0.2, 0.9 }, function()
            self:InsertTextIntoChat(self:FormatEconomySummary(lvl, self:GetSelectedCharacterKey()))
        end)
        yPos = nextY4

        local goldLabel = (lvl == "Active" or isSummary) and L["Dashboard Gold Current"] or L["Dashboard Gold At Ding"]
        AddCardRow(pool, card4, -24, goldLabel, XToLevel.Lib:FormatMoney(data.goldAtDing or 0))

        local netGold = data.netGoldEarned or 0
        local netSign = (netGold >= 0) and "|cFF33FF33+ " or "|cFFFF3333- "
        AddCardRow(pool, card4, -40, L["Dashboard Row Net Gold"], netSign .. XToLevel.Lib:FormatMoney(math.abs(netGold)) .. "|r")

        local gph = math.floor((netGold / totalT) * 3600)
        local gphSign = (gph >= 0) and "|cFF33FF33+ " or "|cFFFF3333- "
        AddCardRow(pool, card4, -56, LT("Dashboard Row Gold Per Hour", "Gold / Hour:"), gphSign .. XToLevel.Lib:FormatMoney(math.abs(gph)) .. "/hr|r")

        local charLvl = (isSummary and (data.maxLevel or primaryRun.charLevel))
            or (lvl == "Active" and UnitLevel and UnitLevel("player"))
            or tonumber(lvl) or 1
        local mountStatus, mountColor = self:FormatMountFundStatus(charLvl, primaryRun.class, data.goldAtDing or 0)
        AddCardRow(pool, card4, -72, L["Dashboard Row Mount Fund"], mountStatus, nil, mountColor)

        pool:Flush()
        self.overviewContent:SetHeight(math.abs(yPos) + 15)
    else
        
        
        local c1Height = 28 + (#charRuns * 40)
        local c1Title = isSummary and LT("Dashboard Card Run Compare", "Full Run Comparison (All Tracked Levels)") or L["Dashboard Card Splits Compare"]
        local card1, nextY1 = CreateCard(pool, yPos, c1Height, c1Title, { 1.0, 0.82, 0.0, 0.9 }, function()
            self:InsertTextIntoChat(self:FormatSplitsSummary(lvl, self:GetSelectedCharacterKey()))
        end)
        yPos = nextY1

        local baselineT = charRuns[1].data and (charRuns[1].data.activeTime or charRuns[1].data.totalTime)
        local rowY = -24
        for _, run in ipairs(charRuns) do
            local col, d = run.color, run.data
            if d then
                local t = math.max(1, d.activeTime or d.totalTime or 1)
                local pace = math.floor(((d.totalXP or 1) / t) * 3600)
                local deltaStr = ""
                if run.index == 1 then
                    deltaStr = L["Dashboard Delta Baseline"]
                elseif baselineT then
                    local diff = t - baselineT
                    if diff < 0 then
                        deltaStr = string.format(L["Dashboard Delta Faster"], XToLevel.Lib:TimeFormat(math.abs(diff)))
                    elseif diff > 0 then
                        deltaStr = string.format(L["Dashboard Delta Slower"], XToLevel.Lib:TimeFormat(diff))
                    else
                        deltaStr = L["Dashboard Delta Tied"]
                    end
                end
                AddCardRow(pool, card1, rowY,
                    string.format("%s[%d] %s:|r %s%s", col.hex, run.index, run.name, XToLevel.Lib:TimeFormat(t), deltaStr),
                    string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(pace)), nil, { 0.2, 0.9, 0.2, 1 })

                if isSummary then
                    local rStr = (d.minLevel and d.maxLevel) and string.format("Lv %d-%d (%d lvls)", d.minLevel, d.maxLevel, d.levelCount or 0) or "--"
                    local subRight = string.format("Quests: %d | Deaths: %d", d.totalQuests or 0, d.totalDeaths or 0)
                    AddCardRow(pool, card1, rowY - 16, "  " .. rStr, subRight, { 0.7, 0.7, 0.7, 1 }, { 0.8, 0.8, 0.8, 1 })
                else
                    local pbcTime = d.pbCumulative
                    local pbcText, pbcColor
                    if pbcTime and pbcTime > 0 then
                        pbcColor = XToLevel.Lib:GetClassColorRGBA(d.pbClass or run.class)
                        pbcText = L["Dashboard Row Class PB"] .. " " .. XToLevel.Lib:TimeFormat(pbcTime)
                        if d.pbEstimated then pbcText = "~" .. pbcText end
                    else
                        pbcText = L["Dashboard Row Class PB"] .. " " .. L["Dashboard Row Class PB None"]
                        pbcColor = { 0.55, 0.55, 0.55, 1 }
                    end
                    AddCardRow(pool, card1, rowY - 16, pbcText, nil, pbcColor, nil)
                end
            else
                AddCardRow(pool, card1, rowY, string.format("%s[%d] %s:|r |cFF888888" .. L["Dashboard No Data For Level"] .. "|r", col.hex, run.index, run.name, tostring(lvl)), "--", nil, { 0.5, 0.5, 0.5, 1 })
                AddCardRow(pool, card1, rowY - 16, L["Dashboard Row Class PB"] .. " " .. L["Dashboard Row Class PB None"], nil, { 0.45, 0.45, 0.45, 1 }, nil)
            end
            rowY = rowY - 40
        end

        
        local card2, nextY2 = CreateCard(pool, yPos, 24 + (#charRuns * 48), L["Dashboard Card Playstyle Compare"], { 0.3, 0.7, 1.0, 0.9 }, function()
            self:InsertTextIntoChat(self:FormatPlaystyleSummary(lvl, self:GetSelectedCharacterKey()))
        end)
        yPos = nextY2

        local rowY2 = -22
        for _, run in ipairs(charRuns) do
            local col, d = run.color, run.data
            if d then
                local totalT = math.max(1, d.activeTime or d.totalTime or 1)
                local soloT, partyT = d.soloTime or 0, d.partyTime or 0
                local soloR = math.max(0.001, math.min(1, soloT / totalT))
                local soloPct = math.floor(soloR * 100)

                local barBg = pool:GetTexture("BACKGROUND", { 0.08, 0.08, 0.08, 0.9 })
                barBg:SetSize(LAYOUT.barW, 8)
                barBg:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, rowY2)

                local barSolo = pool:GetTexture("ARTWORK", col.barSolo)
                barSolo:SetSize(math.max(1, LAYOUT.barW * soloR), 8)
                barSolo:SetPoint("LEFT", barBg, "LEFT", 0, 0)

                local barParty = pool:GetTexture("ARTWORK", col.barParty)
                barParty:SetSize(math.max(1, LAYOUT.barW * (1 - soloR)), 8)
                barParty:SetPoint("LEFT", barSolo, "RIGHT", 0, 0)

                local maxM = d.wasInPartyMax or 0
                local groupComp = (maxM >= 2) and string.format(L["Dashboard Peak Party Short"], math.min(5, maxM)) or L["Dashboard Solo"]
                AddCardRow(pool, card2, rowY2 - 12,
                    string.format("%s[%d] %s:|r " .. L["Dashboard Solo Group Split"], col.hex, run.index, run.name, soloPct, 100 - soloPct),
                    string.format(L["Dashboard Row Peak"], groupComp))

                local sXP = (d.groupXP and d.groupXP[1]) or d.soloXP or 0
                local pXP = d.partyXP or 0
                local sPaceStr = (soloT > 0 and sXP > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(math.floor((sXP / soloT) * 3600))) or "--"
                local pPaceStr = (partyT > 0 and pXP > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(math.floor((pXP / partyT) * 3600))) or "--"
                AddCardRow(pool, card2, rowY2 - 26, string.format(L["Dashboard Solo Pace"], sPaceStr), string.format(L["Dashboard Group Pace"], pPaceStr), { 0.7, 0.7, 0.7, 1 }, { 0.7, 0.7, 0.7, 1 })
            else
                AddCardRow(pool, card2, rowY2 - 6, string.format("%s[%d] %s:|r |cFF888888No data|r", col.hex, run.index, run.name), "--", nil, { 0.5, 0.5, 0.5, 1 })
            end
            rowY2 = rowY2 - 46
        end

        
        local cW = LAYOUT.cardW
        local c3Cols = {
            { x = 10,                    w = math.floor(cW * 0.28), align = "LEFT" },
            { x = math.floor(cW * 0.28), w = math.floor(cW * 0.18), align = "RIGHT" },
            { x = math.floor(cW * 0.46), w = math.floor(cW * 0.18), align = "RIGHT" },
            { x = math.floor(cW * 0.64), w = math.floor(cW * 0.18), align = "RIGHT" },
            { x = math.floor(cW * 0.82), w = math.max(60, cW - math.floor(cW * 0.82) - 10), align = "RIGHT" },
        }
        local rowH = 18
        local card3, nextY3 = CreateCard(pool, yPos, 44 + (#charRuns * rowH), L["Dashboard Card XpSources Compare"], { 0.4, 0.9, 0.4, 0.9 }, function()
            self:InsertTextIntoChat(self:FormatXPSourcesSummary(lvl, self:GetSelectedCharacterKey()))
        end)
        yPos = nextY3

        local c3Hdr = { L["Dashboard Character"], L["Player Quests"], L["Player Kills"], L["Player Dungeons"], L["Dashboard Col XPGained"] }
        local curY3 = -22
        for ci, colDef in ipairs(c3Cols) do
            local fs = pool:GetString("GameFontHighlightSmall", (ci == 1) and { 1.0, 0.82, 0.0, 1 } or { 0.6, 0.6, 0.6, 1 })
            fs:SetPoint("TOPLEFT", card3, "TOPLEFT", colDef.x, curY3)
            if fs.SetWidth then fs:SetWidth(colDef.w) end
            fs:SetJustifyH(colDef.align)
            fs:SetText(c3Hdr[ci])
        end
        local c3Sep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
        c3Sep:SetSize(LAYOUT.barW, 1)
        c3Sep:SetPoint("TOPLEFT", card3, "TOPLEFT", 10, curY3 - 12)
        curY3 = curY3 - 18

        for _, run in ipairs(charRuns) do
            local col, d = run.color, run.data
            local cells
            if d then
                local totXP = math.max(1, d.totalXP or ((d.soloXP or 0) + (d.partyXP or 0)) or 1)
                local qXP, kXP, dXP = d.questsXP or 0, d.killsXP or 0, d.dungeonsXP or 0
                cells = {
                    { string.format("%s[%d] %s|r", col.hex, run.index, run.name), { 1, 1, 1, 1 } },
                    { string.format("%d%% (%s)", math.floor((qXP / totXP) * 100), XToLevel.Lib:ShrinkNumber(qXP)), { 0.8, 0.8, 0.8, 1 } },
                    { string.format("%d%% (%s)", math.floor((kXP / totXP) * 100), XToLevel.Lib:ShrinkNumber(kXP)), { 0.8, 0.8, 0.8, 1 } },
                    { (dXP > 0) and string.format("%d%% (%s)", math.floor((dXP / totXP) * 100), XToLevel.Lib:ShrinkNumber(dXP)) or "--", (dXP > 0) and { 0.3, 0.7, 1.0, 1 } or { 0.5, 0.5, 0.5, 1 } },
                    { XToLevel.Lib:ShrinkNumber(totXP), { 1.0, 0.82, 0.0, 1 } },
                }
            else
                cells = {
                    { string.format("%s[%d] %s|r", col.hex, run.index, run.name), { 0.5, 0.5, 0.5, 1 } },
                    { "--", { 0.5, 0.5, 0.5, 1 } }, { "--", { 0.5, 0.5, 0.5, 1 } },
                    { "--", { 0.5, 0.5, 0.5, 1 } }, { "--", { 0.5, 0.5, 0.5, 1 } },
                }
            end
            for ci, colDef in ipairs(c3Cols) do
                local fs = pool:GetString("GameFontHighlightSmall", cells[ci][2])
                fs:SetPoint("TOPLEFT", card3, "TOPLEFT", colDef.x, curY3)
                if fs.SetWidth then fs:SetWidth(colDef.w) end
                fs:SetJustifyH(colDef.align)
                fs:SetText(cells[ci][1])
            end
            curY3 = curY3 - rowH
        end

        
        local c4Cols = {
            { x = 10,                    w = math.floor(cW * 0.32), align = "LEFT" },
            { x = math.floor(cW * 0.34), w = math.floor(cW * 0.20), align = "RIGHT" },
            { x = math.floor(cW * 0.54), w = math.floor(cW * 0.20), align = "RIGHT" },
            { x = math.floor(cW * 0.74), w = math.max(80, cW - math.floor(cW * 0.74) - 10), align = "RIGHT" },
        }
        local card4, nextY4 = CreateCard(pool, yPos, 44 + (#charRuns * rowH), L["Dashboard Card Economy Compare"], { 1.0, 0.7, 0.2, 0.9 }, function()
            self:InsertTextIntoChat(self:FormatEconomySummary(lvl, self:GetSelectedCharacterKey()))
        end)
        yPos = nextY4

        local c4Hdr = { L["Dashboard Character"], L["Dashboard Col GoldDing"], L["Dashboard Col NetGold"], L["Dashboard Col MountFund"] }
        local curY4 = -22
        for ci, colDef in ipairs(c4Cols) do
            local fs = pool:GetString("GameFontHighlightSmall", (ci == 1) and { 1.0, 0.82, 0.0, 1 } or { 0.6, 0.6, 0.6, 1 })
            fs:SetPoint("TOPLEFT", card4, "TOPLEFT", colDef.x, curY4)
            if fs.SetWidth then fs:SetWidth(colDef.w) end
            fs:SetJustifyH(colDef.align)
            fs:SetText(c4Hdr[ci])
        end
        local c4Sep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
        c4Sep:SetSize(LAYOUT.barW, 1)
        c4Sep:SetPoint("TOPLEFT", card4, "TOPLEFT", 10, curY4 - 12)
        curY4 = curY4 - 18

        for _, run in ipairs(charRuns) do
            local col, d = run.color, run.data
            local cells
            if d then
                local goldAtDing, netGold = d.goldAtDing or 0, d.netGoldEarned or 0
                local netSign = (netGold >= 0) and "|cFF33FF33+ " or "|cFFFF3333- "
                local charLvl = (isSummary and (d.maxLevel or run.charLevel)) or (lvl == "Active" and run.charLevel) or tonumber(lvl) or 1
                local mTxt, mCol = self:FormatMountFundStatus(charLvl, run.class, goldAtDing)
                cells = {
                    { string.format("%s[%d] %s|r", col.hex, run.index, run.name), { 1, 1, 1, 1 } },
                    { XToLevel.Lib:FormatMoney(goldAtDing), { 0.8, 0.8, 0.8, 1 } },
                    { netSign .. XToLevel.Lib:FormatMoney(math.abs(netGold)) .. "|r", { 1, 1, 1, 1 } },
                    { mTxt, mCol },
                }
            else
                cells = {
                    { string.format("%s[%d] %s|r", col.hex, run.index, run.name), { 0.5, 0.5, 0.5, 1 } },
                    { "--", { 0.5, 0.5, 0.5, 1 } }, { "--", { 0.5, 0.5, 0.5, 1 } }, { "--", { 0.5, 0.5, 0.5, 1 } },
                }
            end
            for ci, colDef in ipairs(c4Cols) do
                local fs = pool:GetString("GameFontHighlightSmall", cells[ci][2])
                fs:SetPoint("TOPLEFT", card4, "TOPLEFT", colDef.x, curY4)
                if fs.SetWidth then fs:SetWidth(colDef.w) end
                fs:SetJustifyH(colDef.align)
                fs:SetText(cells[ci][1])
            end
            curY4 = curY4 - rowH
        end

        pool:Flush()
        self.overviewContent:SetHeight(math.abs(yPos) + 15)
    end
end

function VZ:RenderZonesTab(charRuns)
    local LAYOUT = self.LAYOUT
    self.zonesPanel:Show()
    local pool = AcquirePanelPool(self, "zonesPool", self.zonesContent, self.zonesScroll)
    local yPos = -5

    for _, run in ipairs(charRuns) do
        local d, col = run.data, run.color
        if d then
            local card1, nextY = CreateCard(pool, yPos, 90, string.format(L["Dashboard Card Quests"], col.hex, run.index, run.name), col.color)
            yPos = nextY

            AddCardRow(pool, card1, -24, L["Dashboard Row Primary Zone"], d.primaryZone or L["Dashboard Unknown Zone"], nil, { 1.0, 0.82, 0.0, 1 })
            AddCardRow(pool, card1, -40, L["Dashboard Row Quests Completed"], string.format(L["Dashboard Quests Count"], d.questsCount or d.totalQuests or 0), nil, { 1, 1, 1, 1 })

            local burstStr = (d.maxBurstXP and d.maxBurstXP > 0)
                and (string.format(L["Dashboard Burst Value"], XToLevel.Lib:NumberFormat(d.maxBurstXP)) .. (d.maxBurstLevel and (" (Lv " .. d.maxBurstLevel .. ")") or ""))
                or L["Dashboard Row None Recorded"]
            AddCardRow(pool, card1, -56, L["Dashboard Row Peak Burst"], burstStr, nil, { 0.2, 0.9, 0.2, 1 })

            local totalEarned = (d.questsXP or 0) + (d.killsXP or 0)
            local qRatioPct = (totalEarned > 0) and math.floor(((d.questsXP or 0) / totalEarned) * 100) or 0
            AddCardRow(pool, card1, -72, L["Dashboard Row XP Split"], string.format(L["Dashboard XP Split Ratio"], qRatioPct, 100 - qRatioPct), nil, { 0.5, 0.8, 1.0, 1 })

            local zoneList, totalZoneXP = {}, 0
            if d.zones then
                for zName, zData in pairs(d.zones) do
                    if type(zData) == "table" then
                        local zxp = zData.xp or 0
                        totalZoneXP = totalZoneXP + zxp
                        table.insert(zoneList, {
                            name = zName,
                            time = zData.time or 0,
                            xp = zxp,
                            deaths = zData.deaths or 0,
                            order = zData.order,
                        })
                    end
                end
                if d.isSummary then
                    
                    table.sort(zoneList, function(a, b)
                        if a.time ~= b.time then return a.time > b.time end
                        if a.xp ~= b.xp then return a.xp > b.xp end
                        return tostring(a.name) < tostring(b.name)
                    end)
                else
                    table.sort(zoneList, function(a, b)
                        local aOrd, bOrd = type(a.order) == "number", type(b.order) == "number"
                        if aOrd and bOrd then
                            if a.order ~= b.order then return a.order < b.order end
                        elseif aOrd ~= bOrd then
                            return aOrd
                        end
                        if a.time ~= b.time then return a.time > b.time end
                        return tostring(a.name) < tostring(b.name)
                    end)
                end
            end

            local totalT = math.max(1, d.activeTime or d.totalTime or 1)
            local tableHeight = 40 + math.max(1, #zoneList) * 26
            local card2, nextY2 = CreateCard(pool, yPos, tableHeight, string.format(L["Dashboard Card Zones"], col.hex, run.index, run.name), col.color)
            yPos = nextY2

            local timeColX  = math.floor(LAYOUT.cardW * 0.36)
            local deathColX = math.floor(LAYOUT.cardW * 0.62)

            local hZone = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hZone:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, -22)
                hZone:SetText(L["Dashboard Col Zone"])

                local hTime = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hTime:SetPoint("TOPLEFT", card2, "TOPLEFT", timeColX, -22)
                hTime:SetText(L["Dashboard Col Time"])

                local hDeaths = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hDeaths:SetPoint("TOPLEFT", card2, "TOPLEFT", deathColX, -22)
                hDeaths:SetText(L["Dashboard Col Deaths"])

                local hXP = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hXP:SetPoint("TOPRIGHT", card2, "TOPLEFT", LAYOUT.cardW - 10, -22)
                hXP:SetText(L["Dashboard Col XP"])

                local rowY = -40
                if #zoneList == 0 then
                    local emptyMsg = pool:GetString("GameFontHighlightSmall", { 0.6, 0.6, 0.6, 1 })
                    emptyMsg:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, rowY)
                    emptyMsg:SetText(L["Dashboard No Zone Data"])
                else
                    for _, z in ipairs(zoneList) do
                        local zPct = math.floor((z.time / totalT) * 100)
                        
                        
                        local hasDeaths = (z.deaths or 0) > 0
                        local nameColor = hasDeaths and { 1.0, 0.33, 0.33, 1 } or { 1, 1, 1, 1 }

                        local zFs = pool:GetString("GameFontHighlightSmall", nameColor)
                        zFs:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, rowY)
                        zFs:SetText(tostring(z.name))

                        local tFs = pool:GetString("GameFontHighlightSmall", { 0.3, 0.8, 0.3, 1 })
                        tFs:SetPoint("TOPLEFT", card2, "TOPLEFT", timeColX, rowY)
                        tFs:SetText(string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(z.time), zPct))

                        
                        
                        local dFs = pool:GetString("GameFontHighlightSmall",
                            hasDeaths and { 1.0, 0.33, 0.33, 1 } or { 0.45, 0.45, 0.45, 1 })
                        dFs:SetPoint("TOPLEFT", card2, "TOPLEFT", deathColX, rowY)
                        dFs:SetText(hasDeaths and tostring(z.deaths) or "-")

                        local xpFs = pool:GetString("GameFontHighlightSmall", { 1.0, 0.82, 0.0, 1 })
                        xpFs:SetPoint("TOPRIGHT", card2, "TOPLEFT", LAYOUT.cardW - 10, rowY)
                        local xpPct = (totalZoneXP > 0) and math.floor((z.xp / totalZoneXP) * 100) or 0
                        xpFs:SetText(string.format(L["Dashboard XP With Pct"],
                            XToLevel.Lib:NumberFormat(z.xp), xpPct))

                        rowY = rowY - 26
                    end
                end
            end
        end

        pool:Flush()
        self.zonesContent:SetHeight(math.abs(yPos) + 15)
    pool:Flush()
    self.zonesContent:SetHeight(math.abs(yPos) + 15)
end

function VZ:RenderDangerTab(charRuns)
    local LAYOUT = self.LAYOUT
    self.dangerPanel:Show()
    local pool = AcquirePanelPool(self, "dangerPool", self.dangerContent)
    local yPos = -5

        for _, run in ipairs(charRuns) do
            local d = run.data
            local col = run.color
            if d then
                local deaths = d.deaths or {}
                local deathCount = #deaths
                local lowestHp = d.lowestHpPct or 100
                local lowestZone = (d.lowestHpDetails and d.lowestHpDetails.zone) or (d.lowestHpSubzone ~= "" and d.lowestHpSubzone) or L["Dashboard Combat Zone"]

                if deathCount == 0 then
                    local bannerBg = pool:GetTexture("BACKGROUND", { 0.04, 0.12, 0.06, 0.85 })
                    bannerBg:SetSize(LAYOUT.cardW, 68)
                    bannerBg:SetPoint("TOPLEFT", pool.frame, "TOPLEFT", 0, yPos)

                    local bannerAccent = pool:GetTexture("BORDER", col.color)
                    bannerAccent:SetSize(LAYOUT.cardW, 2)
                    bannerAccent:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 0, 0)

                    local title = pool:GetString("GameFontNormal", { 0.2, 0.9, 0.3, 1 })
                    title:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -8)
                    title:SetText(string.format("%s[%d] %s|r" .. L["Dashboard Flawless Banner"], col.hex, run.index, run.name))

                    local line1 = pool:GetString("GameFontHighlightSmall", { 0.9, 0.9, 0.9, 1 })
                    line1:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -26)
                    line1:SetText(L["Dashboard No Deaths"])

                    local lowestStr = (lowestHp < 100)
                        and string.format(L["Dashboard Closest Call"], lowestHp, lowestZone)
                        or L["Dashboard Safe Margins"]
                    local line2 = pool:GetString("GameFontHighlightSmall", { 0.7, 0.7, 0.7, 1 })
                    line2:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -44)
                    line2:SetText(lowestStr)

                    yPos = yPos - 76
                else
                    local bannerBg = pool:GetTexture("BACKGROUND", { 0.16, 0.04, 0.04, 0.85 })
                    bannerBg:SetSize(LAYOUT.cardW, 75)
                    bannerBg:SetPoint("TOPLEFT", pool.frame, "TOPLEFT", 0, yPos)

                    local bannerAccent = pool:GetTexture("BORDER", { 0.9, 0.2, 0.2, 1.0 })
                    bannerAccent:SetSize(LAYOUT.cardW, 2)
                    bannerAccent:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 0, 0)

                    local title = pool:GetString("GameFontNormal", { 1.0, 0.25, 0.25, 1 })
                    title:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -8)
                    title:SetText(string.format("%s[%d] %s|r" .. L["Dashboard Casualty Banner"], col.hex, run.index, run.name, deathCount))

                    local mapStatus = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.enabled)
                    local mapStatusFs = pool:GetString("GameFontHighlightSmall", { 0.6, 0.8, 1.0, 1 })
                    mapStatusFs:SetPoint("TOPRIGHT", bannerBg, "TOPRIGHT", -10, -8)
                    mapStatusFs:SetText(string.format("|cFF888888" .. L["Dashboard Map Marks"] .. "|r", mapStatus and ("|cFF00FF00" .. L["Dashboard On"] .. "|r") or ("|cFFFF3333" .. L["Dashboard Off"] .. "|r")))

                    local line1 = pool:GetString("GameFontHighlightSmall", { 0.9, 0.9, 0.9, 1 })
                    line1:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -28)
                    line1:SetText(string.format(L["Dashboard Row Ghost Walk Lost"], XToLevel.Lib:TimeFormat(d.corpseWalkTime or 0)))

                    local line2 = pool:GetString("GameFontHighlightSmall", { 0.7, 0.7, 0.7, 1 })
                    line2:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -46)
                    line2:SetText(string.format(L["Dashboard Row Lowest HP"], lowestHp, lowestZone))

                    yPos = yPos - 83

                    for idx, death in ipairs(deaths) do
                        local cardTitle = string.format(L["Dashboard Card Incident"], col.hex, run.index, run.name, idx, XToLevel.Lib:TimeFormat(death.timeIntoLevel or 0))
                        local card, nextY = CreateCard(pool, yPos, 80, cardTitle, { 0.9, 0.3, 0.3, 0.8 })
                        yPos = nextY

                        local coordStr = ""
                        if type(death.coords) == "table" and death.coords.x and death.coords.y then
                            coordStr = string.format(" |cFF888888(%.1f, %.1f)|r", death.coords.x, death.coords.y)
                        elseif type(death.coords) == "string" and death.coords ~= "" then
                            coordStr = " |cFF888888(" .. death.coords .. ")|r"
                        end
                        local locStr = string.format(L["Dashboard Row Location"], death.subzone or death.zone or L["Dashboard Unknown Area"], coordStr)
                        local locFs = pool:GetString("GameFontHighlightSmall", { 0.8, 0.8, 0.8, 1 })
                        locFs:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -24)
                        locFs:SetText(locStr)

                        local causeStr = L["Dashboard Cause Unspecified"]
                        if death.killerName and death.killerName ~= "" then
                            local eliteTag = (death.killerElite and death.killerElite ~= "") and (" " .. death.killerElite) or (death.isElite and L["Dashboard Elite Tag"] or "")
                            local klvl = death.killerLevel
                            local lvlTag = (klvl and tonumber(klvl) and tonumber(klvl) > 0) and string.format(L["Dashboard Lvl Tag"], klvl) or ""
                            causeStr = string.format(L["Dashboard Cause Killer"], death.killerName, lvlTag, eliteTag)
                        elseif death.hazard and death.hazard ~= "" then
                            causeStr = string.format(L["Dashboard Cause Environmental"], death.hazard)
                        end
                        local causeFs = pool:GetString("GameFontHighlightSmall", { 0.8, 0.8, 0.8, 1 })
                        causeFs:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -40)
                        causeFs:SetText(causeStr)

                        
                        
                        
                        local runback = tonumber(death.ghostWalkDuration) or 0
                        local corpseStr
                        if death.durationUnavailable then
                            corpseStr = string.format(L["Dashboard Row Ghost Walk Runback"], L["DM Ghost Walk Unknown"])
                        elseif runback > 0 then
                            corpseStr = string.format(L["Dashboard Row Ghost Walk Runback"], XToLevel.Lib:TimeFormat(runback))
                        else
                            
                            
                            corpseStr = string.format(L["Dashboard Row Ghost Walk Runback"], L["DM Ghost Walk None"])
                        end
                        local corpseFs = pool:GetString("GameFontHighlightSmall", { 0.8, 0.8, 0.8, 1 })
                        corpseFs:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -56)
                        corpseFs:SetText(corpseStr)
                    end
                end
            end
        end

        pool:Flush()
        self.dangerContent:SetHeight(math.abs(yPos) + 15)
    pool:Flush()
    self.dangerContent:SetHeight(math.abs(yPos) + 15)
end

function VZ:RenderTimelineTab(charRuns)
    local LAYOUT = self.LAYOUT
    self.timelinePanel:Show()
    self:WipeTimelineRows()
    self.hasPendingTimelineItems = false

        local allEvents = {}
        for _, run in ipairs(charRuns) do
            local d = run.data
            if d and d.events then
                for _, ev in ipairs(d.events) do
                    table.insert(allEvents, {
                        ev = ev,
                        runIndex = run.index,
                        runName = run.name,
                        runColor = run.color,
                        level = d.level or run.charLevel,
                        t = ev.t or 0,
                    })
                end
            end
        end

        if #allEvents == 0 then
            local r = self:AcquireTimelineRow(self.timelineContent)
            r:SetPoint("TOPLEFT", self.timelineContent, "TOPLEFT", 0, -5)
            r.text:SetText(L["Dashboard No Events"])
            self.timelineContent:SetHeight(25)
            return
        end

        table.sort(allEvents, function(a, b)
            return a.t < b.t
        end)

        local yPos = -5
        local rowH = 18

        for _, item in ipairs(allEvents) do
            local r = self:AcquireTimelineRow(self.timelineContent)
            r:SetPoint("TOPLEFT", self.timelineContent, "TOPLEFT", 0, yPos)

            local ev = item.ev
            local timeStr = XToLevel.Lib:TimeFormat(item.t)
            local icon = ""
            if ev.type == "Kill" or ev.type == "Dungeon Kill" then
                icon = "|TInterface\\Icons\\INV_Misc_Bone_Skull_02:14|t "
            elseif ev.type == "Quest" or ev.type == "Quest Accepted" then
                icon = "|TInterface\\Icons\\INV_Misc_Book_08:14|t "
            elseif ev.type == "Tradeskill" then
                icon = "|TInterface\\Icons\\INV_Misc_Hammer_01:14|t "
            elseif ev.type == "Discovery" then
                icon = "|TInterface\\Icons\\Achievement_Zone_ArathiHighlands_01:14|t "
            elseif ev.type == "Death" then
                icon = "|TInterface\\Icons\\Ability_Creature_Cursed_02:14|t "
            elseif ev.type == "Weapon Upgrade" or ev.type == "Equip" then
                icon = "|TInterface\\Icons\\INV_Sword_04:14|t "
            elseif ev.type == "Battleground" then
                icon = "|TInterface\\Icons\\INV_BannerPVP_02:14|t "
            end

            local tag = ""
            if #charRuns > 1 then
                tag = string.format("%s[%d]|r ", item.runColor.hex, item.runIndex)
            end

            local evName = ev.name or (XToLevel.Lib and XToLevel.Lib.ResolveString and XToLevel.Lib:ResolveString(ev.nameId)) or ""
            local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(evName)) or evName

            local isItem = (ev.type == "Equip" or ev.type == "Weapon Upgrade" or cleanName:match("^item:") or cleanName:match("^Item%s+%d+"))
            local itemLink = nil
            if isItem and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
                local resLink, resName, isPending = XToLevel.Lib:ResolveItemLink(cleanName)
                if resLink then
                    cleanName = resLink
                    itemLink = resLink
                    if not isPending and (not ev.name or ev.name:match("^item:") or ev.name:match("^Item%s+%d+")) then
                        ev.name = resLink
                    end
                    if isPending then
                        self.hasPendingTimelineItems = true
                    end
                end
            elseif cleanName:find("|Hitem:") then
                itemLink = cleanName:match("(|c%x+|Hitem:.-|h%[.-%]|h|r)") or cleanName:match("(|Hitem:.-|h)")
            end

            
            local isRelevant = (ev.type == "Kill" or ev.type == "Dungeon Kill" or ev.type == "Quest" or ev.type == "Quest Accepted" or ev.type == "Battleground")
            if isRelevant then
                local pLvl = ev.playerLevel or item.level or (type(self.selectedLevel) == "number" and self.selectedLevel)
                if not pLvl or (issecretvalue and issecretvalue(pLvl)) then
                    pcall(function()
                        local lvl = UnitLevel and UnitLevel("player")
                        if not issecretvalue or not issecretvalue(lvl) then
                            pLvl = lvl
                        end
                    end)
                end
                pLvl = pLvl or 1

                local tLvl = ev.targetLevel
                if not tLvl then
                    if (ev.type == "Quest" or ev.type == "Quest Accepted") and XToLevel.questLevelsCache and (not issecretvalue or not issecretvalue(cleanName)) then
                        pcall(function() tLvl = XToLevel.questLevelsCache[cleanName] end)
                    elseif (ev.type == "Kill" or ev.type == "Dungeon Kill") then
                        if XToLevel.mobLevelsCache and (not issecretvalue or not issecretvalue(cleanName)) then
                            pcall(function() tLvl = XToLevel.mobLevelsCache[cleanName] end)
                        end
                        if not tLvl and ev.xp and ev.xp > 0 and XToLevel.Lib and XToLevel.Lib.EstimateMobLevel then
                            tLvl = XToLevel.Lib:EstimateMobLevel(pLvl, ev.xp)
                        end
                    end
                end

                local isCreature = (ev.type == "Kill" or ev.type == "Dungeon Kill")
                if isCreature and tLvl and tLvl > 0 then
                    cleanName = string.format("%s [%d]", cleanName, tLvl)
                end

                if tLvl and XToLevel.Lib and XToLevel.Lib.GetDifficultyColor then
                    local diffColor = XToLevel.Lib:GetDifficultyColor(tLvl, pLvl)
                    if diffColor and diffColor.hex then
                        cleanName = string.format("%s%s|r", diffColor.hex, cleanName)
                    end
                end
            end

            local valStr = (ev.xp and ev.xp > 0) and string.format(L["Dashboard Timeline XP"], XToLevel.Lib:NumberFormat(ev.xp)) or ""
            r.text:SetText(string.format("[%s] %s%s%s: %s%s", timeStr, tag, icon, ev.type, cleanName, valStr))

            r.itemLink = itemLink
            if itemLink then
                r:EnableMouse(true)
                r:SetScript("OnEnter", function(rowFrame)
                    if rowFrame.itemLink and GameTooltip then
                        GameTooltip:SetOwner(rowFrame, "ANCHOR_RIGHT")
                        GameTooltip:SetHyperlink(rowFrame.itemLink)
                        GameTooltip:Show()
                    end
                end)
                r:SetScript("OnLeave", function()
                    if GameTooltip and GameTooltip.Hide then
                        GameTooltip:Hide()
                    end
                end)
                r:SetScript("OnMouseUp", function(rowFrame, button)
                    if rowFrame.itemLink and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
                        ChatEdit_InsertLink(rowFrame.itemLink)
                    end
                end)
                r:EnableMouseWheel(true)
                r:SetScript("OnMouseWheel", function(rowFrame, delta)
                    local scroll = XToLevel.Visualizer and XToLevel.Visualizer.timelineScroll
                    if scroll and scroll.GetVerticalScroll and scroll.SetVerticalScroll then
                        local cur = scroll:GetVerticalScroll()
                        local maxS = (scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()) or 0
                        local nextS = math.max(0, math.min(maxS, cur - (delta * 20)))
                        scroll:SetVerticalScroll(nextS)
                    end
                end)
            else
                r.itemLink = nil
                r:EnableMouse(false)
                r:SetScript("OnEnter", nil)
                r:SetScript("OnLeave", nil)
                r:SetScript("OnMouseUp", nil)
                r:SetScript("OnMouseWheel", nil)
            end

            yPos = yPos - rowH
        end

        self.timelineContent:SetHeight(math.abs(yPos) + 15)
    self.timelineContent:SetHeight(math.abs(yPos) + 15)
end

function VZ:RenderRecordsTab(charRuns, selectedChars, lvl)
    local LAYOUT = self.LAYOUT
    self.recordsPanel:Show()
    local pool = AcquirePanelPool(self, "recordsPool", self.recordsContent)
    local yPos = -5

        local filterClass = self.recordsClassFilter or "ALL"
        local filterLabel = (filterClass == "ALL") and L["Dashboard Records Filter All"] or filterClass

        
        local card1, nextY1 = CreateCard(pool, yPos, 50, L["Dashboard Card Records Title"], { 1.0, 0.82, 0.0, 0.9 })
        yPos = nextY1

        local subFs = pool:GetString("GameFontHighlightSmall", { 0.75, 0.75, 0.75, 1 })
        subFs:SetPoint("TOPLEFT", card1, "TOPLEFT", 10, -26)
        subFs:SetText(L["Dashboard Records Subtitle"])

        if self.recordsFilterBtn then
            self.recordsFilterBtn:ClearAllPoints()
            self.recordsFilterBtn:SetPoint("TOPRIGHT", card1, "TOPRIGHT", -10, -22)
            self.recordsFilterBtn:SetText(string.format(L["Dashboard Records Filter"], filterLabel))
            self.recordsFilterBtn:Show()
        end

        if self.recordsRacePbBtn then
            self.recordsRacePbBtn:ClearAllPoints()
            if self.recordsFilterBtn then
                self.recordsRacePbBtn:SetPoint("RIGHT", self.recordsFilterBtn, "LEFT", -6, 0)
            else
                self.recordsRacePbBtn:SetPoint("TOPRIGHT", card1, "TOPRIGHT", -10, -22)
            end
            self.recordsRacePbBtn:Show()
        end

        
        local records = self:BuildRecords(filterClass)
        local sortedLevels = {}
        for lvlNum in pairs(records) do
            table.insert(sortedLevels, lvlNum)
        end
        table.sort(sortedLevels)

        if #sortedLevels == 0 then
            local emptyCard, nextYEmpty = CreateCard(pool, yPos, 45, "", { 0.3, 0.3, 0.3, 0.5 })
            local noRecFs = pool:GetString("GameFontHighlightSmall", { 0.7, 0.7, 0.7, 1 })
            noRecFs:SetPoint("CENTER", emptyCard, "CENTER", 0, 0)
            noRecFs:SetText(L["Dashboard Records None"])
            yPos = nextYEmpty
        else
            
            local cW = LAYOUT.cardW
            local col1W = 75
            local col2W = 95
            local col3W = math.floor(cW * 0.38)
            local col4X = col1W + col2W + col3W + 15
            local col4W = math.max(60, cW - col4X - 10)

            local cols = {
                { x = 10,                  w = col1W, align = "LEFT" },
                { x = 10 + col1W,          w = col2W, align = "LEFT" },
                { x = 10 + col1W + col2W,  w = col3W, align = "LEFT" },
                { x = col4X,               w = col4W, align = "RIGHT" },
            }

            local rowH = 18
            local tableH = 34 + (#sortedLevels * rowH)
            local card2, nextY2 = CreateCard(pool, yPos, tableH, string.format("%s (%d)", L["Dashboard Tab Records"], #sortedLevels), { 0.2, 0.7, 1.0, 0.9 })
            yPos = nextY2

            
            local hdrTexts = { L["Dashboard Col Level"], L["Dashboard Col BestTime"], L["Dashboard Character"], L["Dashboard Col Details"] }
            local curY = -20
            for ci, colDef in ipairs(cols) do
                local hdrFs = pool:GetString("GameFontHighlightSmall", { 1.0, 0.82, 0.0, 1 })
                hdrFs:SetPoint("TOPLEFT", card2, "TOPLEFT", colDef.x, curY)
                if hdrFs.SetWidth then hdrFs:SetWidth(colDef.w) end
                hdrFs:SetJustifyH(colDef.align)
                hdrFs:SetText(hdrTexts[ci])
            end

            local sep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
            sep:SetSize(LAYOUT.barW, 1)
            sep:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, curY - 12)

            curY = curY - 16

            for rIdx, lvl in ipairs(sortedLevels) do
                local rec = records[lvl]
                if rIdx % 2 == 0 then
                    local rowBg = pool:GetTexture("BACKGROUND", { 0.1, 0.12, 0.15, 0.4 })
                    rowBg:SetSize(cW - 12, rowH)
                    rowBg:SetPoint("TOPLEFT", card2, "TOPLEFT", 6, curY + 2)
                end

                
                local lvlFs = pool:GetString("GameFontHighlightSmall", { 0.9, 0.9, 0.9, 1 })
                lvlFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[1].x, curY)
                lvlFs:SetJustifyH("LEFT")
                lvlFs:SetText(string.format("Level %d", lvl))

                
                local timeFs = pool:GetString("GameFontHighlightSmall", { 1.0, 0.82, 0.0, 1 })
                timeFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[2].x, curY)
                timeFs:SetJustifyH("LEFT")
                timeFs:SetText(XToLevel.Lib:TimeFormat(rec.time))

                
                local charFs = pool:GetString("GameFontHighlightSmall", { 1, 1, 1, 1 })
                charFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[3].x, curY)
                if charFs.SetWidth then charFs:SetWidth(cols[3].w) end
                charFs:SetJustifyH("LEFT")
                charFs:SetWordWrap(false)

                local runPrefix = ""
                local selIdx = self:GetCharacterSelectionIndex(rec.charKey)
                if selIdx and COMPARE_COLORS[selIdx] then
                    runPrefix = string.format("%s[%d]|r ", COMPARE_COLORS[selIdx].hex, selIdx)
                end
                local classHex = XToLevel.Lib:GetClassColorHex(rec.charClass):gsub("|r$", "")
                charFs:SetText(string.format("%s%s%s|r", runPrefix, classHex, rec.charName))

                
                local detailsFs = pool:GetString("GameFontHighlightSmall", { 0.6, 0.6, 0.6, 1 })
                detailsFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[4].x, curY)
                if detailsFs.SetWidth then detailsFs:SetWidth(cols[4].w) end
                detailsFs:SetJustifyH("RIGHT")
                detailsFs:SetWordWrap(false)
                local realmText = (rec.charRealm and rec.charRealm ~= "") and rec.charRealm or rec.charClass
                detailsFs:SetText(realmText)

                curY = curY - rowH
            end
        end

        pool:Flush()
        self.recordsContent:SetHeight(math.abs(yPos) + 20)
    end
