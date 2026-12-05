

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

XToLevel = XToLevel or { }
XToLevelF = XToLevel
XToLevel._ns = ns
if _G then _G.XToLevelF = XToLevel end
LibStub("AceEvent-3.0"):Embed(XToLevel)
XToLevel.frame = CreateFrame("FRAME", "XToLevelFrame", UIParent)

local getAddOnMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
XToLevel.version = (getAddOnMetadata and getAddOnMetadata(addonName or "XToLevelF", "Version")) or "Forever 1.16b"

local function IsSecret(v)
    if XToLevel and XToLevel.IsSecret then
        return XToLevel:IsSecret(v)
    end
    if v == nil then
        return false
    end
    if XToLevel and XToLevel.Lib and XToLevel.Lib.IsSecret then
        return XToLevel.Lib:IsSecret(v)
    end
    if canaccessvalue then
        local ok, accessible = pcall(canaccessvalue, v)
        if ok then return not accessible end
    end
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, v)
        if ok and secret then return true end
    end
    if issecrettable and type(v) == "table" then
        local ok, secretTable = pcall(issecrettable, v)
        if ok and secretTable then return true end
    end
    return false
end

local silentSuppressionExpiry = 0
local suppressedPlayedLines = 0
local original_ChatFrame_DisplayTimePlayed = ChatFrame_DisplayTimePlayed

local mutedChatFrames = {}
local requestPending = false
local requestSerial = 0

local function ForEachChatFrame(callback)
    if type(callback) ~= "function" then return end
    if ChatFrameUtil and type(ChatFrameUtil.ForEachChatFrame) == "function" then
        local ok = pcall(ChatFrameUtil.ForEachChatFrame, callback)
        if ok then return end
    end
    local num = NUM_CHAT_WINDOWS or 10
    for i = 1, num do
        local cf = _G["ChatFrame" .. i]
        if cf and type(cf) == "table" and cf.IsEventRegistered then
            callback(cf)
        end
    end
    if DEFAULT_CHAT_FRAME and type(DEFAULT_CHAT_FRAME) == "table" and DEFAULT_CHAT_FRAME.IsEventRegistered then
        local visited = false
        for i = 1, num do
            if _G["ChatFrame" .. i] == DEFAULT_CHAT_FRAME then
                visited = true
                break
            end
        end
        if not visited then
            callback(DEFAULT_CHAT_FRAME)
        end
    end
end

local function RestoreTimePlayedChat(serial)
    if not requestPending then return end
    if type(serial) == "number" and serial ~= requestSerial then return end

    for _, chatFrame in ipairs(mutedChatFrames) do
        if chatFrame and chatFrame.RegisterEvent then
            pcall(chatFrame.RegisterEvent, chatFrame, "TIME_PLAYED_MSG")
        end
    end

    mutedChatFrames = {}
    requestPending = false
end

local function ScheduleRestoreTimePlayedChat(serial)
    if type(serial) ~= "number" then
        serial = nil
    end
    local targetSerial = serial or requestSerial
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, function()
            RestoreTimePlayedChat(targetSerial)
        end)
    else
        RestoreTimePlayedChat(targetSerial)
    end
end

local function MuteTimePlayedChat()
    if requestPending then
        RestoreTimePlayedChat(requestSerial)
    end

    requestPending = true
    requestSerial = requestSerial + 1
    local currentSerial = requestSerial
    mutedChatFrames = {}

    ForEachChatFrame(function(chatFrame)
        if chatFrame and chatFrame.IsEventRegistered and chatFrame:IsEventRegistered("TIME_PLAYED_MSG") then
            if chatFrame.UnregisterEvent then
                chatFrame:UnregisterEvent("TIME_PLAYED_MSG")
                table.insert(mutedChatFrames, chatFrame)
            end
        end
    end)

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(10, function()
            RestoreTimePlayedChat(currentSerial)
        end)
    elseif XToLevel and XToLevel.timer and XToLevel.timer.ScheduleTimer then
        XToLevel.timer:ScheduleTimer(function()
            RestoreTimePlayedChat(currentSerial)
        end, 10)
    end

    return currentSerial
end

local playedRestoreFrame = CreateFrame and CreateFrame("Frame")
if playedRestoreFrame and playedRestoreFrame.RegisterEvent and playedRestoreFrame.SetScript then
    playedRestoreFrame:RegisterEvent("TIME_PLAYED_MSG")
    playedRestoreFrame:SetScript("OnEvent", function()
        ScheduleRestoreTimePlayedChat()
    end)
end

local function IsSilentPlayedSuppressed()
    local now = (GetTime and GetTime()) or (time and time()) or 0
    return now <= silentSuppressionExpiry
end

local function BuildEscapedPattern(fmt)
    if not fmt or type(fmt) ~= "string" or fmt == "" then return nil end
    local p = string.gsub(fmt, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    p = string.gsub(p, "%%%%s", ".*")
    p = string.gsub(p, "%%%%d", "%%d+")
    return p
end

local cachedTotalPlayedPattern = nil
local cachedLevelPlayedPattern = nil

local function IsPlayedChatMessage(msg)
    if not msg or type(msg) ~= "string" then return false end
    if TIME_PLAYED_TOTAL then
        if not cachedTotalPlayedPattern then
            cachedTotalPlayedPattern = BuildEscapedPattern(TIME_PLAYED_TOTAL)
        end
        if cachedTotalPlayedPattern and string.find(msg, cachedTotalPlayedPattern) then return true end
    end
    if TIME_PLAYED_LEVEL then
        if not cachedLevelPlayedPattern then
            cachedLevelPlayedPattern = BuildEscapedPattern(TIME_PLAYED_LEVEL)
        end
        if cachedLevelPlayedPattern and string.find(msg, cachedLevelPlayedPattern) then return true end
    end
    
    if string.find(msg, "Total time played:", 1, true) or string.find(msg, "Time played this level:", 1, true) then
        return true
    end
    return false
end

local function Hooked_ChatFrame_DisplayTimePlayed(...)
    if IsSilentPlayedSuppressed() then
        suppressedPlayedLines = suppressedPlayedLines + 1
        if suppressedPlayedLines >= 2 then
            silentSuppressionExpiry = 0
        end
        return
    end
    if original_ChatFrame_DisplayTimePlayed then
        return original_ChatFrame_DisplayTimePlayed(...)
    end
end

local function ChatFrameSystemFilter(frame, event, msg, ...)
    if IsSilentPlayedSuppressed() and IsPlayedChatMessage(msg) then
        suppressedPlayedLines = suppressedPlayedLines + 1
        if suppressedPlayedLines >= 2 then
            silentSuppressionExpiry = 0
        end
        return true
    end
    return false, msg, ...
end

local function InstallChatFrameHook()
    if type(ChatFrame_DisplayTimePlayed) == "function" and ChatFrame_DisplayTimePlayed ~= Hooked_ChatFrame_DisplayTimePlayed then
        original_ChatFrame_DisplayTimePlayed = ChatFrame_DisplayTimePlayed
        ChatFrame_DisplayTimePlayed = Hooked_ChatFrame_DisplayTimePlayed
        if XToLevel then
            XToLevel.hookedChatFrameDisplayTimePlayed = true
        end
    end
    if ChatFrame_AddMessageEventFilter and not (XToLevel and XToLevel.installedChatFrameFilter) then
        ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", ChatFrameSystemFilter)
        if XToLevel then
            XToLevel.installedChatFrameFilter = true
        end
    end
end

XToLevel.InstallChatFrameHook = InstallChatFrameHook
XToLevel.IsSilentPlayedSuppressed = IsSilentPlayedSuppressed
XToLevel.IsPlayedChatMessage = IsPlayedChatMessage
XToLevel.MuteTimePlayedChat = MuteTimePlayedChat
XToLevel.RestoreTimePlayedChat = RestoreTimePlayedChat
XToLevel.ScheduleRestoreTimePlayedChat = ScheduleRestoreTimePlayedChat
XToLevel.ForEachChatFrame = ForEachChatFrame
InstallChatFrameHook()

local lastAttemptedEvent = nil
local lastAttemptedTarget = nil
local aceEventOriginalOnUsed = nil

local function IsDebugEnabled()
    return not not (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general
        and XToLevel.db.profile.general.showDebug)
end

local forbiddenFrame = CreateFrame("Frame")
forbiddenFrame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
forbiddenFrame:SetScript("OnEvent", function(self, event, addonName, addonFunc)
    if IsDebugEnabled() and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[XToLevelF Security Warning]|r Action Forbidden for '" .. tostring(addonName) .. "' calling '" .. tostring(addonFunc) .. "' while registering event: |cFFFFFF00" .. tostring(lastAttemptedEvent) .. "|r (Target: " .. tostring(lastAttemptedTarget) .. ")")
    end
end)

function XToLevel:InstallDebugProbes()
    if aceEventOriginalOnUsed ~= nil then return end

    local AceEventLib = LibStub:GetLibrary("AceEvent-3.0", true)
    if not (AceEventLib and AceEventLib.events and AceEventLib.events.OnUsed) then return end

    aceEventOriginalOnUsed = AceEventLib.events.OnUsed
    AceEventLib.events.OnUsed = function(registry, target, eventname)
        local isDebug = IsDebugEnabled()

        local targetName = (type(target) == "table" and (target.name or (target.GetName and target:GetName()) or tostring(target))) or tostring(target)
        lastAttemptedEvent = eventname
        lastAttemptedTarget = targetName

        if isDebug and DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00CCFF[XToLevelF Debug]|r Registering event: |cFFFFFF00" .. tostring(eventname) .. "|r for target: |cFF33FF33" .. targetName .. "|r")
        end

        local ok, err = pcall(aceEventOriginalOnUsed, registry, target, eventname)
        if not ok then
            if isDebug and DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF Debug] RegisterEvent FORBIDDEN/FAILED:|r " .. tostring(eventname) .. " (target: " .. targetName .. ")\n|cFFFF9999Error:|r " .. tostring(err) .. "\n|cFFCCCCCCStack:|r\n" .. tostring(debugstack(2, 6, 2)))
            end
        end
    end
end

function XToLevel:UninstallDebugProbes()
    if aceEventOriginalOnUsed == nil then return end

    local AceEventLib = LibStub:GetLibrary("AceEvent-3.0", true)
    if AceEventLib and AceEventLib.events and AceEventLib.events.OnUsed then
        AceEventLib.events.OnUsed = aceEventOriginalOnUsed
    end
    aceEventOriginalOnUsed = nil
end

function XToLevel:SyncDebugProbes()
    if IsDebugEnabled() then
        self:InstallDebugProbes()
    else
        self:UninstallDebugProbes()
    end
end

XToLevel.timer = LibStub:GetLibrary("AceTimer-3.0")
local wipe = _G.wipe or table.wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

XToLevel.playerHasXpLossRequest = false
XToLevel.playerHasResurrectRequest = false
XToLevel.hasLfgProposalSucceeded = false
XToLevel.onUpdateTotal = 0

XToLevel.compressdata = true

XToLevel.questTitlesCache = {}
XToLevel.questLevelsCache = {}
XToLevel.mobLevelsCache = {}
XToLevel.pendingQuestCompletions = {}
XToLevel.lastQuestDialogTitle = nil
XToLevel.lastQuestCompletedLevel = nil
XToLevel.pendingGenericXPTimer = nil
XToLevel.pendingGenericXP = nil

function XToLevel:SetLastQuestCompleted(title, xp, questID, questLevel)
    title = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title
    if not title or title == "" then title = "Unknown" end
    
    local qLvl = questLevel
    if not qLvl and questID then
        qLvl = XToLevel.questLevelsCache[questID] or (C_QuestLog and C_QuestLog.GetQuestDifficultyLevel and C_QuestLog.GetQuestDifficultyLevel(questID))
    end
    if not qLvl and XToLevel.questLevelsCache[title] then
        qLvl = XToLevel.questLevelsCache[title]
    end

    if questID then
        XToLevel.questTitlesCache[questID] = title
        if qLvl then XToLevel.questLevelsCache[questID] = qLvl end
    end
    if qLvl then
        XToLevel.questLevelsCache[title] = qLvl
    end
    
    XToLevel.lastQuestCompletedTitle = title
    XToLevel.lastQuestCompletedLevel = qLvl
    XToLevel.lastQuestDialogTitle = title
    
    table.insert(XToLevel.pendingQuestCompletions, {
        title = title,
        xp = tonumber(xp) or 0,
        questLevel = qLvl,
        time = GetTime(),
        consumed = false
    })
    while #XToLevel.pendingQuestCompletions > 10 do
        table.remove(XToLevel.pendingQuestCompletions, 1)
    end
end

function XToLevel:PopCompletedQuestTitle(xp)
    local now = GetTime()
    local chosenIdx = nil
    local resolution = nil
    
    
    if xp and xp > 0 and #XToLevel.pendingQuestCompletions > 0 then
        for i = #XToLevel.pendingQuestCompletions, 1, -1 do
            local item = XToLevel.pendingQuestCompletions[i]
            if not item.consumed and (now - item.time) <= 15 and item.xp == xp then
                chosenIdx = i
                resolution = "exact"
                break
            end
        end
    end
    
    
    if not chosenIdx and #XToLevel.pendingQuestCompletions > 0 then
        for i = #XToLevel.pendingQuestCompletions, 1, -1 do
            local item = XToLevel.pendingQuestCompletions[i]
            if not item.consumed and (now - item.time) <= 5 then
                chosenIdx = i
                resolution = (item.title == "Unknown") and "unresolved" or "fuzzy"
                break
            end
        end
    end
    
    local title = nil
    local qLvl = nil
    if chosenIdx then
        title = XToLevel.pendingQuestCompletions[chosenIdx].title
        qLvl = XToLevel.pendingQuestCompletions[chosenIdx].questLevel
        table.remove(XToLevel.pendingQuestCompletions, chosenIdx)
    end
    
    if not title or title == "" then
        title = XToLevel.lastQuestCompletedTitle or XToLevel.lastQuestDialogTitle or (GetTitleText and GetTitleText()) or (GetTitle and GetTitle())
        qLvl = qLvl or XToLevel.lastQuestCompletedLevel
        resolution = resolution or "fallback"
    else
        resolution = resolution or "exact"
    end
    
    local cleanTitle = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title or "Unknown Quest"
    if not qLvl and XToLevel.questLevelsCache then
        qLvl = XToLevel.questLevelsCache[cleanTitle]
    end

    XToLevel.lastQuestCompletedTitle = nil
    XToLevel.lastQuestCompletedLevel = nil
    XToLevel.lastQuestDialogTitle = nil
    return cleanTitle, qLvl, resolution or "fallback"
end

if hooksecurefunc then
    hooksecurefunc("GetQuestReward", function(choiceIndex)
        local title = (GetTitleText and GetTitleText()) or (GetTitle and GetTitle()) or (QuestInfoFrame and QuestInfoFrame.title and QuestInfoFrame.title:GetText())
        if title and title ~= "" then
            XToLevel:SetLastQuestCompleted(title)
        end
    end)
    hooksecurefunc("CompleteQuest", function()
        local title = (GetTitleText and GetTitleText()) or (GetTitle and GetTitle()) or (QuestInfoFrame and QuestInfoFrame.title and QuestInfoFrame.title:GetText())
        if title and title ~= "" then
            XToLevel:SetLastQuestCompleted(title)
        end
    end)
    if C_QuestLog and C_QuestLog.CompleteQuest then
        hooksecurefunc(C_QuestLog, "CompleteQuest", function(questID)
            if questID then
                local title = (C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)) or (QuestUtils_GetQuestName and QuestUtils_GetQuestName(questID)) or XToLevel.questTitlesCache[questID]
                if title and title ~= "" then
                    XToLevel:SetLastQuestCompleted(title, 0, questID)
                end
            end
        end)
    end
end

XToLevel.knownEventsCache = {}

function XToLevel:IsEventValid(event)
    if not event or event == "" or event == "COMBAT_LOG_EVENT_UNFILTERED" then
        return false
    end
    self.knownEventsCache = self.knownEventsCache or {}
    if self.knownEventsCache[event] ~= nil then
        return self.knownEventsCache[event]
    end
    if C_EventUtils and C_EventUtils.IsEventValid then
        local ok, valid = pcall(C_EventUtils.IsEventValid, event)
        if ok and type(valid) == "boolean" then
            self.knownEventsCache[event] = valid
            return valid
        end
    end
    if not self.eventProbeFrame and CreateFrame then
        self.eventProbeFrame = CreateFrame("Frame")
    end
    local probe = self.eventProbeFrame
    if probe and probe.RegisterEvent then
        local ok = pcall(probe.RegisterEvent, probe, event)
        if ok then
            pcall(probe.UnregisterEvent, probe, event)
            self.knownEventsCache[event] = true
            return true
        else
            self.knownEventsCache[event] = false
            return false
        end
    end
    return false
end

function XToLevel:RegisterOptionalEvent(event, method)
    if self:IsEventValid(event) then
        return self:RegisterEvent(event, method)
    end
    return false
end

function XToLevel:RegisterEvents(level)
	if not level then
		level = UnitLevel("player")
	end

    
    if level < XToLevel.Player:GetMaxLevel() then
	    self:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN", "OnChatXPGain");
	    self:RegisterEvent("CHAT_MSG_OPENING", "OnChatMsgOpening");
		self:RegisterEvent("CHAT_MSG_SKILL", "OnChatMsgSkill"); 
	    self:RegisterEvent("CHAT_MSG_SYSTEM", "OnChatMsgSystem");
	    self:RegisterEvent("QUEST_ACCEPTED", "OnQuestAccepted"); 
	    self:RegisterEvent("QUEST_TURNED_IN", "OnQuestTurnedIn"); 
	    self:RegisterEvent("QUEST_COMPLETE", "OnQuestComplete"); 
	    self:RegisterEvent("QUEST_LOG_UPDATE", "OnQuestLogUpdate"); 
	    
	    self:RegisterEvent("PLAYER_LEVEL_UP", "OnPlayerLevelUp");
	    self:RegisterEvent("PLAYER_XP_UPDATE", "OnPlayerXPUpdate");
	    self:RegisterEvent("UPDATE_EXHAUSTION", "OnUpdateExhaustion");
	    
	    self:RegisterEvent("UNIT_PET", "OnUnitPet");
	    self:RegisterEvent("UNIT_PET_EXPERIENCE", "OnUnitPetExperience");
	    self:RegisterEvent("PET_UI_UPDATE", "OnPetUiUpdate");
	    
	    self:RegisterEvent("PLAYER_ENTERING_BATTLEGROUND", "OnPlayerEnteringBattleground");
	    self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnPlayerEnteringWorld");
	    self:RegisterEvent("GROUP_ROSTER_UPDATE", "OnPartyMembersChanged");
	    self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "OnAreaChanged");
	    self:RegisterEvent("ZONE_CHANGED_INDOORS", "OnAreaChanged");
	    self:RegisterEvent("ZONE_CHANGED", "OnAreaChanged");
	    
	    self:RegisterEvent("PLAYER_UNGHOST", "OnPlayerUnghost");
	    self:RegisterEvent("CONFIRM_XP_LOSS", "OnConfirmXpLoss");
	    self:RegisterEvent("RESURRECT_REQUEST", "OnResurrectRequest");
	    self:RegisterEvent("PLAYER_ALIVE", "OnPlayerAlive");
        self:RegisterEvent("PLAYER_DEAD", "OnPlayerDead");
        self:RegisterEvent("PLAYER_TARGET_CHANGED", "OnPlayerTargetChanged");
        
        
        
        self:RegisterOptionalEvent("PLAYER_REGEN_DISABLED", "OnPlayerRegenDisabled");
        self:RegisterOptionalEvent("PLAYER_REGEN_ENABLED", "OnPlayerRegenEnabled");
        self:RegisterOptionalEvent("PLAYER_STARTED_MOVING", "OnPlayerStartedMoving");
        self:RegisterOptionalEvent("PLAYER_STOPPED_MOVING", "OnPlayerStoppedMoving");
	    self:RegisterEvent("LFG_PROPOSAL_SUCCEEDED", "OnLfgProposalSucceeded")
		self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", "OnEquipmentChanged")

        
        self:RegisterEvent("UNIT_AURA", "OnUnitAura")
        self:RegisterEvent("BAG_UPDATE", "OnBagUpdate")
        self:RegisterOptionalEvent("BAG_UPDATE_DELAYED", "OnBagUpdate")

        
        self:RegisterOptionalEvent("DAMAGE_METER_CURRENT_SESSION_UPDATED", "OnDamageMeterSessionUpdated")
        self:RegisterOptionalEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", "OnDamageMeterSessionUpdated")
        self:RegisterOptionalEvent("DEATH_RECAP_DISPLAY_READY", "OnDeathRecapReady")
        self:RegisterOptionalEvent("GET_ITEM_INFO_RECEIVED", "OnGetItemInfoReceived")
    end

    self:RegisterEvent("TIME_PLAYED_MSG", "OnTimePlayedMsg")
    
    
    SLASH_XTOLEVELF1 = "/xtolevelf";
    SLASH_XTOLEVELF2 = "/xtlf";
    SLASH_XTOLEVELF3 = "/xtl";
    SlashCmdList["XTOLEVELF"] = function(arg1) XToLevel:OnSlashCommand(arg1) end
    SlashCmdList["XTOLEVEL"] = SlashCmdList["XTOLEVELF"]
end

function XToLevel:UnregisterEvents()
    self:UnregisterAllEvents()
    self:RegisterEvent("PLAYER_LOGIN", "OnPlayerLogin")
end

function XToLevel:UpdateCharacterManifest()
    if not self.db or not self.db.char then return end
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    local fullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")) or UnitName("player")
    self.db.char.info = self.db.char.info or {}
    if fullName and not IsSecret(fullName) and fullName ~= "" and fullName ~= "Unknown" and fullName ~= "Unknown Being" then
        self.db.char.info.name = fullName
    end
    local realm = GetRealmName() or ""
    if realm == "" and GetNormalizedRealmName then
        realm = GetNormalizedRealmName() or ""
    end
    if realm ~= "" and not IsSecret(realm) then
        self.db.char.info.realm = realm
    end
    if not IsSecret(class) and class then
        self.db.char.info.class = class
    else
        self.db.char.info.class = self.db.char.info.class or "WARRIOR"
    end
    if not IsSecret(race) and race then
        self.db.char.info.race = race
    else
        self.db.char.info.race = self.db.char.info.race or ""
    end
    local pLevel = UnitLevel("player")
    if not IsSecret(pLevel) and type(pLevel) == "number" then
        self.db.char.info.level = pLevel
    else
        self.db.char.info.level = self.db.char.info.level or 1
    end
    self.db.char.info.lastUpdated = time()
end

function XToLevel:DetectSlashCommandConflicts()
    if type(_G) ~= "table" then return {} end

    
    
    local mine = { ["/xtolevelf"] = true, ["/xtlf"] = true, ["/xtl"] = true }
    local ownGlobals = { ["SLASH_XTOLEVELF1"] = true, ["SLASH_XTOLEVELF2"] = true, ["SLASH_XTOLEVELF3"] = true, ["SLASH_XTOLEVEL1"] = true, ["SLASH_XTOLEVEL2"] = true }

    local conflicts = {}
    for name, value in pairs(_G) do
        if type(name) == "string" and type(value) == "string"
            and name:sub(1, 6) == "SLASH_" and not ownGlobals[name] then
            local cmd = value:lower()
            if mine[cmd] then
                conflicts[#conflicts + 1] = { command = cmd, global = name }
            end
        end
    end

    
    
    
    table.sort(conflicts, function(a, b)
        if a.command ~= b.command then return a.command < b.command end
        return a.global < b.global
    end)

    for _, c in ipairs(conflicts) do
        
        
        
        local owner = (c.global:match("^SLASH_(.+)$") or c.global):gsub("%d+$", "")
        local msg = (L and L["Slash Command Conflict"]) or "Slash Command Conflict"
        
        
        
        
        local subs = { c.command, owner }
        local i = 0
        msg = msg:gsub("%%s", function()
            i = i + 1
            return subs[i] or ""
        end)
        if XToLevel.Messages and XToLevel.Messages.Print then
            XToLevel.Messages:Print("|cFFaaaaaaXToLevelF - |r|cFFFFD100" .. msg .. "|r")
        end
    end

    return conflicts
end

function XToLevel:OnPlayerLogin()
    self.db = LibStub("AceDB-3.0"):New("XToLevelFDB", self.Config:GetDefaults(), true)
    XToLevel.Config:Verify("login")
    self:UpdateCharacterManifest()
    self:RegisterEvents()

    
    
    local refreshFn = (ns and ns.RefreshSupportedLocales) or (XToLevel and XToLevel.RefreshSupportedLocales) or RefreshSupportedLocales
    if refreshFn then refreshFn() end

    local locSource = (ns and ns.LOCALE) or (XToLevel and XToLevel.LOCALE) or LOCALE or {}
    local resolvedL = locSource[XToLevel.db.profile.general.displayLocale]
    if resolvedL == nil then
        console:log("Attempted to load unknow locale '" .. tostring(XToLevel.db.profile.general.displayLocale) .."'. Falling back on 'enUS'.")
        resolvedL = locSource["enUS"]
        XToLevel.db.profile.general.displayLocale = "enUS"
        if resolvedL == nil then
            XToLevel.Messages:Print("|cFFaaaaaaXToLevelF - |r|cFFFF5533Fatal error:|r Locale files not found. (Try re-installing the addon.)")
            return;
        end
    end
    if locSource["enUS"] then
        setmetatable(locSource["enUS"], {
            __index = function(t, k)
                return k
            end
        })
    end
    if resolvedL ~= locSource["enUS"] and locSource["enUS"] then
        setmetatable(resolvedL, {
            __index = locSource["enUS"]
        })
    else
        setmetatable(resolvedL, {
            __index = function(t, k)
                return k
            end
        })
    end
    if ns then ns.L = resolvedL end
    XToLevel.L = resolvedL

    
    if ns then ns.LOCALE = nil end
    if XToLevel then XToLevel.LOCALE = nil end
    LOCALE = nil
    if _G then
        _G.LOCALE = nil
        _G.RefreshSupportedLocales = nil
        _G.LOCALE_SUPPORTED = nil
        if _G.L == resolvedL or _G.L == locSource then
            _G.L = nil
        end
        if _G.console == console then
            _G.console = nil
        end
        _G.RequestTimePlayedSilently = nil
    end
    
    XToLevel.Player:Initialize(XToLevel.db.char.data.killAverage, XToLevel.db.char.data.questAverage)
    XToLevel.Pet:Initialize(XToLevel.db.char.pet.killAverage)
    XToLevel.Config:Initialize()
    
    
    
    
    
    
    
    if XToLevel.Player and XToLevel.Player.FlushStalePendingDeath then
        XToLevel.Player:FlushStalePendingDeath()
    end
    
    
    InstallChatFrameHook()

    if self.IsTimePlayedNeeded and self:IsTimePlayedNeeded() then
        if UnitLevel("player") < XToLevel.Player:GetMaxLevel() then
            self.timer:ScheduleTimer(function() XToLevel.TimePlayedTriggerCallback() end, 2)
        else
            XToLevel.db.profile.timer.enabled = false
            self.timer:ScheduleTimer(function() XToLevel.TimePlayedTriggerCallback() end, 2)
        end
    elseif UnitLevel("player") >= XToLevel.Player:GetMaxLevel() then
        XToLevel.db.profile.timer.enabled = false
    end

    if self.timePlayedSchedule and self.timer and self.timer.CancelTimer then
        self.timer:CancelTimer(self.timePlayedSchedule)
        self.timePlayedSchedule = nil
    end
    

    
    XToLevel.LDB:Initialize()
    if XToLevel.GhostRace then
        XToLevel.GhostRace:Initialize()
    end
    XToLevel.Average:Initialize()
	XToLevel.Tooltip:Initialize()
    if XToLevel.DeathMarks and XToLevel.DeathMarks.Initialize then
        XToLevel.DeathMarks:Initialize()
    end
    if XToLevel.BuffReminder and XToLevel.BuffReminder.Initialize then
        XToLevel.BuffReminder:Initialize()
    end
    self:InitStateBuffer()
    self:InitPartyStateSync()

    
    self:SyncDebugProbes()

    
    self:ShowOnboardingHintIfNeeded()

    
    
    self:DetectSlashCommandConflicts()
end

function XToLevel:OnEquipmentChanged(event, slot, hasItem)
	if slot == 3 or slot == 5 or slot == 11 or slot == 12 then
		table.wipe(XToLevel.Tooltip.OnShow_XpData)
        if XToLevel.Lib and XToLevel.Lib.InvalidateHeirloomCache then
            XToLevel.Lib:InvalidateHeirloomCache()
        end
	end
    if XToLevel.Player and XToLevel.Player.OnEquipmentChanged then
        XToLevel.Player:OnEquipmentChanged(slot)
    end
end

function XToLevel:OnGetItemInfoReceived(event, itemID, success)
    if XToLevel.Visualizer and XToLevel.Visualizer.OnGetItemInfoReceived then
        XToLevel.Visualizer:OnGetItemInfoReceived(itemID, success)
    end
end

function XToLevel:OnUnitAura(event, unit)
    if unit == "player" then
        if XToLevel.Player and XToLevel.Player.UpdateConsumptionState then
            XToLevel.Player:UpdateConsumptionState()
        end
        if XToLevel.BuffReminder then
            if XToLevel.BuffReminder.QueueCheckBuffs then
                XToLevel.BuffReminder:QueueCheckBuffs()
            elseif XToLevel.BuffReminder.CheckBuffs then
                XToLevel.BuffReminder:CheckBuffs()
            end
        end
    end
end

function XToLevel:OnBagUpdate(event, bagID)
    if XToLevel.BuffReminder then
        if XToLevel.BuffReminder.QueueCheckBuffs then
            XToLevel.BuffReminder:QueueCheckBuffs()
        elseif XToLevel.BuffReminder.CheckBuffs then
            XToLevel.BuffReminder:CheckBuffs()
        end
    end
end
function XToLevel:OnPlayerTargetChanged(event)
    local hasTarget = false
    if UnitExists then
        local exists = UnitExists("target")
        if not IsSecret(exists) and exists == true then hasTarget = true end
    end
    local canAttack = false
    if hasTarget and UnitCanAttack then
        local ca = UnitCanAttack("player", "target")
        if not IsSecret(ca) and ca == true then canAttack = true end
    end
    local isDead = false
    if hasTarget and UnitIsDead then
        local d = UnitIsDead("target")
        if not IsSecret(d) and d == true then isDead = true end
    end

    if hasTarget and canAttack and not isDead then
        local target = "target"
        local classif = nil
        if UnitClassification then
            local c = UnitClassification(target)
            if not IsSecret(c) and type(c) == "string" and c ~= "" then classif = c end
        end

        local tName = nil
        if UnitName then
            local n = UnitName(target)
            if not IsSecret(n) and type(n) == "string" and n ~= "" then tName = n end
        end

        local tLevel = nil
        if UnitLevel then
            local l = UnitLevel(target)
            if not IsSecret(l) and type(l) == "number" then tLevel = l end
        end

        local isPlayer = false
        if UnitIsPlayer then
            local p = UnitIsPlayer(target)
            if not IsSecret(p) and p == true then isPlayer = true end
        end

        local now = (GetTime and GetTime()) or time()
        local targetingMe = false
        if UnitIsUnit then
            local u = UnitIsUnit("targettarget", "player")
            if not IsSecret(u) and u == true then targetingMe = true end
        end

        self.lastTargetThreat = {
            name = tName,
            level = tLevel,
            isElite = (classif == "elite" or classif == "worldboss" or classif == "rareelite"),
            type = isPlayer and "Player" or "NPC",
            cause = "Combat",
            isTargetingPlayer = targetingMe,
            time = now,
        }
        if tName and tLevel and tLevel > 0 then
            if not XToLevel.mobLevelsCache then XToLevel.mobLevelsCache = {} end
            pcall(function()
                XToLevel.mobLevelsCache[tName] = tLevel
            end)
        end
    end
end

function XToLevel:OnPlayerRegenDisabled(event)
    if XToLevel.Player and XToLevel.Player.SetActivityState then
        XToLevel.Player:SetActivityState("combat", true)
        if XToLevel.Player.activity then
            if XToLevel.Player.activity.eating then
                XToLevel.Player:SetActivityState("eating", false)
            end
            if XToLevel.Player.activity.drinking then
                XToLevel.Player:SetActivityState("drinking", false)
            end
        end
    end
end

function XToLevel:OnPlayerRegenEnabled(event)
    if XToLevel.Player and XToLevel.Player.SetActivityState then
        XToLevel.Player:SetActivityState("combat", false)
    end

    if self.pendingMaxLevelEvents then
        local lvl = self.pendingMaxLevelEvents
        self.pendingMaxLevelEvents = nil
        self:UnregisterEvents()
        self:RegisterEvents(lvl)
    end
    if XToLevel.Player and XToLevel.Player.CheckCombatHealth then
        XToLevel.Player:CheckCombatHealth()
    end
    if XToLevel.BuffReminder and XToLevel.BuffReminder.OnCombatExit then
        XToLevel.BuffReminder:OnCombatExit()
    end
end

function XToLevel:OnPlayerStartedMoving(event)
    if XToLevel.Player and XToLevel.Player.SetActivityState then
        XToLevel.Player:SetActivityState("moving", true)
    end
end

function XToLevel:OnPlayerStoppedMoving(event)
    if XToLevel.Player and XToLevel.Player.SetActivityState then
        XToLevel.Player:SetActivityState("moving", false)
    end
end

XToLevel.stateBuffer = {}
XToLevel.pollConsumers = {}
XToLevel.pollTicker = nil
XToLevel.pollFallbackFrame = nil

function XToLevel:IsSecret(v)
    if v == nil then
        return false
    end
    if XToLevel and XToLevel.Lib and XToLevel.Lib.IsSecret then
        return XToLevel.Lib:IsSecret(v)
    end
    if canaccessvalue then
        local ok, accessible = pcall(canaccessvalue, v)
        if ok then return not accessible end
    end
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, v)
        if ok and secret then return true end
    end
    if issecrettable and type(v) == "table" then
        local ok, secretTable = pcall(issecrettable, v)
        if ok and secretTable then return true end
    end
    return false
end

function XToLevel:RegisterPollConsumer(name, callback, isRelevant)
    if type(name) ~= "string" or type(callback) ~= "function" then return end
    self.pollConsumers[name] = { callback = callback, isRelevant = isRelevant }
    self:UpdateScheduler()
end

function XToLevel:UnregisterPollConsumer(name)
    self.pollConsumers[name] = nil
    self:UpdateScheduler()
end

function XToLevel:HasRelevantPollConsumers()
    
    
    
    if XToLevel.Lib and XToLevel.Lib.ShouldPoll and not XToLevel.Lib:ShouldPoll() then
        return false
    end

    for _, consumer in pairs(self.pollConsumers or {}) do
        local relevant = consumer.isRelevant
        if relevant == nil then
            return true
        else
            local ok, res = pcall(relevant)
            if ok and res then
                return true
            end
        end
    end
    return false
end

function XToLevel:UpdateScheduler()
    local shouldRun = self:HasRelevantPollConsumers()
    if not shouldRun then
        if self.pollTicker and self.pollTicker.Cancel then self.pollTicker:Cancel() end
        self.pollTicker = nil
        if self.pollFallbackFrame then self.pollFallbackFrame:Hide() end
        return
    end

    if self.pollTicker then return end
    if C_Timer and C_Timer.NewTicker then
        self.pollTicker = C_Timer.NewTicker(1.5, function() XToLevel:RunPollConsumers() end)
    elseif CreateFrame then
        if self.pollFallbackFrame then
            self.pollFallbackFrame:Show()
            return
        end

        local elapsed = 0
        local frame = CreateFrame("Frame")
        self.pollFallbackFrame = frame
        frame:SetScript("OnUpdate", function(_, delta)
            elapsed = elapsed + delta
            if elapsed >= 1.5 then
                elapsed = 0
                XToLevel:RunPollConsumers()
            end
        end)
    end
end

function XToLevel:RunPollConsumers()
    for name, consumer in pairs(self.pollConsumers or {}) do
        local isRel = true
        if consumer.isRelevant then
            local ok, res = pcall(consumer.isRelevant)
            isRel = ok and res
        end
        if isRel then
            local ok, err = pcall(consumer.callback)
            if not ok and ((IsDebugEnabled and IsDebugEnabled()) or (self.db and self.db.profile and self.db.profile.general and self.db.profile.general.showDebug) or (XToLevel and XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general and XToLevel.db.profile.general.showDebug)) and DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF Debug] Poll consumer '" .. name .. "' failed: " .. tostring(err))
            end
        end
    end
end

function XToLevel:SampleStateBuffer(force)
    
    local function InspectThreatNameplate(npUnit, now, caps)
        local exists = UnitExists(npUnit)
        if IsSecret(exists) or exists ~= true then return nil end

        local ca = UnitCanAttack("player", npUnit)
        if IsSecret(ca) or ca ~= true then return nil end

        if UnitIsDead then
            local d = UnitIsDead(npUnit)
            if not IsSecret(d) and d == true then return nil end
        end

        local targetingMe = false
        if UnitIsUnit then
            local u = UnitIsUnit(npUnit .. "target", "player")
            if not IsSecret(u) and u == true then targetingMe = true end
        end

        local threat = nil
        if caps and caps.unitThreatSituation then
            local value = UnitThreatSituation("player", npUnit)
            if not IsSecret(value) and type(value) == "number" then
                threat = value
            end
        elseif UnitThreatSituation then
            local ok, value = pcall(UnitThreatSituation, "player", npUnit)
            if ok and not IsSecret(value) and type(value) == "number" then
                threat = value
            end
        end

        if targetingMe or (threat and threat >= 2) then
            local npName = UnitName and UnitName(npUnit)
            if npName and not IsSecret(npName) and type(npName) == "string" and npName ~= "" then
                local npLevel = UnitLevel and UnitLevel(npUnit)
                if IsSecret(npLevel) or type(npLevel) ~= "number" then npLevel = nil end
                local isP = false
                if UnitIsPlayer then
                    local p = UnitIsPlayer(npUnit)
                    if not IsSecret(p) and p == true then isP = true end
                end
                local cls = "normal"
                if UnitClassification then
                    local c = UnitClassification(npUnit)
                    if not IsSecret(c) and type(c) == "string" and c ~= "" then cls = c end
                end
                return {
                    name = npName,
                    level = npLevel,
                    isElite = (cls == "elite" or cls == "worldboss" or cls == "rareelite"),
                    type = isP and "Player" or "NPC",
                    isTargetingPlayer = targetingMe,
                    threat = threat or (targetingMe and 3 or 2),
                    time = now,
                }
            end
        end
        return nil
    end

    if not force and UnitIsDeadOrGhost then
        local dead = UnitIsDeadOrGhost("player")
        if not IsSecret(dead) and dead == true then return end
    end

    local now = (GetTime and GetTime()) or time()
    local caps = XToLevel.Lib and XToLevel.Lib.CAPS

    
    local curHp = 100
    if UnitHealth then
        local hp = UnitHealth("player")
        if not IsSecret(hp) and type(hp) == "number" then curHp = hp end
    end
    local maxHp = 100
    if UnitHealthMax then
        local hp = UnitHealthMax("player")
        if not IsSecret(hp) and type(hp) == "number" then maxHp = hp end
    end
    local hpPct = (maxHp > 0) and (curHp / maxHp) or 1.0

    
    local inCombat = false
    if UnitAffectingCombat then
        local c = UnitAffectingCombat("player")
        if not IsSecret(c) and c == true then inCombat = true end
    end
    local isSwimming = false
    if IsSwimming then
        local s = IsSwimming()
        if not IsSecret(s) and s == true then isSwimming = true end
    end
    local isSubmerged = false
    if IsSubmerged then
        local s = IsSubmerged()
        if not IsSecret(s) and s == true then isSubmerged = true end
    end
    local isFalling = false
    if IsFalling then
        local f = IsFalling()
        if not IsSecret(f) and f == true then isFalling = true end
    end

    
    local breathActive, breathVal, breathMax = false, nil, nil
    local fatigueActive, fatigueVal, fatigueMax = false, nil, nil
    if GetMirrorTimerInfo then
        for i = 1, 3 do
            local timer, val, maxval = GetMirrorTimerInfo(i)
            if not IsSecret(timer) then
                if timer == "BREATH" then
                    breathActive = true
                    if not IsSecret(val) then breathVal = val end
                    if not IsSecret(maxval) then breathMax = maxval end
                elseif timer == "EXHAUSTION" or timer == "FATIGUE" then
                    fatigueActive = true
                    if not IsSecret(val) then fatigueVal = val end
                    if not IsSecret(maxval) then fatigueMax = maxval end
                end
            end
        end
    end

    
    local threatStatus = nil
    if caps and caps.unitThreatSituation then
        local val = UnitThreatSituation("player")
        if not IsSecret(val) and type(val) == "number" then
            threatStatus = val
        end
    elseif UnitThreatSituation then
        local ok, val = pcall(UnitThreatSituation, "player")
        if ok and not IsSecret(val) and type(val) == "number" then
            threatStatus = val
        end
    end

    
    local targetInfo = nil
    local hasTarget = false
    if UnitExists then
        local exists = UnitExists("target")
        if not IsSecret(exists) and exists == true then hasTarget = true end
    end
    local canAttack = false
    if hasTarget and UnitCanAttack then
        local ca = UnitCanAttack("player", "target")
        if not IsSecret(ca) and ca == true then canAttack = true end
    end
    local isDead = false
    if hasTarget and UnitIsDead then
        local d = UnitIsDead("target")
        if not IsSecret(d) and d == true then isDead = true end
    end

    if hasTarget and canAttack and not isDead then
        local tName = UnitName and UnitName("target")
        if IsSecret(tName) or type(tName) ~= "string" then tName = nil end
        local tLevel = UnitLevel and UnitLevel("target")
        if IsSecret(tLevel) or type(tLevel) ~= "number" then tLevel = nil end
        local isP = false
        if UnitIsPlayer then
            local p = UnitIsPlayer("target")
            if not IsSecret(p) and p == true then isP = true end
        end
        local cls = "normal"
        if UnitClassification then
            local c = UnitClassification("target")
            if not IsSecret(c) and type(c) == "string" and c ~= "" then cls = c end
        end
        local targetingMe = false
        if UnitIsUnit then
            local u = UnitIsUnit("targettarget", "player")
            if not IsSecret(u) and u == true then targetingMe = true end
        end
        targetInfo = {
            name = tName,
            level = tLevel,
            isElite = (cls == "elite" or cls == "worldboss" or cls == "rareelite"),
            type = isP and "Player" or "NPC",
            isTargetingPlayer = targetingMe,
            time = now,
        }
    end

    
    
    
    
    local activeThreatMob = nil
    local needsNameplates = inCombat or (threatStatus and threatStatus >= 2)
        or isSwimming or isSubmerged or isFalling or breathActive or fatigueActive
    if needsNameplates and UnitExists and UnitCanAttack then
        local scannedViaApi = false
        if C_NamePlate and type(C_NamePlate.GetNamePlates) == "function" then
            local ok, plates = pcall(C_NamePlate.GetNamePlates)
            if ok and type(plates) == "table" and not IsSecret(plates) then
                scannedViaApi = true
                for i = 1, #plates do
                    local plate = plates[i]
                    local npUnit = type(plate) == "table" and (plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)) or nil
                    if type(npUnit) == "string" and npUnit ~= "" then
                        local found = InspectThreatNameplate(npUnit, now, caps)
                        if found then
                            activeThreatMob = found
                            if found.isTargetingPlayer then break end
                        end
                    end
                end
            end
        end

        if not scannedViaApi then
            local plateCount = (NumNameplates and NumNameplates() or 40)
            if IsSecret(plateCount) then plateCount = 40 end
            plateCount = math.min(40, math.max(0, tonumber(plateCount) or 0))
            for i = 1, plateCount do
                local found = InspectThreatNameplate("nameplate" .. i, now, caps)
                if found then
                    activeThreatMob = found
                    if found.isTargetingPlayer then break end
                end
            end
        end
    end

    
    local subzone = (GetSubZoneText and GetSubZoneText()) or (GetZoneText and GetZoneText()) or ""
    if IsSecret(subzone) then subzone = "" end

    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    if not force and inCombat and XToLevel.Player and XToLevel.Player.RecordLowestHpSample then
        
        
        local pct = math.floor(hpPct * 100)
        if pct > 0 then
            
            
            
            local attacker = (activeThreatMob and activeThreatMob.name) or (targetInfo and targetInfo.name)
            XToLevel.Player:RecordLowestHpSample(pct, attacker, subzone)
        end
    end

    local sample = {
        time = now,
        hp = curHp,
        maxHp = maxHp,
        hpPct = hpPct,
        inCombat = inCombat,
        isSwimming = isSwimming,
        isSubmerged = isSubmerged,
        isFalling = isFalling,
        breathActive = breathActive,
        breathVal = breathVal,
        breathMax = breathMax,
        fatigueActive = fatigueActive,
        fatigueVal = fatigueVal,
        threatStatus = threatStatus,
        target = targetInfo,
        activeThreatMob = activeThreatMob,
        subzone = subzone,
    }

    table.insert(self.stateBuffer, sample)
    while #self.stateBuffer > 5 do
        table.remove(self.stateBuffer, 1)
    end
end

function XToLevel:IsStateBufferRelevant()
    if not XToLevel.Player or not XToLevel.Player.GetMaxLevel then return false end
    local level = (XToLevel.Player.level or (UnitLevel and UnitLevel("player"))) or 0
    if IsSecret(level) or level <= 0 or level >= XToLevel.Player:GetMaxLevel() then return false end
    if UnitIsDeadOrGhost then
        local dead = UnitIsDeadOrGhost("player")
        if not IsSecret(dead) and dead == true then return false end
    end
    return true
end

function XToLevel:InitStateBuffer()
    self:RegisterPollConsumer("stateBuffer", function() XToLevel:SampleStateBuffer() end,
        function() return XToLevel:IsStateBufferRelevant() end)
    if self:IsStateBufferRelevant() then self:SampleStateBuffer() end
end

function XToLevel:InitPartyStateSync()
    self:RegisterPollConsumer("partyState", function()
        if XToLevel.Player and XToLevel.Player.SyncLevelTime then
            XToLevel.Player:SyncLevelTime()
        end
    end, function() return XToLevel:IsStateBufferRelevant() end)
end

function XToLevel:ShowOnboardingHintIfNeeded()
    local profile = XToLevel.db and XToLevel.db.profile
    if not profile then return end
    profile.general = profile.general or {}

    if profile.general.onboardingShown then return end
    if profile.general.showOnboardingHint == false then return end

    
    local level = XToLevel.Player and XToLevel.Player.level or 1
    if (level or 1) < 3 then return end

    profile.general.onboardingShown = true

    local hint = L["Onboarding Dashboard Hint"]
    if hint == "Onboarding Dashboard Hint" then
        hint = "|cFF00CCFF[XToLevelF]|r Type |cFFFFFF00/xtlf history|r to open the Leveling Dashboard."
    end
    if XToLevel.Messages and XToLevel.Messages.System and XToLevel.Messages.System.Info then
        XToLevel.Messages.System:Info(hint)
    end
end

function XToLevel:QueryDeathRecap()
    local recapID = nil

    
    if C_DamageMeter and C_DamageMeter.GetCombatSessionFromType then
        for _, sType in ipairs({ 1, 0 }) do
            local ok, session = pcall(C_DamageMeter.GetCombatSessionFromType, sType, 9)
            if ok and session and session.combatSources then
                for _, src in ipairs(session.combatSources) do
                    if src.isLocalPlayer and src.deathRecapID and src.deathRecapID ~= -1 then
                        if not IsSecret(src.deathRecapID) then
                            recapID = src.deathRecapID
                            break
                        end
                    end
                end
            end
            if recapID then break end
        end
    end

    
    if recapID and C_DeathRecap and C_DeathRecap.HasRecapEvents and C_DeathRecap.GetRecapEvents then
        local ok, has = pcall(C_DeathRecap.HasRecapEvents, recapID)
        if ok and has then
            local eOk, events = pcall(C_DeathRecap.GetRecapEvents, recapID)
            if eOk and events and #events > 0 then
                local lastEvent = events[#events]
                if lastEvent then
                    local env = lastEvent.environmentalType
                    if env and env ~= "" and not IsSecret(env) then
                        local envName = env
                        local u = env:upper()
                        if u:find("DROWN", 1, true) then envName = "Drowning"
                        elseif u:find("FALL", 1, true) then envName = "Falling"
                        elseif u:find("FATIGUE", 1, true) or u:find("EXHAUST", 1, true) then envName = "Fatigue"
                        elseif u:find("FIRE", 1, true) then envName = "Fire"
                        elseif u:find("LAVA", 1, true) then envName = "Lava"
                        elseif u:find("SLIME", 1, true) then envName = "Slime"
                        end
                        return {
                            name = envName,
                            cause = envName,
                            type = "Environmental",
                            hazard = envName,
                            source = "C_DeathRecap",
                        }
                    end

                    local killer = lastEvent.sourceName
                    if killer and killer ~= "" and not IsSecret(killer) then
                        local spell = lastEvent.spellName
                        if not spell and lastEvent.spellId then
                            if C_Spell and C_Spell.GetSpellName then
                                spell = C_Spell.GetSpellName(lastEvent.spellId)
                            elseif GetSpellInfo then
                                spell = GetSpellInfo(lastEvent.spellId)
                            end
                        end
                        return {
                            name = killer,
                            cause = spell or "Combat",
                            type = "NPC",
                            source = "C_DeathRecap",
                        }
                    end
                end
            end
        end
    end
    return nil
end

function XToLevel:AnalyzeDeathFromBuffer()
    local samples = self.stateBuffer or {}
    local numSamples = #samples
    local now = (GetTime and GetTime()) or time()

    local wasSwimming = (IsSwimming and IsSwimming()) or (IsSubmerged and IsSubmerged()) or false
    local wasBreathActive = false
    local breathDepleted = false
    local wasFatigueActive = false
    local wasFalling = (IsFalling and IsFalling()) or false
    local wasInCombat = (UnitAffectingCombat and UnitAffectingCombat("player")) or false
    local hadThreat = false
    local bestThreatMob = nil
    local hpDecliningWhileSwimming = false
    local subzoneText = (GetSubZoneText and GetSubZoneText()) or ""
    if IsSecret(subzoneText) then subzoneText = "" end

    local prevHP = nil
    for _, s in ipairs(samples) do
        if s.isSwimming or s.isSubmerged then wasSwimming = true end
        if s.isFalling then wasFalling = true end
        if s.inCombat then wasInCombat = true end
        if s.threatStatus and s.threatStatus >= 1 then hadThreat = true end

        if s.breathActive then
            wasBreathActive = true
            if s.breathVal and s.breathVal <= 0 then breathDepleted = true end
        end
        if s.fatigueActive then wasFatigueActive = true end

        if (s.isSwimming or s.isSubmerged) and prevHP and s.hpPct < prevHP then
            hpDecliningWhileSwimming = true
        end
        prevHP = s.hpPct

        
        if s.activeThreatMob and (now - (s.activeThreatMob.time or 0) <= 7) then
            if not bestThreatMob or s.activeThreatMob.isTargetingPlayer or (s.activeThreatMob.threat or 0) > (bestThreatMob.threat or 0) then
                bestThreatMob = s.activeThreatMob
            end
        end
        if s.target and (now - (s.target.time or 0) <= 7) then
            if not bestThreatMob or s.target.isTargetingPlayer then
                bestThreatMob = s.target
            end
        end
        if s.subzone and s.subzone ~= "" then subzoneText = s.subzone end
    end

    
    if GetMirrorTimerInfo then
        for i = 1, 3 do
            local timer, val = GetMirrorTimerInfo(i)
            if not IsSecret(timer) then
                if timer == "BREATH" then
                    wasBreathActive = true
                    if not IsSecret(val) and val and val <= 0 then breathDepleted = true end
                elseif timer == "EXHAUSTION" or timer == "FATIGUE" then
                    wasFatigueActive = true
                end
            end
        end
    end

    
    if wasFatigueActive and (wasSwimming or not wasInCombat) then
        return {
            name = "Fatigue",
            cause = "Fatigue",
            type = "Environmental",
            hazard = "Fatigue",
        }
    end

    
    
    if wasSwimming and (breathDepleted or wasBreathActive or hpDecliningWhileSwimming or not wasInCombat) then
        if not (wasInCombat and bestThreatMob and bestThreatMob.isTargetingPlayer) then
            return {
                name = "Drowning",
                cause = "Drowning",
                type = "Environmental",
                hazard = "Drowning",
            }
        end
    end

    
    
    local suddenDrop = false
    if numSamples >= 2 then
        local first = samples[1]
        local last = samples[numSamples]
        if first and last and first.hpPct > 0.40 and last.hpPct <= 0 and not wasInCombat and not wasSwimming then
            suddenDrop = true
        end
    end
    if wasFalling or suddenDrop then
        if not (wasInCombat and bestThreatMob) then
            return {
                name = "Falling",
                cause = "Falling",
                type = "Environmental",
                hazard = "Falling",
            }
        end
    end

    
    local subUpper = subzoneText:upper()
    if subUpper:find("LAVA", 1, true) or subUpper:find("FORGE", 1, true) or subUpper:find("FIRE", 1, true) or subUpper:find("MAGMA", 1, true) or subUpper:find("SLIME", 1, true) then
        if not wasInCombat then
            local haz = subUpper:find("SLIME", 1, true) and "Slime" or (subUpper:find("LAVA", 1, true) and "Lava" or "Fire")
            return {
                name = haz,
                cause = haz,
                type = "Environmental",
                hazard = haz,
            }
        end
    end

    
    if (wasInCombat or hadThreat) and bestThreatMob then
        return {
            name = bestThreatMob.name or "Unknown Threat",
            level = bestThreatMob.level,
            isElite = bestThreatMob.isElite,
            type = bestThreatMob.type or "NPC",
            cause = "Combat",
        }
    end

    
    if self.lastTargetThreat and (now - (self.lastTargetThreat.time or 0) <= 6) then
        return self.lastTargetThreat
    end

    
    if wasSwimming then
        return { name = "Drowning", cause = "Drowning", type = "Environmental", hazard = "Drowning" }
    end

    if wasInCombat or hadThreat then
        return { name = "Unknown Threat", cause = "Combat", type = "NPC" }
    end

    return { name = "Environmental", cause = "Misadventure", type = "Environmental", hazard = "Environmental" }
end

function XToLevel:CheckPendingDeathRecap()
    local ld = self.db and self.db.char and self.db.char.data and self.db.char.data.levelData
    if not ld or not ld.pendingDeath then return end

    local recapAttacker = self:QueryDeathRecap()
    if recapAttacker and recapAttacker.name and recapAttacker.name ~= "" and recapAttacker.name ~= "Unknown Threat" then
        ld.pendingDeath.killerName = recapAttacker.name
        ld.pendingDeath.cause = recapAttacker.cause or ld.pendingDeath.cause
        ld.pendingDeath.killerType = recapAttacker.type or ld.pendingDeath.killerType
        if recapAttacker.level then ld.pendingDeath.killerLevel = recapAttacker.level end
        if recapAttacker.isElite ~= nil then ld.pendingDeath.isElite = recapAttacker.isElite end
        self.lastAttacker = recapAttacker
    end
end

function XToLevel:OnDamageMeterSessionUpdated()
    self:CheckPendingDeathRecap()
end

function XToLevel:OnDeathRecapReady()
    self:CheckPendingDeathRecap()
end

function XToLevel:OnPlayerDead(event)
    
    
    self:SampleStateBuffer(true)

    
    local attacker = self:QueryDeathRecap()

    
    if not attacker then
        attacker = self:AnalyzeDeathFromBuffer()
    end

    
    if not attacker then
        attacker = { name = "Environmental", cause = "Misadventure", type = "Environmental", hazard = "Environmental" }
    end

    self.lastAttacker = attacker

    if XToLevel.Player and XToLevel.Player.OnPlayerDead then
        XToLevel.Player:OnPlayerDead(attacker)
    end

    
    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function()
            XToLevel:CheckPendingDeathRecap()
        end)
    end
end

function XToLevel:BuildNpcXpIndex()
    self.npcXPIndex = {}
    local list = self.db and self.db.char and self.db.char.data and self.db.char.data.npcXP
    if type(list) ~= "table" then return end
    for i, record in ipairs(list) do
        if type(record) == "table" and type(record.name) == "string" and not self:IsSecret(record.name) then
            self.npcXPIndex[record.name .. "\0" .. tostring(record.level)] = i
        end
    end
end

function XToLevel:AddMobXpRecord(mobName, mobLevel, playerLevel, xp, mobClassification, cadence)
    if type(mobName) ~= "string" or mobName == "" or self:IsSecret(mobName) then
        return
    end
    if not playerLevel or playerLevel <= 0 then
        playerLevel = (UnitLevel and UnitLevel("player")) or 1
    end
    if not mobLevel or mobLevel <= 0 then
        mobLevel = playerLevel
    end
    if not xp or xp <= 0 then
        return
    end

    if not (self.db and self.db.char and self.db.char.data) then return end
    if type(self.db.char.data.npcXP) ~= "table" then
        self.db.char.data.npcXP = {}
        self.npcXPIndex = {}
    end
    if type(self.npcXPIndex) ~= "table" then self:BuildNpcXpIndex() end

    local key = mobName .. "\0" .. tostring(mobLevel)
    local existingIndex = self.npcXPIndex[key]
    if existingIndex and self.db.char.data.npcXP[existingIndex] then
        local rec = self.db.char.data.npcXP[existingIndex]
        rec.xp = xp
        rec.recordedAt = time()
        if cadence and cadence > 0 then
            rec.cadence = cadence
        end
        return
    end

    table.insert(self.db.char.data.npcXP, {
        name = mobName,
        level = mobLevel,
        xp = xp,
        classification = mobClassification or "normal",
        recordedAt = time(),
        cadence = (cadence and cadence > 0) and cadence or nil,
    })
    self.npcXPIndex[key] = #self.db.char.data.npcXP
    if #self.db.char.data.npcXP > 500 then
        table.remove(self.db.char.data.npcXP, 1)
        self:BuildNpcXpIndex()
    end
end

function XToLevel:OnPlayerLevelUp(event, newLevel)
    
    if self.pendingGenericXPTimer then
        self.timer:CancelTimer(self.pendingGenericXPTimer)
        self.pendingGenericXPTimer = nil
        if self.pendingGenericXP then
            local pXP = self.pendingGenericXP
            self.pendingGenericXP = nil
            self:ProcessGenericXP(pXP)
        end
    end

    XToLevel.Messages.Floating:PrintLevel(newLevel)
    XToLevel.Messages.Chat:PrintLevel(newLevel)
	
    
    if XToLevel.Player and XToLevel.Player.AccumulateActivity then
        XToLevel.Player:AccumulateActivity(XToLevel.Player:GetActivityNow())
    end

    
    XToLevel.Player:UpdatePartyState()
    
    
    local oldLevel = newLevel - 1
    local ld = XToLevel.db.char.data.levelData
    local totalT = (ld.soloTime or 0) + (ld.partyTime or 0)
    if totalT < 1 then totalT = 1 end
    XToLevel.Player:ArchiveLevelData(oldLevel, totalT)

	XToLevel.Player.level = newLevel
    if XToLevel.Player.ResetReadyToDing then
        XToLevel.Player:ResetReadyToDing()
    end
    if XToLevel.Player then
        XToLevel.Player.wasRested = ((XToLevel.Player.restedXP or 0) > 0)
    end
	if XToLevel.Player.ResetLevelTimePlayed then
		XToLevel.Player:ResetLevelTimePlayed()
	else
		XToLevel.Player.timePlayedLevel = 0
		XToLevel.Player.timePlayedUpdated = time()
	end
	self:UpdateCharacterManifest()
	
	XToLevel.Pet:Update()
    if XToLevel.GhostRace then
        XToLevel.GhostRace:RebuildActiveCurves(true)
    end
    XToLevel.Average:Update()
    XToLevel.LDB:BuildAndCachePattern()
	XToLevel.LDB:Update()
	
	if newLevel >= XToLevel.Player:GetMaxLevel() then
        if InCombatLockdown and InCombatLockdown() then
            self.pendingMaxLevelEvents = newLevel
        else
            XToLevel:UnregisterEvents()
            XToLevel:RegisterEvents(newLevel)
        end
	end
	self.pbEpoch = (self.pbEpoch or 0) + 1
	local now = (GetTime and GetTime()) or (time and time()) or 0
	self.levelUpTime = now
	self.pendingLevelUpSpeedrun = newLevel
	self.pendingEpoch = self.pbEpoch

	
	
	local class = (XToLevel.Player and XToLevel.Player.GetPBClass and XToLevel.Player:GetPBClass()) or nil
	local hist = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory
	local oldArch = hist and hist[oldLevel]
	local estCumulative = oldArch and oldArch.cumulativeTime
	if class and estCumulative and XToLevel.Config and XToLevel.Config.SetPersonalBest then
	    XToLevel.Config:SetPersonalBest(class, newLevel, "cumulativeBest", estCumulative, true)
	end

	self:RequestTimePlayed(true)

    if XToLevel.Messages and XToLevel.Messages.ScheduleAutoLevelSummary then
        XToLevel.Messages:ScheduleAutoLevelSummary(oldLevel, oldArch or ld)
    elseif XToLevel.Messages and XToLevel.Messages.SendAutoLevelSummary then
        XToLevel.Messages:SendAutoLevelSummary(oldLevel, oldArch or ld)
    end

	if XToLevel.db.profile.messages.displayLevelDetails and ld then
        local soloT = ld.soloTime or 0
        local partyT = ld.partyTime or 0
        
        if soloT < 1 then soloT = 1 end
        if partyT < 1 then partyT = 1 end
        
        local soloXPH = ((ld.soloXP or 0) / soloT) * 3600
        local partyXPH = ((ld.partyXP or 0) / partyT) * 3600
        local totalXPH = (((ld.soloXP or 0) + (ld.partyXP or 0)) / totalT) * 3600
        
        local killsXPH = ((ld.killsXP or 0) / totalT) * 3600
        local questsXPH = ((ld.questsXP or 0) / totalT) * 3600
        local dungeonsXPH = ((ld.dungeonsXP or 0) / totalT) * 3600
        
        local msg = string.format(
            "|cff00FF00XToLevelF Level %d Details:|r  Time: %s (Solo: %s | Party: %s)  Pace: %s XP/h (Solo: %s | Party: %s)  Breakdown (XP/h): Kills: %s | Quests: %s | Dungeons: %s",
            oldLevel,
            XToLevel.Lib:TimeFormat(totalT), XToLevel.Lib:TimeFormat(soloT), XToLevel.Lib:TimeFormat(partyT),
            XToLevel.Lib:NumberFormat(math.floor(totalXPH)), XToLevel.Lib:NumberFormat(math.floor(soloXPH)), XToLevel.Lib:NumberFormat(math.floor(partyXPH)),
            XToLevel.Lib:NumberFormat(math.floor(killsXPH)), XToLevel.Lib:NumberFormat(math.floor(questsXPH)), XToLevel.Lib:NumberFormat(math.floor(dungeonsXPH))
        )
        DEFAULT_CHAT_FRAME:AddMessage(msg)
    end
end

local cachedOpenLockPattern = nil

function XToLevel:OnChatMsgOpening(event, message)
    if not message or IsSecret(message) or type(message) ~= "string" then return end
    if not OPEN_LOCK_SELF or IsSecret(OPEN_LOCK_SELF) or type(OPEN_LOCK_SELF) ~= "string" then return end

    if not cachedOpenLockPattern then
        local raw = string.gsub(OPEN_LOCK_SELF, "%%(%d+)%$([sd])", "%%%2")
        local escaped = string.gsub(raw, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
        cachedOpenLockPattern = "^" .. string.gsub(escaped, "%%%%s", "(.+)")
    end

    local match1, match2 = strmatch(message, cachedOpenLockPattern)
    local target = match2 or match1

    if target and not IsSecret(target) and target ~= "" then
        XToLevel.gatheringTarget = target
        XToLevel.lastTradeskillTime = GetTime()
    end
end

function XToLevel:OnChatMsgSkill(event, message)
    if IsSecret(message) then return end
    XToLevel.lastTradeskillTime = GetTime()
    if IsDebugEnabled() and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Skill level up detected! Setting Tradeskill window.|r")
    end
end

function XToLevel:OnChatMsgSystem(event, message)
    if not message or IsSecret(message) or type(message) ~= "string" then return end
    local explorePrefix = "Discovered"
    if ERR_ZONE_EXPLORED and not IsSecret(ERR_ZONE_EXPLORED) and type(ERR_ZONE_EXPLORED) == "string" then
        local match = string.match(ERR_ZONE_EXPLORED, "^(.-)%%s")
        if match and match ~= "" then explorePrefix = match end
    end
    if string.find(message, explorePrefix, 1, true) or string.find(message, explorePrefix) then
        XToLevel.explorationTime = GetTime()
        if IsDebugEnabled() and DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Exploration Detected! Setting Exploration window.|r")
        end
        
        
        local zoneDiscovered = string.match(message, explorePrefix .. "%s*(.-):") or string.match(message, explorePrefix .. "%s*(.*)")
        if zoneDiscovered then
            zoneDiscovered = string.gsub(zoneDiscovered, "%s+$", "")
            XToLevel.Player:RecordEvent("Discovery", zoneDiscovered, 0)
        end
    end
end

function XToLevel:OnQuestAccepted(event, questIndex, questID)
    local title
    local qLvl
    if C_QuestLog and C_QuestLog.GetTitleForQuestID and questID then
        title = C_QuestLog.GetTitleForQuestID(questID)
    elseif C_QuestLog and C_QuestLog.GetTitleForQuestID and questIndex and type(questIndex) == "number" and questIndex > 100 then
        title = C_QuestLog.GetTitleForQuestID(questIndex)
        questID = questIndex
    elseif C_QuestLog and C_QuestLog.GetInfo and questIndex then
        local info = C_QuestLog.GetInfo(questIndex)
        if info then
            title = info.title
            qLvl = info.level
            questID = questID or info.questID
        end
    end
    if not title and GetQuestLogTitle and questIndex then
        local t, lvl, _, _, _, _, _, qID = GetQuestLogTitle(questIndex)
        title = t
        qLvl = qLvl or lvl
        questID = questID or qID
    end
    if not qLvl and questID and C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
        qLvl = C_QuestLog.GetQuestDifficultyLevel(questID)
    end
    if not qLvl and questID and XToLevel.questLevelsCache then
        qLvl = XToLevel.questLevelsCache[questID]
    end
    if title then
        title = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title
        if not XToLevel.questLevelsCache then XToLevel.questLevelsCache = {} end
        if questID then
            XToLevel.questTitlesCache[questID] = title
            if qLvl then XToLevel.questLevelsCache[questID] = qLvl end
        end
        if qLvl then XToLevel.questLevelsCache[title] = qLvl end
        local pLvl = (UnitLevel and UnitLevel("player")) or 1
        XToLevel.Player:RecordEvent("Quest Accepted", title, 0, qLvl, pLvl)
    end
end

function XToLevel:OnQuestTurnedIn(event, questID, xpReward, moneyReward)
    local title = nil
    local qLvl = nil
    if questID then
        if C_QuestLog and C_QuestLog.GetTitleForQuestID then
            title = C_QuestLog.GetTitleForQuestID(questID)
        end
        if (not title or title == "") and QuestUtils_GetQuestName then
            title = QuestUtils_GetQuestName(questID)
        end
        if (not title or title == "") then
            title = XToLevel.questTitlesCache[questID]
        end
        if C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
            qLvl = C_QuestLog.GetQuestDifficultyLevel(questID)
        end
        if not qLvl and XToLevel.questLevelsCache then
            qLvl = XToLevel.questLevelsCache[questID]
        end
    end
    if (not title or title == "") and GetTitleText then
        title = GetTitleText()
    end
    if (not title or title == "") and GetTitle then
        title = GetTitle()
    end
    if title and title ~= "" then
        self:SetLastQuestCompleted(title, xpReward, questID, qLvl)
    end
    self:QueueQuestRefresh()
end

function XToLevel:OnQuestComplete(event)
    local title = (GetTitleText and GetTitleText()) or (GetTitle and GetTitle()) or (QuestInfoFrame and QuestInfoFrame.title and QuestInfoFrame.title:GetText())
    if title and title ~= "" then
        self.lastQuestDialogTitle = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title
    end
end

function XToLevel:RefreshQuestLogCaches()
    local pTime = self.ProfileStart and self:ProfileStart()
    if not XToLevel.questLevelsCache then XToLevel.questLevelsCache = {} end
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        local num = C_QuestLog.GetNumQuestLogEntries()
        for i = 1, num do
            local info = C_QuestLog.GetInfo(i)
            if info and info.questID and info.title and info.title ~= "" then
                local clean = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(info.title)) or info.title
                XToLevel.questTitlesCache[info.questID] = clean
                local lvl = info.level or (C_QuestLog.GetQuestDifficultyLevel and C_QuestLog.GetQuestDifficultyLevel(info.questID))
                if lvl and lvl > 0 then
                    XToLevel.questLevelsCache[info.questID] = lvl
                    XToLevel.questLevelsCache[clean] = lvl
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local num = GetNumQuestLogEntries()
        for i = 1, num do
            local title, level, _, isHeader, _, _, _, questID = GetQuestLogTitle(i)
            if not isHeader and title and title ~= "" and questID then
                local clean = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(title)) or title
                XToLevel.questTitlesCache[questID] = clean
                if level and level > 0 then
                    XToLevel.questLevelsCache[questID] = level
                    XToLevel.questLevelsCache[clean] = level
                end
            end
        end
    end
    if pTime then self:ProfileStop("XToLevel:RefreshQuestLogCaches", pTime) end
end

function XToLevel:QueueQuestRefresh()
    if self.questRefreshQueued then return end
    self.questRefreshQueued = true

    local function refresh()
        self.questRefreshQueued = false
        self:RefreshQuestLogCaches()

        if XToLevel.Player and XToLevel.Player.UpdateCompletedQuestXP then
            XToLevel.Player:UpdateCompletedQuestXP()
        end
        if XToLevel.Player and XToLevel.Player.CheckReadyToDing then
            XToLevel.Player:CheckReadyToDing()
        end
        if self.QueueDisplayRefresh then
            self:QueueDisplayRefresh(false)
        elseif XToLevel.Average and XToLevel.Average.Update then
            XToLevel.Average:Update()
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.1, refresh)
    else
        refresh()
    end
end

function XToLevel:OnQuestLogUpdate(event)
    self:QueueQuestRefresh()
end

function XToLevel:QueueDisplayRefresh(rebuildPattern)
    local pending = self.pendingDisplayRefresh or {}
    self.pendingDisplayRefresh = pending
    pending.average = true
    pending.ldb = true
    if rebuildPattern then pending.pattern = true end

    if self.displayRefreshQueued then return end
    self.displayRefreshQueued = true

    local function flush()
        self.displayRefreshQueued = false
        local flags = self.pendingDisplayRefresh or {}
        self.pendingDisplayRefresh = {}

        if flags.pattern and XToLevel.LDB and XToLevel.LDB.BuildAndCachePattern then
            XToLevel.LDB:BuildAndCachePattern()
        end
        if flags.average and XToLevel.Average and XToLevel.Average.Update then
            XToLevel.Average:Update()
        end
        if flags.ldb and XToLevel.LDB and XToLevel.LDB.Update then
            XToLevel.LDB:Update()
        end
        if XToLevel.Visualizer and XToLevel.Visualizer.frame and XToLevel.Visualizer.frame.IsShown and XToLevel.Visualizer.frame:IsShown() and XToLevel.Visualizer.MarkDetailsDirty then
            XToLevel.Visualizer:MarkDetailsDirty()
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0, flush)
    else
        flush()
    end
end

local function TagLastPendingGain(src, name)
    local gains = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data
        and XToLevel.db.char.data.timer and XToLevel.db.char.data.timer.gains
    if type(gains) ~= "table" then return end
    for i = #gains, math.max(1, #gains - 5), -1 do
        if gains[i] and gains[i].src == "pending" then
            gains[i].src = src
            if name then gains[i].name = name end
            break
        end
    end
end

function XToLevel:ProcessGenericXP(xp)
    local now = GetTime()
    local debug = IsDebugEnabled()

    if XToLevel.lastTradeskillTime ~= nil and now - XToLevel.lastTradeskillTime < 2.0 then
        
        if debug and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Tradeskill window caught XP! Skipped Quest Averages.|r") end
        local target = XToLevel.gatheringTarget or L["Gathering"] or "Crafting/Gathering"
        TagLastPendingGain("tradeskill", target)
        local unrestedXP = XToLevel.Player:AddTradeskillXP(xp)
        XToLevel.Player:RecordEvent("Tradeskill", target, xp)
        local remaining = XToLevel.Player:GetKillsRequired(unrestedXP)
        
        if type(remaining) == "number" and remaining > 0 then
            XToLevel.Messages.Floating:PrintKill(target, remaining)
            XToLevel.Messages.Chat:PrintKill(target, remaining)
        end
        
        XToLevel.gatheringTarget = nil
        XToLevel.lastTradeskillTime = nil

    elseif XToLevel.explorationTime ~= nil and now - XToLevel.explorationTime < 2.0 then
        
        
        
        
        
        
        if debug and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Exploration window caught XP! Skipped Quest Averages.|r") end
        TagLastPendingGain("exploration", "Exploration")
        XToLevel.Player.currentXP = XToLevel.Player.currentXP + xp
        if XToLevel.Player.isActive then
            XToLevel.Player:RecordLevelXP(xp, "exploration")
        end
        XToLevel.explorationTime = nil
        
    elseif XToLevel.Player:IsBattlegroundInProgress() then
        
        if debug and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Processed as BG Objective.|r") end
        TagLastPendingGain("bg", "BG Objective")
        local isObj = XToLevel.Player:AddBattlegroundObjective(xp)
        if isObj and XToLevel.Player.isActive then
            local objectivesRequired = XToLevel.Player:GetQuestsRequired(xp)
            if objectivesRequired > 0 then
                XToLevel.Messages.Floating:PrintBGObjective(objectivesRequired)
                XToLevel.Messages.Chat:PrintBGObjective(objectivesRequired)
            end
        end
        
    else
        
        if debug and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Processed as true QUEST.|r") end
        
        
        local qName, qLevel, resolvedBy = self:PopCompletedQuestTitle(xp)
        TagLastPendingGain("quest", qName or "Quest")
        local pLevel = (UnitLevel and UnitLevel("player")) or 1
        XToLevel.Player:RecordEvent("Quest", qName, xp, qLevel, pLevel, resolvedBy)

        XToLevel.Player:AddQuest(xp)
        if XToLevel.db.profile.messages.playerFloating or XToLevel.db.profile.messages.playerChat then
            local questsRequired = XToLevel.Player:GetQuestsRequired(xp)
            if questsRequired > 0 then
                XToLevel.Messages.Floating:PrintQuest(questsRequired)
                XToLevel.Messages.Chat:PrintQuest(questsRequired)
            end
        end
    end
end

function XToLevel:OnChatXPGain(event, message)
    if not message or IsSecret(message) or type(message) ~= "string" then return end
    local debug = IsDebugEnabled()
    if debug and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] CHAT_MSG_COMBAT_XP_GAIN Fired!|r")
    end

    local xp, mobName = XToLevel.Lib:ParseChatXPMessage(message)
    xp = tonumber(xp)
    if not xp then return end 
	
	
    local current_t = (XToLevel.Player.GetSessionTimePlayed and XToLevel.Player:GetSessionTimePlayed()) or 1
	if XToLevel.db.profile.timer.enabled then
        local tdata = XToLevel.db.char.data.timer
        tdata.lastActivity = time()
		if not tdata.paused then
			tdata.total = (tdata.total or 0) + xp
            if type(tdata.gains) ~= "table" then tdata.gains = {} end
            local gainEntry = {
                xp = xp,
                t = current_t,
                src = (mobName ~= nil) and "kill" or "pending",
                name = mobName,
            }
            table.insert(tdata.gains, gainEntry)
            
            
            local dt = 0
            if type(XToLevel.Player.lastIemaUpdate) == "number" then 
                dt = current_t - XToLevel.Player.lastIemaUpdate 
            end
            if dt > 0 then
                local effectiveDt = math.max(dt, 5)
                local xp_per_sec = xp / effectiveDt
                local tau = (XToLevel.db.profile.timer.movingAverageWindow or 5) * 60
                local alpha = 1 - math.exp(-effectiveDt / tau)
                tdata.iema = (xp_per_sec * alpha) + ((tdata.iema or 0) * (1 - alpha))
            end
            XToLevel.Player.lastIemaUpdate = current_t

            
            
            
            
            
        end
	end
    
    
    if mobName ~= nil then
        
        if debug and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[XToLevelF Debug] Routing to KILL logic instantly.|r") end

        local caps = XToLevel.Lib and XToLevel.Lib.CAPS
        local pLevel = 1
        if caps and caps.unitLevel then
            local lvl = UnitLevel("player")
            if not IsSecret(lvl) and type(lvl) == "number" and lvl > 0 then
                pLevel = lvl
            end
        elseif UnitLevel then
            local ok, lvl = pcall(UnitLevel, "player")
            if ok and not IsSecret(lvl) and type(lvl) == "number" and lvl > 0 then
                pLevel = lvl
            end
        end

        local mobLevel = nil

        
        if UnitExists and UnitExists("target") then
            local tName = nil
            if caps and caps.unitName then
                tName = UnitName("target")
            elseif UnitName then
                local ok, n = pcall(UnitName, "target")
                if ok then tName = n end
            end
            if tName and not IsSecret(tName) and tName == mobName then
                local tLvl = nil
                if caps and caps.unitLevel then
                    tLvl = UnitLevel("target")
                elseif UnitLevel then
                    local ok, l = pcall(UnitLevel, "target")
                    if ok then tLvl = l end
                end
                if tLvl and not IsSecret(tLvl) and type(tLvl) == "number" and tLvl > 0 then
                    mobLevel = tLvl
                end
            end
        end

        
        if not mobLevel and self.lastAttacker and self.lastAttacker.name then
            local aName = self.lastAttacker.name
            if not IsSecret(aName) and aName == mobName and self.lastAttacker.level then
                local aLvl = self.lastAttacker.level
                if not IsSecret(aLvl) and type(aLvl) == "number" and aLvl > 0 then
                    mobLevel = aLvl
                end
            end
        end

        
        if not mobLevel and mobName and not IsSecret(mobName) and XToLevel.mobLevelsCache then
            mobLevel = XToLevel.mobLevelsCache[mobName]
        end

        
        if not mobLevel and XToLevel.Lib and XToLevel.Lib.EstimateMobLevel then
            mobLevel = XToLevel.Lib:EstimateMobLevel(pLevel, xp)
        end

        
        if mobLevel and mobName and not IsSecret(mobName) then
            if not XToLevel.mobLevelsCache then XToLevel.mobLevelsCache = {} end
            XToLevel.mobLevelsCache[mobName] = mobLevel
        end

		if XToLevel.Player:IsBattlegroundInProgress() then
			XToLevel.Player:AddBattlegroundKill(xp, mobName)
		else
			local unrestedXP = XToLevel.Player:AddKill(xp, mobName)
            if XToLevel.Player and XToLevel.Player.CheckRestedExhaustionTransition then
                XToLevel.Player:CheckRestedExhaustionTransition()
            end
            local cadence = XToLevel.Player:RecordMobKillCadence(mobName, current_t)
            XToLevel.Player:RecordEvent("Kill", mobName, xp, mobLevel, pLevel)
            if mobLevel and mobLevel > 0 and unrestedXP and unrestedXP > 0 then
                self:AddMobXpRecord(mobName, mobLevel, pLevel, unrestedXP, nil, cadence)
            end

			if XToLevel.db.profile.messages.playerFloating or XToLevel.db.profile.messages.playerChat then
				local killsRequired = XToLevel.Player:GetKillsRequired(unrestedXP)
				if killsRequired > 0 then
					XToLevel.Messages.Floating:PrintKill(mobName, killsRequired)
					XToLevel.Messages.Chat:PrintKill(mobName, killsRequired)
					XToLevel.Pet.nextMobName = mobName
				end
			end
			
			if XToLevel.Player:IsDungeonInProgress() then
	            XToLevel.Player:AddDungeonKill(unrestedXP, mobName, (xp - unrestedXP))
            end
		end
    else
        
        if debug and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00FF00[XToLevelF Debug] Generic XP (%d) detected. Queuing 0.5s delay...|r", xp)) end
        if self.pendingGenericXPTimer then
            self.timer:CancelTimer(self.pendingGenericXPTimer)
            self.pendingGenericXPTimer = nil
            if self.pendingGenericXP then
                local prevXP = self.pendingGenericXP
                self.pendingGenericXP = nil
                self:ProcessGenericXP(prevXP)
            end
        end
        self.pendingGenericXP = xp
        self.pendingGenericXPTimer = self.timer:ScheduleTimer(function()
            XToLevel.pendingGenericXPTimer = nil
            local pXP = XToLevel.pendingGenericXP or xp
            XToLevel.pendingGenericXP = nil
            XToLevel:ProcessGenericXP(pXP)
        end, 0.5)
    end
end

function XToLevel:OnPlayerXPUpdate(event)
    XToLevel.Player:SyncData()
    XToLevel.Average:Update()
	XToLevel.LDB:Update()
    
    XToLevel.db.char.data.killAverage = XToLevel.Player:GetAverageKillXP()
    XToLevel.db.char.data.questAverage = XToLevel.Player:GetAverageQuestXP()
    if XToLevel.Player and XToLevel.Player.CheckReadyToDing then
        XToLevel.Player:CheckReadyToDing()
    end
end

function XToLevel:OnUpdateExhaustion(event)
    XToLevel.Player:SyncData()
    if XToLevel.Player and XToLevel.Player.CheckRestedExhaustionTransition then
        XToLevel.Player:CheckRestedExhaustionTransition()
    end
    if self.QueueDisplayRefresh then
        self:QueueDisplayRefresh(false)
    else
        if XToLevel.Average and XToLevel.Average.Update then XToLevel.Average:Update() end
        if XToLevel.LDB and XToLevel.LDB.Update then XToLevel.LDB:Update() end
    end
    if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then
        XToLevel.BuffReminder:UpdateDisplay()
    end
end

function XToLevel:OnUnitPet(event, type)
	if type == "player" and XToLevel.Player.level ~= nil then
		XToLevel.Pet:Initialize()
		self:QueueDisplayRefresh(false)
	end
end

function XToLevel:OnUnitPetExperience(event)
	if not XToLevel.Player:IsBattlegroundInProgress() and XToLevel.Pet.isActive then
		local update, killsRemaining, mobName;
		update = XToLevel.Pet:Update()
		if update then
			if update.xp > 0 then
				killsRemaining = ceil(((XToLevel.Pet.maxXP or 0) - (XToLevel.Pet.xp or 0)) / update.xp)
				if killsRemaining > 0 then
					mobName = XToLevel.Pet:GetMobName()
					XToLevel.Messages.Floating:PrintPetKill(XToLevel.Pet:GetName(), mobName, killsRemaining)
					XToLevel.Messages.Chat:PrintPetKill(XToLevel.Pet:GetName(), mobName, killsRemaining)
				end
			end
	        if update.gainedLevel then
	            XToLevel.Messages.Floating:PrintPetLevel(XToLevel.Pet:GetName())
	            XToLevel.Messages.Chat:PrintPetLevel(XToLevel.Pet:GetName())
	        end
			self:QueueDisplayRefresh(false)
		end
	end
end

function XToLevel:OnPetUiUpdate(event)
	XToLevel.Pet:Initialize()
	self:QueueDisplayRefresh(false)
end

function XToLevel:OnPlayerEnteringBattleground(event)
	if XToLevel.Player.isActive then
		local bgName = XToLevel.Lib:GetCurrentBattlegroundName() or GetRealZoneText()
		XToLevel.Player:BattlegroundStart(bgName)
	else
		console:log("Entered BG. Player counter inactive. Count cancelled.")
	end
end

function XToLevel:OnLfgProposalSucceeded(event)
	self.hasLfgProposalSucceeded = true
end

function XToLevel:PlayerLeavingInstance(force)
    local isDeadOrGhost = false
    if XToLevel.Lib and XToLevel.Lib.SafeBool then
        isDeadOrGhost = XToLevel.Lib:SafeBool(UnitIsDeadOrGhost, "player")
    elseif UnitIsDeadOrGhost then
        local dead = UnitIsDeadOrGhost("player")
        isDeadOrGhost = (not IsSecret(dead)) and (dead == true or dead == 1)
    end
    if force == true or (XToLevel.Player:IsDungeonInProgress() and not isDeadOrGhost) then
        local zoneName = GetRealZoneText()
        local success = XToLevel.Player:DungeonEnd(zoneName)
        
        if success and XToLevel.Player.isActive then
            local remaining = XToLevel.Player.maxXP - XToLevel.Player.currentXP;
            local lastTotalXP = XToLevel.db.char.data.dungeonList[1].totalXP
            local dungeonsRemaning = XToLevel.Player:GetKillsRequired(lastTotalXP)
            
            if dungeonsRemaning > 0 then
                local name = XToLevel.db.char.data.dungeonList[1].name
                XToLevel.Messages.Floating:PrintDungeon(dungeonsRemaning)
	            XToLevel.Messages.Chat:PrintDungeon(dungeonsRemaning)
	            self:QueueDisplayRefresh(false)
            end
        end
    else
        console:log("PlayerLeavingInstance cancelled.")    
    end
end

function XToLevel:OnPartyMembersChanged(event)
    XToLevel.Player:UpdatePartyState()
end

function XToLevel:IsDonorEnabled(donorKey)
    if not donorKey then return false end
    local gen = self.db and self.db.profile and self.db.profile.general
    if gen and gen.donorIntegrations and type(gen.donorIntegrations) == "table" then
        return gen.donorIntegrations[donorKey] == true
    end
    return false
end

function XToLevel:CheckDonorImportProposal()
    if not self.ImportExport or not self.ImportExport.DetectAvailableDonors then return end

    local charKey = self.db and self.db.keys and self.db.keys.char
    local svChar = (self.db and self.db.sv and self.db.sv.char) or (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    local cEntry = (svChar and charKey and svChar[charKey]) or (self.db and self.db.char)

    
    if (self.db and self.db.char and self.db.char.data and self.db.char.data.donorImportDeclined)
        or (cEntry and cEntry.data and cEntry.data.donorImportDeclined) then
        return
    end

    
    local donors = self.ImportExport:DetectAvailableDonors(true, charKey)
    if not donors or #donors == 0 then return end

    
    local best = nil
    for _, d in ipairs(donors) do
        if d.missingCount and d.missingCount > 0 then
            best = d
            break
        end
    end

    if not best or (best.missingCount or 0) < 1 then return end

    local charName = UnitName("player") or "this character"
    local L = (ns and ns.L) or (XToLevel and XToLevel.L) or L or {}
    local promptFmt = L["Donor Import Prompt"] or "XToLevel detected leveling history from %s (%d levels).\n\nWould you like to import this data into XToLevel for %s?"
    local promptText = string.format(promptFmt, best.name, best.missingCount, charName)

    if StaticPopupDialogs then
        StaticPopupDialogs["XTOLEVEL_CONFIRM_DONOR_IMPORT"] = {
            text = promptText,
            button1 = L["Donor Import Button"] or "Import",
            button2 = L["Cancel"] or "Cancel",
            OnAccept = function()
                local res, err = XToLevel.ImportExport:ApplyDonorImport(best.key, charKey)
                if res and XToLevel.Messages and XToLevel.Messages.Print then
                    local succFmt = L["Donor Import Success Chat"] or "|cFF33FF33XToLevelF:|r Successfully imported %d levels from %s."
                    XToLevel.Messages:Print(string.format(succFmt, res.count or best.missingCount, res.donor or best.name))
                end
                if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
                    XToLevel.db.char.data.donorImportCompleted = true
                end
                if cEntry and cEntry.data then
                    cEntry.data.donorImportCompleted = true
                end
                if XToLevel.Visualizer and XToLevel.Visualizer.RefreshDetails then
                    XToLevel.Visualizer:RefreshDetails()
                end
            end,
            OnCancel = function()
                if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
                    XToLevel.db.char.data.donorImportDeclined = true
                end
                if cEntry and cEntry.data then
                    cEntry.data.donorImportDeclined = true
                end
                if XToLevel.Messages and XToLevel.Messages.Print then
                    local declMsg = L["Donor Import Declined Chat"] or "|cFF888888XToLevelF:|r Donor import skipped. You can import later using /xtlf import donor."
                    XToLevel.Messages:Print(declMsg)
                end
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }

        if StaticPopup_Show then
            StaticPopup_Show("XTOLEVEL_CONFIRM_DONOR_IMPORT")
        end
    end
end

function XToLevel:OnPlayerEnteringWorld(event, isLogin, isReload)
    if XToLevel.Config and XToLevel.Config.Verify then
        
        
        XToLevel.Config:Verify("runtime")
    end
    if self.UpdateCharacterManifest then
        self:UpdateCharacterManifest()
    end
    if XToLevel.Player and XToLevel.Player.SyncData then
        XToLevel.Player:SyncData()
    end
    if self.InitStateBuffer then
        self:InitStateBuffer()
    end
    if self.SampleStateBuffer then
        self:SampleStateBuffer()
    end
    if XToLevel.Player and XToLevel.Player.ReconcileActivityState then
        XToLevel.Player:ReconcileActivityState()
        XToLevel.Player.activity.lastAt = XToLevel.Player:GetActivityNow()
    end
    if self.OnQuestLogUpdate then
        self:OnQuestLogUpdate()
    end
    if self.QueueDisplayRefresh then
        self:QueueDisplayRefresh(false)
    else
        if XToLevel.Average and XToLevel.Average.Update then XToLevel.Average:Update() end
        if XToLevel.LDB and XToLevel.LDB.Update then XToLevel.LDB:Update() end
    end
    if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then
        XToLevel.BuffReminder:UpdateDisplay()
    end
	if self.hasLfgProposalSucceeded then
		local inInstance, instanceType = false, nil
		if IsInInstance then
			inInstance, instanceType = IsInInstance()
		end
		if XToLevel.Player and XToLevel.Player.IsDungeonInProgress and XToLevel.Player:IsDungeonInProgress() and inInstance and instanceType == "party" then
            if self.PlayerLeavingInstance then self:PlayerLeavingInstance() end
            if XToLevel.Player.DungeonStart then XToLevel.Player:DungeonStart() end
		end
		self.hasLfgProposalSucceeded = false
	end

	if GetRealZoneText and GetRealZoneText() ~= "" then
		if XToLevel.Player and XToLevel.Player.IsBattlegroundInProgress and XToLevel.Player:IsBattlegroundInProgress() and XToLevel.Lib and XToLevel.Lib.IsInBattleground and not XToLevel.Lib:IsInBattleground() then
			if XToLevel.Player.isActive then
				local bgsRequired = XToLevel.Player:GetQuestsRequired(XToLevel.db.char.data.bgList[1].totalXP)
				XToLevel.Player:BattlegroundEnd()
				self:QueueDisplayRefresh(false)
				if bgsRequired > 0 and XToLevel.Messages then
					if XToLevel.Messages.Floating then XToLevel.Messages.Floating:PrintBattleground(bgsRequired) end
					if XToLevel.Messages.Chat then XToLevel.Messages.Chat:PrintBattleground(bgsRequired) end
				end
			end
		else
			local inInstance, instanceType = false, nil
			if IsInInstance then
				inInstance, instanceType = IsInInstance()
			end
			if XToLevel.Player and XToLevel.Player.IsDungeonInProgress and not XToLevel.Player:IsDungeonInProgress() and inInstance and instanceType == "party" then
	            if XToLevel.Player.DungeonStart then XToLevel.Player:DungeonStart() end
			elseif XToLevel.Player and XToLevel.Player.IsDungeonInProgress and not inInstance and XToLevel.Player:IsDungeonInProgress() then
	            if self.PlayerLeavingInstance then self:PlayerLeavingInstance() end
			end
		end
	end

    if self.RequestTimePlayed and (not self.IsTimePlayedNeeded or self:IsTimePlayedNeeded()) then
        if self.timer and self.timer.ScheduleTimer then
            self.timer:ScheduleTimer(function() XToLevel:RequestTimePlayed(false) end, 3)
        else
            self:RequestTimePlayed(false)
        end
    end

    if isLogin then
        self:CheckDonorImportProposal()
    end
end

function XToLevel:OnPlayerUnghost(event)
    
    
    
    
    
    
    if self.playerHasXpLossRequest and not self.playerHasResurrectRequest then
        if XToLevel.Player:IsDungeonInProgress() then
            self:PlayerLeavingInstance(true)
        else
            console:log("Spirit heal without being inside an instance. Action cancelled.");
        end
        self.playerHasXpLossRequest = false;
    end

    
    
    self.playerHasXpLossRequest = false
    self.playerHasResurrectRequest = false

    self.lastAttacker = nil
    self.lastTargetThreat = nil
    self.lastDamage = nil
    if self.stateBuffer then
        wipe(self.stateBuffer)
    end

    
    if XToLevel.Player and XToLevel.Player.OnPlayerUnghost then
        XToLevel.Player:OnPlayerUnghost()
    end
end

function XToLevel:OnPlayerAlive(event)
    self.lastAttacker = nil
    self.lastTargetThreat = nil
    self.lastDamage = nil
    if self.stateBuffer then
        wipe(self.stateBuffer)
    end

    if XToLevel.Player and XToLevel.Player.OnCorpseReleased then
        XToLevel.Player:OnCorpseReleased()
    end
end

function XToLevel:OnConfirmXpLoss(event)
    self.playerHasXpLossRequest = true;
end

function XToLevel:OnResurrectRequest(event)
    self.playerHasResurrectRequest = true;
end

function XToLevel:OnAreaChanged(event)
    if XToLevel.Player and XToLevel.Player.UpdateZoneTracking then
        XToLevel.Player:UpdateZoneTracking()
    end
    if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then
        XToLevel.BuffReminder:UpdateDisplay()
    end
	if XToLevel.Player:IsBattlegroundInProgress() and XToLevel.Player.isActive then
		local oldZone = XToLevel.db.char.data.bgList[1].name
		local newZone = XToLevel.Lib:GetCurrentBattlegroundName() or GetRealZoneText()
		if not oldZone or oldZone == false or oldZone == "" then
			XToLevel.db.char.data.bgList[1].name = newZone
			console:log(" - BG name set: " .. tostring(newZone))
		else
            if oldZone ~= newZone and not XToLevel.Lib:IsInBattleground() then
			    console:log(" - BG ended (" .. tostring(oldZone) .." vs " .. tostring(newZone) ..").")
                local bgsRequired = XToLevel.Player:GetQuestsRequired(XToLevel.db.char.data.bgList[1].totalXP)
                XToLevel.Player:BattlegroundEnd()
                XToLevel.Average:Update()
                XToLevel.LDB:BuildAndCachePattern();
                XToLevel.LDB:Update()
                if bgsRequired > 0 then
                    XToLevel.Messages.Floating:PrintBattleground(bgsRequired)
                    XToLevel.Messages.Chat:PrintBattleground(bgsRequired)
                end
			elseif oldZone ~= newZone and XToLevel.Lib:IsInBattleground() then
                console:log(" - Player switched battlegrounds (" .. tostring(oldZone) .." -> " .. tostring(newZone) ..").")
                XToLevel.Player:BattlegroundEnd()
                XToLevel.Player:BattlegroundStart(newZone)
			end
		end
	elseif not XToLevel.Player:IsBattlegroundInProgress() and XToLevel.Player.isActive and XToLevel.Lib:IsInBattleground() then
		local bgName = XToLevel.Lib:GetCurrentBattlegroundName() or GetRealZoneText()
		XToLevel.Player:BattlegroundStart(bgName)
	end

    if event == "ZONE_CHANGED_NEW_AREA" and self.RequestTimePlayed and (not self.IsTimePlayedNeeded or self:IsTimePlayedNeeded()) then
        self:RequestTimePlayed(false)
    end
end

function XToLevel:OnTimePlayedMsg(event, total, level)
	local isSecret = IsSecret or (self and self.IsSecret and function(v) return self:IsSecret(v) end) or issecretvalue
	if isSecret and (isSecret(total) or isSecret(level)) then
		return
	end
	if type(total) ~= "number" or type(level) ~= "number" or total ~= total or level ~= level then
		return
	end
	if total <= 0 or level < 0 then
		return
	end

	local now = (GetTime and GetTime()) or (time and time()) or 0
	if self.isSilentTimePlayedRequest or (self.IsSilentPlayedSuppressed and self.IsSilentPlayedSuppressed()) then
		silentSuppressionExpiry = math.max(silentSuppressionExpiry, now + 3)
	end
	self.isSilentTimePlayedRequest = false
	if self.ScheduleRestoreTimePlayedChat then
		self:ScheduleRestoreTimePlayedChat()
	elseif XToLevel and XToLevel.ScheduleRestoreTimePlayedChat then
		XToLevel:ScheduleRestoreTimePlayedChat()
	elseif ScheduleRestoreTimePlayedChat then
		ScheduleRestoreTimePlayedChat()
	end

	if XToLevel.Player and XToLevel.Player.UpdateTimePlayed then
		XToLevel.Player:UpdateTimePlayed(total, level)
	end
	
	if self.pendingLevelUpSpeedrun then
		local targetLevel = self.pendingLevelUpSpeedrun
		local requestEpoch = self.pendingEpoch
		local currentEpoch = self.pbEpoch or 0

		
		
		if requestEpoch and requestEpoch ~= currentEpoch then
			self.pendingEpoch = currentEpoch
			if self.timer and self.timer.ScheduleTimer then
				self.timer:ScheduleTimer(function() XToLevel:RequestTimePlayed(true) end, 1)
			else
				self:RequestTimePlayed(true)
			end
			return
		end

		
		if level > total then
			return
		end

		
		if self.lastServerTotalTime and total < self.lastServerTotalTime then
			return
		end

		
		
		if self.levelUpTime and level > (math.max(0, now - self.levelUpTime) + 3) then
			if self.timer and self.timer.ScheduleTimer then
				self.timer:ScheduleTimer(function() XToLevel:RequestTimePlayed(true) end, 2)
			end
			return
		end

		
		local boundary = total - level
		if boundary < 0 then
			return
		end

		local oldLevel = targetLevel - 1
		local history = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory
		if type(history) == "table" then
			for oLvl, entry in pairs(history) do
				local numLvl = tonumber(oLvl)
				if numLvl and type(entry) == "table" then
					local otherTime = entry.cumulativeTime or entry.cumulativeRuntime
					if type(otherTime) == "number" and otherTime > 0 then
						if (numLvl < oldLevel and otherTime > boundary) or (numLvl > oldLevel and otherTime < boundary) then
							
							return
						end
					end
				end
			end
		end

		
		
		
		self.lastServerTotalTime = total
		self.pendingLevelUpSpeedrun = nil
		self.pendingEpoch = nil
		self.levelUpTime = nil

		
		if type(history) == "table" and history[oldLevel] then
			history[oldLevel].estimated = false
			history[oldLevel].cumulativeTime = boundary
		end

		
		if XToLevel.Player and XToLevel.Player.RecordSpeedrunSplit then
			local pbDelta = XToLevel.Player:RecordSpeedrunSplit(total, level, targetLevel)
			if pbDelta then
				local color = "|cff00ff00"
				if pbDelta > 0 then
					color = "|cffff0000+"
				end
				local text = string.format("Level %d PB Delta: %s%s|r", targetLevel, color, XToLevel.Lib:TimeFormat(math.abs(pbDelta))) 
				if XToLevel.Messages then
					if XToLevel.Messages.Floating and XToLevel.Messages.Floating.Print then
						XToLevel.Messages.Floating:Print(text)
					end
					if XToLevel.Messages.Print then
						XToLevel.Messages:Print(text)
					end
				end
			end
		end

		if XToLevel.Visualizer and XToLevel.Visualizer.frame and XToLevel.Visualizer.frame.IsShown and XToLevel.Visualizer.frame:IsShown() then
			if XToLevel.Visualizer.Render then
				XToLevel.Visualizer:Render()
			end
		end
	else
		self.lastServerTotalTime = math.max(self.lastServerTotalTime or 0, total)
	end
end

XToLevel.TIME_PLAYED_INTERVAL = 60
XToLevel.lastTimePlayedRequest = 0
XToLevel.isSilentTimePlayedRequest = false

function XToLevel:IsTimePlayedNeeded()
	local tCfg = self.db and self.db.profile and self.db.profile.ldb and self.db.profile.ldb.tooltip
	if not tCfg or tCfg.showTotalTimePlayed ~= false then
		return true
	end

	local timerCfg = self.db and self.db.profile and self.db.profile.timer
	if timerCfg and timerCfg.enabled ~= false then
		if timerCfg.mode == 2 or (timerCfg.mode == 4 and timerCfg.allowLevelFallback ~= false) then
			return true
		end
	end

	local grCfg = self.db and self.db.profile and self.db.profile.ghostRace
	if grCfg and grCfg.enabled then
		return true
	end

	return false
end

function XToLevel:RequestTimePlayed(force)
	if not force and not self:IsTimePlayedNeeded() then
		return false
	end
	local now = (GetTime and GetTime()) or (time and time()) or 0
	if not force and self.lastTimePlayedRequest and (now - self.lastTimePlayedRequest) < (self.TIME_PLAYED_INTERVAL or 60) then
		return false
	end
	self.lastTimePlayedRequest = now
	self.isSilentTimePlayedRequest = true
	silentSuppressionExpiry = now + 10
	suppressedPlayedLines = 0
	MuteTimePlayedChat()
	if RequestTimePlayed then
		RequestTimePlayed()
		return true
	end
	return false
end

function XToLevel:RequestTimePlayedSilently(force)
	return self:RequestTimePlayed(force == nil and true or force)
end

function XToLevel.RequestTimePlayedSilently(force)
	if XToLevel and XToLevel.RequestTimePlayed then
		return XToLevel:RequestTimePlayed(force == nil and true or force)
	else
		local now = (GetTime and GetTime()) or (time and time()) or 0
		silentSuppressionExpiry = now + 10
		suppressedPlayedLines = 0
		MuteTimePlayedChat()
		if RequestTimePlayed then
			RequestTimePlayed()
		end
	end
end

if _G and _G.RequestTimePlayedSilently == nil then
	_G.RequestTimePlayedSilently = XToLevel.RequestTimePlayedSilently
end

function XToLevel.TimePlayedTriggerCallback(self)
	local obj = (type(self) == "table" and self.IsTimePlayedNeeded and self) or XToLevel
	if obj and obj.IsTimePlayedNeeded and not obj:IsTimePlayedNeeded() then
		return
	end
	if obj and obj.RequestTimePlayed then
		obj:RequestTimePlayed(false)
	end
end

function XToLevel:OnSlashCommand(arg1)
	local trimmed = (type(arg1) == "string" and arg1:match("^%s*(.-)%s*$")) or ""
	local cmd = trimmed:lower()
	if cmd == "grind" or cmd == "kr" then
		if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer then
			XToLevel.db.profile.timer.mode = 3
		end
		if XToLevel.Player and XToLevel.Player.UpdateTimer then XToLevel.Player:UpdateTimer() end
		if XToLevel.Average and XToLevel.Average.Update then XToLevel.Average:Update() end
		if XToLevel.LDB and XToLevel.LDB.BuildAndCachePattern then XToLevel.LDB:BuildAndCachePattern() end
		if XToLevel.LDB and XToLevel.LDB.Update then XToLevel.LDB:Update() end
		local modeName = (L and L["Kill Range"]) or "Kill Range"
		local fmt = (L and L["XP/h data source set to %s."]) or "XP/h data source set to: %s."
		if XToLevel.Messages and XToLevel.Messages.Print then
			XToLevel.Messages:Print(string.format(fmt, modeName))
		end
	elseif cmd == "session" then
		if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer then
			XToLevel.db.profile.timer.mode = 1
		end
		if XToLevel.Player and XToLevel.Player.UpdateTimer then XToLevel.Player:UpdateTimer() end
		if XToLevel.Average and XToLevel.Average.Update then XToLevel.Average:Update() end
		if XToLevel.LDB and XToLevel.LDB.BuildAndCachePattern then XToLevel.LDB:BuildAndCachePattern() end
		if XToLevel.LDB and XToLevel.LDB.Update then XToLevel.LDB:Update() end
		local modeName = (L and L["Session"]) or "Session"
		local fmt = (L and L["XP/h data source set to %s."]) or "XP/h data source set to: %s."
		if XToLevel.Messages and XToLevel.Messages.Print then
			XToLevel.Messages:Print(string.format(fmt, modeName))
		end
	elseif cmd == "level" then
		if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer then
			XToLevel.db.profile.timer.mode = 2
		end
		if XToLevel.Player and XToLevel.Player.UpdateTimer then XToLevel.Player:UpdateTimer() end
		if XToLevel.Average and XToLevel.Average.Update then XToLevel.Average:Update() end
		if XToLevel.LDB and XToLevel.LDB.BuildAndCachePattern then XToLevel.LDB:BuildAndCachePattern() end
		if XToLevel.LDB and XToLevel.LDB.Update then XToLevel.LDB:Update() end
		local modeName = (L and L["Level"]) or "Level"
		local fmt = (L and L["XP/h data source set to %s."]) or "XP/h data source set to: %s."
		if XToLevel.Messages and XToLevel.Messages.Print then
			XToLevel.Messages:Print(string.format(fmt, modeName))
		end
		if XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
			XToLevel:RequestTimePlayed(false)
		end
	elseif cmd == "auto" then
		if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.timer then
			XToLevel.db.profile.timer.mode = 4
		end
		if XToLevel.Player and XToLevel.Player.ResetAutoTimerState then XToLevel.Player:ResetAutoTimerState() end
		if XToLevel.Player and XToLevel.Player.UpdateTimer then XToLevel.Player:UpdateTimer() end
		if XToLevel.Average and XToLevel.Average.Update then XToLevel.Average:Update() end
		if XToLevel.LDB and XToLevel.LDB.BuildAndCachePattern then XToLevel.LDB:BuildAndCachePattern() end
		if XToLevel.LDB and XToLevel.LDB.Update then XToLevel.LDB:Update() end
		local modeName = (L and L["Auto"]) or "Auto"
		local fmt = (L and L["XP/h data source set to %s."]) or "XP/h data source set to: %s."
		if XToLevel.Messages and XToLevel.Messages.Print then
			XToLevel.Messages:Print(string.format(fmt, modeName))
		end
		if XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
			XToLevel:RequestTimePlayed(false)
		end
	elseif cmd == "clear kills" then
		XToLevel.Player:ClearKills()
		XToLevel.Player.killAverage = nil
		XToLevel.Messages:Print("Player kill records cleared.")
		XToLevel.Average:Update()
        XToLevel.LDB:BuildAndCachePattern();
		XToLevel.LDB:Update()
	elseif cmd == "clear quests" then
		XToLevel.Player:ClearQuests()
		XToLevel.Player.questAverage = nil
		XToLevel.Messages:Print("Player quests records cleared.")
		XToLevel.Average:Update()
        XToLevel.LDB:BuildAndCachePattern();
		XToLevel.LDB:Update()
	elseif cmd == "clear bg" then
		XToLevel.Player:ClearBattlegrounds()
		XToLevel.Player.bgAverage = nil
		XToLevel.Player.bgObjAverage = nil
		XToLevel.Messages:Print("Player battleground records cleared.")
		XToLevel.Average:Update()
        XToLevel.LDB:BuildAndCachePattern();
		XToLevel.LDB:Update()
	elseif cmd == "clear dungeons" then
        XToLevel.Player:ClearDungeonList()
        XToLevel.Messages:Print("Player dungeon records cleared.")
        XToLevel.Average:Update()
        XToLevel.LDB:BuildAndCachePattern();
        XToLevel.LDB:Update()
	elseif cmd == "pause" or cmd == "resume" then
		XToLevel.Player:ToggleTimerPause()
	elseif cmd == "pet list" then
		console:log("-- Pet list--")
		for petName, petList in pairs(XToLevel.db.char.pet.killList) do
			console:log("List for: " .. petName)
			for killIndex, killXP in ipairs(petList) do
				console:log(" #"..killIndex..": "..killXP)
			end
		end
	elseif cmd == "dlist" then
        console:log("-- Dungeon list--")
        for index, data in ipairs(XToLevel.db.char.data.dungeonList) do
            console:log("#" .. tostring(index))
            console:log("  inProgress: ".. tostring(data.inProgress))
            console:log("  name: ".. tostring(data.name))
            console:log("  level: ".. tostring(data.level))
            console:log("  totalXP: ".. tostring(data.totalXP))
            console:log("  rested: ".. tostring(data.rested))
            console:log("  killCount: ".. tostring(data.killCount))
            console:log("  killTotal: ".. tostring(data.killTotal))
        end
    elseif cmd == "blist" then
        console:log("-- BG list--")
        for index, data in ipairs(XToLevel.db.char.data.bgList) do
            console:log("#" .. tostring(index))
            console:log("  inProgress: ".. tostring(data.inProgress))
            console:log("  name: ".. tostring(data.name))
            console:log("  level: ".. tostring(data.level))
            console:log("  totalXP: ".. tostring(data.totalXP))
            console:log("  killCount: ".. tostring(data.killCount))
            console:log("  killTotal: ".. tostring(data.killTotal))
        end
	elseif cmd == "history" or cmd == "chart" or cmd == "dashboard" then
		if XToLevel.Visualizer then
			XToLevel.Visualizer:Toggle()
		else
			XToLevel.Messages:Print("Visualizer module failed to load.")
		end
	elseif cmd == "help" then
		if XToLevel.Messages and XToLevel.Messages.Print then
			XToLevel.Messages:Print("|cFF00CCFF[XToLevelF]|r Commands: /xtlf [history|config|auto|session|level|grind|pause|export|import|ghost|perf|clear kills/quests/bg/dungeons|debug]")
		end
	elseif cmd == "export" or cmd:sub(1, 7) == "export " then
		if XToLevel.ImportExport then
			local sub = cmd:sub(8):match("^%s*(.-)%s*$")
			if sub == "all" then
				XToLevel.ImportExport:OpenExportDialog("ALL")
			elseif sub == "char" then
				XToLevel.ImportExport:OpenExportDialog("CHAR")
			elseif sub == "levels" then
				XToLevel.ImportExport:OpenExportDialog("LEVELS")
			elseif sub == "ghost" then
				XToLevel.ImportExport:OpenExportDialog("GHOST")
			elseif sub == "csv" then
				XToLevel.ImportExport:OpenExportDialog("CSV")
			elseif sub == "md" or sub == "markdown" then
				XToLevel.ImportExport:OpenExportDialog("MARKDOWN")
			else
				XToLevel.ImportExport:OpenExportDialog("ALL")
			end
		end
	elseif cmd == "import" or cmd:sub(1, 7) == "import " then
		if XToLevel.ImportExport then
			local sub = cmd:sub(8):match("^%s*(.-)%s*$")
			if sub == "donor" or sub:sub(1, 6) == "donor " then
				local specificDonor = trimmed:sub(8):match("^%s*(.-)%s*$"):sub(7):match("^%s*(.-)%s*$")
				if specificDonor == "" then specificDonor = nil end
				local res, err = XToLevel.ImportExport:ApplyDonorImport(specificDonor)
				if res then
					local succFmt = (L and L["Donor Import Success Chat"]) or "|cFF33FF33XToLevelF:|r Successfully imported %d levels from %s."
					if XToLevel.Messages and XToLevel.Messages.Print then
						XToLevel.Messages:Print(string.format(succFmt, res.count, res.donor))
					end
				else
					local errMsg = err or ((L and L["Donor Import No Data"]) or "|cFFFF5533XToLevelF:|r No third-party data found.")
					if XToLevel.Messages and XToLevel.Messages.Print then
						XToLevel.Messages:Print(errMsg)
					end
				end
			else
				XToLevel.ImportExport:OpenImportDialog()
			end
		end
    elseif cmd == "debug" then
        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general then
            XToLevel.db.profile.general.showDebug = not XToLevel.db.profile.general.showDebug
            local state = XToLevel.db.profile.general.showDebug and "|cFF00FF00ENABLED|r" or "|cFFFF3333DISABLED|r"
            if DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage("|cFF00CCFF[XToLevelF]|r Debug info is now " .. state)
            end
            
            XToLevel:SyncDebugProbes()
        end
	elseif cmd == "perf" or cmd:sub(1, 5) == "perf " then
		if XToLevel.PerfMonitor and XToLevel.PerfMonitor.HandleSlashCommand then
			local sub = cmd:match("^perf%s*(.-)$") or ""
			XToLevel.PerfMonitor:HandleSlashCommand(sub)
		end
	elseif cmd == "ghost" or cmd:sub(1, 6) == "ghost " then
		local subCmd = cmd:match("^ghost%s+(.-)$")
		if not subCmd or subCmd == "" then
			XToLevel.Config:Open("GhostRace")
		elseif subCmd == "clear" then
			if XToLevel.GhostRace and XToLevel.GhostRace.ClearActiveGhosts then
				XToLevel.GhostRace:ClearActiveGhosts()
			end
			local active = (XToLevel.db and XToLevel.db.char and XToLevel.db.char.ghostRace and XToLevel.db.char.ghostRace.activeGhosts)
				or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.activeGhosts)
			if type(active) == "table" then
				if wipe then wipe(active) elseif table.wipe then table.wipe(active) else for k in pairs(active) do active[k] = nil end end
			end
			if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
				XToLevel.GhostRace:RebuildActiveCurves(true)
			end
			if XToLevel.Average and XToLevel.Average.Update then
				XToLevel.Average:Update()
			end
			if XToLevel.Messages and XToLevel.Messages.Print then
				local msg = (L and L["Clear Active Ghosts"]) or "Clear Active Ghosts"
				local fmt = (L and L["Ghost Race: %s"]) or "Ghost Race: %s"
				XToLevel.Messages:Print(string.format(fmt, msg))
			end
		elseif subCmd == "mode" then
			local newMode = "level"
			if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
				local cur = XToLevel.db.profile.ghostRace.mode
				newMode = (cur == "level") and "cumulative" or "level"
				XToLevel.db.profile.ghostRace.mode = newMode
			end
			if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
				XToLevel.GhostRace:RebuildActiveCurves(true)
			end
			if XToLevel.Average and XToLevel.Average.Update then
				XToLevel.Average:Update()
			end
			if XToLevel.Messages and XToLevel.Messages.Print then
				local modeStr = (newMode == "cumulative") and ((L and L["Cumulative Run (From Level 1)"]) or "Cumulative") or ((L and L["Per-Level Split (Resets each level)"]) or "Per-Level Split")
				local fmt = (L and L["Ghost Race: %s"]) or "Ghost Race: %s"
				XToLevel.Messages:Print(string.format(fmt, modeStr))
			end
		elseif subCmd == "add" or subCmd:sub(1, 4) == "add " then
			local rawTarget = trimmed:match("^[Gg][Hh][Oo][Ss][Tt]%s+[Aa][Dd][Dd]%s*(.-)$") or ""
			local target = rawTarget:match("^%s*(.-)%s*$")
			if target and target ~= "" then
				local avail = (XToLevel.GhostRace and XToLevel.GhostRace.GetAvailableGhostsList and XToLevel.GhostRace:GetAvailableGhostsList()) or {}
				local targetLower = target:lower()
				local matchedId = nil
				for gId, _ in pairs(avail) do
					if gId:lower() == targetLower then
						matchedId = gId
						break
					end
				end
				if not matchedId then
					for gId, label in pairs(avail) do
						local clean = label:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
						if clean:find(targetLower, 1, true) or gId:lower():find(targetLower, 1, true) then
							matchedId = gId
							break
						end
					end
				end
				if matchedId then
					if XToLevel.GhostRace and XToLevel.GhostRace.AddActiveGhost then
						local ok, reason = XToLevel.GhostRace:AddActiveGhost(matchedId)
						if not ok and reason == "exists" then
							if XToLevel.Messages and XToLevel.Messages.Print then
								local fmt = (L and L["Ghost '%s' is already active."]) or "Ghost '%s' is already active."
								XToLevel.Messages:Print(string.format(fmt, matchedId))
							end
						elseif not ok and reason == "max" then
							if XToLevel.Messages and XToLevel.Messages.Print then
								local fmt = (L and L["Maximum active ghosts reached (%d)."]) or "Maximum active ghosts reached (%d)."
								XToLevel.Messages:Print(string.format(fmt, (XToLevel.GhostRace and XToLevel.GhostRace.MAX_ACTIVE_GHOSTS) or 5))
							end
						elseif ok then
							if XToLevel.GhostRace.RebuildActiveCurves then
								XToLevel.GhostRace:RebuildActiveCurves(true)
							end
							if XToLevel.Average and XToLevel.Average.Update then
								XToLevel.Average:Update()
							end
							if XToLevel.Messages and XToLevel.Messages.Print then
								local fmt = (L and L["Ghost Race: %s"]) or "Ghost Race: %s"
								XToLevel.Messages:Print(string.format(fmt, matchedId))
							end
						end
					else
						local active = (XToLevel.db and XToLevel.db.char and XToLevel.db.char.ghostRace and XToLevel.db.char.ghostRace.activeGhosts)
							or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.activeGhosts)
						local alreadyActive = false
						local maxReached = false
						local maxActive = (XToLevel.GhostRace and XToLevel.GhostRace.MAX_ACTIVE_GHOSTS) or 5
						if active then
							for _, id in ipairs(active) do
								if id == matchedId then
									alreadyActive = true
									break
								end
							end
							if not alreadyActive then
								if #active >= maxActive then
									maxReached = true
								else
									table.insert(active, matchedId)
								end
							end
						end
						if alreadyActive then
							if XToLevel.Messages and XToLevel.Messages.Print then
								local fmt = (L and L["Ghost '%s' is already active."]) or "Ghost '%s' is already active."
								XToLevel.Messages:Print(string.format(fmt, matchedId))
							end
						elseif maxReached then
							if XToLevel.Messages and XToLevel.Messages.Print then
								local fmt = (L and L["Maximum active ghosts reached (%d)."]) or "Maximum active ghosts reached (%d)."
								XToLevel.Messages:Print(string.format(fmt, maxActive))
							end
						else
							if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
								XToLevel.GhostRace:RebuildActiveCurves(true)
							end
							if XToLevel.Average and XToLevel.Average.Update then
								XToLevel.Average:Update()
							end
							if XToLevel.Messages and XToLevel.Messages.Print then
								local fmt = (L and L["Ghost Race: %s"]) or "Ghost Race: %s"
								XToLevel.Messages:Print(string.format(fmt, matchedId))
							end
						end
					end
				else
					if XToLevel.Messages and XToLevel.Messages.Print then
						local cleanTarget = (XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(target)) or target
						local fmt = (L and L["Ghost target '%s' not found."]) or "Ghost target '%s' not found."
						XToLevel.Messages:Print(string.format(fmt, cleanTarget))
					end
				end
			else
				XToLevel.Config:Open("GhostRace")
			end
		elseif subCmd == "import" or subCmd:sub(1, 7) == "import " then
			local rawPayload = trimmed:match("^[Gg][Hh][Oo][Ss][Tt]%s+[Ii][Mm][Pp][Oo][Rr][Tt]%s*(.-)$") or ""
			local payload = rawPayload:match("^%s*(.-)%s*$")
			if not payload or payload == "" then
				if XToLevel.Messages and XToLevel.Messages.Print then
					local msg = (L and L["Usage: /xtl ghost import <string>"]) or "Usage: /xtl ghost import <string>"
					XToLevel.Messages:Print(msg)
				end
			elseif XToLevel.GhostRace and XToLevel.GhostRace.ImportGhostString then
				local ok, errOrKey = XToLevel.GhostRace:ImportGhostString(payload)
				if ok then
					if XToLevel.GhostRace.RebuildActiveCurves then
						XToLevel.GhostRace:RebuildActiveCurves(true)
					end
					if XToLevel.Average and XToLevel.Average.Update then
						XToLevel.Average:Update()
					end
					if XToLevel.Messages and XToLevel.Messages.Print then
						local fmt = (L and L["Imported ghost run '%s' successfully."]) or "Imported ghost run '%s' successfully."
						XToLevel.Messages:Print(string.format(fmt, tostring(errOrKey)))
					end
				else
					if XToLevel.Messages and XToLevel.Messages.Print then
						local fmt = (L and L["Failed to import ghost: %s"]) or "Failed to import ghost: %s"
						XToLevel.Messages:Print(string.format(fmt, tostring(errOrKey)))
					end
				end
			end
		else
			XToLevel.Config:Open("GhostRace")
		end
	else
		XToLevel.Config:Open()
	end
end

XToLevel:RegisterEvent("PLAYER_LOGIN", "OnPlayerLogin")
