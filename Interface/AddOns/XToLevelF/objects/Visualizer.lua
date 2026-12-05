local addonName, ns = ...
ns = ns or (XToLevel and XToLevel._ns) or {}
local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end,
})
local LT = ns.LT or function(k, fb) return fb or k end
local Compat = ns.Compat or (XToLevel and XToLevel.Compat)

local function Wipe(t)
    if Compat and Compat.Wipe then return Compat.Wipe(t) end
    if wipe then return wipe(t) elseif table.wipe then return table.wipe(t) end
    for k in pairs(t) do t[k] = nil end
    return t
end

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
    recordsPanel = nil,
    recordsScroll = nil,
    recordsContent = nil,
    recordsFilterBtn = nil,
    recordsRacePbBtn = nil,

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
    liveLabels = {},
    liveLabelPool = {},
    decompressedCache = setmetatable({}, { __mode = "k" }),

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

    
    filterPlaystyle = 1, 
    filterSource = 1,    

    
    fontSizeBtn = nil,
    FONT_PRESETS = {
        [1] = { nameKey = "Dashboard Small",  delta = 0 },
        [2] = { nameKey = "Dashboard Normal", delta = 2 },
        [3] = { nameKey = "Dashboard Large",  delta = 3 },
    },
}

local VZ = XToLevel.Visualizer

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
VZ.LAYOUT = LAYOUT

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
VZ.COMPARE_COLORS = COMPARE_COLORS

local function GetClassColorHex(classKey)
    if XToLevel.Lib and XToLevel.Lib.GetClassColorHex then
        return XToLevel.Lib:GetClassColorHex(classKey):gsub("|r$", "")
    end
    return "|cFFFFFFFF"
end

function XToLevel.Visualizer:GetFontSizePreset()
    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.visualizer and XToLevel.db.profile.visualizer.fontSize
    if not p or p < 1 or p > 3 then p = 2 end
    return p
end

function XToLevel.Visualizer:GetFontSizeLabel()
    local preset = self.FONT_PRESETS[self:GetFontSizePreset()]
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
        local fStyles = { L["Dashboard Style All"], L["Dashboard Style Solo"], L["Dashboard Style Group"] }
        self.btnStyle:SetText(string.format(L["Dashboard Filter Style Format"], fStyles[self.filterPlaystyle or 1] or fStyles[1]))
    end
    if self.btnSource then
        local fSources = { L["Dashboard Source All"], L["Dashboard Source Quests"], L["Dashboard Source Dungeons"], L["Dashboard Source Grinding"] }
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
    local nextPreset = self:GetFontSizePreset() + 1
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

    if self.charSelectBtn then self.charSelectBtn:SetWidth(LAYOUT.leftW) end
    if self.btnStyle and self.btnSource then
        local filterBtnW = math.floor((LAYOUT.leftW - 8) / 2)
        self.btnStyle:SetWidth(filterBtnW)
        self.btnSource:SetWidth(filterBtnW)
    end
    if self.sidebarScroll then self.sidebarScroll:SetSize(LAYOUT.leftW, LAYOUT.sidebarH) end
    if self.sidebarContent then self.sidebarContent:SetWidth(LAYOUT.leftW - 10) end
    if self.charDropdown then
        self.charDropdown:SetWidth(LAYOUT.leftW)
        if self.charDropdown.content then self.charDropdown.content:SetWidth(LAYOUT.leftW - 30) end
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

    if self.tabButtons and #self.tabButtons > 0 then
        local gap = 4
        local margin = 6
        local availW = math.max(300, LAYOUT.rightW - (margin * 2) - (gap * (#self.tabButtons - 1)))
        local totalBase = 0
        for _, btn in ipairs(self.tabButtons) do totalBase = totalBase + (btn.baseWidth or 80) end
        local scale = (totalBase > 0) and math.min(1.15, availW / totalBase) or 1
        local prevBtn = nil
        for _, btn in ipairs(self.tabButtons) do
            local bw = math.max(48, math.floor((btn.baseWidth or 80) * scale))
            btn:SetWidth(bw)
            btn:ClearAllPoints()
            if not prevBtn then
                btn:SetPoint("TOPLEFT", self.rightContent, "TOPLEFT", margin, 0)
            else
                btn:SetPoint("LEFT", prevBtn, "RIGHT", gap, 0)
            end
            if btn.activeHighlight then local hw = math.max(10, bw - 8); if btn.activeHighlight.SetWidth then btn.activeHighlight:SetWidth(hw) elseif btn.activeHighlight.SetSize then btn.activeHighlight:SetSize(hw, 2) end end
            prevBtn = btn
        end
    end

    local scrollPanels = {
        { self.overviewPanel, self.overviewScroll, self.overviewContent },
        { self.zonesPanel,    self.zonesScroll,    self.zonesContent },
        { self.dangerPanel,   self.dangerScroll,   self.dangerContent },
        { self.timelinePanel, self.timelineScroll, self.timelineContent },
        { self.recordsPanel,  self.recordsScroll,  self.recordsContent },
    }
    for _, p in ipairs(scrollPanels) do
        if p[1] then p[1]:SetSize(LAYOUT.panelW, LAYOUT.panelH) end
        if p[2] then p[2]:SetSize(LAYOUT.scrollW, LAYOUT.scrollH) end
        if p[3] then p[3]:SetWidth(LAYOUT.contentW) end
    end

    if self.curvePanel then self.curvePanel:SetSize(LAYOUT.panelW, LAYOUT.panelH) end
    if self.graph then
        self.graph:SetWidth(LAYOUT.graphW)
        self.graph:SetHeight(LAYOUT.graphH)
    end
end

local function SkinScrollBar(scrollFrame)
    if not (scrollFrame and scrollFrame.GetName) then return end
    local name = scrollFrame:GetName()
    if not name then return end
    local scrollbar = _G[name .. "ScrollBar"]
    if scrollbar then
        local up = _G[name .. "ScrollBarScrollUpButton"]
        local down = _G[name .. "ScrollBarScrollDownButton"]
        if up then up:Hide(); up:SetScale(0.0001) end
        if down then down:Hide(); down:SetScale(0.0001) end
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

function XToLevel.Visualizer:GetCurrentCharacterKey()
    if XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char then
        local k = XToLevel.db.keys.char
        if k and not k:find("^Unknown") then return k end
    end
    local name = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")) or (UnitName and UnitName("player")) or "Unknown"
    local realm = (GetRealmName and GetRealmName()) or ""
    if realm ~= "" then return name .. " - " .. realm end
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
    local info = (entry and entry.info) or {}

    local name = info.name
    if not name or name == "" then
        name = charKey:match("^(.-)%s*%-%s*(.-)$") or charKey
    end
    if isCurrent then
        local fullName = XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")
        if fullName then name = fullName end
    end
    return name, info.class or "WARRIOR", info.realm or (GetRealmName and GetRealmName()) or "", info.level or 1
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

function XToLevel.Visualizer:EnsureLevelDecompressed(d)
    if not d or type(d) ~= "table" then return nil, nil end
    local raw = d._rawRecord or d
    if raw.isCompressed and raw.dataCompressed then
        self.decompressedCache = self.decompressedCache or setmetatable({}, { __mode = "k" })
        local cached = self.decompressedCache[raw]
        if not cached then
            if self.decompressBanner then self.decompressBanner:Show() end
            local events, snapshots
            if XToLevel.Lib and XToLevel.Lib.DecompressLevelPayload then
                events, snapshots = XToLevel.Lib:DecompressLevelPayload(raw.dataCompressed)
            end
            cached = { events = events or {}, snapshots = snapshots or {} }
            self.decompressedCache[raw] = cached
            if self.decompressBanner then self.decompressBanner:Hide() end
        end
        if d._rawRecord then
            d.events = cached.events
            d.snapshots = cached.snapshots
        end
        return cached.events, cached.snapshots
    end
    return d.events, d.snapshots
end

function XToLevel.Visualizer:GetLevelDataForChar(charKey, lvl)
    if lvl == "Summary" then
        return self:GetRunSummaryForChar(charKey)
    end

    local currentKey = self:GetCurrentCharacterKey()
    local isCurrent = (charKey == currentKey)
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    local charEntry = svChar and svChar[charKey]
    local charData = (isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data) or (charEntry and charEntry.data)

    local currLevel = (UnitLevel and UnitLevel("player")) or 1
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
            pbClassToken = (XToLevel.Player and XToLevel.Player.GetPBClass and XToLevel.Player:GetPBClass()) or nil
            pbEntry = XToLevel.Config:GetPersonalBest(pbClassToken, currLevel)
        end

        return {
            level = currLevel,
            isActive = true,
            totalXP = (XToLevel.Player and XToLevel.Player.maxXP) or 1,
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
            primaryZone = ld and ld.primaryZone or (GetZoneText and GetZoneText()) or "Unknown",
            explorationXP = ld and ld.explorationXP or 0,
            deaths = ld and ld.deaths or {},
            totalDeaths = ld and ld.deaths and #ld.deaths or 0,
            corpseWalkTime = ld and ld.corpseWalkTime or 0,
            lowestHpPct = ld and ld.lowestHpPct or 100,
            lowestHpSubzone = lowestSubzone,
            lowestHpDetails = ld and ld.lowestHpDetails,
            eatingTime = ld and ld.eatingTime or 0,
            drinkingTime = ld and ld.drinkingTime or 0,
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

    if lvl == "Active" then lvl = currLevel end

    if type(lvl) == "number" then
        local function buildArchivedView(rawRec, classHint)
            if type(rawRec) ~= "table" then return rawRec end
            local pbcClass = classHint
                or (isCurrent and XToLevel.Player and XToLevel.Player.GetPBClass and XToLevel.Player:GetPBClass())
                or nil
            local pbE = (XToLevel.Config and XToLevel.Config.GetPersonalBest)
                and XToLevel.Config:GetPersonalBest(pbcClass, lvl) or nil
            local cum = rawRec.cumulativeRuntime or rawRec.cumulativeTime
            local best = pbE and pbE.cumulativeBest
            local isGoldClass = (cum and cum > 0 and best and best > 0 and cum <= best + 1) or false
            local transientKeys = {
                pbCumulative = true,
                pbEstimated = true,
                pbClass = true,
                isGoldClassSplit = true,
            }
            local view = {
                _rawRecord = rawRec,
                pbCumulative = pbE and pbE.cumulativeBest or nil,
                pbEstimated = (pbE and pbE.estimated) == true,
                pbClass = pbcClass,
                estimated = (rawRec.estimated == true),
                isGoldClassSplit = isGoldClass,
            }
            return setmetatable(view, {
                __index = function(_, k)
                    if transientKeys[k] then return nil end
                    return rawRec[k]
                end,
            })
        end

        if charEntry and charEntry.data and charEntry.data.levelHistory and charEntry.data.levelHistory[lvl] then
            return buildArchivedView(charEntry.data.levelHistory[lvl], charEntry.info and charEntry.info.class)
        end
        if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory and XToLevel.db.char.data.levelHistory[lvl] then
            return buildArchivedView(XToLevel.db.char.data.levelHistory[lvl], nil)
        end
    end
    return nil
end

function XToLevel.Visualizer:GetRunSummaryForChar(charKey)
    local currentKey = self:GetCurrentCharacterKey()
    local isCurrent = (charKey == currentKey)
    local svChar = (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    local charEntry = svChar and svChar[charKey]

    local levelSet = {}
    if charEntry and charEntry.data and charEntry.data.levelHistory then
        for lvlNum in pairs(charEntry.data.levelHistory) do
            if type(lvlNum) == "number" then levelSet[lvlNum] = true end
        end
    end
    if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
        for lvlNum in pairs(XToLevel.db.char.data.levelHistory) do
            if type(lvlNum) == "number" then levelSet[lvlNum] = true end
        end
    end

    local sortedLevels = {}
    for lvlNum in pairs(levelSet) do
        table.insert(sortedLevels, lvlNum)
    end
    table.sort(sortedLevels)

    local currLevel = (UnitLevel and UnitLevel("player")) or 1
    local maxCap = (XToLevel.Player and XToLevel.Player.GetMaxLevel and XToLevel.Player:GetMaxLevel()) or 60
    local includeActive = isCurrent and (currLevel < maxCap) and (not levelSet[currLevel])

    if #sortedLevels == 0 and not includeActive then
        return nil
    end

    local _, charClass = self:GetCharacterDisplayName(charKey)

    local summary = {
        isSummary = true,
        charKey = charKey,
        charClass = charClass,
        minLevel = nil,
        maxLevel = nil,
        completedCount = 0,
        includesActive = false,
        levelCount = 0,

        activeTime = 0,
        totalTime = 0,
        cumulativeTime = 0,
        earliestStart = nil,
        latestEnd = nil,

        totalXP = 0,
        soloTime = 0,
        partyTime = 0,
        soloXP = 0,
        partyXP = 0,
        groupTime = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
        groupXP = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
        wasInPartyMax = 0,

        killsXP = 0,
        questsXP = 0,
        dungeonsXP = 0,
        tradeskillXP = 0,
        explorationXP = 0,
        restedXPConsumed = 0,

        totalQuests = 0,
        maxBurstXP = 0,
        maxBurstLevel = nil,
        pbSplitsCount = 0,
        pbcSplitsCount = 0,

        fastestLevel = nil,
        slowestLevel = nil,
        bestPaceLevel = nil,

        goldAtDing = 0,
        netGoldEarned = 0,
        goldPerHour = 0,

        zones = {},
        primaryZone = "Unknown",
        deaths = {},
        totalDeaths = 0,
        corpseWalkTime = 0,
        lowestHpPct = 100,
        lowestHpSubzone = "",
        lowestHpDetails = nil,
        lowestHpLevel = nil,
        deadliestZone = nil,
        deadliestLevel = nil,
        eatingTime = 0,
        drinkingTime = 0,

        levelPoints = {},
        milestones = {},
    }

    local zoneCounter = 0
    local runningCumT = 0
    local highestConfirmedCum = 0

    local function absorbLevel(lvlNum, d, isAct)
        if not d then return end
        local t = d.activeTime or d.totalTime or ((d.soloTime or 0) + (d.partyTime or 0))
        if not t or t < 1 then t = 1 end

        local lvlXP
        if isAct then
            local tracked = (d.soloXP or 0) + (d.partyXP or 0)
            local liveCur = (XToLevel.Player and XToLevel.Player.currentXP) or 0
            lvlXP = math.max(tracked, liveCur)
        else
            lvlXP = d.totalXP or ((d.soloXP or 0) + (d.partyXP or 0)) or 0
        end

        local pace = (t > 0 and lvlXP > 0) and math.floor((lvlXP / t) * 3600) or 0
        local baseCumT = runningCumT
        runningCumT = runningCumT + t

        if not summary.minLevel or lvlNum < summary.minLevel then summary.minLevel = lvlNum end
        if not summary.maxLevel or lvlNum > summary.maxLevel then summary.maxLevel = lvlNum end
        summary.levelCount = summary.levelCount + 1
        if isAct then
            summary.includesActive = true
        else
            summary.completedCount = summary.completedCount + 1
        end

        summary.activeTime = summary.activeTime + t
        summary.totalTime = summary.activeTime
        summary.totalXP = summary.totalXP + lvlXP

        if type(d.startTime) == "number" and d.startTime > 0 then
            if not summary.earliestStart or d.startTime < summary.earliestStart then
                summary.earliestStart = d.startTime
            end
        end
        if type(d.endTime) == "number" and d.endTime > 0 then
            if not summary.latestEnd or d.endTime > summary.latestEnd then
                summary.latestEnd = d.endTime
            end
        end

        local cumVal = d.cumulativeRuntime or d.cumulativeTime
        if not isAct and type(cumVal) == "number" and cumVal > highestConfirmedCum then
            highestConfirmedCum = cumVal
        end

        local sTime = d.soloTime or 0
        local pTime = d.partyTime or 0
        if sTime == 0 and pTime == 0 then sTime = t end
        summary.soloTime = summary.soloTime + sTime
        summary.partyTime = summary.partyTime + pTime

        local sXP = d.soloXP or 0
        local pXP = d.partyXP or 0
        if sXP == 0 and pXP == 0 then
            if pTime > 0 and sTime == 0 then pXP = lvlXP else sXP = lvlXP end
        end
        summary.soloXP = summary.soloXP + sXP
        summary.partyXP = summary.partyXP + pXP

        if type(d.groupTime) == "table" then
            for s = 1, 5 do
                summary.groupTime[s] = summary.groupTime[s] + (d.groupTime[s] or 0)
            end
        else
            summary.groupTime[1] = summary.groupTime[1] + sTime
        end
        if type(d.groupXP) == "table" then
            for s = 1, 5 do
                summary.groupXP[s] = summary.groupXP[s] + (d.groupXP[s] or 0)
            end
        else
            summary.groupXP[1] = summary.groupXP[1] + sXP
        end

        local maxP = d.wasInPartyMax or 0
        if type(d.groupTime) == "table" then
            for s = 5, 2, -1 do
                if (d.groupTime[s] or 0) > 0 then
                    maxP = math.max(maxP, s)
                    break
                end
            end
        end
        if maxP > summary.wasInPartyMax then summary.wasInPartyMax = maxP end

        summary.killsXP = summary.killsXP + (d.killsXP or 0)
        summary.questsXP = summary.questsXP + (d.questsXP or 0)
        summary.dungeonsXP = summary.dungeonsXP + (d.dungeonsXP or 0)
        summary.tradeskillXP = summary.tradeskillXP + (d.tradeskillXP or 0)
        summary.explorationXP = summary.explorationXP + (d.explorationXP or 0)
        summary.restedXPConsumed = summary.restedXPConsumed + (d.restedXPConsumed or 0)
        summary.totalQuests = summary.totalQuests + (d.totalQuests or d.questsCount or 0)

        if (d.maxBurstXP or 0) > summary.maxBurstXP then
            summary.maxBurstXP = d.maxBurstXP
            summary.maxBurstLevel = lvlNum
        end

        if not isAct then
            if d.isGoldSplit then summary.pbSplitsCount = summary.pbSplitsCount + 1 end
            if d.isGoldClassSplit then summary.pbcSplitsCount = summary.pbcSplitsCount + 1 end

            if not summary.fastestLevel or t < summary.fastestLevel.time then
                summary.fastestLevel = { level = lvlNum, time = t, pace = pace }
            end
            if not summary.slowestLevel or t > summary.slowestLevel.time then
                summary.slowestLevel = { level = lvlNum, time = t, pace = pace }
            end
            if pace > 0 and (not summary.bestPaceLevel or pace > summary.bestPaceLevel.pace) then
                summary.bestPaceLevel = { level = lvlNum, pace = pace, time = t }
            end
        end

        if type(d.goldAtDing) == "number" then
            summary.goldAtDing = d.goldAtDing
        end
        summary.netGoldEarned = summary.netGoldEarned + (d.netGoldEarned or 0)

        
        if type(d.zones) == "table" then
            for zName, zData in pairs(d.zones) do
                if type(zName) == "string" and zName ~= "" and type(zData) == "table" then
                    local zEntry = summary.zones[zName]
                    if not zEntry then
                        zoneCounter = zoneCounter + 1
                        zEntry = { time = 0, xp = 0, deaths = 0, order = zoneCounter }
                        summary.zones[zName] = zEntry
                    end
                    zEntry.time = zEntry.time + (zData.time or 0)
                    zEntry.xp = zEntry.xp + (zData.xp or 0)
                    zEntry.deaths = zEntry.deaths + (zData.deaths or 0)
                end
            end
        end

        
        local lvlDeaths = 0
        if type(d.deaths) == "table" then
            lvlDeaths = #d.deaths
            for _, death in ipairs(d.deaths) do
                if type(death) == "table" then
                    local dCopy = {
                        deathLevel = lvlNum,
                        killerName = death.killerName,
                        killerLevel = death.killerLevel,
                        killerElite = death.killerElite,
                        isElite = death.isElite,
                        hazard = death.hazard,
                        cause = death.cause,
                        zone = death.zone,
                        subzone = death.subzone,
                        coords = death.coords,
                        mapID = death.mapID,
                        timeIntoLevel = death.timeIntoLevel or death.t or 0,
                        ghostWalkDuration = death.ghostWalkDuration or 0,
                        durationUnavailable = death.durationUnavailable,
                        timestamp = death.timestamp,
                    }
                    table.insert(summary.deaths, dCopy)
                    table.insert(summary.milestones, {
                        kind = "Death",
                        level = lvlNum,
                        t = baseCumT + (dCopy.timeIntoLevel or 0),
                        name = dCopy.killerName or dCopy.hazard or "Unknown",
                        zone = dCopy.subzone or dCopy.zone or "Unknown",
                    })
                end
            end
        end
        if lvlDeaths > 0 and (not summary.deadliestLevel or lvlDeaths > summary.deadliestLevel.deaths) then
            summary.deadliestLevel = { level = lvlNum, deaths = lvlDeaths }
        end

        summary.corpseWalkTime = summary.corpseWalkTime + (d.corpseWalkTime or 0)
        summary.eatingTime = summary.eatingTime + (d.eatingTime or 0)
        summary.drinkingTime = summary.drinkingTime + (d.drinkingTime or 0)
        local lhp = d.lowestHpPct or 100
        if lhp < summary.lowestHpPct then
            summary.lowestHpPct = lhp
            summary.lowestHpDetails = d.lowestHpDetails
            summary.lowestHpSubzone = (d.lowestHpDetails and d.lowestHpDetails.zone) or d.lowestHpSubzone or d.primaryZone or ""
            summary.lowestHpLevel = lvlNum
        end

        
        if type(d.weaponUpgrades) == "table" then
            for _, w in ipairs(d.weaponUpgrades) do
                if type(w) == "table" and w.link then
                    table.insert(summary.milestones, {
                        kind = "Equip",
                        level = lvlNum,
                        t = baseCumT + (w.t or 0),
                        name = w.link,
                    })
                end
            end
        end

        local soloPct = math.floor((sTime / math.max(1, t)) * 100)
        table.insert(summary.levelPoints, {
            level = lvlNum,
            time = t,
            pace = pace,
            cumulativeTime = (not isAct and type(cumVal) == "number" and cumVal > 0) and cumVal or runningCumT,
            deaths = lvlDeaths,
            soloPct = soloPct,
            primaryZone = d.primaryZone or "Unknown",
            isActive = isAct,
        })

        if not isAct then
            table.insert(summary.milestones, {
                kind = "Ding",
                level = lvlNum,
                t = runningCumT,
                splitTime = t,
                pace = pace,
                zone = d.primaryZone or "Unknown",
                xp = lvlXP,
                isPB = d.isGoldSplit,
                isPBc = d.isGoldClassSplit,
            })
        end
    end

    for _, lvlNum in ipairs(sortedLevels) do
        absorbLevel(lvlNum, self:GetLevelDataForChar(charKey, lvlNum), false)
    end
    if includeActive then
        absorbLevel(currLevel, self:GetLevelDataForChar(charKey, "Active"), true)
    end

    summary.totalDeaths = #summary.deaths
    summary.cumulativeTime = (highestConfirmedCum > 0)
        and (highestConfirmedCum + (summary.includesActive and (summary.levelPoints[#summary.levelPoints] and summary.levelPoints[#summary.levelPoints].time or 0) or 0))
        or summary.activeTime
    summary.startTime = summary.earliestStart
    summary.endTime = summary.latestEnd
    summary.goldPerHour = (summary.activeTime > 0) and math.floor((summary.netGoldEarned / summary.activeTime) * 3600) or 0

    
    local maxZTime = -1
    for zName, zData in pairs(summary.zones) do
        if zData.time > maxZTime then
            maxZTime = zData.time
            summary.primaryZone = zName
        end
        if (zData.deaths or 0) > 0 and (not summary.deadliestZone or zData.deaths > summary.deadliestZone.deaths) then
            summary.deadliestZone = { name = zName, deaths = zData.deaths }
        end
    end

    table.sort(summary.milestones, function(a, b)
        if a.t ~= b.t then return a.t < b.t end
        return (a.level or 0) < (b.level or 0)
    end)

    return summary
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
            if not realm or realm == "" then realm = (GetRealmName and GetRealmName()) or "" end

            local info = charEntry.info or {}
            local charName = info.name or name
            local charRealm = info.realm or realm
            local charClass = info.class or "WARRIOR"
            local charLevel = info.level or 1

            local levelCount = 0
            local maxLevel = 0
            local levelSet = {}
            if charEntry and charEntry.data and charEntry.data.levelHistory then
                for lvl in pairs(charEntry.data.levelHistory) do
                    if type(lvl) == "number" then levelSet[lvl] = true end
                end
            end
            if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
                for lvl in pairs(XToLevel.db.char.data.levelHistory) do
                    if type(lvl) == "number" then levelSet[lvl] = true end
                end
            end
            for lvl in pairs(levelSet) do
                levelCount = levelCount + 1
                if lvl > maxLevel then maxLevel = lvl end
            end

            if isCurrent then
                charLevel = (UnitLevel and UnitLevel("player")) or 1
                if UnitClass then
                    local _, token = UnitClass("player")
                    if token then charClass = token end
                end
                local fullName = XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")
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
        local cls = "WARRIOR"
        if UnitClass then
            local _, token = UnitClass("player")
            if token then cls = token end
        end
        local fullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")) or (UnitName and UnitName("player")) or "Unknown"
        table.insert(chars, {
            key = currentKey,
            name = fullName,
            realm = (GetRealmName and GetRealmName()) or "",
            class = cls,
            level = (UnitLevel and UnitLevel("player")) or 1,
            levelCount = 0,
            isCurrent = true,
            lastUpdated = time(),
        })
    end

    table.sort(chars, function(a, b)
        if a.isCurrent ~= b.isCurrent then return a.isCurrent end
        if a.levelCount ~= b.levelCount then return a.levelCount > b.levelCount end
        return a.name < b.name
    end)

    return chars
end

function XToLevel.Visualizer:BuildRecords(classFilter)
    local recordsByLevel = {}
    local chars = self:GetAvailableCharacters()
    table.sort(chars, function(a, b) return (a.key or "") < (b.key or "") end)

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
    for _, c in ipairs(self:GetAvailableCharacters()) do
        local cls = c.class and c.class:upper()
        if cls and cls ~= "" then classSet[cls] = true end
    end
    local classes = { "ALL" }
    local sorted = {}
    for cls in pairs(classSet) do table.insert(sorted, cls) end
    table.sort(sorted)
    for _, cls in ipairs(sorted) do table.insert(classes, cls) end
    return classes
end

function XToLevel.Visualizer:CycleRecordClassFilter(direction)
    local classes = self:GetAvailableRecordClasses()
    local current = self.recordsClassFilter or "ALL"
    local idx = 1
    for i, c in ipairs(classes) do
        if c == current then idx = i; break end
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
        self.charSelectBtn:SetText(string.format(L["Dashboard Comparing"], numSelected, table.concat(parts, L["Dashboard Vs"])))
    else
        local currentKey = self:GetCurrentCharacterKey()
        local selectedKey = self:GetSelectedCharacterKey()
        local isCurrent = (selectedKey == currentKey)
        local name, cls, realm, lvl = self:GetCharacterDisplayName(selectedKey)
        local classHex = GetClassColorHex(cls)
        local levelStr = ""

        if isCurrent then
            levelStr = string.format(L["Dashboard Lvl Active"], (UnitLevel and UnitLevel("player")) or 1)
        elseif lvl then
            levelStr = string.format(L["Dashboard Lvl Only"], lvl)
        end

        local realmDisplay = (realm and realm ~= "") and (L["Dashboard Realm Separator"] .. realm .. "|r") or ""
        self.charSelectBtn:SetText(string.format(L["Dashboard Run Label"], classHex, name, levelStr, realmDisplay))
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
            if btn.RegisterForClicks then btn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end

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
            btn.checkFs = checkFs

            local leftFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            leftFs:SetPoint("LEFT", checkFs, "RIGHT", 2, 0)
            leftFs:SetPoint("RIGHT", btn, "RIGHT", -120, 0)
            leftFs:SetJustifyH("LEFT")
            leftFs:SetWordWrap(false)
            btn.leftFs = leftFs

            local rightFs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rightFs:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
            rightFs:SetJustifyH("RIGHT")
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
            btn.rightFs:SetText(L["Dashboard Char Active"] .. realmPart)
        else
            btn.rightFs:SetText(string.format(L["Dashboard Char Lvl Count"] .. "%s", c.levelCount, realmPart))
        end

        local charKey = c.key
        btn:SetScript("OnClick", function(_, button)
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
        self.charDropFooter = self.charDropdown.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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
            if v then v.hideEmptyCharacters = not (v.hideEmptyCharacters ~= false) end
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
    if UISpecialFrames then
        local found = false
        for _, n in ipairs(UISpecialFrames) do
            if n == "XToLevel_VisualizerFrame" then found = true; break end
        end
        if not found then table.insert(UISpecialFrames, "XToLevel_VisualizerFrame") end
    end

    local vz = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.visualizer
    local savedW = math.max(LAYOUT.MIN_WIDTH, math.min(LAYOUT.MAX_WIDTH, (vz and vz.dashWidth) or LAYOUT.DEFAULT_W))
    local savedH = math.max(LAYOUT.MIN_HEIGHT, math.min(LAYOUT.MAX_HEIGHT, (vz and vz.dashHeight) or LAYOUT.DEFAULT_H))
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
    frame:SetScript("OnDragStop", function(f)
        if f.StopMovingOrSizing then f:StopMovingOrSizing() end
        if XToLevel.db and XToLevel.db.profile then
            XToLevel.db.profile.visualizer = XToLevel.db.profile.visualizer or {}
            local point, x, y
            if f.GetPoint then point, _, _, x, y = f:GetPoint() end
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
    if frame.GetFrameLevel and resizeGrip.SetFrameLevel then resizeGrip:SetFrameLevel(frame:GetFrameLevel() + 20) end
    resizeGrip:SetScript("OnMouseDown", function()
        if frame.GetPoint and frame.GetLeft and frame.GetTop then
            local point = frame:GetPoint()
            if point ~= "TOPLEFT" then
                local left, top = frame:GetLeft(), frame:GetTop()
                if left and top then
                    frame:ClearAllPoints()
                    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
                end
            end
        end
        if frame.StartSizing then frame:StartSizing("BOTTOMRIGHT") end
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        if frame.StopMovingOrSizing then frame:StopMovingOrSizing() end
        VZ:UpdateLayout()
        if frame:IsShown() then VZ:Render() end
        if XToLevel.db and XToLevel.db.profile then
            XToLevel.db.profile.visualizer = XToLevel.db.profile.visualizer or {}
            XToLevel.db.profile.visualizer.dashWidth = math.floor(frame:GetWidth())
            XToLevel.db.profile.visualizer.dashHeight = math.floor(frame:GetHeight())
        end
    end)

    local resizePending = false
    frame:SetScript("OnSizeChanged", function(_, width, height)
        VZ:UpdateLayout()
        if not resizePending then
            resizePending = true
            if C_Timer and C_Timer.After then
                C_Timer.After(0.15, function()
                    resizePending = false
                    if frame:IsShown() then VZ:Render() end
                end)
            else
                resizePending = false
                if frame:IsShown() then VZ:Render() end
            end
        end
        if XToLevel.db and XToLevel.db.profile then
            XToLevel.db.profile.visualizer = XToLevel.db.profile.visualizer or {}
            XToLevel.db.profile.visualizer.dashWidth = math.floor(width)
            XToLevel.db.profile.visualizer.dashHeight = math.floor(height)
        end
    end)

    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 5, right = 5, top = 5, bottom = 5 },
        })
        frame:SetBackdropColor(0, 0, 0, 1.0)
    end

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
    fontSizeBtn:SetScript("OnClick", function() self:CycleFontSize() end)
    fontSizeBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Font Size Tooltip"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Dashboard Font Size Tooltip Desc"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    fontSizeBtn:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
    self.fontSizeBtn = fontSizeBtn
    self:UpdateFontSizeButton()

    local purgeCharBtn = CreateFrame("Button", "XToLevel_VisualizerPurgeCharBtn", frame, "UIPanelButtonTemplate")
    purgeCharBtn:SetSize(90, 20)
    purgeCharBtn:SetPoint("RIGHT", fontSizeBtn, "LEFT", -6, 0)
    purgeCharBtn:SetText("|cFFFF5555" .. L["Dashboard Purge Button"] .. "|r")
    purgeCharBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        local charName = self:GetCharacterDisplayName(self:GetSelectedCharacterKey())
        GameTooltip:AddLine(L["Dashboard Purge Char Tooltip"], 1, 0.2, 0.2)
        GameTooltip:AddLine(string.format(L["Dashboard Purge Char Tooltip Desc"], charName), 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    purgeCharBtn:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
    purgeCharBtn:SetScript("OnClick", function()
        if self.charDropdown and self.charDropdown:IsShown() then self.charDropdown:Hide() end
        self:PromptPurgeCharacter()
    end)
    self.purgeCharBtn = purgeCharBtn

    local exportBtn = CreateFrame("Button", "XToLevel_VisualizerExportBtn", frame, "UIPanelButtonTemplate")
    exportBtn:SetSize(100, 20)
    exportBtn:SetPoint("RIGHT", purgeCharBtn, "LEFT", -6, 0)
    exportBtn:SetText(LT("Export Button", "Export / Import"))
    if exportBtn.RegisterForClicks then exportBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    exportBtn:SetScript("OnClick", function(_, mouseBtn)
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
        GameTooltip:AddLine(LT("Export Button", "Export / Import"), 1, 0.82, 0)
        GameTooltip:AddLine(string.format("%s / %s", LT("Export Title", "Export"), LT("Import Title", "Import")), 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(LT("Export Button Tooltip Left", "|cFF33FF33Left-Click:|r Export Character"), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(LT("Export Button Tooltip Right", "|cFF33FF33Right-Click:|r Import"), 0.8, 0.8, 0.8)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    exportBtn:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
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
        if self.charDropdown and self.charDropdown:IsShown() then self.charDropdown:Hide() end
    end)
    frame:SetScript("OnHide", function()
        if self.charDropdown then self.charDropdown:Hide() end
        self:StopLiveRefresh()
    end)

    local charSelectBtn = CreateFrame("Button", "XToLevel_VisualizerCharSelectBtn", frame, "UIPanelButtonTemplate")
    charSelectBtn:SetSize(LAYOUT.leftW, 22)
    charSelectBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.PADDING, -LAYOUT.HEADER_H)
    charSelectBtn:SetScript("OnClick", function() self:ToggleCharDropdown() end)
    self.charSelectBtn = charSelectBtn

    local filterBtnW = math.floor((LAYOUT.leftW - 8) / 2)
    local btnStyle = CreateFrame("Button", "XToLevel_VisualizerFilterStyleBtn", frame, "UIPanelButtonTemplate")
    btnStyle:SetSize(filterBtnW, 20)
    btnStyle:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.PADDING, -59)
    if btnStyle.RegisterForClicks then btnStyle:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    if btnStyle:GetFontString() then btnStyle:GetFontString():SetWordWrap(false) end
    btnStyle:SetScript("OnClick", function(btn, mouseBtn)
        if mouseBtn == "RightButton" then
            VZ.filterPlaystyle = (VZ.filterPlaystyle <= 1) and 3 or (VZ.filterPlaystyle - 1)
        else
            VZ.filterPlaystyle = (VZ.filterPlaystyle >= 3) and 1 or (VZ.filterPlaystyle + 1)
        end
        VZ:UpdateFilterButtons()
        VZ:Render()
        if GameTooltip.IsOwned and GameTooltip:IsOwned(btn) and btn:GetScript("OnEnter") then btn:GetScript("OnEnter")(btn) end
    end)
    btnStyle:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Filter Style Tooltip"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Dashboard Filter Style Tooltip Desc"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btnStyle:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
    self.btnStyle = btnStyle

    local btnSource = CreateFrame("Button", "XToLevel_VisualizerFilterSourceBtn", frame, "UIPanelButtonTemplate")
    btnSource:SetSize(filterBtnW, 20)
    btnSource:SetPoint("LEFT", btnStyle, "RIGHT", 8, 0)
    if btnSource.RegisterForClicks then btnSource:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    if btnSource:GetFontString() then btnSource:GetFontString():SetWordWrap(false) end
    btnSource:SetScript("OnClick", function(btn, mouseBtn)
        if mouseBtn == "RightButton" then
            VZ.filterSource = (VZ.filterSource <= 1) and 4 or (VZ.filterSource - 1)
        else
            VZ.filterSource = (VZ.filterSource >= 4) and 1 or (VZ.filterSource + 1)
        end
        VZ:UpdateFilterButtons()
        VZ:Render()
        if GameTooltip.IsOwned and GameTooltip:IsOwned(btn) and btn:GetScript("OnEnter") then btn:GetScript("OnEnter")(btn) end
    end)
    btnSource:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Filter Source Tooltip"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Dashboard Filter Source Tooltip Desc"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btnSource:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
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
    if charDropdown.SetBackdrop then
        charDropdown:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        charDropdown:SetBackdropColor(0, 0, 0, 1.0)
    end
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
        { id = 2, text = L["Dashboard Tab Curve"],    width = 90 },
        { id = 3, text = L["Dashboard Tab Zones"],    width = 110 },
        { id = 4, text = L["Dashboard Tab Danger"],   width = 114 },
        { id = 5, text = L["Dashboard Tab Timeline"], width = 74 },
        { id = 6, text = L["Dashboard Tab Records"],  width = 74 },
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
        tabBtn.baseWidth = def.width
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

    local function createScrollTab(scrollName)
        local panel = CreateFrame("Frame", nil, rightContent)
        panel:SetFrameStrata("HIGH")
        panel:SetSize(LAYOUT.panelW, LAYOUT.panelH)
        panel:SetPoint("TOPLEFT", rightContent, "TOPLEFT", 5, -30)

        local scroll = CreateFrame("ScrollFrame", scrollName, panel, "UIPanelScrollFrameTemplate")
        scroll:SetFrameStrata("HIGH")
        scroll:SetSize(LAYOUT.scrollW, LAYOUT.scrollH)
        scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
        SkinScrollBar(scroll)

        local content = CreateFrame("Frame", nil, scroll)
        content:SetSize(LAYOUT.contentW, 1)
        scroll:SetScrollChild(content)
        return panel, scroll, content
    end

    self.overviewPanel, self.overviewScroll, self.overviewContent = createScrollTab("XToLevel_VisualizerOverviewScroll")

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
                insets = { left = 2, right = 2, top = 2, bottom = 2 },
            })
            graph:SetBackdropColor(0.04, 0.05, 0.07, 0.8)
            graph:SetBackdropBorderColor(0.3, 0.3, 0.3, 0.5)
        end
        graph:SetYLabels(true, false)
        graph:SetGridColor({ 0.3, 0.3, 0.3, 0.35 })
        graph:SetAxisColor({ 1.0, 0.82, 0.0, 0.6 })
        graph.LabelHook = function(fs)
            local val = tonumber(fs:GetText())
            if val then fs:SetText(XToLevel.Lib:ShrinkNumber(val)) end
            fs:SetFontObject(self:GetFontObject("GameFontHighlightSmall"))
            fs:SetTextColor(0.8, 0.8, 0.8, 0.85)
        end
        self.graph = graph
        self.lineFrame = graph
    end

    self.zonesPanel, self.zonesScroll, self.zonesContent = createScrollTab("XToLevel_VisualizerZonesScroll")
    self.dangerPanel, self.dangerScroll, self.dangerContent = createScrollTab("XToLevel_VisualizerDangerScroll")
    self.timelinePanel, self.timelineScroll, self.timelineContent = createScrollTab("XToLevel_VisualizerTimelineScroll")
    self.recordsPanel, self.recordsScroll, self.recordsContent = createScrollTab("XToLevel_VisualizerRecordsScroll")

    local recordsFilterBtn = CreateFrame("Button", "XToLevel_VisualizerRecordsFilterBtn", self.recordsContent, "UIPanelButtonTemplate")
    recordsFilterBtn:SetSize(130, 20)
    if recordsFilterBtn.RegisterForClicks then recordsFilterBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    recordsFilterBtn:SetScript("OnClick", function(btn, button)
        self:CycleRecordClassFilter(button == "RightButton" and "PREV" or "NEXT")
        if GameTooltip.IsOwned and GameTooltip:IsOwned(btn) and btn:GetScript("OnEnter") then btn:GetScript("OnEnter")(btn) end
    end)
    recordsFilterBtn:SetScript("OnEnter", function(btn)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Dashboard Tab Records"], 1, 0.82, 0)
        GameTooltip:AddLine("Left-click: next class\nRight-click: previous class", 1, 1, 1)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    recordsFilterBtn:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
    self.recordsFilterBtn = recordsFilterBtn

    local recordsRacePbBtn = CreateFrame("Button", "XToLevel_VisualizerRecordsRacePbBtn", self.recordsContent, "UIPanelButtonTemplate")
    recordsRacePbBtn:SetSize(110, 20)
    recordsRacePbBtn:SetText(L["Race Class PB"] or "Race Class PB")
    recordsRacePbBtn:SetScript("OnClick", function()
        if XToLevel.GhostRace and XToLevel.GhostRace.RaceClassPb then
            local filterClass = self.recordsClassFilter
            if not filterClass or filterClass == "ALL" then
                filterClass = nil
            end
            XToLevel.GhostRace:RaceClassPb(filterClass)
        end
    end)
    recordsRacePbBtn:SetScript("OnEnter", function(btn)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btn, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["Race Class PB"] or "Race Class PB", 1, 0.82, 0)
        GameTooltip:AddLine(L["Race Class PB Description"], 1, 1, 1, true)
        if GameTooltip.Show then GameTooltip.Show() end
    end)
    recordsRacePbBtn:SetScript("OnLeave", function() if GameTooltip.Hide then GameTooltip:Hide() end end)
    self.recordsRacePbBtn = recordsRacePbBtn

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
        if XToLevel.UpdateCharacterManifest then XToLevel:UpdateCharacterManifest() end
        self:Render()
        self.frame:Show()
        self:StartLiveRefresh()
        self:UpdateStalenessLabel()
    end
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

        btn.accent = btn:CreateTexture(nil, "BORDER")
        btn.accent:SetTexture("Interface\\Buttons\\WHITE8X8")
        btn.accent:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
        btn.accent:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
        if btn.accent.SetWidth then btn.accent:SetWidth(3) elseif btn.accent.SetSize then btn.accent:SetSize(3, 24) end
        btn.accent:Hide()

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
    btn.accent:Hide()
    btn.txt:ClearAllPoints()
    btn.txt:SetPoint("LEFT", btn, "LEFT", 8, 8)
    btn.miniBg:SetSize(LAYOUT.miniBarW, 4)
    btn.miniBg:Show()
    btn.miniSolo:Show()
    btn.miniParty:Show()
    btn:Enable()
    if btn.RegisterForClicks then btn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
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
    Wipe(self.sidebarButtons)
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
    for lvlNum in pairs(levelSet) do table.insert(levels, lvlNum) end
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

function XToLevel.Visualizer:RenderSidebarSummaryRow(selectedChars, yOffset)
    local primaryKey = selectedChars[1] or self:GetSelectedCharacterKey()
    local summary = self:GetRunSummaryForChar(primaryKey)
    if not summary then
        for i = 2, #selectedChars do
            summary = self:GetRunSummaryForChar(selectedChars[i])
            if summary then
                primaryKey = selectedChars[i]
                break
            end
        end
    end
    if not summary then return yOffset end

    local btn = self:AcquireSidebarButton()
    btn:SetPoint("TOPLEFT", self.sidebarContent, "TOPLEFT", 2, yOffset)

    btn.accent:SetVertexColor(1.0, 0.82, 0.0, 1.0)
    btn.accent:Show()

    if self.selectedLevel == "Summary" then
        btn.bg:SetVertexColor(0.35, 0.28, 0.06, 0.55)
    else
        btn.bg:SetVertexColor(0.14, 0.12, 0.06, 0.65)
    end

    self:ApplyFont(btn.txt, "GameFontNormal")
    self:ApplyFont(btn.timeText, "GameFontHighlightSmall")

    local rangeStr
    if summary.minLevel and summary.maxLevel then
        if summary.minLevel == summary.maxLevel then
            rangeStr = string.format("Lv %d", summary.minLevel)
        else
            rangeStr = string.format("Lv %d-%d", summary.minLevel, summary.maxLevel)
        end
    else
        rangeStr = LT("Dashboard All Levels", "All Levels")
    end

    local titleLabel = LT("Dashboard Run Summary Row", "Full Run Summary")
    local deathBadge = (summary.totalDeaths > 0) and string.format(" |cFFFF4444[D:%d]|r", summary.totalDeaths) or ""
    btn.txt:SetText(string.format("|cFFFFD100%s|r |cFFCCCCCC(%s)|r%s", titleLabel, rangeStr, deathBadge))
    btn.timeText:SetText(XToLevel.Lib:TimeFormat(summary.activeTime or 0))

    local totT = math.max(1, summary.activeTime or 1)
    local soloR = math.max(0.001, math.min(1, (summary.soloTime or 0) / totT))
    btn.miniBg:SetSize(LAYOUT.miniBarW, 4)
    btn.miniSolo:SetSize(math.max(1, LAYOUT.miniBarW * soloR), 4)
    btn.miniParty:SetSize(math.max(1, LAYOUT.miniBarW * (1 - soloR)), 4)

    btn:SetScript("OnClick", function(btnFrame, button)
        if button == "RightButton" then
            self:ShowLevelContextMenu(btnFrame, "Summary")
        elseif IsShiftKeyDown() or (IsModifiedClick and IsModifiedClick("CHATLINK")) then
            local text = self:FormatRunSummary(self:GetSelectedCharacterKey())
            self:InsertTextIntoChat(text)
        else
            self.selectedLevel = "Summary"
            self:Render()
        end
    end)

    btn:SetScript("OnEnter", function(btnFrame)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btnFrame, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(string.format("%s (%s)", titleLabel, rangeStr), 1.0, 0.82, 0.0)
        GameTooltip:AddDoubleLine(LT("Dashboard Run Total Time", "Total Active Time:"), XToLevel.Lib:TimeFormat(summary.activeTime or 0), 0.8, 0.8, 0.8, 1, 1, 1)
        local overallPace = (summary.activeTime > 0) and math.floor((summary.totalXP / summary.activeTime) * 3600) or 0
        GameTooltip:AddDoubleLine(L["Dashboard Row Avg Pace"], string.format(L["Dashboard XPH"], XToLevel.Lib:NumberFormat(overallPace)), 0.8, 0.8, 0.8, 0.2, 0.9, 0.2)
        GameTooltip:AddDoubleLine(LT("Dashboard Run Levels Tracked", "Levels Tracked:"), tostring(summary.levelCount), 0.8, 0.8, 0.8, 1, 1, 1)
        GameTooltip:AddDoubleLine(L["Dashboard Col Deaths"], tostring(summary.totalDeaths or 0), 0.8, 0.8, 0.8, (summary.totalDeaths > 0) and 1 or 0.3, (summary.totalDeaths > 0) and 0.3 or 1, 0.3)
        GameTooltip:AddDoubleLine(L["Dashboard Row Quests Completed"], tostring(summary.totalQuests or 0), 0.8, 0.8, 0.8, 1, 1, 1)
        GameTooltip:AddLine(LT("Dashboard Tip Shift Click Chat", "Shift-Click to paste into chat"), 0.2, 1, 0.2)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btn:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)

    return yOffset - 46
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
    btn.txt:SetText(string.format(L["Dashboard Active Level"], activePrefix, (UnitLevel and UnitLevel("player")) or 1))
    btn.timeText:SetText(XToLevel.Lib:TimeFormat(XToLevel.Player:GetLevelTimePlayed()))

    local ld = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData
    local actSolo = ld and ld.soloTime or 0
    local actParty = ld and ld.partyTime or 0
    local actTot = math.max(1, actSolo + actParty)
    local actSoloR = math.max(0.001, math.min(1, actSolo / actTot))

    btn.miniBg:SetSize(LAYOUT.miniBarW, 4)
    btn.miniSolo:SetSize(math.max(1, LAYOUT.miniBarW * actSoloR), 4)
    btn.miniParty:SetSize(math.max(1, LAYOUT.miniBarW * (1 - actSoloR)), 4)

    btn:SetScript("OnClick", function(btnFrame, button)
        if button == "RightButton" then
            self:ShowLevelContextMenu(btnFrame, "Active")
        elseif IsShiftKeyDown() or (IsModifiedClick and IsModifiedClick("CHATLINK")) then
            self:InsertTextIntoChat(self:FormatLevelSummary("Active", currentKey))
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
        GameTooltip:AddLine(string.format(LT("Dashboard Level Tooltip Title", "Level %d Summary"), currLvl), 1, 0.82, 0)
        GameTooltip:AddDoubleLine(L["Dashboard Row Active Playtime"], XToLevel.Lib:TimeFormat(XToLevel.Player:GetLevelTimePlayed()), 0.8, 0.8, 0.8, 1, 1, 1)
        GameTooltip:AddLine(LT("Dashboard Tip Shift Click Chat", "Shift-Click to paste into chat"), 0.2, 1, 0.2)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btn:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)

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
            if not primaryCharData then primaryCharData = d end
            local t = d.activeTime or d.totalTime or 1
            if not fastestTime or t < fastestTime then fastestTime = t end
        end
    end

    if not (anyPassed and primaryCharData) then return yOffset end

    local data = primaryCharData
    local totalT = math.max(1, fastestTime or data.activeTime or data.totalTime or 1)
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
            pbcBadge = " " .. GetClassColorHex(data.pbClass) .. "[PBc]|r"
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
            self:InsertTextIntoChat(self:FormatLevelSummary(lvl, self:GetSelectedCharacterKey()))
        else
            self.selectedLevel = lvl
            self:Render()
        end
    end)

    btn:SetScript("OnEnter", function(btnFrame)
        if not GameTooltip then return end
        GameTooltip:SetOwner(btnFrame, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(string.format(LT("Dashboard Level Tooltip Title", "Level %d Summary"), lvl), 1, 0.82, 0)
        GameTooltip:AddDoubleLine(L["Dashboard Row Active Playtime"], XToLevel.Lib:TimeFormat(totalT), 0.8, 0.8, 0.8, 1, 1, 1)
        local cumT = data.cumulativeRuntime or data.cumulativeTime
        if cumT and cumT > 0 then
            local cumFormatted = XToLevel.Lib:TimeFormat(cumT)
            if data.estimated then cumFormatted = "~" .. cumFormatted end
            GameTooltip:AddDoubleLine(L["Dashboard Row Cumulative"], cumFormatted, 0.8, 0.8, 0.8, 0.4, 0.8, 1.0)
        end
        if data.estimated then
            GameTooltip:AddDoubleLine(LT("Dashboard Split Status", "Split Status:"), LT("Dashboard Split Estimated Tip", "Estimated (pending /played)"), 0.8, 0.8, 0.8, 1, 0.82, 0)
        else
            GameTooltip:AddDoubleLine(LT("Dashboard Split Status", "Split Status:"), LT("Dashboard Split Confirmed Tip", "Confirmed by /played"), 0.8, 0.8, 0.8, 0.2, 0.9, 0.2)
        end
        if data.isGoldClassSplit then
            local tip = data.pbEstimated and LT("Dashboard Split Estimated Tip", "Estimated (pending /played)") or LT("Dashboard Split Confirmed Tip", "Confirmed by /played")
            GameTooltip:AddDoubleLine(L["Dashboard Row Class PB"], tip, 0.8, 0.8, 0.8, data.pbEstimated and 1 or 0.2, data.pbEstimated and 0.82 or 0.9, data.pbEstimated and 0 or 0.2)
        end
        GameTooltip:AddDoubleLine(LT("Dashboard Source Label", "Source:"), data.source or "XToLevelF", 0.8, 0.8, 0.8, 0.7, 0.85, 1.0)
        GameTooltip:AddLine(LT("Dashboard Tip Shift Click Chat", "Shift-Click to paste into chat"), 0.2, 1, 0.2)
        if GameTooltip.Show then GameTooltip:Show() end
    end)
    btn:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end end)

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
        if self.selectedLevel ~= "Summary" then
            if self.selectedLevel == "Active" or not self.selectedLevel
                or not self:levelSetContains(levels, self.selectedLevel) then
                self.selectedLevel = levels[1]
            end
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

function XToLevel.Visualizer:AcquirePanelPool(key, contentFrame, scrollFrame)
    self.panelPools = self.panelPools or {}
    if not self.panelPools[key] then
        self.panelPools[key] = {
            frame = contentFrame,
            scrollFrame = scrollFrame,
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
                btn:SetScript("OnMouseWheel", nil)
                btn:EnableMouse(true)
                btn:Show()
                return btn
            end,
            GetString = function(pool, fontObj, color)
                pool.strIdx = pool.strIdx + 1
                local fs = pool.strings[pool.strIdx]
                local targetFo = VZ:GetFontObject(fontObj or "GameFontHighlightSmall")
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
                for i = pool.strIdx + 1, #pool.strings do pool.strings[i]:Hide() end
                for i = pool.texIdx + 1, #pool.textures do pool.textures[i]:Hide() end
                for i = pool.btnIdx + 1, #pool.buttons do pool.buttons[i]:Hide() end
            end,
        }
    end
    self.panelPools[key].scrollFrame = scrollFrame or self.panelPools[key].scrollFrame
    self.panelPools[key]:Reset()
    return self.panelPools[key]
end

local AcquirePanelPool = function(self, ...) return self:AcquirePanelPool(...) end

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
    if self.recordsRacePbBtn then self.recordsRacePbBtn:Hide() end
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
            data = d,
            color = col,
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
        local emptyMsg = pool:GetString("GameFontNormalLarge", { 0.5, 0.5, 0.5, 1 })
        emptyMsg:SetPoint("CENTER", self.overviewContent, "CENTER", 0, 50)
        emptyMsg:SetText(L["Dashboard No History"])
        pool:Flush()
        if pTime then XToLevel:ProfileStop("Visualizer:RenderDetails", pTime) end
        return
    end

    if self.activeTab == 1 then
        if self.RenderOverviewTab then self:RenderOverviewTab(charRuns, selectedChars, lvl) end
    elseif self.activeTab == 2 then
        if self.RenderCurveTab then self:RenderCurveTab(charRuns, lvl) end
    elseif self.activeTab == 3 then
        if self.RenderZonesTab then self:RenderZonesTab(charRuns) end
    elseif self.activeTab == 4 then
        if self.RenderDangerTab then self:RenderDangerTab(charRuns) end
    elseif self.activeTab == 5 then
        if self.RenderTimelineTab then self:RenderTimelineTab(charRuns) end
    elseif self.activeTab == 6 then
        if self.RenderRecordsTab then self:RenderRecordsTab(charRuns, selectedChars, lvl) end
    end

    if pTime and XToLevel.ProfileStop then
        XToLevel:ProfileStop("Visualizer:RenderDetails", pTime)
    end
end

function XToLevel.Visualizer:ShowLevelContextMenu(anchorFrame, lvl)
    local isSummary = (lvl == "Summary")
    local isCurrActive = (lvl == "Active")
    local selectedKey = self:GetSelectedCharacterKey()

    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(anchorFrame, function(_, rootDescription)
            if isSummary then
                rootDescription:CreateTitle(LT("Dashboard Run Summary Row", "Full Run Summary"))
                rootDescription:CreateButton(LT("Export Char", "Export Character"), function()
                    if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("CHAR", selectedKey) end
                end)
                rootDescription:CreateButton(LT("Export Scope Ghost", "Export Ghost Run"), function()
                    if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("GHOST", selectedKey) end
                end)
                rootDescription:CreateButton(LT("Export Markdown Option", "Export Split Table (Markdown)"), function()
                    if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("MARKDOWN", selectedKey) end
                end)
                rootDescription:CreateButton(LT("Export CSV Option", "Export Split Table (CSV)"), function()
                    if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("CSV", selectedKey) end
                end)
            elseif isCurrActive then
                rootDescription:CreateTitle(L["Dashboard Active Level Title"])
                rootDescription:CreateButton("|cFFFF5555" .. L["Dashboard Reset Active Level"] .. "|r", function()
                    self:PromptResetActiveLevel()
                end)
            else
                rootDescription:CreateTitle(string.format(L["Dashboard Level Title"], tostring(lvl)))
                rootDescription:CreateButton(string.format(LT("Export Level Option", "Export Level %s"), tostring(lvl)), function()
                    if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("LEVELS", selectedKey, { [lvl] = true }) end
                end)
                rootDescription:CreateButton(string.format(LT("Export Level Ghost Option", "Export Level %s (Ghost Run)"), tostring(lvl)), function()
                    if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("GHOST", selectedKey, { [lvl] = true }) end
                end)
                rootDescription:CreateButton("|cFFFF5555" .. string.format(L["Dashboard Delete Level Option"], tostring(lvl)) .. "|r", function()
                    self:PromptDeleteLevel(lvl, selectedKey)
                end)
            end
        end)
        return
    end

    if not self.contextMenuFrame and CreateFrame then
        self.contextMenuFrame = CreateFrame("Frame", "XToLevel_VisualizerLevelMenu", UIParent, "UIDropDownMenuTemplate")
    end

    local menu = {}
    if isSummary then
        table.insert(menu, { text = LT("Dashboard Run Summary Row", "Full Run Summary"), isTitle = true, notCheckable = true })
        table.insert(menu, { text = LT("Export Char", "Export Character"), notCheckable = true, func = function()
            if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("CHAR", selectedKey) end
        end })
        table.insert(menu, { text = LT("Export Scope Ghost", "Export Ghost Run"), notCheckable = true, func = function()
            if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("GHOST", selectedKey) end
        end })
        table.insert(menu, { text = LT("Export Markdown Option", "Export Split Table (Markdown)"), notCheckable = true, func = function()
            if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("MARKDOWN", selectedKey) end
        end })
        table.insert(menu, { text = LT("Export CSV Option", "Export Split Table (CSV)"), notCheckable = true, func = function()
            if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("CSV", selectedKey) end
        end })
    elseif isCurrActive then
        table.insert(menu, { text = L["Dashboard Active Level Title"], isTitle = true, notCheckable = true })
        table.insert(menu, { text = "|cFFFF5555" .. L["Dashboard Reset Active Level"] .. "|r", notCheckable = true, func = function()
            self:PromptResetActiveLevel()
        end })
    else
        table.insert(menu, { text = string.format(L["Dashboard Level Title"], tostring(lvl)), isTitle = true, notCheckable = true })
        table.insert(menu, { text = string.format(LT("Export Level Option", "Export Level %s"), tostring(lvl)), notCheckable = true, func = function()
            if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("LEVELS", selectedKey, { [lvl] = true }) end
        end })
        table.insert(menu, { text = string.format(LT("Export Level Ghost Option", "Export Level %s (Ghost Run)"), tostring(lvl)), notCheckable = true, func = function()
            if XToLevel.ImportExport then XToLevel.ImportExport:OpenExportDialog("GHOST", selectedKey, { [lvl] = true }) end
        end })
        table.insert(menu, { text = "|cFFFF5555" .. string.format(L["Dashboard Delete Level Option"], tostring(lvl)) .. "|r", notCheckable = true, func = function()
            self:PromptDeleteLevel(lvl, selectedKey)
        end })
    end

    if EasyMenu and self.contextMenuFrame then
        EasyMenu(menu, self.contextMenuFrame, "cursor", 0, 0, "MENU", 2)
    elseif UIDropDownMenu_Initialize and self.contextMenuFrame then
        UIDropDownMenu_Initialize(self.contextMenuFrame, function(_, level)
            for _, item in ipairs(menu) do UIDropDownMenu_AddButton(item, level) end
        end, "MENU")
        ToggleDropDownMenu(1, nil, self.contextMenuFrame, anchorFrame, 0, 0)
    elseif not isSummary then
        if isCurrActive then self:PromptResetActiveLevel() else self:PromptDeleteLevel(lvl, selectedKey) end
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
            OnAccept = function() self:DeleteLevelData(lvl, targetKey) end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        }
        StaticPopup_Show("XTOLEVEL_CONFIRM_DELETE_LEVEL")
    else
        self:DeleteLevelData(lvl, targetKey)
    end
end

function XToLevel.Visualizer:DeleteLevelData(lvl, charKey)
    if type(lvl) ~= "number" then return end
    local targetKey = charKey or self:GetSelectedCharacterKey()

    if XToLevel.ImportExport and XToLevel.ImportExport.SaveUndoSnapshot then
        XToLevel.ImportExport:SaveUndoSnapshot(string.format("Delete Lv %d (%s)", lvl, tostring(targetKey)))
    end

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
    if self.charDropdown and self.charDropdown:IsShown() then self:RefreshCharDropdown() end
    if self.frame and self.frame:IsShown() then self:Render() end
    if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then XToLevel.DeathMarks:RefreshMap() end
end

function XToLevel.Visualizer:PromptResetActiveLevel()
    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs["XTOLEVEL_CONFIRM_RESET_ACTIVE"] = {
            text = L["Dashboard Reset Active Confirm"],
            button1 = YES or L["Yes"],
            button2 = NO or L["No"],
            OnAccept = function() self:ResetActiveLevelData() end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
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
    if self.frame and self.frame:IsShown() then self:Render() end
end

function XToLevel.Visualizer:PromptPurgeCharacter(charKey)
    local targetKey = charKey or self:GetSelectedCharacterKey()
    local charName = self:GetCharacterDisplayName(targetKey)
    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs["XTOLEVEL_CONFIRM_PURGE_CHAR"] = {
            text = string.format(L["Dashboard Purge Char Confirm"], charName),
            button1 = YES or L["Yes"],
            button2 = NO or L["No"],
            OnAccept = function() self:PurgeCharacterData(targetKey) end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        }
        StaticPopup_Show("XTOLEVEL_CONFIRM_PURGE_CHAR")
    else
        self:PurgeCharacterData(targetKey)
    end
end

function XToLevel.Visualizer:PurgeCharacterData(charKey)
    local targetKey = charKey or self:GetSelectedCharacterKey()

    if XToLevel.ImportExport and XToLevel.ImportExport.SaveUndoSnapshot then
        XToLevel.ImportExport:SaveUndoSnapshot("Purge " .. tostring(targetKey))
    end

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
        if XToLevel.Player and XToLevel.Player.ResetLevelData then XToLevel.Player:ResetLevelData() end
        self.selectedLevel = "Active"
    else
        if svChar then svChar[targetKey] = nil end
        if _G["XToLevelFDB"] and _G["XToLevelFDB"].char then _G["XToLevelFDB"].char[targetKey] = nil end
        if _G["XToLevelFDB"] and _G["XToLevelFDB"].profileKeys then _G["XToLevelFDB"].profileKeys[targetKey] = nil end
        self:SelectSingleCharacter(currentKey)
        self.selectedLevel = "Active"
    end

    if self.selectedCharacters then
        for i = #self.selectedCharacters, 1, -1 do
            if self.selectedCharacters[i] == targetKey then table.remove(self.selectedCharacters, i) end
        end
        if #self.selectedCharacters == 0 then self.selectedCharacters = { currentKey } end
    end

    self.sidebarLevelCache = nil
    self:UpdateCharSelectButton()
    if self.charDropdown and self.charDropdown:IsShown() then self:RefreshCharDropdown() end
    if self.frame and self.frame:IsShown() then self:Render() end
    if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then XToLevel.DeathMarks:RefreshMap() end
end

if dofile then
    pcall(dofile, "XToLevelF/objects/Visualizer_Tabs.lua")
    pcall(dofile, "XToLevelF/objects/Visualizer_Curve.lua")
    pcall(dofile, "XToLevelF/objects/Visualizer_Chat.lua")
end
