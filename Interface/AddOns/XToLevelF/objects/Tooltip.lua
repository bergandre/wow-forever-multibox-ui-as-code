

local addonName, addonTable = ...
local ns = addonTable or (XToLevel and XToLevel._ns) or {}

local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end
})

XToLevel.Tooltip = 
{
    initialized = false,
	
	OnShow_Before = nil,
	OnShow_XpData = { },

    headerColor = { r = 1.0, g = 0.82, b = 0.0 },
    labelColor = { r = 0.75, g = 0.75, b = 0.75 },
    dataColor = { r = 0.9, g = 1.0, b = 0.9 },
    footerColor = { r = 0.6, g = 0.6, b = 0.6 },

    FALLBACK_PROFILES = {
        ["Default"] = {
            timerData = { r = 0.75, g = 0.75, b = 0.75 },
            timerTTL = { r = 0.96, g = 0.96, b = 0.82 },
            timerElapsed = { r = 0.55, g = 0.82, b = 1.00 },
            timerTotalPlayed = { r = 0.55, g = 0.82, b = 1.00 },
            timerLevelPlayed = { r = 0.55, g = 0.82, b = 1.00 },
            timerCombat = { r = 1.00, g = 0.72, b = 0.42 },
            timerOocMovement = { r = 0.92, g = 0.82, b = 0.45 },
            timerIdle = { r = 0.75, g = 0.75, b = 0.75 },
            timerEfficiency = { r = 0.75, g = 0.75, b = 0.75 },
            timerMovement = { r = 0.55, g = 0.80, b = 0.85 },
            timerUnknown = { r = 0.82, g = 0.72, b = 0.52 },
            timerTotalXP = { r = 0.80, g = 0.88, b = 0.80 },
            timerXPPerHour = { r = 0.80, g = 0.88, b = 0.80 },
            timerXPNeeded = { r = 0.80, g = 0.88, b = 0.80 },
            playerKills = { r = 0.85, g = 0.70, b = 0.70 },
            playerQuests = { r = 0.72, g = 0.85, b = 0.72 },
            playerDungeons = { r = 0.78, g = 0.75, b = 0.90 },
            playerBGs = { r = 0.88, g = 0.72, b = 0.65 },
            playerExperience = { r = 0.65, g = 0.85, b = 0.80 },
            petDetails = { r = 0.75, g = 0.85, b = 0.65 },
        },
        ["P2"] = {
            timerData = { r = 0.88, g = 0.92, b = 0.96 },
            timerTTL = { r = 1.00, g = 0.84, b = 0.38 },
            timerElapsed = { r = 0.45, g = 0.78, b = 0.95 },
            timerTotalPlayed = { r = 0.48, g = 0.76, b = 0.96 },
            timerLevelPlayed = { r = 0.55, g = 0.75, b = 1.00 },
            timerCombat = { r = 0.96, g = 0.55, b = 0.50 },
            timerOocMovement = { r = 0.94, g = 0.76, b = 0.38 },
            timerIdle = { r = 0.68, g = 0.72, b = 0.78 },
            timerEfficiency = { r = 0.45, g = 0.88, b = 0.65 },
            timerMovement = { r = 0.40, g = 0.82, b = 0.82 },
            timerUnknown = { r = 0.85, g = 0.72, b = 0.45 },
            timerTotalXP = { r = 0.65, g = 0.92, b = 0.75 },
            timerXPPerHour = { r = 0.60, g = 0.90, b = 0.70 },
            timerXPNeeded = { r = 0.90, g = 0.88, b = 0.65 },
            playerKills = { r = 0.92, g = 0.60, b = 0.60 },
            playerQuests = { r = 0.60, g = 0.88, b = 0.65 },
            playerDungeons = { r = 0.78, g = 0.65, b = 0.95 },
            playerBGs = { r = 0.92, g = 0.62, b = 0.48 },
            playerExperience = { r = 0.50, g = 0.85, b = 0.82 },
            petDetails = { r = 0.68, g = 0.88, b = 0.60 },
        },
        ["P3"] = {
            timerData = { r = 0.95, g = 0.96, b = 1.00 },
            timerTTL = { r = 1.00, g = 0.92, b = 0.25 },
            timerElapsed = { r = 0.35, g = 0.88, b = 1.00 },
            timerTotalPlayed = { r = 0.40, g = 0.85, b = 1.00 },
            timerLevelPlayed = { r = 0.45, g = 0.82, b = 1.00 },
            timerCombat = { r = 1.00, g = 0.50, b = 0.35 },
            timerOocMovement = { r = 1.00, g = 0.82, b = 0.28 },
            timerIdle = { r = 0.80, g = 0.85, b = 0.90 },
            timerEfficiency = { r = 0.35, g = 0.98, b = 0.55 },
            timerMovement = { r = 0.25, g = 0.92, b = 0.92 },
            timerUnknown = { r = 0.95, g = 0.72, b = 0.42 },
            timerTotalXP = { r = 0.50, g = 0.98, b = 0.72 },
            timerXPPerHour = { r = 0.45, g = 1.00, b = 0.65 },
            timerXPNeeded = { r = 1.00, g = 0.95, b = 0.45 },
            playerKills = { r = 1.00, g = 0.48, b = 0.48 },
            playerQuests = { r = 0.42, g = 0.98, b = 0.52 },
            playerDungeons = { r = 0.88, g = 0.58, b = 1.00 },
            playerBGs = { r = 1.00, g = 0.65, b = 0.35 },
            playerExperience = { r = 0.32, g = 0.95, b = 0.95 },
            petDetails = { r = 0.78, g = 0.98, b = 0.48 },
        },
    },

    GetActiveColorProfileName = function(self)
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip
        return (tCfg and tCfg.colorProfile) or "Default"
    end,

    GetActiveColorProfile = function(self)
        local name = self:GetActiveColorProfileName()
        local profiles = XToLevel.TOOLTIP_COLOR_PROFILES or (XToLevelF and XToLevelF.TOOLTIP_COLOR_PROFILES) or self.FALLBACK_PROFILES
        if profiles and profiles[name] then
            return profiles[name]
        end
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip
        if tCfg and type(tCfg.customColorProfiles) == "table" and tCfg.customColorProfiles[name] then
            return tCfg.customColorProfiles[name]
        end
        return (profiles and profiles["Default"]) or (self.FALLBACK_PROFILES and self.FALLBACK_PROFILES["Default"]) or {}
    end,

    GetLabelColor = function(self, colorKey)
        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.allowTextColor == false then
            return (self.labelColor and self.labelColor.r) or 0.75, (self.labelColor and self.labelColor.g) or 0.75, (self.labelColor and self.labelColor.b) or 0.75
        end
        local profile = self:GetActiveColorProfile()
        local c = profile and profile[colorKey]
        if c then
            return c.r or c[1] or 0.75, c.g or c[2] or 0.75, c.b or c[3] or 0.75
        end
        local profiles = XToLevel.TOOLTIP_COLOR_PROFILES or (XToLevelF and XToLevelF.TOOLTIP_COLOR_PROFILES) or self.FALLBACK_PROFILES
        local def = profiles and profiles["Default"]
        local defC = def and def[colorKey]
        if defC then
            return defC.r or defC[1] or 0.75, defC.g or defC[2] or 0.75, defC.b or defC[3] or 0.75
        end
        return (self.labelColor and self.labelColor.r) or 0.75, (self.labelColor and self.labelColor.g) or 0.75, (self.labelColor and self.labelColor.b) or 0.75
    end,

    SetLabelColor = function(self, colorKey, r, g, b)
        if not XToLevel.db or not XToLevel.db.profile or not XToLevel.db.profile.ldb then return end
        if not XToLevel.db.profile.ldb.tooltip then
            XToLevel.db.profile.ldb.tooltip = {}
        end
        local tCfg = XToLevel.db.profile.ldb.tooltip
        if type(tCfg.customColorProfiles) ~= "table" then
            tCfg.customColorProfiles = {}
        end

        local activeName = self:GetActiveColorProfileName()
        local isPredefined = (activeName == "Default" or activeName == "P2" or activeName == "P3")
        local targetName = activeName

        if isPredefined then
            local charName = (XToLevel.Player and XToLevel.Player.name)
            if not charName or charName == "" then
                if UnitName then
                    charName = UnitName("player")
                end
            end
            charName = charName or "Player"
            local dateStr = (date and date("%Y-%m-%d")) or "Custom"
            targetName = string.format("%s - %s", charName, dateStr)

            local profiles = XToLevel.TOOLTIP_COLOR_PROFILES or (XToLevelF and XToLevelF.TOOLTIP_COLOR_PROFILES) or self.FALLBACK_PROFILES
            local sourceColors = (profiles and profiles[activeName]) or (profiles and profiles["Default"]) or {}

            if not tCfg.customColorProfiles[targetName] then
                tCfg.customColorProfiles[targetName] = {}
            end
            for k, v in pairs(sourceColors) do
                if not tCfg.customColorProfiles[targetName][k] then
                    tCfg.customColorProfiles[targetName][k] = { r = v.r, g = v.g, b = v.b }
                end
            end
            tCfg.colorProfile = targetName
        end

        if not tCfg.customColorProfiles[targetName] then
            tCfg.customColorProfiles[targetName] = {}
        end
        tCfg.customColorProfiles[targetName][colorKey] = { r = r, g = g, b = b }

        if XToLevel.Config and XToLevel.Config.InvalidateOptions then
            XToLevel.Config:InvalidateOptions()
        end
    end,

    DeleteCustomProfile = function(self, profileName)
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip
        if not tCfg or type(tCfg.customColorProfiles) ~= "table" then return false end
        profileName = profileName or self:GetActiveColorProfileName()
        if profileName == "Default" or profileName == "P2" or profileName == "P3" then return false end
        if not tCfg.customColorProfiles[profileName] then return false end
        tCfg.customColorProfiles[profileName] = nil
        if tCfg.colorProfile == profileName then
            tCfg.colorProfile = "Default"
        end
        if XToLevel.Config and XToLevel.Config.InvalidateOptions then
            XToLevel.Config:InvalidateOptions()
        end
        return true
    end,

    GetAvailableColorProfiles = function(self)
        local list = {
            ["Default"] = (L and L["Profile Default"]) or "Default",
            ["P2"] = (L and L["Profile P2"]) or "P2",
            ["P3"] = (L and L["Profile P3"]) or "P3",
        }
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip
        if tCfg and type(tCfg.customColorProfiles) == "table" then
            for name in pairs(tCfg.customColorProfiles) do
                list[name] = name
            end
        end
        return list
    end,
    
    Initialize = function(self)
        if XToLevel.db.profile.ldb.allowTextColor then
            self.headerColor = { r=1.0, g=0.82, b=0.0 }
            self.labelColor = { r=0.75, g=0.75, b=0.75 }
            self.dataColor = { r=0.9, g=1, b=0.9 }
            self.footerColor = { r=0.6, g=0.6, b=0.6 }
        end
        self.initialized = true

		if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
			TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, data)
				self:ProcessUnitTooltip(tooltip)
			end)
		else
			GameTooltip:HookScript("OnShow", self.OnShow_HookCallback);
		end
    end,
	
	ProcessUnitTooltip = function(self, tooltip)
		if not XToLevel.db.profile.general.showNpcTooltipData then return end
		tooltip = tooltip or GameTooltip
		local name, unit
		if TooltipUtil and TooltipUtil.GetDisplayedUnit then
			name, unit = TooltipUtil.GetDisplayedUnit(tooltip)
		elseif tooltip.GetUnit then
			name, unit = tooltip:GetUnit()
		end
		if not unit then return end
		if issecretvalue and (issecretvalue(unit) or (name and issecretvalue(name))) then
			return
		end

		
		local CAPS = XToLevel.Lib.CAPS
		local isNpc = false
		if CAPS.unitIsPlayer and CAPS.unitIsFriend then
			isNpc = (not UnitIsPlayer(unit)) and (not UnitIsFriend("player", unit))
		else
			local ok
			ok = pcall(function()
				if not UnitIsPlayer(unit) and not UnitIsFriend("player", unit) then
					isNpc = true
				end
			end)
			if not ok then isNpc = false end
		end
		if not isNpc then return end

		local level = nil
		if CAPS.unitLevel then
			level = UnitLevel(unit)
			if issecretvalue and issecretvalue(level) then level = nil end
		else
			pcall(function()
				level = UnitLevel(unit)
				if issecretvalue and issecretvalue(level) then level = nil end
			end)
		end
		if not level or level <= 0 then return end

		local pLevel = nil
		if CAPS.unitLevel then
			pLevel = UnitLevel("player")
			if issecretvalue and issecretvalue(pLevel) then pLevel = nil end
		else
			pcall(function()
				pLevel = UnitLevel("player")
				if issecretvalue and issecretvalue(pLevel) then pLevel = nil end
			end)
		end
		pLevel = pLevel or XToLevel.Player.level or 1

		local mobXP, valType = XToLevel.Lib:MobXP(name or pLevel, level)
		if mobXP and mobXP > 0 then
			local color
			local diff = (XToLevel.Player.level or pLevel) - level
			local percent = 50 + (diff * 10)
			if percent <= 100 then
				if percent < 0 then
					percent = 0
				end
				color = XToLevel.Lib:GetProgressColor(percent)
			else
				color = "888888"
			end
			local killsReq = XToLevel.Player:GetKillsRequired(mobXP)
			if killsReq and killsReq > 0 then
				local mark = (valType == "estimate" and "*") or ""
				tooltip:AddLine("|cFFAAAAAA" .. L['Kills to level'] ..": |r |cFF" .. color .. killsReq .. mark .. "|r", 0.75, 0.75, 0.75)
				local getEff = XToLevel.Player.GetEffectiveMobEfficiency or XToLevel.Player.GetRealizedMobEfficiency
				if XToLevel.db.profile.general.showNpcEfficiency ~= false and getEff then
					local effectiveRate, pctDiff, benchLabel = getEff(XToLevel.Player, name, level, mobXP)
					if effectiveRate and effectiveRate > 0 then
						local rateStr = XToLevel.Lib:ShrinkNumber(effectiveRate)
						local unitStr = L["XP/hr"] or "XP/hr"
						local text = string.format("~%s %s", rateStr, unitStr)
						if pctDiff and benchLabel then
							local clr = (pctDiff > 0 and "44FF44") or (pctDiff < 0 and "FF5555") or "FFFFFF"
							local sign = (pctDiff > 0 and "+") or ""
							text = string.format("%s (|cFF%s%s%d%% %s|r)", text, clr, sign, pctDiff, benchLabel)
						end
						local effectiveLabel = L["Effective"] or "Effective"
						tooltip:AddLine("|cFFAAAAAA" .. effectiveLabel .. ": |r" .. text, 0.75, 0.75, 0.75)
					end
				end
				self:ResizeTooltip(tooltip)
			end
		end
	end,

	
	
	
	ResizeTooltip = function(self, tooltip)
		tooltip = tooltip or GameTooltip
		if not tooltip or not tooltip.GetName then return end
		local tooltipName = tooltip:GetName()
		if not tooltipName or type(tooltipName) ~= "string" or tooltipName == "" then return end
		local numLines = tooltip.NumLines and tooltip:NumLines() or 0
		if numLines <= 0 then return end
		local leftStr = _G[tooltipName .. "TextLeft" .. numLines]
		if leftStr and leftStr.GetStringWidth then
			local strWidth = leftStr:GetStringWidth()
			if issecretvalue and issecretvalue(strWidth) then return end
			local horizontalMargin = 24
			local width = strWidth + horizontalMargin
			if tooltip.GetWidth and tooltip:GetWidth() < width and tooltip.SetWidth then
				tooltip:SetWidth(width)
			end
		end
	end,

	
	
	
	OnShow_HookCallback = function(self, ...)
		XToLevel.Tooltip:ProcessUnitTooltip(self or GameTooltip)
	end,
    
    
    
    
    
    
    
    SetConfigInfo = function(self, frame, text)
        frame:SetScript("OnEnter", function()
            XToLevel.Tooltip:ShowConfigDescription(text)
        end)
        frame:SetScript("OnLeave", function()
            XToLevel.Tooltip:HideConfigDescription()
        end)
    end,
    
    
    
    
    
    
    
    
    ShowConfigDescription = function(self, text)
        GameTooltip:SetOwner(XToLevel.frame, "ANCHOR_CURSOR")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(text, 1, 0.25, 0.25, true)
        GameTooltip:Show()
    end,
    
    
    
    HideConfigDescription = function(self)
        GameTooltip:Hide();
    end,

    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    Show = function(self, frame, anchorPont, relativeFrame, relativePoint, footerText, mode)
        
        if not self.initialized then
            self:Initialize()
        end
        if XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
            XToLevel:RequestTimePlayed(false)
        end
        if frame ~= nil then
            GameTooltip:SetOwner(frame, "ANCHOR_NONE")
        else
            GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
        end
        if anchorPont ~= nil or relativeFrame ~= nil or relativePoint ~= nil then
            GameTooltip:SetPoint(anchorPont, relativeFrame, relativePoint)
        end
        GameTooltip:ClearLines()
        
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip or {}
        if mode == "bg" then
            if tCfg.showBGInfo == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L["Battlegrounds"])
            self:AddBattlegroundInfo()
            GameTooltip:AddLine(" ")
            self:AddBattles()
            GameTooltip:AddLine(" ")
        elseif mode == "kills" then
            if tCfg.showDetails == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L['Kills'])
            self:AddKillRange()
            GameTooltip:AddLine(" ")
        elseif mode == "quests" then
            if tCfg.showDetails == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L['Quests'])
            self:AddQuestRange()
            GameTooltip:AddLine(" ")
        elseif mode == "dungeons" then
            if tCfg.showDungeonInfo == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L['Dungeons'])
            self:AddDungeonInfo()
            GameTooltip:AddLine(" ")
            self:AddDungeons()
            GameTooltip:AddLine(" ")
        elseif mode == "experience" then
            if tCfg.showExperience == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L['Experience'])
            self:AddExperience()
            GameTooltip:AddLine(" ")
            self:AppendBuffReminderLines()
        elseif mode == "pet" then
            if tCfg.showPetInfo == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L['Pet'])
            self:AddPet()
            GameTooltip:AddLine(" ")
        elseif mode == "pet xp" then
            if tCfg.showPetInfo == false then GameTooltip:Hide(); return end
            GameTooltip:AddLine(L['Pet Experience'])
            self:AddPetExperience()
            GameTooltip:AddLine(" ")
		elseif mode == "timer" then
            if tCfg.showTimerInfo == false then GameTooltip:Hide(); return end
			GameTooltip:AddLine(L["Time to level"])
            self:AddTimerDetailes(false)
            GameTooltip:AddLine(" ")
        else
            
            GameTooltip:AddLine(L["XToLevel"])
            
            if XToLevel.Player.level < XToLevel.Player.maxLevel then
                if tCfg.showDetails ~= false then
                    self:AddKills()
                    self:AddQuests()
                end
                if tCfg.showDungeonInfo ~= false and XToLevel.Lib:ShowDungeonData() then 
                    self:AddDungeonInfo()
                end
                if tCfg.showBGInfo ~= false and XToLevel.Lib:ShowBattlegroundData() then 
                    self:AddBattlegroundInfo()
                end
                GameTooltip:AddLine(" ")
                
                if tCfg.showExperience ~= false then
                    GameTooltip:AddLine(L["Experience"] .. ": ")
                    self:AddExperience()
                    GameTooltip:AddLine(" ")
                end
            end
            
            if (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) and tCfg.showPetInfo ~= false then
                GameTooltip:AddLine(L["Pet"] .. ":")
                self:AddPet()
                self:AddPetExperience()
                GameTooltip:AddLine(" ")
            end
            
            if tCfg.showDungeonInfo ~= false and XToLevel.Lib:ShowDungeonData() then
                self:AddDungeons()
                GameTooltip:AddLine(" ")
            end

            if tCfg.showBGInfo ~= false and XToLevel.Lib:ShowBattlegroundData() then
                self:AddBattles()
                GameTooltip:AddLine(" ")
            end
			
			if XToLevel.db.profile.timer.enabled and tCfg.showTimerInfo ~= false then
				GameTooltip:AddLine(L["Timer"] .. ":")
				self:AddTimerDetailes(true)
				GameTooltip:AddLine(" ")
			end

            self:AppendBuffReminderLines()

        end 
        
        if footerText ~= nil then
            if type(footerText) == "table" then
                for _, line in ipairs(footerText) do
                    GameTooltip:AddLine(tostring(line), self.footerColor.r, self.footerColor.g, self.footerColor.b)
                end
            elseif string.find(tostring(footerText), "\n") then
                for line in string.gmatch(tostring(footerText), "[^\r\n]+") do
                    GameTooltip:AddLine(line, self.footerColor.r, self.footerColor.g, self.footerColor.b)
                end
            else
                GameTooltip:AddLine(tostring(footerText), self.footerColor.r, self.footerColor.g, self.footerColor.b)
            end
        end
        
        GameTooltip:Show()
    end,
    
    
    
    Hide = function(self)
        GameTooltip:Hide();
    end,
    
    
    
    
    
    AppendBuffReminderLines = function(self)
        local BR = XToLevel.BuffReminder
        if not BR or not BR.initialized then return end
        local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
        if not p or not p.enabled or not p.showTooltip then return end
        if XToLevel.Player and XToLevel.Player.IsMaxLevel and XToLevel.Player:IsMaxLevel() then return end
        if BR.IsLocationAllowed and not BR:IsLocationAllowed() then return end

        local food = BR:GetFoodStatus()
        local bag = BR:GetSleepingBagStatus()

        if not p.food and (not p.sleepingBag or not bag.hasBag) then
            return
        end

        local hr = (self.headerColor and self.headerColor.r) or 1.0
        local hg = (self.headerColor and self.headerColor.g) or 0.82
        local hb = (self.headerColor and self.headerColor.b) or 0.0

        local lr = (self.labelColor and self.labelColor.r) or 0.75
        local lg = (self.labelColor and self.labelColor.g) or 0.75
        local lb = (self.labelColor and self.labelColor.b) or 0.75

        local locL = (ns and ns.L) or (XToLevel and XToLevel.L) or L
        local now = (GetTime and GetTime()) or 0
        local foodRem = (food.expires and food.expires > now) and (food.expires - now) or 0
        local bagRem = (bag.expires and bag.expires > now) and (bag.expires - now) or 0
        local cdRem = (bag.cooldownEnd and bag.cooldownEnd > now) and (bag.cooldownEnd - now) or 0

        GameTooltip:AddDoubleLine(locL["XP Buffs Header"] or "XP Buffs:", " ", hr, hg, hb)

        
        if p.food then
            local label = "  " .. (locL["Food (+5% XP):"] or "Food (+5% XP):")
            if food.hasBuff then
                local remStr = (foodRem > 0 and XToLevel.Lib and XToLevel.Lib.TimeFormat and XToLevel.Lib:TimeFormat(foodRem)) or ""
                local statusStr = (remStr ~= "" and string.format(locL["Buff Active With Time"] or "Active (%s)", remStr)) or (locL["Buff Active"] or "Active")
                GameTooltip:AddDoubleLine(label, statusStr, lr, lg, lb, 0.2, 1.0, 0.2)
            else
                local statusStr = locL["Buff Missing Notice"] or "Missing [!]"
                GameTooltip:AddDoubleLine(label, statusStr, lr, lg, lb, 1.0, 0.6, 0.1)
            end
        end

        
        if p.sleepingBag and bag.hasBag then
            local label = "  " .. (locL["Sleeping Bag:"] or "Sleeping Bag:")
            local onCd = cdRem > 0
            if bag.stacks >= 3 then
                local remStr = (bagRem > 0 and XToLevel.Lib and XToLevel.Lib.TimeFormat and XToLevel.Lib:TimeFormat(bagRem)) or ""
                local statusStr = (remStr ~= "" and string.format(locL["Bag Stacks Full With Time"] or "3/3 stacks (%s)", remStr)) or (locL["Bag Stacks Full"] or "3/3 stacks")
                GameTooltip:AddDoubleLine(label, statusStr, lr, lg, lb, 0.2, 1.0, 0.2)
            elseif onCd and p.checkCooldown then
                local cdStr = (cdRem > 0 and XToLevel.Lib and XToLevel.Lib.TimeFormat and XToLevel.Lib:TimeFormat(cdRem)) or ""
                local tpl = locL["Bag Cooldown Status"] or "%d/3 stacks (Cooldown: %s)"
                local statusStr = string.format(tpl, bag.stacks, cdStr)
                GameTooltip:AddDoubleLine(label, statusStr, lr, lg, lb, 0.7, 0.7, 0.7)
            elseif bag.stacks > 0 then
                local tpl = locL["Bag Stacks Notice"] or "%d/3 stacks [!]"
                local statusStr = string.format(tpl, bag.stacks)
                GameTooltip:AddDoubleLine(label, statusStr, lr, lg, lb, 1.0, 0.85, 0.2)
            else
                local statusStr = locL["Bag Missing Ready"] or "Missing [!] (Ready)"
                GameTooltip:AddDoubleLine(label, statusStr, lr, lg, lb, 1.0, 0.6, 0.1)
            end
        end
    end,

    AddKills = function(self)
        local lr, lg, lb = self:GetLabelColor("playerKills")
        GameTooltip:AddDoubleLine(" " .. L["Kills"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetAverageKillsRemaining()) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(XToLevel.Player:GetAverageKillXP(), 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.tooltip
        if not tCfg or tCfg.showRestedExhaustion ~= false then
            local forecast = XToLevel.Player and XToLevel.Player.GetRestedDepletionForecast and XToLevel.Player:GetRestedDepletionForecast()
            if forecast and forecast.killsRemaining then
                local text
                if forecast.secondsRemaining then
                    text = string.format("%s kills (~%s)", XToLevel.Lib:NumberFormat(forecast.killsRemaining), XToLevel.Lib:TimeFormat(forecast.secondsRemaining, true))
                else
                    text = string.format("%s kills", XToLevel.Lib:NumberFormat(forecast.killsRemaining))
                end
                local lr, lg, lb = self:GetLabelColor("playerKills")
                GameTooltip:AddDoubleLine(" " .. (L and L["Rested Exhaustion:"] or "Rested Exhaustion:"), text, lr, lg, lb, 0.5, 0.75, 1.0)
            end
        end
    end,

    AddKillRange = function(self)
        local range = XToLevel.Player:GetKillXpRange();
        local lr, lg, lb = self:GetLabelColor("playerKills")
        GameTooltip:AddDoubleLine(" " .. L["Average"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetKillsRequired(range.average)) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(range.average, 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Min"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetKillsRequired(range.high)) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(range.high, 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Max"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetKillsRequired(range.low)) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(range.low, 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        local lastKillXP = (XToLevel.Player.GetLastKillXP and XToLevel.Player:GetLastKillXP()) or 0
        GameTooltip:AddDoubleLine(" " .. L["Last Kill XP"] .. ":" , XToLevel.Lib:NumberFormat(lastKillXP) .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " , " ", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["XP Rested"] .. ": " , XToLevel.Lib:NumberFormat(XToLevel.Player:IsRested() or 0) .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.tooltip
        if not tCfg or tCfg.showRestedExhaustion ~= false then
            local forecast = XToLevel.Player and XToLevel.Player.GetRestedDepletionForecast and XToLevel.Player:GetRestedDepletionForecast()
            if forecast and forecast.killsRemaining then
                local text
                if forecast.secondsRemaining then
                    text = string.format("%s kills (~%s)", XToLevel.Lib:NumberFormat(forecast.killsRemaining), XToLevel.Lib:TimeFormat(forecast.secondsRemaining, true))
                else
                    text = string.format("%s kills", XToLevel.Lib:NumberFormat(forecast.killsRemaining))
                end
                local lr, lg, lb = self:GetLabelColor("playerKills")
                GameTooltip:AddDoubleLine(" " .. (L and L["Rested Exhaustion:"] or "Rested Exhaustion:"), text, lr, lg, lb, 0.5, 0.75, 1.0)
            end
        end
        
        
        if XToLevel.Player.sessionXP and XToLevel.Player.sessionXP.kills > 0 then
            local _, killXpPH, _ = XToLevel.Player:GetSessionXPPerHour()
            local sessionLabel = L['Session'] or "Session"
            local killsLabel = L['Kills'] or "Kills"
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine(" " .. sessionLabel .. " ("..killsLabel.."):", XToLevel.Lib:NumberFormat(killXpPH) .. " xp/hr", lr, lg, lb, 0.5, 1.0, 0.7)
        end
        

    end,
    

    AddQuests = function(self)
        local lr, lg, lb = self:GetLabelColor("playerQuests")
        GameTooltip:AddDoubleLine(" " .. L["Quests"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetAverageQuestsRemaining()) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(XToLevel.Player:GetAverageQuestXP(), 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
    end,
    

    AddQuestRange = function(self)
        local range = XToLevel.Player:GetQuestXpRange();
        local lr, lg, lb = self:GetLabelColor("playerQuests")
        GameTooltip:AddDoubleLine(" " .. L["Average"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetQuestsRequired(range.average)) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(range.average, 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Min"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetQuestsRequired(range.high)) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(range.high, 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Max"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetQuestsRequired(range.low)) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(range.low, 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        local lastQuestXP = (XToLevel.Player.GetLastQuestXP and XToLevel.Player:GetLastQuestXP()) or 0
        GameTooltip:AddDoubleLine(" " .. L["Last Quest XP"] .. ":" , XToLevel.Lib:NumberFormat(lastQuestXP) .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
                
        
        if XToLevel.Player.sessionXP and XToLevel.Player.sessionXP.quests > 0 then
            local _, _, questXpPH = XToLevel.Player:GetSessionXPPerHour()
            local sessionLabel = L['Session'] or "Session"
            local questsLabel = L['Quests'] or "Quests"
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine(" " .. sessionLabel .. " ("..questsLabel.."):", XToLevel.Lib:NumberFormat(questXpPH) .. " xp/hr", lr, lg, lb, 0.5, 1.0, 0.7)
        end

        self:AddCompletedQuestsBreakdown()
    end,

    AddCompletedQuestsBreakdown = function(self)
        local qXP = (XToLevel.Player and XToLevel.Player.completedQuestXP) or 0
        local quests = (XToLevel.Player and XToLevel.Player.completedQuests) or {}
        if qXP <= 0 and #quests == 0 then return end

        local lr, lg, lb = self:GetLabelColor("playerQuests")
        local isReady = (XToLevel.Player and XToLevel.Player.isReadyToDing)
        if not isReady and XToLevel.Player then
            local curXP = (UnitXP and UnitXP("player")) or XToLevel.Player.currentXP or 0
            local maxXP = (UnitXPMax and UnitXPMax("player")) or XToLevel.Player.maxXP or 1
            if curXP + qXP >= maxXP and qXP > 0 then
                isReady = true
            end
        end

        GameTooltip:AddLine(" ")
        if isReady then
            GameTooltip:AddLine(L["* Ready to Ding! Turn in quests to level up *"] or "* Ready to Ding! Turn in quests to level up *", 0.35, 1.0, 0.35)
        end
        local label = L["Completed Quests"] or "Completed Quests"
        GameTooltip:AddDoubleLine(" " .. label .. ":", string.format("%d (%s xp)", #quests, XToLevel.Lib:NumberFormat(qXP)), lr, lg, lb, 0.95, 0.75, 0.15)
        local qList = (XToLevel.Player and XToLevel.Player.GetSortedCompletedQuests and XToLevel.Player:GetSortedCompletedQuests()) or quests
        for _, q in ipairs(qList) do
            local title = q.name or ("Quest #" .. tostring(q.questID or "?"))
            local inZone = XToLevel.Player and XToLevel.Player.IsQuestInCurrentZone and XToLevel.Player:IsQuestInCurrentZone(q)
            if inZone then
                GameTooltip:AddDoubleLine("   * " .. title, "+" .. XToLevel.Lib:NumberFormat(q.xp or 0) .. " xp", 0.35, 1.0, 0.35, 0.35, 1.0, 0.35)
            else
                GameTooltip:AddDoubleLine("   " .. title, "+" .. XToLevel.Lib:NumberFormat(q.xp or 0) .. " xp", 0.85, 0.85, 0.85, 0.95, 0.75, 0.15)
            end
        end
    end,
    

    AddDungeonInfo = function(self)
        local lr, lg, lb = self:GetLabelColor("playerDungeons")
        GameTooltip:AddDoubleLine(" " .. L['Dungeons'] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetAverageDungeonsRemaining()) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(XToLevel.Player:GetAverageDungeonXP(), 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
    end,
    

    AddDungeons = function(self)
        local lr, lg, lb = self:GetLabelColor("playerDungeons")
        if (# XToLevel.db.char.data.dungeonList) > 0 then
            local dungeons, latestData, averageRaw, averageFormatted, needed;
            
            dungeons = XToLevel.Player:GetDungeonsListed()
            latestData = XToLevel.Player:GetLatestDungeonDetails();
            
            if dungeons ~= nil then
                GameTooltip:AddLine(L['Dungeons Required'] .. ":")
                for rawName, count in pairs(dungeons) do
                    local name = (rawName == false or not rawName) and "Unknown" or rawName
                    averageRaw = XToLevel.Player:GetDungeonAverage(name)
                    if averageRaw > 0 then
                        averageFormatted = XToLevel.Lib:NumberFormat(XToLevel.Lib:round(averageRaw, 0))
                        needed = XToLevel.Player:GetKillsRequired(tonumber(averageRaw))
                        GameTooltip:AddDoubleLine(" ".. name .. ": " , needed .. " @ ".. averageFormatted .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
                    end
                end
                GameTooltip:AddLine(" ")
            end
            
            if XToLevel.db.char.data.dungeonList[1].inProgress then
                GameTooltip:AddLine(L['Current Dungeon'] .. ":")
            else
                GameTooltip:AddLine(L['Last Dungeon'] .. ":")
            end
            
            local dungeonName = nil
            if type(XToLevel.db.char.data.dungeonList[1].name) ~= "string" then
            	if GetRealZoneText() ~= nil then
            		XToLevel.db.char.data.dungeonList[1].name = GetRealZoneText()
            		dungeonName = XToLevel.db.char.data.dungeonList[1].name
        		else
        			dungeonName = "Unknown"
            	end
        	else
        		dungeonName = XToLevel.db.char.data.dungeonList[1].name
            end
            
            GameTooltip:AddDoubleLine(" ".. L['Name'] ..": " , dungeonName, lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
            GameTooltip:AddDoubleLine(" ".. L['Kills'] ..": " , XToLevel.Lib:NumberFormat(latestData.killCount) .." @ ".. XToLevel.Lib:NumberFormat(latestData.xpPerKill) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
            
            if latestData.rested > 0 then
            	local total = latestData.totalXP + latestData.rested
            	GameTooltip:AddDoubleLine(" ".. L['Total XP'] ..": " , XToLevel.Lib:NumberFormat(total) .. " (" .. XToLevel.Lib:NumberFormat(latestData.rested) .. " " .. L['XP Rested'] ..")", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
            else
            	GameTooltip:AddDoubleLine(" ".. L['Total XP'] ..": " , XToLevel.Lib:NumberFormat(latestData.totalXP), lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
            end
            dungeons = nil 
            latestData = nil 
            averageRaw = nil 
            averageFormatted = nil 
            needed = nil
        else
            GameTooltip:AddLine(L['Dungeons Required'] .. ":")
            GameTooltip:AddLine(" " .. L['No Dungeons Completed'], lr, lg, lb)
        end
    end,
    
    AddExperience = function(self)
        local lr, lg, lb = self:GetLabelColor("playerExperience")
        local xpProgress = XToLevel.Player:GetProgressAsPercentage()
        local xpProgressBars = XToLevel.Player:GetProgressAsBars()
        local xpNeededTotal = XToLevel.Player.maxXP - XToLevel.Player.currentXP
        local xpNeededActual = XToLevel.Player:GetKillsRequired(1) or "~"
		
        GameTooltip:AddDoubleLine(" " .. L["XP Progress"] .. ": " , XToLevel.Lib:ShrinkNumber(XToLevel.Player.currentXP) .. " / " .. XToLevel.Lib:ShrinkNumber(XToLevel.Player.maxXP) .. " [" .. tostring(xpProgress) .. "%" .. "]", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["XP Bars Remaining"] .. ": " , xpProgressBars .. " bars", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["XP Rested"] .. ": " , XToLevel.Lib:ShrinkNumber(XToLevel.Player:IsRested() or 0) .. " [" .. XToLevel.Lib:round(XToLevel.Player:GetRestedPercentage(1)) .. "%]", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.tooltip
        if not tCfg or tCfg.showRestedExhaustion ~= false then
            local forecast = XToLevel.Player and XToLevel.Player.GetRestedDepletionForecast and XToLevel.Player:GetRestedDepletionForecast()
            if forecast and forecast.killsRemaining then
                local text
                if forecast.secondsRemaining then
                    text = string.format("%s kills (~%s)", XToLevel.Lib:NumberFormat(forecast.killsRemaining), XToLevel.Lib:TimeFormat(forecast.secondsRemaining, true))
                else
                    text = string.format("%s kills", XToLevel.Lib:NumberFormat(forecast.killsRemaining))
                end
                local lr, lg, lb = self:GetLabelColor("playerExperience")
                GameTooltip:AddDoubleLine(" " .. (L and L["Rested Exhaustion:"] or "Rested Exhaustion:"), text, lr, lg, lb, 0.5, 0.75, 1.0)
                self:ResizeTooltip()
            end
        end
        GameTooltip:AddDoubleLine(" " .. L["Quest XP Required"] .. ": " , XToLevel.Lib:NumberFormat(xpNeededTotal) .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Kill XP Required"] .. ": " , XToLevel.Lib:NumberFormat(xpNeededActual) .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
    
        
        if XToLevel.Player.sessionXP and XToLevel.Player.sessionXP.tradeskill and XToLevel.Player.sessionXP.tradeskill > 0 then
            GameTooltip:AddLine(" ")
            local label = L["Session"] and L["Session"] .. " (Craft/Gather):" or "Session (Craft/Gather):"
            GameTooltip:AddDoubleLine(" " .. label, XToLevel.Lib:NumberFormat(XToLevel.Player.sessionXP.tradeskill) .. " xp", lr, lg, lb, 0.5, 1.0, 0.7)
        end

        self:AddCompletedQuestsBreakdown()

        xpProgress = nil
        xpNeededTotal = nil
        xpNeededActual = nil
    end,

    AddBattlegroundInfo = function(self)
        local lr, lg, lb = self:GetLabelColor("playerBGs")
        GameTooltip:AddDoubleLine(" " .. L["Battles"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetAverageBGsRemaining() or 0) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(XToLevel.Player:GetAverageBGXP(), 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Objectives"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Player:GetAverageBGObjectivesRemaining() or 0) .." @ ".. XToLevel.Lib:NumberFormat(XToLevel.Lib:round(XToLevel.Player:GetAverageBGObjectiveXP(), 0)) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
    end,
    

    AddBattles = function(self)
        local lr, lg, lb = self:GetLabelColor("playerBGs")
    	local bgs = XToLevel.Player:GetBattlegroundsListed()
        if bgs ~= nil and (# XToLevel.db.char.data.bgList) > 0 then
            local latestData, averageRaw, averageFormatted, needed;
            latestData = XToLevel.Player:GetLatestBattlegroundDetails();
            
            GameTooltip:AddLine(L['Battlegrounds Required'] .. ":")
                for rawName, count in pairs(bgs) do
                    local name = (rawName == false or not rawName) and "Unknown" or rawName
                    averageRaw = XToLevel.Player:GetBattlegroundAverage(name)
                    if averageRaw == 0 then
                        averageRaw = latestData.totalXP
                    end
                    averageFormatted = XToLevel.Lib:NumberFormat(XToLevel.Lib:round(averageRaw, 0))
                    needed = XToLevel.Player:GetQuestsRequired(tonumber(averageRaw))
                    GameTooltip:AddDoubleLine(" ".. name .. ": " , needed .. " @ ".. averageFormatted .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
                end
            GameTooltip:AddLine(" ")
            
           	if latestData ~= nil then
	            if XToLevel.db.char.data.bgList[1].inProgress then
	                GameTooltip:AddLine(L['Current Battleground'] .. ":")
	            else
	                GameTooltip:AddLine(L['Last Battleground'] .. ":")
	                if XToLevel.db.char.data.bgList[1].name ~= false then
	                    GameTooltip:AddDoubleLine(" ".. L['Name'] ..": " , XToLevel.db.char.data.bgList[1].name, lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
	                end
	            end
	            
	            GameTooltip:AddDoubleLine(" ".. L['Total XP'] ..": " , XToLevel.Lib:NumberFormat(latestData.totalXP), lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
	            GameTooltip:AddDoubleLine(" ".. L['Objectives'] ..": " , XToLevel.Lib:NumberFormat(latestData.objCount) .." @ ".. XToLevel.Lib:NumberFormat(latestData.xpPerObj) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
	            GameTooltip:AddDoubleLine(" ".. L['NPC Kills'] ..": " , XToLevel.Lib:NumberFormat(latestData.killCount) .." @ ".. XToLevel.Lib:NumberFormat(latestData.xpPerKill) .." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
            end
            bgs = nil 
            latestData = nil 
            averageRaw = nil 
            averageFormatted = nil 
            needed = nil
        else
            GameTooltip:AddLine(L['Battlegrounds Required'] .. ":")
            GameTooltip:AddLine(" " .. L['No Battles Fought'], lr, lg, lb)
        end
    end,
    

    AddPet = function(self)
        local lr, lg, lb = self:GetLabelColor("petDetails")
        GameTooltip:AddDoubleLine(" " .. L["Kills"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Pet:GetAverageKillsRemaining()).." @ "..XToLevel.Lib:NumberFormat(XToLevel.Lib:round(XToLevel.Pet:GetAverageKillXP(), 0)).." xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)     
    end,
    

    AddPetExperience = function(self)
        local lr, lg, lb = self:GetLabelColor("petDetails")
        local xpProgress = XToLevel.Pet:GetProgressAsPercentage(1) 
        local xpBars = XToLevel.Pet:GetProgressAsBars()
        
        GameTooltip:AddDoubleLine(" " .. L["XP Progress"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Lib:round((XToLevel.Pet.xp or 0))).." / "..XToLevel.Lib:NumberFormat(XToLevel.Lib:round((XToLevel.Pet.maxXP or 0))).." [".. tostring(xpProgress) .."%]", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["XP Bars Remaining"] .. ": " , tostring(xpBars) .. " bars", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        GameTooltip:AddDoubleLine(" " .. L["Kill XP Required"] .. ":" , XToLevel.Lib:NumberFormat(XToLevel.Lib:round((XToLevel.Pet.maxXP or 0) - (XToLevel.Pet.xp or 0))) .. " xp", lr, lg, lb, self.dataColor.r, self.dataColor.g, self.dataColor.b)
        xpProgress = nil
    end,
	
	
	AddTimerDetailes = function(self, mininmal)
		if XToLevel.db.profile.timer.enabled then
			
			local mode, timeToLevel, timePlayed, xpPerHour, totalXP = XToLevel.Player:GetTimerData()
			local configuredMode = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer and XToLevel.db.profile.timer.mode
			local showWarning = false
			if configuredMode == 4 then
				showWarning = (mode == nil)
			else
				showWarning = (mode ~= nil and mode ~= configuredMode)
			end
			
			if mode == nil then
				mode = L["Updating..."]
				timeToLevel = 0
				timePlayed = 0
				xpPerHour = "N/A"
				totalXP = "N/A"
			elseif configuredMode == 4 then
				mode = (XToLevel.Player and XToLevel.Player.GetTimerModeDisplayName and XToLevel.Player:GetTimerModeDisplayName()) or L["Auto"]
			elseif mode == 1 then
				mode = L["Session"]
			elseif mode == 2 then
				mode = L["Level"]
			elseif mode == 3 then
				mode = L["Kill Range"]
			end
			
			timeToLevel = XToLevel.Lib:TimeFormat(timeToLevel)
			if timeToLevel == "NaN" then
				timeToLevel = "Waiting for data..."
			end
            local clrDataR, clrDataG, clrDataB = self:GetLabelColor("timerData")
            if showWarning then
                GameTooltip:AddDoubleLine(" " .. L["Data"] .. ": ", mode, clrDataR, clrDataG, clrDataB, 1.0, 0.0, 0.0);
            else
                GameTooltip:AddDoubleLine(" " .. L["Data"] .. ": ", mode, clrDataR, clrDataG, clrDataB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
            end
            local clrTTLR, clrTTLG, clrTTLB = self:GetLabelColor("timerTTL")
			GameTooltip:AddDoubleLine(" " .. L["Time to level"] .. ": ", timeToLevel, clrTTLR, clrTTLG, clrTTLB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
			if not mininmal then
				GameTooltip:AddLine(" ")
			end
            local clrElapR, clrElapG, clrElapB = self:GetLabelColor("timerElapsed")
			GameTooltip:AddDoubleLine(" " ..L["Time elapsed"].. ": ", XToLevel.Lib:TimeFormat(timePlayed), clrElapR, clrElapG, clrElapB, self.dataColor.r, self.dataColor.g, self.dataColor.b);

            local tCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip or {}

			local totalPlayedSec, levelPlayedSec
			if XToLevel.Player and XToLevel.Player.GetTimePlayed then
				totalPlayedSec, levelPlayedSec = XToLevel.Player:GetTimePlayed()
			end
            if tCfg.showTotalTimePlayed ~= false then
                if totalPlayedSec then
                    local clrTPR, clrTPG, clrTPB = self:GetLabelColor("timerTotalPlayed")
                    GameTooltip:AddDoubleLine(" " .. L["Total Played"] .. ": ", XToLevel.Lib:TimeFormat(totalPlayedSec), clrTPR, clrTPG, clrTPB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
                elseif XToLevel.RequestTimePlayed then
                    XToLevel:RequestTimePlayed(false)
                end
                if levelPlayedSec and XToLevel.Player and XToLevel.Player.level and XToLevel.Player.maxLevel and XToLevel.Player.level < XToLevel.Player.maxLevel then
                    local clrLPR, clrLPG, clrLPB = self:GetLabelColor("timerLevelPlayed")
                    GameTooltip:AddDoubleLine(" " .. L["Level Played"] .. ": ", XToLevel.Lib:TimeFormat(levelPlayedSec), clrLPR, clrLPG, clrLPB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
                end
            end
            local cTimeSession = (XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.combatTime_accumulated) or 0
            local mTimeSession = (XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.movementTime_accumulated) or 0
            local oTimeSession = (XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.oocMovementTime_accumulated) or 0
            local iTimeSession = (XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.idleTime_accumulated) or 0
            local uTimeSession = (XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.unknownTime_accumulated) or 0
            local ld = XToLevel.db.char.data.levelData
            local cTimeLevel = (ld and ld.combatTime) or 0
            local mTimeLevel = (ld and ld.movementTime) or 0
            local oTimeLevel = (ld and ld.oocMovementTime) or 0
            local iTimeLevel = (ld and ld.idleTime) or 0
            local uTimeLevel = (ld and ld.unknownTime) or 0

            if tCfg.showCombatTime ~= false and (cTimeLevel > 0 or cTimeSession > 0) then
                local clrCR, clrCG, clrCB = self:GetLabelColor("timerCombat")
                GameTooltip:AddDoubleLine(L["Combat Time (level)"], XToLevel.Lib:TimeFormat(cTimeLevel), clrCR, clrCG, clrCB, 1.0, 0.4, 0.4);
                GameTooltip:AddDoubleLine(L["Combat Time (session)"], XToLevel.Lib:TimeFormat(cTimeSession), clrCR, clrCG, clrCB, 1.0, 0.4, 0.4);
            end
            if tCfg.showOocMovementTime ~= false and (oTimeLevel > 0 or oTimeSession > 0) then
                local clrOR, clrOG, clrOB = self:GetLabelColor("timerOocMovement")
                GameTooltip:AddDoubleLine(L["OOC Movement Time (level)"], XToLevel.Lib:TimeFormat(oTimeLevel), clrOR, clrOG, clrOB, 0.4, 0.8, 1.0);
                GameTooltip:AddDoubleLine(L["OOC Movement Time (session)"], XToLevel.Lib:TimeFormat(oTimeSession), clrOR, clrOG, clrOB, 0.4, 0.8, 1.0);
            end
            if tCfg.showIdleTime ~= false and (iTimeLevel > 0 or iTimeSession > 0) then
                local clrIR, clrIG, clrIB = self:GetLabelColor("timerIdle")
                GameTooltip:AddDoubleLine(L["Idle Time (level)"], XToLevel.Lib:TimeFormat(iTimeLevel), clrIR, clrIG, clrIB, 0.7, 0.7, 0.7);
                GameTooltip:AddDoubleLine(L["Idle Time (session)"], XToLevel.Lib:TimeFormat(iTimeSession), clrIR, clrIG, clrIB, 0.7, 0.7, 0.7);
            end
            if tCfg.showMovementTime ~= false and (mTimeLevel > 0 or mTimeSession > 0) then
                local clrMR, clrMG, clrMB = self:GetLabelColor("timerMovement")
                GameTooltip:AddDoubleLine(L["Movement Time (level)"], XToLevel.Lib:TimeFormat(mTimeLevel), clrMR, clrMG, clrMB, 0.4, 0.8, 1.0);
                GameTooltip:AddDoubleLine(L["Movement Time (session)"], XToLevel.Lib:TimeFormat(mTimeSession), clrMR, clrMG, clrMB, 0.4, 0.8, 1.0);
            end
            if tCfg.showUnknownTime ~= false and (uTimeLevel > 0 or uTimeSession > 0) then
                local clrUR, clrUG, clrUB = self:GetLabelColor("timerUnknown")
                GameTooltip:AddDoubleLine(L["Unknown Activity Time (level)"], XToLevel.Lib:TimeFormat(uTimeLevel), clrUR, clrUG, clrUB, 0.9, 0.7, 0.2);
                GameTooltip:AddDoubleLine(L["Unknown Activity Time (session)"], XToLevel.Lib:TimeFormat(uTimeSession), clrUR, clrUG, clrUB, 0.9, 0.7, 0.2);
            end
            
            
            
            
            
            
            
            
            local levelActive = cTimeLevel + oTimeLevel
            local levelObserved = levelActive + iTimeLevel + uTimeLevel
            local sessionActive = cTimeSession + oTimeSession
            local sessionObserved = sessionActive + iTimeSession + uTimeSession
            
            
            
            if tCfg.showActivityEfficiency ~= false then
                local clrER, clrEG, clrEB = self:GetLabelColor("timerEfficiency")
                if levelObserved > 0 then
                    local effLvl = XToLevel.Lib:round((levelActive / levelObserved) * 100, 1)
                    if effLvl > 100 then effLvl = 100 end
                    GameTooltip:AddDoubleLine(L["Activity Efficiency (level)"], effLvl .. "%", clrER, clrEG, clrEB, 0.4, 1.0, 0.4);
                end
                if sessionObserved > 0 then
                    local effSess = XToLevel.Lib:round((sessionActive / sessionObserved) * 100, 1)
                    if effSess > 100 then effSess = 100 end
                    GameTooltip:AddDoubleLine(L["Activity Efficiency (session)"], effSess .. "%", clrER, clrEG, clrEB, 0.4, 1.0, 0.4);
                end
            end
            local clrTXR, clrTXG, clrTXB = self:GetLabelColor("timerTotalXP")
			GameTooltip:AddDoubleLine(" " ..L["Total XP"] .. ": ", XToLevel.Lib:NumberFormat(totalXP), clrTXR, clrTXG, clrTXB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
            local clrXPR, clrXPG, clrXPB = self:GetLabelColor("timerXPPerHour")
			GameTooltip:AddDoubleLine(" " ..L["XP per hour"] .. ": ", XToLevel.Lib:NumberFormat(xpPerHour), clrXPR, clrXPG, clrXPB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
            local clrXNR, clrXNG, clrXNB = self:GetLabelColor("timerXPNeeded")
			GameTooltip:AddDoubleLine(" " ..L["XP Needed"] .. ": ", XToLevel.Lib:NumberFormat(XToLevel.Player.maxXP - XToLevel.Player.currentXP), clrXNR, clrXNG, clrXNB, self.dataColor.r, self.dataColor.g, self.dataColor.b);
			
            if XToLevel.db.profile.timer.showSmoothingDebug then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(L["Smoothing Debug"], 1.0, 0.82, 0.0)
                
                local tdata = XToLevel.db.char.data.timer
                local xpRemaining = (XToLevel.Player.maxXP or 1) - (XToLevel.Player.currentXP or 0)
                if xpRemaining < 0 then xpRemaining = 0 end
                
                
                local sessXP = XToLevel.Player.sessionXP or { total=0, kills=0, quests=0, tradeskill=0 }
                local tot = sessXP.total
                local k_r = tot > 0 and (sessXP.kills / tot) or 0
                local q_r = tot > 0 and (sessXP.quests / tot) or 0
                local ts_r = tot > 0 and (sessXP.tradeskill / tot) or 0

                local function getBreakdownStr(val)
                    return string.format("(K:%s Q:%s TS:%s)", 
                        XToLevel.Lib:ShrinkNumber(val * k_r), 
                        XToLevel.Lib:ShrinkNumber(val * q_r), 
                        XToLevel.Lib:ShrinkNumber(val * ts_r))
                end

                local function getTtlStr(val_hr)
                    if val_hr and val_hr > 0 then
                        local ttl_seconds = (xpRemaining / val_hr) * 3600
                        local formatted = XToLevel.Lib:TimeFormat(ttl_seconds)
                        if formatted == "NaN" then return L["Waiting..."] end
                        return formatted
                    else
                        return L["Waiting..."]
                    end
                end

                local cum = 0
                if timePlayed > 0 then cum = (tdata.total or 0) / timePlayed end
                
                local win = (XToLevel.db.profile.timer.movingAverageWindow or 5) * 60
                local recentXp = 0
                local cutoff = timePlayed - win
                
                
                if type(tdata.gains) == "table" then
                    for i = #tdata.gains, 1, -1 do
                        local gain = tdata.gains[i]
                        if type(gain) == "table" and type(gain.t) == "number" then
                            if gain.t >= cutoff then
                                recentXp = recentXp + (gain.xp or 0)
                            else
                                break
                            end
                        end
                    end
                end
                
                local actualWin = math.min(timePlayed, win)
                if actualWin < 1 then actualWin = 1 end
                local rol = recentXp / actualWin
                
                local sum = 0
                local b = tdata.smaBuckets or {}
                for _, v in ipairs(b) do sum = sum + (tonumber(v) or 0) end
                local c = #b
                if c == 0 then c = 1 end
                local sma = (sum / c) / 60
                
                local ema = tdata.ema or 0
                local iema = tdata.iema or 0
                local macdFast = tdata.macdFast or 0
                local macd = macdFast - ema

                
                local c_val = math.floor(cum * 3600)
                local r_val = math.floor(rol * 3600)
                local s_val = math.floor(sma * 3600)
                local e_val = math.floor(ema * 3600)
                local i_val = math.floor(iema * 3600)

                GameTooltip:AddDoubleLine("  1. Cumulative:", string.format("%s %s [TTL: %s]", XToLevel.Lib:NumberFormat(c_val), getBreakdownStr(c_val), getTtlStr(c_val)), 1, 1, 1, 0.8, 0.8, 0.8)
                GameTooltip:AddDoubleLine("  2. Rolling:", string.format("%s %s [TTL: %s]", XToLevel.Lib:NumberFormat(r_val), getBreakdownStr(r_val), getTtlStr(r_val)), 1, 1, 1, 0.8, 0.8, 0.8)
                GameTooltip:AddDoubleLine("  3. SMA:", string.format("%s %s [TTL: %s]", XToLevel.Lib:NumberFormat(s_val), getBreakdownStr(s_val), getTtlStr(s_val)), 1, 1, 1, 0.8, 0.8, 0.8)
                GameTooltip:AddDoubleLine("  4. EMA:", string.format("%s %s [TTL: %s]", XToLevel.Lib:NumberFormat(e_val), getBreakdownStr(e_val), getTtlStr(e_val)), 1, 1, 1, 0.8, 0.8, 0.8)
                GameTooltip:AddDoubleLine("  5. iEMA:", string.format("%s %s [TTL: %s]", XToLevel.Lib:NumberFormat(i_val), getBreakdownStr(i_val), getTtlStr(i_val)), 1, 1, 1, 0.8, 0.8, 0.8)
                
                local macdColorR, macdColorG, macdColorB = 1, 1, 1
                local macd_val = math.floor(macd * 3600)
                if macd_val > 0 then macdColorR, macdColorG, macdColorB = 0.2, 1, 0.2
                elseif macd_val < 0 then macdColorR, macdColorG, macdColorB = 1, 0.2, 0.2 end
                GameTooltip:AddDoubleLine("  MACD (Trend):", XToLevel.Lib:NumberFormat(macd_val), 1, 1, 1, macdColorR, macdColorG, macdColorB)
            end

			if showWarning and not mininmal then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L["No Kills Recorded"], 1.0, 0.0, 0.0, true)
			end

		else
			GameTooltip:AddDoubleLine(" Mode", "Disabled", self.labelColor.r, self.labelColor.g, self.labelColor.b, 1.0, 0.0, 0.0);
		end
	end,

    }