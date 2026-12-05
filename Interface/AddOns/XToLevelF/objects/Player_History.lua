local addonName, ns = ...
ns = ns or (XToLevel and XToLevel._ns) or {}
local Compat = ns.Compat or (XToLevel and XToLevel.Compat)
local P = XToLevel.Player

local function IsSecretVal(val)
    if Compat and Compat.IsSecret then return Compat.IsSecret(val) end
    return issecretvalue and issecretvalue(val) or false
end

function P:GetCurrentZoneName()
    local z = ""
    if GetRealZoneText then
        local ok, val = pcall(GetRealZoneText)
        if ok and type(val) == "string" and not IsSecretVal(val) then z = val end
    end
    if z == "" and GetZoneText then
        local ok, val = pcall(GetZoneText)
        if ok and type(val) == "string" and not IsSecretVal(val) then z = val end
    end
    if XToLevel.Lib and XToLevel.Lib.SanitizeText then
        z = XToLevel.Lib:SanitizeText(z)
    end
    if type(z) ~= "string" or z == "" then return "Unknown" end
    return z
end

function P:GetCurrentMapID()
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and type(mapID) == "number" and not IsSecretVal(mapID) then
            return mapID
        end
    end
    return nil
end

function P:GetOrCreateZoneEntry(ld, zoneName)
    if type(ld.zones) ~= "table" then ld.zones = {} end
    if type(ld.zoneOrder) ~= "number" then ld.zoneOrder = 0 end

    local entry = ld.zones[zoneName]
    if type(entry) ~= "table" then
        ld.zoneOrder = ld.zoneOrder + 1
        entry = {
            time = 0,
            xp = 0,
            deaths = 0,
            mapID = self:GetCurrentMapID(),
            firstSeen = time(),
            order = ld.zoneOrder,
        }
        ld.zones[zoneName] = entry
        return entry
    end

    if type(entry.time) ~= "number" then entry.time = 0 end
    if type(entry.xp) ~= "number" then entry.xp = 0 end
    if type(entry.deaths) ~= "number" then entry.deaths = 0 end
    if type(entry.firstSeen) ~= "number" then entry.firstSeen = time() end
    if type(entry.mapID) ~= "number" then entry.mapID = self:GetCurrentMapID() end
    if type(entry.order) ~= "number" then
        ld.zoneOrder = ld.zoneOrder + 1
        entry.order = ld.zoneOrder
    elseif entry.order > ld.zoneOrder then
        ld.zoneOrder = entry.order
    end
    return entry
end

function P:RecordZoneDeath(zoneName)
    local ld = self:GetLevelData()
    if not ld then return end
    local entry = self:GetOrCreateZoneEntry(ld, zoneName)
    entry.deaths = (entry.deaths or 0) + 1
end

function P:UpdateZoneTracking()
    local ld = self:GetLevelData()
    if not ld then return nil end
    if type(ld.zones) ~= "table" then ld.zones = {} end

    local currentZone = self:GetCurrentZoneName()
    local now = time()
    local elapsed = now - (ld.lastZoneTime or now)
    if elapsed > 0 and elapsed < 3600 then
        local prevZone = ld.lastZone or currentZone
        if type(prevZone) ~= "string" or prevZone == "" then
            local stale = type(ld.zones) == "table" and ld.zones[""] or nil
            ld.zones[""] = nil
            if type(stale) == "table" then
                local real = self:GetOrCreateZoneEntry(ld, currentZone)
                real.time = (real.time or 0) + (stale.time or 0)
                if type(stale.xp) == "number" then
                    real.xp = (real.xp or 0) + stale.xp
                end
            end
            prevZone = currentZone
        end
        local prevEntry = self:GetOrCreateZoneEntry(ld, prevZone)
        prevEntry.time = (prevEntry.time or 0) + elapsed
    end
    ld.lastZone = currentZone
    ld.lastZoneTime = now
    return currentZone
end

function P:GetSafeGroupSize()
    if not IsInGroup or not IsInGroup() then
        return 1
    end
    local num = GetNumGroupMembers and GetNumGroupMembers() or 0
    if IsSecretVal(num) then
        return 2
    end
    if type(num) ~= "number" or num <= 1 then
        local sub = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
        if IsSecretVal(sub) then
            return 2
        end
        return (type(sub) == "number" and sub > 0) and (sub + 1) or 2
    end
    return num
end

function P:UpdatePartyState()
    local ld = self:GetLevelData()
    if not ld then return end

    if type(ld.groupTime) ~= "table" then
        ld.groupTime = { [1] = ld.soloTime or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    end
    if type(ld.groupXP) ~= "table" then
        ld.groupXP = { [1] = ld.soloXP or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    end

    local inParty = (IsInGroup and IsInGroup()) or false
    local currentMembers = self:GetSafeGroupSize()

    local now = time()
    local delta = now - (ld.lastPartyStateChange or now)
    if delta < 0 or delta > 86400 then delta = 0 end

    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    local isPaused = tdata and tdata.paused

    if delta > 0 and not isPaused then
        local prevSize = ld.lastGroupSize or (ld.wasInParty and 2 or 1)
        if prevSize <= 1 then
            ld.soloTime = (ld.soloTime or 0) + delta
            ld.groupTime[1] = (ld.groupTime[1] or 0) + delta
        else
            ld.partyTime = (ld.partyTime or 0) + delta
            local bucket = math.min(5, math.max(2, prevSize))
            ld.groupTime[bucket] = (ld.groupTime[bucket] or 0) + delta
        end
    end

    ld.lastPartyStateChange = now
    ld.wasInParty = inParty
    ld.lastGroupSize = currentMembers
    if inParty and currentMembers > (ld.maxPartySize or 0) then
        ld.maxPartySize = currentMembers
    end
end

function P:ResetLevelData()
    self:UpdatePartyState()
    local inParty = (IsInGroup and IsInGroup()) or false
    local partySize = inParty and self:GetSafeGroupSize() or 0
    local curZone = self:GetCurrentZoneName()
    XToLevel.db.char.data.levelData = {
        soloTime = 0,
        partyTime = 0,
        soloXP = 0,
        partyXP = 0,
        groupTime = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
        groupXP = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
        killsXP = 0,
        questsXP = 0,
        dungeonsXP = 0,
        tradeskillXP = 0,
        explorationXP = 0,
        restedXPConsumed = 0,
        maxPartySize = partySize,
        lastPartyStateChange = time(),
        wasInParty = inParty,
        lastGroupSize = inParty and partySize or 1,
        combatTime = 0,
        movementTime = 0,
        oocMovementTime = 0,
        idleTime = 0,
        unknownTime = 0,
        eatingTime = 0,
        drinkingTime = 0,

        zones = {},
        zoneOrder = 0,
        primaryZone = nil,
        lastZone = curZone,
        lastZoneTime = time(),
        deaths = {},
        corpseWalkTime = 0,
        pendingDeath = nil,
        deathStartTimestamp = nil,
        ghostStartTimestamp = nil,
        lowestHpPct = 100,
        lowestHpDetails = nil,
        goldAtStart = (GetMoney and GetMoney()) or 0,
        burstWindow = {},
        maxBurstXP = 0,
        totalQuests = 0,
        weaponUpgrades = {},
    }
    XToLevel.db.char.data.levelStartTimestamp = time()
    self.lastSnapshotTime = nil
    self:ResetActivityCounters("level")
end

function P:RecordLevelXP(xpGained, category)
    local ld = self:GetLevelData()
    if not ld then return end
    self:UpdatePartyState()

    if type(ld.groupTime) ~= "table" then
        ld.groupTime = { [1] = ld.soloTime or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    end
    if type(ld.groupXP) ~= "table" then
        ld.groupXP = { [1] = ld.soloXP or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    end

    local inParty = (IsInGroup and IsInGroup()) or false
    local currentMembers = self:GetSafeGroupSize()

    if not inParty or currentMembers <= 1 then
        ld.soloXP = (ld.soloXP or 0) + xpGained
        ld.groupXP[1] = (ld.groupXP[1] or 0) + xpGained
    else
        ld.partyXP = (ld.partyXP or 0) + xpGained
        local bucket = math.min(5, math.max(2, currentMembers))
        ld.groupXP[bucket] = (ld.groupXP[bucket] or 0) + xpGained
    end

    if inParty and currentMembers > (ld.maxPartySize or 0) then
        ld.maxPartySize = currentMembers
    end

    if category == "kill" then
        ld.killsXP = (ld.killsXP or 0) + xpGained
    elseif category == "quest" then
        ld.questsXP = (ld.questsXP or 0) + xpGained
        ld.totalQuests = (ld.totalQuests or 0) + 1
    elseif category == "dungeon" then
        ld.dungeonsXP = (ld.dungeonsXP or 0) + xpGained
    elseif category == "tradeskill" then
        ld.tradeskillXP = (ld.tradeskillXP or 0) + xpGained
    elseif category == "battleground" then
        ld.bgXP = (ld.bgXP or 0) + xpGained
    elseif category == "exploration" then
        ld.explorationXP = (ld.explorationXP or 0) + xpGained
    end

    local currentZone = self:UpdateZoneTracking()
    if currentZone then
        local entry = self:GetOrCreateZoneEntry(ld, currentZone)
        entry.xp = (entry.xp or 0) + xpGained
    end

    if type(ld.burstWindow) ~= "table" then ld.burstWindow = {} end
    local now = time()
    table.insert(ld.burstWindow, { time = now, xp = xpGained })
    local windowXP = 0
    local valid = {}
    for _, entry in ipairs(ld.burstWindow) do
        if now - entry.time <= 60 then
            windowXP = windowXP + entry.xp
            table.insert(valid, entry)
        end
    end
    ld.burstWindow = valid
    if windowXP > (ld.maxBurstXP or 0) then
        ld.maxBurstXP = windowXP
    end
end

function P:OnPlayerDead(lastAttacker)
    local ld = self:GetLevelData()
    if not ld then return end

    if XToLevel.DeathMarks and XToLevel.DeathMarks.ShouldRecordDeaths then
        if not XToLevel.DeathMarks:ShouldRecordDeaths() then return end
    end

    if type(ld.deaths) ~= "table" then ld.deaths = {} end

    ld.deathStartTimestamp = time()
    ld.ghostStartTimestamp = nil
    local x, y, mapID = XToLevel.Lib:GetPlayerCoordinates()
    if not mapID and C_Map and C_Map.GetBestMapForUnit then
        mapID = C_Map.GetBestMapForUnit("player")
        if IsSecretVal(mapID) then mapID = nil end
    end
    local zone = self:GetCurrentZoneName()
    local subzone = GetSubZoneText and GetSubZoneText()
    if IsSecretVal(subzone) or not subzone or subzone == "" then subzone = zone end

    local killerName = (lastAttacker and lastAttacker.name) or "Unknown Threat"
    local killerLvl = (lastAttacker and lastAttacker.level) or nil
    local isElite = (lastAttacker and lastAttacker.isElite) or false
    local kType = (lastAttacker and lastAttacker.type) or "NPC"
    local cause = (lastAttacker and lastAttacker.cause) or "Melee"

    local isInstance, instanceType = false, "none"
    if IsInInstance then isInstance, instanceType = IsInInstance() end
    local isDefaultExcluded = (isInstance and instanceType and instanceType ~= "none")
    local isBanned = (x and y and mapID and XToLevel.DeathMarks and XToLevel.DeathMarks.IsLocationBanned and XToLevel.DeathMarks:IsLocationBanned(mapID, x, y)) or false
    local isExcludedZone = (mapID and XToLevel.DeathMarks and XToLevel.DeathMarks.IsZoneExcluded and XToLevel.DeathMarks:IsZoneExcluded(mapID, zone)) or false
    local excludedFromDeathMarks = isDefaultExcluded or isBanned or isExcludedZone or false

    ld.pendingDeath = {
        killerName = killerName,
        killerLevel = killerLvl,
        isElite = isElite,
        killerType = kType,
        cause = cause,
        zone = zone,
        subzone = subzone,
        coords = (x and y) and { x = x, y = y } or nil,
        mapID = mapID,
        excludedFromDeathMarks = excludedFromDeathMarks,
        isBanned = isBanned,
        isInstanceDeath = isDefaultExcluded,
        t = self:GetLevelTimePlayed() or 0,
        timestamp = time(),
        ghostWalkDuration = 0,
    }
end

function P:OnCorpseReleased()
    local ld = self:GetLevelData()
    if not ld or not ld.pendingDeath then return end
    ld.ghostStartTimestamp = time()
end

function P:OnPlayerUnghost()
    local ld = self:GetLevelData()
    if not ld or not ld.pendingDeath then return end

    local now = time()
    local death = ld.pendingDeath

    local runback = 0
    if ld.ghostStartTimestamp then
        runback = math.max(0, now - ld.ghostStartTimestamp)
    end

    local corpseTime = 0
    if ld.deathStartTimestamp and ld.ghostStartTimestamp then
        corpseTime = math.max(0, ld.ghostStartTimestamp - ld.deathStartTimestamp)
    end

    local totalDown = 0
    if ld.deathStartTimestamp then
        totalDown = math.max(0, now - ld.deathStartTimestamp)
    end

    death.ghostWalkDuration = runback
    death.deathToReleaseDuration = corpseTime
    death.totalDeathDuration = totalDown
    death.wasReleased = (ld.ghostStartTimestamp ~= nil)

    ld.corpseWalkTime = (ld.corpseWalkTime or 0) + totalDown

    if #ld.deaths >= 20 then
        table.remove(ld.deaths, 1)
    end
    table.insert(ld.deaths, death)
    self:RecordZoneDeath(death.zone)

    local killerStr = death.killerName
    if death.killerLevel then
        killerStr = killerStr .. " (Lvl " .. death.killerLevel .. (death.isElite and "+" or "") .. ")"
    end
    self:RecordEvent("Death", killerStr, 0)

    if XToLevel.DeathMarks and XToLevel.DeathMarks.OnDeathRecorded then
        pcall(XToLevel.DeathMarks.OnDeathRecorded, XToLevel.DeathMarks, death)
    end

    ld.pendingDeath = nil
    ld.deathStartTimestamp = nil
    ld.ghostStartTimestamp = nil
end

function P:OnPlayerAlive()
    return self:OnPlayerUnghost()
end

function P:FlushStalePendingDeath()
    local ld = self:GetLevelData()
    if not ld or not ld.pendingDeath then return end
    if type(ld.deaths) ~= "table" then ld.deaths = {} end

    local death = ld.pendingDeath
    death.ghostWalkDuration = 0
    death.deathToReleaseDuration = 0
    death.totalDeathDuration = 0
    death.wasReleased = false
    death.durationUnavailable = true

    if #ld.deaths >= 20 then
        table.remove(ld.deaths, 1)
    end
    table.insert(ld.deaths, death)
    self:RecordZoneDeath(death.zone)

    ld.pendingDeath = nil
    ld.deathStartTimestamp = nil
    ld.ghostStartTimestamp = nil
end

function P:RecordLowestHpSample(pct, attackerName, zone)
    local ld = self:GetLevelData()
    if not ld then return end

    if type(pct) ~= "number" or pct <= 0 or pct >= 100 then return end
    if pct >= (ld.lowestHpPct or 100) then return end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end

    local name = attackerName
    if type(name) ~= "string" or name == "" then
        pcall(function() name = UnitName("target") end)
    end
    if type(name) ~= "string" or name == "" or IsSecretVal(name) then name = "Combat" end
    if XToLevel.Lib and XToLevel.Lib.SanitizeText then
        pcall(function() name = XToLevel.Lib:SanitizeText(name) end)
    end

    local function pickZone()
        local zs = (GetSubZoneText and GetSubZoneText()) or ""
        if not IsSecretVal(zs) and type(zs) == "string" and zs ~= "" then return zs end
        local zt = (GetZoneText and GetZoneText()) or ""
        if not IsSecretVal(zt) and type(zt) == "string" and zt ~= "" then return zt end
        return nil
    end
    if type(zone) ~= "string" or zone == "" or IsSecretVal(zone) then
        zone = pickZone()
    end
    if type(zone) ~= "string" or zone == "" then zone = "Unknown" end
    if XToLevel.Lib and XToLevel.Lib.SanitizeText then
        pcall(function() zone = XToLevel.Lib:SanitizeText(zone) end)
    end

    ld.lowestHpPct = pct
    ld.lowestHpDetails = {
        hpPct = pct,
        attacker = name,
        zone = zone,
        t = self:GetLevelTimePlayed() or 0,
    }
end

function P:CheckCombatHealth()
    local ld = self:GetLevelData()
    if not ld or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return end

    pcall(function()
        local maxRaw = UnitHealthMax and UnitHealthMax("player")
        local curRaw = UnitHealth and UnitHealth("player")
        if not maxRaw or not curRaw then return end
        if IsSecretVal(maxRaw) or IsSecretVal(curRaw) then return end

        local maxHp = tonumber(tostring(maxRaw))
        local curHp = tonumber(tostring(curRaw))
        if maxHp and curHp and maxHp > 0 and curHp > 0 then
            self:RecordLowestHpSample(math.floor((curHp / maxHp) * 100), nil, nil)
        end
    end)
end

function P:OnUnitHealth()
    self:CheckCombatHealth()
end

function P:OnEquipmentChanged(slotID)
    local ld = self:GetLevelData()
    if not ld then return end
    if slotID == 16 or slotID == 17 or slotID == 18 then
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        if link and not IsSecretVal(link) then
            local resLink = (XToLevel.Lib and XToLevel.Lib.ResolveItemLink and XToLevel.Lib:ResolveItemLink(link)) or link
            if type(ld.weaponUpgrades) ~= "table" then ld.weaponUpgrades = {} end
            local isNew = true
            for _, w in ipairs(ld.weaponUpgrades) do
                if w.link == link or (resLink and w.link == resLink) then isNew = false break end
            end
            if isNew then
                if #ld.weaponUpgrades >= 5 then table.remove(ld.weaponUpgrades, 1) end
                table.insert(ld.weaponUpgrades, { link = resLink or link, slot = slotID, t = self:GetLevelTimePlayed() or 0 })
                self:RecordEvent("Equip", resLink or link, 0)
            end
        end
    end
end

function P:RecordEvent(eventType, eventName, xpAmount, targetLevel, playerLevel)
    local curLvl = (UnitLevel and UnitLevel("player")) or self.level or 1
    if IsSecretVal(curLvl) then curLvl = self.level or 1 end
    if self:GetMaxLevel() and curLvl >= self:GetMaxLevel() then
        return
    end

    local tdata = XToLevel.db.char.data.timer
    if type(tdata.activeEvents) ~= "table" then tdata.activeEvents = {} end

    local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(eventName)) or eventName or "Unknown"
    local pLvl = playerLevel or curLvl

    table.insert(tdata.activeEvents, {
        type = eventType,
        name = cleanName,
        xp = xpAmount or 0,
        timestamp = time(),
        t = self:GetLevelTimePlayed() or 0,
        targetLevel = targetLevel,
        playerLevel = pLvl,
    })
end

function P:RecordSpeedrunSplit(totalTime, levelTime, level)
    local Config = XToLevel.Config
    local class = self:GetPBClass()
    local timeToLevel = totalTime - levelTime

    local entry = (Config and Config.GetPersonalBest)
        and Config:GetPersonalBest(class, level) or nil
    local currentPB = entry and entry.cumulativeBest or nil
    local delta = currentPB and (timeToLevel - currentPB) or 0

    local cumSolo = 0
    local cumParty = 0
    local ld = self:GetLevelData()
    if ld then
        cumSolo = cumSolo + (ld.soloTime or 0)
        cumParty = cumParty + (ld.partyTime or 0)
    end
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
        for l = 1, (level or 1) - 1 do
            local prev = XToLevel.db.char.data.levelHistory[l]
            if prev then
                cumSolo = cumSolo + (prev.soloTime or 0)
                cumParty = cumParty + (prev.partyTime or 0)
            end
        end
    end

    if Config and Config.SetPersonalBest then
        Config:SetPersonalBest(class, level, "cumulativeBest", timeToLevel, false, cumSolo, cumParty)
    end

    return delta
end

function P:ArchiveLevelData(level, totalT)
    if not XToLevel.db.char.data.levelHistory then
        XToLevel.db.char.data.levelHistory = {}
    end
    local ld = self:GetLevelData()
    local activeSnapshots = XToLevel.db.char.data.timer.activeSnapshots or {}
    local activeEvents = XToLevel.db.char.data.timer.activeEvents or {}
    local startTime = XToLevel.db.char.data.levelStartTimestamp or (time() - totalT)

    self:RecordSnapshot(true)

    local archivedEvents = {}
    for idx, ev in ipairs(activeEvents) do
        archivedEvents[idx] = {
            type = ev.type,
            name = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(ev.name)) or ev.name,
            xp = ev.xp,
            timestamp = ev.timestamp,
            t = ev.t,
            targetLevel = ev.targetLevel,
            playerLevel = ev.playerLevel or level,
        }
    end

    local totalXP = ld and ((ld.soloXP or 0) + (ld.partyXP or 0)) or (XToLevel.Player.maxXP or 1)
    if totalXP < 1 then totalXP = XToLevel.Player.maxXP or 1000 end
    local pace = math.floor((totalXP / (totalT > 0 and totalT or 1)) * 3600)
    local maxPlausible = math.max(10000, (XToLevel.Player.maxXP or 1000) * 15)
    pace = math.min(pace, maxPlausible)

    if #activeSnapshots == 0 then
        table.insert(activeSnapshots, { t = 0, xph = pace, realTime = startTime })
        table.insert(activeSnapshots, { t = totalT, xph = pace, realTime = time() })
    elseif #activeSnapshots == 1 then
        if (activeSnapshots[1].t or 0) > 0 then
            table.insert(activeSnapshots, 1, { t = 0, xph = activeSnapshots[1].xph, realTime = startTime })
        end
        table.insert(activeSnapshots, { t = totalT, xph = activeSnapshots[#activeSnapshots].xph, realTime = time() })
    else
        if (activeSnapshots[1].t or 0) > 0 then
            table.insert(activeSnapshots, 1, { t = 0, xph = activeSnapshots[1].xph, realTime = startTime })
        end
        if (activeSnapshots[#activeSnapshots].t or 0) < totalT then
            table.insert(activeSnapshots, { t = totalT, xph = activeSnapshots[#activeSnapshots].xph, realTime = time() })
        end
    end

    local maxY = 0
    local minX = activeSnapshots[1] and (activeSnapshots[1].t or 0) or 0
    local maxX = activeSnapshots[#activeSnapshots] and (activeSnapshots[#activeSnapshots].t or minX) or minX
    for _, pt in ipairs(activeSnapshots) do
        if (pt.xph or 0) > maxY then maxY = pt.xph end
        if (pt.t or 0) < minX then minX = pt.t end
        if (pt.t or 0) > maxX then maxX = pt.t end
    end
    if maxY < 1000 then maxY = 1000 end
    local spanX = maxX - minX
    if spanX < 1 then spanX = 1 end

    local compressed = (XToLevel.Visualizer and XToLevel.Visualizer.CompressSnapshots)
        and XToLevel.Visualizer:CompressSnapshots(activeSnapshots, 0.04, spanX, maxY)
        or activeSnapshots

    self:UpdateZoneTracking()

    local primaryZone = "Unknown"
    local maxZoneTime = 0
    if ld and ld.zones then
        for zName, zData in pairs(ld.zones) do
            local zTime = (type(zData) == "table") and (zData.time or 0) or 0
            local zOrder = (type(zData) == "table") and (zData.order or 0) or 0
            local bestOrder = 0
            local curEntry = ld.zones[primaryZone]
            if type(curEntry) == "table" then bestOrder = curEntry.order or 0 end
            if zTime > maxZoneTime
                or (zTime == maxZoneTime and zName ~= primaryZone
                    and (zOrder < bestOrder or (zOrder == bestOrder and tostring(zName) < tostring(primaryZone)))) then
                maxZoneTime = zTime
                primaryZone = zName
            end
        end
    end

    
    local Config = XToLevel.Config
    local function getPB(class, lvl)
        if not (Config and Config.GetPersonalBest) then return nil end
        return Config:GetPersonalBest(class, lvl)
    end
    local function setPB(class, lvl, field, value, estimated, soloTime, partyTime)
        if not (Config and Config.SetPersonalBest) then return false end
        return Config:SetPersonalBest(class, lvl, field, value, estimated, soloTime, partyTime)
    end

    local pbClass = self:GetPBClass()
    local pbEntry = getPB(pbClass, level)
    local prevPB = pbEntry and pbEntry.levelBest or nil
    local splitDelta = 0
    local isGoldSplit = false
    if prevPB and prevPB > 0 then
        splitDelta = totalT - prevPB
        if totalT < prevPB then
            isGoldSplit = true
            setPB(pbClass, level, "levelBest", totalT, false, ld and ld.soloTime, ld and ld.partyTime)
        end
    else
        isGoldSplit = true
        setPB(pbClass, level, "levelBest", totalT, false, ld and ld.soloTime, ld and ld.partyTime)
    end

    local cumulativeTime = totalT
    if XToLevel.db.char.data.levelHistory then
        for l = 1, level - 1 do
            local prev = XToLevel.db.char.data.levelHistory[l]
            if prev and prev.activeTime then
                cumulativeTime = cumulativeTime + prev.activeTime
            end
        end
    end

    local currentGold = (GetMoney and GetMoney()) or 0
    local netGold = currentGold - ((ld and ld.goldAtStart) or currentGold)

    if ld then
        local compressedPayload = nil
        if XToLevel.compressdata and XToLevel.Lib and XToLevel.Lib.CompressLevelPayload then
            compressedPayload = XToLevel.Lib:CompressLevelPayload(archivedEvents, compressed)
        end
        local isCompressed = (compressedPayload ~= nil)

        XToLevel.db.char.data.levelHistory[level] = {
            source = "XToLevelF",
            startTime = startTime,
            endTime = time(),
            activeTime = totalT or ((ld.soloTime or 0) + (ld.partyTime or 0)),
            soloTime = ld.soloTime or 0,
            partyTime = ld.partyTime or 0,
            soloXP = ld.soloXP or (ld.groupXP and ld.groupXP[1]) or 0,
            partyXP = ld.partyXP or 0,
            groupTime = {
                [1] = (ld.groupTime and ld.groupTime[1]) or ld.soloTime or 0,
                [2] = (ld.groupTime and ld.groupTime[2]) or 0,
                [3] = (ld.groupTime and ld.groupTime[3]) or 0,
                [4] = (ld.groupTime and ld.groupTime[4]) or 0,
                [5] = (ld.groupTime and ld.groupTime[5]) or 0,
            },
            groupXP = {
                [1] = (ld.groupXP and ld.groupXP[1]) or ld.soloXP or 0,
                [2] = (ld.groupXP and ld.groupXP[2]) or 0,
                [3] = (ld.groupXP and ld.groupXP[3]) or 0,
                [4] = (ld.groupXP and ld.groupXP[4]) or 0,
                [5] = (ld.groupXP and ld.groupXP[5]) or 0,
            },

            totalXP = XToLevel.Player.maxXP or 1,
            killsXP = ld.killsXP or 0,
            questsXP = ld.questsXP or 0,
            dungeonsXP = ld.dungeonsXP or 0,
            tradeskillXP = ld.tradeskillXP or 0,
            explorationXP = ld.explorationXP or 0,
            restedXPConsumed = ld.restedXPConsumed or 0,
            wasInPartyMax = ld.maxPartySize or 0,

            splitDelta = splitDelta,
            isGoldSplit = isGoldSplit,
            bestSplit = (prevPB and prevPB < totalT) and prevPB or totalT,
            cumulativeTime = cumulativeTime,
            estimated = true,

            primaryZone = primaryZone,
            zones = ld.zones or {},
            zoneOrder = ld.zoneOrder or 0,

            deaths = ld.deaths or {},
            corpseWalkTime = ld.corpseWalkTime or 0,
            lowestHpPct = ld.lowestHpPct,
            lowestHpDetails = ld.lowestHpDetails,
            combatTime = ld.combatTime or 0,
            movementTime = ld.movementTime or 0,
            oocMovementTime = ld.oocMovementTime or 0,
            idleTime = ld.idleTime or 0,
            unknownTime = ld.unknownTime or 0,
            eatingTime = ld.eatingTime or 0,
            drinkingTime = ld.drinkingTime or 0,

            goldAtDing = currentGold,
            netGoldEarned = netGold,
            weaponUpgrades = ld.weaponUpgrades or {},
            maxBurstXP = ld.maxBurstXP or 0,
            totalQuests = ld.totalQuests or 0,

            isCompressed = isCompressed,
            dataCompressed = compressedPayload,
            snapshots = (not isCompressed) and compressed or nil,
            events = (not isCompressed) and archivedEvents or nil,
            timestamp = time(),
        }
    end

    XToLevel.db.char.data.timer.activeSnapshots = {}
    XToLevel.db.char.data.timer.activeEvents = {}
    self:ResetLevelData()
end

local function ExtractLevelDurationSeconds(rec)
    if type(rec) ~= "table" then return nil end
    local dur = tonumber(rec.duration) or tonumber(rec.levelTime) or tonumber(rec.activeTime) or tonumber(rec.totalTime) or tonumber(rec.time)
    if not dur or dur <= 0 then
        local solo = tonumber(rec.soloTime) or 0
        local party = tonumber(rec.partyTime) or 0
        dur = solo + party
    end
    if type(dur) == "number" and dur == dur and dur > 0 and dur < math.huge then
        return dur
    end
    return nil
end

function P:GetFastestLevelBenchmark(level)
    local lvl = tonumber(level)
    if not lvl or lvl < 1 then return nil end

    local activeCharKey = (XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)
        or (XToLevel.Visualizer and XToLevel.Visualizer.GetCurrentCharacterKey and XToLevel.Visualizer:GetCurrentCharacterKey())
    local activeName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player"))
        or (UnitName and UnitName("player"))
    local normFn = XToLevel.Config and XToLevel.Config.NormalizeCharName
    local activeNorm = (normFn and activeName and normFn(XToLevel.Config, activeName))
        or (type(activeName) == "string" and activeName ~= "" and activeName:lower() or nil)

    local bestTime, bestName, bestSource = nil, nil, nil
    local function consider(dur, rawName, sourceKind)
        if not dur then return end
        local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(rawName)) or rawName
        if type(cleanName) ~= "string" or cleanName == "" then cleanName = "Benchmark" end
        if not bestTime or dur < bestTime or (dur == bestTime and cleanName < bestName) then
            bestTime = dur
            bestName = cleanName
            bestSource = sourceKind
        end
    end

    
    local visitedKeys = {}
    local svSources = {
        _G and _G["XToLevelFDB"] and _G["XToLevelFDB"].char,
        XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char,
    }
    for _, svChar in ipairs(svSources) do
        if type(svChar) == "table" then
            for cKey, entry in pairs(svChar) do
                if not visitedKeys[cKey] and cKey ~= activeCharKey and type(entry) == "table" and type(entry.data) == "table" then
                    visitedKeys[cKey] = true
                    local infoName = entry.info and entry.info.name
                    local splitName = (XToLevel.Config and XToLevel.Config.SplitLegacyCharKey and XToLevel.Config:SplitLegacyCharKey(cKey)) or cKey
                    local candidateName = (type(infoName) == "string" and infoName ~= "" and infoName) or splitName
                    local candidateNorm = (normFn and candidateName and normFn(XToLevel.Config, candidateName))
                        or (type(candidateName) == "string" and candidateName:lower() or nil)
                    if not (activeNorm and candidateNorm and candidateNorm == activeNorm) then
                        local lh = entry.data.levelHistory
                        local rec = type(lh) == "table" and (lh[lvl] or lh[tostring(lvl)]) or nil
                        consider(ExtractLevelDurationSeconds(rec), candidateName, "alt")
                    end
                end
            end
        end
    end

    
    local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
    if type(runs) == "table" then
        for rId, run in pairs(runs) do
            if type(run) == "table" and type(run.levelHistory) == "table" then
                local rec = run.levelHistory[lvl] or run.levelHistory[tostring(lvl)]
                consider(ExtractLevelDurationSeconds(rec), run.name or tostring(rId), "import")
            end
        end
    end

    return bestTime, bestName, bestSource
end
