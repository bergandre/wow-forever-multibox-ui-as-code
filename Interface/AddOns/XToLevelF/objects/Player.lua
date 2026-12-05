local addonName, ns = ...
ns = ns or (XToLevel and XToLevel._ns) or {}
local Compat = ns.Compat or (XToLevel and XToLevel.Compat)

local function IsSecretVal(val)
    if Compat and Compat.IsSecret then return Compat.IsSecret(val) end
    if XToLevel and XToLevel.Lib and XToLevel.Lib.IsSecret then return XToLevel.Lib:IsSecret(val) end
    return issecretvalue and issecretvalue(val) or false
end

local function IsValidPositiveNumber(val)
    if Compat and Compat.IsValidPositiveNumber then return Compat.IsValidPositiveNumber(val) end
    if not val or type(val) ~= "number" or IsSecretVal(val) then return false end
    if val ~= val or val == math.huge or val == -math.huge then return false end
    return val > 0
end

XToLevel.Player = {
    
    isActive = false,
    level = nil,
    maxLevel = 60,
    class = nil,
    currentXP = nil,
    restedXP = 0,
    wasRested = nil,
    maxXP = nil,

    
    killAverage = nil,
    killRange = { low = nil, high = nil, average = nil },
    questAverage = nil,
    questRange = { low = nil, high = nil, average = nil },
    bgAverage = nil,
    bgObjAverage = nil,
    dungeonAverage = nil,
    killListLength = 100, 
    questListLength = 100,
    bgListLength = 300,
    dungeonListLength = 100,
    hasEnteredBG = true,

    
    timePlayedTotal = nil,
    timePlayedLevel = nil,
    timePlayedUpdated = nil,
    timePlayedServerTime = nil,
    timePlayedLevelServerTime = nil,
    timePlayedDisplayedTotal = nil,
    timePlayedDisplayedLevel = nil,

    
    dungeonList = {},
    latestDungeonData = { totalXP = nil, killCount = nil, xpPerKill = nil, otherXP = nil },
    bgList = {},
    latestBgData = { totalXP = nil, objCount = nil, killCount = nil, xpPerObj = nil, xpPerKill = nil, otherXP = nil },

    
    lastSync = time(),
    lastXpPerHourUpdate = time() - 60,
    xpPerSec = nil,
    xpPerSecTimeout = 2,
    timerHandler = nil,
    lastDebugTime = 0,

    
    sessionXP = {
        kills = 0,
        quests = 0,
        tradeskill = 0,
        total = 0,
    },

    mobLastKillTime = nil,
    mobRecentIntervals = nil,

    
    completedQuestXP = 0,
    completedQuests = {},
    isReadyToDing = false,

    
    percentage = nil,
    lastKnownXP = nil,
}

local P = XToLevel.Player

function P:Initialize()
    self:SyncData()

    if self.level == self.maxLevel then
        self.isActive = false
    else
        self.isActive = true
    end

    self.killAverage = nil
    self.bgObjAverage = nil
    self.questAverage = nil
    self.maxLevel = self:GetMaxLevel()

    if XToLevel.db.profile.timer.enabled then
        if self.timerHandler then
            XToLevel.timer:CancelTimer(self.timerHandler)
            self.timerHandler = nil
        end
        self.timerHandler = XToLevel.timer:ScheduleRepeatingTimer(XToLevel.Player.TriggerTimerUpdate, self.xpPerSecTimeout)
    end

    if self.InitializeActivityTracking then
        self:InitializeActivityTracking()
    end

    
    local tdata = XToLevel.db.char.data.timer
    if tdata.start and tdata.start < 1000000000 then
        tdata.start = time()
        tdata.lastUnpausedTime = time()
        tdata.lastUpdated = time()
        tdata.timePlayed_accumulated = 0
        tdata.total = 0
        if XToLevel.db.profile.general.showDebug and DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[XToLevelF Debug] Corrupted GetTime() stamps detected & repaired.|r")
        end
    end

    
    if type(XToLevel.db.char.data.levelData) ~= "table" then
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
            maxPartySize = 0,
            lastPartyStateChange = time(),
            wasInParty = (IsInGroup and IsInGroup()) or false,
            lastGroupSize = 1,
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
            lastZone = self.GetCurrentZoneName and self:GetCurrentZoneName() or "Unknown",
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
    else
        local ld = XToLevel.db.char.data.levelData
        if type(ld.groupTime) ~= "table" then
            ld.groupTime = { [1] = ld.soloTime or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
        end
        if type(ld.groupXP) ~= "table" then
            ld.groupXP = { [1] = ld.soloXP or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
        end
        if type(ld.zones) ~= "table" then ld.zones = {} end
        if type(ld.zoneOrder) ~= "number" then ld.zoneOrder = 0 end
        if type(ld.deaths) ~= "table" then ld.deaths = {} end
        if type(ld.burstWindow) ~= "table" then ld.burstWindow = {} end
        if type(ld.weaponUpgrades) ~= "table" then ld.weaponUpgrades = {} end
        if type(ld.lowestHpPct) ~= "number" then ld.lowestHpPct = 100 end
        if type(ld.goldAtStart) ~= "number" then ld.goldAtStart = (GetMoney and GetMoney()) or 0 end
        if type(ld.combatTime) ~= "number" then ld.combatTime = 0 end
        if type(ld.movementTime) ~= "number" then ld.movementTime = 0 end
        if type(ld.oocMovementTime) ~= "number" then ld.oocMovementTime = 0 end
        if type(ld.idleTime) ~= "number" then ld.idleTime = 0 end
        if type(ld.unknownTime) ~= "number" then ld.unknownTime = 0 end
        if type(ld.eatingTime) ~= "number" then ld.eatingTime = 0 end
        if type(ld.drinkingTime) ~= "number" then ld.drinkingTime = 0 end
    end
    XToLevel.db.char.data.levelData.lastPartyStateChange = time()

    self:UpdateCompletedQuestXP()
end

function P:GetLevelData()
    return XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
end

function P:GetMaxLevel()
    if GetMaxPlayerLevel then
        return GetMaxPlayerLevel()
    end
    local exp = GetAccountExpansionLevel and GetAccountExpansionLevel() or 0
    if exp == 0 then
        return 60
    else
        return (60 + (10 * exp))
    end
end

function P:IsMaxLevel()
    local cur = (UnitLevel and UnitLevel("player")) or self.level or 1
    if IsSecretVal(cur) then cur = self.level or 1 end
    local maxL = (self.GetMaxLevel and self:GetMaxLevel()) or 60
    return (maxL and cur >= maxL) or false
end

function P:GetClass()
    if self.class == nil and UnitClass then
        local _, englishClass = UnitClass("player")
        if not IsSecretVal(englishClass) then
            self.class = englishClass
        end
    end
    return self.class
end

function P:GetPBClass()
    local cached = self.pbClass
    if cached ~= nil then return cached end
    local ok, locClass, engClass = pcall(UnitClass, "player")
    local class = (ok and not IsSecretVal(engClass) and type(engClass) == "string" and engClass ~= "" and engClass)
        or (self.class and type(self.class) == "string" and self.class ~= "" and self.class)
        or (ok and not IsSecretVal(locClass) and type(locClass) == "string" and locClass ~= "" and locClass)
    if type(class) == "string" and class ~= "" then
        self.pbClass = class:upper()
    else
        self.pbClass = "UNKNOWN"
    end
    return self.pbClass
end

function P:SyncData()
    local lvl = UnitLevel and UnitLevel("player")
    if not IsSecretVal(lvl) and type(lvl) == "number" then
        self.level = lvl
    end
    local cxp = UnitXP and UnitXP("player")
    if not IsSecretVal(cxp) and type(cxp) == "number" then
        self.currentXP = cxp
    elseif self.currentXP == nil then
        self.currentXP = 0
    end
    local mxp = UnitXPMax and UnitXPMax("player")
    if not IsSecretVal(mxp) and type(mxp) == "number" and mxp > 0 then
        self.maxXP = mxp
    elseif self.maxXP == nil or self.maxXP <= 0 then
        self.maxXP = 1
    end

    local rested = (GetXPExhaustion and GetXPExhaustion()) or 0
    if IsSecretVal(rested) or type(rested) ~= "number" then
        self.restedXP = 0
    else
        self.restedXP = rested / 2
    end

    if self.wasRested == nil then
        self.wasRested = (self.restedXP ~= nil and not IsSecretVal(self.restedXP) and self.restedXP > 0)
    end

    local debug = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.showDebug
    if debug and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] SyncData -> Lvl: " .. tostring(self.level) .. " XP: " .. tostring(self.currentXP) .. "/" .. tostring(self.maxXP) .. "|r")
    end

    self.lastSync = time()
end

function P:GetAverageKillXP()
    local debug = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.showDebug

    if self.killAverage == nil then
        local kList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.killList
        if kList and (#kList > 0) then
            local total = 0
            local maxUsed = #kList
            local playerKillListLength = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.playerKillListLength) or 10
            if type(playerKillListLength) ~= "number" or playerKillListLength <= 0 then
                playerKillListLength = 10
            end
            if maxUsed > playerKillListLength then
                maxUsed = playerKillListLength
            end
            for index, value in ipairs(kList) do
                if index > maxUsed then break end
                total = total + value.xp
            end
            if total > 0 and maxUsed > 0 then
                self.killAverage = (total / maxUsed)
            else
                self.killAverage = XToLevel.Lib:MobXP()
            end
        else
            self.killAverage = XToLevel.Lib:MobXP()
        end
    end

    if debug and DEFAULT_CHAT_FRAME then
        local kCount = (XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.killList and #XToLevel.db.char.data.killList) or 0
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] GetAvgKillXP returned: " .. tostring(self.killAverage) .. " (List Size: " .. tostring(kCount) .. ")|r")
    end

    local mult = XToLevel.Lib:GetXpRateModifier()
    return (self.killAverage or 0) * mult
end

function P:GetAverageKillsRemaining()
    local avgXP = self:GetAverageKillXP()
    if avgXP > 0 then
        return self:GetKillsRequired(avgXP)
    else
        return -1
    end
end

function P:GetKillsRequired(xp)
    if xp and xp > 0 then
        local xpRemaining = (self.maxXP or 1) - (self.currentXP or 0)
        if xpRemaining < 0 then xpRemaining = 0 end

        local xpRested = self:IsRested()
        if xpRested then
            if (xpRemaining / 2) > xpRested then
                xpRemaining = xpRemaining - xpRested
            else
                xpRemaining = xpRemaining / 2
            end
        end

        return ceil(xpRemaining / xp)
    else
        return -1
    end
end

function P:GetQuestsRequired(xp)
    local xpRemaining = (self.maxXP or 1) - (self.currentXP or 0)
    if xp and xp > 0 then
        return ceil(xpRemaining / xp)
    else
        return -1
    end
end

function P:GetProgressAsPercentage(fractions)
    if type(fractions) ~= "number" or fractions <= 0 then
        fractions = 1
    end
    if self.percentage == nil or self.lastKnownXP == nil or self.lastKnownXP ~= self.currentXP then
        self.lastKnownXP = self.currentXP
        self.percentage = (self.currentXP or 0) / (self.maxXP or 1) * 100
    end
    return XToLevel.Lib:round(self.percentage, fractions)
end

function P:GetProgressAsBars(fractions)
    if type(fractions) ~= "number" or fractions <= 0 then
        fractions = 0
    end
    return ceil((100 - ((self.currentXP or 0) / (self.maxXP or 1) * 100)) / 5, fractions)
end

function P:GetXpRemaining()
    return (self.maxXP or 0) - (self.currentXP or 0)
end

function P:GetRestedPercentage(fractions)
    if type(fractions) ~= "number" or fractions <= 0 then
        fractions = 0
    end
    return XToLevel.Lib:round(((self.restedXP or 0) * 2) / (self.maxXP or 1) * 100, fractions, true)
end

function P:GetAverageQuestXP()
    if self.questAverage == nil then
        local qList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.questList
        if qList and (#qList > 0) then
            local total = 0
            local maxUsed = #qList
            local limit = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.playerQuestListLength) or 10
            if maxUsed > limit then
                maxUsed = limit
            end
            for index, value in ipairs(qList) do
                if index > maxUsed then break end
                total = total + value
            end
            self.questAverage = (total / maxUsed)
        else
            self.questAverage = XToLevel.Lib:MobXP() * math.floor((((self.level or 1) + 9) / ((self.maxLevel or 60) + 9)) * 20)
        end
    end
    local mult = XToLevel.Lib:GetXpRateModifier()
    return (self.questAverage or 0) * mult
end

function P:GetQuestXpRange()
    local qList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.questList
    if qList and (#qList > 0) then
        self.questRange.high = 0
        self.questRange.low = 0
        self.questRange.average = 0
        local total = 0
        local maxUsed = #qList
        local limit = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.playerQuestListLength) or 10
        if maxUsed > limit then
            maxUsed = limit
        end
        for index, value in ipairs(qList) do
            if index > maxUsed then break end
            if value < self.questRange.low or self.questRange.low == 0 then
                self.questRange.low = value
            end
            if value > self.questRange.high then
                self.questRange.high = value
            end
            total = total + value
        end
        self.questAverage = (total / maxUsed)
        self.questRange.average = self.questAverage
    else
        self.questAverage = XToLevel.Lib:MobXP() * math.floor((((self.level or 1) + 9) / ((self.maxLevel or 60) + 9)) * 20)
        self.questRange.high = self.questAverage
        self.questRange.low = self.questAverage
        self.questRange.average = self.questAverage
    end

    local mult = XToLevel.Lib:GetXpRateModifier()
    self.questRange.average = self.questRange.average * mult
    self.questRange.high = self.questRange.high * mult
    self.questRange.low = self.questRange.low * mult
    return self.questRange
end

function P:GetKillXpRange()
    local kList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.killList
    if kList and (#kList > 0) then
        self.killRange.high = 0
        self.killRange.low = 0
        self.killRange.average = 0
        local total = 0
        local maxUsed = #kList
        local limit = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.playerKillListLength) or 10
        if maxUsed > limit then
            maxUsed = limit
        end
        for index, value in ipairs(kList) do
            if index > maxUsed then break end
            if value.xp < self.killRange.low or self.killRange.low == 0 then
                self.killRange.low = value.xp
            end
            if value.xp > self.killRange.high then
                self.killRange.high = value.xp
            end
            total = total + value.xp
        end
        self.killAverage = (total / maxUsed)
        self.killRange.average = self.killAverage
    else
        self.killAverage = XToLevel.Lib:MobXP()
        self.killRange.high = self.killAverage
        self.killRange.low = self.killAverage
        self.killRange.average = self.killAverage
    end

    local mult = XToLevel.Lib:GetXpRateModifier()
    self.killRange.average = self.killRange.average * mult
    self.killRange.high = self.killRange.high * mult
    self.killRange.low = self.killRange.low * mult
    return self.killRange
end

function P:GetLastKillXP()
    local kList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.killList
    if kList and #kList > 0 then
        local entry = kList[1]
        local xp = (type(entry) == "table" and entry.xp) or (type(entry) == "number" and entry) or 0
        local mult = XToLevel.Lib:GetXpRateModifier()
        return XToLevel.Lib:round(xp * mult, 0)
    end
    return 0
end

function P:GetLastQuestXP()
    local qList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.questList
    if qList and #qList > 0 then
        local entry = qList[1]
        local xp = (type(entry) == "number" and entry) or (type(entry) == "table" and entry.xp) or 0
        local mult = XToLevel.Lib:GetXpRateModifier()
        return XToLevel.Lib:round(xp * mult, 0)
    end
    return 0
end

function P:GetAverageQuestsRemaining()
    local avgXP = self:GetAverageQuestXP()
    if avgXP > 0 then
        return self:GetQuestsRequired(avgXP)
    else
        return -1
    end
end

function P:GetUnrestedXP(totalXP)
    if totalXP == nil then
        totalXP = (self.maxXP or 0) - (self.currentXP or 0)
    end
    local killXP = totalXP
    if (self.restedXP or 0) > 0 then
        if self.restedXP > totalXP / 2 then
            killXP = totalXP / 2
        else
            killXP = totalXP - self.restedXP
        end
    end
    return killXP
end

function P:IsRested()
    if IsValidPositiveNumber(self.restedXP) then
        return self.restedXP
    else
        return false
    end
end

function P:GetRestedDepletionForecast()
    if IsSecretVal(self.level) then return nil end
    if self.level and self.GetMaxLevel and self.level >= self:GetMaxLevel() then
        return nil
    end

    local restedXP = self:IsRested()
    if not IsValidPositiveNumber(restedXP) then
        return nil
    end

    local avgKillXP = self:GetAverageKillXP()
    if not IsValidPositiveNumber(avgKillXP) then
        avgKillXP = (self.GetLastKillXP and self:GetLastKillXP()) or 0
    end
    if not IsValidPositiveNumber(avgKillXP) and XToLevel.Lib and XToLevel.Lib.MobXP then
        avgKillXP = XToLevel.Lib:MobXP(self.level or 1, self.level or 1) or 0
    end
    if not IsValidPositiveNumber(avgKillXP) then
        avgKillXP = 0
    end

    local killsRemaining = nil
    if avgKillXP > 0 then
        killsRemaining = math.ceil(restedXP / avgKillXP)
        if not IsValidPositiveNumber(killsRemaining) then
            killsRemaining = nil
        end
    end

    local secondsRemaining = nil
    local burnRatePerHour = nil
    local effectiveMode = (self.GetEffectiveTimerMode and self:GetEffectiveTimerMode()) or 1

    if effectiveMode == 3 then
        local cadence = nil
        if self.GetSpotCadence or self.GetCampCadence then
            local spotMedian = (self.GetSpotCadence and self:GetSpotCadence(XToLevel.AUTO_WINDOW_SECONDS or 600))
                or self:GetCampCadence(XToLevel.AUTO_WINDOW_SECONDS or 600)
            if IsValidPositiveNumber(spotMedian) and spotMedian >= 5 and spotMedian <= 180 then
                cadence = spotMedian
            end
        end

        if cadence and cadence > 0 and killsRemaining then
            secondsRemaining = math.floor(killsRemaining * cadence)
            burnRatePerHour = math.floor((avgKillXP / cadence) * 3600)
        end
    end

    if not secondsRemaining or secondsRemaining <= 0 then
        local _, killXpPH = self:GetSessionXPPerHour()
        if IsValidPositiveNumber(killXpPH) then
            burnRatePerHour = math.floor(killXpPH / 2)
            if IsValidPositiveNumber(burnRatePerHour) then
                secondsRemaining = math.floor((restedXP / burnRatePerHour) * 3600)
            end
        end
    end

    if not IsValidPositiveNumber(secondsRemaining) then secondsRemaining = nil end
    if not IsValidPositiveNumber(burnRatePerHour) then burnRatePerHour = nil end
    if not IsValidPositiveNumber(killsRemaining) then killsRemaining = nil end

    return {
        restedXP = restedXP,
        killsRemaining = killsRemaining,
        secondsRemaining = secondsRemaining,
        burnRatePerHour = burnRatePerHour,
    }
end

function P:CheckRestedExhaustionTransition()
    if IsSecretVal(self.restedXP) or IsSecretVal(self.level) then
        return
    end

    if self.restedXP and type(self.restedXP) == "number" and self.restedXP > 0 and self.restedXP ~= math.huge then
        self.wasRested = true
        return
    end

    if self.wasRested and (not self.restedXP or type(self.restedXP) ~= "number" or self.restedXP <= 0) then
        self.wasRested = false
        local maxLevel = (self.GetMaxLevel and self:GetMaxLevel()) or self.maxLevel or 60
        if self.level and type(self.level) == "number" and self.level < maxLevel then
            if XToLevel.Messages and XToLevel.Messages.TriggerRestedExhausted then
                XToLevel.Messages:TriggerRestedExhausted()
            end
        end
    end
end

function P:AddKill(xpGained, mobName)
    self.currentXP = (self.currentXP or 0) + xpGained
    self:RecordLevelXP(xpGained, "kill")

    self.sessionXP.kills = self.sessionXP.kills + xpGained
    self.sessionXP.total = self.sessionXP.total + xpGained

    local killXP = self:GetUnrestedXP(xpGained)
    local restedConsumed = xpGained - killXP
    if restedConsumed > 0 then
        local ld = self:GetLevelData()
        if ld then
            ld.restedXPConsumed = (ld.restedXPConsumed or 0) + restedConsumed
        end
    end

    self.killAverage = nil
    table.insert(XToLevel.db.char.data.killList, 1, { mob = mobName, xp = killXP, time = time() })
    if #XToLevel.db.char.data.killList > self.killListLength then
        table.remove(XToLevel.db.char.data.killList)
    end

    if not self.lastSnapshotTime or (self:GetLevelTimePlayed() - self.lastSnapshotTime >= 30) then
        self:RecordSnapshot(false)
    end

    return killXP
end

function P:AddQuest(xpGained)
    self.questAverage = nil
    self.currentXP = (self.currentXP or 0) + xpGained
    self:RecordLevelXP(xpGained, "quest")

    self.sessionXP.quests = self.sessionXP.quests + xpGained
    self.sessionXP.total = self.sessionXP.total + xpGained

    table.insert(XToLevel.db.char.data.questList, 1, xpGained)
    if #XToLevel.db.char.data.questList > self.questListLength then
        table.remove(XToLevel.db.char.data.questList)
    end

    self:RecordSnapshot(true)
end

function P:AddTradeskillXP(xpGained)
    self.currentXP = (self.currentXP or 0) + xpGained
    self:RecordLevelXP(xpGained, "tradeskill")

    if self.sessionXP then
        self.sessionXP.tradeskill = (self.sessionXP.tradeskill or 0) + xpGained
    end

    self:RecordSnapshot(true)
    return self:GetUnrestedXP(xpGained)
end

function P:ClearKills(initialValue)
    XToLevel.db.char.data.killList = {}
    self.killAverage = nil
    if initialValue ~= nil and tonumber(initialValue) > 0 then
        table.insert(XToLevel.db.char.data.killList, { mob = "Initial", xp = tonumber(initialValue) })
    end
end

function P:ClearQuests(initialValue)
    XToLevel.db.char.data.questList = {}
    self.questAverage = nil
    if initialValue ~= nil and tonumber(initialValue) > 0 then
        table.insert(XToLevel.db.char.data.questList, tonumber(initialValue))
    end
end

function P:SetKillAverageLength(newValue)
    XToLevel.db.profile.averageDisplay.playerKillListLength = newValue
    self.killAverage = nil
    XToLevel.Average:Update()
    XToLevel.LDB:Update()
end

function P:SetQuestAverageLength(newValue)
    XToLevel.db.profile.averageDisplay.playerQuestListLength = newValue
    self.questAverage = nil
    XToLevel.Average:Update()
    XToLevel.LDB:Update()
end

function P:GetCompletedQuestXP(forceScan)
    if not forceScan and self.completedQuestXP ~= nil then
        return self.completedQuestXP, (self.completedQuests or {})
    end
    return self:UpdateCompletedQuestXP()
end

function P:UpdateCompletedQuestXP()
    local totalXP = 0
    local quests = {}

    local function isQuestReady(info, questID)
        if C_QuestLog and questID then
            if C_QuestLog.ReadyForTurnIn then
                local ok, ready = pcall(C_QuestLog.ReadyForTurnIn, questID)
                if ok and ready and not IsSecretVal(ready) then return true end
            end
            if C_QuestLog.IsComplete then
                local ok, complete = pcall(C_QuestLog.IsComplete, questID)
                if ok and complete and not IsSecretVal(complete) then return true end
            end
        end
        if info and (info.isComplete == 1 or info.isComplete == true) then
            return true
        end
        return false
    end

    local function getRewardXP(questID, index)
        if questID then
            if C_QuestLog and C_QuestLog.GetRewardXP then
                local ok, rxp = pcall(C_QuestLog.GetRewardXP, questID)
                if ok and type(rxp) == "number" and not IsSecretVal(rxp) and rxp > 0 then
                    return rxp
                end
            end
            if C_QuestLog and C_QuestLog.GetQuestLogRewardXP then
                local ok, rxp = pcall(C_QuestLog.GetQuestLogRewardXP, questID)
                if ok and type(rxp) == "number" and not IsSecretVal(rxp) and rxp > 0 then
                    return rxp
                end
            end
            if GetQuestLogRewardXP then
                local ok, rxp = pcall(GetQuestLogRewardXP, questID)
                if ok and type(rxp) == "number" and not IsSecretVal(rxp) and rxp > 0 then
                    return rxp
                end
            end
        end
        if index and GetQuestLogRewardXP then
            local ok, rxp = pcall(GetQuestLogRewardXP, index)
            if ok and type(rxp) == "number" and not IsSecretVal(rxp) and rxp > 0 then
                return rxp
            end
        end
        return 0
    end

    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        local okNum, num = pcall(C_QuestLog.GetNumQuestLogEntries)
        if okNum and type(num) == "number" and not IsSecretVal(num) then
            local currentHeader = nil
            for i = 1, num do
                local okInfo, info = pcall(C_QuestLog.GetInfo, i)
                if okInfo and info then
                    if info.isHeader then
                        currentHeader = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(info.title)) or info.title
                    elseif not info.isHidden and info.questID then
                        local qID = info.questID
                        if isQuestReady(info, qID) then
                            local qXP = getRewardXP(qID, i)
                            if qXP > 0 then
                                totalXP = totalXP + qXP
                                local title = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(info.title)) or info.title or ("#" .. tostring(qID))
                                local qMapID = nil
                                if C_QuestLog.GetQuestUiMapID then
                                    local okMap, mID = pcall(C_QuestLog.GetQuestUiMapID, qID)
                                    if okMap and type(mID) == "number" and mID > 0 then
                                        qMapID = mID
                                    end
                                end
                                table.insert(quests, { questID = qID, name = title, xp = qXP, zone = currentHeader, mapID = qMapID })
                            end
                        end
                    end
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local okNum, num = pcall(GetNumQuestLogEntries)
        if okNum and type(num) == "number" and not IsSecretVal(num) then
            local currentHeader = nil
            for i = 1, num do
                local okTitle, title, _, _, isHeader, _, complete, _, questID = pcall(GetQuestLogTitle, i)
                if okTitle and title and title ~= "" then
                    if isHeader then
                        currentHeader = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title
                    else
                        local qInfo = { isComplete = complete == 1 or complete == true }
                        if isQuestReady(qInfo, questID) then
                            local qXP = getRewardXP(questID, i)
                            if qXP > 0 then
                                totalXP = totalXP + qXP
                                local cleanTitle = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title
                                table.insert(quests, { questID = questID or i, name = cleanTitle, xp = qXP, zone = currentHeader })
                            end
                        end
                    end
                end
            end
        end
    end

    self.completedQuestXP = totalXP
    self.completedQuests = quests
    return totalXP, quests
end

function P:IsQuestInCurrentZone(quest)
    if not quest then return false end
    local curZone = (self.GetCurrentZoneName and self:GetCurrentZoneName()) or ""
    if IsSecretVal(curZone) or IsSecretVal(quest.zone) then
        return false
    end
    local curMapID = (self.GetCurrentMapID and self:GetCurrentMapID()) or nil
    local lowerCurZone = (type(curZone) == "string" and curZone ~= "" and curZone ~= "Unknown") and string.lower(curZone) or nil

    if lowerCurZone and quest.zone and type(quest.zone) == "string" and quest.zone ~= "" and quest.zone ~= "Unknown" then
        if string.lower(quest.zone) == lowerCurZone then
            return true
        end
    end
    if curMapID and quest.mapID and quest.mapID == curMapID then
        return true
    end
    if lowerCurZone and quest.mapID and C_Map and C_Map.GetMapInfo then
        local okInfo, info = pcall(C_Map.GetMapInfo, quest.mapID)
        if okInfo and info and info.name and string.lower(info.name) == lowerCurZone then
            return true
        end
    end
    return false
end

function P:GetSortedCompletedQuests()
    local list = self.completedQuests or {}
    local currentZoneList = {}
    local otherZoneList = {}
    for i = 1, #list do
        local q = list[i]
        if self:IsQuestInCurrentZone(q) then
            table.insert(currentZoneList, q)
        else
            table.insert(otherZoneList, q)
        end
    end
    local sorted = {}
    for i = 1, #currentZoneList do
        table.insert(sorted, currentZoneList[i])
    end
    for i = 1, #otherZoneList do
        table.insert(sorted, otherZoneList[i])
    end
    return sorted
end

function P:CheckReadyToDing()
    local lvl = (UnitLevel and UnitLevel("player")) or self.level or 1
    if IsSecretVal(lvl) then lvl = self.level or 1 end
    local maxLevel = (self.GetMaxLevel and self:GetMaxLevel()) or 60
    if lvl >= maxLevel then
        self.isReadyToDing = false
        return false
    end

    local curXP = (UnitXP and UnitXP("player")) or self.currentXP or 0
    if IsSecretVal(curXP) then curXP = self.currentXP or 0 end
    local maxXP = (UnitXPMax and UnitXPMax("player")) or self.maxXP or 1
    if IsSecretVal(maxXP) or maxXP <= 0 then maxXP = self.maxXP or 1 end
    if maxXP <= 0 then maxXP = 1 end

    local qXP = self.completedQuestXP or 0
    local qList = self.completedQuests or {}

    if qXP > 0 and (curXP + qXP) >= maxXP then
        if not self.isReadyToDing then
            self.isReadyToDing = true
            if XToLevel.Messages and XToLevel.Messages.TriggerReadyToDing then
                XToLevel.Messages:TriggerReadyToDing(qXP, #qList)
            end
            return true
        end
        return true
    else
        self.isReadyToDing = false
        return false
    end
end

function P:ResetReadyToDing()
    self.isReadyToDing = false
end

function P:GetPBProgress()
    local lvl = self.level or (UnitLevel and UnitLevel("player")) or 1
    local class = self:GetPBClass()
    local Config = XToLevel.Config
    local entry = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl) or nil
    local levelPB = entry and entry.levelBest or nil

    local ld = self:GetLevelData()
    local activeTime = (ld and ((ld.soloTime or 0) + (ld.partyTime or 0))) or 0
    if activeTime <= 0 and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer then
        activeTime = XToLevel.db.char.data.timer.timePlayed_accumulated or 0
    end

    if levelPB and levelPB > 0 then
        local pct = math.min(1.0, math.max(0.0, activeTime / levelPB))
        return pct, levelPB, activeTime
    end
    return nil, nil, activeTime
end

function P:GetPBCProgress()
    local lvl = self.level or (UnitLevel and UnitLevel("player")) or 1
    local class = self:GetPBClass()
    local Config = XToLevel.Config
    local entryCurr = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl) or nil
    local entryNext = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl + 1) or nil

    local ld = self:GetLevelData()
    local activeTime = (ld and ((ld.soloTime or 0) + (ld.partyTime or 0))) or 0
    if activeTime <= 0 and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer then
        activeTime = XToLevel.db.char.data.timer.timePlayed_accumulated or 0
    end

    local cNext = entryNext and entryNext.cumulativeBest or nil
    local cCurr = entryCurr and entryCurr.cumulativeBest or nil

    if cNext and cCurr and cNext > cCurr then
        local deltaC = cNext - cCurr
        local pct = math.min(1.0, math.max(0.0, activeTime / deltaC))
        return pct, deltaC, activeTime, cNext
    elseif cNext and cNext > 0 then
        local deltaC = cNext
        local pct = math.min(1.0, math.max(0.0, activeTime / deltaC))
        return pct, deltaC, activeTime, cNext
    end
    return nil, nil, activeTime, nil
end

function P:GetPBSoloRatio(lvl)
    lvl = lvl or self.level or (UnitLevel and UnitLevel("player")) or 1
    local class = self:GetPBClass()
    local Config = XToLevel.Config
    local entry = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl) or nil
    if entry then
        if type(entry.soloRatio) == "number" then
            return entry.soloRatio, 1 - entry.soloRatio
        end
        if type(entry.soloTime) == "number" and type(entry.partyTime) == "number" and (entry.soloTime + entry.partyTime) > 0 then
            local r = entry.soloTime / (entry.soloTime + entry.partyTime)
            return r, 1 - r
        end
    end

    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
        local lh = XToLevel.db.char.data.levelHistory[lvl]
        if lh and type(lh.soloTime) == "number" and type(lh.partyTime) == "number" and (lh.soloTime + lh.partyTime) > 0 then
            local r = lh.soloTime / (lh.soloTime + lh.partyTime)
            return r, 1 - r
        end
    end

    local ld = self:GetLevelData()
    if ld and type(ld.soloTime) == "number" and type(ld.partyTime) == "number" and (ld.soloTime + ld.partyTime) > 0 then
        local r = ld.soloTime / (ld.soloTime + ld.partyTime)
        return r, 1 - r
    end

    return 1.0, 0.0
end

function P:GetPBCSoloRatio(lvl)
    lvl = lvl or self.level or (UnitLevel and UnitLevel("player")) or 1
    local class = self:GetPBClass()
    local Config = XToLevel.Config
    local entryNext = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl + 1) or nil
    local entryCurr = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl) or nil
    local entry = entryNext or entryCurr

    if entry then
        if type(entry.cumulativeSoloRatio) == "number" then
            return entry.cumulativeSoloRatio, 1 - entry.cumulativeSoloRatio
        end
        if type(entry.cumulativeSoloTime) == "number" and type(entry.cumulativePartyTime) == "number" and (entry.cumulativeSoloTime + entry.cumulativePartyTime) > 0 then
            local r = entry.cumulativeSoloTime / (entry.cumulativeSoloTime + entry.cumulativePartyTime)
            return r, 1 - r
        end
        if type(entry.soloRatio) == "number" then
            return entry.soloRatio, 1 - entry.soloRatio
        end
        if type(entry.soloTime) == "number" and type(entry.partyTime) == "number" and (entry.soloTime + entry.partyTime) > 0 then
            local r = entry.soloTime / (entry.soloTime + entry.partyTime)
            return r, 1 - r
        end
    end

    local totalSolo = 0
    local totalParty = 0
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
        local lh = XToLevel.db.char.data.levelHistory
        if lh then
            for l = 1, lvl do
                local h = lh[l]
                if h then
                    totalSolo = totalSolo + (h.soloTime or 0)
                    totalParty = totalParty + (h.partyTime or 0)
                end
            end
        end
        local ld = XToLevel.db.char.data.levelData
        if ld then
            totalSolo = totalSolo + (ld.soloTime or 0)
            totalParty = totalParty + (ld.partyTime or 0)
        end
    end
    if (totalSolo + totalParty) > 0 then
        local r = totalSolo / (totalSolo + totalParty)
        return r, 1 - r
    end

    return 1.0, 0.0
end

if dofile then
    pcall(dofile, "XToLevelF/objects/Player_Timer.lua")
    pcall(dofile, "XToLevelF/objects/Player_History.lua")
    pcall(dofile, "XToLevelF/objects/Player_Instances.lua")
end
