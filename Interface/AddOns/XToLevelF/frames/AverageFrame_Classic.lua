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

local console = (ns and ns.console) or (XToLevel and XToLevel.console) or {
    log = function(_, message)
        if XToLevel and XToLevel.Messages and XToLevel.Messages.Debug then
            XToLevel.Messages:Debug(message)
        end
    end
}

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
        if self.xpBarFrame and self.xpBarFrame.Hide then self.xpBarFrame:Hide() end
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

        local level = UnitLevel and UnitLevel("player")
        local maxLevel = XToLevel.Player and XToLevel.Player.GetMaxLevel and XToLevel.Player:GetMaxLevel()
        local belowCap = (type(level) ~= "number" or type(maxLevel) ~= "number" or level < maxLevel)

        if XToLevel.db.profile.averageDisplay.mode == 2 and belowCap then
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

            self:UpdateXPBarLayout()
        else
            XToLevel_AverageFrame_Classic:Hide()
            if self.xpBarFrame and self.xpBarFrame.Hide then self.xpBarFrame:Hide() end
            if XToLevel.BuffReminder and XToLevel.BuffReminder.badgeContainer then
                XToLevel.BuffReminder.badgeContainer:Hide()
            end
            if XToLevel.GhostRace then
                local grCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace
                if grCfg and grCfg.dockMode == "detached" then
                    XToLevel.GhostRace:Update()
                elseif XToLevel.GhostRace.container then
                    XToLevel.GhostRace.container:Hide()
                end
                XToLevel.GhostRace.lastDockMetrics = nil
                XToLevel.GhostRace.lastDockAnchor = nil
            end
        end
    end,
    
    
    
    UpdateLineVisibility = function(self)
        if XToLevel.db.profile.averageDisplay.header then
            self.lines.header:Show()
        else
            self.lines.header:Hide()
        end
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
        if self.lines.playerTimer then
            if XToLevel.Player.isActive and XToLevel.db.profile.timer.enabled and XToLevel.db.profile.averageDisplay.playerTimer then
                self.lines.playerTimer:Show()
            else
                self.lines.playerTimer:Hide()
            end
        end
        if (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) and XToLevel.db.profile.averageDisplay.petProgress then
            self.lines.petProgress:Show()
        else
            self.lines.petProgress:Hide()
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
        self:CreateLine('playerTimer', 'player', 8, 'timer', L["Timer"], 'XToLevel_span')
        self:CreateLine('petKills', 'player', 9, 'pet', L["Pet"], 'XToLevel_span')
        self:CreateLine('petProgress', 'player', 10, 'pet xp', L["Pet XP"], 'XToLevel_span')
    end,
    
    
    
    WriteToLine = function(self, lineName, labelName, value, color)
        if self.lines[lineName] ~= nil and type(self.lines[lineName].text) == "table" then
            local displayVal = (value ~= nil) and tostring(value) or "~"
            if color ~= nil then
                self.lines[lineName].text:SetText("|cFF".. self.labelColor .. tostring((XToLevel.db.profile.averageDisplay.verbose and L[labelName]) or L[labelName .. " Short"]) .. ':|r |cFF'.. color .. displayVal .."|r")
            else
                self.lines[lineName].text:SetText(((XToLevel.db.profile.averageDisplay.verbose and L[labelName]) or L[labelName .. " Short"]) .. ': ' .. displayVal)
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
        if self.lines and self.lines.playerTimer and type(self.lines.playerTimer.text) == "table" then
            local label = XToLevel.db.profile.averageDisplay.verbose and (L["Timer"] or "Timer") or (rawget(L, "Timer Short") or "TTL")
            local color = self:GetTextColor("player")
            local textVal = (value ~= nil) and tostring(value) or "N/A"
            if color ~= nil then
                self.lines.playerTimer.text:SetText("|cFF" .. self.labelColor .. tostring(label) .. ":|r |cFF" .. color .. textVal .. "|r")
            else
                self.lines.playerTimer.text:SetText(tostring(label) .. ": " .. textVal)
            end
            self.lines.playerTimer:SetHeight(self.lines.playerTimer.text:GetHeight())
            self.lines.playerTimer:SetWidth(self.lines.playerTimer.text:GetWidth())
        end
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

    
    InitializeXPBar = function(self)
        if self.xpBarFrame then return end
        local parent = self.window or XToLevel_AverageFrame_Classic
        if not parent then return end

        local f = CreateFrame("Button", "XToLevel_AverageFrame_Classic_XPBar", parent)
        if f.SetFrameLevel and parent.GetFrameLevel then
            f:SetFrameLevel(parent:GetFrameLevel() + 2)
        end
        if f.EnableMouse then f:EnableMouse(true) end
        if f.RegisterForClicks then f:RegisterForClicks("RightButtonUp", "LeftButtonUp") end
        if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end

        if f.SetScript then
            f:SetScript("OnDragStart", function(barSelf)
                self:StartDrag()
            end)
            f:SetScript("OnDragStop", function(barSelf)
                self:StopDrag()
            end)
            f:SetScript("OnMouseUp", function(barSelf, button)
                if IsControlKeyDown and IsControlKeyDown() and (button or arg1) == "LeftButton" then
                    if XToLevel.Visualizer then
                        XToLevel.Visualizer:Toggle()
                    end
                elseif XToLevel.db.profile.general.allowSettingsClick and (button or arg1) == "RightButton" then
                    XToLevel.Config:Open("window")
                end
            end)
            f:SetScript("OnEnter", function(barSelf)
                self:UpdateXPBar()
                self:ShowXPBarTooltip(barSelf)
            end)
            f:SetScript("OnLeave", function(barSelf)
                if GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == barSelf then
                    GameTooltip:Hide()
                end
            end)
        end

        local function createTex(layer, subLevel, r, g, b, a)
            if not f.CreateTexture then
                return {
                    SetPoint = function() end,
                    ClearAllPoints = function() end,
                    SetAllPoints = function() end,
                    SetHeight = function() end,
                    SetWidth = function() end,
                    SetColorTexture = function() end,
                    SetDrawLayer = function() end,
                    Show = function() end,
                    Hide = function() end,
                }
            end
            local tex = f:CreateTexture(nil, layer, nil, subLevel)
            if tex.SetDrawLayer then
                tex:SetDrawLayer(layer, subLevel or 0)
            end
            if r and tex.SetColorTexture then
                tex:SetColorTexture(r, g, b, a)
            end
            return tex
        end

        
        local track = createTex("BACKGROUND", nil, 0.06, 0.06, 0.08, 0.90)
        track:SetAllPoints(f)
        self.xpBarTrack = track

        
        local bTop = createTex("BORDER", 1, 0.15, 0.15, 0.15, 0.8)
        bTop:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        bTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        bTop:SetHeight(1)
        self.xpBarBorderTop = bTop

        local bBottom = createTex("BORDER", 1, 0.15, 0.15, 0.15, 0.8)
        bBottom:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        bBottom:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        bBottom:SetHeight(1)
        self.xpBarBorderBottom = bBottom

        local bLeft = createTex("BORDER", 1, 0.15, 0.15, 0.15, 0.8)
        bLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        bLeft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        bLeft:SetWidth(1)
        self.xpBarBorderLeft = bLeft

        local bRight = createTex("BORDER", 1, 0.15, 0.15, 0.15, 0.8)
        bRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        bRight:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        bRight:SetWidth(1)
        self.xpBarBorderRight = bRight

        
        local rest = createTex("ARTWORK", 1, 0.2, 0.5, 0.9, 0.6)
        self.xpBarRest = rest

        local quest = createTex("ARTWORK", 2, 0.9, 0.7, 0.1, 0.6)
        self.xpBarQuest = quest

        local fill = createTex("ARTWORK", 3, 0.3, 0.5, 0.9, 0.8)
        self.xpBarFill = fill

        
        local pbTrack = createTex("OVERLAY", 1, 0.1, 0.1, 0.1, 0.5)
        self.xpBarPBTrack = pbTrack

        local pbSolo = createTex("OVERLAY", 1, 0.2, 0.8, 0.2, 0.7)
        self.xpBarPBSolo = pbSolo

        local pbParty = createTex("OVERLAY", 1, 0.2, 0.6, 1.0, 0.7)
        self.xpBarPBParty = pbParty

        local pb = createTex("OVERLAY", 2, 1.0, 0.82, 0.0, 0.75)
        self.xpBarPB = pb

        
        local pbcTrack = createTex("OVERLAY", 1, 0.1, 0.1, 0.1, 0.5)
        self.xpBarPBcTrack = pbcTrack

        local pbcSolo = createTex("OVERLAY", 1, 0.2, 0.8, 0.2, 0.7)
        self.xpBarPBcSolo = pbcSolo

        local pbcParty = createTex("OVERLAY", 1, 0.2, 0.6, 1.0, 0.7)
        self.xpBarPBcParty = pbcParty

        local pbc = createTex("OVERLAY", 2, 0.3, 0.8, 1.0, 0.75)
        self.xpBarPBc = pbc

        self.xpBarFrame = f
    end,

    
    ShowXPBarTooltip = function(self, barFrame)
        if not XToLevel.db.profile.averageDisplay.tooltip then return end
        local curXP = UnitXP and UnitXP("player") or (XToLevel.Player and XToLevel.Player.currentXP) or 0
        local maxXP = UnitXPMax and UnitXPMax("player") or (XToLevel.Player and XToLevel.Player.maxXP) or 1
        if maxXP <= 0 then maxXP = 1 end
        local xpPct = curXP / maxXP
        local questXP = (XToLevel.Player and XToLevel.Player.GetCompletedQuestXP and XToLevel.Player:GetCompletedQuestXP()) or 0
        local restXP = (GetXPExhaustion and GetXPExhaustion()) or (XToLevel.Player and XToLevel.Player.restedXP and XToLevel.Player.restedXP * 2) or 0
        local pbPct, pbTime = nil, nil
        if XToLevel.Player and XToLevel.Player.GetPBProgress then
            pbPct, pbTime = XToLevel.Player:GetPBProgress()
        end

        local pbcPct, deltaC = nil, nil
        local pClass = nil
        if XToLevel.Player and XToLevel.Player.GetPBCProgress then
            pbcPct, deltaC = XToLevel.Player:GetPBCProgress()
        end
        if XToLevel.Player and XToLevel.Player.GetPBClass then
            pClass = XToLevel.Player:GetPBClass()
        end

        GameTooltip:SetOwner(barFrame, "ANCHOR_TOPLEFT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Experience Bar"] or "Experience Bar", 1, 0.82, 0)
        local lvl = (UnitLevel and UnitLevel("player")) or (XToLevel.Player and XToLevel.Player.level) or 1
        GameTooltip:AddDoubleLine(L["Level"], tostring(lvl), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine(L["Current XP"] or "Current XP", string.format("%s / %s (%.1f%%)", XToLevel.Lib:NumberFormat(curXP), XToLevel.Lib:NumberFormat(maxXP), xpPct * 100), 1, 1, 1, 0.58, 0.82, 1)
        GameTooltip:AddDoubleLine(L["XP Needed"], XToLevel.Lib:NumberFormat(math.max(0, maxXP - curXP)), 1, 1, 1, 1, 0.82, 0.2)
        if (XToLevel.Player and XToLevel.Player.isReadyToDing) or (curXP + questXP >= maxXP and questXP > 0) then
            GameTooltip:AddLine(L["* Ready to Ding! Turn in quests to level up *"] or "* Ready to Ding! Turn in quests to level up *", 0.35, 1.0, 0.35)
        end
        if questXP > 0 then
            GameTooltip:AddDoubleLine(L["Completed Quest XP"] or "Completed Quest XP", string.format("%s (%.1f%%)", XToLevel.Lib:NumberFormat(questXP), (questXP / maxXP) * 100), 1, 1, 1, 0.95, 0.75, 0.15)
            local qList = (XToLevel.Player and XToLevel.Player.GetSortedCompletedQuests and XToLevel.Player:GetSortedCompletedQuests()) or (XToLevel.Player and XToLevel.Player.completedQuests)
            if type(qList) == "table" and #qList > 0 then
                for _, q in ipairs(qList) do
                    local qTitle = q.name or ("Quest #" .. tostring(q.questID or "?"))
                    local qVal = (XToLevel.Lib and XToLevel.Lib.NumberFormat and XToLevel.Lib:NumberFormat(q.xp or 0)) or tostring(q.xp or 0)
                    local inZone = XToLevel.Player and XToLevel.Player.IsQuestInCurrentZone and XToLevel.Player:IsQuestInCurrentZone(q)
                    if inZone then
                        GameTooltip:AddDoubleLine("  * " .. qTitle, "+" .. qVal .. " xp", 0.35, 1.0, 0.35, 0.35, 1.0, 0.35)
                    else
                        GameTooltip:AddDoubleLine("  " .. qTitle, "+" .. qVal .. " xp", 0.85, 0.85, 0.85, 0.95, 0.75, 0.15)
                    end
                end
            end
        end
        if restXP > 0 then
            GameTooltip:AddDoubleLine(L["XP Rested"], string.format("%s (%.1f%%)", XToLevel.Lib:NumberFormat(restXP), (restXP / maxXP) * 100), 1, 1, 1, 0.25, 0.55, 1.0)
        end
        if pbTime and pbTime > 0 then
            local pbStr = string.format("%s (%.1f%%)", XToLevel.Lib:TimeFormat(pbTime), (pbPct or 0) * 100)
            local pbSoloR, pbPartyR = 1.0, 0.0
            if XToLevel.Player and XToLevel.Player.GetPBSoloRatio then
                pbSoloR, pbPartyR = XToLevel.Player:GetPBSoloRatio(lvl)
            end
            if pbSoloR and pbPartyR and (pbSoloR < 1.0 or pbPartyR > 0.0) then
                pbStr = string.format("%s |cFF33CC33%.0f%%S|r/|cFF3399FF%.0f%%P|r", pbStr, pbSoloR * 100, pbPartyR * 100)
            end
            GameTooltip:AddDoubleLine(L["Personal Best (Split)"] or "Personal Best (Split)", pbStr, 1, 1, 1, 1.0, 0.82, 0.0)
        end
        if deltaC and deltaC > 0 then
            local pbcStr = string.format("%s (%.1f%%)", XToLevel.Lib:TimeFormat(deltaC), (pbcPct or 0) * 100)
            local pbcSoloR, pbcPartyR = 1.0, 0.0
            if XToLevel.Player and XToLevel.Player.GetPBCSoloRatio then
                pbcSoloR, pbcPartyR = XToLevel.Player:GetPBCSoloRatio(lvl)
            end
            if pbcSoloR and pbcPartyR and (pbcSoloR < 1.0 or pbcPartyR > 0.0) then
                pbcStr = string.format("%s |cFF33CC33%.0f%%S|r/|cFF3399FF%.0f%%P|r", pbcStr, pbcSoloR * 100, pbcPartyR * 100)
            end
            local r, g, b = 0.3, 0.8, 1.0
            if XToLevel.Lib and pClass then
                if XToLevel.Lib.GetClassColor then
                    r, g, b = XToLevel.Lib:GetClassColor(pClass)
                elseif XToLevel.Lib.GetClassColorRGBA then
                    local c = XToLevel.Lib:GetClassColorRGBA(pClass)
                    if type(c) == "table" then
                        r, g, b = c[1] or r, c[2] or g, c[3] or b
                    end
                end
            end
            GameTooltip:AddDoubleLine(L["Class Best (PBc)"] or "Class Best (PBc)", pbcStr, 1, 1, 1, r, g, b)
        end

        GameTooltip:AddLine(" ")
        local footer = (XToLevel.db.profile.general.allowSettingsClick and (L['Right Click To Configure'] .. "\n" .. L['Ctrl+Left Click to open session details'])) or L['Ctrl+Left Click to open session details']
        GameTooltip:AddLine(footer, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end,

    
    UpdateXPBar = function(self)
        if not self.xpBarFrame then return end
        local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.xpBar) or {}
        local isEnabled = cfg.enabled ~= false
        local level = (UnitLevel and UnitLevel("player")) or (XToLevel.Player and XToLevel.Player.level) or 1
        local maxLevel = (XToLevel.Player and XToLevel.Player.GetMaxLevel and XToLevel.Player:GetMaxLevel()) or 60
        local isShown = true
        local win = self.window or XToLevel_AverageFrame_Classic
        if win then
            if win.IsShown then
                isShown = win:IsShown()
            elseif win.IsVisible then
                isShown = win:IsVisible()
            end
        end
        if not isEnabled or level >= maxLevel or not isShown then
            self.xpBarFrame:Hide()
            return
        end
        self.xpBarFrame:Show()

        local orientation = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.orientation) or 'h'
        local curXP = (UnitXP and UnitXP("player")) or (XToLevel.Player and XToLevel.Player.currentXP) or 0
        local maxXP = (UnitXPMax and UnitXPMax("player")) or (XToLevel.Player and XToLevel.Player.maxXP) or 1
        if maxXP <= 0 then maxXP = 1 end
        local xpPct = math.min(1.0, math.max(0.0, curXP / maxXP))

        local questXP = (XToLevel.Player and XToLevel.Player.GetCompletedQuestXP and XToLevel.Player:GetCompletedQuestXP()) or 0
        local questPct = math.max(0.0, questXP / maxXP)

        local restXP = (GetXPExhaustion and GetXPExhaustion()) or (XToLevel.Player and XToLevel.Player.restedXP and XToLevel.Player.restedXP * 2) or 0
        local restPct = math.max(0.0, restXP / maxXP)

        local pbPct, pbTime = nil, nil
        if XToLevel.Player and XToLevel.Player.GetPBProgress then
            pbPct, pbTime = XToLevel.Player:GetPBProgress()
        end

        local pbcPct, deltaC = nil, nil
        local pbcClass = nil
        if XToLevel.Player and XToLevel.Player.GetPBCProgress then
            pbcPct, deltaC = XToLevel.Player:GetPBCProgress()
            pbcClass = XToLevel.Player:GetPBClass()
        end

        local showRegular = cfg.showRegularXP ~= false
        local showQuest = cfg.showQuest ~= false and questXP > 0
        local showRest = cfg.showRested ~= false and restXP > 0
        local showEmpty = cfg.showEmpty ~= false
        local showPB = cfg.showPB ~= false and pbPct ~= nil
        local showPBc = cfg.showPBc ~= false and pbcPct ~= nil
        local showPBSoloParty = cfg.showPBSoloParty ~= false and showPB
        local showPBcSoloParty = cfg.showPBcSoloParty ~= false and showPBc

        local pbSoloR, pbPartyR = 1.0, 0.0
        if XToLevel.Player and XToLevel.Player.GetPBSoloRatio then
            pbSoloR, pbPartyR = XToLevel.Player:GetPBSoloRatio(level)
        end
        local pbcSoloR, pbcPartyR = 1.0, 0.0
        if XToLevel.Player and XToLevel.Player.GetPBCSoloRatio then
            pbcSoloR, pbcPartyR = XToLevel.Player:GetPBCSoloRatio(level)
        end

        
        if showEmpty then
            self.xpBarTrack:Show()
            self.xpBarBorderTop:Show()
            self.xpBarBorderBottom:Show()
            self.xpBarBorderLeft:Show()
            self.xpBarBorderRight:Show()
        else
            self.xpBarTrack:Hide()
            self.xpBarBorderTop:Hide()
            self.xpBarBorderBottom:Hide()
            self.xpBarBorderLeft:Hide()
            self.xpBarBorderRight:Hide()
        end

        
        if pbcClass and XToLevel.Lib then
            local r, g, b = 0.3, 0.8, 1.0
            if XToLevel.Lib.GetClassColor then
                r, g, b = XToLevel.Lib:GetClassColor(pbcClass)
            elseif XToLevel.Lib.GetClassColorRGBA then
                local c = XToLevel.Lib:GetClassColorRGBA(pbcClass)
                if type(c) == "table" then
                    r, g, b = c[1] or r, c[2] or g, c[3] or b
                end
            end
            if self.xpBarPBc and self.xpBarPBc.SetColorTexture then
                self.xpBarPBc:SetColorTexture(r, g, b, 0.75)
            end
        end

        local barW = self.xpBarFrame:GetWidth() or 1
        local barH = self.xpBarFrame:GetHeight() or 1
        if barW < 1 then barW = 1 end
        if barH < 1 then barH = 1 end

        if orientation == 'h' then
            
            if showPB and pbPct and pbPct > 0 then
                if showPBSoloParty then
                    self.xpBarPBTrack:Hide()
                    local soloW = math.floor(barW * pbSoloR + 0.5)
                    if soloW > 0 then
                        self.xpBarPBSolo:Show()
                        self.xpBarPBSolo:ClearAllPoints()
                        self.xpBarPBSolo:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", 0, 0)
                        self.xpBarPBSolo:SetWidth(soloW)
                        self.xpBarPBSolo:SetHeight(2)
                    else
                        self.xpBarPBSolo:Hide()
                    end
                    local partyW = barW - soloW
                    if partyW > 0 then
                        self.xpBarPBParty:Show()
                        self.xpBarPBParty:ClearAllPoints()
                        self.xpBarPBParty:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", soloW, 0)
                        self.xpBarPBParty:SetWidth(partyW)
                        self.xpBarPBParty:SetHeight(2)
                    else
                        self.xpBarPBParty:Hide()
                    end
                else
                    self.xpBarPBSolo:Hide()
                    self.xpBarPBParty:Hide()
                    self.xpBarPBTrack:Show()
                    self.xpBarPBTrack:ClearAllPoints()
                    self.xpBarPBTrack:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", 0, 0)
                    self.xpBarPBTrack:SetWidth(barW)
                    self.xpBarPBTrack:SetHeight(2)
                end

                self.xpBarPB:Show()
                self.xpBarPB:ClearAllPoints()
                self.xpBarPB:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", 0, 0)
                self.xpBarPB:SetWidth(math.max(1, barW * pbPct))
                self.xpBarPB:SetHeight(2)
            else
                self.xpBarPBTrack:Hide()
                self.xpBarPB:Hide()
                self.xpBarPBSolo:Hide()
                self.xpBarPBParty:Hide()
            end

            
            if showPBc and pbcPct and pbcPct > 0 then
                if showPBcSoloParty then
                    self.xpBarPBcTrack:Hide()
                    local cSoloW = math.floor(barW * pbcSoloR + 0.5)
                    if cSoloW > 0 then
                        self.xpBarPBcSolo:Show()
                        self.xpBarPBcSolo:ClearAllPoints()
                        self.xpBarPBcSolo:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                        self.xpBarPBcSolo:SetWidth(cSoloW)
                        self.xpBarPBcSolo:SetHeight(2)
                    else
                        self.xpBarPBcSolo:Hide()
                    end
                    local cPartyW = barW - cSoloW
                    if cPartyW > 0 then
                        self.xpBarPBcParty:Show()
                        self.xpBarPBcParty:ClearAllPoints()
                        self.xpBarPBcParty:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", cSoloW, 0)
                        self.xpBarPBcParty:SetWidth(cPartyW)
                        self.xpBarPBcParty:SetHeight(2)
                    else
                        self.xpBarPBcParty:Hide()
                    end
                else
                    self.xpBarPBcSolo:Hide()
                    self.xpBarPBcParty:Hide()
                    self.xpBarPBcTrack:Show()
                    self.xpBarPBcTrack:ClearAllPoints()
                    self.xpBarPBcTrack:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                    self.xpBarPBcTrack:SetWidth(barW)
                    self.xpBarPBcTrack:SetHeight(2)
                end

                self.xpBarPBc:Show()
                self.xpBarPBc:ClearAllPoints()
                self.xpBarPBc:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                self.xpBarPBc:SetWidth(math.max(1, barW * pbcPct))
                self.xpBarPBc:SetHeight(2)
            else
                self.xpBarPBcTrack:Hide()
                self.xpBarPBc:Hide()
                self.xpBarPBcSolo:Hide()
                self.xpBarPBcParty:Hide()
            end

            local topInset = showPB and -2 or 0
            local bottomInset = showPBc and 2 or 0
            local innerH = math.max(1, barH + topInset - bottomInset)

            
            if showRegular and xpPct > 0 then
                local w = math.max(1, barW * xpPct)
                self.xpBarFill:Show()
                self.xpBarFill:ClearAllPoints()
                self.xpBarFill:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", 0, topInset)
                self.xpBarFill:SetWidth(w)
                self.xpBarFill:SetHeight(innerH)
            else
                self.xpBarFill:Hide()
            end

            
            local qStart = (showRegular and xpPct) or 0
            local qEnd = math.min(1.0, qStart + questPct)
            if showQuest and (showRegular or questPct > 0) and qEnd > qStart then
                local qw = math.max(1, barW * (qEnd - qStart))
                self.xpBarQuest:Show()
                self.xpBarQuest:ClearAllPoints()
                self.xpBarQuest:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", barW * qStart, topInset)
                self.xpBarQuest:SetWidth(qw)
                self.xpBarQuest:SetHeight(innerH)
            else
                self.xpBarQuest:Hide()
            end

            
            local rStart = (showQuest and qEnd) or qStart
            local rEnd = math.min(1.0, rStart + restPct)
            if showRest and (showRegular or showQuest or restPct > 0) and rEnd > rStart then
                local rw = math.max(1, barW * (rEnd - rStart))
                self.xpBarRest:Show()
                self.xpBarRest:ClearAllPoints()
                self.xpBarRest:SetPoint("TOPLEFT", self.xpBarFrame, "TOPLEFT", barW * rStart, topInset)
                self.xpBarRest:SetWidth(rw)
                self.xpBarRest:SetHeight(innerH)
            else
                self.xpBarRest:Hide()
            end
        else
            
            if showPB and pbPct and pbPct > 0 then
                self.xpBarPBTrack:Show()
                self.xpBarPBTrack:ClearAllPoints()
                self.xpBarPBTrack:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                self.xpBarPBTrack:SetWidth(2)
                self.xpBarPBTrack:SetHeight(barH)

                self.xpBarPB:Show()
                self.xpBarPB:ClearAllPoints()
                self.xpBarPB:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                self.xpBarPB:SetWidth(2)
                self.xpBarPB:SetHeight(math.max(1, barH * pbPct))
            else
                self.xpBarPBTrack:Hide()
                self.xpBarPB:Hide()
            end

            if showPBc and pbcPct and pbcPct > 0 then
                self.xpBarPBcTrack:Show()
                self.xpBarPBcTrack:ClearAllPoints()
                self.xpBarPBcTrack:SetPoint("BOTTOMRIGHT", self.xpBarFrame, "BOTTOMRIGHT", 0, 0)
                self.xpBarPBcTrack:SetWidth(2)
                self.xpBarPBcTrack:SetHeight(barH)

                self.xpBarPBc:Show()
                self.xpBarPBc:ClearAllPoints()
                self.xpBarPBc:SetPoint("BOTTOMRIGHT", self.xpBarFrame, "BOTTOMRIGHT", 0, 0)
                self.xpBarPBc:SetWidth(2)
                self.xpBarPBc:SetHeight(math.max(1, barH * pbcPct))
            else
                self.xpBarPBcTrack:Hide()
                self.xpBarPBc:Hide()
            end

            local leftInset = showPB and 2 or 0
            local rightInset = showPBc and -2 or 0
            local innerW = math.max(1, barW - leftInset + rightInset)

            if showRegular and xpPct > 0 then
                local h = math.max(1, barH * xpPct)
                self.xpBarFill:Show()
                self.xpBarFill:ClearAllPoints()
                self.xpBarFill:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", leftInset, 0)
                self.xpBarFill:SetWidth(innerW)
                self.xpBarFill:SetHeight(h)
            else
                self.xpBarFill:Hide()
            end

            local qStart = (showRegular and xpPct) or 0
            local qEnd = math.min(1.0, qStart + questPct)
            if showQuest and (showRegular or questPct > 0) and qEnd > qStart then
                local qh = math.max(1, barH * (qEnd - qStart))
                self.xpBarQuest:Show()
                self.xpBarQuest:ClearAllPoints()
                self.xpBarQuest:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", leftInset, barH * qStart)
                self.xpBarQuest:SetWidth(innerW)
                self.xpBarQuest:SetHeight(qh)
            else
                self.xpBarQuest:Hide()
            end

            local rStart = (showQuest and qEnd) or qStart
            local rEnd = math.min(1.0, rStart + restPct)
            if showRest and (showRegular or showQuest or restPct > 0) and rEnd > rStart then
                local rh = math.max(1, barH * (rEnd - rStart))
                self.xpBarRest:Show()
                self.xpBarRest:ClearAllPoints()
                self.xpBarRest:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", leftInset, barH * rStart)
                self.xpBarRest:SetWidth(innerW)
                self.xpBarRest:SetHeight(rh)
            else
                self.xpBarRest:Hide()
            end
        end
    end,

    
    UpdateXPBarLayout = function(self)
        local win = self.window or XToLevel_AverageFrame_Classic
        if not win then return end

        local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.xpBar) or {}
        local isXPBarEnabled = cfg.enabled ~= false
        local totalWidth = (win.GetWidth and win:GetWidth()) or 140
        if totalWidth < 48 then totalWidth = 48 end
        local totalHeight = (win.GetHeight and win:GetHeight()) or 60
        local thickness = tonumber(cfg.thickness) or 8
        if thickness < 6 then thickness = 6 elseif thickness > 24 then thickness = 24 end

        if not isXPBarEnabled then
            if self.xpBarFrame and self.xpBarFrame.Hide then self.xpBarFrame:Hide() end
            if XToLevel.GhostRace then
                local grCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace
                if grCfg and grCfg.enabled then
                    if grCfg.dockMode == "docked" then
                        local dockMetrics = {
                            orientation = "h",
                            length = totalWidth,
                            relPoint = "BOTTOMLEFT",
                            offsetX = 0,
                            offsetY = -4,
                        }
                        XToLevel.GhostRace:Update(win, dockMetrics)
                    else
                        XToLevel.GhostRace:Update()
                    end
                elseif XToLevel.GhostRace.container then
                    XToLevel.GhostRace.container:Hide()
                end
            end
            return
        end

        if not self.xpBarFrame then
            self:InitializeXPBar()
        end

        local posH = cfg.positionH or "below"
        self.xpBarFrame:ClearAllPoints()
        self.xpBarFrame:SetWidth(totalWidth)
        self.xpBarFrame:SetHeight(thickness)

        local dockMetrics
        if posH == "above" then
            self.xpBarFrame:SetPoint("BOTTOMLEFT", win, "TOPLEFT", 0, 2)
            dockMetrics = {
                orientation = "h",
                length = totalWidth,
                relPoint = "BOTTOMLEFT",
                offsetX = 0,
                offsetY = -4,
            }
        else
            self.xpBarFrame:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 0, -2)
            dockMetrics = {
                orientation = "h",
                length = totalWidth,
                relPoint = "BOTTOMLEFT",
                offsetX = 0,
                offsetY = -(2 + thickness + 2),
            }
        end

        self:UpdateXPBar()
        if XToLevel.GhostRace then
            local grCfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace
            if grCfg and grCfg.enabled then
                if grCfg.dockMode == "docked" then
                    XToLevel.GhostRace:Update(win, dockMetrics)
                else
                    XToLevel.GhostRace:Update()
                end
            elseif XToLevel.GhostRace.container then
                XToLevel.GhostRace.container:Hide()
            end
        end
    end,
}