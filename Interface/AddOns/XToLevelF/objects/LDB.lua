local _, addonTable = ...
local ns = addonTable or (XToLevel and XToLevel._ns) or {}

local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end
})

XToLevel.LDB = 
{
    
    textPatterns = {
        default = "{kills}{$seperator: }{color=cfcfdf}{$label}:{/color} {progress}{$value}{/progress}{/kills}{quests}{$seperator: }{color=cfcfdf}{$label}:{/color} {progress}{$value}{/progress}{/quests}{dungeons}{$seperator: }{color=cfcfdf}{$label}:{/color} {progress}{$value}{/progress}{/dungeons}{bgs}{$seperator: }{color=cfcfdf}{$label}:{/color} {progress}{$value}{/progress}{/bgs}{bgo}{$seperator: }{color=cfcfdf}{$label}:{/color} {progress}{$value}{/progress}{/bgo}{xp}{$seperator: }{progress}[{$value}]{/progress}{/xp}{pet}{$seperator: }{color=cfcfdf}{$label}:{/color} {progress}{$value}{/progress}{/pet}{petxp}{$seperator: }{progress}[{$value}]{/progress}{/petxp}",
        minimal = "{kills}{progress}{$value}{/progress}{/kills}{quests}{color=cfcfdf}{$seperator:/}{/color}{progress}{$value}{/progress}{/quests}{dungeons}{color=cfcfdf}{$seperator:/}{/color}{progress}{$value}{/progress}{/dungeons}{bgs}{color=cfcfdf}{$seperator:/}{/color}{progress}{$value}{/progress}{/bgs}{xp}{color=cfcfdf}{$seperator:/}{/color}{progress}{$value}{/progress}{/xp}{pet}{color=cfcfdf}{$seperator:/}{/color}{progress}{$value}{/progress}{/pet}{petxp}{color=cfcfdf}{$seperator:/}{/color}{progress}{$value}{/progress}{/petxp}",
        minimal_dashed = "{kills}{progress}{$value}{/progress}{/kills}{quests}{color=cfcfdf}{$seperator:-}{/color}{progress}{$value}{/progress}{/quests}{dungeons}{color=cfcfdf}{$seperator:-}{/color}{progress}{$value}{/progress}{/dungeons}{bgs}{color=cfcfdf}{$seperator:-}{/color}{progress}{$value}{/progress}{/bgs}{xp}{color=cfcfdf}{$seperator:-}{/color}{progress}{$value}{/progress}{/xp}{pet}{color=cfcfdf}{$seperator:-}{/color}{progress}{$value}{/progress}{/pet}{petxp}{color=cfcfdf}{$seperator:-}{/color}{progress}{$value}{/progress}{/petxp}",
        brackets = "{kills}{progress}[{$value}]{/progress}{/kills}{quests}{progress}[{$value}]{/progress}{/quests}{dungeons}{progress}[{$value}]{/progress}{/dungeons}{bgs}{progress}[{$value}]{/progress}{/bgs}{xp}{progress}[{$value}]{/progress}{/xp}{pet}{$seperator:-}{progress}[{$value}]{/progress}{/pet}{petxp}{progress}[{$value}]{/progress}{/petxp}",
		countdown = "{xpnum}{color=cfcfdf}XP:{/color}{$seperator: }{progress}{$value}{/progress}{xp} {color=cfcfdf}({/color}{progress}{$value}{/progress}{color=cfcfdf}){/color}{/xp}{$seperator: }{/xpnum}{rested}{color=cfcfdf}R:{/color}{$seperator: }{progress}{$value}{/progress} {restedp}{color=cfcfdf}({/color}{progress}{$value}{/progress}{color=cfcfdf}){/color}{/restedp}{$seperator: }{/rested}{petxpnum}{$seperator: }{color=cfcfdf}Pet: {/color}{progress}{$value}{/progress} {petxp}{color=cfcfdf}({/color}{progress}{$value}{/progress}{color=cfcfdf}){/color}{/petxp}{/petxpnum}",
    },
    textTags = {
        [1] = { tag = "kills", label = 'init', value = '~', color = nil, },
        [2] = { tag = "quests", label = 'init', value = '~', color = nil, },
        [3] = { tag = "dungeons", label = 'init', value = '~', color = nil, }, 
        [4] = { tag = "bgs", label = 'init', value = '~', color = nil, }, 
        [5] = { tag = "bgo", label = 'init', value = '~', color = nil, }, 
        [6] = { tag = "xp", label = 'init', value = '~', color = nil, },
        [7] = { tag = "pet", label = 'init', value = '~', color = nil, },
        [8] = { tag = "petxp", label = 'init', value = '~', color = nil, },
		[9] = { tag = "restedp", label = 'init', value = '~', color = nil, },
		[10] = { tag = "rested", label = 'init', value = '~', color = nil, },
		[11] = { tag = "xpnum", label = 'init', value = '~', color = nil, },
		[12] = { tag = "petxpnum", label = 'init', value = '~', color = nil, },
		[13] = { tag = "restedkills", label = 'init', value = '~', color = nil, },
		[14] = { tag = "restedtime", label = 'init', value = '~', color = nil, },
    },

    
    dataObject = nil,
    mouseOver = false,
    cachedPattern = nil,
	
	
	timerObject = nil,
	timerMouseOver = false,
	timerLabelShown = nil,

    
    
    Initialize = function(self)
        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.enabled == false then
            return
        end
        
        local iconName = (UnitFactionGroup("player") == "Alliance") and "INV_Jewelry_TrinketPVP_01" or "INV_Jewelry_TrinketPVP_02"
        local ldb = LibStub:GetLibrary("LibDataBroker-1.1")
        self.dataObject = ldb:NewDataObject("XToLevel", {
            type = "data source",
            icon = "Interface\\Icons\\" .. iconName,
            text = "XToLevelF",
            label = XToLevel.db.profile.ldb.showLabel and L["XToLevel"] or nil,
            version = XToLevel.version or "Forever 1.16b",
            align = "right",
            ["X-Category"] = "Information"
        });
        ldb = nil;
        
        
        function self.dataObject:OnEnter()
            XToLevel.LDB.mouseOver = true;
            local a1, f1, a2 = XToLevel.Lib:FindAnchor(self);
            local footer = L['Click To Configure'] .. "\n" .. L['Ctrl+Left Click to open session details']
            XToLevel.Tooltip:Show(self, a1, f1, a2, footer);
        end
        function self.dataObject:OnLeave()
            XToLevel.LDB.mouseOver = false;
            XToLevel.Tooltip:Hide()
        end
        function self.dataObject:OnClick(button)
            if IsControlKeyDown and IsControlKeyDown() and button == "LeftButton" then
                if XToLevel.Visualizer then
                    XToLevel.Visualizer:Toggle()
                end
            else
			    XToLevel.Config:Open("ldb")
            end
        end
        
        self:BuildAndCachePattern()
        self:Update();
		
		self:InitializeTimer()
    end,
	
	InitializeTimer = function(self)
		
        local ldb = LibStub:GetLibrary("LibDataBroker-1.1")
        self.timerObject = ldb:NewDataObject("TimeToLevel", {
            type = "data source",
            icon = "Interface\\Icons\\inv_misc_pocketwatch_01",
            text = L["Updating..."],
            label = XToLevel.db.profile.ldb.showLabel and L["TimeToLevel"] or nil,
            version = XToLevel.version or "Forever 1.16b",
            align = "right",
			["X-Category"] = "Information"
        });
        ldb = nil;
        
        
        function self.timerObject:OnEnter()
            XToLevel.LDB.timerMouseOver = true;
            local a1, f1, a2 = XToLevel.Lib:FindAnchor(self);
            local footer = L['Click To Configure'] .. "\n" .. L['Ctrl+Left Click to open session details']
            XToLevel.Tooltip:Show(self, a1, f1, a2, footer, "timer");
        end
        function self.timerObject:OnLeave()
            XToLevel.LDB.timerMouseOver = false;
            XToLevel.Tooltip:Hide()
        end
        function self.timerObject:OnClick(button)
            if IsControlKeyDown and IsControlKeyDown() and button == "LeftButton" then
                if XToLevel.Visualizer then
                    XToLevel.Visualizer:Toggle()
                end
            elseif button == "RightButton" then
			    XToLevel.Config:Open("timer")
            else
                XToLevel.Player:ToggleTimerPause()
            end
        end
		
		self:UpdateTimer()
	end,
	
	
    
    GeneratePattern = function(self)
        if ((XToLevel.Player.level < XToLevel.Player.maxLevel) or XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) then
            local showPlayer, showPet, playerProgress, playerProgressColor, petProgress, petProgressColor;
            local newText, useColors, isFirst, sPos, ePost, value, rest, attributes, out;
        
            showPlayer = XToLevel.Player.isActive and (XToLevel.Player.level < XToLevel.Player.maxLevel)
            showPet = XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive
            
            
            if showPlayer then
                playerProgress = XToLevel.Lib:round(XToLevel.Player.currentXP / XToLevel.Player.maxXP * 100, 1)
                playerProgressColor = XToLevel.Lib:GetProgressColor_Soft(playerProgress)
            end
                
            if showPet then
                petProgress = XToLevel.Pet:GetProgressAsPercentage(1)
                petProgressColor = XToLevel.Lib:GetProgressColor_Soft(petProgress)
            end
            
            
            newText = self.textPatterns.default
            if XToLevel.db.profile.ldb.textPattern ~= nil then
                if XToLevel.db.profile.ldb.textPattern == "custom" then
                    newText = XToLevel.db.char.customPattern or "Please choose a pattern."
                    
                    
                    newText = string.gsub(newText, '<(%w+) ?(.-)>', function(tag, attr)
                        attributes = {
                            label = false,
                            post = false,
                            seperator = false,
                        }
                        
                        for key, value in pairs(attributes) do
                            sPos, ePost, value, rest = string.find(attr, key ..'="([^"]-)"')
                            if value ~= nil then
                                attributes[key] = value
                            end
                        end
                        
                        out = "{".. tag .."}"
                        if attributes.seperator then
                            out = out .. "{$seperator:" .. attributes.seperator .."}"
                        end
                        if attributes.label then
                            out = out .. attributes.label ..": "
                        end
                        out = out .. "{progress}{$value}"
                        if attributes.post then
                            out = out .. attributes.post or nil
                        end
                        out = out .. "{/progress}{/" .. tag .."}"
                        return out
                    end)
                else
                    newText = self.textPatterns[XToLevel.db.profile.ldb.textPattern]
                end
            end
            
            
            if XToLevel.db.profile.ldb.allowTextColor then 
                newText = string.gsub(newText, "{color=([0-9A-Fa-f]+)}(.-){/color}", "|cFF%1%2|r")
            else
                newText = string.gsub(newText, "{color=[0-9A-Fa-f]+}(.-){/color}", "%1")
            end
            
            
            useColors = (XToLevel.db.profile.ldb.allowTextColor and XToLevel.db.profile.ldb.text.colorValues)
            self.textTags = {
                [1] = {
                    tag = "kills",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Kills"] ) or L["Kills Short"],
                    value = (showPlayer and '$$kills$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                },
                [2] = { 
                    tag = "quests",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Quests"] ) or L["Quests Short"],
                    value = (showPlayer and '$$quests$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                }, 
                [3] = { 
                    tag = "dungeons",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Dungeons"] ) or L["Dungeons Short"],
                    value = ((showPlayer and UnitLevel("Player") >= 15) and '$$dungeons$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                }, 
                [4] = { 
                    tag = "bgs",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Battles"] ) or L["Battles Short"],
                    value = ((showPlayer and UnitLevel("Player") >= 10) and '$$bgs$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                }, 
                [5] = { 
                    tag = "bgo",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Objectives"] ) or L["Objectives Short"],
                    value = ((showPlayer and UnitLevel("Player") >= 10) and '$$bgo$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                }, 
                [6] = { 
                    tag = "xp",
                    label = L["XP"],
                    value = (showPlayer and ('$$xp$$')) or nil,
                    color = (XToLevel.db.profile.ldb.allowTextColor and '$$playercolor$$') or nil,
                },
                [7] = { 
                    tag = "pet",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Pet"] ) or L["Pet Short"],
                    value = (showPet and '$$pet$$') or nil,
                    color = (useColors and '$$petcolor$$') or nil,
                },
                [8] = { 
                    tag = "petxp",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Pet XP"] ) or L["Pet XP Short"],
                    value = (showPet and '$$petxp$$') or nil,
                    color = (XToLevel.db.profile.ldb.allowTextColor and '$$petcolor$$') or nil,
                },
				[9] = { 
                    tag = "restedp",
                    label =(XToLevel.db.profile.ldb.text.verbose and L["Rested"] ) or L["Rested Short"],
                    value = (showPlayer and '$$restedp$$') or nil,
                    color = (XToLevel.db.profile.ldb.allowTextColor and '$$playercolor$$') or nil,
                },
				[10] = { 
                    tag = "rested",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Rested"] ) or L["Rested Short"],
                    value = (showPlayer and '$$rested$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                },
				[11] = { 
                    tag = "xpnum",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["XP"] ) or L["XP"],
                    value = (showPlayer and '$$xpnum$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                },
				[12] = { 
                    tag = "petxpnum",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Pet XP"] ) or L["Pet XP Short"],
                    value = (showPet and '$$petxpnum$$') or nil,
                    color = (useColors and '$$petcolor$$') or nil,
                },
				[13] = { 
                    tag = "restedkills",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Rested Kills"]) or L["Rested Kills Short"],
                    value = (showPlayer and '$$restedkills$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                },
				[14] = { 
                    tag = "restedtime",
                    label = (XToLevel.db.profile.ldb.text.verbose and L["Rested Time"]) or L["Rested Time Short"],
                    value = (showPlayer and '$$restedtime$$') or nil,
                    color = (useColors and '$$playercolor$$') or nil,
                },
            }
            
            
            isFirst = true
            for i, object in ipairs(self.textTags) do
                if XToLevel.db.profile.ldb.text[object.tag] and object.value ~= nil then
                    newText = string.gsub(newText, "{".. object.tag .."}(.-){/".. object.tag .."}", function(str)
                        str = string.gsub(str, "{$label}", object.label)
                        str = string.gsub(str, "{$value}", object.value)
                        if object.color ~= nil then
                            str = string.gsub(str, "{progress}(.-){/progress}", "|cFF".. object.color .."%1|r")
                        else
                            str = string.gsub(str, "{progress}(.-){/progress}", "%1")
                        end
                        if isFirst then
                            str = string.gsub(str, "{$seperator(.-)}", "")
                        else
                            str = string.gsub(str, "{$seperator:?(.-)}", "%1")
                        end
                        return str
                    end)
                    isFirst = false
                else
                    newText = string.gsub(newText, "{".. object.tag .."}.-{/".. object.tag .."}", '')
                end
            end
            
            
            showPlayer = nil; showPet = nil; playerProgress = nil; playerProgressColor = nil; petProgress = nil; petProgressColor = nil;
            useColors = nil; isFirst = nil; sPos = nil; ePost = nil; value = nil; rest = nil; attributes = nil; out = nil;
            
            return newText
        else
            
            if XToLevel.db.profile.ldb.allowTextColor then
                return "|cFFaaaaaaInactive|r"
            else
                return "Inactive"
            end
        end
    end,
	
	
    
    
    
    TokenizePattern = function(self, pattern)
        if type(pattern) ~= "string" then return nil end

        local tokens, pos = {}, 1
        while true do
            local s, e, tag = string.find(pattern, "%$%$([%a_]+)%$%$", pos)
            if not s then s, e, tag = string.find(pattern, "%%%%([%a_]+)%%%%", pos) end
            if not s then break end
            if s > pos then
                tokens[#tokens + 1] = { literal = string.sub(pattern, pos, s - 1) }
            end
            tokens[#tokens + 1] = { tag = tag }
            pos = e + 1
        end
        if pos <= #pattern then
            tokens[#tokens + 1] = { literal = string.sub(pattern, pos) }
        end
        return tokens
    end,

    
    
    RenderPattern = function(self, tokens, values)
        if not tokens then return nil end
        local parts, n = {}, #tokens
        for i = 1, n do
            local token = tokens[i]
            if token.literal then
                parts[i] = token.literal
            else
                local value = values[token.tag]
                parts[i] = (value ~= nil and value ~= false) and tostring(value) or ""
            end
        end
        return table.concat(parts, "", 1, n)
    end,

	
    
    BuildAndCachePattern = function(self)
        self.cachedPattern = self:GeneratePattern()
        self.cachedTokens = self:TokenizePattern(self.cachedPattern)

        local required = {}
        for _, token in ipairs(self.cachedTokens or {}) do
            if token.tag then required[token.tag] = true end
        end
        self.cachedTagSet = required
    end,

    
    
    Update = function(self)
        local pTime = XToLevel.ProfileStart and XToLevel:ProfileStart()
        if not self.dataObject then
            if pTime then XToLevel:ProfileStop("LDB:Update", pTime) end
            return false;
        end

        if XToLevel.db.profile.ldb.showLabel then
            self.dataObject.label = L["XToLevel"]
        else
            self.dataObject.label = nil
        end

        if XToLevel.db.profile.ldb.showIcon then
            local iconName = (UnitFactionGroup("player") == "Alliance") and "INV_Jewelry_TrinketPVP_01" or "INV_Jewelry_TrinketPVP_02"
            self.dataObject.icon = "Interface\\Icons\\" .. iconName
        else
            self.dataObject.icon = nil
        end

        if XToLevel.db.profile.ldb.showText then
            local tokens = self.cachedTokens
            if not tokens then
                if pTime then XToLevel:ProfileStop("LDB:Update", pTime) end
                return
            end

            local required = self.cachedTagSet
            if not required then
                required = {}
                for _, token in ipairs(tokens) do
                    if token.tag then required[token.tag] = true end
                end
                self.cachedTagSet = required
            end

            local values = {}

            if (XToLevel.Player.level < XToLevel.Player.maxLevel) then
                local playerProgress = nil
                local function getPlayerProgress()
                    if not playerProgress then
                        playerProgress = XToLevel.Player:GetProgressAsPercentage(0)
                    end
                    return playerProgress
                end

                if required.playercolor then
                    values.playercolor = XToLevel.Lib:GetProgressColor_Soft(getPlayerProgress())
                end
                if required.kills then
                    values.kills = (XToLevel.Lib:round(XToLevel.Player:GetAverageKillsRemaining()) or "~")
                end
                if required.quests then
                    values.quests = (XToLevel.Lib:round(XToLevel.Player:GetAverageQuestsRemaining()) or "~")
                end
                if required.dungeons then
                    values.dungeons = (XToLevel.Lib:round(XToLevel.Player:GetAverageDungeonsRemaining()) or "~")
                end

                if required.xp then
                    if XToLevel.db.profile.ldb.text.xpAsBars then
                        values.xp = tostring(XToLevel.Player:GetProgressAsBars()) .. " " .. L['Bars']
                    else
                        local progressDisplay = getPlayerProgress()
                        if XToLevel.db.profile.ldb.text.xpCountdown then
                            progressDisplay = 100 - progressDisplay
                        end
                        values.xp = progressDisplay .. "%"
                    end
                end

                if required.xpnum then
                    local xpnum = XToLevel.db.profile.ldb.text.xpCountdown and XToLevel.Player:GetXpRemaining() or XToLevel.Player.currentXP
                    values.xpnum = XToLevel.db.profile.ldb.text.xpnumFormat and XToLevel.Lib:ShrinkNumber(xpnum) or XToLevel.Lib:round(xpnum)
                end

                if required.bgs then
                    values.bgs = (XToLevel.Lib:round(XToLevel.Player:GetAverageBGsRemaining()) or "~")
                end
                if required.bgo then
                    values.bgo = (XToLevel.Lib:round(XToLevel.Player:GetAverageBGObjectivesRemaining()) or "~")
                end

                if required.rested then
                    if XToLevel.db.profile.ldb.text.xpnumFormat then
                        values.rested = (XToLevel.Lib:ShrinkNumber(XToLevel.Player.restedXP) or "~")
                    else
                        values.rested = (XToLevel.Lib:round(XToLevel.Player.restedXP) or "~")
                    end
                end
                if required.restedp then
                    if XToLevel.db.profile.ldb.text.xpAsBars then
                        local restedbars = XToLevel.Lib:round(XToLevel.Lib:round(XToLevel.Player:GetRestedPercentage()) / 5, 0, false)
                        values.restedp = restedbars .. " " .. L['Bars']
                    else
                        local rp = XToLevel.Lib:round(XToLevel.Player:GetRestedPercentage(1))
                        values.restedp = (rp ~= nil) and (rp .. "%") or "~"
                    end
                end

                if required.restedkills or required.restedtime then
                    local forecast = XToLevel.Player and XToLevel.Player.GetRestedDepletionForecast and XToLevel.Player:GetRestedDepletionForecast()
                    if forecast then
                        if required.restedkills then
                            values.restedkills = (forecast.killsRemaining and XToLevel.Lib:NumberFormat(forecast.killsRemaining)) or "~"
                        end
                        if required.restedtime then
                            values.restedtime = (forecast.secondsRemaining and XToLevel.Lib:TimeFormat(forecast.secondsRemaining, true)) or "~"
                        end
                    else
                        if required.restedkills then
                            values.restedkills = "~"
                        end
                        if required.restedtime then
                            values.restedtime = "~"
                        end
                    end
                end
            end
            
            

            if XToLevel.Pet and (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) then
                local petProgress = nil
                local function getPetProgress()
                    if not petProgress then
                        petProgress = XToLevel.Pet:GetProgressAsPercentage(1)
                    end
                    return petProgress
                end

                if required.petcolor then
                    values.petcolor = XToLevel.Lib:GetProgressColor_Soft(getPetProgress())
                end
                if required.pet then
                    values.pet = (XToLevel.Lib:round(XToLevel.Pet:GetAverageKillsRemaining()) or "~")
                end
                if required.petxp then
                    if XToLevel.db.profile.ldb.text.xpAsBars then
                        values.petxp = tostring(XToLevel.Pet:GetProgressAsBars()) .. " " .. L['Bars']
                    else
                        local progressDisplay = getPetProgress()
                        if XToLevel.db.profile.ldb.text.xpCountdown then
                            progressDisplay = 100 - progressDisplay
                        end
                        values.petxp = progressDisplay .. "%"
                    end
                end

                if required.petxpnum then
                    local petnum = (XToLevel.db.profile.ldb.text.xpCountdown and XToLevel.Pet:GetXpRemaining() or XToLevel.Pet.xp) or 0
                    values.petxpnum = XToLevel.db.profile.ldb.text.xpnumFormat and XToLevel.Lib:ShrinkNumber(petnum) or XToLevel.Lib:round(petnum)
                end
            end

            local text = self:RenderPattern(tokens, values)

            
            
            if text ~= self.lastText then
                self.lastText = text
                self.dataObject.text = text
            end
        else
            self.lastText = nil
            self.dataObject.text = nil
        end
        if pTime then XToLevel:ProfileStop("LDB:Update", pTime) end
    end,
	
	UpdateTimer = function(self, precomputedTimeToLevel, hasPrecomputed)
        if not self.timerObject then return end 
		if XToLevel.db.profile.ldb.showLabel ~= self.timerLabelShown then
			self.timerObject.label = XToLevel.db.profile.ldb.showLabel and L["TimeToLevel"] or nil
			self.timerLabelShown = XToLevel.db.profile.ldb.showLabel
		end
		if XToLevel.db.profile.timer.enabled then
			local timeToLevel = precomputedTimeToLevel
			if not hasPrecomputed then
				local mode, calculated = XToLevel.Player:GetTimerData()
				timeToLevel = calculated
			end
			timeToLevel = XToLevel.Lib:TimeFormat(timeToLevel)
			if timeToLevel == "NaN" then
				timeToLevel = "Waiting for data..."
			end
            if XToLevel.db.char.data.timer.paused then
                timeToLevel = "|cFFFF0000[PAUSED]|r " .. timeToLevel
            end
			self.timerObject.text = timeToLevel;
		else
			self.timerObject.text = "|cFFFF0000Disabled|r"
		end
	end,
}
