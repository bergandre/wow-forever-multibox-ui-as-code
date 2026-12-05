

local _, addonTable = ...
local ns = addonTable or (XToLevel and XToLevel._ns) or {}
local XToLevel = XToLevel or _G.XToLevel or {}
local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end
})

XToLevel.BuffReminder = {
    initialized = false,

    
    FOOD_SPELL_IDS = { [1243969] = true, [1248422] = true },
    SLEEPING_BAG_ITEMS = { [211527] = true, [210405] = true },
    SLEEPING_BAG_SPELL_ID = 429959,
    MAX_BAG_STACKS = 3,

    TEXTURE_MISSING_FOOD = "Interface\\AddOns\\XToLevelF\\textures\\wf_missing.tga",
    TEXTURE_MISSING_RESTED = "Interface\\AddOns\\XToLevelF\\textures\\wr_missing.tga",

    
    state = {
        food = { hasBuff = false, expires = 0, secondsLeft = 0 },
        sleepingBag = { hasBag = false, onCooldown = false, cooldownRemaining = 0, cooldownEnd = 0, stacks = 0, expires = 0, secondsLeft = 0 },
        lastAlertTime = 0,
    },
    timerToken = 0,
}

local BR = XToLevel.BuffReminder

function BR:Initialize()
    self.initialized = true
    self:CheckBuffs()
end

function BR:QueueCheckBuffs(delay)
    if self._checkBuffsQueued then return end
    if not C_Timer or not C_Timer.After then
        self:CheckBuffs()
        return
    end
    self._checkBuffsQueued = true
    C_Timer.After(delay or 0.1, function()
        self._checkBuffsQueued = false
        self:CheckBuffs()
    end)
end

function BR:CheckBuffs()
    if InCombatLockdown and InCombatLockdown() then
        return
    end

    local now = (GetTime and GetTime()) or 0

    local prevFood = self.state.food.hasBuff
    local prevBag = self.state.sleepingBag.hasBag
    local prevOnCd = self.state.sleepingBag.onCooldown
    local prevStacks = self.state.sleepingBag.stacks

    
    local hasFood = false
    local foodExp = 0
    local bagStacks = 0
    local bagExp = 0
    local foundBagBuff = false

    local index = 1
    while true do
        local aura = nil
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, "HELPFUL")
            if ok and a and not (issecretvalue and issecretvalue(a)) then
                aura = a
            end
        elseif UnitBuff then
            local ok, name, _, count, _, duration, exp, _, _, _, spellId = pcall(UnitBuff, "player", index, "HELPFUL")
            if ok and name and not (issecretvalue and issecretvalue(name)) then
                aura = { name = name, spellId = spellId, applications = count, expirationTime = exp }
            end
        end

        if not aura then break end

        local sid = aura.spellId
        local name = aura.name
        if not hasFood and ((sid and self.FOOD_SPELL_IDS[sid]) or (name and name == "Well Fed")) then
            hasFood = true
            foodExp = aura.expirationTime or 0
        elseif not foundBagBuff and (sid == self.SLEEPING_BAG_SPELL_ID or name == "Well-Rested") then
            foundBagBuff = true
            bagStacks = aura.applications or 1
            if bagStacks < 1 then bagStacks = 1 end
            bagExp = aura.expirationTime or 0
        end

        if hasFood and foundBagBuff then break end
        index = index + 1
        if index > 60 then break end
    end

    self.state.food.hasBuff = hasFood
    self.state.food.expires = foodExp
    self.state.food.secondsLeft = (foodExp > now) and (foodExp - now) or 0

    
    local getItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
    local getItemCooldown = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown

    local hasBag = false
    local bagItemID = nil
    for itemID in pairs(self.SLEEPING_BAG_ITEMS) do
        local count = (getItemCount and getItemCount(itemID)) or 0
        if count > 0 then
            hasBag = true
            bagItemID = itemID
            break
        end
    end

    local onCd = false
    local cdRem = 0
    local cdEnd = 0
    if hasBag and bagItemID and getItemCooldown then
        local start, dur = getItemCooldown(bagItemID)
        if start and dur and start > 0 and dur > 0 then
            cdEnd = start + dur
            local rem = cdEnd - now
            if rem > 0 then
                onCd = true
                cdRem = rem
            end
        end
    end

    self.state.sleepingBag.hasBag = hasBag
    self.state.sleepingBag.onCooldown = onCd
    self.state.sleepingBag.cooldownRemaining = cdRem
    self.state.sleepingBag.cooldownEnd = cdEnd
    self.state.sleepingBag.stacks = bagStacks
    self.state.sleepingBag.expires = bagExp
    self.state.sleepingBag.secondsLeft = (bagExp > now) and (bagExp - now) or 0

    self:ScheduleExpiryTimer()

    if self.UpdateDisplay then
        self:UpdateDisplay()
    end
end

function BR:GetFoodStatus()
    return self.state.food
end

function BR:GetSleepingBagStatus()
    return self.state.sleepingBag
end

function BR:IsInBattleground()
    if IsInInstance then
        local ok, inInst, instType = pcall(IsInInstance)
        if ok and inInst and (instType == "pvp" or instType == "arena") then
            return true
        end
    end
    if XToLevel.Lib and XToLevel.Lib.IsInBattleground then
        local ok, inBG = pcall(XToLevel.Lib.IsInBattleground, XToLevel.Lib)
        if ok and inBG then
            return true
        end
    end
    return false
end

function BR:IsInInstance()
    if IsInInstance then
        local ok, inInst, instType = pcall(IsInInstance)
        if ok and inInst and (instType == "party" or instType == "raid" or instType == "scenario" or instType == "dungeon") then
            return true
        end
    end
    return false
end

function BR:IsLocationAllowed()
    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
    if not p then return true end
    if p.disableInBattlegrounds and self:IsInBattleground() then
        return false
    end
    if p.disableInInstances and self:IsInInstance() then
        return false
    end
    return true
end

function BR:IsFoodWarningActive()
    if XToLevel.Player and XToLevel.Player.IsMaxLevel and XToLevel.Player:IsMaxLevel() then return false end
    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
    if p and (not p.enabled or not p.food) then return false end
    if not self:IsLocationAllowed() then return false end

    local now = (GetTime and GetTime()) or 0
    local hasFood = self.state.food.hasBuff
    if hasFood and self.state.food.expires and self.state.food.expires > 0 and now >= self.state.food.expires then
        hasFood = false
    end
    return not hasFood
end

function BR:IsSleepingBagWarningActive()
    if XToLevel.Player and XToLevel.Player.IsMaxLevel and XToLevel.Player:IsMaxLevel() then return false end
    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
    if p and (not p.enabled or not p.sleepingBag) then return false end
    if not self:IsLocationAllowed() then return false end
    if not self.state.sleepingBag.hasBag then return false end

    local now = (GetTime and GetTime()) or 0
    local onCd = self.state.sleepingBag.cooldownEnd and (self.state.sleepingBag.cooldownEnd > now)
    if p and p.checkCooldown and onCd then return false end

    local minStacks = (p and p.sleepingBagMinStacks) or 3
    local stacks = self.state.sleepingBag.stacks or 0
    if self.state.sleepingBag.expires and self.state.sleepingBag.expires > 0 and now >= self.state.sleepingBag.expires then
        stacks = 0
    end
    return stacks < minStacks
end

function BR:IsAnyWarningActive()
    return self:IsFoodWarningActive() or self:IsSleepingBagWarningActive()
end

function BR:ScheduleExpiryTimer()
    self.timerToken = (self.timerToken or 0) + 1
    local currentToken = self.timerToken

    if not C_Timer or not C_Timer.After then return end

    local now = (GetTime and GetTime()) or 0
    local nextDelay = nil

    
    if self.state.food.hasBuff and self.state.food.expires and self.state.food.expires > now then
        local delta = self.state.food.expires - now
        if not nextDelay or delta < nextDelay then
            nextDelay = delta
        end
    end

    
    if (self.state.sleepingBag.stacks or 0) > 0 and self.state.sleepingBag.expires and self.state.sleepingBag.expires > now then
        local delta = self.state.sleepingBag.expires - now
        if not nextDelay or delta < nextDelay then
            nextDelay = delta
        end
    end

    
    if self.state.sleepingBag.cooldownEnd and self.state.sleepingBag.cooldownEnd > now then
        local delta = self.state.sleepingBag.cooldownEnd - now
        if not nextDelay or delta < nextDelay then
            nextDelay = delta
        end
    end

    if nextDelay and nextDelay > 0 then
        local delay = nextDelay + 0.2
        C_Timer.After(delay, function()
            if self.timerToken ~= currentToken then
                return
            end
            self:OnExpiryTimerFired()
        end)
    end
end

function BR:OnExpiryTimerFired()
    if not (InCombatLockdown and InCombatLockdown()) then
        self:CheckBuffs()
    else
        local now = (GetTime and GetTime()) or 0
        if self.state.food.expires and self.state.food.expires > 0 and now >= self.state.food.expires then
            self.state.food.hasBuff = false
            self.state.food.secondsLeft = 0
        end
        if self.state.sleepingBag.expires and self.state.sleepingBag.expires > 0 and now >= self.state.sleepingBag.expires then
            self.state.sleepingBag.stacks = 0
            self.state.sleepingBag.secondsLeft = 0
        end
        if self.state.sleepingBag.cooldownEnd and now >= self.state.sleepingBag.cooldownEnd then
            self.state.sleepingBag.onCooldown = false
            self.state.sleepingBag.cooldownRemaining = 0
        end
        if self.UpdateDisplay then
            self:UpdateDisplay()
        end
        self:ScheduleExpiryTimer()
    end
end

function BR:OnCombatExit()
    self:CheckBuffs()

    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
    if not p or not p.enabled or (not p.chatAlert and not p.soundAlert) then return end
    if XToLevel.Player and XToLevel.Player.IsMaxLevel and XToLevel.Player:IsMaxLevel() then return end

    local now = (GetTime and GetTime()) or 0
    local throttleSec = ((p.throttleMinutes or 5) * 60)
    if (now - (self.state.lastAlertTime or 0)) < throttleSec then
        return
    end

    local foodWarn = self:IsFoodWarningActive()
    local bagWarn = self:IsSleepingBagWarningActive()

    if not foodWarn and not bagWarn then
        return
    end

    self.state.lastAlertTime = now

    local tag = "|ce5cc80ff[XToLevelF]|r "
    local locL = (ns and ns.L) or (XToLevel and XToLevel.L) or L

    if p.chatAlert and foodWarn and DEFAULT_CHAT_FRAME then
        local msg = locL["Missing Food Buff Chat Alert"] or "Missing Well Fed (+5% kill XP)!"
        DEFAULT_CHAT_FRAME:AddMessage(tag .. "|cffffaa00" .. msg .. "|r")
    end

    if p.chatAlert and bagWarn and DEFAULT_CHAT_FRAME then
        local template = locL["Sleeping Bag Chat Alert"] or "Cozy Sleeping Bag ready (%d/3 stacks Well-Rested)!"
        local msg = string.format(template, self.state.sleepingBag.stacks)
        DEFAULT_CHAT_FRAME:AddMessage(tag .. "|cffffaa00" .. msg .. "|r")
    end

    if p.soundAlert and PlaySound then
        local soundID = (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959
        pcall(PlaySound, soundID)
    end
end

function BR:CreateBadges()
    if self.badgeContainer then return end
    if not CreateFrame then return end

    local container = CreateFrame("Frame", "XToLevel_BuffReminderContainer", UIParent)
    container:SetSize(36, 18)
    self.badgeContainer = container

    
    local foodBtn = CreateFrame("Button", "XToLevel_BuffReminder_Food", container)
    foodBtn:SetSize(16, 16)
    foodBtn:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    local foodIcon = foodBtn:CreateTexture(nil, "ARTWORK")
    foodIcon:SetAllPoints()
    foodIcon:SetTexture(self.TEXTURE_MISSING_FOOD or "Interface\\AddOns\\XToLevelF\\textures\\wf_missing.tga")
    foodBtn.icon = foodIcon

    
    local function createRedBorder(btn)
        local border = {}
        local function makeLine(point1, rel1, x1, y1, point2, rel2, x2, y2)
            local t = btn:CreateTexture(nil, "OVERLAY", nil, 6)
            if t.SetPoint then
                t:SetPoint(point1, btn, rel1, x1, y1)
                t:SetPoint(point2, btn, rel2, x2, y2)
            end
            if t.SetColorTexture then
                t:SetColorTexture(1.0, 0.2, 0.2, 1.0)
            elseif t.SetTexture then
                t:SetTexture("Interface\\Buttons\\WHITE8X8")
                if t.SetVertexColor then t:SetVertexColor(1.0, 0.2, 0.2, 1.0) end
            end
            return t
        end
        border.top = makeLine("TOPLEFT", "TOPLEFT", 0, 0, "TOPRIGHT", "TOPRIGHT", 0, -1)
        border.bottom = makeLine("BOTTOMLEFT", "BOTTOMLEFT", 0, 1, "BOTTOMRIGHT", "BOTTOMRIGHT", 0, 0)
        border.left = makeLine("TOPLEFT", "TOPLEFT", 0, 0, "BOTTOMLEFT", "BOTTOMLEFT", 1, 0)
        border.right = makeLine("TOPRIGHT", "TOPRIGHT", -1, 0, "BOTTOMRIGHT", "BOTTOMRIGHT", 0, 0)
        return border
    end
    foodBtn.redBorder = createRedBorder(foodBtn)

    foodBtn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        local locL = (ns and ns.L) or (XToLevel and XToLevel.L) or L
        GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(locL["Missing Food Buff"] or "Missing Food Buff", 1.0, 0.82, 0.0)
        GameTooltip:AddLine(locL["Missing Food Buff Tooltip"] or "In WoW Forever, eating food grants +5% bonus XP from kills.", 1.0, 1.0, 1.0, true)
        GameTooltip:Show()
    end)
    foodBtn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    self.foodBadge = foodBtn

    
    local bagBtn = CreateFrame("Button", "XToLevel_BuffReminder_Bag", container)
    bagBtn:SetSize(16, 16)
    bagBtn:SetPoint("TOPLEFT", foodBtn, "TOPRIGHT", 2, 0)
    local bagIcon = bagBtn:CreateTexture(nil, "ARTWORK")
    bagIcon:SetAllPoints()
    bagIcon:SetTexture(self.TEXTURE_MISSING_RESTED or "Interface\\AddOns\\XToLevelF\\textures\\wr_missing.tga")
    bagBtn.icon = bagIcon

    local stackText = bagBtn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    stackText:SetPoint("BOTTOMRIGHT", bagBtn, "BOTTOMRIGHT", 2, -1)
    stackText:SetTextColor(1.0, 0.85, 0.2)
    self.bagStackText = stackText

    bagBtn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        local locL = (ns and ns.L) or (XToLevel and XToLevel.L) or L
        local bag = BR:GetSleepingBagStatus()
        local now = (GetTime and GetTime()) or 0
        local cdRem = (bag.cooldownEnd and bag.cooldownEnd > now) and (bag.cooldownEnd - now) or 0
        GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(locL["Cozy Sleeping Bag"] or "Cozy Sleeping Bag", 1.0, 0.82, 0.0)
        local tpl = locL["Cozy Sleeping Bag Tooltip"] or "Well-Rested: %d/3 stacks (+%d%% XP).\nRest in your Cozy Sleeping Bag to reach 3 stacks (+3% XP)."
        GameTooltip:AddLine(string.format(tpl, bag.stacks, bag.stacks), 1.0, 1.0, 1.0, true)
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
    self.bagBadge = bagBtn
end

function BR:UpdateDisplay(dockParent, skipBlockyRestack)
    local p = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.buffReminder
    local enabled = p and p.enabled and p.showBadges
    if XToLevel.Player and XToLevel.Player.IsMaxLevel and XToLevel.Player:IsMaxLevel() then
        enabled = false
    end

    local mode = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.mode

    
    local blocky = XToLevel.AverageFrameAPI and XToLevel.AverageFrameAPI["Blocky"]
    if blocky then
        if not blocky.buffFrame and blocky.InitializeBuffFrame then
            blocky:InitializeBuffFrame()
        end
        local oldVisible = blocky.playerBoxes and blocky.playerBoxes[8] and blocky.playerBoxes[8].visible
        local oldWidth = blocky.buffFrame and blocky.buffFrame.GetWidth and blocky.buffFrame:GetWidth()
        if blocky.UpdateBuffBlock then
            blocky:UpdateBuffBlock()
        end
        local anyWarning = self:IsAnyWarningActive()
        local newVisible = not not anyWarning
        local newWidth = blocky.buffFrame and blocky.buffFrame.GetWidth and blocky.buffFrame:GetWidth()
        local layoutChanged = (oldVisible ~= newVisible) or (oldWidth ~= newWidth)

        if not skipBlockyRestack and layoutChanged then
            local isBlockyShown = XToLevel_AverageFrame_Blocky_PlayerFrame and (
                (XToLevel_AverageFrame_Blocky_PlayerFrame.IsShown and XToLevel_AverageFrame_Blocky_PlayerFrame:IsShown()) or
                (XToLevel_AverageFrame_Blocky_PlayerFrame.IsVisible and XToLevel_AverageFrame_Blocky_PlayerFrame:IsVisible())
            )
            if blocky.StackPlayer and isBlockyShown then
                blocky:StackPlayer()
            end
        end
    end

    
    local blockyHandling = (mode == 1 and blocky and blocky.buffFrame ~= nil)
    if not blockyHandling and enabled and not self.badgeContainer and self.CreateBadges then
        self:CreateBadges()
    end

    if self.badgeContainer then
        if blockyHandling then
            self.badgeContainer:Hide()
            return
        end

        if not enabled then
            if self.foodBadge then self.foodBadge:Hide() end
            if self.bagBadge then self.bagBadge:Hide() end
            self.badgeContainer:Hide()
            return
        end

        local foodWarn = self:IsFoodWarningActive()
        local bagWarn = self:IsSleepingBagWarningActive()

        if not foodWarn and not bagWarn then
            if self.foodBadge then self.foodBadge:Hide() end
            if self.bagBadge then self.bagBadge:Hide() end
            self.badgeContainer:Hide()
            return
        end

        dockParent = dockParent or _G["XToLevel_AverageFrame_Classic"] or _G["XToLevel_AverageFrame_Blocky_PlayerFrame"]
        if dockParent and self.badgeContainer:GetParent() ~= dockParent then
            self.badgeContainer:SetParent(dockParent)
            self.badgeContainer:ClearAllPoints()
            self.badgeContainer:SetPoint("TOPRIGHT", dockParent, "TOPRIGHT", -2, -2)
            if self.badgeContainer.SetFrameLevel and dockParent.GetFrameLevel then
                self.badgeContainer:SetFrameLevel(dockParent:GetFrameLevel() + 5)
            end
        end

        if foodWarn then
            self.foodBadge:Show()
        else
            self.foodBadge:Hide()
        end

        if bagWarn then
            self.bagBadge:Show()
            local stacks = self.state.sleepingBag.stacks or 0
            if self.bagStackText then
                self.bagStackText:SetText(tostring(stacks) .. "/3")
            end
            if not foodWarn then
                self.bagBadge:ClearAllPoints()
                self.bagBadge:SetPoint("TOPLEFT", self.badgeContainer, "TOPLEFT", 0, 0)
            else
                self.bagBadge:ClearAllPoints()
                self.bagBadge:SetPoint("TOPLEFT", self.foodBadge, "TOPRIGHT", 2, 0)
            end
        else
            self.bagBadge:Hide()
        end

        local count = (foodWarn and 1 or 0) + (bagWarn and 1 or 0)
        if self.badgeContainer.SetWidth then
            self.badgeContainer:SetWidth(count == 2 and 34 or 16)
        elseif self.badgeContainer.SetSize then
            self.badgeContainer:SetSize(count == 2 and 34 or 16, 18)
        end

        self.badgeContainer:Show()
    end
end
