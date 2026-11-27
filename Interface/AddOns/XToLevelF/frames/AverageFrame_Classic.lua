if XToLevel.AverageFrameAPI == nil then
    XToLevel.AverageFrameAPI = { }
end

XToLevel.AverageFrameAPI["Classic"] = 
{
    isMoving = false,
    window = nil,
    backdrop = {
        bgFile = "Interface\\TutorialFrame\\TutorialFrameBackground",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    },
    lines = {},
    textMargin = 5,
    lineSpacing = 2,
    lastTooltip = nil,
    playerProgressColor = "0088ff",
    petProgressColor = "0088ff",
    labelColor = "ffffff",

    
    Initialize = function(self)
        if XToLevel_AverageFrame_Classic ~= nil then
            self.window = XToLevel_AverageFrame_Classic
            self.frame = XToLevel_AverageFrame_Classic
            local scale = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and tonumber(XToLevel.db.profile.averageDisplay.scale)) or 1.0
            if scale < 0.5 then scale = 0.5 elseif scale > 2.0 then scale = 2.0 end
            if self.window.SetScale then
                self.window:SetScale(scale)
            end
            if BackdropTemplateMixin and not self.window.SetBackdrop then
                Mixin(self.window, BackdropTemplateMixin)
                if self.window.OnBackdropLoaded then
                    self.window:OnBackdropLoaded()
                end
            end
            if XToLevel.Average and XToLevel.Average.RestorePosition then
                XToLevel.Average:RestorePosition(self.window)
            end
            self:CreateLines()
            self:Update()
            
            
        else
            console:log("The classic average window is not loaded!")
        end
    end,
    
    
    
    
    GetPoint = function(self)
        return self.window:GetPoint()
    end,
    
    
    
    
    SetAnchor = function(self, point, relativeTo, relativePoint, xOfs, yOfs)
        self.window:ClearAllPoints()
        self.window:SetPoint(point, relativeTo, relativePoint, xOfs, yOfs)
    end,
    
    AlignTo = function(self, anchorFrame)
        local point, relativeTo, relativePoint, xOfs, yOfs = anchorFrame:GetPoint()
        self.window:ClearAllPoints()
        self.window:SetPoint(point, relativeTo, relativePoint, xOfs, yOfs)
        if self.window.SetUserPlaced then
            self.window:SetUserPlaced(false)
        end
        self:Update()
    end,
    
    
    ShowTooltip = function(self, mode)
        if not self.isMoving and XToLevel.db.profile.averageDisplay.tooltip then
	        local footer = (XToLevel.db.profile.general.allowSettingsClick and (L['Right Click To Configure'] .. "\n" .. L['Ctrl+Left Click to open session details'])) or L['Ctrl+Left Click to open session details']
	        local childPoint, parentFrame, parentPoint = XToLevel.Lib:FindAnchor(self.window);
	        
            if parentPoint ~= "TOP" and parentPoint ~= "BOTTOM" then
				parentPoint = XToLevel.Lib:ReverseAnchor(parentPoint)
	        end
	        if XToLevel.db.profile.averageDisplay.combineTooltip then
	            XToLevel.Tooltip:Show(self.window, childPoint, parentFrame, parentPoint, footer);
            else
                XToLevel.Tooltip:Show(self.window, childPoint, parentFrame, parentPoint, footer, mode);
                self.lastTooltip = mode
            end
	    end
    end,
    
    
    
    Hide = function(self)
        local win = self.window or XToLevel_AverageFrame_Classic
        if win and win.Hide then win:Hide() end
        if XToLevel.BuffReminder and XToLevel.BuffReminder.badgeContainer then
            XToLevel.BuffReminder.badgeContainer:Hide()
        end
    end,

    
    
    HideTooltip = function(self)
        XToLevel.Tooltip:Hide()
        if not self.isMoving then
            self.lastTooltip = nil
        end
    end,
    
    
    StartDrag = function(self)
        if not self.isMoving and XToLevel.db.profile.general.allowDrag then
            self.window:StartMoving();
            self:HideTooltip()
            self.isMoving = true
        end
    end,
    
    
    
    StopDrag = function(self)
        if self.isMoving then
            local frame = self.window or XToLevel_AverageFrame_Classic
            frame:StopMovingOrSizing();
            self.isMoving = false
            local scale = (frame.GetScale and frame:GetScale()) or 1.0
            if scale <= 0 then scale = 1.0 end
            local left = frame.GetLeft and frame:GetLeft()
            local top = frame.GetTop and frame:GetTop()
            if left and top and frame.ClearAllPoints and UIParent then
                frame:ClearAllPoints()
                frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
                if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
                    XToLevel.db.profile.averageDisplay.position = {
                        point = "TOPLEFT",
                        relativePoint = "BOTTOMLEFT",
                        x = left * scale,
                        y = top * scale,
                    }
                end
            end
            if frame.SetUserPlaced then
                frame:SetUserPlaced(false)
            end
            self:ShowTooltip(self.lastTooltip)
        end
    end,
    
    
    
    
    Update = function(self)
        local scale = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and tonumber(XToLevel.db.profile.averageDisplay.scale)) or 1.0
        if scale < 0.5 then scale = 0.5 elseif scale > 2.0 then scale = 2.0 end
        local win = self.window or XToLevel_AverageFrame_Classic
        if win and win.SetScale then
            if not win.GetScale or win:GetScale() ~= scale then
                local oldScale = (win.GetScale and win:GetScale()) or 1.0
                local left = win.GetLeft and win:GetLeft()
                local top = win.GetTop and win:GetTop()
                if left and top and oldScale > 0 and scale > 0 and win.ClearAllPoints and UIParent then
                    local uiLeft = left * oldScale
                    local uiTop = top * oldScale
                    win:SetScale(scale)
                    win:ClearAllPoints()
                    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", uiLeft / scale, uiTop / scale)
                    if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
                        XToLevel.db.profile.averageDisplay.position = {
                            point = "TOPLEFT",
                            relativePoint = "BOTTOMLEFT",
                            x = uiLeft,
                            y = uiTop,
                        }
                    end
                else
                    win:SetScale(scale)
                end
                if win.SetUserPlaced then
                    win:SetUserPlaced(false)
                end
            end
        end

        if XToLevel.db.profile.averageDisplay.mode == 2 then
            XToLevel_AverageFrame_Classic:Show()
            
            
            if XToLevel.db.profile.averageDisplay.backdrop then
                if self.window.SetBackdrop then
                    self.window:SetBackdrop(self.backdrop);
                    self.window:SetBackdropColor(0.0, 0.75, 0.5, 0.75);
                    self.window:SetBackdropBorderColor(0.0, 0.0, 0.0, 1.0);
                end
            else
                if self.window.SetBackdrop then
                    self.window:SetBackdrop(nil);
                end
            end
            
            if not self.window or not self.lines then
                return
            end

            self:UpdateLineVisibility()
            self:UpdateLinePositions()
            self:UpdateFrameSize()

            if XToLevel.BuffReminder then
                XToLevel.BuffReminder:UpdateDisplay(self.frame or self.window or XToLevel_AverageFrame_Classic)
            end
        else
            XToLevel_AverageFrame_Classic:Hide()
            if XToLevel.BuffReminder and XToLevel.BuffReminder.badgeContainer then
                XToLevel.BuffReminder.badgeContainer:Hide()
            end
        end
        if XToLevel.GhostRace then
            XToLevel.GhostRace:Update()
        end
    end,
    
    
    
    UpdateLineVisibility = function(self)
        if XToLevel.db.profile.averageDisplay.header then
            self.lines.header:Show()
        end
        if true then
	        if not XToLevel.Player.isActive then
	            self.lines.playerKills:Hide()
	            self.lines.playerQuests:Hide()
	        else
	            self.lines.playerKills:Show()
	            self.lines.playerQuests:Show()
	        end
	        if not (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) then
	            self.lines.petKills:Hide()
	        else
	            self.lines.petKills:Show()
	        end
	        if not XToLevel.Player.isActive or (XToLevel.Player:GetAverageDungeonsRemaining() == nil or not XToLevel.Lib:ShowDungeonData()) then
	            self.lines.playerDungeons:Hide()
	        else
	            self.lines.playerDungeons:Show()
	        end
	        if not XToLevel.Player.isActive or (XToLevel.Player:GetAverageBGsRemaining() == nil or not XToLevel.Lib:ShowBattlegroundData()) then
	            self.lines.playerBGs:Hide()
	        else
	            self.lines.playerBGs:Show()
	        end
	        if not XToLevel.Player.isActive or (XToLevel.Player:GetAverageBGObjectivesRemaining() == nil or not XToLevel.Lib:ShowBattlegroundData()) then
	            self.lines.playerBGOs:Hide()
	        else
	            self.lines.playerBGOs:Show()
	        end
	        
	        if XToLevel.Player.isActive and XToLevel.db.profile.averageDisplay.progress then
	            self.lines.playerProgress:Show()
	        else
	            self.lines.playerProgress:Hide()
	        end
	        if (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) and XToLevel.db.profile.averageDisplay.petProgress then
	            self.lines.petProgress:Show()
	        else
	            self.lines.petProgress:Hide()
	        end
        end
    end,
    
    
    
    UpdateLinePositions = function(self)
        
        
        local iLines = {}
        for eName, eElem in pairs(self.lines) do
            iLines[eElem.tabIndex] = { name=eName, elem=eElem }
        end
        
        local nextAnchor = self.window
        local nextMarginV = self.textMargin
        local nextMarginH = self.textMargin
        local nextPoint = "TOPLEFT"
        local currentIndent =  -nextMarginH
        for index, value in ipairs(iLines) do
            local name = value.name
            local elem = value.elem
            
            elem:ClearAllPoints()
            if XToLevel.db.profile.averageDisplay[name] and elem:IsShown() then
                
                if nextAnchor.group == elem.group then
                    nextMarginH = 0
                else
                    currentIndent = currentIndent + nextMarginH
                end
                elem:SetPoint("TOPLEFT", nextAnchor, nextPoint, nextMarginH, -nextMarginV)
                elem.lineIndent = currentIndent
                
                nextAnchor = elem
                nextMarginV = self.lineSpacing
                nextPoint = "BOTTOMLEFT"
            else
                elem:Hide()
            end
        end
    end,
    
    
    
    UpdateFrameSize = function(self)
        
        local maxWidth = 0
        local totalHeight = self.textMargin * 2
        for name, value in pairs(self.lines) do
            if value:IsVisible() then
                local currentWidth = value.text:GetWidth() + (value.lineIndent or 0)
                
                if currentWidth  > maxWidth then
                    maxWidth = currentWidth
                end
                totalHeight = totalHeight + value:GetHeight() + self.lineSpacing
            end
        end
        
        
        for name, value in pairs(self.lines) do
            value:SetWidth(maxWidth)
        end
        
        
        local totalWidth = maxWidth + (self.textMargin * 2)
        self.window:SetWidth(totalWidth)
        self.window:SetHeight(totalHeight)
    end,
    
    
    
    CreateLine = function(self, lineName, group, tabIndex, toolTip, initalValue, fontStringTemplate)
        self.lines[lineName] = CreateFrame("Frame", "XToLevel_AverageFrame_Classic_" .. lineName, self.window)
        self.lines[lineName]:EnableMouse(true)
        self.lines[lineName]:SetMovable(true)
        self.lines[lineName].group = group
        self.lines[lineName].tabIndex = tabIndex
        self.lines[lineName].text = self.lines[lineName]:CreateFontString(nil, 'OVERLAY', fontStringTemplate)
        self.lines[lineName].text:SetText(initalValue)
        self.lines[lineName].actualWidth = self.lines[lineName].text:GetWidth()
        self.lines[lineName]:SetHeight(self.lines[lineName].text:GetHeight())
        self.lines[lineName]:SetWidth(self.lines[lineName].text:GetWidth())
        if toolTip ~= nil then
            self.lines[lineName]:SetScript("OnEnter", function() self:ShowTooltip(toolTip) end)
            self.lines[lineName]:SetScript("OnLeave", function() self:HideTooltip() end)
        end
        self.lines[lineName]:SetScript("OnMouseDown", function()self:StartDrag() end)
        self.lines[lineName]:SetScript("OnMouseUp", function(lineSelf, button) 
            self:StopDrag()
            if IsControlKeyDown and IsControlKeyDown() and (button or arg1) == "LeftButton" then
                if XToLevel.Visualizer then
                    XToLevel.Visualizer:Toggle()
                end
            elseif (button or arg1) == "RightButton" and XToLevel.db.profile.general.allowSettingsClick then
                XToLevel.Config:Open("window")
            end
        end)
    end,
    
    
    CreateLines = function(self)
        
        self:CreateLine('header', 'header', 1, nil, 'XToLevelF', 'XToLevel_h1')
        self:CreateLine('playerKills', 'player', 2, 'kills', L["Kills"], 'XToLevel_span')
        self:CreateLine('playerQuests', 'player', 3, 'quests', L["Quests"], 'XToLevel_span')
        self:CreateLine('playerDungeons', 'player', 4, 'dungeons', L["Dungeons"], 'XToLevel_span')
        self:CreateLine('playerBGs', 'player', 5, 'bg', L["Battles"], 'XToLevel_span')
        self:CreateLine('playerBGOs', 'player', 6, 'bg', L["Objectives"], 'XToLevel_span')
        self:CreateLine('playerProgress', 'player', 7, 'experience', L["XP Percent"], 'XToLevel_span')
        self:CreateLine('petKills', 'player', 8, 'pet', L["Pet"], 'XToLevel_span')
        self:CreateLine('petProgress', 'player', 9, 'pet xp', L["Pet XP"], 'XToLevel_span')
    end,
    
    
    
    WriteToLine = function(self, lineName, labelName, value, color)
        if self.lines[lineName] ~= nil and type(self.lines[lineName].text) == "table" then
            
            if color ~= nil then
                local playerProgressColor = XToLevel.Lib:GetProgressColor(XToLevel.Player:GetProgressAsPercentage())
                self.lines[lineName].text:SetText("|cFF".. self.labelColor .. tostring((XToLevel.db.profile.averageDisplay.verbose and L[labelName]) or L[labelName .. " Short"]) .. ':|r |cFF'.. color .. tostring(value) .."|r")
            else
                self.lines[lineName].text:SetText(((XToLevel.db.profile.averageDisplay.verbose and L[labelName]) or L[labelName .. " Short"]) .. ': ' .. tostring(value))
            end
            self.lines[lineName]:SetHeight(self.lines[lineName].text:GetHeight())
            self.lines[lineName]:SetWidth(self.lines[lineName].text:GetWidth())
        else
            return false
        end
    end,
    
    
    OnEvent = function(self)
        return true
    end,
    
    
    
    GetTextColor = function(self, type)
        if XToLevel.db.profile.averageDisplay.colorText then
            if type == "player" then
                return XToLevel.Lib:GetProgressColor(XToLevel.Player:GetProgressAsPercentage());
            elseif type == "pet" then
                return XToLevel.Lib:GetProgressColor(XToLevel.Pet:GetProgressAsPercentage());
            else
                console:log("Unable to determine the color to use. Type '" .. tostring(type) .."' is not valid")
                return nil
            end
        else
            return nil
        end
    end,

    
    SetKills = function(self, value)
        self:WriteToLine("playerKills", "Kills", value, self:GetTextColor("player"))
    end,
    
    
    SetQuests = function(self, value)
        self:WriteToLine("playerQuests", "Quests", value, self:GetTextColor("player"))
    end,
    
    
    SetDungeons = function(self, value)
        self:WriteToLine("playerDungeons", "Dungeons", value, self:GetTextColor("player"))
    end,
    
    
    SetBattles = function(self, value)
        self:WriteToLine("playerBGs", "Battles", value, self:GetTextColor("player"))
    end,
    
    
    SetObjectives = function(self, value)
        self:WriteToLine("playerBGOs", "Objectives", value, self:GetTextColor("player"))
    end,

    
    
    SetProgress = function(self, percent)
        if XToLevel.db.profile.averageDisplay.progressAsBars then
            local barsRemaining = XToLevel.Player:GetProgressAsBars()
            self:WriteToLine("playerProgress", "XP Bars", barsRemaining .. " " .. L["Bars"], self:GetTextColor("player")) 
        else 
            self:WriteToLine("playerProgress", "XP Percent", percent .. "%", self:GetTextColor("player")) 
        end
    end,
    
    
    
    SetTimer = function(self, value)
        return true
    end,
    
    
    SetPetKills = function(self, value)
        self:WriteToLine("petKills", "Pet", value, self:GetTextColor("pet"))
    end,
    
    
    SetPetProgress = function(self, percent)
        
        if XToLevel.db.profile.averageDisplay.progressAsBars then
            local barsRemaining = XToLevel.Pet:GetProgressAsBars()
            self:WriteToLine("petProgress", "Pet Bars", barsRemaining .. " " .. L["Bars"], self:GetTextColor("pet"))
        else
            self:WriteToLine("petProgress", "Pet XP", percent .. "%", self:GetTextColor("pet"))
        end
    end,

    
    Pulse = function(self)
        local win = self.window or XToLevel_AverageFrame_Classic
        if not win or not win.CreateTexture then return end
        if not self.pulseHighlight then
            local hl = win:CreateTexture(nil, "OVERLAY", nil, 7)
            if hl then
                if hl.SetAllPoints then hl:SetAllPoints(win) end
                if hl.SetColorTexture then
                    hl:SetColorTexture(1.0, 0.82, 0.0, 0.0)
                end
                self.pulseHighlight = hl
            end
        end
        local hl = self.pulseHighlight
        if not hl or not hl.Show or not hl.SetAlpha then return end
        hl:Show()
        hl:SetAlpha(0.0)

        local elapsed = 0
        local duration = 0.9
        local half = duration * 0.5
        if not self.pulseAnimFrame and CreateFrame then
            self.pulseAnimFrame = CreateFrame("Frame")
        end
        local animFrame = self.pulseAnimFrame or win
        if animFrame and animFrame.SetScript then
            animFrame:SetScript("OnUpdate", function(f, dt)
                elapsed = elapsed + (dt or 0.016)
                if elapsed >= duration then
                    if hl.SetAlpha then hl:SetAlpha(0.0) end
                    if hl.Hide then hl:Hide() end
                    if f.SetScript then f:SetScript("OnUpdate", nil) end
                else
                    local alpha
                    if elapsed < half then
                        alpha = (elapsed / half) * 0.55
                    else
                        alpha = (1 - (elapsed - half) / half) * 0.55
                    end
                    if hl.SetAlpha then hl:SetAlpha(alpha) end
                end
            end)
        end
    end,
}