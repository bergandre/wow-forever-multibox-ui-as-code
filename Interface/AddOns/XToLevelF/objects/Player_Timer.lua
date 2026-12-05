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
local Compat = ns.Compat or (XToLevel and XToLevel.Compat)
local P = XToLevel.Player

local AUTO_WINDOW_SECONDS   = 600 
local AUTO_MAX_SAMPLES      = 10  
local AUTO_MIN_KILLS        = 4   
local AUTO_KILL_RATIO       = 0.75
local AUTO_MAX_UNIQUE_MOBS  = 4   
local AUTO_MAX_MEDIAN_GAP   = 75  
local AUTO_SESSION_WARMUP   = 900 
local AUTO_DWELL_SECONDS    = 60  

local FOOD_SPELL_ID  = 433
local DRINK_SPELL_ID = 430
local FOOD_ICON      = 134062 
local DRINK_ICON     = 132794 

local function IsSecretVal(val)
    if Compat and Compat.IsSecret then return Compat.IsSecret(val) end
    return issecretvalue and issecretvalue(val) or false
end

local function AuraAccessRestricted()
    if C_RestrictedActions and C_RestrictedActions.GetAddOnRestrictionState
        and Enum and Enum.AddOnRestrictionType
    then
        local restrictionTypes = Enum.AddOnRestrictionType
        local inactiveState = Enum.AddOnRestrictionState
            and Enum.AddOnRestrictionState.Inactive or 0
        local kinds = {
            restrictionTypes.Combat,
            restrictionTypes.Encounter,
            restrictionTypes.ChallengeMode,
            restrictionTypes.PvPMatch,
        }
        for i = 1, #kinds do
            local kind = kinds[i]
            if kind ~= nil then
                local ok, state = pcall(C_RestrictedActions.GetAddOnRestrictionState, kind)
                if ok and state ~= nil and state ~= inactiveState then
                    return true
                end
            end
        end
    end
    return (InCombatLockdown and InCombatLockdown()) or false
end

local function ComputeMedian(values)
    local n = #values
    if n == 0 then return nil end
    table.sort(values)
    local mid = math.floor(n / 2)
    if (n % 2) == 1 then
        return values[mid + 1]
    else
        return (values[mid] + values[mid + 1]) * 0.5
    end
end

function P:UpdateTimePlayed(total, level)
    if IsSecretVal(total) or IsSecretVal(level) then return end
    if type(total) ~= "number" or type(level) ~= "number" or total ~= total or level ~= level then
        return
    end
    if total <= 0 or level < 0 then return end

    local now = (GetTime and GetTime()) or (time and time()) or 0

    self.timePlayedTotal = total
    self.timePlayedLevel = level
    self.timePlayedServerTime = now
    self.timePlayedLevelServerTime = now
    self.timePlayedUpdated = (time and time()) or now

    if self.timePlayedDisplayedTotal == nil or total >= self.timePlayedDisplayedTotal then
        self.timePlayedDisplayedTotal = total
    end
    if self.timePlayedDisplayedLevel == nil or level >= self.timePlayedDisplayedLevel then
        self.timePlayedDisplayedLevel = level
    end
end

function P:GetTimePlayed()
    if not self.timePlayedTotal or not self.timePlayedServerTime then
        return nil, nil
    end

    local now = (GetTime and GetTime()) or (time and time()) or 0
    local elapsedTotal = math.max(0, now - self.timePlayedServerTime)
    local elapsedLevel = math.max(0, now - (self.timePlayedLevelServerTime or self.timePlayedServerTime))

    local currentServerTotal = self.timePlayedTotal + elapsedTotal
    local currentServerLevel = (self.timePlayedLevel or 0) + elapsedLevel

    local dispTotal = math.max(self.timePlayedDisplayedTotal or self.timePlayedTotal, currentServerTotal)
    local dispLevel = math.max(self.timePlayedDisplayedLevel or (self.timePlayedLevel or 0), currentServerLevel)

    self.timePlayedDisplayedTotal = dispTotal
    self.timePlayedDisplayedLevel = dispLevel

    return math.floor(dispTotal), math.floor(dispLevel)
end

function P:ResetLevelTimePlayed()
    self.timePlayedLevel = 0
    self.timePlayedDisplayedLevel = 0
    self.timePlayedLevelServerTime = (GetTime and GetTime()) or (time and time()) or 0
    self.timePlayedUpdated = (time and time()) or self.timePlayedLevelServerTime
end

function P:GetActivityNow()
    if GetTimePreciseSec then
        return GetTimePreciseSec()
    end
    return GetTime and GetTime() or 0
end

function P:GetCurrentMovementState()
    if not GetUnitSpeed then return nil end
    if C_Secrets and C_Secrets.ShouldUnitStatsBeSecret and C_Secrets.ShouldUnitStatsBeSecret() then
        return nil
    end
    local ok, speed = pcall(GetUnitSpeed, "player")
    if not ok or type(speed) ~= "number" or IsSecretVal(speed) then
        return nil
    end
    return speed > 0
end

function P:ResolveConsumptionAuraName(spellID, fallbackName, cacheKey)
    self.consumptionAuraNames = self.consumptionAuraNames or {}
    if self.consumptionAuraNames[cacheKey] ~= nil then
        return self.consumptionAuraNames[cacheKey]
    end

    local resolved = nil
    if C_Spell then
        if C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, spellID)
            if ok and type(name) == "string" and not IsSecretVal(name) and name ~= "" then
                resolved = name
            end
        end
        if not resolved and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
            if ok and type(info) == "table" and not IsSecretVal(info) then
                local name = info.name or info.spellName
                if type(name) == "string" and not IsSecretVal(name) and name ~= "" then
                    resolved = name
                end
            end
        end
    end
    if not resolved and GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and type(name) == "string" and not IsSecretVal(name) and name ~= "" then
            resolved = name
        end
    end

    self.consumptionAuraNames[cacheKey] = resolved or fallbackName
    return self.consumptionAuraNames[cacheKey]
end

function P:GetConsumptionState()
    if AuraAccessRestricted() then
        return false, false
    end
    if UnitAffectingCombat then
        local ok, inCombat = pcall(UnitAffectingCombat, "player")
        if ok and not IsSecretVal(inCombat) and inCombat == true then
            return false, false
        end
    end

    local foodName = self:ResolveConsumptionAuraName(FOOD_SPELL_ID, "Food", "food")
    local drinkName = self:ResolveConsumptionAuraName(DRINK_SPELL_ID, "Drink", "drink")
    local foodLower = type(foodName) == "string" and string.lower(foodName) or "food"
    local drinkLower = type(drinkName) == "string" and string.lower(drinkName) or "drink"

    local isEating, isDrinking = false, false

    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local function hasDirectAura(name)
            if not name or name == "" then return false end
            local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
            return ok and aura ~= nil and not IsSecretVal(aura)
        end
        isEating = hasDirectAura(foodName) or (foodName ~= "Food" and hasDirectAura("Food")) or false
        isDrinking = hasDirectAura(drinkName) or (drinkName ~= "Drink" and hasDirectAura("Drink")) or false
    end

    if not (isEating and isDrinking) then
        local index = 1
        while index <= 60 do
            local name, icon = nil, nil
            local found = false
            if C_UnitAuras and (C_UnitAuras.GetAuraDataByIndex or C_UnitAuras.GetBuffDataByIndex) then
                local ok, aura
                if C_UnitAuras.GetAuraDataByIndex then
                    ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, "HELPFUL")
                else
                    ok, aura = pcall(C_UnitAuras.GetBuffDataByIndex, "player", index)
                end
                if ok and type(aura) == "table" and not IsSecretVal(aura) then
                    found = true
                    if not IsSecretVal(aura.name) and type(aura.name) == "string" then
                        name = aura.name
                    elseif not IsSecretVal(aura.spellName) and type(aura.spellName) == "string" then
                        name = aura.spellName
                    end
                    if not IsSecretVal(aura.icon) and type(aura.icon) == "number" then
                        icon = aura.icon
                    end
                end
            elseif UnitBuff then
                local ok, a, b = pcall(UnitBuff, "player", index, "HELPFUL")
                if ok and a ~= nil and not IsSecretVal(a) then
                    if type(a) == "table" then
                        found = true
                        if not IsSecretVal(a.name) and type(a.name) == "string" then
                            name = a.name
                        elseif not IsSecretVal(a.spellName) and type(a.spellName) == "string" then
                            name = a.spellName
                        end
                        if not IsSecretVal(a.icon) and type(a.icon) == "number" then
                            icon = a.icon
                        end
                    elseif type(a) == "string" then
                        found = true
                        name = a
                        if not IsSecretVal(b) and type(b) == "number" then
                            icon = b
                        end
                    end
                end
            elseif UnitAura then
                local ok, a, b = pcall(UnitAura, "player", index, "HELPFUL")
                if ok and a ~= nil and not IsSecretVal(a) then
                    if type(a) == "table" then
                        found = true
                        if not IsSecretVal(a.name) and type(a.name) == "string" then
                            name = a.name
                        elseif not IsSecretVal(a.spellName) and type(a.spellName) == "string" then
                            name = a.spellName
                        end
                        if not IsSecretVal(a.icon) and type(a.icon) == "number" then
                            icon = a.icon
                        end
                    elseif type(a) == "string" then
                        found = true
                        name = a
                        if not IsSecretVal(b) and type(b) == "number" then
                            icon = b
                        end
                    end
                end
            end

            if not found then break end

            if type(name) == "string" then
                local lower = string.lower(name)
                if not isEating and (lower == "food" or lower == "eating" or lower == "nutritious food" or lower == foodLower) then
                    isEating = true
                end
                if not isDrinking and (lower == "drink" or lower == "drinking" or lower == drinkLower) then
                    isDrinking = true
                end
            end
            if not isEating and icon == FOOD_ICON then
                isEating = true
            end
            if not isDrinking and icon == DRINK_ICON then
                isDrinking = true
            end

            if isEating and isDrinking then break end
            index = index + 1
        end
    end

    return isEating, isDrinking
end

function P:UpdateConsumptionState()
    local eating, drinking = self:GetConsumptionState()
    self.activity = self.activity or {}
    if eating ~= (self.activity.eating == true) then
        self:SetActivityState("eating", eating)
    end
    if drinking ~= (self.activity.drinking == true) then
        self:SetActivityState("drinking", drinking)
    end
    return eating, drinking
end

function P:InitializeActivityTracking()
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    if not tdata then return end

    self.activity = self.activity or {}
    local now = self:GetActivityNow()
    self.activity.lastAt = now
    self.activity.reconcileLastAt = now
    self.activity.combat = (UnitAffectingCombat and UnitAffectingCombat("player")) or false
    self.activity.moving = self:GetCurrentMovementState()
    local eating, drinking = self:GetConsumptionState()
    self.activity.eating = eating
    self.activity.drinking = drinking
end

function P:AccumulateActivity(now)
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    local ld = self:GetLevelData()
    if not tdata then return 0 end

    self.activity = self.activity or {}
    local lastAt = self.activity.lastAt
    self.activity.lastAt = now
    if not lastAt then return 0 end

    local dt = now - lastAt
    if dt <= 0 or dt > 30 then
        return 0
    end

    if tdata.paused or not XToLevel.db.profile.timer.enabled then
        return dt
    end

    local bucket = "unknown"
    if self.activity.combat then
        bucket = "combat"
    elseif self.activity.moving == true then
        bucket = "oocMovement"
    elseif self.activity.moving == false then
        bucket = "idle"
    end

    if bucket == "combat" then
        tdata.combatTime_accumulated = (tdata.combatTime_accumulated or 0) + dt
        if ld then ld.combatTime = (ld.combatTime or 0) + dt end
    elseif bucket == "oocMovement" then
        tdata.oocMovementTime_accumulated = (tdata.oocMovementTime_accumulated or 0) + dt
        if ld then ld.oocMovementTime = (ld.oocMovementTime or 0) + dt end
    elseif bucket == "idle" then
        tdata.idleTime_accumulated = (tdata.idleTime_accumulated or 0) + dt
        if ld then ld.idleTime = (ld.idleTime or 0) + dt end
    else
        tdata.unknownTime_accumulated = (tdata.unknownTime_accumulated or 0) + dt
        if ld then ld.unknownTime = (ld.unknownTime or 0) + dt end
    end

    if self.activity.moving == true then
        tdata.movementTime_accumulated = (tdata.movementTime_accumulated or 0) + dt
        if ld then ld.movementTime = (ld.movementTime or 0) + dt end
    end
    if self.activity.eating == true then
        tdata.eatingTime_accumulated = (tdata.eatingTime_accumulated or 0) + dt
        if ld then ld.eatingTime = (ld.eatingTime or 0) + dt end
    end
    if self.activity.drinking == true then
        tdata.drinkingTime_accumulated = (tdata.drinkingTime_accumulated or 0) + dt
        if ld then ld.drinkingTime = (ld.drinkingTime or 0) + dt end
    end

    return dt
end

function P:SetActivityState(state, value)
    local now = self:GetActivityNow()
    self:AccumulateActivity(now)
    self.activity = self.activity or {}
    self.activity[state] = value
    self.activity.lastAt = now

    if (state == "combat" or state == "moving" or state == "eating" or state == "drinking") and value == true then
        self:MarkActivity(now)
    end
end

function P:MarkActivity(now)
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    if not tdata then return end

    now = now or self:GetActivityNow()
    self.activity = self.activity or {}
    self.activity.lastAt = now
    tdata.lastActivity = time()

    if XToLevel.db.profile.timer.enabled and tdata.autoPaused and not tdata.manuallyPaused then
        tdata.autoPaused = false
        tdata.paused = false
        tdata.lastUnpausedTime = time()
        XToLevel.Messages.System:Info("|cff00FF00XToLevelF: " .. L["Session Resumed Activity Detected"] .. "|r")
    end
end

function P:PauseActivity(autoPaused)
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    if not tdata then return end

    local nowPrecise = self:GetActivityNow()
    self:AccumulateActivity(nowPrecise)

    if not tdata.paused and type(tdata.lastUnpausedTime) == "number" then
        if autoPaused then
            local activeDuration = (time() - tdata.lastUnpausedTime) - 60
            if activeDuration < 0 then activeDuration = 0 end
            tdata.timePlayed_accumulated = (tdata.timePlayed_accumulated or 0) + activeDuration
            self:SubtractActivityTime(math.min(60, math.max(0, time() - (tdata.lastActivity or time()))))
        else
            tdata.timePlayed_accumulated = (tdata.timePlayed_accumulated or 0) + (time() - tdata.lastUnpausedTime)
        end
    end

    tdata.lastUnpausedTime = nil
    tdata.paused = true
    tdata.autoPaused = (autoPaused == true)
    self.activity = self.activity or {}
    self.activity.lastAt = nowPrecise
end

function P:ResumeActivity()
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    if not tdata then return end

    local now = self:GetActivityNow()
    if tdata.paused then
        tdata.paused = false
        tdata.autoPaused = false
        tdata.lastUnpausedTime = time()
    end
    self.activity = self.activity or {}
    self.activity.lastAt = now
end

function P:SubtractActivityTime(seconds)
    if seconds <= 0 then return end
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    local ld = self:GetLevelData()
    if not tdata then return end

    local function subtractField(tableRef, field)
        if type(tableRef) ~= "table" then return 0 end
        local amount = math.min(seconds, math.max(0, tableRef[field] or 0))
        tableRef[field] = (tableRef[field] or 0) - amount
        return amount
    end

    local removed = subtractField(tdata, "idleTime_accumulated")
    if removed < seconds then removed = removed + subtractField(tdata, "unknownTime_accumulated") end
    if ld and removed > 0 then
        local levelRemoved = subtractField(ld, "idleTime")
        if levelRemoved < removed then
            subtractField(ld, "unknownTime")
        end
    end
end

function P:ResetActivityCounters(scope)
    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    local ld = self:GetLevelData()
    local now = self:GetActivityNow()

    if scope == "session" or scope == "both" then
        if tdata then
            tdata.combatTime_accumulated = 0
            tdata.movementTime_accumulated = 0
            tdata.oocMovementTime_accumulated = 0
            tdata.idleTime_accumulated = 0
            tdata.unknownTime_accumulated = 0
            tdata.eatingTime_accumulated = 0
            tdata.drinkingTime_accumulated = 0
        end
    end

    if scope == "level" or scope == "both" then
        if ld then
            ld.combatTime = 0
            ld.movementTime = 0
            ld.oocMovementTime = 0
            ld.idleTime = 0
            ld.unknownTime = 0
            ld.eatingTime = 0
            ld.drinkingTime = 0
        end
    end

    self.activity = self.activity or {}
    self.activity.lastAt = now
    self.activity.reconcileLastAt = now
    self.activity.combat = (UnitAffectingCombat and UnitAffectingCombat("player")) or false
    self.activity.moving = self:GetCurrentMovementState()
    local eating, drinking = self:GetConsumptionState()
    self.activity.eating = eating
    self.activity.drinking = drinking
end

function P:ReconcileActivityState()
    self.activity = self.activity or {}
    local combat = (UnitAffectingCombat and UnitAffectingCombat("player")) or false
    if combat ~= self.activity.combat then
        self:SetActivityState("combat", combat)
    end

    local moving = self:GetCurrentMovementState()
    if moving ~= nil and moving ~= self.activity.moving then
        self:SetActivityState("moving", moving)
    end

    self:UpdateConsumptionState()
end

function P:TriggerTimerUpdate()
    self = XToLevel.Player
    local tdata = XToLevel.db.char.data.timer
    local win = (XToLevel.db.profile.timer.movingAverageWindow or 5) * 60
    local excludeAfk = XToLevel.db.profile.timer.excludeAfkTime
    local reconcileInterval = XToLevel.db.profile.timer.activityPollingInterval or 3
    local now = self:GetActivityNow()

    self.activity = self.activity or {}
    if not self.activity.reconcileLastAt or (now - self.activity.reconcileLastAt) >= reconcileInterval then
        self:ReconcileActivityState()
        self.activity.reconcileLastAt = now
    end
    self:AccumulateActivity(now)

    local inCombat = self.activity and self.activity.combat
    local isMoving = self.activity and self.activity.moving == true
    if inCombat or isMoving then
        self:MarkActivity()
    end

    if not tdata.paused and excludeAfk then
        if time() - (tdata.lastActivity or time()) >= 60 then
            self:PauseActivity(true)
            XToLevel.Messages.System:Info("|cff00FF00XToLevelF: " .. L["Session Auto-Paused AFK"] .. "|r")
        end
    end

    local t_played = self:GetSessionTimePlayed() or 1
    if type(tdata.gains) ~= "table" then tdata.gains = {} end

    if not self.lastSmaUpdate then self.lastSmaUpdate = t_played end
    if t_played - self.lastSmaUpdate >= 60 then
        self:TrimGains()

        local xpInBucket = 0
        local cutoff = t_played - 60
        for i = #tdata.gains, 1, -1 do
            local gain = tdata.gains[i]
            if type(gain) == "table" and type(gain.t) == "number" then
                if gain.t >= cutoff then
                    xpInBucket = xpInBucket + (gain.xp or 0)
                else
                    break
                end
            else
                table.remove(tdata.gains, i)
            end
        end
        if type(tdata.smaBuckets) ~= "table" then tdata.smaBuckets = {} end
        table.insert(tdata.smaBuckets, xpInBucket)
        if #tdata.smaBuckets > (XToLevel.db.profile.timer.movingAverageWindow or 5) then
            table.remove(tdata.smaBuckets, 1)
        end
        self.lastSmaUpdate = t_played
    end

    if not self.lastEmaUpdate then self.lastEmaUpdate = t_played end
    if t_played - self.lastEmaUpdate >= 5 then
        local xpInBucket = 0
        local cutoff = t_played - 5
        for i = #tdata.gains, 1, -1 do
            local gain = tdata.gains[i]
            if type(gain) == "table" and type(gain.t) == "number" then
                if gain.t >= cutoff then
                    xpInBucket = xpInBucket + (gain.xp or 0)
                else
                    break
                end
            end
        end
        local currentXps = xpInBucket / 5
        local alpha = 2 / ((win / 5) + 1)
        tdata.ema = (currentXps * alpha) + ((tdata.ema or 0) * (1 - alpha))

        local alphaFast = 2 / (((3 * 60) / 5) + 1)
        tdata.macdFast = (currentXps * alphaFast) + ((tdata.macdFast or 0) * (1 - alphaFast))

        self.lastEmaUpdate = t_played
    end

    self:RecordSnapshot(false)
    XToLevel.Player:UpdateTimer()
end

function P:RecordSnapshot(force)
    local tdata = XToLevel.db.char.data.timer
    if type(tdata.activeSnapshots) ~= "table" then tdata.activeSnapshots = {} end

    local t_level = self:SyncLevelTime()

    if not force then
        if self.lastSnapshotTime and (t_level - self.lastSnapshotTime < 45) then
            return
        end
        if t_level < 15 and #tdata.activeSnapshots > 0 then
            return
        end
    else
        if self.lastSnapshotTime and (t_level - self.lastSnapshotTime < 3) then
            return
        end
    end

    if #tdata.activeSnapshots > 0 then
        local lastPt = tdata.activeSnapshots[#tdata.activeSnapshots]
        if lastPt and (lastPt.t or 0) >= t_level then
            t_level = (lastPt.t or 0) + 1
        end
    end

    local _, _, _, currentXpH = self:GetTimerData()
    local maxPlausible = math.max(10000, (self.maxXP or 1000) * 15)
    local rate = math.min(currentXpH or 0, maxPlausible)

    table.insert(tdata.activeSnapshots, { t = t_level, xph = rate, realTime = time() })
    self.lastSnapshotTime = t_level
end

function P:TrimGains()
    local tdata = XToLevel.db.char.data.timer
    local gains = tdata and tdata.gains
    if type(gains) ~= "table" then return 0 end

    local n = #gains
    if n == 0 then return 0 end

    local widestWindow = (XToLevel.db.profile.timer.movingAverageWindow or 5) * 60
    if widestWindow < 60 then widestWindow = 60 end
    local keepFrom = (self:GetSessionTimePlayed() or 0) - math.max(widestWindow * 2, AUTO_WINDOW_SECONDS)

    local write = 1
    for read = 1, n do
        local gain = gains[read]
        if type(gain) == "table" and type(gain.t) == "number" and gain.t >= keepFrom then
            if write ~= read then
                gains[write] = gain
            end
            write = write + 1
        end
    end

    for i = write, n do
        gains[i] = nil
    end

    return n - (write - 1)
end

function P:UpdateTimer()
    local pTime = XToLevel.ProfileStart and XToLevel:ProfileStart()
    self = XToLevel.Player
    self.lastXpPerHourUpdate = time()

    local _, timeToLevel = self:GetTimerData()

    if timeToLevel and timeToLevel > 0 then
        XToLevel.Average:UpdateTimer(timeToLevel)
    else
        XToLevel.Average:UpdateTimer(nil)
    end

    XToLevel.LDB:UpdateTimer(timeToLevel, true)
    if pTime then XToLevel:ProfileStop("Player:UpdateTimer", pTime) end
end

function P:ToggleTimerPause()
    local tdata = XToLevel.db.char.data.timer
    if tdata.paused then
        tdata.manuallyPaused = false
        self:ResumeActivity()
        tdata.autoPaused = false
        XToLevel.Messages.System:Info("|cff00FF00XToLevelF: Session Timer Resumed.|r")
    else
        tdata.manuallyPaused = true
        self:PauseActivity(false)
        XToLevel.Messages.System:Info("|cff00FF00XToLevelF: Session Timer Paused.|r")
    end
    XToLevel.Average:UpdateTimer()
    XToLevel.LDB:UpdateTimer()
end

function P:GetSessionTimePlayed()
    local tdata = XToLevel.db.char.data.timer
    local timePlayed = tdata.timePlayed_accumulated or 0
    if not tdata.paused and type(tdata.lastUnpausedTime) == "number" then
        timePlayed = timePlayed + (time() - tdata.lastUnpausedTime)
    end
    return timePlayed
end

function P:GetLevelTimePlayed()
    local ld = self:GetLevelData()
    if not ld then return 1 end
    local t = (ld.soloTime or 0) + (ld.partyTime or 0)
    return math.max(1, t)
end

function P:SyncLevelTime()
    self:UpdatePartyState()
    return self:GetLevelTimePlayed()
end

function P:ResetAutoTimerState()
    self.autoTimerState = {
        resolvedMode   = 1,
        candidateMode  = 1,
        candidateSince = 0,
        reason         = "Default (Session)",
    }
end

function P:ClassifyAutoTimerCandidate(nowSessionT)
    local timerCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer
    local allowFallback = (timerCfg == nil or timerCfg.allowLevelFallback ~= false)

    if self.IsDungeonInProgress and self:IsDungeonInProgress() then
        return 1, "Dungeon in progress", true
    end
    if self.IsBattlegroundInProgress and self:IsBattlegroundInProgress() then
        return 1, "Battleground in progress", true
    end

    local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
    local gains = tdata and tdata.gains
    local totalGains = 0
    local killCount = 0
    local recentQuest = false
    local uniqueMobs = {}
    local uniqueMobCount = 0
    local killTimes = {}

    if type(gains) == "table" and #gains > 0 then
        local cutoff = nowSessionT - AUTO_WINDOW_SECONDS
        for i = #gains, 1, -1 do
            local g = gains[i]
            if type(g) == "table" and type(g.t) == "number" then
                if g.t < cutoff or totalGains >= AUTO_MAX_SAMPLES then
                    break
                end
                totalGains = totalGains + 1
                local src = g.src or (g.name and "kill" or "quest")
                if src == "kill" then
                    killCount = killCount + 1
                    killTimes[#killTimes + 1] = g.t
                    if type(g.name) == "string" and g.name ~= "" and not uniqueMobs[g.name] then
                        uniqueMobs[g.name] = true
                        uniqueMobCount = uniqueMobCount + 1
                    end
                elseif src == "quest" and (nowSessionT - g.t) <= 180 then
                    recentQuest = true
                end
            end
        end
    end

    if killCount >= AUTO_MIN_KILLS
        and not recentQuest
        and totalGains > 0
        and (killCount / totalGains) >= AUTO_KILL_RATIO
        and uniqueMobCount >= 1
        and uniqueMobCount <= AUTO_MAX_UNIQUE_MOBS
    then
        local gaps = {}
        for i = 1, #killTimes - 1 do
            local gap = killTimes[i] - killTimes[i + 1]
            if gap >= 0 then
                gaps[#gaps + 1] = gap
            end
        end
        local medianGap = ComputeMedian(gaps)
        if medianGap and medianGap <= AUTO_MAX_MEDIAN_GAP then
            return 3, string.format("Spot grind (%d mob types, ~%ds/kill)", uniqueMobCount, math.floor(medianGap)), false
        end
    end

    if allowFallback and nowSessionT < AUTO_SESSION_WARMUP then
        local levelT = (self.GetLevelTimePlayed and self:GetLevelTimePlayed()) or self.timePlayedLevel or 0
        if levelT > nowSessionT and levelT > 60 then
            return 2, "Session warmup (<15m -> Level)", false
        end
    end

    return 1, "Mixed / questing pace", false
end

function P:GetEffectiveTimerMode()
    local configured = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer
        and XToLevel.db.profile.timer.mode) or 4
    if configured ~= 4 then
        return configured
    end

    if not self.autoTimerState then
        self:ResetAutoTimerState()
    end

    local nowSessionT = (self.GetSessionTimePlayed and self:GetSessionTimePlayed()) or 0
    local candidate, reason, immediate = self:ClassifyAutoTimerCandidate(nowSessionT)
    local st = self.autoTimerState

    if immediate then
        st.resolvedMode   = candidate
        st.candidateMode  = candidate
        st.candidateSince = nowSessionT
        st.reason         = reason
        return st.resolvedMode
    end

    if candidate == st.resolvedMode then
        st.candidateMode  = candidate
        st.candidateSince = nowSessionT
        st.reason         = reason
        return st.resolvedMode
    end

    if candidate ~= st.candidateMode then
        st.candidateMode  = candidate
        st.candidateSince = nowSessionT
    elseif (nowSessionT - (st.candidateSince or 0)) >= AUTO_DWELL_SECONDS then
        st.resolvedMode   = candidate
        st.candidateSince = nowSessionT
        st.reason         = reason
    end

    return st.resolvedMode
end

function P:GetTimerModeDisplayName()
    local configured = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer
        and XToLevel.db.profile.timer.mode) or 4
    if configured ~= 4 then
        local name = XToLevel.TIMER_MODES[configured] or "Session"
        return (L and L[name]) or name
    end
    local effective = self:GetEffectiveTimerMode()
    local subName = XToLevel.TIMER_MODES[effective] or "Session"
    local localizedAuto = (L and L["Auto"]) or "Auto"
    local localizedSub  = (L and L[subName]) or subName
    return string.format("%s (%s)", localizedAuto, localizedSub)
end

function P:GetTimerData()
    local mode, timeToLevel, timePlayed, xpPerHour, totalXP, xpPerSecond
    local isSeparate = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.separateSmoothing
    local currentMode = (self.GetEffectiveTimerMode and self:GetEffectiveTimerMode())
        or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.mode) or 4

    if currentMode == 3 then
        timePlayed, totalXP, xpPerSecond = self:GetKillRangeTimerData()
        if timePlayed and totalXP and xpPerSecond and xpPerSecond > 0 then
            mode = 3
        else
            currentMode = 1
        end
    end

    if currentMode == 1 then
        if type(XToLevel.db.char.data.timer.start) == "number" and type(XToLevel.db.char.data.timer.total) == "number" and XToLevel.db.char.data.timer.total > 0 then
            local tdata = XToLevel.db.char.data.timer
            timePlayed = self:GetSessionTimePlayed()
            if timePlayed < 1 then timePlayed = 1 end
            totalXP = tdata.total
            local effectiveWarmupTime = math.max(timePlayed, 30)

            if isSeparate then
                
                local ksm = XToLevel.db.profile.timer.killSmoothingMethod or 2
                local kwin = (XToLevel.db.profile.timer.killMovingAverageWindow or 5) * 60
                local killXpPerSec = 0

                if ksm == 2 then
                    local recentKillXp = 0
                    local kCutoff = timePlayed - kwin
                    for i = #(tdata.gains or {}), 1, -1 do
                        local gain = tdata.gains[i]
                        if type(gain) == "table" and type(gain.t) == "number" then
                            if gain.t >= kCutoff then
                                if gain.src == "kill" or gain.type == "Kill" then
                                    recentKillXp = recentKillXp + (gain.xp or 0)
                                end
                            else
                                break
                            end
                        end
                    end
                    local actualKWin = math.max(30, math.min(timePlayed, kwin))
                    killXpPerSec = recentKillXp / actualKWin
                elseif ksm == 1 then
                    local totalKillXp = 0
                    for i = 1, #(tdata.gains or {}) do
                        local gain = tdata.gains[i]
                        if type(gain) == "table" and (gain.src == "kill" or gain.type == "Kill") then
                            totalKillXp = totalKillXp + (gain.xp or 0)
                        end
                    end
                    killXpPerSec = totalKillXp / effectiveWarmupTime
                elseif ksm == 3 then
                    local sum = 0
                    local b = tdata.smaBuckets or {}
                    for _, v in ipairs(b) do sum = sum + (tonumber(v) or 0) end
                    local c = #b
                    if c == 0 then c = 1 end
                    killXpPerSec = (sum / c) / 60
                elseif ksm == 4 then
                    killXpPerSec = tdata.ema or 0
                end

                
                local qsm = XToLevel.db.profile.timer.questSmoothingMethod or 1
                local questXpPerSec = 0

                if qsm == 1 then
                    local ld = self:GetLevelData()
                    local qXp = (ld and ld.questsXP) or 0

                    local _, levelPlayed = self:GetTimePlayed()
                    local levelT = levelPlayed or (self.timePlayedLevel and (self.timePlayedLevel + (time() - (self.timePlayedUpdated or time())))) or timePlayed
                    if levelT < 1 then levelT = 1 end

                    if qXp > 0 then
                        local effectiveLevelT = math.max(900, levelT)
                        questXpPerSec = qXp / effectiveLevelT
                    elseif XToLevel.db.profile.timer.seedPriorLevelQuestPace then
                        local pLvl = (self.level or 1) - 1
                        local lh = XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory
                        local prevLd = lh and lh[pLvl]
                        if prevLd and prevLd.questsXP and prevLd.questsXP > 0 and prevLd.activeTime and prevLd.activeTime > 0 then
                            local prevRate = prevLd.questsXP / prevLd.activeTime
                            local decay = math.max(0, (900 - levelT) / 900)
                            questXpPerSec = prevRate * decay
                        end
                    end
                elseif qsm == 2 then
                    local qwin = (XToLevel.db.profile.timer.questMovingAverageWindow or 20) * 60
                    local recentQuestXp = 0
                    local qCutoff = timePlayed - qwin
                    for i = #(tdata.gains or {}), 1, -1 do
                        local gain = tdata.gains[i]
                        if type(gain) == "table" and type(gain.t) == "number" then
                            if gain.t >= qCutoff then
                                if gain.src == "quest" or gain.type == "Quest" then
                                    recentQuestXp = recentQuestXp + (gain.xp or 0)
                                end
                            else
                                break
                            end
                        end
                    end
                    questXpPerSec = recentQuestXp / math.max(30, math.min(timePlayed, qwin))
                end

                
                local owin = math.max(30, math.min(timePlayed, kwin))
                local oCutoff = timePlayed - owin
                local recentOtherXp = 0
                for i = #(tdata.gains or {}), 1, -1 do
                    local gain = tdata.gains[i]
                    if type(gain) == "table" and type(gain.t) == "number" then
                        if gain.t >= oCutoff then
                            local src = gain.src
                            if src == "tradeskill" or src == "exploration" or src == "bg" then
                                recentOtherXp = recentOtherXp + (gain.xp or 0)
                            end
                        else
                            break
                        end
                    end
                end
                local otherXpPerSec = recentOtherXp / owin

                self.lastKillXpPerSec = killXpPerSec
                self.lastQuestXpPerSec = questXpPerSec
                xpPerSecond = killXpPerSec + questXpPerSec + otherXpPerSec
            else
                local sm = XToLevel.db.profile.timer.smoothingMethod or 1
                local win = (XToLevel.db.profile.timer.movingAverageWindow or 5) * 60

                if sm == 2 then
                    local recentXp = 0
                    local cutoff = timePlayed - win
                    for i = #(tdata.gains or {}), 1, -1 do
                        local gain = tdata.gains[i]
                        if type(gain) == "table" and type(gain.t) == "number" then
                            if gain.t >= cutoff then
                                recentXp = recentXp + (gain.xp or 0)
                            else
                                break
                            end
                        end
                    end
                    local actualWin = math.max(30, math.min(timePlayed, win))
                    xpPerSecond = recentXp / actualWin
                elseif sm == 3 then
                    local sum = 0
                    local b = tdata.smaBuckets or {}
                    for _, v in ipairs(b) do sum = sum + (tonumber(v) or 0) end
                    local c = #b
                    if c == 0 then c = 1 end
                    xpPerSecond = (sum / c) / 60
                elseif sm == 4 then
                    xpPerSecond = tdata.ema or 0
                elseif sm == 5 then
                    xpPerSecond = tdata.iema or 0
                else
                    xpPerSecond = totalXP / effectiveWarmupTime
                end
            end

            if xpPerSecond and xpPerSecond > 0 then
                mode = 1
            else
                xpPerSecond = nil
                currentMode = 2
            end
        else
            currentMode = 2
        end
    end

    if currentMode == 2 and (XToLevel.db.profile.timer.mode == 2 or XToLevel.db.profile.timer.mode == 4 or XToLevel.db.profile.timer.allowLevelFallback) then
        if XToLevel.Player.timePlayedLevel then
            local _, levelPlayed = self:GetTimePlayed()
            timePlayed = levelPlayed or (self.timePlayedLevel + (time() - (self.timePlayedUpdated or time())))
            totalXP = self.currentXP
            if timePlayed < 1 then timePlayed = 1 end
            xpPerSecond = (totalXP or 0) / timePlayed
            if xpPerSecond > 0 then
                mode = 2
                if isSeparate then
                    local ld = self:GetLevelData()
                    self.lastKillXpPerSec = ((ld and ld.killsXP) or 0) / timePlayed
                    self.lastQuestXpPerSec = ((ld and ld.questsXP) or 0) / timePlayed
                end
            else
                xpPerSecond = nil
            end
        end
    end

    if mode and xpPerSecond and xpPerSecond > 0 then
        xpPerHour = ceil(xpPerSecond * 3600 - 1e-6)
        timeToLevel = ((self.maxXP or 0) - (self.currentXP or 0)) / xpPerSecond
    else
        mode, timeToLevel, timePlayed, xpPerHour, totalXP = nil, 0, 0, nil, nil
        self.lastKillXpPerSec = 0
        self.lastQuestXpPerSec = 0
    end

    return mode, timeToLevel, timePlayed, xpPerHour, totalXP
end

function P:GetKillRangeTimerData()
    local killsToScan = XToLevel.db.profile.averageDisplay.playerKillListLength
    local kList = XToLevel.db.char.data.killList
    if #kList < 2 or #kList < killsToScan then
        return nil
    end

    local totalXP = 0
    local firstTime, lastTime

    for i = 1, killsToScan do
        local killData = kList[i]
        if killData and killData.xp and killData.time then
            totalXP = totalXP + killData.xp
            if i == 1 then lastTime = killData.time end
            if i == killsToScan then firstTime = killData.time end
        else
            return nil
        end
    end

    local duration = lastTime - firstTime
    if duration <= 0 then return nil end

    return duration, totalXP, (totalXP / duration)
end

function P:GetSessionXPPerHour()
    if type(XToLevel.db.char.data.timer.start) ~= "number" then return 0, 0, 0 end

    local _, _, _, xpPerHour = self:GetTimerData()
    local smoothedTotalPH = xpPerHour or 0

    if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.separateSmoothing then
        local killsPH = math.floor((self.lastKillXpPerSec or 0) * 3600 + 0.5)
        local questsPH = math.floor((self.lastQuestXpPerSec or 0) * 3600 + 0.5)
        return math.floor(smoothedTotalPH + 0.5), killsPH, questsPH
    else
        local sessXP = self.sessionXP or { total = 0, kills = 0, quests = 0, tradeskill = 0 }
        local tot = sessXP.total
        local k_r = tot > 0 and (sessXP.kills / tot) or 0
        local q_r = tot > 0 and (sessXP.quests / tot) or 0
        return math.floor(smoothedTotalPH), math.floor(smoothedTotalPH * k_r), math.floor(smoothedTotalPH * q_r)
    end
end

function P:GetSpotCadence(window)
    window = window or (XToLevel and XToLevel.AUTO_WINDOW_SECONDS) or 600
    local nowSessionT = (self.GetSessionTimePlayed and self:GetSessionTimePlayed()) or 0
    local gains = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
        and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.gains
    if type(gains) ~= "table" or #gains == 0 then
        return nil, 0
    end

    local cutoff = nowSessionT - window
    local killTimes = {}
    local killCount = 0
    for i = #gains, 1, -1 do
        local g = gains[i]
        if type(g) == "table" and type(g.t) == "number" then
            if g.t < cutoff then break end
            local src = g.src or (g.name and "kill" or "quest")
            if src == "kill" then
                killCount = killCount + 1
                killTimes[#killTimes + 1] = g.t
            end
        end
    end

    if #killTimes < 2 then
        return nil, killCount
    end

    table.sort(killTimes)
    local gaps = {}
    for i = 1, #killTimes - 1 do
        local gap = killTimes[i + 1] - killTimes[i]
        if gap >= 0 then
            gaps[#gaps + 1] = gap
        end
    end

    return ComputeMedian(gaps), killCount
end

function P:GetCampCadence(window)
    return self:GetSpotCadence(window)
end

function P:RecordMobKillCadence(mobName, sessionT)
    if not mobName or type(mobName) ~= "string" or mobName == "" or IsSecretVal(mobName) then
        return nil
    end

    sessionT = sessionT or (self.GetSessionTimePlayed and self:GetSessionTimePlayed()) or 1
    if not self.mobLastKillTime then self.mobLastKillTime = {} end
    if not self.mobRecentIntervals then self.mobRecentIntervals = {} end

    if not self.mobRecentIntervals[mobName] then
        self.mobRecentIntervals[mobName] = {}
    end
    local intervals = self.mobRecentIntervals[mobName]

    local lastT = self.mobLastKillTime[mobName]
    if lastT then
        local dt = sessionT - lastT
        if dt >= 5 and dt <= 180 then
            table.insert(intervals, dt)
            if #intervals > 5 then
                table.remove(intervals, 1)
            end
        end
    end

    self.mobLastKillTime[mobName] = sessionT

    if #intervals > 0 then
        local copy = {}
        for i = 1, #intervals do copy[i] = intervals[i] end
        local med = ComputeMedian(copy)
        if med then return math.floor(med + 0.5) end
    end

    return nil
end

function P:GetEffectiveMobCadence(mobName, mobLevel)
    if not mobName or type(mobName) ~= "string" or mobName == "" or IsSecretVal(mobName) then
        return nil, nil
    end

    
    local nowSessionT = (self.GetSessionTimePlayed and self:GetSessionTimePlayed()) or 1
    local gains = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
        and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.gains

    if type(gains) == "table" and #gains > 0 then
        local cutoff = nowSessionT - 600
        local totalGains = 0
        local killCount = 0
        local uniqueMobs = {}
        local uniqueMobCount = 0
        local killTimes = {}

        for i = #gains, 1, -1 do
            local g = gains[i]
            if type(g) == "table" and type(g.t) == "number" then
                if g.t < cutoff then break end
                totalGains = totalGains + 1
                local src = g.src or (g.name and "kill" or "quest")
                if src == "kill" then
                    killCount = killCount + 1
                    table.insert(killTimes, g.t)
                    if type(g.name) == "string" and g.name ~= "" and not uniqueMobs[g.name] then
                        uniqueMobs[g.name] = true
                        uniqueMobCount = uniqueMobCount + 1
                    end
                end
            end
        end

        if killCount >= 4 and totalGains > 0 and (killCount / totalGains) >= 0.75
            and uniqueMobCount <= 4 and uniqueMobs[mobName]
        then
            table.sort(killTimes)
            local gaps = {}
            for i = 1, #killTimes - 1 do
                local gap = killTimes[i + 1] - killTimes[i]
                if gap >= 0 then table.insert(gaps, gap) end
            end
            local spotMedian = ComputeMedian(gaps)
            if spotMedian and spotMedian >= 5 and spotMedian <= 75 then
                return math.floor(spotMedian + 0.5), "spot"
            end
        end
    end

    
    if self.mobRecentIntervals and type(self.mobRecentIntervals[mobName]) == "table" and #self.mobRecentIntervals[mobName] > 0 then
        local intervals = self.mobRecentIntervals[mobName]
        local copy = {}
        for i = 1, #intervals do copy[i] = intervals[i] end
        local median = ComputeMedian(copy)
        if median then return math.floor(median + 0.5), "mob" end
    end

    
    local npcXP = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.npcXP
    if type(npcXP) == "table" then
        local rec = nil
        if mobLevel then
            if not XToLevel.npcXPIndex and XToLevel.BuildNpcXpIndex then
                XToLevel:BuildNpcXpIndex()
            end
            local key = mobName .. "\0" .. tostring(mobLevel)
            local idx = XToLevel.npcXPIndex and XToLevel.npcXPIndex[key]
            rec = idx and npcXP[idx]
        end
        if rec and rec.cadence and rec.cadence > 0 then
            return rec.cadence, "mob"
        end

        for i = #npcXP, 1, -1 do
            local r = npcXP[i]
            if r and r.name == mobName and r.cadence and r.cadence > 0 then
                if not mobLevel or r.level == mobLevel then
                    return r.cadence, "mob"
                end
            end
        end
        for i = #npcXP, 1, -1 do
            local r = npcXP[i]
            if r and r.name == mobName and r.cadence and r.cadence > 0 then
                return r.cadence, "mob"
            end
        end
    end

    return nil, nil
end

function P:GetEffectiveMobEfficiency(mobName, mobLevel, mobXP)
    if IsSecretVal(mobName) or IsSecretVal(mobXP) or (mobLevel and IsSecretVal(mobLevel)) then
        return nil, nil, nil
    end
    if type(mobName) ~= "string" or not mobXP or type(mobXP) ~= "number" or mobXP <= 0 then
        return nil, nil, nil
    end

    local cadence, srcType = self:GetEffectiveMobCadence(mobName, mobLevel)
    if not cadence or cadence <= 0 then
        return nil, nil, nil
    end

    local effectiveXPPerHour = math.floor((mobXP / cadence) * 3600)
    if effectiveXPPerHour <= 0 then
        return nil, nil, nil
    end

    local mode, _, _, xpPerHour = self:GetTimerData()
    local benchLabel = (mode == 2) and (L and L["vs level"] or "vs level") or (L and L["vs session"] or "vs session")
    local benchmarkRate = (type(xpPerHour) == "number" and xpPerHour > 0) and xpPerHour or nil

    local pctDiff = nil
    if benchmarkRate then
        pctDiff = math.floor((((effectiveXPPerHour - benchmarkRate) / benchmarkRate) * 100) + 0.5)
    else
        benchLabel = nil
    end

    return effectiveXPPerHour, pctDiff, benchLabel, srcType
end

function P:GetRealizedMobEfficiency(mobName, mobLevel, mobXP)
    return self:GetEffectiveMobEfficiency(mobName, mobLevel, mobXP)
end
