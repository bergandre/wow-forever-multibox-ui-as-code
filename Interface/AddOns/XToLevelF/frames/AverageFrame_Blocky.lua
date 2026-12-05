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

XToLevel.AverageFrameAPI["Blocky"] = 
{
    isMoving = false,
    lastTooltip = nil,
    playerBoxes = {},
    petBoxes = {},

    
    Initialize = function(self)
	    local iconName = (UnitFactionGroup("player") == "Alliance") and "battle_ally_icon.tga" or "battle_horde_icon.tga"
	    XToLevel_AverageFrame_Blocky_PlayerFrameCounterBattlesIcon:SetTexture("Interface\\AddOns\\XToLevelF\\textures\\" .. iconName)
        
        local scale = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and tonumber(XToLevel.db.profile.averageDisplay.scale)) or 1.0
        if scale < 0.5 then scale = 0.5 elseif scale > 2.0 then scale = 2.0 end
        if XToLevel_AverageFrame_Blocky_PlayerFrame and XToLevel_AverageFrame_Blocky_PlayerFrame.SetScale then
            XToLevel_AverageFrame_Blocky_PlayerFrame:SetScale(scale)
        end
        if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetScale then
            XToLevel_AverageFrame_Blocky_PetFrame:SetScale(scale)
        end
        if XToLevel.Average and XToLevel.Average.RestorePosition then
            XToLevel.Average:RestorePosition(XToLevel_AverageFrame_Blocky_PlayerFrame)
        end
        if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetUserPlaced then
            XToLevel_AverageFrame_Blocky_PetFrame:SetUserPlaced(false)
        end
        self.frame = XToLevel_AverageFrame_Blocky_PlayerFrame

        
        if self.InitializeBuffFrame then
            self:InitializeBuffFrame()
        end

        
        self.playerBoxes = {
	        {   
	            name =  'XToLevel_AverageFrame_Blocky_PlayerFrameCounterKills',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterKills,
	            visible = XToLevel.db.profile.averageDisplay.playerKills
	        },
	        {   
	            name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterQuests',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterQuests,
	            visible = XToLevel.db.profile.averageDisplay.playerQuests
	        },
	        {   
	            name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterDungeons',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterDungeons,
	            visible = XToLevel.db.profile.averageDisplay.playerDungeons
	        },
	        {   name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterBattles',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterBattles,
	            visible = XToLevel.db.profile.averageDisplay.playerBGs
	        },
	        {   name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterObjectives',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterObjectives,
	            visible = XToLevel.db.profile.averageDisplay.playerBGOs
	        },
	        {   
	            name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterProgress',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterProgress,
	            visible = XToLevel.db.profile.averageDisplay.playerProgress
	        },
	        {   
	            name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterTimer',
	            ref =   XToLevel_AverageFrame_Blocky_PlayerFrameCounterTimer,
	            visible = XToLevel.db.profile.averageDisplay.playerTimer
	        },
	        {   
	            name = 'XToLevel_AverageFrame_Blocky_PlayerFrameCounterBuffs',
	            ref =   self.buffFrame or _G['XToLevel_AverageFrame_Blocky_PlayerFrameCounterBuffs'],
	            visible = false
	        }
	    }
	    self.petBoxes = {
	        {   
	            name =  'XToLevel_AverageFrame_Blocky_PetFrameCounterKills',
	            ref =    XToLevel_AverageFrame_Blocky_PetFrameCounterKills,
	            visible = XToLevel.db.profile.averageDisplay.petKills
	        },
	        {   
	            name = 'XToLevel_AverageFrame_Blocky_PetFrameCounterProgress',
	            ref =   XToLevel_AverageFrame_Blocky_PetFrameCounterProgress,
	            visible = XToLevel.db.profile.averageDisplay.petProgress
	        }
	    }
        
        
        self:InitializeXPBar()

        
        self:Update()
    end,
    
    
    
    Hide = function(self)
        if self.xpBarFrame then
            self.xpBarFrame:Hide()
        end
        if self.buffFrame then
            self.buffFrame:Hide()
        end
        XToLevel_AverageFrame_Blocky_PetFrame:Hide()
        XToLevel_AverageFrame_Blocky_PlayerFrame:Hide()
        if XToLevel.BuffReminder and XToLevel.BuffReminder.badgeContainer then
            XToLevel.BuffReminder.badgeContainer:Hide()
        end
    end,
    
    
    
    
    GetPoint = function(self)
        return XToLevel_AverageFrame_Blocky_PlayerFrame:GetPoint()
    end,
    
    
    
    
    SetAnchor = function(self, point, relativeTo, relativePoint, xOfs, yOfs)
        XToLevel_AverageFrame_Blocky_PlayerFrame:ClearAllPoints()
        XToLevel_AverageFrame_Blocky_PlayerFrame:SetPoint(point, relativeTo, relativePoint, xOfs, yOfs)
        self:Update()
    end,
    
    AlignTo = function(self, anchorFrame)
        local point, relativeTo, relativePoint, xOfs, yOfs = anchorFrame:GetPoint()
        XToLevel_AverageFrame_Blocky_PlayerFrame:ClearAllPoints()
        XToLevel_AverageFrame_Blocky_PlayerFrame:SetPoint(point, relativeTo, relativePoint, xOfs, yOfs)
        if XToLevel_AverageFrame_Blocky_PlayerFrame.SetUserPlaced then
            XToLevel_AverageFrame_Blocky_PlayerFrame:SetUserPlaced(false)
        end
        self:Update()
    end,
        
    
    ShowTooltip = function(self, mode)
        if not self.isMoving and XToLevel.db.profile.averageDisplay.tooltip then
	        local footer = (XToLevel.db.profile.general.allowSettingsClick and (L['Right Click To Configure'] .. "\n" .. L['Ctrl+Left Click to open session details'])) or L['Ctrl+Left Click to open session details']
	        local usePetAsParent = (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) and XToLevel.db.profile.averageDisplay.showPetFrame and (XToLevel.db.profile.averageDisplay.petKills or XToLevel.db.profile.averageDisplay.petProgress)
	        
	        local a1, f1, a2 = XToLevel.Lib:FindAnchor(XToLevel_AverageFrame_Blocky_PlayerFrame);
	        if XToLevel.db.profile.averageDisplay.orientation == "v" then
	           
	           
	           if a2 == "TOPRIGHT" or a2 == "TOPLEFT" or a2 == "BOTTOMLEFT" or a2 == "BOTTOMRIGHT" then
	               a2 = XToLevel.Lib:ReverseAnchor(a2)
               end
               
               if usePetAsParent and string.find(a2, "RIGHT") then
                    f1 = XToLevel_AverageFrame_Blocky_PetFrame
                end
            else
                
                if usePetAsParent and string.find(a2, "BOTTOM") then
                    f1 = XToLevel_AverageFrame_Blocky_PetFrame
                end
            end
            
            if XToLevel.db.profile.averageDisplay.combineTooltip then
                mode = nil
            end
            
            self.lastTooltip = mode
	        XToLevel.Tooltip:Show(XToLevel_AverageFrame_Blocky_PlayerFrame, a1, f1, a2, footer, mode);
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
            XToLevel_AverageFrame_Blocky_PlayerFrame:StartMoving();
            self.isMoving = true
            XToLevel.Tooltip:Hide();
            
        end
    end,
    
    
    
    StopDrag = function(self)
        if self.isMoving then
            local frame = XToLevel_AverageFrame_Blocky_PlayerFrame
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
            if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetUserPlaced then
                XToLevel_AverageFrame_Blocky_PetFrame:SetUserPlaced(false)
            end
            if self.lastTooltip ~= nil then
                self:ShowTooltip(self.lastTooltip)
            end
        end
    end,
    
    
    
    
    Update = function(self)
        local scale = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and tonumber(XToLevel.db.profile.averageDisplay.scale)) or 1.0
        if scale < 0.5 then scale = 0.5 elseif scale > 2.0 then scale = 2.0 end
        if XToLevel_AverageFrame_Blocky_PlayerFrame and XToLevel_AverageFrame_Blocky_PlayerFrame.SetScale then
            if not XToLevel_AverageFrame_Blocky_PlayerFrame.GetScale or XToLevel_AverageFrame_Blocky_PlayerFrame:GetScale() ~= scale then
                local oldScale = (XToLevel_AverageFrame_Blocky_PlayerFrame.GetScale and XToLevel_AverageFrame_Blocky_PlayerFrame:GetScale()) or 1.0
                local left = XToLevel_AverageFrame_Blocky_PlayerFrame.GetLeft and XToLevel_AverageFrame_Blocky_PlayerFrame:GetLeft()
                local top = XToLevel_AverageFrame_Blocky_PlayerFrame.GetTop and XToLevel_AverageFrame_Blocky_PlayerFrame:GetTop()
                if left and top and oldScale > 0 and scale > 0 and XToLevel_AverageFrame_Blocky_PlayerFrame.ClearAllPoints and UIParent then
                    local uiLeft = left * oldScale
                    local uiTop = top * oldScale
                    XToLevel_AverageFrame_Blocky_PlayerFrame:SetScale(scale)
                    XToLevel_AverageFrame_Blocky_PlayerFrame:ClearAllPoints()
                    XToLevel_AverageFrame_Blocky_PlayerFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", uiLeft / scale, uiTop / scale)
                    if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
                        XToLevel.db.profile.averageDisplay.position = {
                            point = "TOPLEFT",
                            relativePoint = "BOTTOMLEFT",
                            x = uiLeft,
                            y = uiTop,
                        }
                    end
                else
                    XToLevel_AverageFrame_Blocky_PlayerFrame:SetScale(scale)
                end
                if XToLevel_AverageFrame_Blocky_PlayerFrame.SetUserPlaced then
                    XToLevel_AverageFrame_Blocky_PlayerFrame:SetUserPlaced(false)
                end
            end
        end
        if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetScale then
            if not XToLevel_AverageFrame_Blocky_PetFrame.GetScale or XToLevel_AverageFrame_Blocky_PetFrame:GetScale() ~= scale then
                XToLevel_AverageFrame_Blocky_PetFrame:SetScale(scale)
            end
        end
        if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetUserPlaced then
            XToLevel_AverageFrame_Blocky_PetFrame:SetUserPlaced(false)
        end
        self.frame = XToLevel_AverageFrame_Blocky_PlayerFrame

        if XToLevel.db.profile.averageDisplay.mode == 1 then
            if not self.playerBoxes or not self.playerBoxes[1] then
                return
            end
            
            local level = UnitLevel("player")
            local maxLevel = XToLevel.Player.GetMaxLevel()
	        if type(level) == "number" and type(maxLevel) == "number" and level < maxLevel then
	            XToLevel_AverageFrame_Blocky_PlayerFrame:Show()
		        self:StackPlayer()
                self:UpdateXPBar()
                if XToLevel.BuffReminder then
                    XToLevel.BuffReminder:UpdateDisplay(self.frame or XToLevel_AverageFrame_Blocky_PlayerFrame)
                end
	        else
                XToLevel_AverageFrame_Blocky_PlayerFrame:Hide()
                if self.xpBarFrame then self.xpBarFrame:Hide() end
                if self.buffFrame then self.buffFrame:Hide() end
                if XToLevel.BuffReminder and XToLevel.BuffReminder.badgeContainer then
                    XToLevel.BuffReminder.badgeContainer:Hide()
                end
	        end
	        
	        
	        if XToLevel.Pet and (XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive) and XToLevel.db.profile.averageDisplay.showPetFrame then
                XToLevel_AverageFrame_Blocky_PetFrame:Show()
                self:StackPet()
            else
                XToLevel_AverageFrame_Blocky_PetFrame:Hide()
            end
        else
            XToLevel_AverageFrame_Blocky_PlayerFrame:Hide()
            if self.xpBarFrame then self.xpBarFrame:Hide() end
            if self.buffFrame then self.buffFrame:Hide() end
            XToLevel_AverageFrame_Blocky_PetFrame:Hide()
            if XToLevel.BuffReminder and XToLevel.BuffReminder.badgeContainer then
                XToLevel.BuffReminder.badgeContainer:Hide()
            end
        end
    end,

    
    InitializeBuffFrame = function(self)
        if self.buffFrame then return end
        if _G["XToLevel_AverageFrame_Blocky_PlayerFrameCounterBuffs"] then
            self.buffFrame = _G["XToLevel_AverageFrame_Blocky_PlayerFrameCounterBuffs"]
            return
        end
        if not CreateFrame then return end

        local parent = XToLevel_AverageFrame_Blocky_PlayerFrameCounter or XToLevel_AverageFrame_Blocky_PlayerFrame
        if not parent then return end

        local f = CreateFrame("Button", "XToLevel_AverageFrame_Blocky_PlayerFrameCounterBuffs", parent)
        if f.SetSize then f:SetSize(44, 18) end
        if f.SetWidth then f:SetWidth(44) end
        if f.SetHeight then f:SetHeight(18) end
        if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end
        if f.RegisterForClicks then f:RegisterForClicks("RightButtonUp", "LeftButtonUp") end

        if f.SetScript then
            f:SetScript("OnDragStart", function() self:StartDrag() end)
            f:SetScript("OnDragStop", function() self:StopDrag() end)
            f:SetScript("OnMouseUp", function(btnSelf, button)
                if IsControlKeyDown and IsControlKeyDown() and (button or arg1) == "LeftButton" then
                    if XToLevel.Visualizer then
                        XToLevel.Visualizer:Toggle()
                    end
                elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.allowSettingsClick and (button or arg1) == "RightButton" then
                    if XToLevel.Config and XToLevel.Config.Open then
                        XToLevel.Config:Open("buffReminder")
                    end
                end
            end)
        end

        
        if f.CreateTexture then
            local bg = f:CreateTexture(nil, "BACKGROUND")
            if bg then
                if bg.SetAllPoints then bg:SetAllPoints() end
                if bg.SetTexture then bg:SetTexture("Interface\\AddOns\\XToLevelF\\textures\\counter_back.tga") end
                if bg.SetTexCoord then bg:SetTexCoord(0, 0.77, 0, 0.27) end
                f.background = bg
            end
        end

        
        local foodBtn = CreateFrame("Button", "XToLevel_AverageFrame_Blocky_BuffFood", f)
        if foodBtn then
            if foodBtn.SetSize then foodBtn:SetSize(16, 16) end
            if foodBtn.SetWidth then foodBtn:SetWidth(16) end
            if foodBtn.SetHeight then foodBtn:SetHeight(16) end
            if foodBtn.CreateTexture then
                local foodIcon = foodBtn:CreateTexture(nil, "ARTWORK")
                if foodIcon then
                    if foodIcon.SetAllPoints then foodIcon:SetAllPoints() end
                    local tex = (XToLevel.BuffReminder and XToLevel.BuffReminder.TEXTURE_MISSING_FOOD) or "Interface\\AddOns\\XToLevelF\\textures\\wf_missing.tga"
                    if foodIcon.SetTexture then foodIcon:SetTexture(tex) end
                    foodBtn.icon = foodIcon
                end
            end

            if foodBtn.SetScript then
                foodBtn:SetScript("OnEnter", function(btnSelf)
                    if not GameTooltip then return end
                    local locL = (ns and ns.L) or (XToLevel and XToLevel.L) or L
                    GameTooltip:SetOwner(btnSelf, "ANCHOR_TOPRIGHT")
                    GameTooltip:ClearLines()
                    GameTooltip:AddLine(locL["Missing Food Buff"] or "Missing Food Buff", 1.0, 0.82, 0.0)
                    GameTooltip:AddLine(locL["Missing Food Buff Tooltip"] or "In WoW Forever, eating food grants +5% bonus XP from kills.", 1.0, 1.0, 1.0, true)
                    GameTooltip:Show()
                end)
                foodBtn:SetScript("OnLeave", function()
                    if GameTooltip then GameTooltip:Hide() end
                end)
                foodBtn:SetScript("OnMouseUp", function(btnSelf, button)
                    if IsControlKeyDown and IsControlKeyDown() and (button or arg1) == "LeftButton" then
                        if XToLevel.Visualizer then XToLevel.Visualizer:Toggle() end
                    elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.allowSettingsClick and (button or arg1) == "RightButton" then
                        if XToLevel.Config and XToLevel.Config.Open then XToLevel.Config:Open("buffReminder") end
                    end
                end)
            end
            f.foodBtn = foodBtn
        end

        
        local bagBtn = CreateFrame("Button", "XToLevel_AverageFrame_Blocky_BuffBag", f)
        if bagBtn then
            if bagBtn.SetSize then bagBtn:SetSize(16, 16) end
            if bagBtn.SetWidth then bagBtn:SetWidth(16) end
            if bagBtn.SetHeight then bagBtn:SetHeight(16) end
            if bagBtn.CreateTexture then
                local bagIcon = bagBtn:CreateTexture(nil, "ARTWORK")
                if bagIcon then
                    if bagIcon.SetAllPoints then bagIcon:SetAllPoints() end
                    local tex = (XToLevel.BuffReminder and XToLevel.BuffReminder.TEXTURE_MISSING_RESTED) or "Interface\\AddOns\\XToLevelF\\textures\\wr_missing.tga"
                    if bagIcon.SetTexture then bagIcon:SetTexture(tex) end
                    bagBtn.icon = bagIcon
                end
            end

            if bagBtn.CreateFontString then
                local stackText = bagBtn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
                if stackText then
                    if stackText.SetPoint then stackText:SetPoint("BOTTOMRIGHT", bagBtn, "BOTTOMRIGHT", 2, -1) end
                    if stackText.SetTextColor then stackText:SetTextColor(1.0, 0.85, 0.2) end
                    bagBtn.stackText = stackText
                end
            end

            if bagBtn.SetScript then
                bagBtn:SetScript("OnEnter", function(btnSelf)
                    if not GameTooltip then return end
                    local locL = (ns and ns.L) or (XToLevel and XToLevel.L) or L
                    local BR = XToLevel.BuffReminder
                    local bag = (BR and BR.GetSleepingBagStatus and BR:GetSleepingBagStatus()) or {}
                    local now = (GetTime and GetTime()) or 0
                    local cdRem = (bag.cooldownEnd and bag.cooldownEnd > now) and (bag.cooldownEnd - now) or 0
                    GameTooltip:SetOwner(btnSelf, "ANCHOR_TOPRIGHT")
                    GameTooltip:ClearLines()
                    GameTooltip:AddLine(locL["Cozy Sleeping Bag"] or "Cozy Sleeping Bag", 1.0, 0.82, 0.0)
                    local tpl = locL["Cozy Sleeping Bag Tooltip"] or "Well-Rested: %d/3 stacks (+%d%% XP).\nRest in your Cozy Sleeping Bag to reach 3 stacks (+3% XP)."
                    local curStacks = bag.stacks or 0
                    GameTooltip:AddLine(string.format(tpl, curStacks, curStacks), 1.0, 1.0, 1.0, true)
                    if cdRem > 0 then
                        local remStr = (XToLevel.Lib and XToLevel.Lib.TimeFormat and XToLevel.Lib:TimeFormat(cdRem)) or tostring(math.ceil(cdRem))
                        local cdTpl = locL["On cooldown: %s remaining"] or "On cooldown: %s remaining"
                        GameTooltip:AddLine(string.format(cdTpl, remStr), 1.0, 0.5, 0.5)
                    end
                    GameTooltip:Show()
                end)
                bagBtn:SetScript("OnLeave", function()
                    if GameTooltip then GameTooltip:Hide() end
                end)
                bagBtn:SetScript("OnMouseUp", function(btnSelf, button)
                    if IsControlKeyDown and IsControlKeyDown() and (button or arg1) == "LeftButton" then
                        if XToLevel.Visualizer then XToLevel.Visualizer:Toggle() end
                    elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.allowSettingsClick and (button or arg1) == "RightButton" then
                        if XToLevel.Config and XToLevel.Config.Open then XToLevel.Config:Open("buffReminder") end
                    end
                end)
            end
            f.bagBtn = bagBtn
        end

        self.buffFrame = f
        _G["XToLevel_AverageFrame_Blocky_PlayerFrameCounterBuffs"] = f
    end,

    
    UpdateBuffBlock = function(self)
        if not self.buffFrame and self.InitializeBuffFrame then
            self:InitializeBuffFrame()
        end
        if not self.buffFrame then return end
        local BR = XToLevel.BuffReminder
        if not BR then return end

        local foodWarn = BR:IsFoodWarningActive()
        local bagWarn = BR:IsSleepingBagWarningActive()

        if not foodWarn and not bagWarn then
            self.buffFrame:Hide()
            return
        end

        local f = self.buffFrame
        local foodBtn = f.foodBtn
        local bagBtn = f.bagBtn

        if foodWarn and bagWarn then
            if f.SetSize then f:SetSize(44, 18) end
            if f.SetWidth then f:SetWidth(44) end
            if f.SetHeight then f:SetHeight(18) end
            if foodBtn then
                if foodBtn.ClearAllPoints then foodBtn:ClearAllPoints() end
                if foodBtn.SetPoint then foodBtn:SetPoint("LEFT", f, "LEFT", 4, 0) end
                if foodBtn.Show then foodBtn:Show() end
            end
            if bagBtn then
                if bagBtn.ClearAllPoints then bagBtn:ClearAllPoints() end
                if bagBtn.SetPoint and foodBtn then bagBtn:SetPoint("LEFT", foodBtn, "RIGHT", 4, 0) end
                local bagStatus = BR:GetSleepingBagStatus()
                local stacks = (bagStatus and bagStatus.stacks) or 0
                if bagBtn.stackText and bagBtn.stackText.SetText then
                    bagBtn.stackText:SetText(tostring(stacks) .. "/3")
                end
                if bagBtn.Show then bagBtn:Show() end
            end
        elseif foodWarn then
            if f.SetSize then f:SetSize(24, 18) end
            if f.SetWidth then f:SetWidth(24) end
            if f.SetHeight then f:SetHeight(18) end
            if foodBtn then
                if foodBtn.ClearAllPoints then foodBtn:ClearAllPoints() end
                if foodBtn.SetPoint then foodBtn:SetPoint("CENTER", f, "CENTER", 0, 0) end
                if foodBtn.Show then foodBtn:Show() end
            end
            if bagBtn and bagBtn.Hide then bagBtn:Hide() end
        elseif bagWarn then
            if f.SetSize then f:SetSize(24, 18) end
            if f.SetWidth then f:SetWidth(24) end
            if f.SetHeight then f:SetHeight(18) end
            if bagBtn then
                if bagBtn.ClearAllPoints then bagBtn:ClearAllPoints() end
                if bagBtn.SetPoint then bagBtn:SetPoint("CENTER", f, "CENTER", 0, 0) end
                local bagStatus = BR:GetSleepingBagStatus()
                local stacks = (bagStatus and bagStatus.stacks) or 0
                if bagBtn.stackText and bagBtn.stackText.SetText then
                    bagBtn.stackText:SetText(tostring(stacks) .. "/3")
                end
                if bagBtn.Show then bagBtn:Show() end
            end
            if foodBtn and foodBtn.Hide then foodBtn:Hide() end
        end
    end,

    
    InitializeXPBar = function(self)
        if self.xpBarFrame then return end
        local parent = XToLevel_AverageFrame_Blocky_PlayerFrame
        if not parent then return end

        local f = CreateFrame("Button", "XToLevel_AverageFrame_Blocky_XPBar", parent)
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
                    XToLevel.Config:Open("average")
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
        track:SetAllPoints()
        self.xpBarTrack = track

        
        local bTop = createTex("BORDER", nil, 0.25, 0.25, 0.28, 0.95)
        bTop:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        bTop:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        bTop:SetHeight(1)
        self.xpBarBorderTop = bTop

        local bBottom = createTex("BORDER", nil, 0.25, 0.25, 0.28, 0.95)
        bBottom:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        bBottom:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        bBottom:SetHeight(1)
        self.xpBarBorderBottom = bBottom

        local bLeft = createTex("BORDER", nil, 0.25, 0.25, 0.28, 0.95)
        bLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        bLeft:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        bLeft:SetWidth(1)
        self.xpBarBorderLeft = bLeft

        local bRight = createTex("BORDER", nil, 0.25, 0.25, 0.28, 0.95)
        bRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        bRight:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        bRight:SetWidth(1)
        self.xpBarBorderRight = bRight

        
        local rest = createTex("ARTWORK", 1, 0.15, 0.50, 0.88, 0.90)
        self.xpBarRest = rest

        local quest = createTex("ARTWORK", 2, 0.88, 0.64, 0.14, 0.92)
        self.xpBarQuest = quest

        local fill = createTex("ARTWORK", 3, 0.55, 0.27, 0.77, 1.0)
        self.xpBarFill = fill

        
        local pbTrack = createTex("OVERLAY", 1, 0.20, 0.20, 0.22, 0.45)
        self.xpBarPBTrack = pbTrack

        local pbSolo = createTex("OVERLAY", 1, 0.18, 0.74, 0.26, 0.95)
        self.xpBarPBSolo = pbSolo

        local pbParty = createTex("OVERLAY", 1, 0.16, 0.49, 0.88, 0.95)
        self.xpBarPBParty = pbParty

        local pb = createTex("OVERLAY", 2, 1.0, 0.80, 0.0, 0.75)
        self.xpBarPB = pb

        
        local pbcTrack = createTex("OVERLAY", 1, 0.20, 0.20, 0.22, 0.45)
        self.xpBarPBcTrack = pbcTrack

        local pbcSolo = createTex("OVERLAY", 1, 0.18, 0.74, 0.26, 0.95)
        self.xpBarPBcSolo = pbcSolo

        local pbcParty = createTex("OVERLAY", 1, 0.16, 0.49, 0.88, 0.95)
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
        if XToLevel_AverageFrame_Blocky_PlayerFrame then
            if XToLevel_AverageFrame_Blocky_PlayerFrame.IsShown then
                isShown = XToLevel_AverageFrame_Blocky_PlayerFrame:IsShown()
            elseif XToLevel_AverageFrame_Blocky_PlayerFrame.IsVisible then
                isShown = XToLevel_AverageFrame_Blocky_PlayerFrame:IsVisible()
            end
        end
        if not isEnabled or level >= maxLevel or not isShown then
            self.xpBarFrame:Hide()
            return
        end
        self.xpBarFrame:Show()

        local orientation = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.orientation) or 'v'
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
                if showPBSoloParty then
                    self.xpBarPBTrack:Hide()
                    local soloH = math.floor(barH * pbSoloR + 0.5)
                    if soloH > 0 then
                        self.xpBarPBSolo:Show()
                        self.xpBarPBSolo:ClearAllPoints()
                        self.xpBarPBSolo:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                        self.xpBarPBSolo:SetWidth(2)
                        self.xpBarPBSolo:SetHeight(soloH)
                    else
                        self.xpBarPBSolo:Hide()
                    end
                    local partyH = barH - soloH
                    if partyH > 0 then
                        self.xpBarPBParty:Show()
                        self.xpBarPBParty:ClearAllPoints()
                        self.xpBarPBParty:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, soloH)
                        self.xpBarPBParty:SetWidth(2)
                        self.xpBarPBParty:SetHeight(partyH)
                    else
                        self.xpBarPBParty:Hide()
                    end
                else
                    self.xpBarPBSolo:Hide()
                    self.xpBarPBParty:Hide()
                    self.xpBarPBTrack:Show()
                    self.xpBarPBTrack:ClearAllPoints()
                    self.xpBarPBTrack:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                    self.xpBarPBTrack:SetWidth(2)
                    self.xpBarPBTrack:SetHeight(barH)
                end

                self.xpBarPB:Show()
                self.xpBarPB:ClearAllPoints()
                self.xpBarPB:SetPoint("BOTTOMLEFT", self.xpBarFrame, "BOTTOMLEFT", 0, 0)
                self.xpBarPB:SetWidth(2)
                self.xpBarPB:SetHeight(math.max(1, barH * pbPct))
            else
                self.xpBarPBTrack:Hide()
                self.xpBarPB:Hide()
                self.xpBarPBSolo:Hide()
                self.xpBarPBParty:Hide()
            end

            
            if showPBc and pbcPct and pbcPct > 0 then
                if showPBcSoloParty then
                    self.xpBarPBcTrack:Hide()
                    local cSoloH = math.floor(barH * pbcSoloR + 0.5)
                    if cSoloH > 0 then
                        self.xpBarPBcSolo:Show()
                        self.xpBarPBcSolo:ClearAllPoints()
                        self.xpBarPBcSolo:SetPoint("BOTTOMRIGHT", self.xpBarFrame, "BOTTOMRIGHT", 0, 0)
                        self.xpBarPBcSolo:SetWidth(2)
                        self.xpBarPBcSolo:SetHeight(cSoloH)
                    else
                        self.xpBarPBcSolo:Hide()
                    end
                    local cPartyH = barH - cSoloH
                    if cPartyH > 0 then
                        self.xpBarPBcParty:Show()
                        self.xpBarPBcParty:ClearAllPoints()
                        self.xpBarPBcParty:SetPoint("BOTTOMRIGHT", self.xpBarFrame, "BOTTOMRIGHT", 0, cSoloH)
                        self.xpBarPBcParty:SetWidth(2)
                        self.xpBarPBcParty:SetHeight(cPartyH)
                    else
                        self.xpBarPBcParty:Hide()
                    end
                else
                    self.xpBarPBcSolo:Hide()
                    self.xpBarPBcParty:Hide()
                    self.xpBarPBcTrack:Show()
                    self.xpBarPBcTrack:ClearAllPoints()
                    self.xpBarPBcTrack:SetPoint("BOTTOMRIGHT", self.xpBarFrame, "BOTTOMRIGHT", 0, 0)
                    self.xpBarPBcTrack:SetWidth(2)
                    self.xpBarPBcTrack:SetHeight(barH)
                end

                self.xpBarPBc:Show()
                self.xpBarPBc:ClearAllPoints()
                self.xpBarPBc:SetPoint("BOTTOMRIGHT", self.xpBarFrame, "BOTTOMRIGHT", 0, 0)
                self.xpBarPBc:SetWidth(2)
                self.xpBarPBc:SetHeight(math.max(1, barH * pbcPct))
            else
                self.xpBarPBcTrack:Hide()
                self.xpBarPBc:Hide()
                self.xpBarPBcSolo:Hide()
                self.xpBarPBcParty:Hide()
            end

            local leftInset = showPB and 2 or 0
            local rightInset = showPBc and 2 or 0
            local innerW = math.max(1, barW - leftInset - rightInset)

            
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
    
    
    
    StackPlayer = function(self)
        if not self.playerBoxes or not self.playerBoxes[1] then
            return
        end
        self.playerBoxes[1]["visible"] = XToLevel.db.profile.averageDisplay.playerKills
        self.playerBoxes[2]["visible"] = XToLevel.db.profile.averageDisplay.playerQuests
        self.playerBoxes[3]["visible"] = XToLevel.db.profile.averageDisplay.playerDungeons and XToLevel.Player.level >= 15
        self.playerBoxes[4]["visible"] = XToLevel.db.profile.averageDisplay.playerBGs and XToLevel.Player.level >= 10
        self.playerBoxes[5]["visible"] = XToLevel.db.profile.averageDisplay.playerBGOs and XToLevel.Player.level >= 10
        self.playerBoxes[6]["visible"] = XToLevel.db.profile.averageDisplay.playerProgress
		self.playerBoxes[7]["visible"] = XToLevel.db.profile.averageDisplay.playerTimer and XToLevel.db.profile.timer.enabled
    
        local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
        local buffEnabled = p and p.enabled and p.showBadges
        if XToLevel.Player and XToLevel.Player.IsMaxLevel and XToLevel.Player:IsMaxLevel() then
            buffEnabled = false
        end
        local anyWarning = buffEnabled and XToLevel.BuffReminder and XToLevel.BuffReminder.IsAnyWarningActive and XToLevel.BuffReminder:IsAnyWarningActive()

        if not self.buffFrame and self.InitializeBuffFrame then
            self:InitializeBuffFrame()
        end
        if self.playerBoxes[8] then
            if not self.playerBoxes[8].ref then
                self.playerBoxes[8].ref = self.buffFrame
            end
            self.playerBoxes[8]["visible"] = not not anyWarning
            if anyWarning then
                self:UpdateBuffBlock()
            else
                if self.buffFrame then self.buffFrame:Hide() end
            end
        end
    
        local orientation = XToLevel.db.profile.averageDisplay.orientation or 'v'
        local container = XToLevel_AverageFrame_Blocky_PlayerFrame
        local parent = 'XToLevel_AverageFrame_Blocky_PlayerFrame'

        local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.xpBar) or {}
        local isXPBarEnabled = cfg.enabled ~= false
        local padding = 5
        local thickness = tonumber(cfg.thickness) or 8
        if thickness < 6 then thickness = 6 elseif thickness > 24 then thickness = 24 end

        if not isXPBarEnabled then
            if self.xpBarFrame then self.xpBarFrame:Hide() end
            self:StackBoxes(orientation, self.playerBoxes, container, parent, 1, 1)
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
            return
        end

        local ghostSpan = (XToLevel.GhostRace and XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace
            and XToLevel.db.profile.ghostRace.dockMode == "docked"
            and XToLevel.GhostRace:GetTotalSpan()) or 0
        local ghostGap = (ghostSpan > 0) and padding or 0

        if not self.xpBarFrame then
            self:InitializeXPBar()
        end

        local dockMetrics
        if orientation == 'h' then
            local posH = cfg.positionH or "above"
            local startX = 1
            local startY = (posH == "above") and -(thickness + padding + ghostSpan + ghostGap + 1) or 1
            
            local totalBoxesWidth, totalBoxesHeight = self:StackBoxes(orientation, self.playerBoxes, container, parent, startX, startY)
            if totalBoxesWidth < 48 then totalBoxesWidth = 48 end
            if totalBoxesHeight < 18 then totalBoxesHeight = 18 end

            self.xpBarFrame:ClearAllPoints()
            self.xpBarFrame:SetWidth(totalBoxesWidth)
            self.xpBarFrame:SetHeight(thickness)
            
            if posH == "above" then
                self.xpBarFrame:SetPoint("TOPLEFT", container, "TOPLEFT", 1, -1)
                container:SetWidth(totalBoxesWidth)
                container:SetHeight(thickness + padding + ghostSpan + ghostGap + totalBoxesHeight)
                dockMetrics = {
                    orientation = "h",
                    length = totalBoxesWidth,
                    offsetX = 1,
                    offsetY = -(thickness + padding + 1),
                }
            else
                self.xpBarFrame:SetPoint("TOPLEFT", container, "TOPLEFT", 1, -(totalBoxesHeight + padding + 1))
                container:SetWidth(totalBoxesWidth)
                container:SetHeight(totalBoxesHeight + padding + thickness + ghostGap + ghostSpan)
                dockMetrics = {
                    orientation = "h",
                    length = totalBoxesWidth,
                    offsetX = 1,
                    offsetY = -(totalBoxesHeight + padding + thickness + ghostGap + 1),
                }
            end
        else
            local posV = cfg.positionV or "left"
            local startX = (posV == "left") and (thickness + padding + ghostSpan + ghostGap + 1) or 1
            local startY = 1
            
            local totalBoxesWidth, totalBoxesHeight = self:StackBoxes(orientation, self.playerBoxes, container, parent, startX, startY)
            if totalBoxesWidth < 48 then totalBoxesWidth = 48 end
            if totalBoxesHeight < 18 then totalBoxesHeight = 18 end

            self.xpBarFrame:ClearAllPoints()
            self.xpBarFrame:SetWidth(thickness)
            self.xpBarFrame:SetHeight(totalBoxesHeight)
            
            if posV == "left" then
                self.xpBarFrame:SetPoint("TOPLEFT", container, "TOPLEFT", 1, -1)
                container:SetWidth(thickness + padding + ghostSpan + ghostGap + totalBoxesWidth)
                container:SetHeight(totalBoxesHeight)
                dockMetrics = {
                    orientation = "v",
                    length = totalBoxesHeight,
                    offsetX = thickness + padding + 1,
                    offsetY = -1,
                }
            else
                self.xpBarFrame:SetPoint("TOPLEFT", container, "TOPLEFT", totalBoxesWidth + padding + 1, -1)
                container:SetWidth(totalBoxesWidth + padding + thickness + ghostGap + ghostSpan)
                container:SetHeight(totalBoxesHeight)
                dockMetrics = {
                    orientation = "v",
                    length = totalBoxesHeight,
                    offsetX = totalBoxesWidth + padding + thickness + ghostGap + 1,
                    offsetY = -1,
                }
            end
        end

        self:UpdateXPBar()
        if XToLevel.GhostRace then
            XToLevel.GhostRace:Update(container, dockMetrics)
        end
    end,
    
    
    
    StackPet = function(self)
        if not self.petBoxes or not self.petBoxes[1] then
            return
        end
        self.petBoxes[1]["visible"] = XToLevel.db.profile.averageDisplay.petKills
        self.petBoxes[2]["visible"] = XToLevel.db.profile.averageDisplay.petProgress
    
        local orientation = XToLevel.db.profile.averageDisplay.orientation or 'v'
        self:StackBoxes(orientation, self.petBoxes, XToLevel_AverageFrame_Blocky_PetFrame, 'XToLevel_AverageFrame_Blocky_PetFrameCounter', 1, 1);
        
        if XToLevel_AverageFrame_Blocky_PlayerFrame:IsVisible() then
            XToLevel_AverageFrame_Blocky_PetFrame:ClearAllPoints()
            if orientation == 'h' then
                XToLevel_AverageFrame_Blocky_PetFrame:SetPoint('TOPLEFT', 'XToLevel_AverageFrame_Blocky_PlayerFrame', 'TOPLEFT', 0, -(XToLevel_AverageFrame_Blocky_PlayerFrame:GetHeight() + 5));
            else
                XToLevel_AverageFrame_Blocky_PetFrame:SetPoint('TOPLEFT', 'XToLevel_AverageFrame_Blocky_PlayerFrame', 'TOPLEFT', XToLevel_AverageFrame_Blocky_PlayerFrame:GetWidth() + 5, 0);
            end
        else
            XToLevel_AverageFrame_Blocky_PetFrame:ClearAllPoints()
            if orientation == 'h' then
                XToLevel_AverageFrame_Blocky_PetFrame:SetPoint('TOPLEFT', 'XToLevel_AverageFrame_Blocky_PlayerFrame', 'TOPLEFT', 0, 0);
            else
                XToLevel_AverageFrame_Blocky_PetFrame:SetPoint('TOPLEFT', 'XToLevel_AverageFrame_Blocky_PlayerFrame', 'TOPLEFT', 0, 0);
            end
        end
    end,
    
    
    
    
    StackBoxes = function(self, direction, boxes, container, parent, startX, startY)
        local xcurr = startX or 1
        local ycurr = startY or 1
        local xmax = 0
        local ymax = 0
        local padding = 5
        
        for index, values in ipairs(boxes) do
            if values.visible and values.ref ~= nil then
                values.ref:ClearAllPoints();
                values.ref:SetPoint('TOPLEFT', parent, 'TOPLEFT', xcurr, ycurr);
                values.ref:Show()
                
                local w = values.ref:GetWidth() or 48
                local h = values.ref:GetHeight() or 18

                if direction == 'h' then
                    xcurr = xcurr + w + padding
                    ymax = (ymax < h and h) or ymax
                else
                    ycurr = ycurr - (h + padding)
                    xmax = (xmax < w and w) or xmax
                end
            elseif values.ref ~= nil then
                values.ref:Hide()
            end
        end
        
        local totalW, totalH
        if direction == 'h' then
            totalW = (xcurr > (startX or 1)) and (xcurr - (startX or 1) - padding) or 0
            totalH = ymax
            container:SetWidth(xcurr)
            container:SetHeight(math.max(1, math.abs(ycurr)))
        else
            totalW = xmax
            totalH = (startY or 1) - ycurr - padding
            if totalH < 0 then totalH = 0 end
            container:SetWidth(xmax + (startX or 1))
            container:SetHeight(math.max(1, -ycurr))
        end
        
        return totalW, totalH
    end,
    
    
    OnEvent = function(self)
        return true
    end,

    
    SetKills = function(self, value)
        XToLevel_AverageFrame_Blocky_PlayerFrameCounterKillsValueText:SetText(tonumber(value))
    end,
    
    
    SetQuests = function(self, value)
        XToLevel_AverageFrame_Blocky_PlayerFrameCounterQuestsValueText:SetText(tonumber(value))
    end,
    
    
    SetDungeons = function(self, value)
        XToLevel_AverageFrame_Blocky_PlayerFrameCounterDungeonsValueText:SetText(tonumber(value))
    end,
    
    
    SetBattles = function(self, value)
        XToLevel_AverageFrame_Blocky_PlayerFrameCounterBattlesValueText:SetText(tonumber(value))
    end,
    
    
    SetObjectives = function(self, value)
        XToLevel_AverageFrame_Blocky_PlayerFrameCounterObjectivesValueText:SetText(tonumber(value))
    end,

    
    
    SetProgress = function(self, percent)
        if percent ~= nil and (percent >= 0 and percent <= 100) then
            local progressFrame = XToLevel_AverageFrame_Blocky_PlayerFrameCounterProgress
            local progressBar = XToLevel_AverageFrame_Blocky_PlayerFrameCounterProgressBar
            local progressBarColor = XToLevel_AverageFrame_Blocky_PlayerFrameCounterProgressBarColor
            local progressText = XToLevel_AverageFrame_Blocky_PlayerFrameCounterProgressValueText
            
            local totalWidth = progressFrame:GetWidth() - 5
            local barWidth = totalWidth * (percent / 100)
            local bars = ceil((100 - percent) / 5)
            
            if barWidth == 0 then
                barWidth = 1
            end
            
            local hex, rgb = XToLevel.Lib:GetProgressColor(percent)
            rgb = { r= (rgb.r / 255), g= (rgb.g / 255), b= (rgb.b / 255) }
            
            progressBar:SetWidth(barWidth)
            if XToLevel.db.profile.averageDisplay.progressAsBars then
                progressText:SetText(tostring(bars) .. " " .. L['Bars'])
            else
                progressText:SetText(tostring(floor(percent)) .. "%")
            end
            progressText:SetTextColor(rgb.r, rgb.g, rgb.b, 1.0)
        end
    end,
	
	SetTimer = function(self, timeString)
		if type(timeString) == "string" then
			XToLevel_AverageFrame_Blocky_PlayerFrameCounterTimerValueText:SetText(timeString)
		end
	end,
    
      
    SetPetKills = function(self, value)
        XToLevel_AverageFrame_Blocky_PetFrameCounterKillsValueText:SetText(tonumber(value))
    end,
    
      
    SetPetProgress = function(self, percent)
       if percent ~= nil and (percent >= 0 and percent <= 100) then
            local progressFrame = XToLevel_AverageFrame_Blocky_PetFrameCounterProgress
            local progressBar = XToLevel_AverageFrame_Blocky_PetFrameCounterProgressBar
            local progressBarColor = XToLevel_AverageFrame_Blocky_PetFrameCounterProgressBarColor
            local progressText = XToLevel_AverageFrame_Blocky_PetFrameCounterProgressValueText
            
            local totalWidth = progressFrame:GetWidth() - 5
            local barWidth = totalWidth * (percent / 100)
            local bars = ceil((100 - percent) / 5)
            
            if barWidth == 0 then
                barWidth = 1
            end
            
            local hex, rgb = XToLevel.Lib:GetProgressColor(percent)
            rgb = { r= (rgb.r / 255), g= (rgb.g / 255), b= (rgb.b / 255) }
            
            progressBar:SetWidth(barWidth)
            if XToLevel.db.profile.averageDisplay.progressAsBars then
                progressText:SetText(tostring(bars) .. " " .. L['Bars'])
            else
                progressText:SetText(tostring(floor(percent)) .. "%")
            end
            progressText:SetTextColor(rgb.r, rgb.g, rgb.b, 1.0)
        end
    end,
    
    
    HeaderVisible = function(self, value)
        local header = XToLevel_AverageFrame_Blocky_PlayerFrameLabel
        if value ~= nil then
            if value == true then
                XToLevel_AverageFrame_Blocky_PlayerFrameLabel:Show()
                XToLevel_AverageFrame_Blocky_PlayerFrame:SetHeight(56)
                
                XToLevel_AverageFrame_Blocky_PlayerFrameCounter:ClearAllPoints()
                XToLevel_AverageFrame_Blocky_PlayerFrameCounter:SetPoint("TOPLEFT", XToLevel_AverageFrame_Blocky_PlayerFrame, "TOPLEFT", 0, -14);
                
                XToLevel_AverageFrame_Blocky_PlayerFrameProgress:ClearAllPoints()
                XToLevel_AverageFrame_Blocky_PlayerFrameProgress:SetPoint("TOPLEFT", XToLevel_AverageFrame_Blocky_PlayerFrame, "TOPLEFT", 15, -37);
                
            else
                XToLevel_AverageFrame_Blocky_PlayerFrameLabel:Hide()
                XToLevel_AverageFrame_Blocky_PlayerFrame:SetHeight(39)
                
                XToLevel_AverageFrame_Blocky_PlayerFrameCounter:ClearAllPoints()
                XToLevel_AverageFrame_Blocky_PlayerFrameCounter:SetPoint("TOPLEFT", XToLevel_AverageFrame_Blocky_PlayerFrame, "TOPLEFT", 0, 0);
                
                XToLevel_AverageFrame_Blocky_PlayerFrameProgress:ClearAllPoints()
                XToLevel_AverageFrame_Blocky_PlayerFrameProgress:SetPoint("TOPLEFT", XToLevel_AverageFrame_Blocky_PlayerFrame, "TOPLEFT", 15, -20);
            end
        else
            return XToLevel_AverageFrame_Blocky_PlayerFrameLabel:IsVisible()
        end
    end,

    
    Pulse = function(self)
        local win = self.window or XToLevel_AverageFrame_Blocky_PlayerFrame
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
    end
}