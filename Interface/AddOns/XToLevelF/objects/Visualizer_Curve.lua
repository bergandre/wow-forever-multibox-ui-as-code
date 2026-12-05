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

function VZ:GetDistance(p, a, b, spanX, maxY)
    spanX = (spanX and spanX > 0) and spanX or 1
    maxY = (maxY and maxY > 0) and maxY or 1

    local x, y = (p.t or 0) / spanX, (p.xph or 0) / maxY
    local x1, y1 = (a.t or 0) / spanX, (a.xph or 0) / maxY
    local x2, y2 = (b.t or 0) / spanX, (b.xph or 0) / maxY

    local dx = x2 - x1
    local dy = y2 - y1
    local denom = (dx * dx) + (dy * dy)
    if denom == 0 then return math.sqrt((x - x1) ^ 2 + (y - y1) ^ 2) end

    local t = math.max(0, math.min(1, ((x - x1) * dx + (y - y1) * dy) / denom))
    local nearestX = x1 + t * dx
    local nearestY = y1 + t * dy
    return math.sqrt((x - nearestX) ^ 2 + (y - nearestY) ^ 2)
end

function VZ:RDP(points, startIdx, endIdx, epsilon, result, spanX, maxY)
    local maxDist, index = 0, 0
    local startPoint, endPoint = points[startIdx], points[endIdx]

    for i = startIdx + 1, endIdx - 1 do
        local dist = self:GetDistance(points[i], startPoint, endPoint, spanX, maxY)
        if dist > maxDist then
            maxDist, index = dist, i
        end
    end

    if maxDist > epsilon then
        self:RDP(points, startIdx, index, epsilon, result, spanX, maxY)
        table.insert(result, points[index])
        self:RDP(points, index, endIdx, epsilon, result, spanX, maxY)
    end
end

function VZ:CompressSnapshots(points, epsilon, spanX, maxY)
    if not points or #points < 3 then return points or {} end
    local result = { points[1] }
    self:RDP(points, 1, #points, epsilon, result, spanX, maxY)
    table.insert(result, points[#points])
    return result
end

function VZ:AcquireDot(parent)
    local dot = table.remove(self.dotPool) or CreateFrame("Button", nil, parent)
    dot:SetParent(parent)
    dot:SetSize(8, 8)
    if parent.GetFrameLevel then dot:SetFrameLevel(parent:GetFrameLevel() + 5) end
    if not dot.tex then
        local tex = dot:CreateTexture(nil, "OVERLAY")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        tex:SetAllPoints()
        dot.tex = tex
    end
    dot:Show()
    table.insert(self.usedDots, dot)
    return dot
end

function VZ:AcquirePoiDot(parent)
    self.poiPool = self.poiPool or {}
    self.usedPoiDots = self.usedPoiDots or {}
    local dot = table.remove(self.poiPool) or CreateFrame("Button", nil, parent)
    if parent then
        dot:SetParent(parent)
        if parent.GetFrameLevel then dot:SetFrameLevel(parent:GetFrameLevel() + 10) end
    end
    dot:SetSize(10, 10)
    if not dot.bg then
        local bg = dot:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetPoint("TOPLEFT", -1, 1)
        bg:SetPoint("BOTTOMRIGHT", 1, -1)
        bg:SetVertexColor(0, 0, 0, 0.9)
        dot.bg = bg
    end
    if not dot.tex then
        local tex = dot:CreateTexture(nil, "ARTWORK")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        tex:SetAllPoints()
        dot.tex = tex
    end
    dot.tex:SetVertexColor(1.0, 0.82, 0.0, 1.0)
    dot:Show()
    table.insert(self.usedPoiDots, dot)
    return dot
end

function VZ:WipePoiDots()
    self.usedPoiDots = self.usedPoiDots or {}
    self.poiPool = self.poiPool or {}
    for _, dot in ipairs(self.usedPoiDots) do
        dot:Hide()
        dot:ClearAllPoints()
        dot:SetScript("OnEnter", nil)
        dot:SetScript("OnLeave", nil)
        table.insert(self.poiPool, dot)
    end
    Wipe(self.usedPoiDots)
end

function VZ:WipeDots()
    for _, dot in ipairs(self.usedDots) do
        dot:Hide()
        dot:ClearAllPoints()
        dot:SetScript("OnEnter", nil)
        dot:SetScript("OnLeave", nil)
        table.insert(self.dotPool, dot)
    end
    Wipe(self.usedDots)
    self:WipePoiDots()
end

function VZ:ClusterQuestEvents(events)
    local clusters = {}
    if not events or #events == 0 then return clusters end
    for _, ev in ipairs(events) do
        if ev.type == "Quest" and (ev.xp or 0) > 0 and type(ev.t) == "number" then
            local found = false
            for _, c in ipairs(clusters) do
                if math.abs(c.t - ev.t) <= 2 then
                    table.insert(c.quests, { name = ev.name, xp = ev.xp })
                    c.totalXp = c.totalXp + (ev.xp or 0)
                    found = true
                    break
                end
            end
            if not found then
                table.insert(clusters, {
                    t = ev.t,
                    quests = { { name = ev.name, xp = ev.xp } },
                    totalXp = ev.xp or 0,
                })
            end
        end
    end
    return clusters
end

function VZ:GetCurveYAtTime(series, targetT)
    if not series or #series == 0 then return 0 end
    if targetT <= (series[1].t or 0) then return series[1].xph or 0 end
    if targetT >= (series[#series].t or 0) then return series[#series].xph or 0 end
    for idx = 1, #series - 1 do
        local p1, p2 = series[idx], series[idx + 1]
        local t1, t2 = p1.t or 0, p2.t or 0
        if targetT >= t1 and targetT <= t2 then
            local span = t2 - t1
            if span <= 0 then return p1.xph or 0 end
            return (p1.xph or 0) + ((targetT - t1) / span) * ((p2.xph or 0) - (p1.xph or 0))
        end
    end
    return series[#series].xph or 0
end

function VZ:ShowQuestPoiTooltip(anchorFrame, cluster, run, curvePace)
    if not anchorFrame or not cluster or not GameTooltip then return end
    GameTooltip:SetOwner(anchorFrame, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()

    local titleText = (#cluster.quests == 1)
        and L["Dashboard Quest Turn-In Title"]
        or string.format(L["Dashboard Quests Turn-In Title Multi"], #cluster.quests)
    GameTooltip:AddLine(titleText, 1.0, 0.82, 0.0)
    GameTooltip:AddDoubleLine(L["Dashboard Elapsed Level Time"], XToLevel.Lib:TimeFormat(cluster.t or 0), 0.7, 0.7, 0.7, 1, 1, 1)
    if curvePace and curvePace > 0 then
        GameTooltip:AddDoubleLine(L["Dashboard Pace At Turn-In"], string.format("%s XP/h", XToLevel.Lib:NumberFormat(math.floor(curvePace))), 0.7, 0.7, 0.7, 1, 1, 1)
    end

    GameTooltip:AddLine(" ")
    for _, q in ipairs(cluster.quests) do
        local qName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(q.name)) or q.name or "Unknown"
        GameTooltip:AddDoubleLine("  " .. qName, string.format("+%s XP", XToLevel.Lib:NumberFormat(q.xp or 0)), 1, 1, 1, 0.3, 1.0, 0.3)
    end
    if #cluster.quests > 1 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(L["Total XP"], string.format("+%s XP", XToLevel.Lib:NumberFormat(cluster.totalXp or 0)), 1.0, 0.82, 0.0, 0.3, 1.0, 0.3)
    end
    if run and run.name then
        GameTooltip:AddLine(string.format("%s[%d] %s|r", run.color.hex, run.index, run.name))
    end
    GameTooltip:Show()
end

function VZ:ShowVertexTooltip(dot, data, charKey, charIndex)
    if not GameTooltip then return end
    GameTooltip:SetOwner(dot, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()

    charIndex = charIndex or 1
    local col = self.COMPARE_COLORS[charIndex] or self.COMPARE_COLORS[1]
    local charName = charKey and self:GetCharacterDisplayName(charKey) or L["Dashboard Character"]

    GameTooltip:AddLine(string.format(L["Dashboard Milestone Title"], col.hex, charIndex, charName), 1, 1, 1)
    GameTooltip:AddDoubleLine(L["Dashboard Milestone Pacing"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(math.floor(data.xph or 0))), 1, 1, 1, col.color[1], col.color[2], col.color[3])
    GameTooltip:AddDoubleLine(L["Dashboard Milestone Playtime"], XToLevel.Lib:TimeFormat(data.t or 0), 1, 1, 1, 1, 1, 1)

    local events = {}
    local cData = charKey and self:GetLevelDataForChar(charKey, self.selectedLevel)
    if cData then
        self:EnsureLevelDecompressed(cData)
        events = cData.events or {}
    end

    local closestEvent, minDiff = nil, 75
    for _, ev in ipairs(events) do
        if data.realTime and ev.timestamp then
            local diff = math.abs(ev.timestamp - data.realTime)
            if diff < minDiff then
                minDiff, closestEvent = diff, ev
            end
        end
    end

    if closestEvent then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Dashboard Proximity Log"], 1, 0.82, 0)
        local icon = ""
        if closestEvent.type == "Kill" or closestEvent.type == "Dungeon Kill" then
            icon = "|TInterface\\Icons\\INV_Misc_Bone_Skull_02:16|t "
        elseif closestEvent.type == "Quest" then
            icon = "|TInterface\\Icons\\INV_Misc_Book_08:16|t "
        elseif closestEvent.type == "Tradeskill" then
            icon = "|TInterface\\Icons\\INV_Misc_Hammer_01:16|t "
        elseif closestEvent.type == "Discovery" then
            icon = "|TInterface\\Icons\\Achievement_Zone_ArathiHighlands_01:16|t "
        elseif closestEvent.type == "Battleground" then
            icon = "|TInterface\\Icons\\INV_BannerPVP_02:16|t "
        end
        local evName = closestEvent.name or (XToLevel.Lib and XToLevel.Lib.ResolveString and XToLevel.Lib:ResolveString(closestEvent.nameId)) or "Unknown"
        local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(evName)) or evName
        if (closestEvent.type == "Equip" or closestEvent.type == "Weapon Upgrade" or cleanName:match("^item:") or cleanName:match("^Item%s+%d+")) and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
            local resolvedLink = XToLevel.Lib:ResolveItemLink(cleanName)
            if resolvedLink then cleanName = resolvedLink end
        end
        GameTooltip:AddDoubleLine(icon .. closestEvent.type .. ":", cleanName, 1, 1, 1, 1, 1, 1)
        if closestEvent.xp and closestEvent.xp > 0 then
            GameTooltip:AddDoubleLine(L["Dashboard Milestone XP"], string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(closestEvent.xp)), 1, 1, 1, 0.2, 0.9, 0.2)
        end
    else
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Dashboard Proximity Context"], 0.7, 0.7, 0.7)
    end
    if GameTooltip.Show then GameTooltip:Show() end
end

function VZ:ShowRunLevelTooltip(dot, pt, run)
    if not GameTooltip or not pt then return end
    GameTooltip:SetOwner(dot, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    local col = (run and run.color) or self.COMPARE_COLORS[1]
    local tag = pt.isActive and " (Active)" or ""
    GameTooltip:AddLine(string.format("%s[%d] %s|r - Level %d%s", col.hex, run and run.index or 1, run and run.name or "Run", pt.level or 0, tag), 1, 1, 1)
    GameTooltip:AddDoubleLine(L["Dashboard Row Active Playtime"], XToLevel.Lib:TimeFormat(pt.time or 0), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine(L["Dashboard Row Cumulative"], XToLevel.Lib:TimeFormat(pt.cumulativeTime or 0), 0.8, 0.8, 0.8, 0.4, 0.8, 1.0)
    GameTooltip:AddDoubleLine(L["Dashboard Row Avg Pace"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(pt.pace or 0)), 0.8, 0.8, 0.8, 0.2, 0.9, 0.2)
    GameTooltip:AddDoubleLine(L["Dashboard Row Primary Zone"], tostring(pt.primaryZone or "Unknown"), 0.8, 0.8, 0.8, 1.0, 0.82, 0.0)
    GameTooltip:AddDoubleLine(LT("Dashboard Solo Split", "Solo / Group:"), string.format("%d%% / %d%%", pt.soloPct or 100, 100 - (pt.soloPct or 100)), 0.8, 0.8, 0.8, 1, 1, 1)
    if (pt.deaths or 0) > 0 then
        GameTooltip:AddDoubleLine(L["Dashboard Col Deaths"], tostring(pt.deaths), 0.8, 0.8, 0.8, 1.0, 0.3, 0.3)
    end
    if GameTooltip.Show then GameTooltip:Show() end
end

local function ResetLiveLabels(self)
    self.liveLabelPool = self.liveLabelPool or {}
    if self.liveLabels then
        for _, label in ipairs(self.liveLabels) do
            label:Hide()
            label:ClearAllPoints()
            table.insert(self.liveLabelPool, label)
        end
        Wipe(self.liveLabels)
    else
        self.liveLabels = {}
    end
    if self.curveEmptyLabel then self.curveEmptyLabel:Hide() end
end

local function AcquireGraphLabel(self)
    local fs = table.remove(self.liveLabelPool)
    if not fs then
        fs = self.graph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    end
    fs:ClearAllPoints()
    fs:Show()
    table.insert(self.liveLabels, fs)
    return fs
end

local function ShowCurveEmptyMessage(self, msgText)
    if not self.curveEmptyLabel then
        self.curveEmptyLabel = self.curvePanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        self.curveEmptyLabel:SetPoint("CENTER", self.curvePanel, "CENTER", 0, 0)
    end
    self:ApplyFont(self.curveEmptyLabel, "GameFontNormal")
    self.curveEmptyLabel:SetText(msgText)
    self.curveEmptyLabel:Show()
end

local function PickYInterval(yUpper)
    if yUpper <= 2000 then return 500
    elseif yUpper <= 5000 then return 1000
    elseif yUpper <= 10000 then return 2000
    elseif yUpper <= 25000 then return 5000
    elseif yUpper <= 50000 then return 10000
    elseif yUpper <= 100000 then return 20000
    else return 50000 end
end

function VZ:RenderRunSummaryCurveTab(charRuns)
    local LAYOUT = self.LAYOUT
    self.curvePanel:Show()
    self:WipeDots()
    ResetLiveLabels(self)

    if not self.graph then
        ShowCurveEmptyMessage(self, L["Dashboard LibGraph Missing"])
        return
    end

    local plots = {}
    local minLvl, maxLvl, maxPace = 999, 0, 0

    for _, run in ipairs(charRuns) do
        local s = run.data
        if s and type(s.levelPoints) == "table" and #s.levelPoints >= 2 then
            local peak = 0
            for _, pt in ipairs(s.levelPoints) do
                if pt.level < minLvl then minLvl = pt.level end
                if pt.level > maxLvl then maxLvl = pt.level end
                if (pt.pace or 0) > peak then peak = pt.pace end
                if (pt.pace or 0) > maxPace then maxPace = pt.pace end
            end
            table.insert(plots, { run = run, points = s.levelPoints, peakXph = peak })
        end
    end

    if #plots == 0 or maxLvl <= minLvl then
        self.graph:ResetData()
        self.graph:Hide()
        ShowCurveEmptyMessage(self, LT("Dashboard Run Curve Need Two", "Complete at least 2 levels to display the 1-60 progression curve."))
        return
    end

    self.graph:SetWidth(LAYOUT.graphW)
    self.graph:SetHeight(LAYOUT.graphH)
    self.graph:Show()
    self.graph:ResetData()

    if maxPace < 1000 then maxPace = 1000 end
    local yUpper = maxPace * 1.15
    local xSpan = math.max(1, maxLvl - minLvl)

    self.graph:SetXAxis(minLvl, maxLvl)
    self.graph:SetYAxis(0, yUpper)
    local xStep = (xSpan <= 10) and 1 or ((xSpan <= 25) and 5 or 10)
    self.graph:SetGridSpacing(xStep, PickYInterval(yUpper))

    local canvasW, canvasH = self.graph:GetWidth(), self.graph:GetHeight()
    local parentFrame = self.graph.TextFrame or self.graph

    for _, plot in ipairs(plots) do
        local run = plot.run
        local col = run.color
        local seriesData = {}
        for _, pt in ipairs(plot.points) do
            table.insert(seriesData, { pt.level, pt.pace or 0 })
        end
        self.graph:AddFilledDataSeries(seriesData, col.fill)
        self.graph:AddDataSeries(seriesData, col.line)

        for _, pt in ipairs(plot.points) do
            local normX = math.max(0, math.min(1, (pt.level - minLvl) / xSpan))
            local normY = math.max(0, math.min(1, (pt.pace or 0) / yUpper))
            local dot = self:AcquireDot(parentFrame)
            dot:ClearAllPoints()
            dot:SetPoint("CENTER", self.graph, "BOTTOMLEFT", normX * canvasW, normY * canvasH)
            if (pt.deaths or 0) > 0 then
                dot.tex:SetVertexColor(1.0, 0.25, 0.25, 1.0)
            else
                dot.tex:SetVertexColor(col.dot[1], col.dot[2], col.dot[3], col.dot[4])
            end
            local cPt, cRun = pt, run
            dot:SetScript("OnEnter", function(dotFrame) VZ:ShowRunLevelTooltip(dotFrame, cPt, cRun) end)
            dot:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)
        end
    end

    self.graph:RefreshGraph()

    local legendX = 60
    for _, plot in ipairs(plots) do
        local run = plot.run
        local col = run.color
        local legLabel = AcquireGraphLabel(self)
        legLabel:SetPoint("TOPLEFT", self.graph, "TOPLEFT", legendX, -8)
        self:ApplyFont(legLabel, "GameFontHighlightSmall")
        legLabel:SetTextColor(col.color[1], col.color[2], col.color[3], 0.95)
        legLabel:SetText(string.format(L["Dashboard Legend Peak"], run.index, run.name, XToLevel.Lib:NumberFormat(math.floor(plot.peakXph))))
        local strW = (legLabel.GetStringWidth and legLabel:GetStringWidth()) or 140
        legendX = legendX + ((strW > 0) and strW or 140) + 16
    end

    local bottomLabel = AcquireGraphLabel(self)
    bottomLabel:SetPoint("BOTTOMLEFT", self.graph, "BOTTOMLEFT", 8, 8)
    self:ApplyFont(bottomLabel, "GameFontHighlightSmall")
    bottomLabel:SetTextColor(0.7, 0.7, 0.7, 0.8)
    bottomLabel:SetText(string.format("Lv %d", minLvl))

    local rightLabel = AcquireGraphLabel(self)
    rightLabel:SetPoint("BOTTOMRIGHT", self.graph, "BOTTOMRIGHT", -8, 8)
    self:ApplyFont(rightLabel, "GameFontHighlightSmall")
    rightLabel:SetTextColor(0.7, 0.7, 0.7, 0.8)
    rightLabel:SetText(string.format("Lv %d (Red dot = Deaths)", maxLvl))
end

function VZ:RenderCurveTab(charRuns, lvl)
    if lvl == "Summary" then
        self:RenderRunSummaryCurveTab(charRuns)
        return
    end

    local LAYOUT = self.LAYOUT
    self.curvePanel:Show()
    self:WipeDots()
    ResetLiveLabels(self)

    if not self.graph then
        ShowCurveEmptyMessage(self, L["Dashboard LibGraph Missing"])
        return
    end

    local runPlots = {}
    local globalMaxX, globalMaxY = 0, 0
    local maxPlausibleXpH = math.max(10000, ((XToLevel.Player and XToLevel.Player.maxXP) or 1000) * 15)

    for _, run in ipairs(charRuns) do
        local d = run.data
        if d then
            local isAct = (run.charKey == self:GetCurrentCharacterKey() and (lvl == "Active" or lvl == (UnitLevel and UnitLevel("player"))))
            local snapshots = (isAct and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.activeSnapshots) or d.snapshots or {}

            if (#snapshots < 2) and (not isAct) then
                local totalT = math.max(1, d.activeTime or d.totalTime or 1)
                local totalXP = math.max(1, d.totalXP or ((d.soloXP or 0) + (d.partyXP or 0)) or 1000)
                local pace = math.min(math.floor((totalXP / totalT) * 3600), maxPlausibleXpH)
                snapshots = {
                    { t = 0, xph = pace, realTime = d.startTime or time() },
                    { t = totalT, xph = pace, realTime = d.endTime or time() },
                }
            end

            if #snapshots >= 2 then
                local rawList = {}
                for _, pt in ipairs(snapshots) do
                    local t = math.max(0, pt.t or 0)
                    table.insert(rawList, { t = t, xph = math.min(pt.xph or 0, maxPlausibleXpH), realTime = pt.realTime })
                end
                table.sort(rawList, function(a, b) return (a.t or 0) < (b.t or 0) end)

                local cleanList, lastT, runMaxY, runMaxX = {}, -1, 0, 0
                for _, pt in ipairs(rawList) do
                    if pt.t > lastT then
                        table.insert(cleanList, pt)
                        lastT = pt.t
                        if pt.t > runMaxX then runMaxX = pt.t end
                        if pt.xph > runMaxY then runMaxY = pt.xph end
                    end
                end

                if #cleanList >= 2 then
                    if cleanList[1].t > 0 then
                        table.insert(cleanList, 1, { t = 0, xph = cleanList[1].xph, realTime = cleanList[1].realTime })
                    end
                    local totalT = d.activeTime or d.totalTime or 0
                    if (not isAct) and totalT > runMaxX then
                        table.insert(cleanList, { t = totalT, xph = cleanList[#cleanList].xph, realTime = cleanList[#cleanList].realTime })
                        runMaxX = totalT
                    end
                    if runMaxX > globalMaxX then globalMaxX = runMaxX end
                    if runMaxY > globalMaxY then globalMaxY = runMaxY end
                    table.insert(runPlots, {
                        run = run,
                        cleanList = cleanList,
                        peakXph = runMaxY,
                        duration = runMaxX,
                        events = (isAct and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.activeEvents) or d.events or {},
                    })
                end
            end
        end
    end

    if #runPlots == 0 then
        self.graph:ResetData()
        self.graph:Hide()
        ShowCurveEmptyMessage(self, L["Dashboard No Curve Data"])
        return
    end

    self.graph:SetWidth(LAYOUT.graphW)
    self.graph:SetHeight(LAYOUT.graphH)
    self.graph:Show()
    self.graph:ResetData()

    if globalMaxY < 1000 then globalMaxY = 1000 end
    local yUpper = globalMaxY * 1.15
    local totalSpanX = math.max(60, globalMaxX)

    self.graph:SetXAxis(0, totalSpanX)
    self.graph:SetYAxis(0, yUpper)

    local xInterval
    if totalSpanX <= 300 then xInterval = 60
    elseif totalSpanX <= 900 then xInterval = 180
    elseif totalSpanX <= 1800 then xInterval = 300
    elseif totalSpanX <= 3600 then xInterval = 600
    elseif totalSpanX <= 7200 then xInterval = 1200
    else xInterval = 3600 end

    self.graph:SetGridSpacing(xInterval, PickYInterval(yUpper))

    local canvasW, canvasH = self.graph:GetWidth(), self.graph:GetHeight()
    local parentFrame = self.graph.TextFrame or self.graph

    for _, plot in ipairs(runPlots) do
        local run = plot.run
        local col = run.color
        local compressed = self:CompressSnapshots(plot.cleanList, 0.04, totalSpanX, yUpper)
        if not compressed or #compressed < 2 then compressed = plot.cleanList end

        local seriesData = {}
        for _, pt in ipairs(compressed) do table.insert(seriesData, { pt.t or 0, pt.xph or 0 }) end

        self.graph:AddFilledDataSeries(seriesData, col.fill)
        self.graph:AddDataSeries(seriesData, col.line)

        for _, pt in ipairs(compressed) do
            local normX = math.max(0, math.min(1, (pt.t or 0) / totalSpanX))
            local normY = math.max(0, math.min(1, (pt.xph or 0) / yUpper))
            local dot = self:AcquireDot(parentFrame)
            dot:ClearAllPoints()
            dot:SetPoint("CENTER", self.graph, "BOTTOMLEFT", normX * canvasW, normY * canvasH)
            dot.tex:SetVertexColor(col.dot[1], col.dot[2], col.dot[3], col.dot[4])

            local rIndex, cKey, cPt = run.index, run.charKey, pt
            dot:SetScript("OnEnter", function(dotFrame) VZ:ShowVertexTooltip(dotFrame, cPt, cKey, rIndex) end)
            dot:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)
        end

        for _, qCluster in ipairs(self:ClusterQuestEvents(plot.events)) do
            local normX = math.max(0, math.min(1, (qCluster.t or 0) / totalSpanX))
            local yVal = self:GetCurveYAtTime(compressed, qCluster.t or 0)
            local normY = math.max(0, math.min(1, yVal / yUpper))
            local poi = self:AcquirePoiDot(parentFrame)
            poi:ClearAllPoints()
            poi:SetPoint("CENTER", self.graph, "BOTTOMLEFT", normX * canvasW, normY * canvasH)

            local cCluster, cRun, cPace = qCluster, run, yVal
            poi:SetScript("OnEnter", function(poiFrame) VZ:ShowQuestPoiTooltip(poiFrame, cCluster, cRun, cPace) end)
            poi:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)
        end
    end

    self.graph:RefreshGraph()

    local legendX = 60
    for _, plot in ipairs(runPlots) do
        local run, col = plot.run, plot.run.color
        local legLabel = AcquireGraphLabel(self)
        legLabel:SetPoint("TOPLEFT", self.graph, "TOPLEFT", legendX, -8)
        self:ApplyFont(legLabel, "GameFontHighlightSmall")
        legLabel:SetTextColor(col.color[1], col.color[2], col.color[3], 0.95)
        legLabel:SetText(string.format(L["Dashboard Legend Peak"], run.index, run.name, XToLevel.Lib:NumberFormat(math.floor(plot.peakXph))))
        local strW = (legLabel.GetStringWidth and legLabel:GetStringWidth()) or 140
        legendX = legendX + ((strW > 0) and strW or 140) + 16
    end

    local bottomLabel = AcquireGraphLabel(self)
    bottomLabel:SetPoint("BOTTOMLEFT", self.graph, "BOTTOMLEFT", 8, 8)
    self:ApplyFont(bottomLabel, "GameFontHighlightSmall")
    bottomLabel:SetTextColor(0.7, 0.7, 0.7, 0.8)
    bottomLabel:SetText(L["Dashboard Curve Start"])

    local rightLabel = AcquireGraphLabel(self)
    rightLabel:SetPoint("BOTTOMRIGHT", self.graph, "BOTTOMRIGHT", -8, 8)
    self:ApplyFont(rightLabel, "GameFontHighlightSmall")
    rightLabel:SetTextColor(0.7, 0.7, 0.7, 0.8)
    rightLabel:SetText(L["Dashboard Curve Max"] .. XToLevel.Lib:TimeFormat(totalSpanX))
end
