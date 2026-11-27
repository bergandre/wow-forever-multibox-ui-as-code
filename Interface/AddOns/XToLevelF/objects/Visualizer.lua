local _, addonTable = ...

XToLevel.Visualizer = {
    frame = nil,
    sidebarScroll = nil,
    sidebarContent = nil,
    rightContent = nil,
    
    
    overviewPanel = nil,
    overviewScroll = nil,
    overviewContent = nil,
    
    curvePanel = nil,
    
    zonesPanel = nil,
    zonesScroll = nil,
    zonesContent = nil,
    
    dangerPanel = nil,
    dangerScroll = nil,
    dangerContent = nil,
    
    timelinePanel = nil,
    timelineScroll = nil,
    timelineContent = nil,
    
    
    tabButtons = {},
    
    
    rows = {},
    usedDots = {},
    dotPool = {},
    usedPoiDots = {},
    poiPool = {},
    usedTimelineRows = {},
    timelineRowPool = {},
    
    
    
    sidebarButtons = {},
    sidebarButtonPool = {},
    
    
    sidebarLevelCache = nil,
    
    overviewStrings = {},
    overviewTextures = {},
    zonesStrings = {},
    zonesTextures = {},
    dangerStrings = {},
    dangerTextures = {},
    liveLabels = {},
    
    charSelectBtn = nil,
    purgeCharBtn = nil,
    charDropdown = nil,
    charDropButtons = {},
    contextMenuFrame = nil,

    
    activeTab = 1, 
    selectedLevel = nil,
    selectedCharacterKey = nil,
    selectedCharacters = nil, 
    initialized = false,
    recordsClassFilter = "ALL",
    recordsPanel = nil,
    recordsScroll = nil,
    recordsContent = nil,
    recordsFilterBtn = nil,
    
    
    filterPlaystyle = 1, 
    filterSource = 1,    
    
    
    
    
    
    
    
    
    fontSizeBtn = nil,
    FONT_PRESETS = {
        [1] = { nameKey = "Dashboard Small", delta = 0 },
        [2] = { nameKey = "Dashboard Normal", delta = 2 },
        [3] = { nameKey = "Dashboard Large", delta = 3 },
    },
}

local LAYOUT = {
    
    MIN_WIDTH    = 980,
    MIN_HEIGHT   = 420,
    MAX_WIDTH    = 1800,
    MAX_HEIGHT   = 1000,
    DEFAULT_W    = 1030,
    DEFAULT_H    = 500,

    
    HEADER_H     = 34,   
    LEFT_TOP     = 83,   
    PADDING      = 15,   
    SPLITTER_X   = 465,  
    TAB_H        = 30,   

    
    SPLIT_RATIO  = 0.44, 

    
    frameW       = 1030,
    frameH       = 500,
    leftW        = 440,
    rightW       = 540,
    rightX       = 475,
    sidebarH     = 402,
    panelW       = 530,
    panelH       = 405,
    scrollW      = 510,
    scrollH      = 400,
    contentW     = 500,
    cardW        = 500,
    barW         = 480,
    sidebarBtnW  = 425,
    miniBarW     = 409,
    graphW       = 520,
    graphH       = 330,
}
XToLevel.Visualizer.LAYOUT = LAYOUT

local COMPARE_COLORS = {
    [1] = {
        nameKey = "Dashboard Run 1",
        hex = "|cFF33FF33",
        color = { 0.2, 0.9, 0.2, 1.0 },
        fill = { 0.2, 0.8, 0.3, 0.20 },
        line = { 0.2, 0.9, 0.2, 1.0 },
        dot = { 0.2, 0.9, 0.2, 1.0 },
        barSolo = { 0.2, 0.8, 0.2, 1.0 },
        barParty = { 0.1, 0.5, 0.2, 1.0 },
        bg = { 0.1, 0.35, 0.15, 0.6 },
    },
    [2] = {
        nameKey = "Dashboard Run 2",
        hex = "|cFF3399FF",
        color = { 0.2, 0.6, 1.0, 1.0 },
        fill = { 0.2, 0.5, 0.9, 0.20 },
        line = { 0.2, 0.6, 1.0, 1.0 },
        dot = { 0.2, 0.6, 1.0, 1.0 },
        barSolo = { 0.2, 0.6, 1.0, 1.0 },
        barParty = { 0.1, 0.3, 0.7, 1.0 },
        bg = { 0.1, 0.25, 0.5, 0.6 },
    },
    [3] = {
        nameKey = "Dashboard Run 3",
        hex = "|cFFFF9933",
        color = { 1.0, 0.6, 0.2, 1.0 },
        fill = { 0.9, 0.5, 0.2, 0.20 },
        line = { 1.0, 0.6, 0.2, 1.0 },
        dot = { 1.0, 0.6, 0.2, 1.0 },
        barSolo = { 1.0, 0.6, 0.2, 1.0 },
        barParty = { 0.7, 0.4, 0.1, 1.0 },
        bg = { 0.4, 0.25, 0.1, 0.6 },
    },
}

function XToLevel.Visualizer:GetFontSizePreset()
    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.visualizer and XToLevel.db.profile.visualizer.fontSize
    if not p or p < 1 or p > 3 then p = 2 end
    return p
end

function XToLevel.Visualizer:GetFontSizeLabel()
    local p = self:GetFontSizePreset()
    local preset = self.FONT_PRESETS[p]
    
    if preset and preset.nameKey then return L[preset.nameKey] end
    return L["Dashboard Normal"]
end

function XToLevel.Visualizer:GetFontObject(baseFont)
    local preset = self:GetFontSizePreset()
    local delta = (self.FONT_PRESETS[preset] and self.FONT_PRESETS[preset].delta) or 0
    if delta == 0 then
        if type(baseFont) == "string" and _G[baseFont] then
            return _G[baseFont]
        end
        return baseFont or "GameFontHighlightSmall"
    end
    local baseName = type(baseFont) == "string" and baseFont or (baseFont and baseFont.GetName and baseFont:GetName()) or "GameFontHighlightSmall"
    local name = "XToLevel_Font_" .. tostring(baseName) .. "_" .. tostring(preset)
    local fo = _G[name]
    if not fo and CreateFont then
        fo = CreateFont(name)
    end
    if fo then
        local baseObj = (type(baseFont) == "table" and baseFont) or _G[baseName]
        if baseObj and fo.CopyFontObject then
            fo:CopyFontObject(baseObj)
            if baseObj.GetFont and fo.SetFont then
                local fFile, fSize, fFlags = baseObj:GetFont()
                if fFile and fSize then
                    fo:SetFont(fFile, math.max(7, fSize + delta), fFlags)
                end
            end
        end
    end
    return fo or (type(baseFont) == "string" and _G[baseFont]) or baseFont or "GameFontHighlightSmall"
end

function XToLevel.Visualizer:ApplyFont(fs, baseFont)
    if fs and fs.SetFontObject then
        fs:SetFontObject(self:GetFontObject(baseFont))
    end
end

function XToLevel.Visualizer:UpdateFontSizeButton()
    if self.fontSizeBtn then
        self.fontSizeBtn:SetText(L["Dashboard Font Prefix"] .. self:GetFontSizeLabel())
    end
end

function XToLevel.Visualizer:UpdateFilterButtons()
    if self.btnStyle then
        local fStyles = {L["Dashboard Style All"], L["Dashboard Style Solo"], L["Dashboard Style Group"]}
        self.btnStyle:SetText(string.format(L["Dashboard Filter Style Format"], fStyles[self.filterPlaystyle or 1] or fStyles[1]))
    end
    if self.btnSource then
        local fSources = {L["Dashboard Source All"], L["Dashboard Source Quests"], L["Dashboard Source Dungeons"], L["Dashboard Source Grinding"]}
        self.btnSource:SetText(string.format(L["Dashboard Filter Source Format"], fSources[self.filterSource or 1] or fSources[1]))
    end
end

function XToLevel.Visualizer:SetFontSizePreset(preset)
    if not preset or preset < 1 or preset > 3 then preset = 2 end
    if not (XToLevel.db and XToLevel.db.profile) then return end
    if not XToLevel.db.profile.visualizer then XToLevel.db.profile.visualizer = {} end
    XToLevel.db.profile.visualizer.fontSize = preset
    self:UpdateFontSizeButton()
    if self.frame and self.frame:IsShown() then
        self:Render()
    end
end

function XToLevel.Visualizer:CycleFontSize()
    local curr = self:GetFontSizePreset()
    local nextPreset = curr + 1
    if nextPreset > 3 then nextPreset = 1 end
    self:SetFontSizePreset(nextPreset)
end

function XToLevel.Visualizer:UpdateLayout()
    if not self.frame then return end
    local w, h
    if self.frame.GetSize then
        w, h = self.frame:GetSize()
    else
        w = self.frame.GetWidth and self.frame:GetWidth()
        h = self.frame.GetHeight and self.frame:GetHeight()
    end
    w = math.max(LAYOUT.MIN_WIDTH, math.min(LAYOUT.MAX_WIDTH, w or LAYOUT.DEFAULT_W))
    h = math.max(LAYOUT.MIN_HEIGHT, math.min(LAYOUT.MAX_HEIGHT, h or LAYOUT.DEFAULT_H))

    LAYOUT.frameW = w
    LAYOUT.frameH = h

    local usable = w - (LAYOUT.PADDING * 2)
    LAYOUT.leftW      = math.floor(usable * LAYOUT.SPLIT_RATIO)
    LAYOUT.SPLITTER_X = LAYOUT.PADDING + LAYOUT.leftW + 10
    LAYOUT.rightX     = LAYOUT.SPLITTER_X + 10
    LAYOUT.rightW     = w - LAYOUT.rightX - LAYOUT.PADDING

    local bodyH       = h - LAYOUT.HEADER_H - 14
    LAYOUT.sidebarH   = bodyH - (LAYOUT.LEFT_TOP - LAYOUT.HEADER_H) - 1
    LAYOUT.panelW     = LAYOUT.rightW - 10
    LAYOUT.panelH     = bodyH - LAYOUT.TAB_H - 17
    LAYOUT.scrollW    = LAYOUT.panelW - 20
    LAYOUT.scrollH    = LAYOUT.panelH - 5
    LAYOUT.contentW   = LAYOUT.scrollW - 10
    LAYOUT.cardW      = LAYOUT.contentW
    LAYOUT.barW       = LAYOUT.cardW - 20
    LAYOUT.sidebarBtnW = LAYOUT.leftW - 15
    LAYOUT.miniBarW   = LAYOUT.sidebarBtnW - 16
    LAYOUT.graphW     = LAYOUT.panelW - 10
    LAYOUT.graphH     = LAYOUT.panelH - 75

    
    if self.charSelectBtn then
        self.charSelectBtn:SetWidth(LAYOUT.leftW)
    end
    if self.btnStyle and self.btnSource then
        local filterBtnW = math.floor((LAYOUT.leftW - 8) / 2)
        self.btnStyle:SetWidth(filterBtnW)
        self.btnSource:SetWidth(filterBtnW)
    end
    if self.sidebarScroll then
        self.sidebarScroll:SetSize(LAYOUT.leftW, LAYOUT.sidebarH)
    end
    if self.sidebarContent then
        self.sidebarContent:SetWidth(LAYOUT.leftW - 10)
    end
    if self.charDropdown then
        self.charDropdown:SetWidth(LAYOUT.leftW)
        if self.charDropdown.content then
            self.charDropdown.content:SetWidth(LAYOUT.leftW - 30)
        end
    end

    
    if self.splitterTex then
        self.splitterTex:ClearAllPoints()
        self.splitterTex:SetPoint("TOPLEFT", self.frame, "TOPLEFT", LAYOUT.SPLITTER_X, -LAYOUT.HEADER_H)
        self.splitterTex:SetSize(1, bodyH)
    end

    
    if self.rightContent then
        self.rightContent:ClearAllPoints()
        self.rightContent:SetPoint("TOPLEFT", self.frame, "TOPLEFT", LAYOUT.rightX, -LAYOUT.HEADER_H)
        self.rightContent:SetSize(LAYOUT.rightW, bodyH)
    end

    
    local scrollPanels = {
        { self.overviewPanel, self.overviewScroll, self.overviewContent },
        { self.zonesPanel,    self.zonesScroll,    self.zonesContent },
        { self.dangerPanel,   self.dangerScroll,   self.dangerContent },
        { self.timelinePanel, self.timelineScroll,  self.timelineContent },
        { self.recordsPanel,  self.recordsScroll,  self.recordsContent },
    }
    for _, p in ipairs(scrollPanels) do
        if p[1] then p[1]:SetSize(LAYOUT.panelW, LAYOUT.panelH) end
        if p[2] then p[2]:SetSize(LAYOUT.scrollW, LAYOUT.scrollH) end
        if p[3] then p[3]:SetWidth(LAYOUT.contentW) end
    end

    
    if self.curvePanel then
        self.curvePanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    end
    if self.graph then
        self.graph:SetWidth(LAYOUT.graphW)
        self.graph:SetHeight(LAYOUT.graphH)
    end
end

local function SkinScrollBar(scrollFrame)
    if not (scrollFrame and scrollFrame.GetName) then return end
    local name = scrollFrame:GetName()
    if not name then return end
    local scrollbar = _G[name.."ScrollBar"]
    if scrollbar then
        local up = _G[name.."ScrollBarScrollUpButton"]
        local down = _G[name.."ScrollBarScrollDownButton"]
        if up then up:Hide() up:SetScale(0.0001) end
        if down then down:Hide() down:SetScale(0.0001) end
        local thumb = scrollbar:GetThumbTexture()
        if thumb then
            thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
            thumb:SetVertexColor(1, 0.82, 0, 0.4)
            thumb:SetWidth(6)
        end
        scrollbar:SetWidth(8)
    end
end

function XToLevel.Visualizer:UpdateTabStyles()
    for _, btn in ipairs(self.tabButtons) do
        if btn.tabID == self.activeTab then
            btn:SetText("|cFFFFD100" .. btn.rawText .. "|r")
            if btn.activeHighlight then btn.activeHighlight:Show() end
        else
            btn:SetText("|cFFB0B0B0" .. btn.rawText .. "|r")
            if btn.activeHighlight then btn.activeHighlight:Hide() end
        end
    end
end

local function GetClassColorHex(classKey)
    if classKey and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classKey] then
        local c = RAID_CLASS_COLORS[classKey]
        if c.colorStr then
            return "|c" .. c.colorStr
        else
            return string.format("|cff%02x%02x%02x", math.floor((c.r or 1) * 255), math.floor((c.g or 1) * 255), math.floor((c.b or 1) * 255))
        end
    end
    return "|cFFFFFFFF"
end

function XToLevel.Visualizer:GetCurrentCharacterKey()
    if XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char then
        local k = XToLevel.db.keys.char
        if k and not k:find("^Unknown") then
            return k
        end
    end
    local name = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")) or UnitName("player") or "Unknown"
    local realm = GetRealmName() or ""
    if realm ~= "" then
        return name .. " - " .. realm
    end
    return name
end

function XToLevel.Visualizer:GetSelectedCharacters()
    if not self.selectedCharacters or #self.selectedCharacters == 0 then
        self.selectedCharacters = { self:GetSelectedCharacterKey() }
    end
    return self.selectedCharacters
end

function XToLevel.Visualizer:GetCharacterSelectionIndex(charKey)
    local chars = self:GetSelectedCharacters()
    for i, k in ipairs(chars) do
        if k == charKey then return i end
    end
    return nil
end

function XToLevel.Visualizer:ToggleCharacterSelection(charKey)
    local chars = self:GetSelectedCharacters()
    local idx = self:GetCharacterSelectionIndex(charKey)
    if idx then
        if #chars > 1 then
            table.remove(chars, idx)
            self.selectedCharacterKey = chars[1]
        end
    else
        if #chars < 3 then
            table.insert(chars, charKey)
        else
            chars[3] = charKey
        end
    end
    self.selectedCharacters = chars
end

function XToLevel.Visualizer:SelectSingleCharacter(charKey)
    self.selectedCharacters = { charKey }
    self.selectedCharacterKey = charKey
end

function XToLevel.Visualizer:GetCharacterDisplayName(charKey)
    local isCurrent = (charKey == self:GetCurrentCharacterKey())
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    local entry = svChar and svChar[charKey]
    local info = entry and entry.info or {}

    local name = info.name
    if not name or name == "" then
        name = charKey:match("^(.-)%s*%-%s*(.-)$") or charKey
    end
    if isCurrent then
        local fullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player"))
        if fullName then name = fullName end
    end
    return name, info.class or "WARRIOR", info.realm or GetRealmName(), info.level or 1
end

function XToLevel.Visualizer:GetSelectedCharacterKey()
    if self.selectedCharacters and self.selectedCharacters[1] then
        return self.selectedCharacters[1]
    end
    return self.selectedCharacterKey or self:GetCurrentCharacterKey()
end

function XToLevel.Visualizer:IsCurrentCharacterSelected()
    return self:GetSelectedCharacterKey() == self:GetCurrentCharacterKey()
end

function XToLevel.Visualizer:GetSelectedCharData()
    return self:GetLevelDataForChar(self:GetSelectedCharacterKey(), self.selectedLevel)
end

function XToLevel.Visualizer:GetLevelDataForChar(charKey, lvl)
    local currentKey = self:GetCurrentCharacterKey()
    local isCurrent = (charKey == currentKey)
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    local charEntry = svChar and svChar[charKey]
    local charData = (isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data) or (charEntry and charEntry.data)
    
    local currLevel = UnitLevel("player") or 1
    if isCurrent and (lvl == "Active" or not lvl) then
        if XToLevel.Player and XToLevel.Player.UpdatePartyState then
            XToLevel.Player:UpdatePartyState()
        end
        
        
        
        
        
        
        if XToLevel.Player and XToLevel.Player.UpdateZoneTracking then
            XToLevel.Player:UpdateZoneTracking()
        end
        local ld = (charData and charData.levelData) or (charEntry and charEntry.data and charEntry.data.levelData)
        local totalT = (ld and ld.soloTime or 0) + (ld and ld.partyTime or 0)
        if totalT < 1 then totalT = 1 end
        local currGold = (GetMoney and GetMoney()) or 0
        local goldStart = (ld and ld.goldAtStart) or currGold
        local netGold = currGold - goldStart
        local lowestSubzone = ld and ((ld.lowestHpDetails and ld.lowestHpDetails.zone) or ld.lowestHpSubzone) or ""
        local timer = (charData and charData.timer) or (charEntry and charEntry.data and charEntry.data.timer)
        
            
            
            
            
            
            
            
            local pbEntry, pbClassToken = nil, nil
            if XToLevel.Config and XToLevel.Config.GetPersonalBest then
                pbClassToken = (XToLevel.Player and XToLevel.Player.GetPBClass
                    and XToLevel.Player:GetPBClass()) or nil
                pbEntry = XToLevel.Config:GetPersonalBest(pbClassToken, currLevel)
            end

            return {
            level = currLevel,
            isActive = true,
            totalXP = XToLevel.Player.maxXP or 1,
            activeTime = totalT,
            totalTime = totalT,
            soloTime = ld and ld.soloTime or 0,
            partyTime = ld and ld.partyTime or 0,
            soloXP = ld and ld.soloXP or 0,
            partyXP = ld and ld.partyXP or 0,
            groupTime = ld and ld.groupTime or { [1] = ld and ld.soloTime or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
            groupXP = ld and ld.groupXP or { [1] = ld and ld.soloXP or 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
            killsXP = ld and ld.killsXP or 0,
            questsXP = ld and ld.questsXP or 0,
            dungeonsXP = ld and ld.dungeonsXP or 0,
            tradeskillXP = ld and ld.tradeskillXP or 0,
            restedXPConsumed = ld and ld.restedXPConsumed or 0,
            wasInPartyMax = ld and ld.maxPartySize or 0,
            startTime = (charData and charData.levelStartTimestamp) or (charEntry and charEntry.data and charEntry.data.levelStartTimestamp),
            endTime = time(),
            events = (timer and timer.activeEvents) or {},
            snapshots = (timer and timer.activeSnapshots) or {},
            zones = ld and ld.zones or {},
            zoneOrder = ld and ld.zoneOrder or 0,
            primaryZone = ld and ld.primaryZone or (GetZoneText and GetZoneText() or "Unknown"),
            explorationXP = ld and ld.explorationXP or 0,
            deaths = ld and ld.deaths or {},
            totalDeaths = ld and ld.deaths and #ld.deaths or 0,
            corpseWalkTime = ld and ld.corpseWalkTime or 0,
            lowestHpPct = ld and ld.lowestHpPct or 100,
            lowestHpSubzone = lowestSubzone,
            lowestHpDetails = ld and ld.lowestHpDetails,
            goldAtDing = currGold,
            netGoldEarned = netGold,
            maxBurstXP = ld and ld.maxBurstXP or 0,
            questsCount = ld and (ld.totalQuests or ld.questsCount) or 0,
            weaponUpgrades = ld and ld.weaponUpgrades or {},
            splitDelta = nil,
            isGoldSplit = false,
            
            
            pbDuration = pbEntry and pbEntry.levelBest or nil,
            
            
            
            pbCumulative = pbEntry and pbEntry.cumulativeBest or nil,
            pbEstimated = (pbEntry and pbEntry.estimated) == true,
            pbClass = pbClassToken,
            
            
            
            
            
            
            
            
            isGoldClassSplit = (pbEntry and pbEntry.cumulativeBest ~= nil) or false,
            estimated = true, 
        }
    end

    if lvl == "Active" then
        lvl = currLevel
    end

    if type(lvl) == "number" then
        if charEntry and charEntry.data and charEntry.data.levelHistory and charEntry.data.levelHistory[lvl] then
            local archived = charEntry.data.levelHistory[lvl]
            
            
            
            if type(archived) == "table" then
                local pbcClass = (charEntry.info and charEntry.info.class)
                    or (isCurrent and XToLevel.Player and XToLevel.Player.GetPBClass
                        and XToLevel.Player:GetPBClass()) or nil
                local pbE = (XToLevel.Config and XToLevel.Config.GetPersonalBest)
                    and XToLevel.Config:GetPersonalBest(pbcClass, lvl) or nil
                archived.pbCumulative = pbE and pbE.cumulativeBest or nil
                archived.pbEstimated = (pbE and pbE.estimated) == true
                archived.pbClass = pbcClass
                archived.estimated = (archived.estimated == true)
                
                
                archived.isGoldClassSplit = (function()
                    local cum = archived.cumulativeRuntime or archived.cumulativeTime
                    local best = pbE and pbE.cumulativeBest
                    if not (cum and cum > 0 and best and best > 0) then return false end
                    return cum <= best + 1
                end)()
            end
            return archived
        end
        if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory and XToLevel.db.char.data.levelHistory[lvl] then
            local curArch = XToLevel.db.char.data.levelHistory[lvl]
            if type(curArch) == "table" then
                curArch.estimated = (curArch.estimated == true)
            end
            return curArch
        end
    end
    return nil
end

function XToLevel.Visualizer:InsertTextIntoChat(text)
    if not text or text == "" then return false end
    if XToLevel.Lib and XToLevel.Lib.StripColors then
        text = XToLevel.Lib:StripColors(text)
    end
    if #text > 254 then
        text = string.sub(text, 1, 251) .. "..."
    end

    local editBox = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if editBox and editBox.IsVisible and editBox:IsVisible() then
        if editBox.Insert then
            editBox:Insert(text)
            return true
        end
    end

    if ChatEdit_InsertLink and ChatEdit_InsertLink(text) then
        return true
    end

    if ChatFrame_OpenChat then
        ChatFrame_OpenChat(text)
        return true
    end

    return false
end

function XToLevel.Visualizer:SanitizeChatString(str)
    if not str then return "" end
    if XToLevel.Lib and XToLevel.Lib.StripColors then
        str = XToLevel.Lib:StripColors(str)
    end
    if #str > 254 then
        str = string.sub(str, 1, 251) .. "..."
    end
    return str
end

function XToLevel.Visualizer:FormatLevelSummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local deathsCount = (data.deaths and #data.deaths) or data.totalDeaths or 0

    if lvl == "Active" or (data.isActive and (not lvl or lvl == "Active")) then
        local currXP = (XToLevel.Player and XToLevel.Player.currentXP) or 0
        local maxXP = (XToLevel.Player and XToLevel.Player.maxXP) or 1
        local xpPct = math.floor((currXP / math.max(1, maxXP)) * 100)
        local totalT = data.activeTime or data.totalTime or 1
        if totalT < 1 then totalT = 1 end
        local totalXP = (data.soloXP or 0) + (data.partyXP or 0)
        local pace = math.floor((totalXP / totalT) * 3600)
        local soloPct = math.max(0, math.min(100, math.floor(((data.soloTime or 0) / totalT) * 100)))
        local groupPct = 100 - soloPct
        local paceStr = string.format("%s XP/h", XToLevel.Lib:NumberFormat(pace))
        local timeStr = XToLevel.Lib:TimeFormat(totalT)

        local currLvl = (UnitLevel and UnitLevel("player")) or data.level or 1
        local currXPFmt = XToLevel.Lib:NumberFormat(currXP)
        local maxXPFmt = XToLevel.Lib:NumberFormat(maxXP)

        local msg = string.format(L["Chat Active Level Summary"], charName, currLvl, currXPFmt, maxXPFmt, xpPct, timeStr, paceStr, soloPct, groupPct, deathsCount)
        return self:SanitizeChatString(msg)
    else
        local histLvl = tonumber(lvl) or data.level or 1
        local totalT = data.activeTime or data.totalTime or 1
        if totalT < 1 then totalT = 1 end
        local totalXP = data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1
        local pace = math.floor((totalXP / totalT) * 3600)
        local soloPct = math.max(0, math.min(100, math.floor(((data.soloTime or 0) / totalT) * 100)))
        local groupPct = 100 - soloPct
        local paceStr = string.format("%s XP/h", XToLevel.Lib:NumberFormat(pace))
        local timeStr = XToLevel.Lib:TimeFormat(totalT)
        local cumT = data.cumulativeRuntime or data.cumulativeTime or 0
        local cumStr = (cumT > 0) and XToLevel.Lib:TimeFormat(cumT) or "--"

        local pbBadge = ""
        if data.isGoldSplit then
            pbBadge = " [PB]"
        elseif data.splitDelta and data.splitDelta ~= 0 then
            pbBadge = " [" .. XToLevel.Lib:FormatDeltaTime(data.splitDelta) .. "]"
        end
        if data.isGoldClassSplit then
            pbBadge = pbBadge .. " [PBc]"
        end

        local msg = string.format(L["Chat Level Summary"], charName, histLvl, timeStr, cumStr, paceStr, soloPct, groupPct, deathsCount, pbBadge)
        return self:SanitizeChatString(msg)
    end
end

function XToLevel.Visualizer:FormatSplitsSummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalT = data.activeTime or data.totalTime or 1
    if totalT < 1 then totalT = 1 end
    local totalXP = data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1
    local pace = math.floor((totalXP / totalT) * 3600)
    local paceStr = string.format("%s XP/h", XToLevel.Lib:NumberFormat(pace))
    local timeStr = XToLevel.Lib:TimeFormat(totalT)

    local vsPB = L["Dashboard No Prior PB"]
    if data.isGoldSplit then
        vsPB = L["Dashboard PB New"]
    elseif data.splitDelta and data.splitDelta ~= 0 then
        vsPB = XToLevel.Lib:FormatDeltaTime(data.splitDelta) .. " vs PB"
    elseif data.pbDuration then
        vsPB = "PB " .. XToLevel.Lib:TimeFormat(data.pbDuration)
    end

    local cumT = data.cumulativeRuntime or data.cumulativeTime or 0
    local cumStr = (cumT > 0) and XToLevel.Lib:TimeFormat(cumT) or "--"

    local classPB = ""
    if data.pbCumulative and data.pbCumulative > 0 then
        classPB = " (Class PB: " .. XToLevel.Lib:TimeFormat(data.pbCumulative) .. ")"
    end

    local recordBadge = ""
    if data.isGoldSplit then
        recordBadge = " [PB]"
    end
    if data.isGoldClassSplit then
        recordBadge = recordBadge .. " [PBc]"
    end

    local lvlStr = tostring(lvl or data.level or "")
    local msg = string.format(L["Chat Splits Summary"], charName, lvlStr, timeStr, vsPB, cumStr, classPB, paceStr, recordBadge)
    return self:SanitizeChatString(msg)
end

function XToLevel.Visualizer:FormatPlaystyleSummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalT = data.activeTime or data.totalTime or 1
    if totalT < 1 then totalT = 1 end
    local soloT = data.soloTime or 0
    local partyT = data.partyTime or 0
    local soloPct = math.max(0, math.min(100, math.floor((soloT / totalT) * 100)))
    local groupPct = 100 - soloPct

    local maxM = data.wasInPartyMax or 0
    if data.groupTime then
        for s = 5, 2, -1 do
            if (data.groupTime[s] or 0) > 0 or (data.groupXP and (data.groupXP[s] or 0) > 0) then
                maxM = math.max(maxM, s)
                break
            end
        end
    end
    local peakStr = L["Dashboard Solo No Group"]
    if maxM >= 2 then
        peakStr = string.format(L["Dashboard Man Party"], math.min(5, maxM))
        if maxM > 5 then
            peakStr = string.format(L["Dashboard Raid Party"], maxM)
        end
    end

    
    local bestPace = 0
    local bestLabel = ""
    local groupTiers = {
        { id = 1, name = "Solo" },
        { id = 2, name = "Duo" },
        { id = 3, name = "3-man" },
        { id = 4, name = "4-man" },
        { id = 5, name = "5-man" },
    }
    for _, tier in ipairs(groupTiers) do
        local s = tier.id
        local t = (data.groupTime and data.groupTime[s]) or (s == 1 and soloT) or 0
        local xp = (data.groupXP and data.groupXP[s]) or (s == 1 and (data.soloXP or 0)) or 0
        if t > 0 and xp > 0 then
            local p = math.floor((xp / t) * 3600)
            if p > bestPace then
                bestPace = p
                bestLabel = tier.name
            end
        end
    end
    if bestPace == 0 then
        local totalXP = (data.soloXP or 0) + (data.partyXP or 0)
        bestPace = math.floor((totalXP / totalT) * 3600)
        bestLabel = (groupPct > 0) and "Group" or "Solo"
    end
    local bestStr = string.format("%s (%s XP/h)", bestLabel, XToLevel.Lib:NumberFormat(bestPace))

    local lvlStr = tostring(lvl or data.level or "")
    local msg = string.format(L["Chat Playstyle Summary"], charName, lvlStr, XToLevel.Lib:TimeFormat(soloT), soloPct, XToLevel.Lib:TimeFormat(partyT), groupPct, peakStr, bestStr)
    return self:SanitizeChatString(msg)
end

function XToLevel.Visualizer:FormatXPSourcesSummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local totalXP = data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0)) or 1
    local questsXP = data.questsXP or 0
    local killsXP = data.killsXP or 0
    local questsPct = math.max(0, math.min(100, math.floor((questsXP / totalXP) * 100)))
    local killsPct = math.max(0, math.min(100, math.floor((killsXP / totalXP) * 100)))

    local dungPart = ""
    if (data.dungeonsXP or 0) > 0 then
        local dungPct = math.floor((data.dungeonsXP / totalXP) * 100)
        dungPart = string.format(" | Dung: %s (%d%%)", XToLevel.Lib:NumberFormat(data.dungeonsXP), dungPct)
    end
    local craftPart = ""
    if (data.tradeskillXP or 0) > 0 then
        local craftPct = math.floor((data.tradeskillXP / totalXP) * 100)
        craftPart = string.format(" | Craft: %s (%d%%)", XToLevel.Lib:NumberFormat(data.tradeskillXP), craftPct)
    end
    local restedPart = ""
    if (data.restedXPConsumed or 0) > 0 then
        restedPart = string.format(" | Rested: %s", XToLevel.Lib:NumberFormat(data.restedXPConsumed))
    end

    local lvlStr = tostring(lvl or data.level or "")
    local msg = string.format(L["Chat XP Sources Summary"], charName, lvlStr, XToLevel.Lib:NumberFormat(totalXP), XToLevel.Lib:NumberFormat(questsXP), questsPct, XToLevel.Lib:NumberFormat(killsXP), killsPct, dungPart, craftPart, restedPart)
    return self:SanitizeChatString(msg)
end

function XToLevel.Visualizer:FormatEconomySummary(lvl, charKey)
    charKey = charKey or self:GetSelectedCharacterKey()
    local data = self:GetLevelDataForChar(charKey, lvl)
    if not data then return "" end

    local charName = self:GetCharacterDisplayName(charKey) or (UnitName and UnitName("player")) or "Player"
    local currGold = data.goldAtDing or 0
    local netGold = data.netGoldEarned or 0
    local goldStr = (XToLevel.Lib and XToLevel.Lib.FormatMoneyText and XToLevel.Lib:FormatMoneyText(currGold)) or tostring(currGold)
    local netSign = (netGold >= 0) and "+" or "-"
    local netGoldStr = netSign .. ((XToLevel.Lib and XToLevel.Lib.FormatMoneyText and XToLevel.Lib:FormatMoneyText(math.abs(netGold))) or tostring(math.abs(netGold)))

    local charLvl = (lvl == "Active" and UnitLevel and UnitLevel("player")) or tonumber(lvl) or 1
    local mountStatus = ""
    if charLvl >= 40 then
        mountStatus = L["Chat Mount Achieved"] or "Achieved"
    elseif currGold >= 1000000 then
        mountStatus = L["Chat Mount Complete"] or "100% (Ready)"
    else
        local pctFunded = math.floor((currGold / 1000000) * 100)
        local avgPerLvl = currGold / math.max(1, charLvl)
        if avgPerLvl > 0 then
            local lvlsLeft = (1000000 - currGold) / avgPerLvl
            local projLvl = math.min(60, math.floor(charLvl + lvlsLeft))
            mountStatus = string.format(L["Chat Mount Projected"] or "%d%% (Projected at L%d)", pctFunded, projLvl)
        else
            mountStatus = string.format(L["Chat Mount Funded"] or "%d%% Funded", pctFunded)
        end
    end

    local lvlStr = tostring(lvl or data.level or "")
    local msg = string.format(L["Chat Economy Summary"], charName, lvlStr, goldStr, netGoldStr, mountStatus)
    return self:SanitizeChatString(msg)
end

function XToLevel.Visualizer:EnsureLevelDecompressed(d)
    if not d or type(d) ~= "table" then return end
    if d.isCompressed and (not d.events or not d.snapshots) and d.dataCompressed then
        if self.decompressBanner then
            self.decompressBanner:Show()
        end
        if XToLevel.Lib and XToLevel.Lib.DecompressLevelPayload then
            local events, snapshots = XToLevel.Lib:DecompressLevelPayload(d.dataCompressed)
            if events then d.events = events end
            if snapshots then d.snapshots = snapshots end
        end
        if self.decompressBanner then
            self.decompressBanner:Hide()
        end
    end
end

function XToLevel.Visualizer:GetAvailableCharacters()
    local chars = {}
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char) or {}
    local currentKey = self:GetCurrentCharacterKey()
    local currentAdded = false

    for charKey, charEntry in pairs(svChar) do
        
        local hasHistory = charEntry.data and charEntry.data.levelHistory and next(charEntry.data.levelHistory) ~= nil
        local hasInfo = charEntry.info and charEntry.info.name and charEntry.info.name ~= "" and charEntry.info.name ~= "Unknown"
        local isCurrent = (charKey == currentKey)
        if not (charKey:find("^Unknown") and not hasHistory) and (isCurrent or hasInfo or hasHistory) then
            if isCurrent then currentAdded = true end

            local name, realm = charKey:match("^(.-)%s*%-%s*(.-)$")
            if not name or name == "" then name = charKey end
            if not realm or realm == "" then realm = GetRealmName() or "" end

            local info = charEntry.info or {}
            local charName = info.name or name
            local charRealm = info.realm or realm
            local charClass = info.class or "WARRIOR"
            local charLevel = info.level or 1

            local levelCount = 0
            local maxLevel = 0
            local levelSet = {}
            if charEntry and charEntry.data and charEntry.data.levelHistory then
                for lvl, _ in pairs(charEntry.data.levelHistory) do
                    if type(lvl) == "number" then
                        levelSet[lvl] = true
                    end
                end
            end
            if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
                for lvl, _ in pairs(XToLevel.db.char.data.levelHistory) do
                    if type(lvl) == "number" then
                        levelSet[lvl] = true
                    end
                end
            end
            for lvl in pairs(levelSet) do
                levelCount = levelCount + 1
                if lvl > maxLevel then
                    maxLevel = lvl
                end
            end

            if isCurrent then
                charLevel = (UnitLevel and UnitLevel("player")) or 1
                local cls = nil
                if UnitClass then
                    local _, token = UnitClass("player")
                    cls = token
                end
                if cls then charClass = cls end
                local fullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player"))
                if fullName then charName = fullName end
            elseif maxLevel > charLevel then
                charLevel = maxLevel
            end

            table.insert(chars, {
                key = charKey,
                name = charName,
                realm = charRealm,
                class = charClass,
                level = charLevel,
                levelCount = levelCount,
                isCurrent = isCurrent,
                lastUpdated = info.lastUpdated or 0,
            })
        end
    end

    if not currentAdded then
        local cls = nil
        if UnitClass then
            local _, token = UnitClass("player")
            cls = token
        end
        local fullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")) or UnitName("player") or "Unknown"
        table.insert(chars, {
            key = currentKey,
            name = fullName,
            realm = GetRealmName() or "",
            class = cls or "WARRIOR",
            level = UnitLevel("player") or 1,
            levelCount = 0,
            isCurrent = true,
            lastUpdated = time(),
        })
    end

    table.sort(chars, function(a, b)
        if a.isCurrent ~= b.isCurrent then
            return a.isCurrent
        end
        if a.levelCount ~= b.levelCount then
            return a.levelCount > b.levelCount
        end
        return a.name < b.name
    end)

    return chars
end

function XToLevel.Visualizer:BuildRecords(classFilter)
    local recordsByLevel = {}
    local chars = self:GetAvailableCharacters()
    
    table.sort(chars, function(a, b)
        return (a.key or "") < (b.key or "")
    end)

    local targetClass = (type(classFilter) == "string" and classFilter ~= "" and classFilter:upper() ~= "ALL") and classFilter:upper() or nil
    local currentKey = self:GetCurrentCharacterKey()
    local currLevel = (UnitLevel and UnitLevel("player")) or 1
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char) or {}

    for _, char in ipairs(chars) do
        local cKey = char.key
        local cClass = (char.class or "WARRIOR"):upper()
        if not targetClass or cClass == targetClass then
            local isCurrent = (cKey == currentKey) or char.isCurrent
            local cEntry = svChar[cKey]
            local levelSet = {}
            if cEntry and cEntry.data and cEntry.data.levelHistory then
                for lvlNum in pairs(cEntry.data.levelHistory) do
                    if type(lvlNum) == "number" then levelSet[lvlNum] = true end
                end
            end
            if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
                for lvlNum in pairs(XToLevel.db.char.data.levelHistory) do
                    if type(lvlNum) == "number" then levelSet[lvlNum] = true end
                end
            end

            for lvl in pairs(levelSet) do
                
                if not (isCurrent and lvl == currLevel) then
                    local d = self:GetLevelDataForChar(cKey, lvl)
                    if d and not d.isActive and not d.estimated then
                        local cumTime = d.cumulativeRuntime or d.cumulativeTime
                        if cumTime and cumTime > 0 then
                            local best = recordsByLevel[lvl]
                            if not best or cumTime < best.time or (cumTime == best.time and cKey < best.charKey) then
                                recordsByLevel[lvl] = {
                                    level = lvl,
                                    time = cumTime,
                                    charKey = cKey,
                                    charName = char.name or cKey,
                                    charClass = cClass,
                                    charRealm = char.realm or "",
                                }
                            end
                        end
                    end
                end
            end
        end
    end

    return recordsByLevel
end

function XToLevel.Visualizer:GetAvailableRecordClasses()
    local classSet = {}
    local chars = self:GetAvailableCharacters()
    for _, c in ipairs(chars) do
        local cls = c.class and c.class:upper()
        if cls and cls ~= "" then
            classSet[cls] = true
        end
    end
    local classes = { "ALL" }
    local sorted = {}
    for cls in pairs(classSet) do
        table.insert(sorted, cls)
    end
    table.sort(sorted)
    for _, cls in ipairs(sorted) do
        table.insert(classes, cls)
    end
    return classes
end

function XToLevel.Visualizer:CycleRecordClassFilter(direction)
    local classes = self:GetAvailableRecordClasses()
    local current = self.recordsClassFilter or "ALL"
    local idx = 1
    for i, c in ipairs(classes) do
        if c == current then
            idx = i
            break
        end
    end
    if direction == "PREV" then
        idx = idx - 1
        if idx < 1 then idx = #classes end
    else
        idx = idx + 1
        if idx > #classes then idx = 1 end
    end
    self.recordsClassFilter = classes[idx]
    self:RenderDetails()
end

function XToLevel.Visualizer:UpdateCharSelectButton()
    if not self.charSelectBtn then return end
    local selectedChars = self:GetSelectedCharacters()
    local numSelected = #selectedChars

    if numSelected > 1 then
        local parts = {}
        for i, cKey in ipairs(selectedChars) do
            local name = self:GetCharacterDisplayName(cKey)
            local col = COMPARE_COLORS[i]
            table.insert(parts, string.format("%s[%d] %s|r", col.hex, i, name))
        end
        local vsText = table.concat(parts, L["Dashboard Vs"])
        local btnText = string.format(L["Dashboard Comparing"], numSelected, vsText)
        self.charSelectBtn:SetText(btnText)
    else
        local currentKey = self:GetCurrentCharacterKey()
        local selectedKey = self:GetSelectedCharacterKey()
        local isCurrent = (selectedKey == currentKey)

        local name, cls, realm, lvl = self:GetCharacterDisplayName(selectedKey)
        local classHex = GetClassColorHex(cls)
        local levelStr = ""

        if isCurrent then
            levelStr = string.format(L["Dashboard Lvl Active"], UnitLevel("player") or 1)
        else
            local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
            local entry = svChar and svChar[selectedKey]
            local hist = entry and entry.data and entry.data.levelHistory
            if not lvl and hist then
                for l in pairs(hist) do
                    if not lvl or (type(l) == "number" and l > lvl) then lvl = l end
                end
            end
            if lvl then
                levelStr = string.format(L["Dashboard Lvl Only"], lvl)
            end
        end

        local realmDisplay = (realm and realm ~= "") and (L["Dashboard Realm Separator"] .. realm .. "|r") or ""
        local btnText = string.format(L["Dashboard Run Label"], classHex, name, levelStr, realmDisplay)
        self.charSelectBtn:SetText(btnText)
    end

    local fs = self.charSelectBtn:GetFontString()
    if fs then
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", self.charSelectBtn, "LEFT", 10, 0)
        fs:SetPoint("RIGHT", self.charSelectBtn, "RIGHT", -10, 0)
        fs:SetJustifyH("LEFT")
        fs:SetFontObject(self:GetFontObject("GameFontHighlightSmall"))
        fs:SetWordWrap(false)
    end
end

function XToLevel.Visualizer:ToggleCharDropdown()
    if not self.charDropdown then return end
    if self.charDropdown:IsShown() then
        self.charDropdown:Hide()
        return
    end
    self:RefreshCharDropdown()
    self.charDropdown:Show()
end

function XToLevel.Visualizer:RefreshCharDropdown()
    if not self.charDropdown then return end

    local vz = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.visualizer
    local hideEmpty = not vz or (vz.hideEmptyCharacters ~= false)

    local allChars = self:GetAvailableCharacters()
    local chars = {}
    local hiddenCount = 0
    for _, c in ipairs(allChars) do
        local isSelected = (self:GetCharacterSelectionIndex(c.key) ~= nil) or (c.key == self:GetSelectedCharacterKey())
        if not hideEmpty or c.isCurrent or isSelected or (c.levelCount and c.levelCount > 0) then
            table.insert(chars, c)
        else
            hiddenCount = hiddenCount + 1
        end
    end

    local rowHeight = 26
    local spacing = 2
    local footerHeight = 22
    local toggleHeight = 20
    local totalHeight = #chars * (rowHeight + spacing) + footerHeight + toggleHeight + 12
    local dropHeight = math.min(260, math.max(60, totalHeight))
    self.charDropdown:SetHeight(dropHeight)

    local scrollNeeded = totalHeight > dropHeight
    local itemWidth = scrollNeeded and (LAYOUT.leftW - 35) or (LAYOUT.leftW - 10)

    self.charDropButtons = self.charDropButtons or {}
    for _, btn in ipairs(self.charDropButtons) do btn:Hide() end

    local yOff = -4
    for i, c in ipairs(chars) do
        local btn = self.charDropButtons[i]
        if not btn then
            btn = CreateFrame("Button", nil, self.charDropdown.content)
            btn:SetHeight(rowHeight)
            if btn.RegisterForClicks then
                btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            end

            local bg = btn:CreateTexture(nil, "BACKGROUND")
            bg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
            bg:SetAllPoints()
            btn.bg = bg

            local hl = btn:CreateTexture(nil, "HIGHLIGHT")
            hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            hl:SetAllPoints()
            if hl.SetBlendMode then hl:SetBlendMode("ADD") end

            local checkFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            checkFs:SetPoint("LEFT", btn, "LEFT", 6, 0)
            checkFs:SetWidth(28)
            checkFs:SetJustifyH("LEFT")
            self:ApplyFont(checkFs, "GameFontHighlightSmall")
            btn.checkFs = checkFs

            local leftFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            leftFs:SetPoint("LEFT", checkFs, "RIGHT", 2, 0)
            leftFs:SetPoint("RIGHT", btn, "RIGHT", -120, 0)
            leftFs:SetJustifyH("LEFT")
            leftFs:SetWordWrap(false)
            self:ApplyFont(leftFs, "GameFontHighlightSmall")
            btn.leftFs = leftFs

            local rightFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rightFs:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
            rightFs:SetJustifyH("RIGHT")
            self:ApplyFont(rightFs, "GameFontHighlightSmall")
            btn.rightFs = rightFs

            self.charDropButtons[i] = btn
        end

        btn:SetWidth(itemWidth)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", self.charDropdown.content, "TOPLEFT", 4, yOff)
        self:ApplyFont(btn.checkFs, "GameFontHighlightSmall")
        self:ApplyFont(btn.leftFs, "GameFontHighlightSmall")
        self:ApplyFont(btn.rightFs, "GameFontHighlightSmall")

        local selIdx = self:GetCharacterSelectionIndex(c.key)
        if selIdx then
            local col = COMPARE_COLORS[selIdx]
            btn.checkFs:SetText(string.format("%s[%d]|r", col.hex, selIdx))
            btn.bg:SetVertexColor(col.bg[1], col.bg[2], col.bg[3], col.bg[4])
        else
            btn.checkFs:SetText("|cFF666666[ ]|r")
            btn.bg:SetVertexColor(0.08, 0.1, 0.14, 0.7)
        end

        local classHex = GetClassColorHex(c.class)
        btn.leftFs:SetText(string.format("%s%s|r" .. L["Dashboard Char Lvl"], classHex, c.name, c.level))

        local realmPart = (c.realm and c.realm ~= "") and (" |cFF888888" .. c.realm .. "|r") or ""
        if c.isCurrent then
            btn.rightFs:SetText(L["Dashboard Char Active"] .. string.format("%s", realmPart))
        else
            btn.rightFs:SetText(string.format(L["Dashboard Char Lvl Count"] .. "%s", c.levelCount, realmPart))
        end

        local charKey = c.key
        btn:SetScript("OnClick", function(btnFrame, button)
            if button == "RightButton" then
                self:ToggleCharacterSelection(charKey)
                self:RefreshCharDropdown()
            else
                self:SelectSingleCharacter(charKey)
                self.charDropdown:Hide()
            end
            self:UpdateCharSelectButton()
            self:Render()
        end)

        btn:Show()
        yOff = yOff - rowHeight - spacing
    end

    if not self.charDropFooter then
        local footer = self.charDropdown.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        self.charDropFooter = footer
    end
    self.charDropFooter:ClearAllPoints()
    self.charDropFooter:SetPoint("TOPLEFT", self.charDropdown.content, "TOPLEFT", 6, yOff - 4)
    self.charDropFooter:SetPoint("RIGHT", self.charDropdown.content, "RIGHT", -6, 0)
    self.charDropFooter:SetJustifyH("CENTER")
    self:ApplyFont(self.charDropFooter, "GameFontHighlightSmall")
    self.charDropFooter:SetText("|cFF888888" .. L["Dashboard Char Dropdown Hint"] .. "|r")
    self.charDropFooter:Show()
    yOff = yOff - footerHeight

    if not self.charDropToggleBtn then
        local toggleBtn = CreateFrame("Button", nil, self.charDropdown.content)
        toggleBtn:SetHeight(18)
        local fs = toggleBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetAllPoints()
        fs:SetJustifyH("CENTER")
        toggleBtn:SetFontString(fs)
        toggleBtn.fs = fs
        toggleBtn:SetScript("OnClick", function()
            local v = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.visualizer
            if v then
                v.hideEmptyCharacters = not (v.hideEmptyCharacters ~= false)
            end
            self:RefreshCharDropdown()
        end)
        self.charDropToggleBtn = toggleBtn
    end

    self.charDropToggleBtn:ClearAllPoints()
    self.charDropToggleBtn:SetPoint("TOPLEFT", self.charDropdown.content, "TOPLEFT", 6, yOff)
    self.charDropToggleBtn:SetPoint("RIGHT", self.charDropdown.content, "RIGHT", -6, 0)
    self.charDropToggleBtn:SetHeight(18)
    self:ApplyFont(self.charDropToggleBtn.fs, "GameFontHighlightSmall")

    if hideEmpty then
        if hiddenCount > 0 then
            self.charDropToggleBtn.fs:SetText("|cFF00CCFF[" .. string.format(L["Dashboard Dropdown Show All Count"], hiddenCount) .. "]|r")
        else
            self.charDropToggleBtn.fs:SetText("|cFF00CCFF[" .. L["Dashboard Dropdown Show All"] .. "]|r")
        end
    else
        self.charDropToggleBtn.fs:SetText("|cFF888888[" .. L["Dashboard Dropdown Hide Empty"] .. "]|r")
    end
    self.charDropToggleBtn:Show()
    yOff = yOff - toggleHeight

    self.charDropdown.content:SetHeight(math.abs(yOff))
end

function XToLevel.Visualizer:Initialize()
    if self.initialized then return end

    
    local frame = CreateFrame("Frame", "XToLevel_VisualizerFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate")

    local vz = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.visualizer
    local savedW = (vz and vz.dashWidth) or LAYOUT.DEFAULT_W
    local savedH = (vz and vz.dashHeight) or LAYOUT.DEFAULT_H
    savedW = math.max(LAYOUT.MIN_WIDTH, math.min(LAYOUT.MAX_WIDTH, savedW))
    savedH = math.max(LAYOUT.MIN_HEIGHT, math.min(LAYOUT.MAX_HEIGHT, savedH))
    frame:SetSize(savedW, savedH)

    if vz and vz.dashPoint and vz.dashX and vz.dashY then
        frame:ClearAllPoints()
        frame:SetPoint(vz.dashPoint, UIParent, vz.dashPoint, vz.dashX, vz.dashY)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER")
    end

    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    if frame.SetResizable then frame:SetResizable(true) end
    if frame.SetResizeBounds then
        frame:SetResizeBounds(LAYOUT.MIN_WIDTH, LAYOUT.MIN_HEIGHT, LAYOUT.MAX_WIDTH, LAYOUT.MAX_HEIGHT)
    else
        if frame.SetMinResize then frame:SetMinResize(LAYOUT.MIN_WIDTH, LAYOUT.MIN_HEIGHT) end
        if frame.SetMaxResize then frame:SetMaxResize(LAYOUT.MAX_WIDTH, LAYOUT.MAX_HEIGHT) end
    end
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        if self.StopMovingOrSizing then self:StopMovingOrSizing() end
        if XToLevel.db and XToLevel.db.profile then
            if not XToLevel.db.profile.visualizer then
                XToLevel.db.profile.visualizer = {}
            end
            local point, x, y
            if self.GetPoint then
                point, _, _, x, y = self:GetPoint()
            end
            XToLevel.db.profile.visualizer.dashPoint = point
            XToLevel.db.profile.visualizer.dashX = math.floor(x or 0)
            XToLevel.db.profile.visualizer.dashY = math.floor(y or 0)
        end
    end)

    
    local resizeGrip = CreateFrame("Button", "XToLevel_VisualizerResizeGrip", frame)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    if resizeGrip.SetNormalTexture then resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up") end
    if resizeGrip.SetHighlightTexture then resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight") end
    if resizeGrip.SetPushedTexture then resizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down") end
    if frame.GetFrameLevel and resizeGrip.SetFrameLevel then
        resizeGrip:SetFrameLevel(frame:GetFrameLevel() + 20)
    end
    resizeGrip:SetScript("OnMouseDown", function()
        if frame.GetPoint and frame.GetLeft and frame.GetTop then
            local point = frame:GetPoint()
            if point ~= "TOPLEFT" then
                local left = frame:GetLeft()
                local top = frame:GetTop()
                if left and top then
                    frame:ClearAllPoints()
                    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
                end
            end
        end
        if frame.StartSizing then
            frame:StartSizing("BOTTOMRIGHT")
        end
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        if frame.StopMovingOrSizing then frame:StopMovingOrSizing() end
        XToLevel.Visualizer:UpdateLayout()
        if frame:IsShown() then
            XToLevel.Visualizer:Render()
        end
        if XToLevel.db and XToLevel.db.profile then
            if not XToLevel.db.profile.visualizer then
                XToLevel.db.profile.visualizer = {}
            end
            XToLevel.db.profile.visualizer.dashWidth = math.floor(frame:GetWidth())
            XToLevel.db.profile.visualizer.dashHeight = math.floor(frame:GetHeight())
        end
    end)

    
    local resizePending = false
    frame:SetScript("OnSizeChanged", function(self, width, height)
        XToLevel.Visualizer:UpdateLayout()
        if not resizePending then
            resizePending = true
            if C_Timer and C_Timer.After then
                C_Timer.After(0.15, function()
                    resizePending = false
                    if frame:IsShown() then
                        XToLevel.Visualizer:Render()
                    end
                end)
            else
                resizePending = false
                if frame:IsShown() then
                    XToLevel.Visualizer:Render()
                end
            end
        end
        if XToLevel.db and XToLevel.db.profile then
            if not XToLevel.db.profile.visualizer then
                XToLevel.db.profile.visualizer = {}
            end
            XToLevel.db.profile.visualizer.dashWidth = math.floor(width)
            XToLevel.db.profile.visualizer.dashHeight = math.floor(height)
        end
    end)
    
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 5, right = 5, top = 5, bottom = 5 }
    })
    frame:SetBackdropColor(0, 0, 0, 1.0)

    
    local solidBg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    solidBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    solidBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
    solidBg:SetColorTexture(0, 0, 0, 1.0)

    
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -12)
    title:SetText(L["Dashboard Title"])

    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("LEFT", title, "RIGHT", 8, 0)
    subtitle:SetTextColor(0.6, 0.6, 0.6, 0.8)
    self:ApplyFont(subtitle, "GameFontHighlightSmall")
    subtitle:SetText(L["Dashboard Subtitle"])

    
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function()
        if self.charDropdown then self.charDropdown:Hide() end
        frame:Hide()
    end)

    
    local fontSizeBtn = CreateFrame("Button", "XToLevel_VisualizerFontSizeBtn", frame, "UIPanelButtonTemplate")
    fontSizeBtn:SetSize(96, 20)
    fontSizeBtn:SetPoint("RIGHT", close, "LEFT", -4, 0)
    fontSizeBtn:SetScript("OnClick", function()
        self:CycleFontSize()
    end)
    fontSizeBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Font Size Tooltip"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Dashboard Font Size Tooltip Desc"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    fontSizeBtn:SetScript("OnLeave", function()
        if GameTooltip.Hide then GameTooltip:Hide() end
    end)
    self.fontSizeBtn = fontSizeBtn
    self:UpdateFontSizeButton()

    
    local purgeCharBtn = CreateFrame("Button", "XToLevel_VisualizerPurgeCharBtn", frame, "UIPanelButtonTemplate")
    purgeCharBtn:SetSize(90, 20)
    purgeCharBtn:SetPoint("RIGHT", fontSizeBtn, "LEFT", -6, 0)
    purgeCharBtn:SetText("|cFFFF5555" .. L["Dashboard Purge Button"] .. "|r")
    purgeCharBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        local cKey = self:GetSelectedCharacterKey()
        local charName = self:GetCharacterDisplayName(cKey)
        GameTooltip:AddLine(L["Dashboard Purge Char Tooltip"], 1, 0.2, 0.2)
        GameTooltip:AddLine(string.format(L["Dashboard Purge Char Tooltip Desc"], charName), 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    purgeCharBtn:SetScript("OnLeave", function()
        if GameTooltip.Hide then GameTooltip:Hide() end
    end)
    purgeCharBtn:SetScript("OnClick", function()
        if self.charDropdown and self.charDropdown:IsShown() then
            self.charDropdown:Hide()
        end
        self:PromptPurgeCharacter()
    end)
    self.purgeCharBtn = purgeCharBtn

    
    local exportBtn = CreateFrame("Button", "XToLevel_VisualizerExportBtn", frame, "UIPanelButtonTemplate")
    exportBtn:SetSize(100, 20)
    exportBtn:SetPoint("RIGHT", purgeCharBtn, "LEFT", -6, 0)
    exportBtn:SetText(L["Export Button"] or "Export / Import")
    if exportBtn.RegisterForClicks then
        exportBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    exportBtn:SetScript("OnClick", function(btn, mouseBtn)
        if XToLevel.ImportExport then
            local cKey = self:GetSelectedCharacterKey()
            if mouseBtn == "RightButton" then
                XToLevel.ImportExport:OpenImportDialog()
            else
                XToLevel.ImportExport:OpenExportDialog("CHAR", cKey)
            end
        end
    end)
    exportBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Export Button"] or "Export / Import", 1, 0.82, 0)
        GameTooltip:AddLine(string.format("%s / %s", L["Export Title"] or "Export", L["Import Title"] or "Import"), 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Export Button Tooltip Left"] or "|cFF33FF33Left-Click:|r Export Character", 0.8, 0.8, 0.8)
        GameTooltip:AddLine(L["Export Button Tooltip Right"] or "|cFF33FF33Right-Click:|r Import", 0.8, 0.8, 0.8)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    exportBtn:SetScript("OnLeave", function()
        if GameTooltip.Hide then GameTooltip:Hide() end
    end)
    self.exportBtn = exportBtn

    
    local decompressBanner = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    decompressBanner:SetPoint("RIGHT", exportBtn, "LEFT", -12, 0)
    decompressBanner:SetTextColor(0.2, 0.8, 1.0, 1.0)
    self:ApplyFont(decompressBanner, "GameFontHighlightSmall")
    decompressBanner:SetText(L["Dashboard Decompressing"])
    decompressBanner:Hide()
    self.decompressBanner = decompressBanner

    
    
    
    
    
    
    
    
    local staleness = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    staleness:SetPoint("LEFT", subtitle, "RIGHT", 8, 0)
    staleness:SetTextColor(0.6, 0.6, 0.6, 0.9)
    self:ApplyFont(staleness, "GameFontHighlightSmall")
    staleness:SetText("")
    staleness:Hide()
    self.stalenessLabel = staleness

    frame:SetScript("OnMouseDown", function()
        if self.charDropdown and self.charDropdown:IsShown() then
            self.charDropdown:Hide()
        end
    end)
    frame:SetScript("OnHide", function()
        if self.charDropdown then
            self.charDropdown:Hide()
        end
    end)

    
    local charSelectBtn = CreateFrame("Button", "XToLevel_VisualizerCharSelectBtn", frame, "UIPanelButtonTemplate")
    charSelectBtn:SetSize(LAYOUT.leftW, 22)
    charSelectBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.PADDING, -LAYOUT.HEADER_H)
    local charSelectFs = charSelectBtn:GetFontString()
    if charSelectFs then
        charSelectFs:ClearAllPoints()
        charSelectFs:SetPoint("LEFT", charSelectBtn, "LEFT", 10, 0)
        charSelectFs:SetPoint("RIGHT", charSelectBtn, "RIGHT", -10, 0)
        charSelectFs:SetJustifyH("LEFT")
        charSelectFs:SetFontObject(self:GetFontObject("GameFontHighlightSmall"))
        charSelectFs:SetWordWrap(false)
    end
    charSelectBtn:SetScript("OnClick", function()
        self:ToggleCharDropdown()
    end)
    self.charSelectBtn = charSelectBtn

    
    
    
    local filterBtnW = math.floor((LAYOUT.leftW - 8) / 2)
    local fStyles = {L["Dashboard Style All"], L["Dashboard Style Solo"], L["Dashboard Style Group"]}
    local fSources = {L["Dashboard Source All"], L["Dashboard Source Quests"], L["Dashboard Source Dungeons"], L["Dashboard Source Grinding"]}

    local btnStyle = CreateFrame("Button", "XToLevel_VisualizerFilterStyleBtn", frame, "UIPanelButtonTemplate")
    btnStyle:SetSize(filterBtnW, 20)
    btnStyle:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.PADDING, -59)
    if btnStyle.RegisterForClicks then btnStyle:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    local styleFs = btnStyle:GetFontString()
    if styleFs then
        styleFs:SetWordWrap(false)
    end
    btnStyle:SetScript("OnClick", function(btn, mouseBtn)
        if mouseBtn == "RightButton" then
            XToLevel.Visualizer.filterPlaystyle = XToLevel.Visualizer.filterPlaystyle - 1
            if XToLevel.Visualizer.filterPlaystyle < 1 then
                XToLevel.Visualizer.filterPlaystyle = #fStyles
            end
        else
            XToLevel.Visualizer.filterPlaystyle = XToLevel.Visualizer.filterPlaystyle + 1
            if XToLevel.Visualizer.filterPlaystyle > #fStyles then
                XToLevel.Visualizer.filterPlaystyle = 1
            end
        end
        XToLevel.Visualizer:UpdateFilterButtons()
        XToLevel.Visualizer:Render()
        if GameTooltip.IsOwned and GameTooltip:IsOwned(btn) and btn:GetScript("OnEnter") then
            btn:GetScript("OnEnter")(btn)
        end
    end)
    btnStyle:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Filter Style Tooltip"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Dashboard Filter Style Tooltip Desc"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btnStyle:SetScript("OnLeave", function()
        if GameTooltip.Hide then GameTooltip:Hide() end
    end)
    self.btnStyle = btnStyle

    local btnSource = CreateFrame("Button", "XToLevel_VisualizerFilterSourceBtn", frame, "UIPanelButtonTemplate")
    btnSource:SetSize(filterBtnW, 20)
    btnSource:SetPoint("LEFT", btnStyle, "RIGHT", 8, 0)
    if btnSource.RegisterForClicks then btnSource:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    local srcFs = btnSource:GetFontString()
    if srcFs then
        srcFs:SetWordWrap(false)
    end
    btnSource:SetScript("OnClick", function(btn, mouseBtn)
        if mouseBtn == "RightButton" then
            XToLevel.Visualizer.filterSource = XToLevel.Visualizer.filterSource - 1
            if XToLevel.Visualizer.filterSource < 1 then
                XToLevel.Visualizer.filterSource = #fSources
            end
        else
            XToLevel.Visualizer.filterSource = XToLevel.Visualizer.filterSource + 1
            if XToLevel.Visualizer.filterSource > #fSources then
                XToLevel.Visualizer.filterSource = 1
            end
        end
        XToLevel.Visualizer:UpdateFilterButtons()
        XToLevel.Visualizer:Render()
        if GameTooltip.IsOwned and GameTooltip:IsOwned(btn) and btn:GetScript("OnEnter") then
            btn:GetScript("OnEnter")(btn)
        end
    end)
    btnSource:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Filter Source Tooltip"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Dashboard Filter Source Tooltip Desc"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btnSource:SetScript("OnLeave", function()
        if GameTooltip.Hide then GameTooltip:Hide() end
    end)
    self.btnSource = btnSource

    self:UpdateFilterButtons()

    
    local sidebarScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerSidebarScroll", frame, "UIPanelScrollFrameTemplate")
    sidebarScroll:SetFrameStrata("HIGH")
    sidebarScroll:SetSize(LAYOUT.leftW, LAYOUT.sidebarH)
    sidebarScroll:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.PADDING, -LAYOUT.LEFT_TOP)
    SkinScrollBar(sidebarScroll)

    local sidebarContent = CreateFrame("Frame", nil, sidebarScroll)
    sidebarContent:SetFrameStrata("HIGH")
    sidebarContent:SetSize(LAYOUT.leftW - 10, 1)
    sidebarScroll:SetScrollChild(sidebarContent)

    
    local charDropdown = CreateFrame("Frame", "XToLevel_VisualizerCharDropdown", frame, BackdropTemplateMixin and "BackdropTemplate")
    charDropdown:SetPoint("TOPLEFT", charSelectBtn, "BOTTOMLEFT", 0, -2)
    charDropdown:SetSize(LAYOUT.leftW, 150)
    charDropdown:SetFrameStrata("DIALOG")
    charDropdown:EnableMouse(true)
    charDropdown:SetClampedToScreen(true)
    charDropdown:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    charDropdown:SetBackdropColor(0, 0, 0, 1.0)

    local dropBg = charDropdown:CreateTexture(nil, "BACKGROUND", nil, -8)
    dropBg:SetPoint("TOPLEFT", charDropdown, "TOPLEFT", 3, -3)
    dropBg:SetPoint("BOTTOMRIGHT", charDropdown, "BOTTOMRIGHT", -3, 3)
    dropBg:SetColorTexture(0, 0, 0, 1.0)

    charDropdown:Hide()

    local dropScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerCharDropScroll", charDropdown, "UIPanelScrollFrameTemplate")
    dropScroll:SetPoint("TOPLEFT", charDropdown, "TOPLEFT", 4, -4)
    dropScroll:SetPoint("BOTTOMRIGHT", charDropdown, "BOTTOMRIGHT", -4, 4)
    SkinScrollBar(dropScroll)

    local dropContent = CreateFrame("Frame", nil, dropScroll)
    dropContent:SetSize(LAYOUT.leftW - 30, 1)
    dropScroll:SetScrollChild(dropContent)
    charDropdown.scroll = dropScroll
    charDropdown.content = dropContent

    self.charDropdown = charDropdown

    
    local splitter = frame:CreateTexture(nil, "ARTWORK")
    splitter:SetSize(1, LAYOUT.frameH - LAYOUT.HEADER_H - LAYOUT.PADDING)
    splitter:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.SPLITTER_X, -LAYOUT.HEADER_H)
    splitter:SetColorTexture(1, 0.82, 0, 0.25)
    self.splitterTex = splitter

    
    local rightContent = CreateFrame("Frame", nil, frame)
    rightContent:SetFrameStrata("HIGH")
    rightContent:SetSize(LAYOUT.rightW, LAYOUT.frameH - LAYOUT.HEADER_H - LAYOUT.PADDING)
    rightContent:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.rightX, -LAYOUT.HEADER_H)

    
    local tabDefs = {
        { id = 1, text = L["Dashboard Tab Overview"], width = 78 },
        { id = 2, text = L["Dashboard Tab Curve"], width = 90 },
        { id = 3, text = L["Dashboard Tab Zones"], width = 110 },
        { id = 4, text = L["Dashboard Tab Danger"], width = 114 },
        { id = 5, text = L["Dashboard Tab Timeline"], width = 74 },
        { id = 6, text = L["Dashboard Tab Records"], width = 74 },
    }

        

    self.tabButtons = {}
    local prevTab = nil
    for _, def in ipairs(tabDefs) do
        local tabBtn = CreateFrame("Button", nil, rightContent, "UIPanelButtonTemplate")
        tabBtn:SetSize(def.width, 22)
        if not prevTab then
            tabBtn:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 6, 0)
        else
            tabBtn:SetPoint("LEFT", prevTab, "RIGHT", 4, 0)
        end
        tabBtn.tabID = def.id
        tabBtn.rawText = def.text
        tabBtn:SetText(def.text)

        
        local highlight = tabBtn:CreateTexture(nil, "OVERLAY")
        highlight:SetSize(def.width - 8, 2)
        highlight:SetPoint("BOTTOM", tabBtn, "BOTTOM", 0, 2)
        highlight:SetTexture("Interface\\Buttons\\WHITE8X8")
        highlight:SetVertexColor(1, 0.82, 0, 1)
        highlight:Hide()
        tabBtn.activeHighlight = highlight

        tabBtn:SetScript("OnClick", function()
            self.activeTab = def.id
            self:UpdateTabStyles()
            self:RenderDetails()
        end)

        table.insert(self.tabButtons, tabBtn)
        prevTab = tabBtn
    end
    self:UpdateTabStyles()

    
    local overviewPanel = CreateFrame("Frame", nil, rightContent)
    overviewPanel:SetFrameStrata("HIGH")
    overviewPanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    overviewPanel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)
    
    local overviewScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerOverviewScroll", overviewPanel, "UIPanelScrollFrameTemplate")
    overviewScroll:SetFrameStrata("HIGH")
    overviewScroll:SetSize(LAYOUT.scrollW, LAYOUT.scrollH)
    overviewScroll:SetPoint("TOPLEFT", overviewPanel, "TOPLEFT", 0, 0)
    SkinScrollBar(overviewScroll)

    local overviewContent = CreateFrame("Frame", nil, overviewScroll)
    overviewContent:SetSize(LAYOUT.contentW, 1)
    overviewScroll:SetScrollChild(overviewContent)

    self.overviewPanel = overviewPanel
    self.overviewScroll = overviewScroll
    self.overviewContent = overviewContent

    
    local curvePanel = CreateFrame("Frame", nil, rightContent)
    curvePanel:SetFrameStrata("HIGH")
    curvePanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    curvePanel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)
    self.curvePanel = curvePanel

    local LibGraph = LibStub and LibStub("LibGraph-2.0", true)
    if LibGraph then
        local graph = LibGraph:CreateGraphLine("XToLevel_VisualizerGraph", curvePanel, "TOPLEFT", "TOPLEFT", 5, -10, LAYOUT.graphW, LAYOUT.graphH)
        if graph.SetBackdrop then
            graph:SetBackdrop({
                bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 16, edgeSize = 8,
                insets = { left = 2, right = 2, top = 2, bottom = 2 }
            })
            graph:SetBackdropColor(0.04, 0.05, 0.07, 0.8)
            graph:SetBackdropBorderColor(0.3, 0.3, 0.3, 0.5)
        end
        graph:SetYLabels(true, false)
        graph:SetGridColor({0.3, 0.3, 0.3, 0.35})
        graph:SetAxisColor({1.0, 0.82, 0.0, 0.6})
        graph.LabelHook = function(fs)
            local val = tonumber(fs:GetText())
            if val then
                fs:SetText(XToLevel.Lib:ShrinkNumber(val))
            end
            fs:SetFontObject(self:GetFontObject("GameFontHighlightSmall"))
            fs:SetTextColor(0.8, 0.8, 0.8, 0.85)
        end
        self.graph = graph
        self.lineFrame = graph
    end

    
    local zonesPanel = CreateFrame("Frame", nil, rightContent)
    zonesPanel:SetFrameStrata("HIGH")
    zonesPanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    zonesPanel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)

    local zonesScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerZonesScroll", zonesPanel, "UIPanelScrollFrameTemplate")
    zonesScroll:SetFrameStrata("HIGH")
    zonesScroll:SetSize(LAYOUT.scrollW, LAYOUT.scrollH)
    zonesScroll:SetPoint("TOPLEFT", zonesPanel, "TOPLEFT", 0, 0)
    SkinScrollBar(zonesScroll)

    local zonesContent = CreateFrame("Frame", nil, zonesScroll)
    zonesContent:SetSize(LAYOUT.contentW, 1)
    zonesScroll:SetScrollChild(zonesContent)

    self.zonesPanel = zonesPanel
    self.zonesScroll = zonesScroll
    self.zonesContent = zonesContent

    
    local dangerPanel = CreateFrame("Frame", nil, rightContent)
    dangerPanel:SetFrameStrata("HIGH")
    dangerPanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    dangerPanel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)

    local dangerScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerDangerScroll", dangerPanel, "UIPanelScrollFrameTemplate")
    dangerScroll:SetFrameStrata("HIGH")
    dangerScroll:SetSize(LAYOUT.scrollW, LAYOUT.scrollH)
    dangerScroll:SetPoint("TOPLEFT", dangerPanel, "TOPLEFT", 0, 0)
    SkinScrollBar(dangerScroll)

    local dangerContent = CreateFrame("Frame", nil, dangerScroll)
    dangerContent:SetSize(LAYOUT.contentW, 1)
    dangerScroll:SetScrollChild(dangerContent)

    self.dangerPanel = dangerPanel
    self.dangerScroll = dangerScroll
    self.dangerContent = dangerContent

    
    local timelinePanel = CreateFrame("Frame", nil, rightContent)
    timelinePanel:SetFrameStrata("HIGH")
    timelinePanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    timelinePanel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)
    
    local timelineScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerTimelineScroll", timelinePanel, "UIPanelScrollFrameTemplate")
    timelineScroll:SetFrameStrata("HIGH")
    timelineScroll:SetSize(LAYOUT.scrollW, LAYOUT.scrollH)
    timelineScroll:SetPoint("TOPLEFT", timelinePanel, "TOPLEFT", 0, 0)
    SkinScrollBar(timelineScroll)

    local timelineContent = CreateFrame("Frame", nil, timelineScroll)
    timelineContent:SetSize(LAYOUT.contentW, 1)
    timelineScroll:SetScrollChild(timelineContent)

    self.timelineScroll = timelineScroll
    self.timelineContent = timelineContent
    self.timelinePanel = timelinePanel

    
    local recordsPanel = CreateFrame("Frame", nil, rightContent)
    recordsPanel:SetFrameStrata("HIGH")
    recordsPanel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
    recordsPanel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)

    local recordsScroll = CreateFrame("ScrollFrame", "XToLevel_VisualizerRecordsScroll", recordsPanel, "UIPanelScrollFrameTemplate")
    recordsScroll:SetFrameStrata("HIGH")
    recordsScroll:SetSize(LAYOUT.scrollW, LAYOUT.scrollH)
    recordsScroll:SetPoint("TOPLEFT", recordsPanel, "TOPLEFT", 0, 0)
    SkinScrollBar(recordsScroll)

    local recordsContent = CreateFrame("Frame", nil, recordsScroll)
    recordsContent:SetSize(LAYOUT.contentW, 1)
    recordsScroll:SetScrollChild(recordsContent)

    local recordsFilterBtn = CreateFrame("Button", "XToLevel_VisualizerRecordsFilterBtn", recordsContent, "UIPanelButtonTemplate")
    recordsFilterBtn:SetSize(130, 20)
    recordsFilterBtn:SetScript("OnClick", function(btn, button)
        if button == "RightButton" then
            self:CycleRecordClassFilter("PREV")
        else
            self:CycleRecordClassFilter("NEXT")
        end
        if GameTooltip.IsOwned and GameTooltip:IsOwned(btn) and btn:GetScript("OnEnter") then
            btn:GetScript("OnEnter")(btn)
        end
    end)
    recordsFilterBtn:SetScript("OnEnter", function(btn)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Tab Records"], 1, 0.82, 0)
        GameTooltip:AddLine("Left-click: next class\nRight-click: previous class", 1, 1, 1)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    recordsFilterBtn:SetScript("OnLeave", function()
        if GameTooltip.Hide then GameTooltip:Hide() end
    end)

    self.recordsScroll = recordsScroll
    self.recordsContent = recordsContent
    self.recordsPanel = recordsPanel
    self.recordsFilterBtn = recordsFilterBtn

    self.frame = frame
    self.sidebarScroll = sidebarScroll
    self.sidebarContent = sidebarContent
    self.rightContent = rightContent

    self:UpdateLayout()
    self.initialized = true

    frame:Hide()
end

local LIVE_REFRESH_INTERVAL = 2.0

function XToLevel.Visualizer:MarkDetailsDirty()
    self.detailsDirty = true
end

function XToLevel.Visualizer:StartLiveRefresh()
    if self.liveTicker then return end
    self.detailsDirty = true

    local function tick()
        if not (self.frame and self.frame.IsShown and self.frame:IsShown()) then
            self:StopLiveRefresh()
            return
        end
        if self.detailsDirty then
            self.detailsDirty = false
            self:RenderDetails()
        end
        self:UpdateStalenessLabel()
    end

    if C_Timer and C_Timer.NewTicker then
        self.liveTicker = C_Timer.NewTicker(LIVE_REFRESH_INTERVAL, tick)
    end
end

function XToLevel.Visualizer:StopLiveRefresh()
    if self.liveTicker and self.liveTicker.Cancel then
        self.liveTicker:Cancel()
    end
    self.liveTicker = nil
end

function XToLevel.Visualizer:UpdateStalenessLabel()
    if not self.stalenessLabel then return end
    if not (self.frame and self.frame.IsShown and self.frame:IsShown()) then
        self.stalenessLabel:Hide()
        return
    end

    local now = (GetTime and GetTime()) or 0
    local age = math.floor(now - (self.lastRenderTime or 0))

    if age <= math.floor(LIVE_REFRESH_INTERVAL) then
        self.stalenessLabel:SetText("|cFF33FF33" .. L["Dashboard Staleness Fresh"] .. "|r")
    else
        self.stalenessLabel:SetText("|cFFAAAAAA" .. string.format(L["Dashboard Staleness"], age) .. "|r")
    end
    self.stalenessLabel:Show()
end

function XToLevel.Visualizer:Toggle()
    self:Initialize()
    if self.frame:IsShown() then
        if self.charDropdown then self.charDropdown:Hide() end
        self.frame:Hide()
        self:StopLiveRefresh()
    else
        if XToLevel.UpdateCharacterManifest then
            XToLevel:UpdateCharacterManifest()
        end
        self:Render()
        self.frame:Show()
        self:StartLiveRefresh()
        self:UpdateStalenessLabel()
    end
end

function XToLevel.Visualizer:GetDistance(p, a, b, spanX, maxY)
    spanX = (spanX and spanX > 0) and spanX or 1
    maxY = (maxY and maxY > 0) and maxY or 1
    
    local x, y = (p.t or 0) / spanX, (p.xph or 0) / maxY
    local x1, y1 = (a.t or 0) / spanX, (a.xph or 0) / maxY
    local x2, y2 = (b.t or 0) / spanX, (b.xph or 0) / maxY
    
    local dx = x2 - x1
    local dy = y2 - y1
    local denom = (dx * dx) + (dy * dy)
    if denom == 0 then return math.sqrt((x - x1)^2 + (y - y1)^2) end
    
    local t = ((x - x1) * dx + (y - y1) * dy) / denom
    t = math.max(0, math.min(1, t))
    local nearestX = x1 + t * dx
    local nearestY = y1 + t * dy
    return math.sqrt((x - nearestX)^2 + (y - nearestY)^2)
end

function XToLevel.Visualizer:RDP(points, startIdx, endIdx, epsilon, result, spanX, maxY)
    local maxDist = 0
    local index = 0
    local startPoint = points[startIdx]
    local endPoint = points[endIdx]
    
    for i = startIdx + 1, endIdx - 1 do
        local dist = self:GetDistance(points[i], startPoint, endPoint, spanX, maxY)
        if dist > maxDist then
            maxDist = dist
            index = i
        end
    end
    
    if maxDist > epsilon then
        self:RDP(points, startIdx, index, epsilon, result, spanX, maxY)
        table.insert(result, points[index])
        self:RDP(points, index, endIdx, epsilon, result, spanX, maxY)
    end
end

function XToLevel.Visualizer:CompressSnapshots(points, epsilon, spanX, maxY)
    if not points or #points < 3 then return points or {} end
    local result = {}
    table.insert(result, points[1])
    self:RDP(points, 1, #points, epsilon, result, spanX, maxY)
    table.insert(result, points[#points])
    return result
end

function XToLevel.Visualizer:AcquireDot(parent)
    local dot = table.remove(self.dotPool) or CreateFrame("Button", nil, parent)
    dot:SetParent(parent)
    dot:SetSize(8, 8)
    if parent.GetFrameLevel then
        dot:SetFrameLevel(parent:GetFrameLevel() + 5)
    end
    if not dot.tex then
        local tex = dot:CreateTexture(nil, "OVERLAY")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        tex:SetAllPoints()
        dot.tex = tex
    end
    dot:Show()
    table.insert(self.usedDots, dot)
    return dot
end

function XToLevel.Visualizer:AcquirePoiDot(parent)
    if not self.poiPool then self.poiPool = {} end
    if not self.usedPoiDots then self.usedPoiDots = {} end
    local dot = table.remove(self.poiPool) or CreateFrame("Button", nil, parent)
    if parent then
        dot:SetParent(parent)
        if parent.GetFrameLevel then
            dot:SetFrameLevel(parent:GetFrameLevel() + 10)
        end
    end
    dot:SetSize(10, 10)
    if not dot.bg then
        local bg = dot:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetPoint("TOPLEFT", -1, 1)
        bg:SetPoint("BOTTOMRIGHT", 1, -1)
        bg:SetVertexColor(0, 0, 0, 0.9)
        dot.bg = bg
    end
    if not dot.tex then
        local tex = dot:CreateTexture(nil, "ARTWORK")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        tex:SetAllPoints()
        dot.tex = tex
    end
    dot.tex:SetVertexColor(1.0, 0.82, 0.0, 1.0)
    dot:Show()
    table.insert(self.usedPoiDots, dot)
    return dot
end

function XToLevel.Visualizer:WipePoiDots()
    if not self.usedPoiDots then self.usedPoiDots = {} end
    if not self.poiPool then self.poiPool = {} end
    for _, dot in ipairs(self.usedPoiDots) do
        dot:Hide()
        dot:ClearAllPoints()
        dot:SetScript("OnEnter", nil)
        dot:SetScript("OnLeave", nil)
        table.insert(self.poiPool, dot)
    end
    table.wipe(self.usedPoiDots)
end

function XToLevel.Visualizer:ClusterQuestEvents(events)
    local clusters = {}
    if not events or #events == 0 then return clusters end
    for _, ev in ipairs(events) do
        if ev.type == "Quest" and (ev.xp or 0) > 0 and type(ev.t) == "number" then
            local found = false
            for _, c in ipairs(clusters) do
                if math.abs(c.t - ev.t) <= 2 then
                    table.insert(c.quests, { name = ev.name, xp = ev.xp })
                    c.totalXp = c.totalXp + (ev.xp or 0)
                    found = true
                    break
                end
            end
            if not found then
                table.insert(clusters, {
                    t = ev.t,
                    quests = { { name = ev.name, xp = ev.xp } },
                    totalXp = ev.xp or 0,
                })
            end
        end
    end
    return clusters
end

function XToLevel.Visualizer:GetCurveYAtTime(series, targetT)
    if not series or #series == 0 then return 0 end
    if targetT <= (series[1].t or 0) then return series[1].xph or 0 end
    if targetT >= (series[#series].t or 0) then return series[#series].xph or 0 end
    for idx = 1, #series - 1 do
        local p1 = series[idx]
        local p2 = series[idx + 1]
        local t1 = p1.t or 0
        local t2 = p2.t or 0
        if targetT >= t1 and targetT <= t2 then
            local span = t2 - t1
            if span <= 0 then return p1.xph or 0 end
            local ratio = (targetT - t1) / span
            return (p1.xph or 0) + ratio * ((p2.xph or 0) - (p1.xph or 0))
        end
    end
    return series[#series].xph or 0
end

function XToLevel.Visualizer:ShowQuestPoiTooltip(anchorFrame, cluster, run, curvePace)
    if not anchorFrame or not cluster then return end
    GameTooltip:SetOwner(anchorFrame, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    
    local titleText
    if #cluster.quests == 1 then
        titleText = L["Dashboard Quest Turn-In Title"]
    else
        titleText = string.format(L["Dashboard Quests Turn-In Title Multi"], #cluster.quests)
    end
    GameTooltip:AddLine(titleText, 1.0, 0.82, 0.0)
    
    GameTooltip:AddDoubleLine(L["Dashboard Elapsed Level Time"], XToLevel.Lib:TimeFormat(cluster.t or 0), 0.7, 0.7, 0.7, 1, 1, 1)
    if curvePace and curvePace > 0 then
        GameTooltip:AddDoubleLine(L["Dashboard Pace At Turn-In"], string.format("%s XP/h", XToLevel.Lib:NumberFormat(math.floor(curvePace))), 0.7, 0.7, 0.7, 1, 1, 1)
    end
    
    GameTooltip:AddLine(" ")
    for _, q in ipairs(cluster.quests) do
        local qName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(q.name)) or q.name or "Unknown"
        local xpStr = string.format("+%s XP", XToLevel.Lib:NumberFormat(q.xp or 0))
        GameTooltip:AddDoubleLine("  " .. qName, xpStr, 1, 1, 1, 0.3, 1.0, 0.3)
    end
    
    if #cluster.quests > 1 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(L["Total XP"], string.format("+%s XP", XToLevel.Lib:NumberFormat(cluster.totalXp or 0)), 1.0, 0.82, 0.0, 0.3, 1.0, 0.3)
    end
    
    if run and run.name then
        GameTooltip:AddLine(string.format("%s[%d] %s|r", run.color.hex, run.index, run.name))
    end
    
    GameTooltip:Show()
end

function XToLevel.Visualizer:WipeDots()
    for _, dot in ipairs(self.usedDots) do
        dot:Hide()
        dot:ClearAllPoints()
        dot:SetScript("OnEnter", nil)
        dot:SetScript("OnLeave", nil)
        table.insert(self.dotPool, dot)
    end
    table.wipe(self.usedDots)
    self:WipePoiDots()
end

function XToLevel.Visualizer:AcquireTimelineRow(parent)
    local r = table.remove(self.timelineRowPool) or CreateFrame("Frame", nil, parent)
    r:SetSize(LAYOUT.contentW, 18)
    if not r.text then
        local text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", r, "LEFT", 5, 0)
        text:SetPoint("RIGHT", r, "RIGHT", -5, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        r.text = text
    end
    self:ApplyFont(r.text, "GameFontHighlightSmall")
    r:Show()
    table.insert(self.usedTimelineRows, r)
    return r
end

function XToLevel.Visualizer:WipeTimelineRows()
    for _, r in ipairs(self.usedTimelineRows) do
        r:Hide()
        r.itemLink = nil
        r:EnableMouse(false)
        r:SetScript("OnEnter", nil)
        r:SetScript("OnLeave", nil)
        r:SetScript("OnMouseUp", nil)
        r:SetScript("OnMouseWheel", nil)
        table.insert(self.timelineRowPool, r)
    end
    table.wipe(self.usedTimelineRows)
end

function XToLevel.Visualizer:OnGetItemInfoReceived(itemID, success)
    if not self.hasPendingTimelineItems then return end
    if not (self.frame and self.frame:IsShown() and self.activeTab == 5) then return end
    if self.itemRedrawPending then return end

    self.itemRedrawPending = true
    local timerFn = (C_Timer and C_Timer.After) or function(delay, cb) cb() end
    timerFn(0.25, function()
        self.itemRedrawPending = false
        if self.frame and self.frame:IsShown() and self.activeTab == 5 then
            self:RenderDetails()
        end
    end)
end

function XToLevel.Visualizer:ShowVertexTooltip(dot, data, charKey, charIndex)
    GameTooltip:SetOwner(dot, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()

    charIndex = charIndex or 1
    local col = COMPARE_COLORS[charIndex] or COMPARE_COLORS[1]
    local charName = charKey and self:GetCharacterDisplayName(charKey) or L["Dashboard Character"]

    GameTooltip:AddLine(string.format(L["Dashboard Milestone Title"], col.hex, charIndex, charName), 1, 1, 1)
    GameTooltip:AddDoubleLine(L["Dashboard Milestone Pacing"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(math.floor(data.xph or 0))), 1, 1, 1, col.color[1], col.color[2], col.color[3])
    GameTooltip:AddDoubleLine(L["Dashboard Milestone Playtime"], XToLevel.Lib:TimeFormat(data.t or 0), 1, 1, 1, 1, 1, 1)

    local events = {}
    local cData = charKey and self:GetLevelDataForChar(charKey, self.selectedLevel)
    if cData then
        self:EnsureLevelDecompressed(cData)
        events = cData.events or {}
    end

    local closestEvent = nil
    local minDiff = 75 
    for _, ev in ipairs(events) do
        if data.realTime and ev.timestamp then
            local diff = math.abs(ev.timestamp - data.realTime)
            if diff < minDiff then
                minDiff = diff
                closestEvent = ev
            end
        end
    end

    if closestEvent then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Dashboard Proximity Log"], 1, 0.82, 0)
        local icon = ""
        if closestEvent.type == "Kill" or closestEvent.type == "Dungeon Kill" then
            icon = "|TInterface\\Icons\\INV_Misc_Bone_Skull_02:16|t "
        elseif closestEvent.type == "Quest" then
            icon = "|TInterface\\Icons\\INV_Misc_Book_08:16|t "
        elseif closestEvent.type == "Tradeskill" then
            icon = "|TInterface\\Icons\\INV_Misc_Hammer_01:16|t "
        elseif closestEvent.type == "Discovery" then
            icon = "|TInterface\\Icons\\Achievement_Zone_ArathiHighlands_01:16|t "
        elseif closestEvent.type == "Battleground" then
            icon = "|TInterface\\Icons\\INV_BannerPVP_02:16|t "
        end
        local evName = closestEvent.name or (XToLevel.Lib and XToLevel.Lib.ResolveString and XToLevel.Lib:ResolveString(closestEvent.nameId)) or "Unknown"
        local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(evName)) or evName
        if (closestEvent.type == "Equip" or closestEvent.type == "Weapon Upgrade" or cleanName:match("^item:") or cleanName:match("^Item%s+%d+")) and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
            local resolvedLink = XToLevel.Lib:ResolveItemLink(cleanName)
            if resolvedLink then cleanName = resolvedLink end
        end
        GameTooltip:AddDoubleLine(icon .. closestEvent.type .. ":", cleanName, 1, 1, 1, 1, 1, 1)
        if closestEvent.xp and closestEvent.xp > 0 then
            GameTooltip:AddDoubleLine(L["Dashboard Milestone XP"], string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(closestEvent.xp)), 1, 1, 1, 0.2, 0.9, 0.2)
        end
    else
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Dashboard Proximity Context"], 0.7, 0.7, 0.7)
    end
    if GameTooltip.Show then GameTooltip:Show() end
end

function XToLevel.Visualizer:PassesFilter(data)
    if not data then return false end
    
    local totalT = data.activeTime or data.totalTime or 1
    if totalT < 1 then totalT = 1 end

    if self.filterPlaystyle == 2 then 
        if (data.soloTime or 0) / totalT < 0.8 then return false end
    elseif self.filterPlaystyle == 3 then 
        if (data.partyTime or 0) / totalT < 0.5 then return false end
    end

    
    local totalXP = data.totalXP or 1
    if totalXP < 1 then totalXP = 1 end

    if self.filterSource == 2 then 
        if (data.questsXP or 0) / totalXP < 0.4 then return false end
    elseif self.filterSource == 3 then 
        if (data.dungeonsXP or 0) / totalXP < 0.4 then return false end
    elseif self.filterSource == 4 then 
        if (data.killsXP or 0) / totalXP < 0.4 then return false end
    end

    return true
end

function XToLevel.Visualizer:AcquireSidebarButton()
    local btn = table.remove(self.sidebarButtonPool) or CreateFrame("Button", nil, self.sidebarContent)

    if not btn.bg then
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
        btn.bg:SetAllPoints()

        btn.txt = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.txt:SetPoint("LEFT", btn, "LEFT", 8, 8)

        btn.timeText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        btn.timeText:SetPoint("RIGHT", btn, "RIGHT", -8, 8)

        btn.miniBg = btn:CreateTexture(nil, "BORDER")
        btn.miniBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        btn.miniBg:SetVertexColor(0.1, 0.1, 0.1, 0.8)
        btn.miniBg:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 8, 6)

        btn.miniSolo = btn:CreateTexture(nil, "ARTWORK")
        btn.miniSolo:SetTexture("Interface\\Buttons\\WHITE8X8")
        btn.miniSolo:SetVertexColor(0.2, 0.8, 0.2, 1)
        btn.miniSolo:SetPoint("LEFT", btn.miniBg, "LEFT", 0, 0)

        btn.miniParty = btn:CreateTexture(nil, "ARTWORK")
        btn.miniParty:SetTexture("Interface\\Buttons\\WHITE8X8")
        btn.miniParty:SetVertexColor(0.2, 0.5, 1.0, 1)
        btn.miniParty:SetPoint("LEFT", btn.miniSolo, "RIGHT", 0, 0)
    end

    
    
    btn:SetSize(LAYOUT.sidebarBtnW, 40)
    btn.miniBg:SetSize(LAYOUT.miniBarW, 4)
    btn.miniBg:Show()
    btn.miniSolo:Show()
    btn.miniParty:Show()
    btn:Enable()
    if btn.RegisterForClicks then
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    btn:Show()
    table.insert(self.sidebarButtons, btn)
    return btn
end

function XToLevel.Visualizer:WipeSidebarButtons()
    for _, btn in ipairs(self.sidebarButtons) do
        btn:Hide()
        btn:ClearAllPoints()
        btn:SetScript("OnClick", nil)
        btn:SetScript("OnEnter", nil)
        btn:SetScript("OnLeave", nil)
        table.insert(self.sidebarButtonPool, btn)
    end
    table.wipe(self.sidebarButtons)
end

function XToLevel.Visualizer:GetSidebarLevelData()
    local selectedChars = self:GetSelectedCharacters()
    local currentKey = self:GetCurrentCharacterKey()
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)

    local sig = {}
    local hasCurrentActive = false
    for _, cKey in ipairs(selectedChars) do
        local isCurr = (cKey == currentKey)
        if isCurr then hasCurrentActive = true end
        local cEntry = svChar and svChar[cKey]
        local histCount = 0
        if cEntry and cEntry.data and cEntry.data.levelHistory then
            for _ in pairs(cEntry.data.levelHistory) do histCount = histCount + 1 end
        end
        if isCurr and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
            
            for _ in pairs(XToLevel.db.char.data.levelHistory) do histCount = histCount + 1 end
        end
        sig[#sig + 1] = cKey .. "=" .. histCount
    end
    local signature = table.concat(sig, "|")

    local cache = self.sidebarLevelCache
    if cache and cache.signature == signature then
        return cache.levels, cache.hasCurrentActive
    end

    local levelSet = {}
    for _, cKey in ipairs(selectedChars) do
        local isCurr = (cKey == currentKey)
        local cEntry = svChar and svChar[cKey]
        if cEntry and cEntry.data and cEntry.data.levelHistory then
            for lvlNum in pairs(cEntry.data.levelHistory) do
                if type(lvlNum) == "number" then levelSet[lvlNum] = true end
            end
        end
        if isCurr and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
            for lvlNum in pairs(XToLevel.db.char.data.levelHistory) do
                if type(lvlNum) == "number" then levelSet[lvlNum] = true end
            end
        end
    end

    local levels = {}
    for lvlNum in pairs(levelSet) do
        table.insert(levels, lvlNum)
    end
    table.sort(levels, function(a, b) return a > b end)

    self.sidebarLevelCache = { signature = signature, levels = levels, hasCurrentActive = hasCurrentActive }
    return levels, hasCurrentActive
end

function XToLevel.Visualizer:levelSetContains(levels, lvl)
    if type(lvl) ~= "number" then return false end
    for _, v in ipairs(levels) do
        if v == lvl then return true end
    end
    return false
end

function XToLevel.Visualizer:RenderSidebarActiveRow(selectedChars, currentKey, yOffset)
    local btn = self:AcquireSidebarButton()
    btn:SetPoint("TOPLEFT", self.sidebarContent, "TOPLEFT", 2, yOffset)

    if self.selectedLevel == "Active" or not self.selectedLevel then
        self.selectedLevel = "Active"
        btn.bg:SetVertexColor(0.2, 0.6, 1.0, 0.3)
    else
        btn.bg:SetVertexColor(0.1, 0.1, 0.1, 0.6)
    end

    self:ApplyFont(btn.txt, "GameFontNormal")
    self:ApplyFont(btn.timeText, "GameFontHighlightSmall")

    local activePrefix = ""
    if #selectedChars > 1 then
        local currIdx = self:GetCharacterSelectionIndex(currentKey) or 1
        local col = COMPARE_COLORS[currIdx]
        activePrefix = string.format("%s[%d]|r ", col.hex, currIdx)
    end
    btn.txt:SetText(string.format(L["Dashboard Active Level"], activePrefix, UnitLevel("player") or 1))

    
    btn.timeText:SetText(XToLevel.Lib:TimeFormat(XToLevel.Player:GetLevelTimePlayed()))

    local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
    local actSolo = ld and ld.soloTime or 0
    local actParty = ld and ld.partyTime or 0
    local actTot = actSolo + actParty
    if actTot < 1 then actTot = 1 end
    local actSoloR = math.max(0.001, math.min(1, actSolo / actTot))

    btn.miniBg:SetSize(LAYOUT.miniBarW, 4)
    btn.miniSolo:SetSize(math.max(1, LAYOUT.miniBarW * actSoloR), 4)
    btn.miniParty:SetSize(math.max(1, LAYOUT.miniBarW * (1 - actSoloR)), 4)

    btn:SetScript("OnClick", function(btnFrame, button)
        if button == "RightButton" then
            self:ShowLevelContextMenu(btnFrame, "Active")
        elseif IsShiftKeyDown() or (IsModifiedClick and IsModifiedClick("CHATLINK")) then
            local text = self:FormatLevelSummary("Active", currentKey)
            self:InsertTextIntoChat(text)
        else
            self.selectedLevel = "Active"
            self:Render()
        end
    end)

    btn:SetScript("OnEnter", function(btnFrame)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btnFrame, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        local currLvl = (UnitLevel and UnitLevel("player")) or 1
        GameTooltip:AddLine(string.format(L["Dashboard Level Tooltip Title"] or "Level %d Summary", currLvl), 1, 0.82, 0)
        local timeStr = XToLevel.Lib:TimeFormat(XToLevel.Player:GetLevelTimePlayed())
        GameTooltip:AddDoubleLine(L["Dashboard Row Active Playtime"] or "Playtime:", timeStr, 0.8, 0.8, 0.8, 1, 1, 1)
        GameTooltip:AddLine(L["Dashboard Tip Shift Click Chat"] or "Shift-Click to paste into chat", 0.2, 1, 0.2)
        if GameTooltip.Show then GameTooltip:Show() end
    end)

    btn:SetScript("OnLeave", function()
        if GameTooltip and GameTooltip.Hide then
            GameTooltip:Hide()
        end
    end)

    return yOffset - 46
end

function XToLevel.Visualizer:RenderSidebarLevelRow(lvl, selectedChars, yOffset)
    local anyPassed = false
    local levelRunBadges = {}
    local primaryCharData = nil
    local fastestTime = nil

    for cIdx, cKey in ipairs(selectedChars) do
        local d = self:GetLevelDataForChar(cKey, lvl)
        if d and self:PassesFilter(d) then
            anyPassed = true
            local col = COMPARE_COLORS[cIdx]
            table.insert(levelRunBadges, string.format("%s[%d]|r", col.hex, cIdx))
            if not primaryCharData then
                primaryCharData = d
            end
            local t = d.activeTime or d.totalTime or 1
            if not fastestTime or t < fastestTime then
                fastestTime = t
            end
        end
    end

    if not (anyPassed and primaryCharData) then
        return yOffset
    end

    local data = primaryCharData
    local totalT = fastestTime or data.activeTime or data.totalTime or 1
    if totalT < 1 then totalT = 1 end
    local soloR = math.max(0.001, math.min(1, (data.soloTime or 0) / totalT))

    local btn = self:AcquireSidebarButton()
    btn:SetPoint("TOPLEFT", self.sidebarContent, "TOPLEFT", 2, yOffset)

    if self.selectedLevel == lvl then
        btn.bg:SetVertexColor(0.2, 0.6, 1.0, 0.3)
    else
        btn.bg:SetVertexColor(0.1, 0.1, 0.1, 0.6)
    end

    self:ApplyFont(btn.txt, "GameFontNormal")
    self:ApplyFont(btn.timeText, "GameFontHighlightSmall")

    local badgeStr = ""
    if #selectedChars > 1 then
        badgeStr = " " .. table.concat(levelRunBadges, " ")
    else
        
        
        
        
        
        local pbBadge, pbcBadge = "", ""
        if data.isGoldSplit then
            pbBadge = " |cFFFFD100[PB]|r"
        elseif data.splitDelta and data.splitDelta ~= 0 then
            pbBadge = " " .. XToLevel.Lib:FormatDeltaTime(data.splitDelta)
        end
        if data.isGoldClassSplit then
            
            pbcBadge = " " .. XToLevel.Lib:GetClassColorHex(data.pbClass) .. "[PBc]|r"
        end
        badgeStr = pbBadge .. pbcBadge
        if data.deaths and #data.deaths > 0 then
            badgeStr = badgeStr .. string.format(" |cFFFF3333[D:%d]|r", #data.deaths)
        end
    end
    btn.txt:SetText(string.format(L["Dashboard Level Row"], lvl, badgeStr))
    btn.timeText:SetText(XToLevel.Lib:TimeFormat(totalT))

    btn.miniBg:SetSize(LAYOUT.miniBarW, 4)
    btn.miniSolo:SetSize(math.max(1, LAYOUT.miniBarW * soloR), 4)
    btn.miniParty:SetSize(math.max(1, LAYOUT.miniBarW * (1 - soloR)), 4)

    btn:SetScript("OnClick", function(btnFrame, button)
        if button == "RightButton" then
            self:ShowLevelContextMenu(btnFrame, lvl)
        elseif IsShiftKeyDown() or (IsModifiedClick and IsModifiedClick("CHATLINK")) then
            local text = self:FormatLevelSummary(lvl, self:GetSelectedCharacterKey())
            self:InsertTextIntoChat(text)
        else
            self.selectedLevel = lvl
            self:Render()
        end
    end)

    btn:SetScript("OnEnter", function(btnFrame)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btnFrame, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        local titleStr = string.format(L["Dashboard Level Tooltip Title"] or "Level %d Summary", lvl)
        GameTooltip:AddLine(titleStr, 1, 0.82, 0)
        local timeStr = XToLevel.Lib:TimeFormat(totalT)
        GameTooltip:AddDoubleLine(L["Dashboard Row Active Playtime"] or "Playtime:", timeStr, 0.8, 0.8, 0.8, 1, 1, 1)
        local cumT = data.cumulativeRuntime or data.cumulativeTime
        if cumT and cumT > 0 then
            local cumFormatted = XToLevel.Lib:TimeFormat(cumT)
            if data.estimated then
                cumFormatted = "~" .. cumFormatted
            end
            GameTooltip:AddDoubleLine(L["Dashboard Row Cumulative"] or "Cumulative:", cumFormatted, 0.8, 0.8, 0.8, 0.4, 0.8, 1.0)
        end
        
        if data.estimated then
            GameTooltip:AddDoubleLine(L["Dashboard Split Status"] or "Split Status:", L["Dashboard Split Estimated Tip"] or "Estimated (pending /played)", 0.8, 0.8, 0.8, 1, 0.82, 0)
        else
            GameTooltip:AddDoubleLine(L["Dashboard Split Status"] or "Split Status:", L["Dashboard Split Confirmed Tip"] or "Confirmed by /played", 0.8, 0.8, 0.8, 0.2, 0.9, 0.2)
        end
        if data.isGoldClassSplit then
            if data.pbEstimated then
                GameTooltip:AddDoubleLine(L["Dashboard Row Class PB"] or "Class Best:", L["Dashboard Split Estimated Tip"] or "Estimated (pending /played)", 0.8, 0.8, 0.8, 1, 0.82, 0)
            else
                GameTooltip:AddDoubleLine(L["Dashboard Row Class PB"] or "Class Best:", L["Dashboard Split Confirmed Tip"] or "Confirmed by /played", 0.8, 0.8, 0.8, 0.2, 0.9, 0.2)
            end
        end
        local src = data.source or "XToLevelF"
        GameTooltip:AddDoubleLine(L["Dashboard Source Label"] or "Source:", src, 0.8, 0.8, 0.8, 0.7, 0.85, 1.0)
        GameTooltip:AddLine(L["Dashboard Tip Shift Click Chat"] or "Shift-Click to paste into chat", 0.2, 1, 0.2)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
    end)

    return yOffset - 46
end

function XToLevel.Visualizer:RenderSidebar()
    self:WipeSidebarButtons()

    local selectedChars = self:GetSelectedCharacters()
    local currentKey = self:GetCurrentCharacterKey()
    local levels, hasCurrentActive = self:GetSidebarLevelData()

    local yOffset = -5

    if hasCurrentActive then
        yOffset = self:RenderSidebarActiveRow(selectedChars, currentKey, yOffset)
    else
        if self.selectedLevel == "Active" or not self.selectedLevel
            or not self:levelSetContains(levels, self.selectedLevel) then
            self.selectedLevel = levels[1]
        end
    end

    if not hasCurrentActive and #levels == 0 then
        local emptyBtn = self:AcquireSidebarButton()
        emptyBtn:SetPoint("TOPLEFT", self.sidebarContent, "TOPLEFT", 2, yOffset)
        emptyBtn.bg:SetVertexColor(0.1, 0.1, 0.1, 0.6)
        self:ApplyFont(emptyBtn.txt, "GameFontDisable")
        emptyBtn.txt:ClearAllPoints()
        emptyBtn.txt:SetPoint("CENTER", emptyBtn, "CENTER", 0, 0)
        emptyBtn.txt:SetText(L["Dashboard No Archived Levels"])
        emptyBtn.timeText:SetText("")
        emptyBtn.miniBg:Hide()
        emptyBtn.miniSolo:Hide()
        emptyBtn.miniParty:Hide()
        emptyBtn:Disable()
        emptyBtn:SetScript("OnClick", nil)
        yOffset = yOffset - 46
    end

    for _, lvl in ipairs(levels) do
        yOffset = self:RenderSidebarLevelRow(lvl, selectedChars, yOffset)
    end

    self.sidebarContent:SetHeight(math.abs(yOffset))
end

function XToLevel.Visualizer:Render()
    if not self.initialized then return end

    self:UpdateCharSelectButton()
    self:UpdateFontSizeButton()
    self:RenderSidebar()
    self:RenderDetails()

    
    self.lastRenderTime = (GetTime and GetTime()) or 0
    self:UpdateStalenessLabel()
end

local function AcquirePanelPool(self, key, contentFrame)
    self.panelPools = self.panelPools or {}
    if not self.panelPools[key] then
        self.panelPools[key] = {
            frame = contentFrame,
            strings = {},
            textures = {},
            buttons = {},
            strIdx = 0,
            texIdx = 0,
            btnIdx = 0,
            Reset = function(pool)
                pool.strIdx = 0
                pool.texIdx = 0
                pool.btnIdx = 0
            end,
            GetButton = function(pool)
                pool.btnIdx = pool.btnIdx + 1
                local btn = pool.buttons[pool.btnIdx]
                if not btn then
                    btn = CreateFrame("Button", nil, pool.frame)
                    pool.buttons[pool.btnIdx] = btn
                end
                btn:ClearAllPoints()
                btn:SetScript("OnClick", nil)
                btn:SetScript("OnEnter", nil)
                btn:SetScript("OnLeave", nil)
                btn:EnableMouse(true)
                btn:Show()
                return btn
            end,
            GetString = function(pool, fontObj, color)
                pool.strIdx = pool.strIdx + 1
                local fs = pool.strings[pool.strIdx]
                local targetFo = XToLevel.Visualizer:GetFontObject(fontObj or "GameFontHighlightSmall")
                if not fs then
                    local templateName = (type(fontObj) == "string" and fontObj) or "GameFontHighlightSmall"
                    fs = pool.frame:CreateFontString(nil, "OVERLAY", templateName)
                    pool.strings[pool.strIdx] = fs
                end
                fs:ClearAllPoints()
                fs:SetFontObject(targetFo)
                if color then
                    
                    
                    
                    fs:SetTextColor(color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1)
                else
                    fs:SetTextColor(1, 1, 1, 1)
                end
                if fs.SetWidth then fs:SetWidth(0) end
                if fs.SetHeight then fs:SetHeight(0) end
                if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
                if fs.SetJustifyV then fs:SetJustifyV("MIDDLE") end
                if fs.SetWordWrap then fs:SetWordWrap(false) end
                fs:Show()
                return fs
            end,
            GetTexture = function(pool, layer, color)
                pool.texIdx = pool.texIdx + 1
                local tex = pool.textures[pool.texIdx]
                if not tex then
                    tex = pool.frame:CreateTexture(nil, layer or "ARTWORK")
                    pool.textures[pool.texIdx] = tex
                end
                tex:ClearAllPoints()
                tex:SetTexture("Interface\\Buttons\\WHITE8X8")
                if color then
                    tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
                else
                    tex:SetVertexColor(1, 1, 1, 1)
                end
                tex:Show()
                return tex
            end,
            Flush = function(pool)
                for i = pool.strIdx + 1, #pool.strings do
                    pool.strings[i]:Hide()
                end
                for i = pool.texIdx + 1, #pool.textures do
                    pool.textures[i]:Hide()
                end
                for i = pool.btnIdx + 1, #pool.buttons do
                    pool.buttons[i]:Hide()
                end
            end,
        }
    end
    self.panelPools[key]:Reset()
    return self.panelPools[key]
end

local function CreateCard(pool, y, height, title, accentColor, onShiftClick)
    local bg = pool:GetTexture("BACKGROUND", { 0.05, 0.07, 0.10, 0.75 })
    bg:SetSize(LAYOUT.cardW, height)
    bg:SetPoint("TOPLEFT", pool.frame, "TOPLEFT", 0, y)

    local accent = pool:GetTexture("BORDER", accentColor or { 1.0, 0.82, 0.0, 0.9 })
    accent:SetSize(LAYOUT.cardW, 2)
    accent:SetPoint("TOPLEFT", bg, "TOPLEFT", 0, 0)

    local titleFs = pool:GetString("GameFontNormalSmall", { 1.0, 0.82, 0.0, 1 })
    titleFs:SetPoint("TOPLEFT", bg, "TOPLEFT", 8, -6)
    titleFs:SetText(title)

    if onShiftClick and pool.GetButton then
        local cardBtn = pool:GetButton()
        cardBtn:SetSize(LAYOUT.cardW, height)
        cardBtn:SetPoint("TOPLEFT", bg, "TOPLEFT", 0, 0)
        if cardBtn.EnableMouse then cardBtn:EnableMouse(true) end
        if cardBtn.EnableMouseWheel then cardBtn:EnableMouseWheel(true) end
        cardBtn:SetScript("OnEnter", function(btnFrame)
            if GameTooltip then
                GameTooltip:SetOwner(btnFrame, "ANCHOR_RIGHT")
                GameTooltip:ClearLines()
                GameTooltip:AddLine(title, 1, 0.82, 0)
                GameTooltip:AddLine(L["Dashboard Tip Shift Click Chat"] or "Shift-Click to paste into chat", 0.2, 1, 0.2)
                if GameTooltip.Show then GameTooltip:Show() end
            end
        end)
        cardBtn:SetScript("OnLeave", function()
            if GameTooltip and GameTooltip.Hide then
                GameTooltip:Hide()
            end
        end)
        cardBtn:SetScript("OnClick", function(btnFrame, button)
            if IsShiftKeyDown() or (IsModifiedClick and IsModifiedClick("CHATLINK")) then
                onShiftClick()
            end
        end)
        cardBtn:SetScript("OnMouseWheel", function(btnFrame, delta)
            local scroll = XToLevel.Visualizer and XToLevel.Visualizer.overviewScroll
            if scroll and scroll.GetVerticalScroll and scroll.SetVerticalScroll then
                local cur = scroll:GetVerticalScroll()
                local maxS = (scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()) or 0
                local nextS = math.max(0, math.min(maxS, cur - (delta * 20)))
                scroll:SetVerticalScroll(nextS)
            end
        end)
    end

    return bg, y - height - 8
end

local function AddCardRow(pool, parentBg, yRel, leftText, rightText, leftColor, rightColor)
    local leftFs = pool:GetString("GameFontHighlightSmall", leftColor or { 0.8, 0.8, 0.8, 1 })
    leftFs:SetPoint("TOPLEFT", parentBg, "TOPLEFT", 10, yRel)
    if leftFs.SetWidth then leftFs:SetWidth(0) end
    if leftFs.SetJustifyH then leftFs:SetJustifyH("LEFT") end
    if leftFs.SetWordWrap then leftFs:SetWordWrap(false) end
    leftFs:SetText(leftText or "")

    local rightFs = pool:GetString("GameFontHighlightSmall", rightColor or { 1, 1, 1, 1 })
    rightFs:SetPoint("TOPRIGHT", parentBg, "TOPLEFT", LAYOUT.cardW - 10, yRel)
    if rightFs.SetWidth then rightFs:SetWidth(0) end
    if rightFs.SetJustifyH then rightFs:SetJustifyH("RIGHT") end
    if rightFs.SetWordWrap then rightFs:SetWordWrap(false) end
    rightFs:SetText(rightText or "")

    return leftFs, rightFs
end

function XToLevel.Visualizer:RenderDetails()
    local pTime = XToLevel.ProfileStart and XToLevel:ProfileStart()
    self.detailsDirty = false
    self.overviewPanel:Hide()
    self.curvePanel:Hide()
    self.zonesPanel:Hide()
    self.dangerPanel:Hide()
    self.timelinePanel:Hide()
    if self.recordsPanel then self.recordsPanel:Hide() end
    if self.recordsFilterBtn then self.recordsFilterBtn:Hide() end
    self:WipeDots()

    local selectedChars = self:GetSelectedCharacters()
    local lvl = self.selectedLevel
    if not lvl and self:IsCurrentCharacterSelected() then
        lvl = "Active"
        self.selectedLevel = "Active"
    end

    local charRuns = {}
    local hasAnyData = (self.activeTab == 6)
    for i, cKey in ipairs(selectedChars) do
        local d = self:GetLevelDataForChar(cKey, lvl)
        local name, cls, realm, charLvl = self:GetCharacterDisplayName(cKey)
        local col = COMPARE_COLORS[i]
        if d then
            self:EnsureLevelDecompressed(d)
            hasAnyData = true
        end
        table.insert(charRuns, {
            index = i,
            charKey = cKey,
            name = name,
            class = cls,
            realm = realm,
            charLevel = charLvl,
            color = col,
            data = d,
        })
    end

    if not hasAnyData then
        
        
        
        
        
        
        
        
        
        
        
        
        
        if self.panelPools then
            for _, poolKey in ipairs({ "overviewPool", "zonesPool", "dangerPool", "timelinePool", "recordsPool" }) do
                local pool = self.panelPools[poolKey]
                if pool then
                    pool:Reset()
                    pool:Flush()
                end
            end
        end

        self.overviewPanel:Show()
        local pool = AcquirePanelPool(self, "overviewPool", self.overviewContent)
        pool:Reset()
        local msg = pool:GetString("GameFontNormalLarge", { 0.7, 0.7, 0.7, 1 })
        msg:SetPoint("CENTER", self.overviewPanel, "CENTER", 0, 40)
        msg:SetText(L["Dashboard No History"])
        if pTime then XToLevel:ProfileStop("Visualizer:RenderDetails", pTime) end
        return
    end

    local primaryData = charRuns[1].data or (charRuns[2] and charRuns[2].data) or (charRuns[3] and charRuns[3].data)

    if self.activeTab == 1 then
        
        self.overviewPanel:Show()
        local pool = AcquirePanelPool(self, "overviewPool", self.overviewContent)

        if #selectedChars == 1 then
            local data = primaryData
            local totalT = data.activeTime or data.totalTime or 1
            if totalT < 1 then totalT = 1 end
            local totalXP = data.totalXP or ((data.soloXP or 0) + (data.partyXP or 0))
            if totalXP < 1 then totalXP = 1 end
            local soloR = math.max(0.001, math.min(1, (data.soloTime or 0) / totalT))
            local elapsedReal = (data.endTime and data.startTime) and (data.endTime - data.startTime) or totalT
            if elapsedReal < totalT then elapsedReal = totalT end

            local yPos = -5

            
            
            
            
            
            
            
            
            
            
            local card1, nextY = CreateCard(pool, yPos, 126, L["Dashboard Card Splits"], { 1.0, 0.82, 0.0, 0.9 }, function()
                local text = self:FormatSplitsSummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY
            AddCardRow(pool, card1, -24, L["Dashboard Row Active Playtime"], XToLevel.Lib:TimeFormat(totalT), nil, { 1, 1, 1, 1 })

            local pbTime = data.pbDuration or data.bestSplit
            local pbStatus = L["Dashboard No Prior PB"]
            local pbColor = { 0.7, 0.7, 0.7, 1 }
            if data.isGoldSplit then
                pbStatus = "|cFFFFD100" .. L["Dashboard PB New"] .. "|r"
                pbColor = { 1.0, 0.82, 0.0, 1 }
            elseif data.splitDelta and data.splitDelta ~= 0 then
                local deltaStr = XToLevel.Lib:FormatDeltaTime(data.splitDelta)
                local bestStr = pbTime and string.format(L["Dashboard PB Value"], XToLevel.Lib:TimeFormat(pbTime)) or ""
                pbStatus = deltaStr .. bestStr
            elseif pbTime then
                pbStatus = L["Dashboard PB Prefix"] .. XToLevel.Lib:TimeFormat(pbTime)
            end
            AddCardRow(pool, card1, -40, L["Dashboard Row Split vs PB"], pbStatus, nil, pbColor)

            local cumDuration = data.cumulativeRuntime or data.cumulativeTime
            local cumStr = (cumDuration and cumDuration > 0) and XToLevel.Lib:TimeFormat(cumDuration) or L["Dashboard Not Available"]
            if data.estimated and cumDuration and cumDuration > 0 then
                cumStr = string.format(L["Dashboard Row Class PB Est"], cumStr)
            end
            AddCardRow(pool, card1, -56, L["Dashboard Row Cumulative"], cumStr, nil, { 0.4, 0.8, 1.0, 1 })

            
            
            
            
            
            
            
            
            
            local pbcClass = data.pbClass
            local pbcTime = data.pbCumulative
            local pbcText, pbcColor, pbcLabelColor
            if pbcTime and pbcTime > 0 then
                pbcColor = XToLevel.Lib:GetClassColorRGBA(pbcClass)
                
                
                pbcLabelColor = { pbcColor[1] * 0.72, pbcColor[2] * 0.72, pbcColor[3] * 0.72, 1 }
                pbcText = XToLevel.Lib:TimeFormat(pbcTime)
                
                
                if data.pbEstimated then
                    pbcText = string.format(L["Dashboard Row Class PB Est"], pbcText)
                end
            else
                pbcText = L["Dashboard Row Class PB None"]
                pbcColor = { 0.55, 0.55, 0.55, 1 }
                pbcLabelColor = nil
            end
            AddCardRow(pool, card1, -72, L["Dashboard Row Class PB"], pbcText, pbcLabelColor, pbcColor)

            local pace = math.floor((totalXP / totalT) * 3600)
            AddCardRow(pool, card1, -88, L["Dashboard Row Avg Pace"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(pace)), nil, { 0.2, 0.9, 0.2, 1 })

            local src = data.source or "XToLevelF"
            AddCardRow(pool, card1, -104, L["Dashboard Row Source"] or "Data Source", src, nil, { 0.7, 0.85, 1.0, 1 })

            
            local groupTiers = {
                { id = 1, label = L["Dashboard Tier 1"], color = { 0.2, 0.8, 0.2, 1 } },
                { id = 2, label = L["Dashboard Tier 2"], color = { 0.3, 0.7, 1.0, 1 } },
                { id = 3, label = L["Dashboard Tier 3"], color = { 0.4, 0.6, 1.0, 1 } },
                { id = 4, label = L["Dashboard Tier 4"], color = { 0.6, 0.5, 1.0, 1 } },
                { id = 5, label = L["Dashboard Tier 5"], color = { 0.8, 0.4, 1.0, 1 } },
            }

            local activeTiers = {}
            local maxGroupPace = 0
            local activeGroupCount = 0

            for _, tier in ipairs(groupTiers) do
                local s = tier.id
                local t = (data.groupTime and data.groupTime[s]) or (s == 1 and (data.soloTime or 0)) or 0
                local xp = (data.groupXP and data.groupXP[s]) or (s == 1 and (data.soloXP or 0)) or 0
                
                
                if not data.groupTime and s == 1 and (data.partyTime or 0) == 0 then
                    t = totalT
                    xp = totalXP
                end

                local pace = (t > 0 and xp > 0) and math.floor((xp / t) * 3600) or 0
                if s == 1 or t > 0 or xp > 0 then
                    local entry = {
                        id = s,
                        label = tier.label,
                        color = tier.color,
                        time = t,
                        xp = xp,
                        pace = pace,
                        pct = (totalT > 0) and math.floor((t / totalT) * 100) or 0,
                    }
                    table.insert(activeTiers, entry)
                    if s > 1 and (t > 0 or xp > 0) then
                        activeGroupCount = activeGroupCount + 1
                    end
                    if pace > maxGroupPace and t >= 30 then
                        maxGroupPace = pace
                    end
                end
            end

            local showSoloOnlyNotice = (activeGroupCount == 0 and (data.partyTime or 0) == 0)
            local showLegacyGroupRow = (activeGroupCount == 0 and (data.partyTime or 0) > 0 and not data.groupTime)

            local numPacingRows = #activeTiers
            if showSoloOnlyNotice or showLegacyGroupRow then
                numPacingRows = numPacingRows + 1
            end

            local c2Height = 106 + (numPacingRows * 16)
            local card2, nextY2 = CreateCard(pool, yPos, c2Height, L["Dashboard Card Playstyle"], { 0.3, 0.7, 1.0, 0.9 }, function()
                local text = self:FormatPlaystyleSummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY2

            local soloBarBg = pool:GetTexture("BACKGROUND", { 0.08, 0.08, 0.08, 0.9 })
            soloBarBg:SetSize(LAYOUT.barW, 12)
            soloBarBg:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, -24)

            local soloBar = pool:GetTexture("ARTWORK", { 0.2, 0.8, 0.2, 1.0 })
            soloBar:SetSize(math.max(1, LAYOUT.barW * soloR), 12)
            soloBar:SetPoint("LEFT", soloBarBg, "LEFT", 0, 0)

            local partyBar = pool:GetTexture("ARTWORK", { 0.2, 0.5, 1.0, 1.0 })
            partyBar:SetSize(math.max(1, LAYOUT.barW * (1 - soloR)), 12)
            partyBar:SetPoint("LEFT", soloBar, "RIGHT", 0, 0)

            local soloPct = math.floor(soloR * 100)
            local partyPct = 100 - soloPct
            AddCardRow(pool, card2, -42, string.format(L["Dashboard Solo Play"], XToLevel.Lib:TimeFormat(data.soloTime or 0), soloPct),
                                      string.format(L["Dashboard Group Play"], XToLevel.Lib:TimeFormat(data.partyTime or 0), partyPct))

            local curY = -58

            
            local cW = LAYOUT.cardW
            local col1W = math.floor(cW * 0.33)
            local col2W = math.floor(cW * 0.20)
            local col3W = math.floor(cW * 0.20)
            local col4X = math.floor(cW * 0.77)
            local col4W = math.max(60, cW - col4X - 10)
            local tblCols = {
                { x = 10,                     w = col1W, align = "LEFT" },
                { x = math.floor(cW * 0.36),  w = col2W, align = "RIGHT" },
                { x = math.floor(cW * 0.57),  w = col3W, align = "RIGHT" },
                { x = col4X,                  w = col4W, align = "RIGHT" },
            }

            
            local hdrTexts = { L["Dashboard Col Pacing"], L["Dashboard Col TimePct"], L["Dashboard Col XPGained"], L["Dashboard Col AvgPace"] }
            for ci, col in ipairs(tblCols) do
                local hdrFs = pool:GetString("GameFontHighlightSmall", (ci == 1) and { 1.0, 0.82, 0.0, 1 } or { 0.6, 0.6, 0.6, 1 })
                hdrFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
                if hdrFs.SetWidth then hdrFs:SetWidth(col.w) end
                hdrFs:SetJustifyH(col.align)
                hdrFs:SetText(hdrTexts[ci])
            end

            
            local hdrSep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
            hdrSep:SetSize(LAYOUT.barW, 1)
            hdrSep:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, curY - 12)
            curY = curY - 16

            for _, entry in ipairs(activeTiers) do
                local timeStr = string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(entry.time), entry.pct)
                local xpStr = string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(entry.xp))
                local paceStr = (entry.pace > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(entry.pace)) or "--"
                local fastestBadge = ""
                local paceColor = { 1, 1, 1, 1 }
                if entry.pace > 0 and entry.pace == maxGroupPace and #activeTiers > 1 and entry.time >= 30 then
                    fastestBadge = " [*]"
                    paceColor = { 0.2, 1.0, 0.2, 1 }
                elseif entry.pace > 0 then
                    paceColor = { 1.0, 1.0, 0.53, 1 }
                else
                    paceColor = { 0.53, 0.53, 0.53, 1 }
                end

                local rowData = {
                    { text = string.format("  %s", entry.label), color = entry.color },
                    { text = timeStr, color = { 0.8, 0.8, 0.8, 1 } },
                    { text = xpStr, color = { 0.8, 0.8, 0.8, 1 } },
                    { text = paceStr .. fastestBadge, color = paceColor },
                }
                for ci, col in ipairs(tblCols) do
                    local cellFs = pool:GetString("GameFontHighlightSmall", rowData[ci].color)
                    cellFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
                    if cellFs.SetWidth then cellFs:SetWidth(col.w) end
                    cellFs:SetJustifyH(col.align)
                    cellFs:SetText(rowData[ci].text)
                end
                curY = curY - 16
            end

            if showSoloOnlyNotice then
                local soloNotice = {
                    { text = L["Dashboard Group Play 2-5"], color = { 0.5, 0.5, 0.5, 1 } },
                    { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                    { text = "0%", color = { 0.5, 0.5, 0.5, 1 } },
                    { text = L["Dashboard Pure Solo"], color = { 0.5, 0.5, 0.5, 1 } },
                }
                for ci, col in ipairs(tblCols) do
                    local cellFs = pool:GetString("GameFontHighlightSmall", soloNotice[ci].color)
                    cellFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
                    if cellFs.SetWidth then cellFs:SetWidth(col.w) end
                    cellFs:SetJustifyH(col.align)
                    cellFs:SetText(soloNotice[ci].text)
                end
                curY = curY - 16
            elseif showLegacyGroupRow then
                local legacyGroupPace = (data.partyTime > 0 and (data.partyXP or 0) > 0) and math.floor(((data.partyXP or 0) / data.partyTime) * 3600) or 0
                local paceStr = (legacyGroupPace > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(legacyGroupPace)) or "--"
                local legacyRow = {
                    { text = L["Dashboard Group Play Legacy"], color = { 0.3, 0.7, 1.0, 1 } },
                    { text = string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(data.partyTime), partyPct), color = { 0.8, 0.8, 0.8, 1 } },
                    { text = string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(data.partyXP or 0)), color = { 0.8, 0.8, 0.8, 1 } },
                    { text = paceStr, color = { 1, 1, 0.53, 1 } },
                }
                for ci, col in ipairs(tblCols) do
                    local cellFs = pool:GetString("GameFontHighlightSmall", legacyRow[ci].color)
                    cellFs:SetPoint("TOPLEFT", card2, "TOPLEFT", col.x, curY)
                    if cellFs.SetWidth then cellFs:SetWidth(col.w) end
                    cellFs:SetJustifyH(col.align)
                    cellFs:SetText(legacyRow[ci].text)
                end
                curY = curY - 16
            end

            local maxM = data.wasInPartyMax or 0
            if data.groupTime then
                for s = 5, 2, -1 do
                    if (data.groupTime[s] or 0) > 0 or (data.groupXP and (data.groupXP[s] or 0) > 0) then
                        maxM = math.max(maxM, s)
                        break
                    end
                end
            end
            local groupComp = L["Dashboard Solo No Group"]
            if maxM >= 2 then
                groupComp = string.format(L["Dashboard Man Party"], math.min(5, maxM))
                if maxM > 5 then
                    groupComp = string.format(L["Dashboard Raid Party"], maxM)
                end
            end

            AddCardRow(pool, card2, curY, L["Dashboard Row Peak Party"], groupComp, nil, { 0.3, 0.7, 1.0, 1 })
            curY = curY - 16
            AddCardRow(pool, card2, curY, L["Dashboard Row Calendar Duration"], XToLevel.Lib:TimeFormat(elapsedReal), nil, { 0.7, 0.7, 0.7, 1 })

            
            local xpCardHeight = 90
            if (data.dungeonsXP or 0) > 0 then xpCardHeight = xpCardHeight + 16 end
            if (data.tradeskillXP or 0) > 0 then xpCardHeight = xpCardHeight + 16 end
            if (data.restedXPConsumed or 0) > 0 then xpCardHeight = xpCardHeight + 16 end

            local card3, nextY3 = CreateCard(pool, yPos, xpCardHeight, L["Dashboard Card XpSources"], { 0.4, 0.9, 0.4, 0.9 }, function()
                local text = self:FormatXPSourcesSummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY3

            local curY = -24
            local killsPct = math.floor(((data.killsXP or 0) / totalXP) * 100)
            local questsPct = math.floor(((data.questsXP or 0) / totalXP) * 100)
            AddCardRow(pool, card3, curY, L["Dashboard Row Kills XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.killsXP or 0), killsPct))
            curY = curY - 16
            AddCardRow(pool, card3, curY, L["Dashboard Row Quests XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.questsXP or 0), questsPct))
            curY = curY - 16

            if (data.dungeonsXP or 0) > 0 then
                local dungPct = math.floor(((data.dungeonsXP or 0) / totalXP) * 100)
                AddCardRow(pool, card3, curY, L["Dashboard Row Dungeons XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.dungeonsXP), dungPct), nil, { 0.3, 0.6, 1.0, 1 })
                curY = curY - 16
            end
            if (data.tradeskillXP or 0) > 0 then
                local tradePct = math.floor(((data.tradeskillXP or 0) / totalXP) * 100)
                AddCardRow(pool, card3, curY, L["Dashboard Row Crafting XP"], string.format(L["Dashboard XP Percent"], XToLevel.Lib:NumberFormat(data.tradeskillXP), tradePct), nil, { 0.5, 1.0, 0.7, 1 })
                curY = curY - 16
            end
            if (data.restedXPConsumed or 0) > 0 then
                AddCardRow(pool, card3, curY, L["Dashboard Row Rested XP"], string.format(L["Dashboard XP Plain Colored"], XToLevel.Lib:NumberFormat(data.restedXPConsumed)), nil, { 0.2, 0.9, 0.2, 1 })
                curY = curY - 16
            end

            
            local card4, nextY4 = CreateCard(pool, yPos, 80, L["Dashboard Card Economy"], { 1.0, 0.7, 0.2, 0.9 }, function()
                local text = self:FormatEconomySummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY4

            local goldLabel = (lvl == "Active") and L["Dashboard Gold Current"] or L["Dashboard Gold At Ding"]
            AddCardRow(pool, card4, -24, goldLabel, XToLevel.Lib:FormatMoney(data.goldAtDing or 0))

            local netGold = data.netGoldEarned or 0
            local netSign = (netGold >= 0) and "|cFF33FF33+ " or "|cFFFF3333- "
            AddCardRow(pool, card4, -40, L["Dashboard Row Net Gold"], netSign .. XToLevel.Lib:FormatMoney(math.abs(netGold)) .. "|r")

            local charLvl = (lvl == "Active" and UnitLevel("player")) or tonumber(lvl) or 1
            local mountStatus = ""
            local mountColor = { 1, 1, 1, 1 }
            if charLvl >= 40 then
                mountStatus = "|cFF33FF33" .. L["Dashboard Mount Achieved"] .. "|r"
            else
                local currCopper = data.goldAtDing or 0
                if currCopper >= 1000000 then
                    mountStatus = "|cFF33FF33" .. L["Dashboard Mount Complete"] .. "|r"
                else
                    local pctFunded = math.floor((currCopper / 1000000) * 100)
                    local avgPerLvl = currCopper / math.max(1, charLvl)
                    if avgPerLvl > 0 then
                        local lvlsLeft = (1000000 - currCopper) / avgPerLvl
                        local projLvl = math.min(60, math.floor(charLvl + lvlsLeft))
                        mountStatus = string.format(L["Dashboard Mount Projected"], projLvl, pctFunded)
                        mountColor = (projLvl <= 40) and { 0.2, 0.9, 0.2, 1 } or { 1.0, 0.8, 0.2, 1 }
                    else
                        mountStatus = string.format(L["Dashboard Mount Funded"], pctFunded)
                    end
                end
            end
            AddCardRow(pool, card4, -56, L["Dashboard Row Mount Fund"], mountStatus, nil, mountColor)

            pool:Flush()
            self.overviewContent:SetHeight(math.abs(yPos) + 15)

        else
            
            local yPos = -5

            
            
            
            
            
            
            local c1Height = 28 + (#charRuns * 40)
            local card1, nextY1 = CreateCard(pool, yPos, c1Height, L["Dashboard Card Splits Compare"], { 1.0, 0.82, 0.0, 0.9 }, function()
                local text = self:FormatSplitsSummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY1

            local baselineT = charRuns[1].data and (charRuns[1].data.activeTime or charRuns[1].data.totalTime)

            local rowY = -24
            for _, run in ipairs(charRuns) do
                local col = run.color
                local d = run.data
                if d then
                    local t = d.activeTime or d.totalTime or 1
                    if t < 1 then t = 1 end
                    local pace = math.floor(((d.totalXP or 1) / t) * 3600)
                    local timeStr = XToLevel.Lib:TimeFormat(t)

                    local deltaStr = ""
                    if run.index == 1 then
                        deltaStr = L["Dashboard Delta Baseline"]
                    elseif baselineT then
                        local diff = t - baselineT
                        if diff < 0 then
                            deltaStr = string.format(L["Dashboard Delta Faster"], XToLevel.Lib:TimeFormat(math.abs(diff)))
                        elseif diff > 0 then
                            deltaStr = string.format(L["Dashboard Delta Slower"], XToLevel.Lib:TimeFormat(diff))
                        else
                            deltaStr = L["Dashboard Delta Tied"]
                        end
                    end

                    local leftText = string.format("%s[%d] %s:|r %s%s", col.hex, run.index, run.name, timeStr, deltaStr)
                    local rightText = string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(pace))
                    AddCardRow(pool, card1, rowY, leftText, rightText, nil, { 0.2, 0.9, 0.2, 1 })

                    
                    
                    
                    
                    local pbcTime = d.pbCumulative
                    local pbcText, pbcColor
                    if pbcTime and pbcTime > 0 then
                        pbcColor = XToLevel.Lib:GetClassColorRGBA(d.pbClass or run.class)
                        pbcText = L["Dashboard Row Class PB"] .. " " .. XToLevel.Lib:TimeFormat(pbcTime)
                        if d.pbEstimated then
                            pbcText = "~" .. pbcText
                        end
                    else
                        pbcText = L["Dashboard Row Class PB"] .. " " .. L["Dashboard Row Class PB None"]
                        pbcColor = { 0.55, 0.55, 0.55, 1 }
                    end
                    
                    
                    
                    AddCardRow(pool, card1, rowY - 16, pbcText, nil, pbcColor, nil)
                else
                    local leftText = string.format("%s[%d] %s:|r |cFF888888" .. L["Dashboard No Data For Level"] .. "|r", col.hex, run.index, run.name, tostring(lvl))
                    AddCardRow(pool, card1, rowY, leftText, "--", nil, { 0.5, 0.5, 0.5, 1 })
                    
                    
                    AddCardRow(pool, card1, rowY - 16,
                        L["Dashboard Row Class PB"] .. " " .. L["Dashboard Row Class PB None"],
                        nil, { 0.45, 0.45, 0.45, 1 }, nil)
                end
                
                
                rowY = rowY - 40
            end

            
            local c2Height = 24 + (#charRuns * 48)
            local card2, nextY2 = CreateCard(pool, yPos, c2Height, L["Dashboard Card Playstyle Compare"], { 0.3, 0.7, 1.0, 0.9 }, function()
                local text = self:FormatPlaystyleSummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY2

            local rowY2 = -22
            for _, run in ipairs(charRuns) do
                local col = run.color
                local d = run.data
                if d then
                    local totalT = d.activeTime or d.totalTime or 1
                    if totalT < 1 then totalT = 1 end
                    local soloT = d.soloTime or 0
                    local partyT = d.partyTime or 0
                    local soloR = math.max(0.001, math.min(1, soloT / totalT))
                    local soloPct = math.floor(soloR * 100)
                    local partyPct = 100 - soloPct

                    local barBg = pool:GetTexture("BACKGROUND", { 0.08, 0.08, 0.08, 0.9 })
                    barBg:SetSize(LAYOUT.barW, 8)
                    barBg:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, rowY2)

                    local barSolo = pool:GetTexture("ARTWORK", col.barSolo)
                    barSolo:SetSize(math.max(1, LAYOUT.barW * soloR), 8)
                    barSolo:SetPoint("LEFT", barBg, "LEFT", 0, 0)

                    local barParty = pool:GetTexture("ARTWORK", col.barParty)
                    barParty:SetSize(math.max(1, LAYOUT.barW * (1 - soloR)), 8)
                    barParty:SetPoint("LEFT", barSolo, "RIGHT", 0, 0)

                    local maxM = d.wasInPartyMax or 0
                    if d.groupTime then
                        for s = 5, 2, -1 do
                            if (d.groupTime[s] or 0) > 0 or (d.groupXP and (d.groupXP[s] or 0) > 0) then
                                maxM = math.max(maxM, s)
                                break
                            end
                        end
                    end
                    local groupComp = (maxM >= 2) and string.format(L["Dashboard Peak Party Short"], math.min(5, maxM)) or L["Dashboard Solo"]

                    local leftText = string.format("%s[%d] %s:|r " .. L["Dashboard Solo Group Split"], col.hex, run.index, run.name, soloPct, partyPct)
                    local rightText = string.format(L["Dashboard Row Peak"], groupComp)
                    AddCardRow(pool, card2, rowY2 - 12, leftText, rightText)

                    local sXP = (d.groupXP and d.groupXP[1]) or d.soloXP or 0
                    if not d.groupXP and partyT == 0 then sXP = d.totalXP or 0 end
                    local pXP = d.partyXP or (d.groupXP and ((d.groupXP[2] or 0) + (d.groupXP[3] or 0) + (d.groupXP[4] or 0) + (d.groupXP[5] or 0))) or 0
                    local sPaceStr = (soloT > 0 and sXP > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(math.floor((sXP / soloT) * 3600))) or "--"
                    local pPaceStr = (partyT > 0 and pXP > 0) and string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(math.floor((pXP / partyT) * 3600))) or "--"
                    local paceRowLeft = string.format(L["Dashboard Solo Pace"], sPaceStr)
                    local paceRowRight = string.format(L["Dashboard Group Pace"], pPaceStr)
                    AddCardRow(pool, card2, rowY2 - 26, paceRowLeft, paceRowRight, { 0.7, 0.7, 0.7, 1 }, { 0.7, 0.7, 0.7, 1 })
                else
                    local leftText = string.format("%s[%d] %s:|r |cFF888888No data|r", col.hex, run.index, run.name)
                    AddCardRow(pool, card2, rowY2 - 6, leftText, "--", nil, { 0.5, 0.5, 0.5, 1 })
                end
                rowY2 = rowY2 - 46
            end

            
            local cW = LAYOUT.cardW
            local col1W = math.floor(cW * 0.28)
            local col2W = math.floor(cW * 0.18)
            local col3W = math.floor(cW * 0.18)
            local col4W = math.floor(cW * 0.18)
            local col5X = math.floor(cW * 0.82)
            local col5W = math.max(60, cW - col5X - 10)
            local c3Cols = {
                { x = 10,                    w = col1W, align = "LEFT" },
                { x = math.floor(cW * 0.28), w = col2W, align = "RIGHT" },
                { x = math.floor(cW * 0.46), w = col3W, align = "RIGHT" },
                { x = math.floor(cW * 0.64), w = col4W, align = "RIGHT" },
                { x = col5X,                 w = col5W, align = "RIGHT" },
            }

            local rowH = 18
            local c3Height = 44 + (#charRuns * rowH)
            local card3, nextY3 = CreateCard(pool, yPos, c3Height, L["Dashboard Card XpSources Compare"], { 0.4, 0.9, 0.4, 0.9 }, function()
                local text = self:FormatXPSourcesSummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY3

            
            local c3HdrTexts = { L["Dashboard Character"], L["Player Quests"], L["Player Kills"], L["Player Dungeons"], L["Dashboard Col XPGained"] }
            local curY3 = -22
            for ci, colDef in ipairs(c3Cols) do
                local hdrFs = pool:GetString("GameFontHighlightSmall", (ci == 1) and { 1.0, 0.82, 0.0, 1 } or { 0.6, 0.6, 0.6, 1 })
                hdrFs:SetPoint("TOPLEFT", card3, "TOPLEFT", colDef.x, curY3)
                if hdrFs.SetWidth then hdrFs:SetWidth(colDef.w) end
                hdrFs:SetJustifyH(colDef.align)
                hdrFs:SetText(c3HdrTexts[ci])
            end

            local c3Sep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
            c3Sep:SetSize(LAYOUT.barW, 1)
            c3Sep:SetPoint("TOPLEFT", card3, "TOPLEFT", 10, curY3 - 12)
            curY3 = curY3 - 18

            
            for _, run in ipairs(charRuns) do
                local col = run.color
                local d = run.data
                local rowData
                if d then
                    local totalXP = d.totalXP or ((d.soloXP or 0) + (d.partyXP or 0))
                    if totalXP < 1 then totalXP = 1 end
                    local questsXP = d.questsXP or 0
                    local killsXP = d.killsXP or 0
                    local dungXP = d.dungeonsXP or 0
                    local questsPct = math.floor((questsXP / totalXP) * 100)
                    local killsPct = math.floor((killsXP / totalXP) * 100)
                    local dungPct = math.floor((dungXP / totalXP) * 100)

                    local qText = string.format("%d%% (%s)", questsPct, XToLevel.Lib:NumberFormat(questsXP))
                    local kText = string.format("%d%% (%s)", killsPct, XToLevel.Lib:NumberFormat(killsXP))
                    local dText = (dungXP > 0) and string.format("%d%% (%s)", dungPct, XToLevel.Lib:NumberFormat(dungXP)) or "--"
                    local tText = string.format(L["Dashboard XP Plain"], XToLevel.Lib:NumberFormat(totalXP))

                    rowData = {
                        { text = string.format("%s[%d] %s|r", col.hex, run.index, run.name), color = { 1, 1, 1, 1 } },
                        { text = qText, color = { 0.8, 0.8, 0.8, 1 } },
                        { text = kText, color = { 0.8, 0.8, 0.8, 1 } },
                        { text = dText, color = (dungXP > 0) and { 0.3, 0.7, 1.0, 1 } or { 0.5, 0.5, 0.5, 1 } },
                        { text = tText, color = { 1.0, 0.82, 0.0, 1 } },
                    }
                else
                    rowData = {
                        { text = string.format("%s[%d] %s|r", col.hex, run.index, run.name), color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                    }
                end

                for ci, colDef in ipairs(c3Cols) do
                    local cellFs = pool:GetString("GameFontHighlightSmall", rowData[ci].color)
                    cellFs:SetPoint("TOPLEFT", card3, "TOPLEFT", colDef.x, curY3)
                    if cellFs.SetWidth then cellFs:SetWidth(colDef.w) end
                    cellFs:SetJustifyH(colDef.align)
                    cellFs:SetText(rowData[ci].text)
                end
                curY3 = curY3 - rowH
            end

            
            local col4_1W = math.floor(cW * 0.32)
            local col4_2W = math.floor(cW * 0.20)
            local col4_3W = math.floor(cW * 0.20)
            local col4_4X = math.floor(cW * 0.74)
            local col4_4W = math.max(80, cW - col4_4X - 10)
            local c4Cols = {
                { x = 10,                     w = col4_1W, align = "LEFT" },
                { x = math.floor(cW * 0.34),  w = col4_2W, align = "RIGHT" },
                { x = math.floor(cW * 0.54),  w = col4_3W, align = "RIGHT" },
                { x = col4_4X,                 w = col4_4W, align = "RIGHT" },
            }

            local c4Height = 44 + (#charRuns * rowH)
            local card4, nextY4 = CreateCard(pool, yPos, c4Height, L["Dashboard Card Economy Compare"], { 1.0, 0.7, 0.2, 0.9 }, function()
                local text = self:FormatEconomySummary(lvl, self:GetSelectedCharacterKey())
                self:InsertTextIntoChat(text)
            end)
            yPos = nextY4

            
            local c4HdrTexts = { L["Dashboard Character"], L["Dashboard Col GoldDing"], L["Dashboard Col NetGold"], L["Dashboard Col MountFund"] }
            local curY4 = -22
            for ci, colDef in ipairs(c4Cols) do
                local hdrFs = pool:GetString("GameFontHighlightSmall", (ci == 1) and { 1.0, 0.82, 0.0, 1 } or { 0.6, 0.6, 0.6, 1 })
                hdrFs:SetPoint("TOPLEFT", card4, "TOPLEFT", colDef.x, curY4)
                if hdrFs.SetWidth then hdrFs:SetWidth(colDef.w) end
                hdrFs:SetJustifyH(colDef.align)
                hdrFs:SetText(c4HdrTexts[ci])
            end

            local c4Sep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
            c4Sep:SetSize(LAYOUT.barW, 1)
            c4Sep:SetPoint("TOPLEFT", card4, "TOPLEFT", 10, curY4 - 12)
            curY4 = curY4 - 18

            
            for _, run in ipairs(charRuns) do
                local col = run.color
                local d = run.data
                local rowData
                if d then
                    local goldAtDing = d.goldAtDing or 0
                    local netGold = d.netGoldEarned or 0
                    local netSign = (netGold >= 0) and "|cFF33FF33+ " or "|cFFFF3333- "
                    local netText = netSign .. XToLevel.Lib:FormatMoney(math.abs(netGold)) .. "|r"
                    local dingText = XToLevel.Lib:FormatMoney(goldAtDing)

                    local charLvl = (lvl == "Active" and run.charLevel) or tonumber(lvl) or 1
                    local mountStatus = ""
                    local mountColor = { 1, 1, 1, 1 }
                    if charLvl >= 40 then
                        mountStatus = "|cFF33FF33" .. L["Dashboard Mount Achieved Short"] .. "|r"
                    else
                        local currCopper = goldAtDing
                        if currCopper >= 1000000 then
                            mountStatus = "|cFF33FF33" .. L["Dashboard Mount Complete Short"] .. "|r"
                        else
                            local pctFunded = math.floor((currCopper / 1000000) * 100)
                            local avgPerLvl = currCopper / math.max(1, charLvl)
                            if avgPerLvl > 0 then
                                local lvlsLeft = (1000000 - currCopper) / avgPerLvl
                                local projLvl = math.min(60, math.floor(charLvl + lvlsLeft))
                                mountStatus = string.format("L%d (%d%%)", projLvl, pctFunded)
                                mountColor = (projLvl <= 40) and { 0.2, 0.9, 0.2, 1 } or { 1.0, 0.8, 0.2, 1 }
                            else
                                mountStatus = string.format("%d%%", pctFunded)
                            end
                        end
                    end

                    rowData = {
                        { text = string.format("%s[%d] %s|r", col.hex, run.index, run.name), color = { 1, 1, 1, 1 } },
                        { text = dingText, color = { 0.8, 0.8, 0.8, 1 } },
                        { text = netText, color = { 1, 1, 1, 1 } },
                        { text = mountStatus, color = mountColor },
                    }
                else
                    rowData = {
                        { text = string.format("%s[%d] %s|r", col.hex, run.index, run.name), color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                        { text = "--", color = { 0.5, 0.5, 0.5, 1 } },
                    }
                end

                for ci, colDef in ipairs(c4Cols) do
                    local cellFs = pool:GetString("GameFontHighlightSmall", rowData[ci].color)
                    cellFs:SetPoint("TOPLEFT", card4, "TOPLEFT", colDef.x, curY4)
                    if cellFs.SetWidth then cellFs:SetWidth(colDef.w) end
                    cellFs:SetJustifyH(colDef.align)
                    cellFs:SetText(rowData[ci].text)
                end
                curY4 = curY4 - rowH
            end

            pool:Flush()
            self.overviewContent:SetHeight(math.abs(yPos) + 15)
        end

    elseif self.activeTab == 2 then
        
        self.curvePanel:Show()
        self:WipeDots()

        if self.liveLabels then
            for _, label in ipairs(self.liveLabels) do label:Hide() end
            table.wipe(self.liveLabels)
        else
            self.liveLabels = {}
        end

        if not self.graph then
            local msg = self.curvePanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            msg:SetPoint("CENTER", self.curvePanel, "CENTER", 0, 0)
            self:ApplyFont(msg, "GameFontNormal")
            msg:SetText(L["Dashboard LibGraph Missing"])
            table.insert(self.liveLabels, msg)
            return
        end

        local runPlots = {}
        local globalMaxX = 0
        local globalMaxY = 0
        local maxPlausibleXpH = math.max(10000, (XToLevel.Player.maxXP or 1000) * 15)

        for _, run in ipairs(charRuns) do
            local d = run.data
            if d then
                local isAct = (run.charKey == self:GetCurrentCharacterKey() and (lvl == "Active" or lvl == UnitLevel("player")))
                local snapshots = (isAct and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.activeSnapshots) or d.snapshots or {}

                if (#snapshots < 2) and (not isAct) then
                    local totalT = d.activeTime or d.totalTime or 1
                    if totalT < 1 then totalT = 1 end
                    local totalXP = d.totalXP or ((d.soloXP or 0) + (d.partyXP or 0))
                    if totalXP < 1 then totalXP = 1000 end
                    local pace = math.floor((totalXP / totalT) * 3600)
                    pace = math.min(pace, maxPlausibleXpH)
                    snapshots = {
                        { t = 0, xph = pace, realTime = d.startTime or time() },
                        { t = totalT, xph = pace, realTime = d.endTime or time() },
                    }
                end

                if #snapshots >= 2 then
                    local rawList = {}
                    for _, pt in ipairs(snapshots) do
                        local t = pt.t or 0
                        if t < 0 then t = 0 end
                        local rawXph = pt.xph or 0
                        local xph = math.min(rawXph, maxPlausibleXpH)
                        table.insert(rawList, { t = t, xph = xph, realTime = pt.realTime })
                    end
                    table.sort(rawList, function(a, b) return (a.t or 0) < (b.t or 0) end)

                    local cleanList = {}
                    local lastT = -1
                    local runMaxY = 0
                    local runMaxX = 0
                    for _, pt in ipairs(rawList) do
                        local t = pt.t or 0
                        if t > lastT then
                            table.insert(cleanList, pt)
                            lastT = t
                            if t > runMaxX then runMaxX = t end
                            if pt.xph > runMaxY then runMaxY = pt.xph end
                        end
                    end

                    if #cleanList >= 2 then
                        if cleanList[1].t > 0 then
                            table.insert(cleanList, 1, { t = 0, xph = cleanList[1].xph, realTime = cleanList[1].realTime })
                        end
                        local totalT = (d.activeTime or d.totalTime or 0)
                        if (not isAct) and totalT > runMaxX then
                            table.insert(cleanList, { t = totalT, xph = cleanList[#cleanList].xph, realTime = cleanList[#cleanList].realTime })
                            runMaxX = totalT
                        end

                        if runMaxX > globalMaxX then globalMaxX = runMaxX end
                        if runMaxY > globalMaxY then globalMaxY = runMaxY end
                        table.insert(runPlots, {
                            run = run,
                            cleanList = cleanList,
                            peakXph = runMaxY,
                            duration = runMaxX,
                            events = (isAct and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.activeEvents) or d.events or {},
                        })
                    end
                end
            end
        end

        if #runPlots == 0 then
            self.graph:ResetData()
            self.graph:Hide()
            local msg = self.curvePanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            msg:SetPoint("CENTER", self.curvePanel, "CENTER", 0, 0)
            self:ApplyFont(msg, "GameFontNormal")
            msg:SetText(L["Dashboard No Curve Data"])
            table.insert(self.liveLabels, msg)
            return
        end

        self.graph:SetWidth(LAYOUT.graphW)
        self.graph:SetHeight(LAYOUT.graphH)
        self.graph:Show()
        self.graph:ResetData()

        if globalMaxY < 1000 then globalMaxY = 1000 end
        local yUpper = globalMaxY * 1.15
        local totalSpanX = math.max(60, globalMaxX)

        self.graph:SetXAxis(0, totalSpanX)
        self.graph:SetYAxis(0, yUpper)

        local yInterval
        if yUpper <= 2000 then yInterval = 500
        elseif yUpper <= 5000 then yInterval = 1000
        elseif yUpper <= 10000 then yInterval = 2000
        elseif yUpper <= 25000 then yInterval = 5000
        elseif yUpper <= 50000 then yInterval = 10000
        elseif yUpper <= 100000 then yInterval = 20000
        else yInterval = 50000 end

        local xInterval
        if totalSpanX <= 300 then xInterval = 60
        elseif totalSpanX <= 900 then xInterval = 180
        elseif totalSpanX <= 1800 then xInterval = 300
        elseif totalSpanX <= 3600 then xInterval = 600
        elseif totalSpanX <= 7200 then xInterval = 1200
        else xInterval = 3600 end

        self.graph:SetGridSpacing(xInterval, yInterval)

        local canvasW, canvasH = self.graph:GetWidth(), self.graph:GetHeight()
        local parentFrame = self.graph.TextFrame or self.graph

        for _, plot in ipairs(runPlots) do
            local run = plot.run
            local col = run.color
            local epsilon = 0.04
            local compressed = self:CompressSnapshots(plot.cleanList, epsilon, totalSpanX, yUpper)
            if not compressed or #compressed < 2 then
                compressed = plot.cleanList
            end

            local seriesData = {}
            for _, pt in ipairs(compressed) do
                table.insert(seriesData, { pt.t or 0, pt.xph or 0 })
            end

            self.graph:AddFilledDataSeries(seriesData, col.fill)
            self.graph:AddDataSeries(seriesData, col.line)

            for _, pt in ipairs(compressed) do
                local normX = (pt.t or 0) / totalSpanX
                local normY = (pt.xph or 0) / yUpper
                normX = math.max(0, math.min(1, normX))
                normY = math.max(0, math.min(1, normY))

                local x = normX * canvasW
                local y = normY * canvasH

                local dot = self:AcquireDot(parentFrame)
                dot:ClearAllPoints()
                dot:SetPoint("CENTER", self.graph, "BOTTOMLEFT", x, y)
                dot.tex:SetVertexColor(col.dot[1], col.dot[2], col.dot[3], col.dot[4])

                local rIndex = run.index
                local cKey = run.charKey
                dot:SetScript("OnEnter", function(dotFrame)
                    XToLevel.Visualizer:ShowVertexTooltip(dotFrame, pt, cKey, rIndex)
                end)
                dot:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
            end

            
            local questClusters = self:ClusterQuestEvents(plot.events)
            for _, qCluster in ipairs(questClusters) do
                local normX = (qCluster.t or 0) / totalSpanX
                normX = math.max(0, math.min(1, normX))
                local x = normX * canvasW

                local yVal = self:GetCurveYAtTime(compressed, qCluster.t or 0)
                local normY = yVal / yUpper
                normY = math.max(0, math.min(1, normY))
                local y = normY * canvasH

                local poi = self:AcquirePoiDot(parentFrame)
                poi:ClearAllPoints()
                poi:SetPoint("CENTER", self.graph, "BOTTOMLEFT", x, y)

                local cCluster = qCluster
                local cRun = run
                local cPace = yVal
                poi:SetScript("OnEnter", function(poiFrame)
                    XToLevel.Visualizer:ShowQuestPoiTooltip(poiFrame, cCluster, cRun, cPace)
                end)
                poi:SetScript("OnLeave", function()
                    if GameTooltip.Hide then GameTooltip:Hide() end
                end)
            end
        end

        self.graph:RefreshGraph()

        local legendX = 60
        for _, plot in ipairs(runPlots) do
            local run = plot.run
            local col = run.color
            local legLabel = self.graph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            legLabel:SetPoint("TOPLEFT", self.graph, "TOPLEFT", legendX, -8)
            self:ApplyFont(legLabel, "GameFontHighlightSmall")
            legLabel:SetTextColor(col.color[1], col.color[2], col.color[3], 0.95)
            legLabel:SetText(string.format(L["Dashboard Legend Peak"], run.index, run.name, XToLevel.Lib:NumberFormat(math.floor(plot.peakXph))))
            table.insert(self.liveLabels, legLabel)
            local strW = (legLabel.GetStringWidth and legLabel:GetStringWidth()) or 140
            if strW <= 0 then strW = 140 end
            legendX = legendX + strW + 16
        end

        local bottomLabel = self.graph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        bottomLabel:SetPoint("BOTTOMLEFT", self.graph, "BOTTOMLEFT", 8, 8)
        self:ApplyFont(bottomLabel, "GameFontHighlightSmall")
        bottomLabel:SetTextColor(0.7, 0.7, 0.7, 0.8)
        bottomLabel:SetText(L["Dashboard Curve Start"])
        table.insert(self.liveLabels, bottomLabel)

        local rightLabel = self.graph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rightLabel:SetPoint("BOTTOMRIGHT", self.graph, "BOTTOMRIGHT", -8, 8)
        self:ApplyFont(rightLabel, "GameFontHighlightSmall")
        rightLabel:SetTextColor(0.7, 0.7, 0.7, 0.8)
        rightLabel:SetText(L["Dashboard Curve Max"] .. XToLevel.Lib:TimeFormat(totalSpanX))
        table.insert(self.liveLabels, rightLabel)

    elseif self.activeTab == 3 then
        
        self.zonesPanel:Show()
        local pool = AcquirePanelPool(self, "zonesPool", self.zonesContent)
        local yPos = -5

        for _, run in ipairs(charRuns) do
            local d = run.data
            local col = run.color
            if d then
                local cardTitle = string.format(L["Dashboard Card Quests"], col.hex, run.index, run.name)
                local card1, nextY = CreateCard(pool, yPos, 90, cardTitle, col.color)
                yPos = nextY

                local primZone = d.primaryZone or L["Dashboard Unknown Zone"]
                AddCardRow(pool, card1, -24, L["Dashboard Row Primary Zone"], primZone, nil, { 1.0, 0.82, 0.0, 1 })

                local questsDone = d.questsCount or d.totalQuests or 0
                AddCardRow(pool, card1, -40, L["Dashboard Row Quests Completed"], string.format(L["Dashboard Quests Count"], questsDone), nil, { 1, 1, 1, 1 })

                local burstStr = (d.maxBurstXP and d.maxBurstXP > 0) and string.format(L["Dashboard Burst Value"], XToLevel.Lib:NumberFormat(d.maxBurstXP)) or L["Dashboard Row None Recorded"]
                AddCardRow(pool, card1, -56, L["Dashboard Row Peak Burst"], burstStr, nil, { 0.2, 0.9, 0.2, 1 })

                local totalEarned = (d.questsXP or 0) + (d.killsXP or 0)
                local qRatioPct = (totalEarned > 0) and math.floor(((d.questsXP or 0) / totalEarned) * 100) or 0
                local ratioStr = string.format(L["Dashboard XP Split Ratio"], qRatioPct, 100 - qRatioPct)
                AddCardRow(pool, card1, -72, L["Dashboard Row XP Split"], ratioStr, nil, { 0.5, 0.8, 1.0, 1 })

                
                
                
                
                
                
                local zoneList = {}
                local totalZoneXP = 0
                if d.zones then
                    for zName, zData in pairs(d.zones) do
                        if type(zData) == "table" then
                            local zxp = zData.xp or 0
                            totalZoneXP = totalZoneXP + zxp
                            table.insert(zoneList, {
                                name = zName,
                                time = zData.time or 0,
                                xp = zxp,
                                deaths = zData.deaths or 0,
                                order = zData.order,
                            })
                        end
                    end
                    table.sort(zoneList, function(a, b)
                        local aOrd = type(a.order) == "number"
                        local bOrd = type(b.order) == "number"
                        if aOrd and bOrd then
                            if a.order ~= b.order then return a.order < b.order end
                        elseif aOrd ~= bOrd then
                            return aOrd
                        end
                        if a.time ~= b.time then return a.time > b.time end
                        return tostring(a.name) < tostring(b.name)
                    end)
                end

                local totalT = d.activeTime or d.totalTime or 1
                if totalT < 1 then totalT = 1 end

                local tableHeight = 40 + math.max(1, #zoneList) * 26
                local cardTitle2 = string.format(L["Dashboard Card Zones"], col.hex, run.index, run.name)
                local card2, nextY2 = CreateCard(pool, yPos, tableHeight, cardTitle2, col.color)
                yPos = nextY2

                
                
                local timeColX  = math.floor(LAYOUT.cardW * 0.36)
                local deathColX = math.floor(LAYOUT.cardW * 0.62)
                local hZone = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hZone:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, -22)
                hZone:SetText(L["Dashboard Col Zone"])

                local hTime = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hTime:SetPoint("TOPLEFT", card2, "TOPLEFT", timeColX, -22)
                hTime:SetText(L["Dashboard Col Time"])

                local hDeaths = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hDeaths:SetPoint("TOPLEFT", card2, "TOPLEFT", deathColX, -22)
                hDeaths:SetText(L["Dashboard Col Deaths"])

                local hXP = pool:GetString("GameFontNormalSmall", { 0.7, 0.7, 0.7, 1 })
                hXP:SetPoint("TOPRIGHT", card2, "TOPLEFT", LAYOUT.cardW - 10, -22)
                hXP:SetText(L["Dashboard Col XP"])

                local rowY = -40
                if #zoneList == 0 then
                    local emptyMsg = pool:GetString("GameFontHighlightSmall", { 0.6, 0.6, 0.6, 1 })
                    emptyMsg:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, rowY)
                    emptyMsg:SetText(L["Dashboard No Zone Data"])
                else
                    for _, z in ipairs(zoneList) do
                        local zPct = math.floor((z.time / totalT) * 100)
                        
                        
                        local hasDeaths = (z.deaths or 0) > 0
                        local nameColor = hasDeaths and { 1.0, 0.33, 0.33, 1 } or { 1, 1, 1, 1 }

                        local zFs = pool:GetString("GameFontHighlightSmall", nameColor)
                        zFs:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, rowY)
                        zFs:SetText(tostring(z.name))

                        local tFs = pool:GetString("GameFontHighlightSmall", { 0.3, 0.8, 0.3, 1 })
                        tFs:SetPoint("TOPLEFT", card2, "TOPLEFT", timeColX, rowY)
                        tFs:SetText(string.format("%s (%d%%)", XToLevel.Lib:TimeFormat(z.time), zPct))

                        
                        
                        local dFs = pool:GetString("GameFontHighlightSmall",
                            hasDeaths and { 1.0, 0.33, 0.33, 1 } or { 0.45, 0.45, 0.45, 1 })
                        dFs:SetPoint("TOPLEFT", card2, "TOPLEFT", deathColX, rowY)
                        dFs:SetText(hasDeaths and tostring(z.deaths) or "-")

                        local xpFs = pool:GetString("GameFontHighlightSmall", { 1.0, 0.82, 0.0, 1 })
                        xpFs:SetPoint("TOPRIGHT", card2, "TOPLEFT", LAYOUT.cardW - 10, rowY)
                        local xpPct = (totalZoneXP > 0) and math.floor((z.xp / totalZoneXP) * 100) or 0
                        xpFs:SetText(string.format(L["Dashboard XP With Pct"],
                            XToLevel.Lib:NumberFormat(z.xp), xpPct))

                        rowY = rowY - 26
                    end
                end
            end
        end

        pool:Flush()
        self.zonesContent:SetHeight(math.abs(yPos) + 15)

    elseif self.activeTab == 4 then
        
        self.dangerPanel:Show()
        local pool = AcquirePanelPool(self, "dangerPool", self.dangerContent)
        local yPos = -5

        for _, run in ipairs(charRuns) do
            local d = run.data
            local col = run.color
            if d then
                local deaths = d.deaths or {}
                local deathCount = #deaths
                local lowestHp = d.lowestHpPct or 100
                local lowestZone = (d.lowestHpDetails and d.lowestHpDetails.zone) or (d.lowestHpSubzone ~= "" and d.lowestHpSubzone) or L["Dashboard Combat Zone"]

                if deathCount == 0 then
                    local bannerBg = pool:GetTexture("BACKGROUND", { 0.04, 0.12, 0.06, 0.85 })
                    bannerBg:SetSize(LAYOUT.cardW, 68)
                    bannerBg:SetPoint("TOPLEFT", pool.frame, "TOPLEFT", 0, yPos)

                    local bannerAccent = pool:GetTexture("BORDER", col.color)
                    bannerAccent:SetSize(LAYOUT.cardW, 2)
                    bannerAccent:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 0, 0)

                    local title = pool:GetString("GameFontNormal", { 0.2, 0.9, 0.3, 1 })
                    title:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -8)
                    title:SetText(string.format("%s[%d] %s|r" .. L["Dashboard Flawless Banner"], col.hex, run.index, run.name))

                    local line1 = pool:GetString("GameFontHighlightSmall", { 0.9, 0.9, 0.9, 1 })
                    line1:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -26)
                    line1:SetText(L["Dashboard No Deaths"])

                    local lowestStr = (lowestHp < 100)
                        and string.format(L["Dashboard Closest Call"], lowestHp, lowestZone)
                        or L["Dashboard Safe Margins"]
                    local line2 = pool:GetString("GameFontHighlightSmall", { 0.7, 0.7, 0.7, 1 })
                    line2:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -44)
                    line2:SetText(lowestStr)

                    yPos = yPos - 76
                else
                    local bannerBg = pool:GetTexture("BACKGROUND", { 0.16, 0.04, 0.04, 0.85 })
                    bannerBg:SetSize(LAYOUT.cardW, 75)
                    bannerBg:SetPoint("TOPLEFT", pool.frame, "TOPLEFT", 0, yPos)

                    local bannerAccent = pool:GetTexture("BORDER", { 0.9, 0.2, 0.2, 1.0 })
                    bannerAccent:SetSize(LAYOUT.cardW, 2)
                    bannerAccent:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 0, 0)

                    local title = pool:GetString("GameFontNormal", { 1.0, 0.25, 0.25, 1 })
                    title:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -8)
                    title:SetText(string.format("%s[%d] %s|r" .. L["Dashboard Casualty Banner"], col.hex, run.index, run.name, deathCount))

                    local mapStatus = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.enabled)
                    local mapStatusFs = pool:GetString("GameFontHighlightSmall", { 0.6, 0.8, 1.0, 1 })
                    mapStatusFs:SetPoint("TOPRIGHT", bannerBg, "TOPRIGHT", -10, -8)
                    mapStatusFs:SetText(string.format("|cFF888888" .. L["Dashboard Map Marks"] .. "|r", mapStatus and ("|cFF00FF00" .. L["Dashboard On"] .. "|r") or ("|cFFFF3333" .. L["Dashboard Off"] .. "|r")))

                    local line1 = pool:GetString("GameFontHighlightSmall", { 0.9, 0.9, 0.9, 1 })
                    line1:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -28)
                    line1:SetText(string.format(L["Dashboard Row Ghost Walk Lost"], XToLevel.Lib:TimeFormat(d.corpseWalkTime or 0)))

                    local line2 = pool:GetString("GameFontHighlightSmall", { 0.7, 0.7, 0.7, 1 })
                    line2:SetPoint("TOPLEFT", bannerBg, "TOPLEFT", 10, -46)
                    line2:SetText(string.format(L["Dashboard Row Lowest HP"], lowestHp, lowestZone))

                    yPos = yPos - 83

                    for idx, death in ipairs(deaths) do
                        local cardTitle = string.format(L["Dashboard Card Incident"], col.hex, run.index, run.name, idx, XToLevel.Lib:TimeFormat(death.timeIntoLevel or 0))
                        local card, nextY = CreateCard(pool, yPos, 80, cardTitle, { 0.9, 0.3, 0.3, 0.8 })
                        yPos = nextY

                        local coordStr = ""
                        if type(death.coords) == "table" and death.coords.x and death.coords.y then
                            coordStr = string.format(" |cFF888888(%.1f, %.1f)|r", death.coords.x, death.coords.y)
                        elseif type(death.coords) == "string" and death.coords ~= "" then
                            coordStr = " |cFF888888(" .. death.coords .. ")|r"
                        end
                        local locStr = string.format(L["Dashboard Row Location"], death.subzone or death.zone or L["Dashboard Unknown Area"], coordStr)
                        local locFs = pool:GetString("GameFontHighlightSmall", { 0.8, 0.8, 0.8, 1 })
                        locFs:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -24)
                        locFs:SetText(locStr)

                        local causeStr = L["Dashboard Cause Unspecified"]
                        if death.killerName and death.killerName ~= "" then
                            local eliteTag = (death.killerElite and death.killerElite ~= "") and (" " .. death.killerElite) or (death.isElite and L["Dashboard Elite Tag"] or "")
                            local klvl = death.killerLevel
                            local lvlTag = (klvl and tonumber(klvl) and tonumber(klvl) > 0) and string.format(L["Dashboard Lvl Tag"], klvl) or ""
                            causeStr = string.format(L["Dashboard Cause Killer"], death.killerName, lvlTag, eliteTag)
                        elseif death.hazard and death.hazard ~= "" then
                            causeStr = string.format(L["Dashboard Cause Environmental"], death.hazard)
                        end
                        local causeFs = pool:GetString("GameFontHighlightSmall", { 0.8, 0.8, 0.8, 1 })
                        causeFs:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -40)
                        causeFs:SetText(causeStr)

                        
                        
                        
                        local runback = tonumber(death.ghostWalkDuration) or 0
                        local corpseStr
                        if death.durationUnavailable then
                            corpseStr = string.format(L["Dashboard Row Ghost Walk Runback"], L["DM Ghost Walk Unknown"])
                        elseif runback > 0 then
                            corpseStr = string.format(L["Dashboard Row Ghost Walk Runback"], XToLevel.Lib:TimeFormat(runback))
                        else
                            
                            
                            corpseStr = string.format(L["Dashboard Row Ghost Walk Runback"], L["DM Ghost Walk None"])
                        end
                        local corpseFs = pool:GetString("GameFontHighlightSmall", { 0.8, 0.8, 0.8, 1 })
                        corpseFs:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -56)
                        corpseFs:SetText(corpseStr)
                    end
                end
            end
        end

        pool:Flush()
        self.dangerContent:SetHeight(math.abs(yPos) + 15)

    elseif self.activeTab == 5 then
        
        self.timelinePanel:Show()
        self:WipeTimelineRows()
        self.hasPendingTimelineItems = false

        local allEvents = {}
        for _, run in ipairs(charRuns) do
            local d = run.data
            if d and d.events then
                for _, ev in ipairs(d.events) do
                    table.insert(allEvents, {
                        ev = ev,
                        runIndex = run.index,
                        runName = run.name,
                        runColor = run.color,
                        level = d.level or run.charLevel,
                        t = ev.t or 0,
                    })
                end
            end
        end

        if #allEvents == 0 then
            local r = self:AcquireTimelineRow(self.timelineContent)
            r:SetPoint("TOPLEFT", self.timelineContent, "TOPLEFT", 0, -5)
            r.text:SetText(L["Dashboard No Events"])
            self.timelineContent:SetHeight(25)
            return
        end

        table.sort(allEvents, function(a, b)
            return a.t < b.t
        end)

        local yPos = -5
        local rowH = 18

        for _, item in ipairs(allEvents) do
            local r = self:AcquireTimelineRow(self.timelineContent)
            r:SetPoint("TOPLEFT", self.timelineContent, "TOPLEFT", 0, yPos)

            local ev = item.ev
            local timeStr = XToLevel.Lib:TimeFormat(item.t)
            local icon = ""
            if ev.type == "Kill" or ev.type == "Dungeon Kill" then
                icon = "|TInterface\\Icons\\INV_Misc_Bone_Skull_02:14|t "
            elseif ev.type == "Quest" or ev.type == "Quest Accepted" then
                icon = "|TInterface\\Icons\\INV_Misc_Book_08:14|t "
            elseif ev.type == "Tradeskill" then
                icon = "|TInterface\\Icons\\INV_Misc_Hammer_01:14|t "
            elseif ev.type == "Discovery" then
                icon = "|TInterface\\Icons\\Achievement_Zone_ArathiHighlands_01:14|t "
            elseif ev.type == "Death" then
                icon = "|TInterface\\Icons\\Ability_Creature_Cursed_02:14|t "
            elseif ev.type == "Weapon Upgrade" or ev.type == "Equip" then
                icon = "|TInterface\\Icons\\INV_Sword_04:14|t "
            elseif ev.type == "Battleground" then
                icon = "|TInterface\\Icons\\INV_BannerPVP_02:14|t "
            end

            local tag = ""
            if #charRuns > 1 then
                tag = string.format("%s[%d]|r ", item.runColor.hex, item.runIndex)
            end

            local evName = ev.name or (XToLevel.Lib and XToLevel.Lib.ResolveString and XToLevel.Lib:ResolveString(ev.nameId)) or ""
            local cleanName = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(evName)) or evName

            local isItem = (ev.type == "Equip" or ev.type == "Weapon Upgrade" or cleanName:match("^item:") or cleanName:match("^Item%s+%d+"))
            local itemLink = nil
            if isItem and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
                local resLink, resName, isPending = XToLevel.Lib:ResolveItemLink(cleanName)
                if resLink then
                    cleanName = resLink
                    itemLink = resLink
                    if not isPending and (not ev.name or ev.name:match("^item:") or ev.name:match("^Item%s+%d+")) then
                        ev.name = resLink
                    end
                    if isPending then
                        self.hasPendingTimelineItems = true
                    end
                end
            elseif cleanName:find("|Hitem:") then
                itemLink = cleanName:match("(|c%x+|Hitem:.-|h%[.-%]|h|r)") or cleanName:match("(|Hitem:.-|h)")
            end

            
            local isRelevant = (ev.type == "Kill" or ev.type == "Dungeon Kill" or ev.type == "Quest" or ev.type == "Quest Accepted" or ev.type == "Battleground")
            if isRelevant then
                local pLvl = ev.playerLevel or item.level or (type(self.selectedLevel) == "number" and self.selectedLevel)
                if not pLvl or (issecretvalue and issecretvalue(pLvl)) then
                    pcall(function()
                        local lvl = UnitLevel and UnitLevel("player")
                        if not issecretvalue or not issecretvalue(lvl) then
                            pLvl = lvl
                        end
                    end)
                end
                pLvl = pLvl or 1

                local tLvl = ev.targetLevel
                if not tLvl then
                    if (ev.type == "Quest" or ev.type == "Quest Accepted") and XToLevel.questLevelsCache and (not issecretvalue or not issecretvalue(cleanName)) then
                        pcall(function() tLvl = XToLevel.questLevelsCache[cleanName] end)
                    elseif (ev.type == "Kill" or ev.type == "Dungeon Kill") then
                        if XToLevel.mobLevelsCache and (not issecretvalue or not issecretvalue(cleanName)) then
                            pcall(function() tLvl = XToLevel.mobLevelsCache[cleanName] end)
                        end
                        if not tLvl and ev.xp and ev.xp > 0 and XToLevel.Lib and XToLevel.Lib.EstimateMobLevel then
                            tLvl = XToLevel.Lib:EstimateMobLevel(pLvl, ev.xp)
                        end
                    end
                end

                local isCreature = (ev.type == "Kill" or ev.type == "Dungeon Kill")
                if isCreature and tLvl and tLvl > 0 then
                    cleanName = string.format("%s [%d]", cleanName, tLvl)
                end

                if tLvl and XToLevel.Lib and XToLevel.Lib.GetDifficultyColor then
                    local diffColor = XToLevel.Lib:GetDifficultyColor(tLvl, pLvl)
                    if diffColor and diffColor.hex then
                        cleanName = string.format("%s%s|r", diffColor.hex, cleanName)
                    end
                end
            end

            local valStr = (ev.xp and ev.xp > 0) and string.format(L["Dashboard Timeline XP"], XToLevel.Lib:NumberFormat(ev.xp)) or ""
            r.text:SetText(string.format("[%s] %s%s%s: %s%s", timeStr, tag, icon, ev.type, cleanName, valStr))

            r.itemLink = itemLink
            if itemLink then
                r:EnableMouse(true)
                r:SetScript("OnEnter", function(rowFrame)
                    if rowFrame.itemLink and GameTooltip then
                        GameTooltip:SetOwner(rowFrame, "ANCHOR_RIGHT")
                        GameTooltip:SetHyperlink(rowFrame.itemLink)
                        GameTooltip:Show()
                    end
                end)
                r:SetScript("OnLeave", function()
                    if GameTooltip and GameTooltip.Hide then
                        GameTooltip:Hide()
                    end
                end)
                r:SetScript("OnMouseUp", function(rowFrame, button)
                    if rowFrame.itemLink and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
                        ChatEdit_InsertLink(rowFrame.itemLink)
                    end
                end)
                r:EnableMouseWheel(true)
                r:SetScript("OnMouseWheel", function(rowFrame, delta)
                    local scroll = XToLevel.Visualizer and XToLevel.Visualizer.timelineScroll
                    if scroll and scroll.GetVerticalScroll and scroll.SetVerticalScroll then
                        local cur = scroll:GetVerticalScroll()
                        local maxS = (scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()) or 0
                        local nextS = math.max(0, math.min(maxS, cur - (delta * 20)))
                        scroll:SetVerticalScroll(nextS)
                    end
                end)
            else
                r.itemLink = nil
                r:EnableMouse(false)
                r:SetScript("OnEnter", nil)
                r:SetScript("OnLeave", nil)
                r:SetScript("OnMouseUp", nil)
                r:SetScript("OnMouseWheel", nil)
            end

            yPos = yPos - rowH
        end

        self.timelineContent:SetHeight(math.abs(yPos) + 15)

    elseif self.activeTab == 6 then
        
        self.recordsPanel:Show()
        local pool = AcquirePanelPool(self, "recordsPool", self.recordsContent)
        local yPos = -5

        local filterClass = self.recordsClassFilter or "ALL"
        local filterLabel = (filterClass == "ALL") and L["Dashboard Records Filter All"] or filterClass

        
        local card1, nextY1 = CreateCard(pool, yPos, 50, L["Dashboard Card Records Title"], { 1.0, 0.82, 0.0, 0.9 })
        yPos = nextY1

        local subFs = pool:GetString("GameFontHighlightSmall", { 0.75, 0.75, 0.75, 1 })
        subFs:SetPoint("TOPLEFT", card1, "TOPLEFT", 10, -26)
        subFs:SetText(L["Dashboard Records Subtitle"])

        if self.recordsFilterBtn then
            self.recordsFilterBtn:ClearAllPoints()
            self.recordsFilterBtn:SetPoint("TOPRIGHT", card1, "TOPRIGHT", -10, -22)
            self.recordsFilterBtn:SetText(string.format(L["Dashboard Records Filter"], filterLabel))
            self.recordsFilterBtn:Show()
        end

        
        local records = self:BuildRecords(filterClass)
        local sortedLevels = {}
        for lvlNum in pairs(records) do
            table.insert(sortedLevels, lvlNum)
        end
        table.sort(sortedLevels)

        if #sortedLevels == 0 then
            local emptyCard, nextYEmpty = CreateCard(pool, yPos, 45, "", { 0.3, 0.3, 0.3, 0.5 })
            local noRecFs = pool:GetString("GameFontHighlightSmall", { 0.7, 0.7, 0.7, 1 })
            noRecFs:SetPoint("CENTER", emptyCard, "CENTER", 0, 0)
            noRecFs:SetText(L["Dashboard Records None"])
            yPos = nextYEmpty
        else
            
            local cW = LAYOUT.cardW
            local col1W = 75
            local col2W = 95
            local col3W = math.floor(cW * 0.38)
            local col4X = col1W + col2W + col3W + 15
            local col4W = math.max(60, cW - col4X - 10)

            local cols = {
                { x = 10,                  w = col1W, align = "LEFT" },
                { x = 10 + col1W,          w = col2W, align = "LEFT" },
                { x = 10 + col1W + col2W,  w = col3W, align = "LEFT" },
                { x = col4X,               w = col4W, align = "RIGHT" },
            }

            local rowH = 18
            local tableH = 34 + (#sortedLevels * rowH)
            local card2, nextY2 = CreateCard(pool, yPos, tableH, string.format("%s (%d)", L["Dashboard Tab Records"], #sortedLevels), { 0.2, 0.7, 1.0, 0.9 })
            yPos = nextY2

            
            local hdrTexts = { L["Dashboard Col Level"], L["Dashboard Col BestTime"], L["Dashboard Character"], L["Dashboard Col Details"] }
            local curY = -20
            for ci, colDef in ipairs(cols) do
                local hdrFs = pool:GetString("GameFontHighlightSmall", { 1.0, 0.82, 0.0, 1 })
                hdrFs:SetPoint("TOPLEFT", card2, "TOPLEFT", colDef.x, curY)
                if hdrFs.SetWidth then hdrFs:SetWidth(colDef.w) end
                hdrFs:SetJustifyH(colDef.align)
                hdrFs:SetText(hdrTexts[ci])
            end

            local sep = pool:GetTexture("ARTWORK", { 0.3, 0.3, 0.3, 0.5 })
            sep:SetSize(LAYOUT.barW, 1)
            sep:SetPoint("TOPLEFT", card2, "TOPLEFT", 10, curY - 12)

            curY = curY - 16

            for rIdx, lvl in ipairs(sortedLevels) do
                local rec = records[lvl]
                if rIdx % 2 == 0 then
                    local rowBg = pool:GetTexture("BACKGROUND", { 0.1, 0.12, 0.15, 0.4 })
                    rowBg:SetSize(cW - 12, rowH)
                    rowBg:SetPoint("TOPLEFT", card2, "TOPLEFT", 6, curY + 2)
                end

                
                local lvlFs = pool:GetString("GameFontHighlightSmall", { 0.9, 0.9, 0.9, 1 })
                lvlFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[1].x, curY)
                lvlFs:SetJustifyH("LEFT")
                lvlFs:SetText(string.format("Level %d", lvl))

                
                local timeFs = pool:GetString("GameFontHighlightSmall", { 1.0, 0.82, 0.0, 1 })
                timeFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[2].x, curY)
                timeFs:SetJustifyH("LEFT")
                timeFs:SetText(XToLevel.Lib:TimeFormat(rec.time))

                
                local charFs = pool:GetString("GameFontHighlightSmall", { 1, 1, 1, 1 })
                charFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[3].x, curY)
                if charFs.SetWidth then charFs:SetWidth(cols[3].w) end
                charFs:SetJustifyH("LEFT")
                charFs:SetWordWrap(false)

                local runPrefix = ""
                local selIdx = self:GetCharacterSelectionIndex(rec.charKey)
                if selIdx and COMPARE_COLORS[selIdx] then
                    runPrefix = string.format("%s[%d]|r ", COMPARE_COLORS[selIdx].hex, selIdx)
                end
                local classHex = XToLevel.Lib:GetClassColorHex(rec.charClass)
                charFs:SetText(string.format("%s%s%s|r", runPrefix, classHex, rec.charName))

                
                local detailsFs = pool:GetString("GameFontHighlightSmall", { 0.6, 0.6, 0.6, 1 })
                detailsFs:SetPoint("TOPLEFT", card2, "TOPLEFT", cols[4].x, curY)
                if detailsFs.SetWidth then detailsFs:SetWidth(cols[4].w) end
                detailsFs:SetJustifyH("RIGHT")
                detailsFs:SetWordWrap(false)
                local realmText = (rec.charRealm and rec.charRealm ~= "") and rec.charRealm or rec.charClass
                detailsFs:SetText(realmText)

                curY = curY - rowH
            end
        end

        pool:Flush()
        self.recordsContent:SetHeight(math.abs(yPos) + 20)
    end
    if pTime then XToLevel:ProfileStop("Visualizer:RenderDetails", pTime) end
end

function XToLevel.Visualizer:ShowLevelContextMenu(anchorFrame, lvl)
    local isCurrActive = (lvl == "Active")
    local selectedKey = self:GetSelectedCharacterKey()

    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(anchorFrame, function(owner, rootDescription)
            if isCurrActive then
                rootDescription:CreateTitle(L["Dashboard Active Level Title"])
                rootDescription:CreateButton(
                    "|cFFFF5555" .. L["Dashboard Reset Active Level"] .. "|r",
                    function()
                        self:PromptResetActiveLevel()
                    end
                )
            else
                rootDescription:CreateTitle(string.format(L["Dashboard Level Title"], tostring(lvl)))
                rootDescription:CreateButton(
                    string.format(L["Export Level Option"] or "Export Level %s", tostring(lvl)),
                    function()
                        if XToLevel.ImportExport then
                            XToLevel.ImportExport:OpenExportDialog("LEVELS", selectedKey, { [lvl] = true })
                        end
                    end
                )
                rootDescription:CreateButton(
                    string.format(L["Export Level Ghost Option"] or "Export Level %s (Ghost Run)", tostring(lvl)),
                    function()
                        if XToLevel.ImportExport then
                            XToLevel.ImportExport:OpenExportDialog("GHOST", selectedKey, { [lvl] = true })
                        end
                    end
                )
                rootDescription:CreateButton(
                    "|cFFFF5555" .. string.format(L["Dashboard Delete Level Option"], tostring(lvl)) .. "|r",
                    function()
                        self:PromptDeleteLevel(lvl, selectedKey)
                    end
                )
            end
        end)
        return
    end

    if not self.contextMenuFrame and CreateFrame then
        self.contextMenuFrame = CreateFrame("Frame", "XToLevel_VisualizerLevelMenu", UIParent, "UIDropDownMenuTemplate")
    end

    local menu = {}
    if isCurrActive then
        table.insert(menu, {
            text = L["Dashboard Active Level Title"],
            isTitle = true,
            notCheckable = true,
        })
        table.insert(menu, {
            text = "|cFFFF5555" .. L["Dashboard Reset Active Level"] .. "|r",
            notCheckable = true,
            func = function()
                self:PromptResetActiveLevel()
            end,
        })
    else
        table.insert(menu, {
            text = string.format(L["Dashboard Level Title"], tostring(lvl)),
            isTitle = true,
            notCheckable = true,
        })
        table.insert(menu, {
            text = string.format(L["Export Level Option"] or "Export Level %s", tostring(lvl)),
            notCheckable = true,
            func = function()
                if XToLevel.ImportExport then
                    XToLevel.ImportExport:OpenExportDialog("LEVELS", selectedKey, { [lvl] = true })
                end
            end,
        })
        table.insert(menu, {
            text = string.format(L["Export Level Ghost Option"] or "Export Level %s (Ghost Run)", tostring(lvl)),
            notCheckable = true,
            func = function()
                if XToLevel.ImportExport then
                    XToLevel.ImportExport:OpenExportDialog("GHOST", selectedKey, { [lvl] = true })
                end
            end,
        })
        table.insert(menu, {
            text = "|cFFFF5555" .. string.format(L["Dashboard Delete Level Option"], tostring(lvl)) .. "|r",
            notCheckable = true,
            func = function()
                self:PromptDeleteLevel(lvl, selectedKey)
            end,
        })
    end

    if EasyMenu and self.contextMenuFrame then
        EasyMenu(menu, self.contextMenuFrame, "cursor", 0, 0, "MENU", 2)
    elseif UIDropDownMenu_Initialize and self.contextMenuFrame then
        UIDropDownMenu_Initialize(self.contextMenuFrame, function(frame, level)
            for _, item in ipairs(menu) do
                UIDropDownMenu_AddButton(item, level)
            end
        end, "MENU")
        ToggleDropDownMenu(1, nil, self.contextMenuFrame, anchorFrame, 0, 0)
    else
        if isCurrActive then
            self:PromptResetActiveLevel()
        else
            self:PromptDeleteLevel(lvl, selectedKey)
        end
    end
end

function XToLevel.Visualizer:PromptDeleteLevel(lvl, charKey)
    local targetKey = charKey or self:GetSelectedCharacterKey()
    local charName = self:GetCharacterDisplayName(targetKey)
    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs["XTOLEVEL_CONFIRM_DELETE_LEVEL"] = {
            text = string.format(L["Dashboard Delete Level Confirm"], tostring(lvl), charName),
            button1 = YES or L["Yes"],
            button2 = NO or L["No"],
            OnAccept = function()
                self:DeleteLevelData(lvl, targetKey)
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
        StaticPopup_Show("XTOLEVEL_CONFIRM_DELETE_LEVEL")
    else
        self:DeleteLevelData(lvl, targetKey)
    end
end

function XToLevel.Visualizer:DeleteLevelData(lvl, charKey)
    if type(lvl) ~= "number" then return end
    local targetKey = charKey or self:GetSelectedCharacterKey()
    local currentKey = self:GetCurrentCharacterKey()
    local isCurrent = (targetKey == currentKey)
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)

    if svChar and svChar[targetKey] and svChar[targetKey].data and svChar[targetKey].data.levelHistory then
        svChar[targetKey].data.levelHistory[lvl] = nil
    end

    if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
        XToLevel.db.char.data.levelHistory[lvl] = nil
    end

    
    if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
        XToLevel.db.char.data.donorImportCompleted = nil
        XToLevel.db.char.data.donorImportDeclined = nil
    end
    if svChar and svChar[targetKey] and svChar[targetKey].data then
        svChar[targetKey].data.donorImportCompleted = nil
        svChar[targetKey].data.donorImportDeclined = nil
    end

    
    self.sidebarLevelCache = nil

    
    if self.selectedLevel == lvl then
        local levels, hasCurrentActive = self:GetSidebarLevelData()
        if hasCurrentActive and isCurrent then
            self.selectedLevel = "Active"
        elseif levels and #levels > 0 then
            self.selectedLevel = levels[1]
        else
            self.selectedLevel = nil
        end
    end

    self:UpdateCharSelectButton()
    if self.charDropdown and self.charDropdown:IsShown() then
        self:RefreshCharDropdown()
    end
    if self.frame and self.frame:IsShown() then
        self:Render()
    end
    if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then
        XToLevel.DeathMarks:RefreshMap()
    end
end

function XToLevel.Visualizer:PromptResetActiveLevel()
    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs["XTOLEVEL_CONFIRM_RESET_ACTIVE"] = {
            text = L["Dashboard Reset Active Confirm"],
            button1 = YES or L["Yes"],
            button2 = NO or L["No"],
            OnAccept = function()
                self:ResetActiveLevelData()
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
        StaticPopup_Show("XTOLEVEL_CONFIRM_RESET_ACTIVE")
    else
        self:ResetActiveLevelData()
    end
end

function XToLevel.Visualizer:ResetActiveLevelData()
    if XToLevel.Player and XToLevel.Player.ResetLevelData then
        XToLevel.Player:ResetLevelData()
    end
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.timer then
        XToLevel.db.char.data.timer.activeSnapshots = {}
        XToLevel.db.char.data.timer.activeEvents = {}
    end
    self.sidebarLevelCache = nil
    if self.frame and self.frame:IsShown() then
        self:Render()
    end
end

function XToLevel.Visualizer:PromptPurgeCharacter(charKey)
    local targetKey = charKey or self:GetSelectedCharacterKey()
    local charName = self:GetCharacterDisplayName(targetKey)
    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs["XTOLEVEL_CONFIRM_PURGE_CHAR"] = {
            text = string.format(L["Dashboard Purge Char Confirm"], charName),
            button1 = YES or L["Yes"],
            button2 = NO or L["No"],
            OnAccept = function()
                self:PurgeCharacterData(targetKey)
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
        StaticPopup_Show("XTOLEVEL_CONFIRM_PURGE_CHAR")
    else
        self:PurgeCharacterData(targetKey)
    end
end

function XToLevel.Visualizer:PurgeCharacterData(charKey)
    local targetKey = charKey or self:GetSelectedCharacterKey()
    local currentKey = self:GetCurrentCharacterKey()
    local isCurrent = (targetKey == currentKey)
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)

    if isCurrent then
        if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
            XToLevel.db.char.data.levelHistory = {}
            if XToLevel.db.char.data.timer then
                XToLevel.db.char.data.timer.activeSnapshots = {}
                XToLevel.db.char.data.timer.activeEvents = {}
            end
            XToLevel.db.char.data.donorImportCompleted = nil
            XToLevel.db.char.data.donorImportDeclined = nil
        end
        if svChar and svChar[targetKey] and svChar[targetKey].data then
            svChar[targetKey].data.levelHistory = {}
            svChar[targetKey].data.donorImportCompleted = nil
            svChar[targetKey].data.donorImportDeclined = nil
        end
        if XToLevel.Player and XToLevel.Player.ResetLevelData then
            XToLevel.Player:ResetLevelData()
        end
        self.selectedLevel = "Active"
    else
        if svChar then
            svChar[targetKey] = nil
        end
        if _G["XToLevelFDB"] and _G["XToLevelFDB"].char then
            _G["XToLevelFDB"].char[targetKey] = nil
        end
        if _G["XToLevelFDB"] and _G["XToLevelFDB"].profileKeys then
            _G["XToLevelFDB"].profileKeys[targetKey] = nil
        end
        self:SelectSingleCharacter(currentKey)
        self.selectedLevel = "Active"
    end

    if self.selectedCharacters then
        for i = #self.selectedCharacters, 1, -1 do
            if self.selectedCharacters[i] == targetKey then
                table.remove(self.selectedCharacters, i)
            end
        end
        if #self.selectedCharacters == 0 then
            self.selectedCharacters = { currentKey }
        end
    end

    self.sidebarLevelCache = nil
    self:UpdateCharSelectButton()
    if self.charDropdown and self.charDropdown:IsShown() then
        self:RefreshCharDropdown()
    end
    if self.frame and self.frame:IsShown() then
        self:Render()
    end
    if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then
        XToLevel.DeathMarks:RefreshMap()
    end
end
