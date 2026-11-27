

XToLevel.Average =
{
    activeAPI = "Blocky",
    knownAPIs = {
        "Blocky",
        "Classic"
    }
}

function XToLevel.Average:SetScale(scale)
    scale = tonumber(scale) or 1.0
    if scale < 0.5 then scale = 0.5 elseif scale > 2.0 then scale = 2.0 end
    if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
        XToLevel.db.profile.averageDisplay.scale = scale
    end

    local function applyScaleWithTopLeftAnchor(frame, newScale)
        if not frame or not frame.SetScale then return end
        local oldScale = (frame.GetScale and frame:GetScale()) or 1.0
        local left = frame.GetLeft and frame:GetLeft()
        local top = frame.GetTop and frame:GetTop()
        if left and top and oldScale > 0 and newScale > 0 and frame.ClearAllPoints and frame.SetPoint and UIParent then
            local uiLeft = left * oldScale
            local uiTop = top * oldScale
            frame:SetScale(newScale)
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", uiLeft / newScale, uiTop / newScale)
            if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
                XToLevel.db.profile.averageDisplay.position = {
                    point = "TOPLEFT",
                    relativePoint = "BOTTOMLEFT",
                    x = uiLeft,
                    y = uiTop,
                }
            end
        else
            frame:SetScale(newScale)
        end
        if frame.SetUserPlaced then
            frame:SetUserPlaced(false)
        end
    end

    applyScaleWithTopLeftAnchor(XToLevel_AverageFrame_Blocky_PlayerFrame, scale)
    if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetScale then
        if not XToLevel_AverageFrame_Blocky_PetFrame.GetScale or XToLevel_AverageFrame_Blocky_PetFrame:GetScale() ~= scale then
            XToLevel_AverageFrame_Blocky_PetFrame:SetScale(scale)
        end
        if XToLevel_AverageFrame_Blocky_PetFrame.SetUserPlaced then
            XToLevel_AverageFrame_Blocky_PetFrame:SetUserPlaced(false)
        end
    end
    local classicFrame = (self.knownAPIs and XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Classic"] and XToLevel.AverageFrameAPI["Classic"].window) or XToLevel_AverageFrame_Classic
    applyScaleWithTopLeftAnchor(classicFrame, scale)
end

function XToLevel.Average:RestorePosition(frame)
    if not frame or not frame.SetPoint or not UIParent then return end
    local scale = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and tonumber(XToLevel.db.profile.averageDisplay.scale)) or 1.0
    if scale < 0.5 then scale = 0.5 elseif scale > 2.0 then scale = 2.0 end
    if frame.SetScale then frame:SetScale(scale) end

    local pos = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.position
    if pos and type(pos.x) == "number" and type(pos.y) == "number" then
        frame:ClearAllPoints()
        frame:SetPoint(pos.point or "TOPLEFT", UIParent, pos.relativePoint or "BOTTOMLEFT", pos.x / scale, pos.y / scale)
    else
        local left = frame.GetLeft and frame:GetLeft()
        local top = frame.GetTop and frame:GetTop()
        if left and top and UIParent then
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
    end
    if frame.SetUserPlaced then
        frame:SetUserPlaced(false)
    end
end

function XToLevel.Average:Initialize()
    self.activeAPI = self.knownAPIs[XToLevel.db.profile.averageDisplay.mode]
    for index, name in ipairs(self.knownAPIs) do
        XToLevel.AverageFrameAPI[name]:Initialize()
    end
    local scale = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.scale) or 1.0
    self:SetScale(scale)
    self:RestorePosition(XToLevel_AverageFrame_Blocky_PlayerFrame)
    if XToLevel_AverageFrame_Blocky_PetFrame and XToLevel_AverageFrame_Blocky_PetFrame.SetUserPlaced then
        XToLevel_AverageFrame_Blocky_PetFrame:SetUserPlaced(false)
    end
    local classicFrame = (self.knownAPIs and XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Classic"] and XToLevel.AverageFrameAPI["Classic"].window) or XToLevel_AverageFrame_Classic
    self:RestorePosition(classicFrame)
    self:Update()
end

function XToLevel.Average:Update()
    local maxLevel = (XToLevel.Player.GetMaxLevel and XToLevel.Player:GetMaxLevel()) or 60
    if (XToLevel.Player.level or 1) < maxLevel then
        if self.activeAPI ~= self.knownAPIs[XToLevel.db.profile.averageDisplay.mode] then
            for index, name in ipairs(self.knownAPIs) do
	            XToLevel.AverageFrameAPI[name]:Update()
	        end
	        if self.knownAPIs[XToLevel.db.profile.averageDisplay.mode] ~= nil then
                self:AlignBoxes(self.activeAPI, self.knownAPIs[XToLevel.db.profile.averageDisplay.mode])
                self.activeAPI = self.knownAPIs[XToLevel.db.profile.averageDisplay.mode]
            end
        end
        if self.knownAPIs[XToLevel.db.profile.averageDisplay.mode] ~= nil then
	        if XToLevel.Player.isActive then
		        XToLevel.AverageFrameAPI[self.activeAPI]:SetKills       (XToLevel.Player:GetAverageKillsRemaining() or nil)
		        XToLevel.AverageFrameAPI[self.activeAPI]:SetQuests      (XToLevel.Player:GetAverageQuestsRemaining() or nil)
		        XToLevel.AverageFrameAPI[self.activeAPI]:SetDungeons    (XToLevel.Player:GetAverageDungeonsRemaining() or nil)
		        XToLevel.AverageFrameAPI[self.activeAPI]:SetBattles     (XToLevel.Player:GetAverageBGsRemaining() or nil)
		        XToLevel.AverageFrameAPI[self.activeAPI]:SetObjectives  (XToLevel.Player:GetAverageBGObjectivesRemaining() or nil)
		        XToLevel.AverageFrameAPI[self.activeAPI]:SetProgress    (XToLevel.Lib:round((XToLevel.Player.currentXP or 0) / (XToLevel.Player.maxXP or 1) * 100, 1))
			    
	        end
	        if XToLevel.Pet.isActive or XToLevel.Pet.hasBeenActive then
	            XToLevel.AverageFrameAPI[self.activeAPI]:SetPetKills    (XToLevel.Pet:GetAverageKillsRemaining() or nil);
	            XToLevel.AverageFrameAPI[self.activeAPI]:SetPetProgress (floor(XToLevel.Pet:GetProgressAsPercentage(0)));
	        end
	        XToLevel.AverageFrameAPI[self.activeAPI]:Update()
        end
    elseif XToLevel.AverageFrameAPI and self.activeAPI and XToLevel.AverageFrameAPI[self.activeAPI] and XToLevel.AverageFrameAPI[self.activeAPI].Hide then
        XToLevel.AverageFrameAPI[self.activeAPI]:Hide()
    end
end

function XToLevel.Average:UpdateTimer(secondsToLevel)
    if self.knownAPIs[XToLevel.db.profile.averageDisplay.mode] ~= nil then
        if type(secondsToLevel) == "number" and secondsToLevel > 0 and secondsToLevel ~= math.huge and tostring(secondsToLevel) ~= "1.#INF" then
            local formattedTime
            if secondsToLevel < 60 then
                formattedTime = string.format("%ds", math.floor(secondsToLevel))
            elseif secondsToLevel < 3600 then
                local m = math.floor(secondsToLevel / 60)
                local s = math.floor(secondsToLevel % 60)
                if s > 30 then
                    m = m + 1
                end
                formattedTime = string.format("%dm", m)
            else
                local h = math.floor(secondsToLevel / 3600)
                local m = math.floor((secondsToLevel % 3600) / 60)
                if m > 30 then
                    h = h + 1
                end
                formattedTime = string.format("%dh", h)
            end
            XToLevel.AverageFrameAPI[self.activeAPI]:SetTimer(formattedTime)
        else
            XToLevel.AverageFrameAPI[self.activeAPI]:SetTimer("N/A")
        end
        if XToLevel.AverageFrameAPI[self.activeAPI] and XToLevel.AverageFrameAPI[self.activeAPI].UpdateXPBar then
            XToLevel.AverageFrameAPI[self.activeAPI]:UpdateXPBar()
        end
    end
    if XToLevel.GhostRace and XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.enabled then
        XToLevel.GhostRace:Update()
    end
end

function XToLevel.Average:AlignBoxes(parent, child)
    if parent ~= child and parent ~= nil and child ~= nil then
	    local parentAPI = XToLevel.AverageFrameAPI[parent]
	    local childAPI = XToLevel.AverageFrameAPI[child]
	    childAPI:AlignTo(parentAPI)
    end
end

function XToLevel.Average:PulseFrame()
    local modeIdx = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.mode) or 1
    local activeName = self.activeAPI or self.knownAPIs[modeIdx] or "Blocky"
    local api = XToLevel.AverageFrameAPI and activeName and XToLevel.AverageFrameAPI[activeName]
    if api and api.Pulse then
        api:Pulse()
    end
end
