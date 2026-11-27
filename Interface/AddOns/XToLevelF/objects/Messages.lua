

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
