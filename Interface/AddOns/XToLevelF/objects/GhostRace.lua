

local addonName, addonTable = ...
local _G = _G
local XToLevel = _G.XToLevel or {}
_G.XToLevel = XToLevel

XToLevel.GhostRace = XToLevel.GhostRace or {
    MAX_ACTIVE_GHOSTS = 5,
    WIRE_PREFIX = "!XTLF_GHOST:1:",
    compiledCurves = {},
    bars = {},
    container = nil,
    lastCompiledLevel = nil,
    lastCompiledMode = nil,
    isMoving = false,
}

local GR = XToLevel.GhostRace

local wipe = wipe or table.wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
local activeCurvesScratch = {}
local L = setmetatable({}, {
    __index = function(t, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end,
})

local function GetConfig()
    local db = XToLevel.db
    if type(db) == "table" and type(db.profile) == "table" and type(db.profile.ghostRace) == "table" then
        return db.profile.ghostRace
    end
    return nil
end

local function SortEventsByT(a, b)
    return a.t < b.t
end

local function FormatTime(t)
    if XToLevel.Lib and XToLevel.Lib.TimeFormat then
        return XToLevel.Lib:TimeFormat(t)
    end
    return string.format("%ds", t or 0)
end

local function Bar_OnDragStart(btnSelf)
    if InCombatLockdown and InCombatLockdown() then return end
    local cfg = GetConfig()
    local isShift = IsShiftKeyDown and IsShiftKeyDown()
    if isShift or (cfg and cfg.dockMode == "detached") then
        if cfg and cfg.dockMode ~= "detached" then
            GR:DetachFromDock()
        end
        GR:StartDetachedDrag()
    elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
        local mode = XToLevel.db.profile.averageDisplay.mode
        if mode == 1 and XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Blocky"] and XToLevel.AverageFrameAPI["Blocky"].StartDrag then
            XToLevel.AverageFrameAPI["Blocky"]:StartDrag()
        elseif mode == 2 and XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Classic"] and XToLevel.AverageFrameAPI["Classic"].StartDrag then
            XToLevel.AverageFrameAPI["Classic"]:StartDrag()
        end
    end
end

local function Bar_OnDragStop(btnSelf)
    if GR.isMoving then
        GR:StopDetachedDrag()
    elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
        local mode = XToLevel.db.profile.averageDisplay.mode
        if mode == 1 and XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Blocky"] and XToLevel.AverageFrameAPI["Blocky"].StopDrag then
            XToLevel.AverageFrameAPI["Blocky"]:StopDrag()
        elseif mode == 2 and XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Classic"] and XToLevel.AverageFrameAPI["Classic"].StopDrag then
            XToLevel.AverageFrameAPI["Classic"]:StopDrag()
        end
    end
end

local function Bar_OnMouseUp(btnSelf, button)
    local b = button or arg1
    local isShift = IsShiftKeyDown and IsShiftKeyDown()
    local cfg = GetConfig()
    if b == "RightButton" and isShift and cfg and cfg.dockMode == "detached" then
        GR:DockToWindow()
    elseif IsControlKeyDown and IsControlKeyDown() and b == "LeftButton" then
        if XToLevel.Visualizer and XToLevel.Visualizer.Toggle then
            XToLevel.Visualizer:Toggle()
        end
    elseif b == "RightButton" then
        if not XToLevel.db or not XToLevel.db.profile or not XToLevel.db.profile.general or XToLevel.db.profile.general.allowSettingsClick ~= false then
            if XToLevel.Config and XToLevel.Config.Open then
                XToLevel.Config:Open("GhostRace")
            end
        end
    end
end

local function Bar_OnUpdate(bSelf)
    local curM = bSelf.hoveredMarker or (GR.GetMarkerAtCursor and GR:GetMarkerAtCursor(bSelf))
    if curM ~= bSelf._activeMarkerInTooltip then
        bSelf._activeMarkerInTooltip = curM
        GR:ShowBarTooltip(bSelf, curM)
    end
end

local function Bar_OnEnter(btnSelf)
    local hovered = btnSelf.hoveredMarker or (GR.GetMarkerAtCursor and GR:GetMarkerAtCursor(btnSelf))
    GR:ShowBarTooltip(btnSelf, hovered)
    if btnSelf.SetScript then
        btnSelf:SetScript("OnUpdate", Bar_OnUpdate)
    end
end

local function Bar_OnLeave(btnSelf)
    if btnSelf.SetScript then
        btnSelf:SetScript("OnUpdate", nil)
    end
    btnSelf._activeMarkerInTooltip = nil
    if btnSelf.markerButtons then
        for _, mb in ipairs(btnSelf.markerButtons) do
            if mb:IsShown() and MouseIsOver and MouseIsOver(mb) then
                return
            end
        end
    end
    btnSelf.hoveredMarker = nil
    if GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == btnSelf then
        GameTooltip:Hide()
    end
end

local function MarkerButton_OnEnter(btnSelf)
    local pBar = btnSelf.parentBar
    if not pBar then return end
    pBar.hoveredMarker = btnSelf.markerData
    GR:ShowBarTooltip(pBar, btnSelf.markerData)
end

local function MarkerButton_OnLeave(btnSelf)
    local pBar = btnSelf.parentBar
    if not pBar then return end
    pBar.hoveredMarker = nil
    if not MouseIsOver or MouseIsOver(pBar) then
        GR:ShowBarTooltip(pBar)
    elseif GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == pBar then
        GameTooltip:Hide()
    end
end

local function MarkerButton_OnDragStart(btnSelf)
    local pBar = btnSelf.parentBar
    local fn = pBar and pBar:GetScript("OnDragStart")
    if fn then fn(pBar) end
end

local function MarkerButton_OnDragStop(btnSelf)
    local pBar = btnSelf.parentBar
    local fn = pBar and pBar:GetScript("OnDragStop")
    if fn then fn(pBar) end
end

local function MarkerButton_OnMouseUp(btnSelf, button)
    local pBar = btnSelf.parentBar
    local fn = pBar and pBar:GetScript("OnMouseUp")
    if fn then fn(pBar, button) end
end

local function GetPlayerCurrentLevel()
    local pLvl = XToLevel.Player and XToLevel.Player.level
    if type(pLvl) == "number" and pLvl > 0 and not (issecretvalue and issecretvalue(pLvl)) then
        return pLvl
    end
    if XToLevel.Lib and XToLevel.Lib.SafeNumber then
        local lvl = XToLevel.Lib:SafeNumber(UnitLevel, "player")
        if lvl and lvl > 0 then return lvl end
    end
    if UnitLevel then
        local ok, lvl = pcall(UnitLevel, "player")
        if ok and type(lvl) == "number" and lvl > 0 and not (issecretvalue and issecretvalue(lvl)) then
            return lvl
        end
    end
    return 1
end

local function GetPlayerXPAndMax()
    local cur, max
    if XToLevel.Lib and XToLevel.Lib.SafeNumber then
        cur = XToLevel.Lib:SafeNumber(UnitXP, "player")
        max = XToLevel.Lib:SafeNumber(UnitXPMax, "player")
    end
    if not cur and UnitXP then
        local ok, v = pcall(UnitXP, "player")
        if ok and type(v) == "number" and not (issecretvalue and issecretvalue(v)) then
            cur = v
        end
    end
    if not max and UnitXPMax then
        local ok, v = pcall(UnitXPMax, "player")
        if ok and type(v) == "number" and not (issecretvalue and issecretvalue(v)) then
            max = v
        end
    end
    if not cur then
        cur = (XToLevel.Player and XToLevel.Player.currentXP) or 0
    end
    if not max then
        max = (XToLevel.Player and XToLevel.Player.maxXP) or 1
    end
    if max <= 0 then max = 1 end
    return cur, max
end

function GR:GetPlayerLevelElapsed()
    
    if XToLevel.Player and XToLevel.Player.GetTimePlayed then
        local _, levelPlayed = XToLevel.Player:GetTimePlayed()
        if type(levelPlayed) == "number" and levelPlayed > 0 then
            return levelPlayed
        end
    end

    
    if XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
        XToLevel:RequestTimePlayed(false)
    end

    
    if XToLevel.Player and XToLevel.Player.GetLevelTimePlayed then
        local plt = XToLevel.Player:GetLevelTimePlayed()
        if type(plt) == "number" and plt > 0 then
            return plt
        end
    end

    
    local data = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
    local ld = data and data.levelData
    if ld then
        local activeTime = (ld.soloTime or 0) + (ld.partyTime or 0)
        if activeTime > 0 then
            return activeTime
        end
    end

    
    local timer = data and data.timer
    if type(timer) == "table" and type(timer.timePlayed_accumulated) == "number" and timer.timePlayed_accumulated > 0 then
        local elapsed = timer.timePlayed_accumulated
        local now = time and time() or 0
        if not timer.paused and type(timer.lastUnpausedTime) == "number" and timer.lastUnpausedTime > 0 then
            elapsed = elapsed + math.max(0, now - timer.lastUnpausedTime)
        end
        return elapsed
    end

    return 0
end

function GR:GetPlayerCumulativeElapsed(fromLevel)
    fromLevel = tonumber(fromLevel) or 1
    local curLvl = GetPlayerCurrentLevel()
    if fromLevel > 1 and curLvl < fromLevel then
        return 0
    end
    local data = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
    local levelElapsed = self:GetPlayerLevelElapsed()
    if not data or type(data.levelHistory) ~= "table" then
        return levelElapsed
    end

    local priorSum = 0
    if fromLevel > 1 then
        for lvl, rec in pairs(data.levelHistory) do
            local nLvl = tonumber(lvl)
            if nLvl and nLvl >= fromLevel and nLvl < curLvl and type(rec) == "table" then
                local dur = self:ExtractLevelDuration(rec)
                if dur and dur > 0 then
                    priorSum = priorSum + dur
                end
            end
        end
        return priorSum + levelElapsed
    end

    local highestCum = 0
    local highestCumLvl = 0

    for lvl, rec in pairs(data.levelHistory) do
        local nLvl = tonumber(lvl)
        if nLvl and nLvl < curLvl and type(rec) == "table" then
            local cTime = tonumber(rec.cumulativeTime) or tonumber(rec.cumulativeRuntime) or tonumber(rec.timePlayed)
            if cTime and cTime > 0 and nLvl > highestCumLvl then
                highestCum = cTime
                highestCumLvl = nLvl
            end
            local dur = self:ExtractLevelDuration(rec)
            if dur and dur > 0 then
                priorSum = priorSum + dur
            end
        end
    end

    if highestCumLvl == (curLvl - 1) and highestCum > 0 then
        return highestCum + levelElapsed
    end
    if priorSum > 0 then
        return priorSum + levelElapsed
    end

    if XToLevel.Player and XToLevel.Player.GetTimePlayed then
        local totalPlayed = XToLevel.Player:GetTimePlayed()
        if type(totalPlayed) == "number" and totalPlayed > 0 then
            return totalPlayed
        end
    end

    return levelElapsed
end

local function AreGhostListsEqual(listA, listB)
    if not listA or not listB then return false end
    if #listA ~= #listB then return false end
    for i = 1, #listA do
        if listA[i] ~= listB[i] then return false end
    end
    return true
end

function GR:GetActiveGhosts()
    local c = XToLevel.db and XToLevel.db.char
    if type(c) == "table" and type(c.ghostRace) == "table" and type(c.ghostRace.activeGhosts) == "table" then
        return c.ghostRace.activeGhosts
    end
    local cfg = GetConfig()
    if cfg and type(cfg.activeGhosts) == "table" then
        return cfg.activeGhosts
    end
    if type(c) == "table" then
        c.ghostRace = c.ghostRace or {}
        c.ghostRace.activeGhosts = c.ghostRace.activeGhosts or {}
        return c.ghostRace.activeGhosts
    end
    return {}
end

function GR:AddActiveGhost(ghostId)
    if not ghostId or ghostId == "" then return false, "invalid" end
    local active = self:GetActiveGhosts()
    if #active >= self.MAX_ACTIVE_GHOSTS then return false, "max" end
    for _, id in ipairs(active) do
        if id == ghostId then return false, "exists" end
    end
    table.insert(active, ghostId)
    return true
end

function GR:RemoveActiveGhost(ghostId)
    if not ghostId or ghostId == "" then return false end
    local active = self:GetActiveGhosts()
    for i, id in ipairs(active) do
        if id == ghostId then
            table.remove(active, i)
            return true
        end
    end
    return false
end

function GR:ClearActiveGhosts()
    local active = self:GetActiveGhosts()
    wipe(active)
    return true
end

function GR:RebuildActiveCurves(force)
    local cfg = GetConfig()
    if not cfg or not cfg.enabled then
        wipe(self.compiledCurves)
        self.lastCompiledGhosts = nil
        return
    end

    local curLvl = GetPlayerCurrentLevel()
    local _, playerMaxXP = GetPlayerXPAndMax()
    local mode = cfg.mode or "level"
    local activeGhosts = self:GetActiveGhosts()

    if not force and self.lastCompiledLevel == curLvl and self.lastCompiledMode == mode and AreGhostListsEqual(self.lastCompiledGhosts, activeGhosts) then
        return
    end

    self.lastCompiledLevel = curLvl
    self.lastCompiledMode = mode
    self.lastCompiledGhosts = {}
    for i, id in ipairs(activeGhosts) do
        self.lastCompiledGhosts[i] = id
    end
    wipe(self.compiledCurves)

    for _, ghostId in ipairs(activeGhosts) do
        local desc = self:ResolveGhostDescriptor(ghostId)
        if desc then
            if mode == "cumulative" then
                local curve = self:CompileCumulativeCurve(desc.levelHistory, playerMaxXP)
                if curve then
                    curve.desc = desc
                    self.compiledCurves[ghostId] = curve
                end
            else
                local rec = desc.levelHistory and (desc.levelHistory[curLvl] or desc.levelHistory[tostring(curLvl)])
                if rec then
                    local curve = self:CompileLevelCurve(rec, playerMaxXP)
                    if curve then
                        curve.desc = desc
                        curve.level = curLvl
                        self.compiledCurves[ghostId] = curve
                    end
                end
            end
        end
    end
end

function GR:ExtractLevelDuration(rec)
    if type(rec) ~= "table" then return nil end
    local dur = tonumber(rec.duration) or tonumber(rec.levelTime) or tonumber(rec.activeTime) or tonumber(rec.totalTime) or tonumber(rec.time)
    if dur and dur > 0 then return dur end
    local solo = tonumber(rec.soloTime) or 0
    local party = tonumber(rec.partyTime) or 0
    if (solo + party) > 0 then return solo + party end
    return nil
end

local ExtractLevelDuration = function(rec)
    return GR:ExtractLevelDuration(rec)
end

function GR:CompileLevelCurve(rec, fallbackMaxXP)
    local duration = ExtractLevelDuration(rec)
    if not duration or duration <= 0 then return nil end

    local maxXP = tonumber(rec.maxXP) or tonumber(rec.xpTotal) or tonumber(rec.totalXP) or tonumber(fallbackMaxXP) or 1
    if maxXP <= 0 then maxXP = 1 end

    local points = { { t = 0, pct = 0.0, xp = 0 } }
    local markers = {}
    local isInterpolated = true

    
    local events, snapshots = nil, nil
    if type(rec.dataCompressed) == "string" and rec.dataCompressed ~= "" then
        if XToLevel.Lib and XToLevel.Lib.DecompressLevelPayload then
            events, snapshots = XToLevel.Lib:DecompressLevelPayload(rec.dataCompressed)
        end
    elseif type(rec.events) == "table" then
        events, snapshots = rec.events, rec.snapshots
    end

    if type(events) == "table" and #events > 0 then
        local sorted = {}
        for _, ev in ipairs(events) do
            if type(ev) == "table" and type(ev.t) == "number" and ev.t >= 0 then
                sorted[#sorted + 1] = ev
            end
        end
        table.sort(sorted, SortEventsByT)

        if #sorted > 0 then
            isInterpolated = false
            local cumXP = 0
            for _, ev in ipairs(sorted) do
                local tClamped = math.min(duration, math.max(0, ev.t))
                local xpGain = tonumber(ev.xp) or 0
                if xpGain > 0 then
                    cumXP = cumXP + xpGain
                    if cumXP > maxXP then cumXP = maxXP end
                    local pct = math.min(1.0, cumXP / maxXP)
                    local prev = points[#points]
                    if tClamped > prev.t then
                        points[#points + 1] = { t = tClamped, pct = pct, xp = cumXP }
                    else
                        prev.pct = math.max(prev.pct, pct)
                        prev.xp = math.max(prev.xp, cumXP)
                    end
                end

                
                local evType = ev.type
                if not evType and ev.typeId and XToLevel.Lib and XToLevel.Lib.ResolveString then
                    evType = XToLevel.Lib:ResolveString(ev.typeId)
                end
                if type(evType) == "string" then
                    evType = evType:lower()
                else
                    evType = ""
                end

                if (evType == "quest" or evType == "dungeon" or evType == "death") and #markers < 25 then
                    local evName = ev.name
                    if not evName and ev.nameId and XToLevel.Lib and XToLevel.Lib.ResolveString then
                        evName = XToLevel.Lib:ResolveString(ev.nameId)
                    end
                    if not evName or evName == "" then
                        evName = evType
                    end
                    if XToLevel.Lib and XToLevel.Lib.SanitizeText then
                        evName = XToLevel.Lib:SanitizeText(evName)
                    end

                    local markerPct = math.min(1.0, cumXP / maxXP)
                    markers[#markers + 1] = {
                        pct = markerPct,
                        t = tClamped,
                        kind = evType,
                        label = evName,
                        xp = xpGain,
                    }
                end
            end
        end
    end

    
    local last = points[#points]
    if last.t < duration then
        points[#points + 1] = { t = duration, pct = 1.0, xp = maxXP }
    else
        last.pct = 1.0
        last.xp = maxXP
    end

    return {
        points = points,
        markers = markers,
        totalDuration = duration,
        maxXP = maxXP,
        isInterpolated = isInterpolated,
        soloTime = tonumber(rec.soloTime) or 0,
        partyTime = tonumber(rec.partyTime) or 0,
        deaths = (type(rec.deaths) == "table" and #rec.deaths) or tonumber(rec.deaths) or 0,
    }
end

function GR:CompileCumulativeCurve(levelHistory, fallbackMaxXP)
    if type(levelHistory) ~= "table" then return nil end

    local levels = {}
    for lvl, rec in pairs(levelHistory) do
        local n = tonumber(lvl)
        if n and n >= 1 and type(rec) == "table" then
            levels[#levels + 1] = n
        end
    end
    table.sort(levels)
    if #levels == 0 then return nil end

    local points = { { t = 0, score = levels[1], level = levels[1], pct = 0.0 } }
    local cumT = 0
    local isInterpolated = false

    for _, lvl in ipairs(levels) do
        local rec = levelHistory[lvl] or levelHistory[tostring(lvl)]
        local sub = self:CompileLevelCurve(rec, fallbackMaxXP)
        if sub then
            if sub.isInterpolated then isInterpolated = true end
            for i = 2, #sub.points do
                local pt = sub.points[i]
                points[#points + 1] = {
                    t = cumT + pt.t,
                    score = lvl + pt.pct,
                    level = lvl,
                    pct = pt.pct,
                }
            end
            cumT = cumT + sub.totalDuration
        end
    end

    if #points < 2 then return nil end
    return {
        isCumulative = true,
        points = points,
        markers = {},
        totalDuration = cumT,
        isInterpolated = isInterpolated,
        startLevel = levels[1],
        minLevel = levels[1],
        maxLevel = levels[#levels],
    }
end

function GR:EvalCurveAtTime(curve, t)
    local pts = curve and curve.points
    if not pts or #pts == 0 then return 0.0, false end
    if not curve.totalDuration or curve.totalDuration <= 0 then return 0.0, false end
    if t <= 0 then return 0.0, false end
    if t >= curve.totalDuration then
        return 1.0, true
    end

    
    local lo, hi = 1, #pts
    while (hi - lo) > 1 do
        local mid = math.floor((lo + hi) * 0.5)
        if pts[mid].t <= t then
            lo = mid
        else
            hi = mid
        end
    end

    local p0, p1 = pts[lo], pts[hi]
    local span = p1.t - p0.t
    if span <= 0 then
        return p1.pct, false
    end
    local frac = (t - p0.t) / span
    if frac < 0 then frac = 0.0 elseif frac > 1.0 then frac = 1.0 end
    local pct = p0.pct + (p1.pct - p0.pct) * frac
    if pct < 0.0 then pct = 0.0 elseif pct > 1.0 then pct = 1.0 end
    return pct, false
end

function GR:EvalTimeAtPct(curve, targetPct)
    local pts = curve and curve.points
    if not pts or #pts == 0 then return 0 end
    if not curve.totalDuration or curve.totalDuration <= 0 then return 0 end
    if targetPct <= 0 then return 0 end
    if targetPct >= 1.0 then return curve.totalDuration end

    
    local lo, hi = 1, #pts
    while (hi - lo) > 1 do
        local mid = math.floor((lo + hi) * 0.5)
        if pts[mid].pct <= targetPct then
            lo = mid
        else
            hi = mid
        end
    end

    local p0, p1 = pts[lo], pts[hi]
    local span = p1.pct - p0.pct
    if span <= 0 then
        return p0.t
    end
    local frac = (targetPct - p0.pct) / span
    if frac < 0 then frac = 0.0 elseif frac > 1.0 then frac = 1.0 end
    local t = p0.t + (p1.t - p0.t) * frac
    return t
end

function GR:EvalCumulativeAtTime(curve, t)
    local pts = curve and curve.points
    if not pts or #pts == 0 then return 1, 0.0, false end
    if not curve.totalDuration or curve.totalDuration <= 0 then
        return (pts[1] and pts[1].level) or 1, 0.0, false
    end
    if t <= 0 then
        return (pts[1] and pts[1].level) or 1, 0.0, false
    end
    if t >= curve.totalDuration then
        local last = pts[#pts]
        return last.level, last.pct, true
    end

    
    local lo, hi = 1, #pts
    while (hi - lo) > 1 do
        local mid = math.floor((lo + hi) * 0.5)
        if pts[mid].t <= t then
            lo = mid
        else
            hi = mid
        end
    end

    local p0, p1 = pts[lo], pts[hi]
    local span = p1.t - p0.t
    local score = (span > 0) and (p0.score + (p1.score - p0.score) * ((t - p0.t) / span)) or p1.score
    local gLvl = math.floor(score)
    local minLvl = (pts[1] and pts[1].level) or 1
    local maxLvl = (pts[#pts] and pts[#pts].level) or 60
    if gLvl < minLvl then gLvl = minLvl elseif gLvl > maxLvl then gLvl = maxLvl end
    local gPct = score - gLvl
    if gPct < 0.0 then gPct = 0.0 elseif gPct > 1.0 then gPct = 1.0 end
    return gLvl, gPct, false
end

function GR:ResolveGhostDescriptor(ghostId)
    if type(ghostId) ~= "string" then return nil end
    local kind, key = ghostId:match("^(%a+):(.+)$")
    if not kind or not key then return nil end

    if kind == "char" then
        local svChar = (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
            or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char)
            or {}
        local entry = svChar[key]
        if type(entry) ~= "table" or type(entry.data) ~= "table" then return nil end

        local info = entry.info or {}
        local displayName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(info.name or key))
            or info.name
            or key
        local lh = entry.data.levelHistory or {}

        local minL, maxL = 999, 0
        for lvl, rec in pairs(lh) do
            local n = tonumber(lvl)
            if n and type(rec) == "table" then
                if n < minL then minL = n end
                if n > maxL then maxL = n end
            end
        end

        local desc = {
            id = ghostId,
            kind = "char",
            key = key,
            name = displayName,
            class = (type(info.class) == "string" and info.class ~= "") and info.class:upper() or "WARRIOR",
            realm = info.realm or "",
            levelHistory = lh,
        }
        if maxL > 0 then
            desc.minLevel = minL
            desc.maxLevel = maxL
        end
        return desc

    elseif kind == "import" then
        local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
        local run = runs and runs[key]
        if type(run) ~= "table" then return nil end

        local displayName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(run.name or key))
            or run.name
            or key
        local lh = run.levelHistory or {}

        local minL, maxL = tonumber(run.minLevel), tonumber(run.maxLevel)
        if not (minL and maxL and maxL > 0) then
            minL, maxL = 999, 0
            for lvl, rec in pairs(lh) do
                local n = tonumber(lvl)
                if n and type(rec) == "table" then
                    if n < minL then minL = n end
                    if n > maxL then maxL = n end
                end
            end
        end

        local desc = {
            id = ghostId,
            kind = "import",
            key = key,
            name = displayName,
            class = (type(run.class) == "string" and run.class ~= "") and run.class:upper() or "WARRIOR",
            realm = run.realm or "Imported",
            levelHistory = lh,
        }
        if maxL and maxL > 0 then
            desc.minLevel = minL
            desc.maxLevel = maxL
        end
        return desc
    end

    return nil
end

function GR:GetAvailableGhostsList()
    local list = {}
    local activeCharKey = (XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)
        or (XToLevel.Visualizer and XToLevel.Visualizer.GetCurrentCharacterKey and XToLevel.Visualizer:GetCurrentCharacterKey())

    
    local svChar = (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
        or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char)
        or {}

    for cKey, entry in pairs(svChar) do
        if cKey ~= activeCharKey and type(entry) == "table" and type(entry.data) == "table" then
            local lh = entry.data.levelHistory
            if type(lh) == "table" and next(lh) ~= nil then
                local minL, maxL = 999, 0
                for lvl, rec in pairs(lh) do
                    local n = tonumber(lvl)
                    if n and type(rec) == "table" then
                        if n < minL then minL = n end
                        if n > maxL then maxL = n end
                    end
                end
                if maxL > 0 then
                    local info = entry.info or {}
                    local name = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(info.name or cKey))
                        or info.name
                        or cKey
                    local cls = (type(info.class) == "string" and info.class ~= "") and info.class:upper() or "WARRIOR"

                    local hex = "|cFFFFFFFF"
                    if XToLevel.Lib and XToLevel.Lib.GetClassColorHex then
                        hex = XToLevel.Lib:GetClassColorHex(cls):gsub("|r$", "")
                    end
                    local coloredName = hex .. name .. "|r"
                    local rangeStr = (minL == maxL) and string.format("Lv %d", minL) or string.format("Lv %d-%d", minL, maxL)
                    list["char:" .. cKey] = string.format("%s (Alt, %s)", coloredName, rangeStr)
                end
            end
        end
    end

    
    local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
    if type(runs) == "table" then
        for rId, run in pairs(runs) do
            if type(run) == "table" and type(run.levelHistory) == "table" and next(run.levelHistory) ~= nil then
                local minL, maxL = tonumber(run.minLevel), tonumber(run.maxLevel)
                if not (minL and maxL and maxL > 0) then
                    minL, maxL = 999, 0
                    for lvl, rec in pairs(run.levelHistory) do
                        local n = tonumber(lvl)
                        if n and type(rec) == "table" then
                            if n < minL then minL = n end
                            if n > maxL then maxL = n end
                        end
                    end
                end
                if maxL and maxL > 0 then
                    local name = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(run.name or rId))
                        or run.name
                        or rId
                    local cls = (type(run.class) == "string" and run.class ~= "") and run.class:upper() or "WARRIOR"

                    local hex = "|cFFFFFFFF"
                    if XToLevel.Lib and XToLevel.Lib.GetClassColorHex then
                        hex = XToLevel.Lib:GetClassColorHex(cls):gsub("|r$", "")
                    end
                    local coloredName = hex .. name .. "|r"
                    local rangeStr = (minL == maxL) and string.format("Lv %d", minL) or string.format("Lv %d-%d", minL, maxL)
                    list["import:" .. rId] = string.format("%s [Imported, %s]", coloredName, rangeStr)
                end
            end
        end
    end

    return list
end

function GR:GetPlayerClassToken()
    if UnitClass then
        local _, token = UnitClass("player")
        if token and token ~= "" then
            return token:upper()
        end
    end
    local charKey = XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char
    local svChar = (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
        or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char)
    if svChar and charKey and svChar[charKey] and svChar[charKey].info and svChar[charKey].info.class then
        return tostring(svChar[charKey].info.class):upper()
    end
    return "WARRIOR"
end

function GR:GetBestClassGhostId(targetClass)
    if not targetClass or targetClass == "" then
        targetClass = self:GetPlayerClassToken()
    end
    targetClass = targetClass:upper()

    local activeCharKey = (XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)
        or (XToLevel.Visualizer and XToLevel.Visualizer.GetCurrentCharacterKey and XToLevel.Visualizer:GetCurrentCharacterKey())

    local bestGhostId = nil
    local bestMaxLevel = 0
    local bestDuration = 999999999

    
    local svChar = (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
        or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char)
        or {}

    for cKey, entry in pairs(svChar) do
        if cKey ~= activeCharKey and type(entry) == "table" and type(entry.data) == "table" then
            local info = entry.info or {}
            local cClass = (type(info.class) == "string" and info.class ~= "") and info.class:upper() or "WARRIOR"
            if cClass == targetClass then
                local lh = entry.data.levelHistory
                if type(lh) == "table" and next(lh) ~= nil then
                    local maxL = 0
                    local totalDur = 0
                    for lvl, rec in pairs(lh) do
                        local n = tonumber(lvl)
                        if n and type(rec) == "table" then
                            if n > maxL then maxL = n end
                            local dur = self:ExtractLevelDuration(rec)
                            if dur and dur > 0 then
                                totalDur = totalDur + dur
                            end
                        end
                    end
                    if maxL > 0 then
                        if maxL > bestMaxLevel or (maxL == bestMaxLevel and totalDur < bestDuration) then
                            bestMaxLevel = maxL
                            bestDuration = totalDur
                            bestGhostId = "char:" .. cKey
                        end
                    end
                end
            end
        end
    end

    
    local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
    if type(runs) == "table" then
        for rId, run in pairs(runs) do
            if type(run) == "table" then
                local rClass = (type(run.class) == "string" and run.class ~= "") and run.class:upper() or "WARRIOR"
                if rClass == targetClass then
                    local lh = run.levelHistory or {}
                    local maxL = tonumber(run.maxLevel) or 0
                    local totalDur = tonumber(run.totalDuration) or 0
                    if maxL <= 0 or totalDur <= 0 then
                        for lvl, rec in pairs(lh) do
                            local n = tonumber(lvl)
                            if n and type(rec) == "table" then
                                if n > maxL then maxL = n end
                                local dur = self:ExtractLevelDuration(rec)
                                if dur and dur > 0 then
                                    totalDur = totalDur + dur
                                end
                            end
                        end
                    end
                    if maxL > 0 then
                        if maxL > bestMaxLevel or (maxL == bestMaxLevel and totalDur < bestDuration) then
                            bestMaxLevel = maxL
                            bestDuration = totalDur
                            bestGhostId = "import:" .. rId
                        end
                    end
                end
            end
        end
    end

    return bestGhostId
end

function GR:RaceClassPb(targetClass)
    if not targetClass or targetClass == "" then
        targetClass = self:GetPlayerClassToken()
    end
    targetClass = targetClass:upper()

    local ghostId = self:GetBestClassGhostId(targetClass)
    if not ghostId then
        local clsName = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[targetClass]) or targetClass
        local msg = string.format(L["No personal best or alt found for class %s."] or "No personal best or alt found for class %s.", clsName)
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r " .. msg)
        end
        return false, msg
    end

    self:ClearActiveGhosts()
    local ok, err = self:AddActiveGhost(ghostId)
    if not ok then
        return false, err
    end

    if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
        XToLevel.db.profile.ghostRace.enabled = true
    end

    if self.RebuildActiveCurves then
        self:RebuildActiveCurves(true)
    end
    if XToLevel.Average and XToLevel.Average.Update then
        XToLevel.Average:Update()
    end

    local desc = self:ResolveGhostDescriptor(ghostId)
    local gName = (desc and desc.name) or ghostId
    local msg = string.format(L["Now racing: %s"] or "Now racing: %s", gName)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[XToLevelF]|r " .. msg)
    end

    return true, ghostId
end

function GR:ExportGhostString(charKey, levelSpec)
    if not charKey or type(charKey) ~= "string" then
        charKey = (XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)
    end
    if not charKey or type(charKey) ~= "string" then
        return nil, "No character key specified"
    end

    local cleanKey = charKey:gsub("^char:", "")
    local svChar = (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
        or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char)
        or {}
    local entry = svChar[cleanKey] or svChar[charKey]

    
    local activeKey = XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char
    if not entry and activeKey and (cleanKey == activeKey or charKey == activeKey) then
        entry = XToLevel.db.char
    end

    if type(entry) ~= "table" then
        return nil, "Character profile not found"
    end

    local lh = (entry.data and entry.data.levelHistory) or entry.levelHistory
    if type(lh) ~= "table" or next(lh) == nil then
        return nil, "No valid level history to export"
    end

    
    local targetLevels = nil
    if levelSpec ~= nil then
        if type(levelSpec) == "number" then
            targetLevels = { [levelSpec] = true }
        elseif type(levelSpec) == "table" then
            local set = {}
            local hasAny = false
            for k, v in pairs(levelSpec) do
                if type(k) == "number" and v then
                    set[k] = true
                    hasAny = true
                elseif type(v) == "number" then
                    set[v] = true
                    hasAny = true
                end
            end
            if hasAny then
                targetLevels = set
            end
        elseif type(levelSpec) == "string" and not levelSpec:match("^%s*$") then
            if XToLevel.ImportExport and XToLevel.ImportExport.ParseLevelRange then
                local parsed = XToLevel.ImportExport:ParseLevelRange(levelSpec)
                if parsed then
                    targetLevels = parsed
                end
            end
            if not targetLevels then
                targetLevels = {}
                for rawPart in levelSpec:gmatch("[^,]+") do
                    local part = rawPart:gsub("^%s*(.-)%s*$", "%1")
                    local startL, endL = part:match("^(%d+)%s*-%s*(%d+)$")
                    if startL and endL then
                        for l = tonumber(startL), tonumber(endL) do
                            targetLevels[l] = true
                        end
                    else
                        local singleL = tonumber(part:match("^(%d+)$"))
                        if singleL then
                            targetLevels[singleL] = true
                        end
                    end
                end
                if next(targetLevels) == nil then
                    targetLevels = nil
                end
            end
        end
    end

    local info = entry.info or {}
    local charName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(info.name or cleanKey))
        or info.name
        or cleanKey
    local charClass = (type(info.class) == "string" and info.class ~= "") and info.class:upper() or "WARRIOR"
    local charRealm = info.realm or (GetRealmName and GetRealmName()) or ""
    local charRace = info.race or ""
    local ruleset = info.ruleset or "Classic"

    local cleanHistory = {}
    local minL, maxL = 999, 0

    for lvl, rec in pairs(lh) do
        local n = tonumber(lvl)
        if n and n >= 1 and type(rec) == "table" and (not targetLevels or targetLevels[n]) then
            local dur = self:ExtractLevelDuration(rec)
            if dur and dur > 0 then
                if n < minL then minL = n end
                if n > maxL then maxL = n end

                
                local rawEvents = nil
                if type(rec.dataCompressed) == "string" and rec.dataCompressed ~= "" then
                    if XToLevel.Lib and XToLevel.Lib.DecompressLevelPayload then
                        rawEvents = XToLevel.Lib:DecompressLevelPayload(rec.dataCompressed)
                    end
                elseif type(rec.events) == "table" then
                    rawEvents = rec.events
                end

                
                local cleanEvents = {}
                if type(rawEvents) == "table" then
                    for _, ev in ipairs(rawEvents) do
                        if type(ev) == "table" and type(ev.t) == "number" and ev.t >= 0 then
                            local evType = ev.type
                            if (not evType or evType == "") and ev.typeId and XToLevel.Lib and XToLevel.Lib.ResolveString then
                                evType = XToLevel.Lib:ResolveString(ev.typeId)
                            end
                            local evName = ev.name
                            if (not evName or evName == "") and ev.nameId and XToLevel.Lib and XToLevel.Lib.ResolveString then
                                evName = XToLevel.Lib:ResolveString(ev.nameId)
                            end
                            if XToLevel.Lib and XToLevel.Lib.SanitizeText and evName then
                                evName = XToLevel.Lib:SanitizeText(evName)
                            end

                            cleanEvents[#cleanEvents + 1] = {
                                t = ev.t,
                                xp = tonumber(ev.xp) or 0,
                                type = evType or "",
                                name = evName or "",
                            }
                        end
                    end
                end

                cleanHistory[n] = {
                    duration = dur,
                    maxXP = tonumber(rec.maxXP) or tonumber(rec.xpTotal) or tonumber(rec.totalXP) or 1,
                    soloTime = tonumber(rec.soloTime) or 0,
                    partyTime = tonumber(rec.partyTime) or 0,
                    deaths = (type(rec.deaths) == "table" and #rec.deaths) or tonumber(rec.deaths) or 0,
                    cumulativeTime = tonumber(rec.cumulativeTime) or tonumber(rec.cumulativeRuntime) or tonumber(rec.timePlayed) or 0,
                    events = cleanEvents,
                }
            end
        end
    end

    if targetLevels and next(cleanHistory) == nil then
        local errFmt = (L and L["Level %s not found in history"]) or "Level %s not found in history"
        local displaySpec = tostring(levelSpec)
        if type(levelSpec) == "table" then
            local lvls = {}
            for l in pairs(targetLevels) do table.insert(lvls, l) end
            table.sort(lvls)
            displaySpec = table.concat(lvls, ", ")
        end
        return nil, string.format(errFmt, displaySpec)
    end

    if maxL == 0 or next(cleanHistory) == nil then
        return nil, "No valid level history with positive duration to export"
    end

    local payload = {
        version = 1,
        name = charName,
        class = charClass,
        race = charRace,
        realm = charRealm,
        ruleset = ruleset,
        exportedAt = time and time() or 0,
        minLevel = minL,
        maxLevel = maxL,
        levelRange = (minL == maxL) and tostring(minL) or (minL .. "-" .. maxL),
        levelHistory = cleanHistory,
    }

    local AceSerializer = LibStub and LibStub("AceSerializer-3.0", true)
    local LibDeflate = LibStub and LibStub("LibDeflate", true)
    if not (AceSerializer and LibDeflate) then
        return nil, "Missing serialization libraries"
    end

    local serialized = AceSerializer:Serialize(payload)
    if not serialized then
        return nil, "Serialization failed"
    end

    local compressed = LibDeflate:CompressDeflate(serialized, { level = 9 })
    if not compressed then
        return nil, "Compression failed"
    end

    local encoded = LibDeflate:EncodeForPrint(compressed)
    if not encoded then
        return nil, "Encoding failed"
    end

    return self.WIRE_PREFIX .. encoded
end

function GR:ImportGhostString(rawStr, customAlias)
    if type(rawStr) ~= "string" then
        return false, "Invalid import string (not a string)"
    end

    local cleanStr = rawStr:gsub("^%s+", ""):gsub("%s+$", "")
    local prefix = self.WIRE_PREFIX
    if cleanStr:sub(1, #prefix) ~= prefix then
        return false, "Invalid format or unrecognized ghost version header"
    end

    local encoded = cleanStr:sub(#prefix + 1)
    if encoded == "" then
        return false, "Empty payload body"
    end

    local AceSerializer = LibStub and LibStub("AceSerializer-3.0", true)
    local LibDeflate = LibStub and LibStub("LibDeflate", true)
    if not (AceSerializer and LibDeflate) then
        return false, "Missing decompression libraries"
    end

    local decoded = LibDeflate:DecodeForPrint(encoded)
    if not decoded then
        return false, "Failed to decode payload (corrupted data)"
    end

    local decompressed = LibDeflate:DecompressDeflate(decoded)
    if not decompressed then
        return false, "Failed to decompress payload (corrupted deflate stream)"
    end

    local success, payload = AceSerializer:Deserialize(decompressed)
    if not success or type(payload) ~= "table" then
        return false, "Failed to deserialize ghost run payload"
    end

    if type(payload.levelHistory) ~= "table" or next(payload.levelHistory) == nil then
        return false, "Payload contains no valid level history"
    end

    local validLevels = {}
    local minL, maxL = 999, 0
    for lvl, rec in pairs(payload.levelHistory) do
        local n = tonumber(lvl)
        if n and n >= 1 and type(rec) == "table" then
            local dur = self:ExtractLevelDuration(rec)
            if dur and dur > 0 then
                if n < minL then minL = n end
                if n > maxL then maxL = n end
                validLevels[n] = rec
            end
        end
    end

    if maxL == 0 or next(validLevels) == nil then
        return false, "Payload has no levels with valid duration"
    end

    local runName = (type(customAlias) == "string" and customAlias:gsub("^%s+", ""):gsub("%s+$", "") ~= "")
        and customAlias:gsub("^%s+", ""):gsub("%s+$", "")
        or payload.name
        or "Imported Ghost"
    if XToLevel.Lib and XToLevel.Lib.SanitizeText then
        runName = XToLevel.Lib:SanitizeText(runName)
    end

    local runClass = (type(payload.class) == "string" and payload.class ~= "") and payload.class:upper() or "WARRIOR"
    local runRealm = payload.realm or "Imported"
    local runRace = payload.race or ""
    local runRuleset = payload.ruleset or "Classic"

    local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
    if not runs then
        if XToLevel.db and XToLevel.db.global then
            XToLevel.db.global.ghostRuns = {}
            runs = XToLevel.db.global.ghostRuns
        else
            runs = {}
        end
    end

    local baseId = runName:lower():gsub("%s+", "_"):gsub("[^%w_]", "")
    if baseId == "" then baseId = "run" end
    local runId = baseId
    if runs[runId] then
        local counter = 1
        while runs[baseId .. "_" .. counter] do
            counter = counter + 1
        end
        runId = baseId .. "_" .. counter
    end

    local ghostRun = {
        id = runId,
        name = runName,
        class = runClass,
        race = runRace,
        realm = runRealm,
        ruleset = runRuleset,
        importedAt = time and time() or 0,
        minLevel = minL,
        maxLevel = maxL,
        levelRange = (minL == maxL) and tostring(minL) or (minL .. "-" .. maxL),
        levelHistory = validLevels,
    }
    runs[runId] = ghostRun

    
    local ghostId = "import:" .. runId
    self:AddActiveGhost(ghostId)

    return true, runId
end

function GR:DeleteImportedGhostRun(runId)
    if not runId or type(runId) ~= "string" or runId == "" then
        return false, "Invalid run ID"
    end

    local cleanId = runId:gsub("^import:", "")
    local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
    if not runs or not runs[cleanId] then
        return false, "Imported ghost run not found"
    end

    local runName = runs[cleanId].name or cleanId
    runs[cleanId] = nil

    
    local ghostId = "import:" .. cleanId
    self:RemoveActiveGhost(ghostId)

    local svChar = _G["XToLevelFDB"] and _G["XToLevelFDB"].char
    if type(svChar) == "table" then
        for _, charEntry in pairs(svChar) do
            if type(charEntry) == "table" and type(charEntry.ghostRace) == "table" and type(charEntry.ghostRace.activeGhosts) == "table" then
                for i = #charEntry.ghostRace.activeGhosts, 1, -1 do
                    if charEntry.ghostRace.activeGhosts[i] == ghostId then
                        table.remove(charEntry.ghostRace.activeGhosts, i)
                    end
                end
            end
        end
    end

    if self.RebuildActiveCurves then
        self:RebuildActiveCurves(true)
    end
    if XToLevel.Average and XToLevel.Average.Update then
        XToLevel.Average:Update()
    end

    return true, runName
end

local function GetRegularXPBarStrataAndLevel()
    local xpBar = _G["XToLevel_AverageFrame_Blocky_XPBar"]
    if xpBar then
        local strata = (xpBar.GetFrameStrata and xpBar:GetFrameStrata()) or "LOW"
        local level = (xpBar.GetFrameLevel and xpBar:GetFrameLevel()) or 3
        return strata, level
    end

    local blockyParent = _G["XToLevel_AverageFrame_Blocky_PlayerFrame"]
    if blockyParent then
        local strata = (blockyParent.GetFrameStrata and blockyParent:GetFrameStrata()) or "LOW"
        local parentLevel = (blockyParent.GetFrameLevel and blockyParent:GetFrameLevel()) or 1
        return strata, parentLevel + 2
    end

    local classic = _G["XToLevel_AverageFrame_Classic"]
    if classic then
        local strata = (classic.GetFrameStrata and classic:GetFrameStrata()) or "LOW"
        local classicLevel = (classic.GetFrameLevel and classic:GetFrameLevel()) or 1
        return strata, classicLevel + 2
    end

    return "LOW", 3
end

function GR:Initialize()
    if self.container then return end

    local f = CreateFrame("Frame", "XToLevel_GhostRaceContainer", UIParent)
    local strata, level = GetRegularXPBarStrataAndLevel()
    f:SetFrameStrata(strata)
    if f.SetFrameLevel then f:SetFrameLevel(level) end
    f:EnableMouse(false)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    self.container = f

    self:RebuildActiveCurves(true)
    self:Update()
end

function GR:DetachFromDock()
    local cfg = GetConfig()
    if not cfg then return end
    cfg.dockMode = "detached"

    local scale = math.max(0.5, math.min(2.0, tonumber(cfg.scale) or 1.0))
    local left, top

    if self.container then
        left = self.container.GetLeft and self.container:GetLeft()
        top = self.container.GetTop and self.container:GetTop()
    end

    if not (left and top and left > 0 and top > 0) then
        local anchor = self.lastDockAnchor or _G["XToLevel_AverageFrame_Blocky_PlayerFrame"] or _G["XToLevel_AverageFrame_Classic"]
        if anchor and anchor.GetLeft and anchor.GetTop then
            left = anchor:GetLeft()
            top = anchor.GetBottom and (anchor:GetBottom() - 4) or anchor:GetTop()
        end
    end

    
    local dockOrient = (self.lastDockMetrics and self.lastDockMetrics.orientation)
        or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.orientation)
        or "h"
    cfg.detachedOrientation = dockOrient

    local dockLen = (self.lastDockMetrics and self.lastDockMetrics.length)
    if dockLen and dockLen > 0 then
        if dockOrient == "v" then
            cfg.detachedHeight = dockLen
        else
            cfg.detachedWidth = dockLen
        end
    end

    if UIParent and self.container then
        self.container:SetParent(UIParent)
        local strata, level = GetRegularXPBarStrataAndLevel()
        self.container:SetFrameStrata(strata)
        if self.container.SetFrameLevel then self.container:SetFrameLevel(level) end
        self.container:SetScale(scale)
        if left and top and left > 0 and top > 0 then
            self.container:ClearAllPoints()
            self.container:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            cfg.detachedPos = {
                point = "TOPLEFT",
                relativePoint = "BOTTOMLEFT",
                x = left * scale,
                y = top * scale,
            }
        end
    end

    if XToLevel.Average and XToLevel.Average.Update then
        XToLevel.Average:Update()
    end
end

function GR:DockToWindow()
    local cfg = GetConfig()
    if not cfg then return end
    cfg.dockMode = "docked"
    if GameTooltip and GameTooltip.Hide then
        GameTooltip:Hide()
    end
    self:Update()
    if XToLevel.Average and XToLevel.Average.Update then
        XToLevel.Average:Update()
    end
end

function GR:StartDetachedDrag()
    if InCombatLockdown and InCombatLockdown() then return end
    local cfg = GetConfig()
    if not cfg or cfg.dockMode ~= "detached" then return end
    local isShift = IsShiftKeyDown and IsShiftKeyDown()
    local allowDrag = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.allowDrag) or isShift
    if not self.isMoving and allowDrag then
        if self.container and self.container.StartMoving then
            self.container:StartMoving()
            self.isMoving = true
            if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
        end
    end
end

function GR:StopDetachedDrag()
    if not self.isMoving then return end
    local frame = self.container
    if frame and frame.StopMovingOrSizing then
        frame:StopMovingOrSizing()
    end
    self.isMoving = false

    local scale = (frame and frame.GetScale and frame:GetScale()) or 1.0
    if scale <= 0 then scale = 1.0 end
    local left = frame and frame.GetLeft and frame:GetLeft()
    local top = frame and frame.GetTop and frame:GetTop()
    local cfg = GetConfig()
    if left and top and cfg and UIParent and frame.ClearAllPoints and frame.SetPoint then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        cfg.detachedPos = {
            point = "TOPLEFT",
            relativePoint = "BOTTOMLEFT",
            x = left * scale,
            y = top * scale,
        }
    end
    if frame and frame.SetUserPlaced then
        frame:SetUserPlaced(false)
    end
    self:Update()
end

function GR:AcquireBar(index)
    if self.bars[index] then
        return self.bars[index]
    end

    local bar = CreateFrame("Button", "XToLevel_GhostRaceBar" .. index, self.container or UIParent)
    bar:EnableMouse(true)
    local strata, level = GetRegularXPBarStrataAndLevel()
    bar:SetFrameStrata(strata)
    if bar.SetFrameLevel then
        bar:SetFrameLevel(level)
    end
    if bar.RegisterForClicks then
        bar:RegisterForClicks("RightButtonUp", "LeftButtonUp")
    end
    if bar.RegisterForDrag then
        bar:RegisterForDrag("LeftButton")
    end

    bar:SetScript("OnDragStart", Bar_OnDragStart)
    bar:SetScript("OnDragStop", Bar_OnDragStop)
    bar:SetScript("OnMouseUp", Bar_OnMouseUp)
    bar:SetScript("OnEnter", Bar_OnEnter)
    bar:SetScript("OnLeave", Bar_OnLeave)

    local function makeTex(layer, subLevel, r, g, b, a)
        local t = bar:CreateTexture(nil, layer, nil, subLevel or 0)
        if t.SetColorTexture then
            t:SetColorTexture(r, g, b, a)
        end
        return t
    end

    bar.track = makeTex("BACKGROUND", 0, 0.06, 0.06, 0.08, 0.90)
    bar.track:SetAllPoints()

    bar.bTop = makeTex("BORDER", 0, 0.25, 0.25, 0.28, 0.95)
    bar.bTop:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    bar.bTop:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    bar.bTop:SetHeight(1)

    bar.bBottom = makeTex("BORDER", 0, 0.25, 0.25, 0.28, 0.95)
    bar.bBottom:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
    bar.bBottom:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    bar.bBottom:SetHeight(1)

    bar.bLeft = makeTex("BORDER", 0, 0.25, 0.25, 0.28, 0.95)
    bar.bLeft:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    bar.bLeft:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
    bar.bLeft:SetWidth(1)

    bar.bRight = makeTex("BORDER", 0, 0.25, 0.25, 0.28, 0.95)
    bar.bRight:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    bar.bRight:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    bar.bRight:SetWidth(1)

    bar.fill = makeTex("ARTWORK", 1, 0.3, 0.8, 1.0, 0.92)
    bar.ticks = {}
    bar.markerButtons = {}
    bar.evalState = {}

    bar.playerMarker = makeTex("OVERLAY", 3, 1.0, 0.88, 0.25, 0.95)

    bar.deltaText = bar:CreateFontString(nil, "OVERLAY")
    bar.deltaText:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    bar.deltaText:SetJustifyH("RIGHT")
    bar.deltaText:SetPoint("RIGHT", bar, "RIGHT", -4, 0)

    bar.nameText = bar:CreateFontString(nil, "OVERLAY")
    bar.nameText:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    bar.nameText:SetJustifyH("LEFT")
    bar.nameText:SetPoint("LEFT", bar, "LEFT", 4, 0)
    bar.nameText:SetPoint("RIGHT", bar.deltaText, "LEFT", -4, 0)

    self.bars[index] = bar
    return bar
end

function GR:GetActiveBarCount()
    local cfg = GetConfig()
    if not cfg or not cfg.enabled then return 0 end
    local curLvl = GetPlayerCurrentLevel()
    local maxLvl = (XToLevel.Player and XToLevel.Player.GetMaxLevel and XToLevel.Player:GetMaxLevel()) or 60
    if curLvl >= maxLvl then return 0 end

    self:RebuildActiveCurves(false)

    local count = 0
    for _, ghostId in ipairs(self:GetActiveGhosts()) do
        if self.compiledCurves[ghostId] then
            count = count + 1
        end
    end
    return count
end

function GR:GetTotalSpan()
    local cfg = GetConfig()
    local count = self:GetActiveBarCount()
    if not cfg or count <= 0 then return 0 end
    local thickness = math.max(6, math.min(24, tonumber(cfg.thickness) or 10))
    local spacing = math.max(1, math.min(8, tonumber(cfg.spacing) or 2))
    return (count * thickness) + ((count - 1) * spacing)
end

function GR:Update(dockAnchor, dockMetrics)
    if not self.container then return end
    local cfg = GetConfig()
    local curLvl = GetPlayerCurrentLevel()
    local maxLvl = (XToLevel.Player and XToLevel.Player.GetMaxLevel and XToLevel.Player:GetMaxLevel()) or 60

    if not cfg or not cfg.enabled or curLvl >= maxLvl then
        self.container:Hide()
        for _, bar in ipairs(self.bars) do bar:Hide() end
        return
    end

    self:RebuildActiveCurves(false)

    wipe(activeCurvesScratch)
    for _, ghostId in ipairs(self:GetActiveGhosts()) do
        local c = self.compiledCurves[ghostId]
        if c then
            activeCurvesScratch[#activeCurvesScratch + 1] = c
        end
    end

    if #activeCurvesScratch == 0 then
        self.container:Hide()
        for _, bar in ipairs(self.bars) do bar:Hide() end
        return
    end

    local curXP, maxXP = GetPlayerXPAndMax()
    local playerPct = math.min(1.0, math.max(0.0, curXP / maxXP))
    local mode = cfg.mode or "level"
    local elapsed = (mode == "cumulative") and self:GetPlayerCumulativeElapsed() or self:GetPlayerLevelElapsed()
    local thickness = math.max(6, math.min(24, tonumber(cfg.thickness) or 10))
    local spacing = math.max(1, math.min(8, tonumber(cfg.spacing) or 2))

    local orientation = "h"
    local barLength = math.max(80, tonumber(cfg.detachedWidth) or 220)
    local dispMode = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.mode) or 1

    if dockMetrics then
        self.lastDockAnchor = dockAnchor
        self.lastDockMetrics = dockMetrics
    elseif cfg.dockMode == "docked" and (dispMode == 1 or dispMode == 2) and self.lastDockMetrics then
        dockMetrics = self.lastDockMetrics
        dockAnchor = dockAnchor or self.lastDockAnchor
    end

    if cfg.dockMode == "detached" then
        orientation = cfg.detachedOrientation
            or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.orientation)
            or "h"
        if orientation == "v" then
            barLength = math.max(60, tonumber(cfg.detachedHeight) or tonumber(cfg.detachedWidth) or 180)
        else
            barLength = math.max(80, tonumber(cfg.detachedWidth) or 220)
        end

        if UIParent and self.container:GetParent() ~= UIParent then
            self.container:SetParent(UIParent)
        end
        local strata, level = GetRegularXPBarStrataAndLevel()
        self.container:SetFrameStrata(strata)
        if self.container.SetFrameLevel then self.container:SetFrameLevel(level) end
        local scale = math.max(0.5, math.min(2.0, tonumber(cfg.scale) or 1.0))
        self.container:SetScale(scale)
        if not self.isMoving then
            if cfg.detachedPos and type(cfg.detachedPos.x) == "number" and type(cfg.detachedPos.y) == "number" and UIParent then
                self.container:ClearAllPoints()
                self.container:SetPoint(cfg.detachedPos.point or "TOPLEFT", UIParent, cfg.detachedPos.relativePoint or "BOTTOMLEFT", cfg.detachedPos.x / scale, cfg.detachedPos.y / scale)
            elseif UIParent then
                local curLeft = self.container.GetLeft and self.container:GetLeft()
                local curTop = self.container.GetTop and self.container:GetTop()
                if not (curLeft and curTop and curLeft > 0 and curTop > 0) then
                    local anchor = self.lastDockAnchor or _G["XToLevel_AverageFrame_Blocky_PlayerFrame"] or _G["XToLevel_AverageFrame_Classic"]
                    if anchor and anchor.GetLeft and anchor.GetTop then
                        curLeft = anchor:GetLeft()
                        curTop = (anchor.GetBottom and anchor:GetBottom() - 4) or anchor:GetTop()
                    end
                end
                self.container:ClearAllPoints()
                if curLeft and curTop and curLeft > 0 and curTop > 0 then
                    self.container:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", curLeft, curTop)
                    cfg.detachedPos = {
                        point = "TOPLEFT",
                        relativePoint = "BOTTOMLEFT",
                        x = curLeft * scale,
                        y = curTop * scale,
                    }
                else
                    self.container:SetPoint("CENTER", UIParent, "CENTER", 0, 100)
                    cfg.detachedPos = {
                        point = "CENTER",
                        relativePoint = "CENTER",
                        x = 0,
                        y = 100 * scale,
                    }
                end
            end
        end
        if orientation == "h" then
            self.container:SetWidth(barLength)
            self.container:SetHeight(self:GetTotalSpan())
        else
            self.container:SetWidth(self:GetTotalSpan())
            self.container:SetHeight(barLength)
        end
    elseif dockMetrics then
        
        if dockAnchor and self.container:GetParent() ~= dockAnchor then
            self.container:SetParent(dockAnchor)
        end
        local strata, level = GetRegularXPBarStrataAndLevel()
        self.container:SetFrameStrata(strata)
        if self.container.SetFrameLevel then self.container:SetFrameLevel(level) end
        self.container:SetScale(1.0)
        orientation = dockMetrics.orientation or "h"
        barLength = dockMetrics.length or 100
        local relPoint = dockMetrics.relPoint or "TOPLEFT"
        self.container:ClearAllPoints()
        self.container:SetPoint("TOPLEFT", dockAnchor, relPoint, dockMetrics.offsetX or 0, dockMetrics.offsetY or 0)
        if orientation == "h" then
            self.container:SetWidth(barLength)
            self.container:SetHeight(self:GetTotalSpan())
        else
            self.container:SetWidth(self:GetTotalSpan())
            self.container:SetHeight(barLength)
        end
    elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.mode == 2
        and _G["XToLevel_AverageFrame_Classic"] and _G["XToLevel_AverageFrame_Classic"].IsShown and _G["XToLevel_AverageFrame_Classic"]:IsShown() then
        
        local classicFrame = _G["XToLevel_AverageFrame_Classic"]
        self.container:SetParent(classicFrame)
        local strata, level = GetRegularXPBarStrataAndLevel()
        self.container:SetFrameStrata(strata)
        if self.container.SetFrameLevel then self.container:SetFrameLevel(level) end
        self.container:SetScale(1.0)
        orientation = "h"
        barLength = math.max(80, (classicFrame.GetWidth and classicFrame:GetWidth()) or 140)
        self.container:ClearAllPoints()
        self.container:SetPoint("TOPLEFT", classicFrame, "BOTTOMLEFT", 0, -4)
        self.container:SetWidth(barLength)
        self.container:SetHeight(self:GetTotalSpan())
    else
        
        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and (XToLevel.db.profile.averageDisplay.mode == 1 or XToLevel.db.profile.averageDisplay.mode == 2) and not dockMetrics then
            return
        end
    end

    self.container:Show()

    for idx, curve in ipairs(activeCurvesScratch) do
        local bar = self:AcquireBar(idx)
        bar.curveData = curve
        local strata, level = GetRegularXPBarStrataAndLevel()
        bar:SetFrameStrata(strata)
        if bar.SetFrameLevel then
            bar:SetFrameLevel(level)
        end
        bar:ClearAllPoints()

        local offset = (idx - 1) * (thickness + spacing)
        local barW, barH
        if orientation == "h" then
            barW, barH = barLength, thickness
            bar:SetPoint("TOPLEFT", self.container, "TOPLEFT", 0, -offset)
        else
            barW, barH = thickness, barLength
            bar:SetPoint("TOPLEFT", self.container, "TOPLEFT", offset, 0)
        end
        bar:SetWidth(barW)
        bar:SetHeight(barH)
        bar.orientation = orientation
        bar:Show()

        
        local ghostPct, ghostFinished, ghostLvl = 0, false, curLvl
        local timeDelta, xpDelta = 0, 0
        local isWaitingForLevel = false
        local startLevel = (mode == "cumulative" and curve.startLevel) or 1
        local barElapsed = elapsed
        if mode == "cumulative" then
            if startLevel > 1 then
                barElapsed = self:GetPlayerCumulativeElapsed(startLevel)
            end
            if curLvl < startLevel then
                isWaitingForLevel = true
                ghostLvl = startLevel
                ghostPct = 0
                ghostFinished = false
                timeDelta = 0
                xpDelta = 0
            else
                ghostLvl, ghostPct, ghostFinished = self:EvalCumulativeAtTime(curve, barElapsed)
                local playerScore = curLvl + playerPct
                local ghostScore = ghostLvl + ghostPct
                xpDelta = math.floor(((playerScore - ghostScore) * maxXP) + 0.5)
            end
        else
            ghostPct, ghostFinished = self:EvalCurveAtTime(curve, elapsed)
            local ghostTimeAtPlayerPct = self:EvalTimeAtPct(curve, playerPct)
            timeDelta = elapsed - ghostTimeAtPlayerPct
            xpDelta = math.floor(((playerPct - ghostPct) * maxXP) + 0.5)
        end

        local st = bar.evalState
        if not st then
            st = {}
            bar.evalState = st
        end
        st.elapsed = barElapsed
        st.isWaitingForLevel = isWaitingForLevel
        st.startLevel = startLevel
        st.playerPct = playerPct
        st.ghostPct = ghostPct
        st.ghostLvl = ghostLvl
        st.ghostFinished = ghostFinished
        st.timeDelta = timeDelta
        st.xpDelta = xpDelta
        st.maxXP = maxXP

        
        local r, g, b = 0.3, 0.8, 1.0
        if XToLevel.Lib and XToLevel.Lib.GetClassColor and curve.desc and curve.desc.class then
            r, g, b = XToLevel.Lib:GetClassColor(curve.desc.class)
        end
        if bar.fill.SetColorTexture then
            bar.fill:SetColorTexture(r, g, b, 0.92)
        end
        bar.fill:ClearAllPoints()

        
        
        
        local isPlayerLeading
        if mode == "cumulative" then
            if isWaitingForLevel then
                isPlayerLeading = true
            else
                local playerScore = curLvl + playerPct
                local ghostScore = ghostLvl + ghostPct
                isPlayerLeading = (playerScore >= ghostScore)
            end
        else
            isPlayerLeading = (playerPct >= ghostPct)
        end
        local hmr, hmg, hmb = 0.2, 1.0, 0.2
        if not isPlayerLeading then
            hmr, hmg, hmb = 1.0, 0.25, 0.25
        end

        if orientation == "h" then
            local fillW = math.max(1, (barW - 2) * ghostPct)
            if ghostPct > 0 then
                bar.fill:Show()
                bar.fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
                bar.fill:SetWidth(fillW)
                bar.fill:SetHeight(math.max(1, barH - 2))
            else
                bar.fill:Hide()
            end

            
            if cfg.showPlayerMarker ~= false then
                bar.playerMarker:Show()
                bar.playerMarker:ClearAllPoints()
                local mx = math.floor(1 + (barW - 3) * playerPct + 0.5)
                bar.playerMarker:SetPoint("TOPLEFT", bar, "TOPLEFT", mx, -1)
                bar.playerMarker:SetWidth(1)
                bar.playerMarker:SetHeight(math.max(1, barH - 2))
                if bar.playerMarker.SetColorTexture then
                    bar.playerMarker:SetColorTexture(hmr, hmg, hmb, 0.95)
                end
            else
                bar.playerMarker:Hide()
            end
        else
            local fillH = math.max(1, (barH - 2) * ghostPct)
            if ghostPct > 0 then
                bar.fill:Show()
                bar.fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
                bar.fill:SetWidth(math.max(1, barW - 2))
                bar.fill:SetHeight(fillH)
            else
                bar.fill:Hide()
            end

            if cfg.showPlayerMarker ~= false then
                bar.playerMarker:Show()
                bar.playerMarker:ClearAllPoints()
                local my = math.floor(1 + (barH - 3) * playerPct + 0.5)
                bar.playerMarker:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, my)
                bar.playerMarker:SetWidth(math.max(1, barW - 2))
                bar.playerMarker:SetHeight(1)
                if bar.playerMarker.SetColorTexture then
                    bar.playerMarker:SetColorTexture(hmr, hmg, hmb, 0.95)
                end
            else
                bar.playerMarker:Hide()
            end
        end

        
        if bar.ticks then
            for _, tick in ipairs(bar.ticks) do tick:Hide() end
            if bar.markerButtons then
                for _, mb in ipairs(bar.markerButtons) do mb:Hide() end
            end
            if cfg.showEventTicks ~= false and mode == "level" and type(curve.markers) == "table" then
                if not bar.markerButtons then bar.markerButtons = {} end
                for mIdx, mk in ipairs(curve.markers) do
                    if mIdx > 25 then break end
                    local tick = bar.ticks[mIdx]
                    if not tick then
                        tick = bar:CreateTexture(nil, "ARTWORK", nil, 2)
                        bar.ticks[mIdx] = tick
                    end
                    if tick.SetColorTexture then
                        if mk.kind == "death" then
                            tick:SetColorTexture(1.0, 0.2, 0.2, 0.9)
                        elseif mk.kind == "dungeon" then
                            tick:SetColorTexture(1.0, 0.65, 0.15, 0.85)
                        else
                            tick:SetColorTexture(1.0, 0.85, 0.2, 0.75)
                        end
                    end
                    tick:ClearAllPoints()

                    local mb = bar.markerButtons[mIdx]
                    if not mb then
                        mb = CreateFrame("Button", nil, bar)
                        mb:EnableMouse(true)
                        if mb.RegisterForClicks then mb:RegisterForClicks("RightButtonUp", "LeftButtonUp") end
                        if mb.RegisterForDrag then mb:RegisterForDrag("LeftButton") end
                        mb:SetScript("OnEnter", MarkerButton_OnEnter)
                        mb:SetScript("OnLeave", MarkerButton_OnLeave)
                        mb:SetScript("OnDragStart", MarkerButton_OnDragStart)
                        mb:SetScript("OnDragStop", MarkerButton_OnDragStop)
                        mb:SetScript("OnMouseUp", MarkerButton_OnMouseUp)
                        bar.markerButtons[mIdx] = mb
                    end
                    if mb.SetFrameLevel and bar.GetFrameLevel then
                        mb:SetFrameLevel(bar:GetFrameLevel() + 2)
                    end
                    mb.markerData = mk
                    mb.parentBar = bar

                    mb:ClearAllPoints()

                    if orientation == "h" then
                        local tx = math.floor(1 + (barW - 3) * mk.pct + 0.5)
                        tick:SetPoint("TOPLEFT", bar, "TOPLEFT", tx, -1)
                        tick:SetWidth(1)
                        tick:SetHeight(math.max(1, barH - 2))

                        mb:SetPoint("TOP", bar, "TOPLEFT", tx, -1)
                        mb:SetWidth(5)
                        mb:SetHeight(math.max(1, barH - 2))
                    else
                        local ty = math.floor(1 + (barH - 3) * mk.pct + 0.5)
                        tick:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, ty)
                        tick:SetWidth(math.max(1, barW - 2))
                        tick:SetHeight(1)

                        mb:SetPoint("LEFT", bar, "BOTTOMLEFT", 1, ty)
                        mb:SetWidth(math.max(1, barW - 2))
                        mb:SetHeight(5)
                    end
                    tick:Show()
                    mb:Show()
                end
            end
        end

        
        if cfg.showLabels ~= false and orientation == "h" and barH >= 12 and barW >= 95 then
            bar.nameText:Show()
            bar.deltaText:Show()
            local labelPrefix = (mode == "cumulative")
                and string.format("%s (L%d)", curve.desc.name, ghostLvl)
                or curve.desc.name
            bar.nameText:SetText(labelPrefix)

            if isWaitingForLevel then
                bar.deltaText:SetText(string.format("|cFF888888" .. (L["Starts Lv %d"] or "Starts Lv %d") .. "|r", startLevel))
            else
                local dFmt = cfg.deltaFormat or "both"
                local dStr = ""
                local timeStr = ""
                if mode == "level" and (dFmt == "time" or dFmt == "both") then
                    if XToLevel.Lib and XToLevel.Lib.FormatDeltaTime then
                        timeStr = XToLevel.Lib:FormatDeltaTime(timeDelta)
                    end
                end
                local xpStr = ""
                if dFmt == "xp" or dFmt == "both" or mode == "cumulative" then
                    local sign = (xpDelta >= 0) and "+" or "-"
                    local col = (xpDelta >= 0) and "|cFF00FF00" or "|cFFFF3333"
                    local formattedXP = (XToLevel.Lib and XToLevel.Lib.ShrinkNumber and XToLevel.Lib:ShrinkNumber(math.abs(xpDelta))) or tostring(math.abs(xpDelta))
                    xpStr = string.format("%s%s%s|r", col, sign, formattedXP)
                end

                if dFmt == "both" and mode == "level" then
                    if xpStr ~= "" and timeStr ~= "" then
                        dStr = xpStr .. " " .. timeStr
                    else
                        dStr = xpStr .. timeStr
                    end
                elseif dFmt == "time" and mode == "level" then
                    dStr = timeStr
                else
                    dStr = xpStr
                end

                bar.deltaText:SetText(dStr)
            end
        else
            bar.nameText:Hide()
            bar.deltaText:Hide()
        end
    end

    
    for i = #activeCurvesScratch + 1, #self.bars do
        self.bars[i]:Hide()
    end
end

function GR:GetMarkerAtCursor(barFrame, tolerance)
    if not barFrame or not barFrame.curveData or not barFrame.curveData.markers then
        return nil
    end
    if not (GetCursorPosition and barFrame.GetLeft and barFrame.GetWidth and barFrame.GetEffectiveScale) then
        return nil
    end
    local scale = barFrame:GetEffectiveScale()
    if not scale or scale <= 0 then scale = 1.0 end
    local cx, cy = GetCursorPosition()
    if not cx or not cy then return nil end
    cx, cy = cx / scale, cy / scale

    local left = barFrame:GetLeft()
    local top = barFrame:GetTop()
    local width = barFrame:GetWidth()
    local height = barFrame:GetHeight()
    if not (left and top and width and height and width > 0 and height > 0) then
        return nil
    end

    if cx < (left - 2) or cx > (left + width + 2) or cy > (top + 2) or cy < (top - height - 2) then
        return nil
    end

    local orientation = barFrame.orientation
    if not orientation then
        local cfg = GetConfig()
        if cfg and cfg.dockMode == "detached" then
            orientation = cfg.detachedOrientation or "h"
        elseif self.lastDockMetrics then
            orientation = self.lastDockMetrics.orientation or "h"
        else
            orientation = "h"
        end
    end

    local closestMarker = nil
    local minDist = tolerance or 4

    for _, mk in ipairs(barFrame.curveData.markers) do
        local markerPos
        if orientation == "h" then
            markerPos = left + 1 + (width - 3) * mk.pct
            local dist = math.abs(cx - markerPos)
            if dist < minDist then
                minDist = dist
                closestMarker = mk
            end
        else
            markerPos = (top - height) + 1 + (height - 3) * mk.pct
            local dist = math.abs(cy - markerPos)
            if dist < minDist then
                minDist = dist
                closestMarker = mk
            end
        end
    end

    return closestMarker
end

function GR:ShowBarTooltip(barFrame, markerData)
    if not barFrame then return end
    if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.tooltip == false then
        return
    end

    local curve = barFrame.curveData
    local st = barFrame.evalState
    if not curve or not st then return end

    if not markerData then
        markerData = barFrame.hoveredMarker or (self.GetMarkerAtCursor and self:GetMarkerAtCursor(barFrame))
    end

    local cfg = GetConfig()
    local mode = (cfg and cfg.mode) or "level"
    local r, g, b = 0.85, 0.85, 0.85
    if XToLevel.Lib and XToLevel.Lib.GetClassColor and curve.desc and curve.desc.class then
        r, g, b = XToLevel.Lib:GetClassColor(curve.desc.class)
    end

    if not GameTooltip then return end
    GameTooltip:SetOwner(barFrame, "ANCHOR_TOPLEFT")
    GameTooltip:ClearLines()

    local ghostTitle = string.format(L["Ghost Race: %s"] or "Ghost Race: %s", (curve.desc and curve.desc.name) or "Ghost")
    local ghostClassToken = (curve.desc and curve.desc.class) or "WARRIOR"
    local ghostClass = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[ghostClassToken]) or ghostClassToken
    GameTooltip:AddDoubleLine(
        ghostTitle,
        ghostClass,
        1, 0.82, 0,
        r, g, b
    )

    if mode == "cumulative" then
        if st.isWaitingForLevel then
            GameTooltip:AddLine(string.format("|cFFFF9900" .. (L["Ghost starts at Level %d"] or "Ghost starts at Level %d") .. "|r", st.startLevel or 1))
        else
            GameTooltip:AddDoubleLine(L["Total Played"] or "Total Run Elapsed:", FormatTime(st.elapsed), 1, 1, 1, 0.85, 0.85, 0.85)
            GameTooltip:AddDoubleLine(
                L["Ghost Position:"],
                string.format("Level %d (%.1f%%)", st.ghostLvl or 1, (st.ghostPct or 0) * 100),
                1, 1, 1, r, g, b
            )
        end
    else
        GameTooltip:AddDoubleLine(L["Level Played"] or "Level Elapsed:", FormatTime(st.elapsed), 1, 1, 1, 0.85, 0.85, 0.85)
        GameTooltip:AddDoubleLine(L["Ghost Split Time:"], FormatTime(curve.totalDuration), 1, 1, 1, 0.85, 0.85, 0.85)
        local progressLabel = string.format(L["Ghost Progress (%s):"], FormatTime(st.elapsed))
        local finishedStr = st.ghostFinished and (" " .. L["(Finished)"]) or ""
        GameTooltip:AddDoubleLine(
            progressLabel,
            string.format("%.1f%%%s", (st.ghostPct or 0) * 100, finishedStr),
            1, 1, 1, r, g, b
        )
        if st.timeDelta then
            local deltaStr = (XToLevel.Lib and XToLevel.Lib.FormatDeltaTime and XToLevel.Lib:FormatDeltaTime(st.timeDelta)) or ""
            if deltaStr ~= "" then
                GameTooltip:AddDoubleLine(L["Split Pace Delta:"], deltaStr, 1, 1, 1, 1, 1, 1)
            end
        end
    end

    local sign = ((st.xpDelta or 0) >= 0) and "+" or "-"
    local xpColR, xpColG, xpColB = ((st.xpDelta or 0) >= 0) and 0.2 or 1.0, ((st.xpDelta or 0) >= 0) and 1.0 or 0.25, 0.2
    local xpFormatted = (XToLevel.Lib and XToLevel.Lib.NumberFormat and XToLevel.Lib:NumberFormat(math.abs(st.xpDelta or 0))) or tostring(math.abs(st.xpDelta or 0))
    GameTooltip:AddDoubleLine(
        L["XP Lead / Deficit:"],
        string.format("%s%s XP", sign, xpFormatted),
        1, 1, 1, xpColR, xpColG, xpColB
    )

    if curve.isInterpolated then
        GameTooltip:AddLine(L["Note: Linear pace curve (no granular event log for this level)."], 0.65, 0.65, 0.65)
    end
    if curve.deaths and curve.deaths > 0 then
        GameTooltip:AddDoubleLine(L["Ghost Deaths (This Level):"], tostring(curve.deaths), 1, 1, 1, 1.0, 0.35, 0.35)
    end

    if markerData and markerData.label then
        GameTooltip:AddLine(" ")
        local kindStr = (markerData.kind == "death" and (L["Death"] or "Death"))
            or (markerData.kind == "dungeon" and (L["Dungeon"] or "Dungeon"))
            or (L["Quest"] or "Quest")
        local mr, mg, mb = 1.0, 0.85, 0.2
        if markerData.kind == "death" then
            mr, mg, mb = 1.0, 0.35, 0.35
        elseif markerData.kind == "dungeon" then
            mr, mg, mb = 1.0, 0.65, 0.15
        end

        local sanitizedLabel = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(markerData.label)) or markerData.label
        GameTooltip:AddDoubleLine(
            L["Ghost Event:"] or "Ghost Event:",
            sanitizedLabel,
            1, 0.82, 0,
            1, 1, 1
        )
        if markerData.kind == "death" then
            GameTooltip:AddDoubleLine(
                L["Event Type:"] or "Event Type:",
                kindStr,
                1, 1, 1,
                mr, mg, mb
            )
        else
            local xpPart = ""
            if markerData.xp and markerData.xp > 0 then
                local xpFmt = (XToLevel.Lib and XToLevel.Lib.NumberFormat and XToLevel.Lib:NumberFormat(markerData.xp)) or tostring(markerData.xp)
                xpPart = string.format(" (+%s XP)", xpFmt)
            end
            GameTooltip:AddDoubleLine(
                L["Event Type:"] or "Event Type:",
                string.format("%s%s", kindStr, xpPart),
                1, 1, 1,
                mr, mg, mb
            )
        end
    end

    GameTooltip:AddLine(" ")
    if cfg and cfg.dockMode ~= "detached" then
        GameTooltip:AddLine(L["Shift-Drag to Detach"] or "|cff00ff00Shift-Drag|r to detach bar", 0.7, 0.7, 0.7)
    else
        GameTooltip:AddLine(L["Shift-Right-Click to Dock"] or "|cff00ff00Shift-Right-Click|r to dock bar", 0.7, 0.7, 0.7)
    end
    GameTooltip:AddLine(L["Right Click To Configure"], 0.7, 0.7, 0.7)
    GameTooltip:Show()
end
