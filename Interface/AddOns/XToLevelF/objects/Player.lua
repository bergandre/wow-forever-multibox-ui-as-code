local _, addonTable = ...

local AUTO_WINDOW_SECONDS   = 600 
local AUTO_MAX_SAMPLES      = 10  
local AUTO_MIN_KILLS        = 4   
local AUTO_KILL_RATIO       = 0.75
local AUTO_MAX_UNIQUE_MOBS  = 4   
local AUTO_MAX_MEDIAN_GAP   = 75  
local AUTO_SESSION_WARMUP   = 900 
local AUTO_DWELL_SECONDS    = 60  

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

local function IsSecretVal(val)
    if not val then return false end
    if issecretvalue and issecretvalue(val) then return true end
    if XToLevel and XToLevel.IsSecret and XToLevel:IsSecret(val) then return true end
    if XToLevel and XToLevel.Lib and XToLevel.Lib.IsSecret and XToLevel.Lib:IsSecret(val) then return true end
    return false
end

local function IsValidPositiveNumber(val)
    if not val or type(val) ~= "number" then return false end
    if IsSecretVal(val) then return false end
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

	bgList = { },
	latestBgData = { totalXP = nil, objCount = nil, killCount = nil, xpPerObj = nil, xpPerKill = nil, otherXP = nil, },
	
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

	
	
	Initialize = function(self)
		self:SyncData()
        
		if self.level == self.maxLevel then
			self.isActive = false
		else
			self.isActive = true
		end
		
        self.killAverage = nil
		self.bgObjAverage = nil
        self.questAverage = nil

        self.maxLevel = self:GetMaxLevel();
		
		if XToLevel.db.profile.timer.enabled then
			self.timerHandler = XToLevel.timer:ScheduleRepeatingTimer(XToLevel.Player.TriggerTimerUpdate, self.xpPerSecTimeout)
		end

        
        
        self:InitializeActivityTracking()

        
        local tdata = XToLevel.db.char.data.timer
        if tdata.start and tdata.start < 1000000000 then
            tdata.start = time()
            tdata.lastUnpausedTime = time()
            tdata.lastUpdated = time()
            tdata.timePlayed_accumulated = 0
            tdata.total = 0
            if XToLevel.db.profile.general.showDebug then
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
                restedXPConsumed = 0,
                maxPartySize = 0,
                lastPartyStateChange = time(),
                wasInParty = (IsInGroup and IsInGroup()) or false,
                lastGroupSize = 1,

                
                zones = {},
                zoneOrder = 0,
                primaryZone = nil,
                lastZone = self:GetCurrentZoneName(),
                lastZoneTime = time(),
                deaths = {},
                corpseWalkTime = 0,
                pendingDeath = nil,
                deathStartTimestamp = nil,
                ghostStartTimestamp = nil,
                lowestHpPct = 100,
                lowestHpDetails = nil,
                goldAtStart = GetMoney() or 0,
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
            if type(ld.goldAtStart) ~= "number" then ld.goldAtStart = GetMoney() or 0 end
            if type(ld.combatTime) ~= "number" then ld.combatTime = 0 end
            if type(ld.movementTime) ~= "number" then ld.movementTime = 0 end
            if type(ld.oocMovementTime) ~= "number" then ld.oocMovementTime = 0 end
            if type(ld.idleTime) ~= "number" then ld.idleTime = 0 end
            if type(ld.unknownTime) ~= "number" then ld.unknownTime = 0 end
        end
        XToLevel.db.char.data.levelData.lastPartyStateChange = time()

        
        self:UpdateCompletedQuestXP()
	end,

    
    
    
    
    
    
    
    
    
    
    GetCurrentZoneName = function(self)
        local z = ""
        if GetRealZoneText then
            local ok, val = pcall(GetRealZoneText)
            if ok and type(val) == "string" then z = val end
        end
        if z == "" and GetZoneText then
            local ok, val = pcall(GetZoneText)
            if ok and type(val) == "string" then z = val end
        end
        
        if XToLevel.Lib and XToLevel.Lib.SanitizeText then
            z = XToLevel.Lib:SanitizeText(z)
        end
        if type(z) ~= "string" or z == "" then return "Unknown" end
        return z
    end,

    
    
    
    
    GetCurrentMapID = function(self)
        if C_Map and C_Map.GetBestMapForUnit then
            local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
            if ok and type(mapID) == "number" then return mapID end
        end
        return nil
    end,

    
    
    
    GetOrCreateZoneEntry = function(self, ld, zoneName)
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
    end,

    
    
    
    
    RecordZoneDeath = function(self, zoneName)
        local ld = XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        if not ld then return end
        local entry = self:GetOrCreateZoneEntry(ld, zoneName)
        entry.deaths = (entry.deaths or 0) + 1
    end,

    GetMaxLevel = function(self)
        if GetMaxPlayerLevel then
            return GetMaxPlayerLevel()
        end
        local exp = GetAccountExpansionLevel and GetAccountExpansionLevel() or 0
        if exp == 0 then
            return 60
        else
            return (60 + (10 * exp))
        end
    end,

    IsMaxLevel = function(self)
        local cur = (UnitLevel and UnitLevel("player")) or self.level or 1
        local maxL = (self.GetMaxLevel and self:GetMaxLevel()) or 60
        return (maxL and cur >= maxL) or false
    end,
    
    GetClass = function(self)
    	if self.class == nil then
    		local playerClass, englishClass = UnitClass("player");
    		self.class = englishClass
    	end
    	return self.class
    end,

    
    
    
    
    
    
    
    
    
    
    
    
    GetPBClass = function(self)
        local cached = self.pbClass
        if cached ~= nil then return cached end
        local ok, locClass, engClass = pcall(UnitClass, "player")
        local class = (ok and type(engClass) == "string" and engClass ~= "" and engClass)
            or (self.class and type(self.class) == "string" and self.class ~= "" and self.class)
            or (ok and type(locClass) == "string" and locClass ~= "" and locClass)
        if type(class) == "string" and class ~= "" then
            
            
            
            
            
            self.pbClass = class:upper()
        else
            self.pbClass = "UNKNOWN"
        end
        return self.pbClass
    end,
	
	CreateBgDataArray = function(self)
		return { inProgress = false, level = nil, name = nil, totalXP = 0, objTotal = 0, objCount = 0, killCount = 0, killTotal = 0, objMinorTotal = 0, objMinorCount = 0, }
	end,
	
	CreateDungeonDataArray = function(self)
        return { inProgress = false, level = nil, name = nil, totalXP = 0, killCount = 0, killTotal = 0, rested = 0, }
    end,

    
    SyncData = function(self)
        self.level = UnitLevel("player")
        self.currentXP = UnitXP("player") or 0
        self.maxXP = UnitXPMax("player") or 1
        local rested = GetXPExhaustion() or 0
        if IsSecretVal(rested) then
            self.restedXP = 0
        else
            self.restedXP = rested / 2
        end

        if self.wasRested == nil then
            self.wasRested = (self.restedXP ~= nil and not IsSecretVal(self.restedXP) and self.restedXP > 0)
        end

        local debug = XToLevel.db and XToLevel.db.profile.general.showDebug
        if debug then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] SyncData -> Lvl: "..tostring(self.level).." XP: "..tostring(self.currentXP).."/"..tostring(self.maxXP).."|r")
        end

		self.lastSync = time() 
    end,

	GetAverageKillXP = function (self)
        local debug = XToLevel.db and XToLevel.db.profile.general.showDebug

		if self.killAverage == nil then
			if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.killList and (# XToLevel.db.char.data.killList > 0) then
				local total = 0
				local maxUsed = # XToLevel.db.char.data.killList
				local playerKillListLength = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.playerKillListLength) or 10
				if type(playerKillListLength) ~= "number" or playerKillListLength <= 0 then
					playerKillListLength = 10
				end
				if maxUsed > playerKillListLength then
					maxUsed = playerKillListLength
				end
				for index, value in ipairs(XToLevel.db.char.data.killList) do
					if index > maxUsed then break; end
					total = total + value.xp
				end
				if total > 0 and maxUsed > 0 then
					self.killAverage = (total / maxUsed);
				else
					self.killAverage = XToLevel.Lib:MobXP()
				end
			else
				self.killAverage = XToLevel.Lib:MobXP()
			end
		end

        if debug then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] GetAvgKillXP returned: " .. tostring(self.killAverage) .. " (List Size: " .. tostring(#XToLevel.db.char.data.killList) .. ")|r")
        end

        local mult = XToLevel.Lib:GetXpRateModifier()
        return (self.killAverage or 0) * mult
	end,

    GetAverageKillsRemaining = function (self)
        local avgXP = self:GetAverageKillXP()
		if avgXP > 0 then
            return self:GetKillsRequired(avgXP)
		else
			return -1
		end
	end,

    GetKillsRequired = function(self, xp)
        if xp and xp > 0 then
            local xpRemaining = (self.maxXP or 1) - (self.currentXP or 0)
            if xpRemaining < 0 then xpRemaining = 0 end
            
            local xpRested = self:IsRested()
            if xpRested then
                if((xpRemaining / 2) > xpRested) then
                    xpRemaining = xpRemaining - xpRested
                else
                    xpRemaining = xpRemaining / 2
                end
            end
            
            local req = ceil(xpRemaining / xp)
            return req
        else
            return -1
        end
    end,
	
	UpdateTimePlayed = function(self, total, level)
		if issecretvalue and (issecretvalue(total) or issecretvalue(level)) then
			return
		end
		if type(total) ~= "number" or type(level) ~= "number" or total ~= total or level ~= level then
			return
		end
		if total <= 0 or level < 0 then
			return
		end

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
	end,

	GetTimePlayed = function(self)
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
	end,

	ResetLevelTimePlayed = function(self)
		self.timePlayedLevel = 0
		self.timePlayedDisplayedLevel = 0
		self.timePlayedLevelServerTime = (GetTime and GetTime()) or (time and time()) or 0
		self.timePlayedUpdated = (time and time()) or self.timePlayedLevelServerTime
	end,
	
	RecordSpeedrunSplit = function(self, totalTime, levelTime, level)
	    
	    
	    
	    
	    
	    
	    
	    
	    local Config = XToLevel.Config
	    local class = self:GetPBClass()
	    local timeToLevel = totalTime - levelTime

	    local entry = (Config and Config.GetPersonalBest)
	        and Config:GetPersonalBest(class, level) or nil
	    local currentPB = entry and entry.cumulativeBest or nil
	    local delta = nil

	    if currentPB then
	        delta = timeToLevel - currentPB
	    else
	        delta = 0
	    end

	    local cumSolo = 0
	    local cumParty = 0
	    local ld = self.GetLevelData and self:GetLevelData()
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

	    local wrote = ((Config and Config.SetPersonalBest)
	        and Config:SetPersonalBest(class, level, "cumulativeBest", timeToLevel, false, cumSolo, cumParty)) or false

	    return delta
	end,

    
    completedQuestXP = 0,
    completedQuests = {},

    GetCompletedQuestXP = function(self, forceScan)
        if not forceScan and self.completedQuestXP ~= nil then
            return self.completedQuestXP, (self.completedQuests or {})
        end
        return self:UpdateCompletedQuestXP()
    end,

    UpdateCompletedQuestXP = function(self)
        local totalXP = 0
        local quests = {}

        local function isQuestReady(info, questID)
            if C_QuestLog and questID then
                if C_QuestLog.ReadyForTurnIn then
                    local ok, ready = pcall(C_QuestLog.ReadyForTurnIn, questID)
                    if ok and ready and not (issecretvalue and issecretvalue(ready)) then return true end
                end
                if C_QuestLog.IsComplete then
                    local ok, complete = pcall(C_QuestLog.IsComplete, questID)
                    if ok and complete and not (issecretvalue and issecretvalue(complete)) then return true end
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
                    if ok and type(rxp) == "number" and not (issecretvalue and issecretvalue(rxp)) and rxp > 0 then
                        return rxp
                    end
                end
                if C_QuestLog and C_QuestLog.GetQuestLogRewardXP then
                    local ok, rxp = pcall(C_QuestLog.GetQuestLogRewardXP, questID)
                    if ok and type(rxp) == "number" and not (issecretvalue and issecretvalue(rxp)) and rxp > 0 then
                        return rxp
                    end
                end
                if GetQuestLogRewardXP then
                    local ok, rxp = pcall(GetQuestLogRewardXP, questID)
                    if ok and type(rxp) == "number" and not (issecretvalue and issecretvalue(rxp)) and rxp > 0 then
                        return rxp
                    end
                end
            end
            if index and GetQuestLogRewardXP then
                local ok, rxp = pcall(GetQuestLogRewardXP, index)
                if ok and type(rxp) == "number" and not (issecretvalue and issecretvalue(rxp)) and rxp > 0 then
                    return rxp
                end
            end
            return 0
        end

        if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
            local okNum, num = pcall(C_QuestLog.GetNumQuestLogEntries)
            if okNum and type(num) == "number" and not (issecretvalue and issecretvalue(num)) then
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
            if okNum and type(num) == "number" and not (issecretvalue and issecretvalue(num)) then
                local currentHeader = nil
                for i = 1, num do
                    local okTitle, title, level, questTag, isHeader, isCollapsed, complete, isDaily, questID = pcall(GetQuestLogTitle, i)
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
    end,

    IsQuestInCurrentZone = function(self, quest)
        if not quest then return false end
        local curZone = (self.GetCurrentZoneName and self:GetCurrentZoneName()) or ""
        if issecretvalue and (issecretvalue(curZone) or issecretvalue(quest.zone)) then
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
    end,

    GetSortedCompletedQuests = function(self)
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
    end,

    isReadyToDing = false,

    CheckReadyToDing = function(self)
        local lvl = (UnitLevel and UnitLevel("player")) or self.level or 1
        local maxLevel = (self.GetMaxLevel and self:GetMaxLevel()) or 60
        if lvl >= maxLevel then
            self.isReadyToDing = false
            return false
        end

        local curXP = (UnitXP and UnitXP("player")) or self.currentXP or 0
        local maxXP = (UnitXPMax and UnitXPMax("player")) or self.maxXP or 1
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
    end,

    ResetReadyToDing = function(self)
        self.isReadyToDing = false
    end,

    GetPBProgress = function(self)
        local lvl = self.level or (UnitLevel and UnitLevel("player")) or 1
        local class = self:GetPBClass()
        local Config = XToLevel.Config
        local entry = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl) or nil
        local levelPB = entry and entry.levelBest or nil

        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        local activeTime = (ld and ((ld.soloTime or 0) + (ld and ld.partyTime or 0))) or 0
        if activeTime <= 0 and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer then
            activeTime = XToLevel.db.char.data.timer.timePlayed_accumulated or 0
        end

        if levelPB and levelPB > 0 then
            local pct = math.min(1.0, math.max(0.0, activeTime / levelPB))
            return pct, levelPB, activeTime
        end
        return nil, nil, activeTime
    end,

    GetPBCProgress = function(self)
        local lvl = self.level or (UnitLevel and UnitLevel("player")) or 1
        local class = self:GetPBClass()
        local Config = XToLevel.Config
        local entryCurr = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl) or nil
        local entryNext = (Config and Config.GetPersonalBest) and Config:GetPersonalBest(class, lvl + 1) or nil

        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        local activeTime = (ld and ((ld.soloTime or 0) + (ld and ld.partyTime or 0))) or 0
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
    end,

    GetPBSoloRatio = function(self, lvl)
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

        
        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        if ld and type(ld.soloTime) == "number" and type(ld.partyTime) == "number" and (ld.soloTime + ld.partyTime) > 0 then
            local r = ld.soloTime / (ld.soloTime + ld.partyTime)
            return r, 1 - r
        end

        return 1.0, 0.0
    end,

    GetPBCSoloRatio = function(self, lvl)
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
    end,

	
	
    
    
    
    
    GetActivityNow = function(self)
        if GetTimePreciseSec then
            return GetTimePreciseSec()
        end
        return GetTime and GetTime() or 0
    end,

    GetCurrentMovementState = function(self)
        if not GetUnitSpeed then return nil end
        if C_Secrets and C_Secrets.ShouldUnitStatsBeSecret and C_Secrets.ShouldUnitStatsBeSecret() then
            return nil
        end
        local ok, speed = pcall(GetUnitSpeed, "player")
        if not ok or type(speed) ~= "number" or XToLevel.Lib:IsSecret(speed) then
            return nil
        end
        return speed > 0
    end,

    InitializeActivityTracking = function(self)
        local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
        if not tdata then return end

        self.activity = self.activity or {}
        local now = self:GetActivityNow()
        self.activity.lastAt = now
        self.activity.reconcileLastAt = now
        self.activity.combat = UnitAffectingCombat and UnitAffectingCombat("player") or false

        
        
        self.activity.moving = self:GetCurrentMovementState()
    end,

    AccumulateActivity = function(self, now)
        local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        if not tdata then return 0 end

        self.activity = self.activity or {}
        local lastAt = self.activity.lastAt
        self.activity.lastAt = now
        if not lastAt then return 0 end

        local dt = now - lastAt
        if dt <= 0 then return 0 end
        if dt > 30 then
            
            
            return 0
        end

        if tdata.paused or not (XToLevel.db.profile.timer.enabled) then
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

        return dt
    end,

    SetActivityState = function(self, state, value)
        local now = self:GetActivityNow()
        self:AccumulateActivity(now)
        self.activity = self.activity or {}
        self.activity[state] = value
        self.activity.lastAt = now

        if state == "combat" and value == true then
            self:MarkActivity(now)
        elseif state == "moving" and value == true then
            self:MarkActivity(now)
        end
    end,

    MarkActivity = function(self, now)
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
    end,

    PauseActivity = function(self, autoPaused)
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
        tdata.autoPaused = autoPaused == true
        self.activity = self.activity or {}
        self.activity.lastAt = nowPrecise
    end,

    ResumeActivity = function(self)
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
    end,

    SubtractActivityTime = function(self, seconds)
        if seconds <= 0 then return end
        local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        if not tdata then return end

        local function subtractField(tableRef, field)
            if type(tableRef) ~= "table" then return 0 end
            local amount = math.min(seconds, math.max(0, tableRef[field] or 0))
            tableRef[field] = (tableRef[field] or 0) - amount
            return amount
        end

        local removed = subtractField(tdata, "idleTime_accumulated")
        if removed < seconds then removed = removed + subtractField(tdata, "unknownTime_accumulated") end
        if ld then
            local toRemove = removed
            if toRemove > 0 then
                local levelRemoved = subtractField(ld, "idleTime")
                if levelRemoved < toRemove then levelRemoved = levelRemoved + subtractField(ld, "unknownTime") end
            end
        end
    end,

    ResetActivityCounters = function(self, scope)
        local tdata = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer
        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
        local now = self:GetActivityNow()

        if scope == "session" or scope == "both" then
            if tdata then
                tdata.combatTime_accumulated = 0
                tdata.movementTime_accumulated = 0
                tdata.oocMovementTime_accumulated = 0
                tdata.idleTime_accumulated = 0
                tdata.unknownTime_accumulated = 0
            end
        end

        if scope == "level" or scope == "both" then
            if ld then
                ld.combatTime = 0
                ld.movementTime = 0
                ld.oocMovementTime = 0
                ld.idleTime = 0
                ld.unknownTime = 0
            end
        end

        self.activity = self.activity or {}
        self.activity.lastAt = now
        self.activity.reconcileLastAt = now
        self.activity.combat = UnitAffectingCombat and UnitAffectingCombat("player") or false
        self.activity.moving = self:GetCurrentMovementState()
    end,

    ReconcileActivityState = function(self)
        self.activity = self.activity or {}
        local combat = UnitAffectingCombat and UnitAffectingCombat("player") or false
        if combat ~= self.activity.combat then
            self:SetActivityState("combat", combat)
        end

        local moving = self:GetCurrentMovementState()
        if moving ~= nil and moving ~= self.activity.moving then
            self:SetActivityState("moving", moving)
        end
    end,

    TriggerTimerUpdate = function(self)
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
    end,

    RecordSnapshot = function(self, force)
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
    end,

    
    
    
    
    
    
    
    
    
    
    
    
    
    TrimGains = function(self)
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
            
            
            if type(gain) == "table"
                and type(gain.t) == "number"
                and gain.t >= keepFrom then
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
    end,

	UpdateTimer = function(self)
		local pTime = XToLevel.ProfileStart and XToLevel:ProfileStart()
		self = XToLevel.Player
		self.lastXpPerHourUpdate = time()
		
		local mode, timeToLevel, timePlayed, xpPerHour, totalXP = self:GetTimerData()
		
		if timeToLevel and timeToLevel > 0 then
			XToLevel.Average:UpdateTimer(timeToLevel)
		else
			XToLevel.Average:UpdateTimer(nil)
		end
		
		XToLevel.LDB:UpdateTimer(timeToLevel, true)
		if pTime then XToLevel:ProfileStop("Player:UpdateTimer", pTime) end
	end,
	
    ToggleTimerPause = function(self)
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
    end,

	GetSessionTimePlayed = function(self)
        local tdata = XToLevel.db.char.data.timer
        local timePlayed = tdata.timePlayed_accumulated or 0
        if not tdata.paused and type(tdata.lastUnpausedTime) == "number" then
            timePlayed = timePlayed + (time() - tdata.lastUnpausedTime)
        end
        return timePlayed
    end,

    
    
    
    
    
    GetLevelTimePlayed = function(self)
        local ld = XToLevel.db.char.data.levelData
        if not ld then return 1 end
        local t = (ld.soloTime or 0) + (ld.partyTime or 0)
        return math.max(1, t)
    end,

    
    
    
    
    
    
    SyncLevelTime = function(self)
        self:UpdatePartyState()
        return self:GetLevelTimePlayed()
    end,
    
    ResetAutoTimerState = function(self)
        self.autoTimerState = {
            resolvedMode   = 1,
            candidateMode  = 1,
            candidateSince = 0,
            reason         = "Default (Session)",
        }
    end,

    ClassifyAutoTimerCandidate = function(self, nowSessionT)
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
    end,

    
    GetEffectiveTimerMode = function(self)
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
    end,

    
    GetTimerModeDisplayName = function(self)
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
    end,
    
	GetTimerData = function(self)
		local mode, timeToLevel, timePlayed, xpPerHour, totalXP, xpPerSecond
		local currentMode = (self.GetEffectiveTimerMode and self:GetEffectiveTimerMode()) or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.mode) or 4
		
		if currentMode == 3 then
			local killRangeTime, killRangeXp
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
                
                local isSeparate = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.separateSmoothing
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
                                    local isKill = (gain.src == "kill") or (gain.type == "Kill")
                                    if isKill then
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
                            if type(gain) == "table" and ((gain.src == "kill") or (gain.type == "Kill")) then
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
                    else
                        killXpPerSec = 0
                    end
                    
                    
                    local qsm = XToLevel.db.profile.timer.questSmoothingMethod or 1
                    local questXpPerSec = 0
                    
                    if qsm == 1 then
                        
                        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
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
                                    local isQuest = (gain.src == "quest") or (gain.type == "Quest")
                                    if isQuest then
                                        recentQuestXp = recentQuestXp + (gain.xp or 0)
                                    end
                                else
                                    break
                                end
                            end
                        end
                        questXpPerSec = recentQuestXp / math.max(qwin, timePlayed)
                    end
                    
                    self.lastKillXpPerSec = killXpPerSec
                    self.lastQuestXpPerSec = questXpPerSec
                    xpPerSecond = killXpPerSec + questXpPerSec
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
				timePlayed = levelPlayed or (self.timePlayedLevel + (time() - self.timePlayedUpdated))
				totalXP = self.currentXP
				if timePlayed < 1 then timePlayed = 1 end
				xpPerSecond = (totalXP or 0) / timePlayed
				if xpPerSecond > 0 then
					mode = 2
                    if isSeparate then
                        local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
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
			timeToLevel = (self.maxXP - self.currentXP) / xpPerSecond
		else
			mode, timeToLevel, timePlayed, xpPerHour, totalXP = nil, 0, 0, nil, nil
            self.lastKillXpPerSec = 0
            self.lastQuestXpPerSec = 0
		end

		return mode, timeToLevel, timePlayed, xpPerHour, totalXP
	end,

	GetKillRangeTimerData = function(self)
		local killsToScan = XToLevel.db.profile.averageDisplay.playerKillListLength
		if #XToLevel.db.char.data.killList < 2 or #XToLevel.db.char.data.killList < killsToScan then
			return nil 
		end

		local totalXP = 0
		local firstTime, lastTime

		for i = 1, killsToScan do
			local killData = XToLevel.db.char.data.killList[i]
			if killData and killData.xp and killData.time then
				totalXP = totalXP + killData.xp
				if i == 1 then
					lastTime = killData.time
				end
				if i == killsToScan then
					firstTime = killData.time
				end
			else
				return nil
			end
		end

		local duration = lastTime - firstTime
		if duration <= 0 then return nil end

		local xpPerSecond = totalXP / duration
		return duration, totalXP, xpPerSecond
	end,
    
	GetSessionXPPerHour = function(self)
		if type(XToLevel.db.char.data.timer.start) ~= "number" then return 0, 0, 0 end
		
        local mode, timeToLevel, timePlayed, xpPerHour, totalXP = self:GetTimerData()
        local smoothedTotalPH = xpPerHour or 0
		
        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.separateSmoothing then
            local killsPH = math.floor((self.lastKillXpPerSec or 0) * 3600 + 0.5)
            local questsPH = math.floor((self.lastQuestXpPerSec or 0) * 3600 + 0.5)
            return math.floor(smoothedTotalPH + 0.5), killsPH, questsPH
        else
            local sessXP = self.sessionXP or { total=0, kills=0, quests=0, tradeskill=0 }
            local tot = sessXP.total
            local k_r = tot > 0 and (sessXP.kills / tot) or 0
            local q_r = tot > 0 and (sessXP.quests / tot) or 0

            local killsPH = smoothedTotalPH * k_r
            local questsPH = smoothedTotalPH * q_r
            
            return math.floor(smoothedTotalPH), math.floor(killsPH), math.floor(questsPH)
        end
	end,
    
    GetUnrestedXP = function(self, totalXP)
		if totalXP == nil then
			totalXP = self.maxXP - self.currentXP
		end
        local killXP = totalXP
        if self.restedXP > 0 then
            if self.restedXP > totalXP / 2 then
                killXP = totalXP / 2
            else
                killXP = totalXP - self.restedXP
            end
        end
        return killXP
    end,

    
    
    
    
    
    GetSpotCadence = function(self, window)
        window = window or (XToLevel and XToLevel.AUTO_WINDOW_SECONDS) or 600
        local nowSessionT = (self.GetSessionTimePlayed and self:GetSessionTimePlayed()) or 0
        local gains = (XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
            and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.gains)
        if type(gains) ~= "table" or #gains == 0 then
            return nil, 0
        end

        local cutoff = nowSessionT - window
        local killTimes = {}
        local killCount = 0
        for i = #gains, 1, -1 do
            local g = gains[i]
            if type(g) == "table" and type(g.t) == "number" then
                if g.t < cutoff then
                    break
                end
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

        local median = ComputeMedian(gaps)
        return median, killCount
    end,

    GetCampCadence = function(self, window)
        return self:GetSpotCadence(window)
    end,

    
    
    
    
    GetRestedDepletionForecast = function(self)
        if IsSecretVal(self.level) then
            return nil
        end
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
        if not IsValidPositiveNumber(avgKillXP) and XToLevel.Lib and XToLevel.Lib.EstimateMobXP then
            avgKillXP = XToLevel.Lib:EstimateMobXP(self.level or 1, self.level or 1) or 0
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
                local spotMedian, spotCount = (self.GetSpotCadence and self:GetSpotCadence(XToLevel.AUTO_WINDOW_SECONDS or 600))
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
            local _, killXpPH, _ = self:GetSessionXPPerHour()
            if IsValidPositiveNumber(killXpPH) then
                
                burnRatePerHour = math.floor(killXpPH / 2)
                if IsValidPositiveNumber(burnRatePerHour) then
                    secondsRemaining = math.floor((restedXP / burnRatePerHour) * 3600)
                end
            end
        end

        
        if not IsValidPositiveNumber(secondsRemaining) then
            secondsRemaining = nil
        end
        if not IsValidPositiveNumber(burnRatePerHour) then
            burnRatePerHour = nil
        end
        if not IsValidPositiveNumber(killsRemaining) then
            killsRemaining = nil
        end

        return {
            restedXP = restedXP,
            killsRemaining = killsRemaining,
            secondsRemaining = secondsRemaining,
            burnRatePerHour = burnRatePerHour,
        }
    end,

    
    
    
    CheckRestedExhaustionTransition = function(self)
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
    end,
	
	AddKill = function(self, xpGained, mobName)
        self.currentXP = self.currentXP + xpGained
        self:RecordLevelXP(xpGained, "kill")
        
        self.sessionXP.kills = self.sessionXP.kills + xpGained
        self.sessionXP.total = self.sessionXP.total + xpGained
        
        local killXP = self:GetUnrestedXP(xpGained)
        
        local restedConsumed = xpGained - killXP
        if restedConsumed > 0 then
            local ld = XToLevel.db.char.data.levelData
            ld.restedXPConsumed = (ld.restedXPConsumed or 0) + restedConsumed
        end
    
		self.killAverage = nil
        table.insert(XToLevel.db.char.data.killList, 1, {mob=mobName, xp=killXP, time=time()})
		if(# XToLevel.db.char.data.killList > self.killListLength) then
			table.remove(XToLevel.db.char.data.killList)
		end

        if not self.lastSnapshotTime or (self:GetLevelTimePlayed() - self.lastSnapshotTime >= 30) then
            self:RecordSnapshot(false)
        end

        return killXP
	end,

	
	
	
	
	
	
	RecordMobKillCadence = function(self, mobName, sessionT)
		if not mobName or type(mobName) ~= "string" or mobName == "" then
			return nil
		end
		if (issecretvalue and issecretvalue(mobName)) or (XToLevel and XToLevel.IsSecret and XToLevel:IsSecret(mobName)) then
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
			for i = 1, #intervals do
				copy[i] = intervals[i]
			end
			local med = ComputeMedian(copy)
			if med then
				return math.floor(med + 0.5)
			end
		end

		return nil
	end,

	
	
	
	
	
	
	
	
	
	
	GetEffectiveMobCadence = function(self, mobName, mobLevel)
		if not mobName or type(mobName) ~= "string" or mobName == "" then
			return nil, nil
		end
		if (issecretvalue and issecretvalue(mobName)) or (XToLevel and XToLevel.IsSecret and XToLevel:IsSecret(mobName)) then
			return nil, nil
		end

		
		local nowSessionT = (self.GetSessionTimePlayed and self:GetSessionTimePlayed()) or 1
		local gains = (XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
			and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.gains)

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
					if g.t < cutoff then
						break
					end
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

			if killCount >= 4
				and totalGains > 0
				and (killCount / totalGains) >= 0.75
				and uniqueMobCount <= 4
				and uniqueMobs[mobName]
			then
				table.sort(killTimes)
				local gaps = {}
				for i = 1, #killTimes - 1 do
					local gap = killTimes[i + 1] - killTimes[i]
					if gap >= 0 then
						table.insert(gaps, gap)
					end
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
			for i = 1, #intervals do
				copy[i] = intervals[i]
			end
			local median = ComputeMedian(copy)
			if median then
				return math.floor(median + 0.5), "mob"
			end
		end

		
		local npcXP = (XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.npcXP)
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
	end,

	
	
	
	
	
	
	
	
	
	
	
	
	GetEffectiveMobEfficiency = function(self, mobName, mobLevel, mobXP)
		if (issecretvalue and (issecretvalue(mobName) or issecretvalue(mobXP) or (mobLevel and issecretvalue(mobLevel))))
			or (XToLevel and XToLevel.IsSecret and (XToLevel:IsSecret(mobName) or XToLevel:IsSecret(mobXP) or (mobLevel and XToLevel:IsSecret(mobLevel)))) then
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
	end,

	
	GetRealizedMobEfficiency = function(self, mobName, mobLevel, mobXP)
		return self:GetEffectiveMobEfficiency(mobName, mobLevel, mobXP)
	end,
	
	AddQuest = function (self, xpGained)
		self.questAverage = nil
		self.currentXP = self.currentXP + xpGained
        self:RecordLevelXP(xpGained, "quest")
        
        self.sessionXP.quests = self.sessionXP.quests + xpGained
        self.sessionXP.total = self.sessionXP.total + xpGained
        
        table.insert(XToLevel.db.char.data.questList, 1, xpGained)
		if(# XToLevel.db.char.data.questList > self.questListLength) then
			table.remove(XToLevel.db.char.data.questList)
		end

        self:RecordSnapshot(true)
	end,
	
	AddTradeskillXP = function(self, xpGained)
		self.currentXP = self.currentXP + xpGained
		self:RecordLevelXP(xpGained, "tradeskill") 
		
		if self.sessionXP then
			self.sessionXP.tradeskill = (self.sessionXP.tradeskill or 0) + xpGained
		end

        self:RecordSnapshot(true)
		
		local unrestedXP = self:GetUnrestedXP(xpGained)
		return unrestedXP
	end,
	
	BattlegroundStart = function(self, bgName)
		if not (XToLevel.db and XToLevel.db.char and XToLevel.db.char.data) then return false end
		if not XToLevel.db.char.data.bgList then XToLevel.db.char.data.bgList = {} end
		if not bgName or bgName == false or bgName == "" then
			bgName = (XToLevel.Lib and XToLevel.Lib.GetCurrentBattlegroundName and XToLevel.Lib:GetCurrentBattlegroundName()) or (GetRealZoneText and GetRealZoneText()) or "Battleground"
		end
		if (# XToLevel.db.char.data.bgList) > 0 and XToLevel.db.char.data.bgList[1].inProgress == true then
			console:log("Attempted to start a BG while another one is in progress.")
			return false
		else
			local bgDataArray = self:CreateBgDataArray();
			table.insert(XToLevel.db.char.data.bgList, 1, bgDataArray)
			if(# XToLevel.db.char.data.bgList > self.bgListLength) then
				table.remove(XToLevel.db.char.data.bgList)
			end
			XToLevel.db.char.data.bgList[1].inProgress = true
			XToLevel.db.char.data.bgList[1].name = bgName
			XToLevel.db.char.data.bgList[1].level = self.level
			console:log("BG Started! (" .. tostring(bgName) .. ")")
			return true
		end
	end,
	
	BattlegroundEnd = function(self)
		local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
		if bgList and #bgList > 0 and bgList[1].inProgress == true then
			bgList[1].inProgress = false
			local bgName = bgList[1].name
			if not bgName or bgName == false or bgName == "" then
				bgName = (XToLevel.Lib and XToLevel.Lib.GetCurrentBattlegroundName and XToLevel.Lib:GetCurrentBattlegroundName()) or (GetRealZoneText and GetRealZoneText()) or "Battleground"
				bgList[1].name = bgName
			end
			console:log("BG Ended! (" .. tostring(bgName)  .. ")")
			
			self.bgAverage = nil
            self.bgObjAverage = nil
			
			local totalXP = bgList[1].totalXP or 0
			if totalXP == 0 then
				table.remove(bgList, 1)
				console:log("BG ended without any honor gain. Disregarding it.)")
				return false
			else
				self:RecordLevelXP(totalXP, "battleground")
				self:RecordEvent("Battleground", bgName, totalXP)
                return true
			end
		else
			console:log("Attempted to end a BG before one was started.")
			return false
		end
	end,
	
	IsBattlegroundInProgress = function(self)
		local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
		if bgList and #bgList > 0 then
			return bgList[1].inProgress
		else
			return false
		end
	end,
	
    AddBattlegroundObjective = function(self, xpGained)
        if XToLevel.db.char.data.bgList[1].inProgress then
            if xpGained > XToLevel.Lib:GetBGObjectiveMinXP() then
                self.bgObjAverage = nil
                XToLevel.db.char.data.bgList[1].totalXP = XToLevel.db.char.data.bgList[1].totalXP + xpGained
                XToLevel.db.char.data.bgList[1].objTotal = XToLevel.db.char.data.bgList[1].objTotal + xpGained
                XToLevel.db.char.data.bgList[1].objCount = XToLevel.db.char.data.bgList[1].objCount + 1
                return true
            else
                return self:AddBattlegroundKill(xpGained, 'Unknown')
            end
        else
            console:log("Attempt to add a BG objective without starting a BG.")
            return false
        end
    end,
    
    AddBattlegroundKill = function(self, xpGained, name)
        if XToLevel.db.char.data.bgList[1].inProgress then
            XToLevel.db.char.data.bgList[1].totalXP = XToLevel.db.char.data.bgList[1].totalXP + xpGained
            XToLevel.db.char.data.bgList[1].killCount = XToLevel.db.char.data.bgList[1].killCount + 1
            XToLevel.db.char.data.bgList[1].killTotal = XToLevel.db.char.data.bgList[1].killTotal + xpGained
        else
            console:log("Attempt to add a BG kill without starting a BG.")
        end
    end,
    
    DungeonStart = function(self)
        if self.isActive and not self:IsDungeonInProgress() then
	        local dungeonName = GetRealZoneText()
            local dungeonDataArray = self:CreateDungeonDataArray()
            table.insert(XToLevel.db.char.data.dungeonList, 1, dungeonDataArray)
            if(# XToLevel.db.char.data.dungeonList > self.dungeonListLength) then
                table.remove(XToLevel.db.char.data.dungeonList)
            end
            
            XToLevel.db.char.data.dungeonList[1].inProgress = true
            XToLevel.db.char.data.dungeonList[1].name = dungeonName or false
            XToLevel.db.char.data.dungeonList[1].level = self.level
            console:log("Dungeon Started! (" .. tostring(XToLevel.db.char.data.dungeonList[1].name) .. ")")
            return true
	    else
	        console:log("Attempt to start a dungeon failed. Player either not active or already in a dungeon.")
	        return false
	    end
    end,
    
    DungeonEnd = function(self)
        if XToLevel.db.char.data.dungeonList[1].inProgress == true then
            XToLevel.db.char.data.dungeonList[1].inProgress = false
            self:UpdateDungeonName()
            console:log("Dungeon Ended! (" .. tostring(XToLevel.db.char.data.dungeonList[1].name)  .. ")")
            
            self.dungeonAverage = nil
                      
            if XToLevel.db.char.data.dungeonList[1].totalXP == 0 then
                table.remove(XToLevel.db.char.data.dungeonList, 1)
                console:log("Dungeon ended without any XP gain. Disregarding it.)")
                return false
            else
                console:log("Dungeon ended successfully")
                return true
            end
        else
            console:log("Attempted to end a Dungeon before one was started.")
            return false
        end
    end,
    
    IsDungeonInProgress = function(self)
        if # XToLevel.db.char.data.dungeonList > 0 then
            return XToLevel.db.char.data.dungeonList[1].inProgress
        else
            return false
        end
    end,
    
    UpdateDungeonName = function(self)
        local inInstance, type = IsInInstance()
        if self:IsDungeonInProgress() and inInstance and type == "party" then
            local zoneName = GetRealZoneText()
            if XToLevel.db.char.data.dungeonList[1].name ~= zoneName then
                XToLevel.db.char.data.dungeonList[1].name = zoneName
                console:log("Dungeon name updated (" .. tostring(zoneName) ..")")
                return true
            else
                return false
            end
        else
            return false
        end
    end,

    AddDungeonKill = function(self, xpGained, name, rested)
        if self:IsDungeonInProgress() then
            self:RecordLevelXP(xpGained, "dungeon")
            XToLevel.db.char.data.dungeonList[1].totalXP = XToLevel.db.char.data.dungeonList[1].totalXP + xpGained
            XToLevel.db.char.data.dungeonList[1].killCount = XToLevel.db.char.data.dungeonList[1].killCount + 1
            XToLevel.db.char.data.dungeonList[1].killTotal = XToLevel.db.char.data.dungeonList[1].killTotal + xpGained
            if type(rested) == "number" and rested > 0 then
            	XToLevel.db.char.data.dungeonList[1].rested = XToLevel.db.char.data.dungeonList[1].rested + rested
                local ld = XToLevel.db.char.data.levelData
                ld.restedXPConsumed = (ld.restedXPConsumed or 0) + rested
        	end
            self:UpdateDungeonName()
            return true
        else
            console:log("Attempt to add a Dungeon kill without starting a Dungeon.")
            return false
        end
    end,

    GetQuestsRequired = function(self, xp)
        local xpRemaining = self.maxXP - self.currentXP
		if(xp > 0) then
			return ceil(xpRemaining / xp)
        else
            return -1
        end
    end,
    
	percentage = nil,
	lastKnownXP = nil,
    GetProgressAsPercentage = function(self, fractions)
		if type(fractions) ~= "number" or fractions <= 0 then
			fractions = 1
		end
		if self.percentage == nil or self.lastKnownXP == nil or self.lastKnownXP ~= self.currentXP then
			self.lastKnownXP = self.currentXP
			self.percentage = (self.currentXP or 0) / (self.maxXP or 1) * 100
		end
        return XToLevel.Lib:round(self.percentage, fractions)
    end,
    
    GetProgressAsBars = function(self, fractions)
        if type(fractions) ~= "number" or fractions <= 0 then
            fractions = 0
        end
        local barsRemaining = ceil((100 - ((self.currentXP or 0) / (self.maxXP or 1) * 100)) / 5, fractions)
        return barsRemaining
    end,
	
	GetXpRemaining = function(self) 
		return self.maxXP - self.currentXP
	end,
	
	GetRestedPercentage = function(self, fractions)
		if type(fractions) ~= "number" or fractions <= 0 then
            fractions = 0
        end
		return XToLevel.Lib:round((self.restedXP * 2) / self.maxXP * 100, fractions, true);
	end,

	GetAverageQuestXP = function (self)
		if self.questAverage == nil then
			local qList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.questList
			if qList and (#qList > 0) then
				local total = 0
				local maxUsed = #qList
				if maxUsed > XToLevel.db.profile.averageDisplay.playerQuestListLength then
					maxUsed = XToLevel.db.profile.averageDisplay.playerQuestListLength
				end
				for index, value in ipairs(XToLevel.db.char.data.questList) do
					if index > maxUsed then
						break;
					end
					total = total + value
				end
				self.questAverage = (total / maxUsed);
			else
				self.questAverage = XToLevel.Lib:MobXP() * math.floor(((self.level + 9) / (self.maxLevel + 9)) * 20)
			end
		end
        local mult = XToLevel.Lib:GetXpRateModifier()
        return (self.questAverage or 0) * mult
	end,
	
	GetQuestXpRange = function (self)
		local qList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.questList
		if qList and (#qList > 0) then
			self.questRange.high = 0
			self.questRange.low = 0
			self.questRange.average = 0
			local total = 0
			local maxUsed = #qList
            if maxUsed > XToLevel.db.profile.averageDisplay.playerQuestListLength then
                maxUsed = XToLevel.db.profile.averageDisplay.playerQuestListLength
            end
            for index, value in ipairs(XToLevel.db.char.data.questList) do
                if index > maxUsed then
                    break;
                end
                if value < self.questRange.low or self.questRange.low == 0 then
                    self.questRange.low = value
                end
                if value > self.questRange.high then
                    self.questRange.high = value
                end
                total = total + value
            end
            self.questAverage = (total / maxUsed);
            self.questRange.average = self.questAverage
        else
            self.questAverage = XToLevel.Lib:MobXP() * math.floor(((self.level + 9) / (self.maxLevel + 9)) * 20)
            self.questRange.high = self.questAverage
            self.questRange.low = self.questAverage
            self.questRange.average = self.questAverage
        end
        
        local mult = XToLevel.Lib:GetXpRateModifier()
        self.questRange.average = self.questRange.average * mult
        self.questRange.high = self.questRange.high * mult
        self.questRange.low = self.questRange.low * mult
        return self.questRange
    end,
    
	GetKillXpRange = function(self)
		if(# XToLevel.db.char.data.killList > 0) then
			self.killRange.high = 0
			self.killRange.low = 0
			self.killRange.average = 0
			local total = 0
			local maxUsed = # XToLevel.db.char.data.killList
			if maxUsed > XToLevel.db.profile.averageDisplay.playerKillListLength then
				maxUsed = XToLevel.db.profile.averageDisplay.playerKillListLength
			end
			for index, value in ipairs(XToLevel.db.char.data.killList) do
				if index > maxUsed then
					break;
				end
				if value.xp < self.killRange.low or self.killRange.low == 0 then
					self.killRange.low = value.xp
				end
				if value.xp > self.killRange.high then
					self.killRange.high = value.xp
				end
				total = total + value.xp
			end
			self.killAverage = (total / maxUsed);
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
	end,

	GetLastKillXP = function(self)
		if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.killList and #XToLevel.db.char.data.killList > 0 then
			local entry = XToLevel.db.char.data.killList[1]
			local xp = (type(entry) == "table" and entry.xp) or (type(entry) == "number" and entry) or 0
			local mult = XToLevel.Lib:GetXpRateModifier()
			return XToLevel.Lib:round(xp * mult, 0)
		end
		return 0
	end,

	GetLastQuestXP = function(self)
		if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.questList and #XToLevel.db.char.data.questList > 0 then
			local entry = XToLevel.db.char.data.questList[1]
			local xp = (type(entry) == "number" and entry) or (type(entry) == "table" and entry.xp) or 0
			local mult = XToLevel.Lib:GetXpRateModifier()
			return XToLevel.Lib:round(xp * mult, 0)
		end
		return 0
	end,

	GetAverageQuestsRemaining = function (self)
        local avgXP = self:GetAverageQuestXP()
		if avgXP > 0 then
			return self:GetQuestsRequired(avgXP)
		else
			return -1
		end
    end,
	
    HasBattlegroundData = function(self)
        local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
        return (bgList and #bgList > 0) or false
    end,
    
	GetAverageBGXP = function (self)
		if self.bgAverage == nil then
			local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
			if bgList and (#bgList > 0) then
				local total = 0
				local maxUsed = #bgList
				if maxUsed > XToLevel.db.profile.averageDisplay.playerBGListLength then
					maxUsed = XToLevel.db.profile.averageDisplay.playerBGListLength
				end
				local usedCounter = 0
				for index, value in ipairs(XToLevel.db.char.data.bgList) do
					if usedCounter >= maxUsed then
						break;
					end
					if value.level == nil then
					   XToLevel.db.char.data.bgList[index].level = self.level
					   value.level = self.level
					end
					if self.level - value.level < 5 then
					   total = total + value.totalXP
                       usedCounter = usedCounter + 1
					end
				end
				if usedCounter > 0 then
					self.bgAverage = (total / usedCounter)
				else
					self.bgAverage = XToLevel.Lib:MobXP() * 50
				end
			else
				self.bgAverage = XToLevel.Lib:MobXP() * 50
			end
		end
		return self.bgAverage
	end,
	
	GetAverageBGsRemaining = function(self)
		local bgAverage = self:GetAverageBGXP()
		if(bgAverage > 0) then
			local xpRemaining = self.maxXP - self.currentXP
			return ceil(xpRemaining / bgAverage)
		else
			return nil
		end
	end,
	
	GetAverageBGObjectiveXP = function (self)
		if self.bgObjAverage == nil then
			if(# XToLevel.db.char.data.bgList > 0) then
				local total = 0
				local count = 0
                local maxcount = XToLevel.db.profile.averageDisplay.playerBGOListLength
				for index, value in ipairs(XToLevel.db.char.data.bgList) do
                    if count >= maxcount then
                        break
                    end
                    if value.level == nil then
                        XToLevel.db.char.data.bgList[index].level = self.level
                        value.level = self.level
                    end
					if (value.objTotal > 0) and (value.objCount > 0) and (self.level - value.level < 5) then
						total = total + (value.objTotal / value.objCount)
						count = count + 1
					end
				end
				if count == 0 then
					self.bgObjAverage = self:GetAverageQuestXP()
				else
					self.bgObjAverage = (total / count)
				end
			else
				self.bgObjAverage = self:GetAverageQuestXP()
			end
		end
		return self.bgObjAverage
	end,
	
	GetAverageBGObjectivesRemaining = function (self)
		local objAverage = self:GetAverageBGObjectiveXP()
		if(objAverage > 0) then
			local xpRemaining = self.maxXP - self.currentXP
			return ceil(xpRemaining / objAverage)
		else
			return nil	
		end
	end,
	
	GetBattlegroundsListed = function (self)
        if(# XToLevel.db.char.data.bgList > 0) then
            local count = 0
            for index, value in ipairs(XToLevel.db.char.data.bgList) do
                if value.level == nil then
                    value.level = self.level
                    XToLevel.db.char.data.bgList[index].level = self.level
                end
                if self.level - value.level < 5 and value.totalXP > 0 and not value.inProgress then
                    self.bgList[value.name] = (self.bgList[value.name] or 0) + 1
                    count = count + 1
                end
            end
            if count > 0 then
                return self.bgList;
            else
                return nil
            end
        else
            return nil
        end
    end,
	
	GetBattlegroundAverage = function(self, name)
		if(# XToLevel.db.char.data.bgList > 0) then
			local total = 0
			local count = 0
            local maxcount = XToLevel.db.profile.averageDisplay.playerBGListLength
			for index, value in ipairs(XToLevel.db.char.data.bgList) do
                if count >= maxcount then
                    break
                end
                if value.level == nil then
                    XToLevel.db.char.data.bgList[index].level = self.level
                    value.level = self.level
                end
				if value.name == name and not value.inProgress and (self.level - value.level < 5) then
					total = total + value.totalXP
					count = count + 1
				end
			end
			if count == 0 then
				return 0
			else
				return XToLevel.Lib:round(total / count, 0)
			end
		else
			return 0
		end
	end,
	
	GetLatestBattlegroundDetails = function(self)
		if # XToLevel.db.char.data.bgList > 0 then
			local bgIndex = nil
			for index, value in ipairs(XToLevel.db.char.data.bgList) do
				if XToLevel.Player.level - XToLevel.db.char.data.bgList[index].level < 5 then
					bgIndex = index
					break
				end
			end
			if not bgIndex then
				return nil
			else
	            self.latestBgData.totalXP = XToLevel.db.char.data.bgList[1].totalXP
	            self.latestBgData.objCount = XToLevel.db.char.data.bgList[1].objCount
	            self.latestBgData.killCount = XToLevel.db.char.data.bgList[1].killCount
	            self.latestBgData.xpPerObj = 0
	            self.latestBgData.xpPerKill = 0
	            self.latestBgData.otherXP = XToLevel.db.char.data.bgList[1].totalXP - (XToLevel.db.char.data.bgList[1].objTotal + XToLevel.db.char.data.bgList[1].killTotal)
				
				if self.latestBgData.objCount > 0 then
					self.latestBgData.xpPerObj = XToLevel.Lib:round(XToLevel.db.char.data.bgList[1].objTotal / self.latestBgData.objCount, 0)
				end
				if self.latestBgData.killCount > 0 then
					self.latestBgData.xpPerKill = XToLevel.Lib:round(XToLevel.db.char.data.bgList[1].killTotal / self.latestBgData.killCount, 0)
				end
				
				return self.latestBgData
			end
		else
			return nil
		end
	end,
	
	HasDungeonData = function(self)
        local dList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.dungeonList
        return (dList and #dList > 0) or false
    end,
    
	GetAverageDungeonXP = function (self)
        if self.dungeonAverage == nil then
            local dList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.dungeonList
            if dList and (#dList > 0) and not ((#dList == 1) and dList[1].inProgress) then
                local total = 0
                local maxUsed = #dList
                if maxUsed > XToLevel.db.profile.averageDisplay.playerDungeonListLength then
                    maxUsed = XToLevel.db.profile.averageDisplay.playerDungeonListLength
                end
                local usedCounter = 0
                for index, value in ipairs(XToLevel.db.char.data.dungeonList) do
                    if usedCounter >= maxUsed then
                        break;
                    end
                    if value.level == nil then
                        XToLevel.db.char.data.dungeonList[index].level = self.level
                        value.level = self.level
                    end
                    if self.level - value.level < 5 then
                        total = total + value.totalXP
                        usedCounter = usedCounter + 1
                    end
                end
                if usedCounter > 0 then
                	self.dungeonAverage = (total / usedCounter)
            	else
            		self.dungeonAverage = XToLevel.Lib:MobXP() * 100
            	end
            else
                self.dungeonAverage = XToLevel.Lib:MobXP() * 100
            end
        end
        return self.dungeonAverage
    end,
    
    GetAverageDungeonsRemaining = function(self)
        local dungeonAverage = self:GetAverageDungeonXP()
        if(dungeonAverage > 0) then
            return self:GetKillsRequired(dungeonAverage)
        else
            return nil
        end
    end,
    
    GetDungeonsListed = function (self)
        if # XToLevel.db.char.data.dungeonList > 0 then
            for index, value in pairs(self.dungeonList) do
                self.dungeonList[index] = 0
            end
            local count = 0
            for index, value in ipairs(XToLevel.db.char.data.dungeonList) do
                if value.level == nil then
                    XToLevel.db.char.data.dungeonList[index].level = self.level
                    value.level = self.level
                end
                if self.level - value.level < 5 and value.totalXP > 0 and not value.inProgress then
                    self.dungeonList[value.name] = (self.dungeonList[value.name] or 0) + 1
                    count = count + 1
                end
            end
            if count > 0 then
                return self.dungeonList;
            else
                return nil
            end
        else
            return nil
        end
    end,
    
    GetDungeonAverage = function(self, name)
        if(# XToLevel.db.char.data.dungeonList > 0) then
            local total = 0
            local count = 0
            local maxcount = XToLevel.db.profile.averageDisplay.playerDungeonListLength
            for index, value in ipairs(XToLevel.db.char.data.dungeonList) do
                if count >= maxcount then
                    break
                end
                if value.level == nil then
                    XToLevel.db.char.data.dungeonList[index].level = self.level
                    value.level = self.level
                end
                if value.name == name and not value.inProgress and (self.level - value.level < 5) then
                    total = total + value.totalXP
                    count = count + 1
                end
            end
            if count == 0 then
                return 0
            else
                return XToLevel.Lib:round(total / count, 0)
            end
        else
            return 0
        end
    end,
    
    GetLatestDungeonDetails = function(self)
        if # XToLevel.db.char.data.dungeonList > 0 then
            self.latestDungeonData.totalXP = XToLevel.db.char.data.dungeonList[1].totalXP
            self.latestDungeonData.killCount = XToLevel.db.char.data.dungeonList[1].killCount
            self.latestDungeonData.xpPerKill = 0
            self.latestDungeonData.rested = XToLevel.db.char.data.dungeonList[1].rested
            self.latestDungeonData.otherXP = XToLevel.db.char.data.dungeonList[1].totalXP - XToLevel.db.char.data.dungeonList[1].killTotal          
            if self.latestDungeonData.killCount > 0 then
                self.latestDungeonData.xpPerKill = XToLevel.Lib:round(XToLevel.db.char.data.dungeonList[1].killTotal / self.latestDungeonData.killCount, 0)
            end
            
            return self.latestDungeonData
        else
            return nil
        end
    end,
	
	ClearKills = function (self, initialValue)
		XToLevel.db.char.data.killList = { }
        self.killAverage = nil;
        if initialValue ~= nil and tonumber(initialValue) > 0 then
            table.insert(XToLevel.db.char.data.killList, {mob='Initial', xp=tonumber(initialValue)})
        end
	end,
	
	ClearQuests = function (self, initialValue)
		XToLevel.db.char.data.questList = { }
        self.questAverage = nil;
        if initialValue ~= nil and tonumber(initialValue) > 0 then
            table.insert(XToLevel.db.char.data.questList, tonumber(initialValue))
		end
	end,
	
	ClearBattlegrounds = function(self, initialValue)
		XToLevel.db.char.data.bgList = { }
        self.bgAverage = nil;
        self.bgObjAverage = nil;
        if initialValue ~= nil and tonumber(initialValue) > 0 then
            table.insert(XToLevel.db.char.data.bgList, tonumber(initialValue))
		end
	end,
	
	ClearDungeonList = function(self, initialValue)
        XToLevel.db.char.data.dungeonList = { }
        self.dungeonAverage = nil;
        
        local inInstance, type = IsInInstance()
        if inInstance and type == "party" then
            self:DungeonStart()
        end
    end,
    
	IsRested = function(self)
        if IsValidPositiveNumber(self.restedXP) then
            return self.restedXP
        else
            return false
        end
    end,
    
    SetKillAverageLength = function(self, newValue)
    	XToLevel.db.profile.averageDisplay.playerKillListLength = newValue
    	self.killAverage = nil
    	XToLevel.Average:Update()
    	XToLevel.LDB:Update()
    end,
    
    SetQuestAverageLength = function(self, newValue)
    	XToLevel.db.profile.averageDisplay.playerQuestListLength = newValue
    	self.questAverage = nil
    	XToLevel.Average:Update()
    	XToLevel.LDB:Update()
    end,
    
    SetBattleAverageLength = function(self, newValue)
    	XToLevel.db.profile.averageDisplay.playerBGListLength = newValue
    	self.bgAverage = nil
    	XToLevel.Average:Update()
    	XToLevel.LDB:Update()
    end,	
    
    SetObjectiveAverageLength = function(self, newValue)
    	XToLevel.db.profile.averageDisplay.playerBGOListLength = newValue
    	self.bgObjAverage = nil
    	XToLevel.Average:Update()
    	XToLevel.LDB:Update()
    end,
    
    SetDungeonAverageLength = function(self, newValue)
    	XToLevel.db.profile.averageDisplay.playerDungeonListLength = newValue
    	self.dungeonAverage = nil
    	XToLevel.Average:Update()
    	XToLevel.LDB:Update()
    end,

    GetSafeGroupSize = function(self)
        if not IsInGroup or not IsInGroup() then
            return 1
        end
        local num = GetNumGroupMembers and GetNumGroupMembers() or 0
        if issecretvalue and issecretvalue(num) then
            return 2
        end
        if type(num) ~= "number" or num <= 1 then
            local sub = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
            if issecretvalue and issecretvalue(sub) then
                return 2
            end
            return (type(sub) == "number" and sub > 0) and (sub + 1) or 2
        end
        return num
    end,

    UpdatePartyState = function(self)
        local ld = XToLevel.db.char.data.levelData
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
        if delta < 0 then delta = 0 end
        if delta > 86400 then delta = 0 end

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
    end,

    ResetLevelData = function(self)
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

            
            zones = {},
            zoneOrder = 0,
            primaryZone = nil,
            lastZone = curZone,
            lastZoneTime = time(),
            deaths = {},
            corpseWalkTime = 0,
            pendingDeath = nil,
            deathStartTimestamp = nil,
            lowestHpPct = 100,
            lowestHpDetails = nil,
            goldAtStart = GetMoney() or 0,
            burstWindow = {},
            maxBurstXP = 0,
            totalQuests = 0,
            weaponUpgrades = {},
        }
        XToLevel.db.char.data.levelStartTimestamp = time() 
        self.lastSnapshotTime = nil
        self:ResetActivityCounters("level")
    end,

    
    
    
    
    UpdateZoneTracking = function(self)
        local ld = XToLevel.db.char.data.levelData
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
    end,

    RecordLevelXP = function(self, xpGained, category)
        local ld = XToLevel.db.char.data.levelData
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
    end,

    OnPlayerDead = function(self, lastAttacker)
        local ld = XToLevel.db.char.data.levelData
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
        end
        local zone = self:GetCurrentZoneName()
        local subzone = GetSubZoneText()
        if not subzone or subzone == "" then subzone = zone end

        local killerName = (lastAttacker and lastAttacker.name) or "Unknown Threat"
        local killerLvl = (lastAttacker and lastAttacker.level) or nil
        local isElite = (lastAttacker and lastAttacker.isElite) or false
        local kType = (lastAttacker and lastAttacker.type) or "NPC"
        local cause = (lastAttacker and lastAttacker.cause) or "Melee"

        local isInstance, instanceType = IsInInstance()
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
            ghostWalkDuration = 0
        }
    end,

    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    

    
    OnCorpseReleased = function(self)
        local ld = XToLevel.db.char.data.levelData
        if not ld or not ld.pendingDeath then return end
        
        ld.ghostStartTimestamp = time()
    end,

    
    OnPlayerUnghost = function(self)
        local ld = XToLevel.db.char.data.levelData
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
    end,

    
    
    OnPlayerAlive = function(self)
        return self:OnPlayerUnghost()
    end,

    
    
    
    
    FlushStalePendingDeath = function(self)
        local ld = XToLevel.db.char.data.levelData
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
    end,

    
    
    
    
    
    
    
    
    
    
    
    RecordLowestHpSample = function(self, pct, attackerName, zone)
        local ld = XToLevel.db.char.data.levelData
        if not ld then return end

        
        
        
        
        
        if type(pct) ~= "number" or pct <= 0 or pct >= 100 then return end
        if pct >= (ld.lowestHpPct or 100) then return end
        if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end

        
        
        local name = attackerName
        if type(name) ~= "string" or name == "" then
            pcall(function() name = UnitName("target") end)
        end
        if type(name) ~= "string" or name == "" then name = "Combat" end
        if issecretvalue and issecretvalue(name) then name = "Combat" end
        if XToLevel.Lib and XToLevel.Lib.SanitizeText then
            pcall(function() name = XToLevel.Lib:SanitizeText(name) end)
        end

        
        
        
        
        
        
        
        local function pickZone()
            local zs = (GetSubZoneText and GetSubZoneText()) or ""
            if type(zs) == "string" and zs ~= "" then return zs end
            local zt = (GetZoneText and GetZoneText()) or ""
            if type(zt) == "string" and zt ~= "" then return zt end
            return nil
        end
        if type(zone) ~= "string" or zone == "" then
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
            t = self:GetLevelTimePlayed() or 0
        }
    end,

    
    
    
    
    CheckCombatHealth = function(self)
        local ld = XToLevel.db.char.data.levelData
        if not ld or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return end

        pcall(function()
            local maxRaw = UnitHealthMax and UnitHealthMax("player")
            local curRaw = UnitHealth and UnitHealth("player")

            if not maxRaw or not curRaw then return end
            if XToLevel.Lib and (XToLevel.Lib:IsSecret(maxRaw) or XToLevel.Lib:IsSecret(curRaw)) then
                return
            end
            if issecretvalue and (issecretvalue(maxRaw) or issecretvalue(curRaw)) then
                return
            end

            local maxHp = tonumber(tostring(maxRaw))
            local curHp = tonumber(tostring(curRaw))

            if maxHp and curHp and maxHp > 0 and curHp > 0 then
                self:RecordLowestHpSample(math.floor((curHp / maxHp) * 100), nil, nil)
            end
        end)
    end,

    OnUnitHealth = function(self)
        self:CheckCombatHealth()
    end,

    OnEquipmentChanged = function(self, slotID)
        local ld = XToLevel.db.char.data.levelData
        if not ld then return end
        if slotID == 16 or slotID == 17 or slotID == 18 then
            local link = GetInventoryItemLink("player", slotID)
            if link then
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
    end,

    RecordEvent = function(self, eventType, eventName, xpAmount, targetLevel, playerLevel)
        
        if self:GetMaxLevel() and (UnitLevel("player") or self.level or 1) >= self:GetMaxLevel() then
            return
        end

        local tdata = XToLevel.db.char.data.timer
        if type(tdata.activeEvents) ~= "table" then tdata.activeEvents = {} end
        
        local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(eventName)) or eventName or "Unknown"
        local pLvl = playerLevel or (UnitLevel and UnitLevel("player")) or self.level or 1
        
        table.insert(tdata.activeEvents, {
            type = eventType,
            name = cleanName,
            xp = xpAmount or 0,
            timestamp = time(),
            t = self:GetLevelTimePlayed() or 0,
            targetLevel = targetLevel,
            playerLevel = pLvl,
        })
    end,

	ArchiveLevelData = function(self, level, totalT)
		if not XToLevel.db.char.data.levelHistory then
			XToLevel.db.char.data.levelHistory = {}
		end
		local ld = XToLevel.db.char.data.levelData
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
		local epsilon = 0.04
		
		local compressed = XToLevel.Visualizer:CompressSnapshots(activeSnapshots, epsilon, spanX, maxY)

        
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
        local function getPB(class, level)
            if not (Config and Config.GetPersonalBest) then return nil end
            return Config:GetPersonalBest(class, level)
        end
        local function setPB(class, level, field, value, estimated, soloTime, partyTime)
            if not (Config and Config.SetPersonalBest) then return false end
            return Config:SetPersonalBest(class, level, field, value, estimated, soloTime, partyTime)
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
                setPB(pbClass, level, "levelBest", totalT, false, ld.soloTime, ld.partyTime)
            end
        else
            isGoldSplit = true
            setPB(pbClass, level, "levelBest", totalT, false, ld.soloTime, ld.partyTime)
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

        
        local currentGold = GetMoney() or 0
        local netGold = currentGold - (ld.goldAtStart or currentGold)
		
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
				activeTime = totalT or (ld.soloTime + ld.partyTime),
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

                
                goldAtDing = currentGold,
                netGoldEarned = netGold,
                weaponUpgrades = ld.weaponUpgrades or {},
                maxBurstXP = ld.maxBurstXP or 0,
                totalQuests = ld.totalQuests or 0,
				
                
                isCompressed = isCompressed,
                dataCompressed = compressedPayload,
				snapshots = (not isCompressed) and compressed or nil,
                events = (not isCompressed) and archivedEvents or nil,
				timestamp = time()
			}
		end
        
        
		XToLevel.db.char.data.timer.activeSnapshots = {}
        XToLevel.db.char.data.timer.activeEvents = {}
        self:ResetLevelData()
	end,
};