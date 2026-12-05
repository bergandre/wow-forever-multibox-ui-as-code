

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

XToLevel.Messages = 
{  
    
    printStyle = {
        white = { r=1.0, g=1.0, b=1.0, group=54, addToStart=false },
        gray = { r=0.5, g=0.5, b=0.5, group=53, addToStart=false }
    },
    
    
    
    Print = function(self, message, style, color)
 		local r, g, b = unpack(color or {1, 1, 1});
        if style == nil then
            style = self.printStyle.white
        end
        DEFAULT_CHAT_FRAME:AddMessage(message, r, g, b, style.group, style.addToStart);
    end,
	
	PrintTable = function(self, tbl, recursionLevel)
		if type(tbl) ~= "table" then return end
		recursionLevel = recursionLevel or 0
		local indent = string.rep("  ", recursionLevel)
		self:Debug(indent .. "Table {")
		for i, row in pairs(tbl) do
			local rowType = type(row)
			if rowType == "table" then
				self:PrintTable(row, recursionLevel + 1)
			elseif rowType == "boolean" then
				self:Debug(indent .. "  [" .. tostring(i) .. "] boolean: " .. (row and "True" or "False"))
			elseif rowType == "nil" then
				self:Debug(indent .. "  [" .. tostring(i) .. "] nil")
			else
				self:Debug(indent .. "  [" .. tostring(i) .. "] " .. rowType .. ": '" .. tostring(row) .. "'")
			end 
		end
		self:Debug(indent .. "}")
	end,
	
	
	
	Debug = function(self, message)
		if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.showDebug then
			if type(message) == "table" then
				self:PrintTable(message)
			else
				self:Print(tostring(message), self.printStyle.gray, {0.5, 0.5, 0.5})
			end
		end
	end,

    
    
    
    Floating = 
    {
        killStyle =  { r=0.5, g=1.0, b=0.7, group=56, fade=5 },
		petStyle =  { r=1.0, g=0.7, b=0.5, group=57, fade=5 },
        questStyle = { r=0.5, g=1.0, b=0.7, group=56, fade=5 },
        levelStyle = { r=0.35, g=1.0, b=0.35, group=56, fade=6 },
        
        
        
        PrintKill = function(self, mobName, mobsRequired)
            if XToLevel.db.profile.messages.playerFloating then
                local message = mobsRequired .." ".. mobName .. L["Kills Needed"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerKill, self.killStyle)
            end
        end,
		
		
		
		PrintPetKill = function(self, petName, mobName, mobsRequired)
            if XToLevel.db.profile.messages.petFloating then
                local message = mobsRequired .. " " .. mobName .. L["Pet Kills Needed"] .. petName
                self:Print(message, XToLevel.db.profile.messages.colors.petKill, self.petStyle)
            end
        end,
        
        
        
        PrintQuest = function(self, questsRequired)
            if XToLevel.db.profile.messages.playerFloating then
                local message = questsRequired .. L["Quests Needed"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerQuest, self.questStyle)
            end
        end,
		
		
		
		PrintBattleground = function(self, bgsRequired)
            if XToLevel.db.profile.messages.playerFloating then
                local message = bgsRequired .. L["Battlegrounds Needed"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerBattleground, self.questStyle)
            end
        end,
		
		
		PrintBGObjective = function(self, bgsRequired)
            if XToLevel.db.profile.messages.playerFloating and XToLevel.db.profile.messages.bgObjectives then
                local message = bgsRequired .. L["Battleground Objectives Needed"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerBattleground, self.questStyle)
            end
        end,
        
        
        
        PrintDungeon = function(self, remaining)
            if XToLevel.db.profile.messages.playerFloating then
                local message = remaining .. L["Dungeons Needed"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerDungeon, self.questStyle)
            end
        end,
        
        
        
        PrintLevel = function(self, level)
            if XToLevel.db.profile.messages.playerFloating then
                local message = L["Level Reached"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerLevel, self.levelStyle)
            end
        end,
        
        
        
        PrintPetLevel = function(self, petName)
            if XToLevel.db.profile.messages.petFloating then
                local message = petName .. L["Pet Level Reached"]
                self:Print(message, XToLevel.db.profile.messages.colors.playerLevel, self.levelStyle)
            end
        end,
        
        
        
        Print = function(self, text, color, style)
        	local r, g, b = unpack(color or {1, 0.75, 0.35})
			if type(style) ~= "table" then
				style = self.questStyle
			end
            UIErrorsFrame:AddMessage(text, r, g, b, style.group, style.fade);
        end
    },
    
    
    
    
    
    
    
    System =
    {
        infoStyle  = { r=0.0, g=1.0, b=0.0, group=54, addToStart=false },
        warnStyle  = { r=1.0, g=0.6, b=0.0, group=54, addToStart=false },

        
        
        Info = function(self, message)
            local msgs = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.messages
            if msgs and msgs.systemChat == false then return end
            if not DEFAULT_CHAT_FRAME then return end
            DEFAULT_CHAT_FRAME:AddMessage(message)
        end,
    },

    
    
    
    Chat = 
    {
        killStyle =  { r=0.5, g=1.0, b=0.7, group=56, addToStart=false },
		petStyle =  { r=1.0, g=0.7, b=0.5, group=57, fade=5, addToStart=false },
        questStyle = { r=0.5, g=1.0, b=0.7, group=56, addToStart=false },
        levelStyle = { r=0.35, g=1.0, b=0.35, group=56, addToStart=false},
        
        
        
        PrintKill = function(self, mobName, mobsRequired)
            if XToLevel.db.profile.messages.playerChat then
                local message = mobsRequired .." ".. mobName .. L["Kills Needed"]
                XToLevel.Messages:Print(message, self.killStyle, XToLevel.db.profile.messages.colors.playerKill)
            end
        end,
		
		
		
		PrintPetKill = function(self, petName, mobName, mobsRequired)
            if XToLevel.db.profile.messages.petChat then
                local message = mobsRequired .. " " .. mobName .. L["Pet Kills Needed"] .. petName
                XToLevel.Messages:Print(message, self.petStyle, XToLevel.db.profile.messages.colors.petKill)
            end
        end,
        
        
        
        PrintQuest = function(self, questsRequired)
            if XToLevel.db.profile.messages.playerChat then
                local message = questsRequired .. L["Quests Needed"]
                XToLevel.Messages:Print(message, self.questStyle, XToLevel.db.profile.messages.colors.playerQuest)
            end
        end,
		
		
		
		PrintBattleground = function(self, bgsRequired)
            if XToLevel.db.profile.messages.playerChat then
                local message = bgsRequired .. L["Battlegrounds Needed"]
                XToLevel.Messages:Print(message, self.questStyle, XToLevel.db.profile.messages.colors.playerBattleground)
            end
        end,
		
		
		PrintBGObjective = function(self, bgsRequired)
            if XToLevel.db.profile.messages.playerChat and XToLevel.db.profile.messages.bgObjectives then
                local message = bgsRequired .. L["Battleground Objectives Needed"]
                XToLevel.Messages:Print(message, self.questStyle, XToLevel.db.profile.messages.colors.playerBattleground)
            end
        end,
        
        
        
        PrintDungeon = function(self, remaining)
            if XToLevel.db.profile.messages.playerChat then
                local message = remaining .. L["Dungeons Needed"]
                XToLevel.Messages:Print(message, self.questStyle, XToLevel.db.profile.messages.colors.playerDungeon)
            end
        end,
        
        
        
        PrintLevel = function(self, level)
            if XToLevel.db.profile.messages.playerChat then
                local message = L["Level Reached"]
                XToLevel.Messages:Print(message, self.levelStyle, XToLevel.db.profile.messages.colors.playerLevel)
            end
        end,
        
        
        
        PrintPetLevel = function(self, petName)
            if XToLevel.db.profile.messages.petChat then
                local message = petName .. L["Pet Level Reached"]
                XToLevel.Messages:Print(message, self.levelStyle, XToLevel.db.profile.messages.colors.playerLevel)
            end
        end,
    },

    
    TriggerReadyToDing = function(self, questXP, questCount)
        local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.messages
        if not p then return end

        
        if p.readyToDingPulse ~= false and XToLevel.Average and XToLevel.Average.PulseFrame then
            XToLevel.Average:PulseFrame()
        end

        
        if p.readyToDingFloating and self.Floating then
            local text = (L and L["Ready to Ding! Complete quest turn-ins will grant enough XP to level up."])
                or "Ready to Ding! Complete quest turn-ins will grant enough XP to level up."
            local color = (p.colors and p.colors.readyToDing) or {1.0, 0.82, 0.0, 1.0}
            self.Floating:Print(text, color, self.Floating.levelStyle)
        end

        
        if p.readyToDingChat then
            local formattedXP = (XToLevel.Lib and XToLevel.Lib.NumberFormat and XToLevel.Lib:NumberFormat(questXP or 0)) or tostring(questXP or 0)
            local template = (L and L["Ready to Ding! Turn in completed quests to level up (%s XP ready)."])
                or "Ready to Ding! Turn in completed quests to level up (%s XP ready)."
            local text = string.format(template, formattedXP)
            local color = (p.colors and p.colors.readyToDing) or {1.0, 0.82, 0.0, 1.0}
            self:Print(text, self.printStyle.white, color)
        end

        
        if p.readyToDingSound and PlaySound then
            local soundID = (SOUNDKIT and SOUNDKIT.AUCTION_WINDOW_OPEN) or 5274
            pcall(PlaySound, soundID)
        end
    end,

    
    
    
    
    BuildAutoLevelSummary = function(self, level, rec)
        if not rec or type(rec) ~= "table" then return nil end
        local lvl = tonumber(level) or rec.level or 1
        local totalT = math.max(1, tonumber(rec.activeTime) or tonumber(rec.totalTime) or ((tonumber(rec.soloTime) or 0) + (tonumber(rec.partyTime) or 0)) or 1)

        local lib = XToLevel and XToLevel.Lib
        local timeFmt = (lib and lib.TimeFormat) and function(t) return lib:TimeFormat(t) end or function(t) return tostring(math.floor(t or 0)) .. "s" end
        local numFmt = (lib and lib.NumberFormat) and function(n) return lib:NumberFormat(n) end or function(n) return tostring(n or 0) end
        local sanitize = function(s)
            if lib and lib.SanitizeChatString then return lib:SanitizeChatString(s) end
            if XToLevel and XToLevel.Visualizer and XToLevel.Visualizer.SanitizeChatString then
                return XToLevel.Visualizer:SanitizeChatString(s)
            end
            s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[\r\n\t]+", " ")
            if #s > 254 then s = string.sub(s, 1, 251) .. "..." end
            return s
        end

        
        local combatT = tonumber(rec.combatTime) or 0
        local moveT = tonumber(rec.oocMovementTime)
        if moveT == nil then moveT = tonumber(rec.movementTime) or 0 end
        local idleT = tonumber(rec.idleTime) or 0
        local unknownT = tonumber(rec.unknownTime) or 0
        local observed = combatT + moveT + idleT + unknownT

        local cbtPct, movPct, idlPct = 0, 0, 0
        if observed > 0 then
            cbtPct = math.floor((combatT / observed) * 100 + 0.5)
            movPct = math.floor((moveT / observed) * 100 + 0.5)
            idlPct = math.floor((idleT / observed) * 100 + 0.5)
        end

        
        local soloT = tonumber(rec.soloTime) or 0
        local partyT = tonumber(rec.partyTime) or 0
        local spTotal = soloT + partyT
        local soloPct, grpPct = 100, 0
        if spTotal > 0 then
            soloPct = math.floor((soloT / spTotal) * 100 + 0.5)
            if soloPct > 100 then soloPct = 100 end
            if soloPct < 0 then soloPct = 0 end
            grpPct = 100 - soloPct
        end

        
        local benchPart = nil
        if XToLevel and XToLevel.Player and XToLevel.Player.GetFastestLevelBenchmark then
            local bestTime, bestName = XToLevel.Player:GetFastestLevelBenchmark(lvl)
            if type(bestTime) == "number" and bestTime > 0 and bestName and bestName ~= "" then
                local diff = totalT - bestTime
                local pct = math.floor((math.abs(diff) / bestTime) * 100 + 0.5)
                if diff < 0 and pct > 0 then
                    benchPart = string.format(L["Level Summary Faster"], pct, bestName)
                elseif diff > 0 and pct > 0 then
                    benchPart = string.format(L["Level Summary Slower"], pct, bestName)
                else
                    benchPart = string.format(L["Level Summary Tied"], bestName)
                end
            end
        end

        local parts = {
            string.format(L["Level Summary Header"], lvl, timeFmt(totalT)),
            string.format(L["Level Summary Activity"], cbtPct, movPct, idlPct),
        }
        if benchPart then
            table.insert(parts, benchPart)
        end
        table.insert(parts, string.format(L["Level Summary Playstyle"], soloPct, grpPct))

        local msg = sanitize(table.concat(parts, " | "))

        local function tryAppend(segment)
            if not segment or segment == "" then return end
            local candidate = sanitize(msg .. " | " .. segment)
            if #candidate <= 254 and not candidate:find("%.%.%.$") then
                msg = candidate
            end
        end

        
        local eatT = math.floor((tonumber(rec.eatingTime) or 0) + 0.5)
        local drinkT = math.floor((tonumber(rec.drinkingTime) or 0) + 0.5)
        if eatT > 0 and drinkT > 0 then
            tryAppend(string.format(L["Level Summary Eat Drink"], timeFmt(eatT), timeFmt(drinkT)))
        elseif eatT > 0 then
            tryAppend(string.format(L["Level Summary Eat"], timeFmt(eatT)))
        elseif drinkT > 0 then
            tryAppend(string.format(L["Level Summary Drink"], timeFmt(drinkT)))
        end

        local totalXP = tonumber(rec.totalXP) or ((tonumber(rec.soloXP) or 0) + (tonumber(rec.partyXP) or 0))
        if totalXP and totalXP > 0 then
            local pace = math.floor((totalXP / totalT) * 3600)
            if pace > 0 then
                tryAppend(string.format(L["Level Summary Pace"], numFmt(pace)))
            end
        end

        local deathCount = (type(rec.deaths) == "table" and #rec.deaths) or tonumber(rec.totalDeaths) or 0
        if deathCount == 1 then
            tryAppend(L["Level Summary Death Single"])
        elseif deathCount > 1 then
            tryAppend(string.format(L["Level Summary Deaths"], deathCount))
        end

        local questsCount = tonumber(rec.totalQuests) or tonumber(rec.questsCount) or 0
        if questsCount > 0 then
            tryAppend(string.format(L["Level Summary Quests"], questsCount))
        end

        return msg
    end,

    
    SendAutoLevelSummary = function(self, level, rec)
        local msgs = XToLevel and XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.messages
        if not msgs or msgs.autoLevelSummary ~= true then return false end

        local summary = self:BuildAutoLevelSummary(level, rec)
        if not summary or summary == "" then return false end

        local channel = msgs.autoLevelSummaryChannel or "SELF"
        local inGroup = (IsInGroup and IsInGroup()) or ((GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) > 0)
        local sendChat = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage

        if channel == "PARTY" and inGroup and sendChat then
            local chatType = "PARTY"
            if LE_PARTY_CATEGORY_INSTANCE and IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
                chatType = "INSTANCE_CHAT"
            end
            pcall(sendChat, summary, chatType)
            return true, chatType, summary
        end

        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00" .. summary .. "|r")
        end
        return true, "SELF", summary
    end,

    
    ScheduleAutoLevelSummary = function(self, level, rec)
        local msgs = XToLevel and XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.messages
        if not msgs or msgs.autoLevelSummary ~= true then return false end

        local delay = tonumber(msgs.autoLevelSummaryDelay) or 2
        if delay < 1 then delay = 1 elseif delay > 6 then delay = 6 end

        local function fire()
            if XToLevel and XToLevel.Messages and XToLevel.Messages.SendAutoLevelSummary then
                XToLevel.Messages:SendAutoLevelSummary(level, rec)
            end
        end

        if C_Timer and C_Timer.After then
            C_Timer.After(delay, fire)
            return true, delay
        elseif XToLevel and XToLevel.timer and XToLevel.timer.ScheduleTimer then
            XToLevel.timer:ScheduleTimer(fire, delay)
            return true, delay
        else
            fire()
            return true, 0
        end
    end,

    TriggerRestedExhausted = function(self)
        local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.messages
        if not p then return end

        local color = (p.colors and p.colors.restedExhausted) or {0.5, 0.75, 1.0, 1.0}

        
        if p.restedExhaustedChat then
            local msg = (L and L["Rested XP exhausted. Normal XP rates now apply."])
                or "Rested XP exhausted. Normal XP rates now apply."
            local tag = "|cFF80C0FF[XToLevel]|r "
            if DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage(tag .. msg, color[1], color[2], color[3])
            end
        end

        
        if p.restedExhaustedFloating and self.Floating then
            local text = (L and L["Rested XP Exhausted!"]) or "Rested XP Exhausted!"
            self.Floating:Print(text, color, self.Floating.levelStyle or { r=0.5, g=0.75, b=1.0, group=56, fade=6 })
        end

        
        if p.restedExhaustedSound and PlaySound then
            local soundID = (SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_ABANDON_QUEST) or 882
            pcall(PlaySound, soundID)
        end
    end,
}
