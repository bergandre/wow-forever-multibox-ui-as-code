local addonName, addonTable = ...
local wipe = wipe or table.wipe or function(t) if type(t) == "table" then for k in pairs(t) do t[k] = nil end end return t end

XToLevel.TIMER_MODES = {
    [1] = "Session",
    [2] = "Level",
    [3] = "Kill Range",
    [4] = "Auto",
}

XToLevel.LDB_PATTERNS = {
    "default",
    "minimal",
    "minimal_dashed",
    "brackets",
    "countdown",
    "custom"
}
XToLevel.Config = { }
XToLevel.Config.frames = { }

function XToLevel.Config:Initialize()
    LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("XToLevelF", XToLevel.Config.GetOptions)

    StaticPopupDialogs['XToLevelConfig_MessageColorsReset'] = {
		text = L["Color Reset Dialog"],
		button1 = L["Yes"],
		button2 = L["No"],
		OnAccept = function()
			XToLevel.db.profile.messages.colors = {
				playerKill = {0.72, 1, 0.71, 1},
				playerQuest = {0.5, 1, 0.7, 1},
				playerBattleground = {1, 0.5, 0.5, 1},
				playerDungeon = {1, 0.75, 0.35, 1},
				playerLevel = {0.35, 1, 0.35, 1},
                petKill = {0.72, 1, 0.71, 1},
                archaeology = {1.0, 0.5, 0.15, 1},
                readyToDing = {1.0, 0.82, 0.0, 1.0},
                restedExhausted = {0.5, 0.75, 1.0, 1.0},
			};
			XToLevel.Config:Open("Messages")
		end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}

    
    
    
    local function RefreshAfterReset()
        XToLevel.Average:Update()
        XToLevel.LDB:BuildAndCachePattern()
        XToLevel.LDB:Update()
    end

    local RESET_SPECS = {
        { key = "ResetPlayerKills",  text = L["Reset Player Kill Dialog"],  fn = function() XToLevel.Player:ClearKills() end },
        { key = "ResetPlayerQuests", text = L["Reset Player Quest Dialog"], fn = function() XToLevel.Player:ClearQuests() end },
        { key = "ResetBattles",      text = L["Reset Battleground Dialog"], fn = function() XToLevel.Player:ClearBattlegrounds() end },
        { key = "ResetPetBattles",   text = L["Reset Pet Battles Dialog"],  fn = function() XToLevel.Player:ClearPetBattles() end },
        { key = "ResetDungeons",     text = L["Reset Dungeon Dialog"],     fn = function() XToLevel.Player:ClearDungeonList() end },
        { key = "ResetPetKills",     text = L["Reset Pet Kill Dialog"],    fn = function() XToLevel.Pet:ClearKills() end },
        { key = "ResetGathering",    text = L["Reset Gathering Dialog"],   fn = function() XToLevel.db.char.data.gathering = {} end },
    }

    for i = 1, #RESET_SPECS do
        local spec = RESET_SPECS[i]
        StaticPopupDialogs['XToLevelConfig_' .. spec.key] = {
            text = spec.text,
            button1 = L["Yes"],
            button2 = L["No"],
            OnAccept = function()
                spec.fn()
                RefreshAfterReset()
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
        }
    end
    
    
    StaticPopupDialogs['XToLevelConfig_ResetTimer'] = {
	    text = L["Reset Timer Dialog"],
	    button1 = L["Yes"],
	    button2 = L["No"],
	    OnAccept = function()
	        XToLevel.db.char.data.timer.start = time()
			XToLevel.db.char.data.timer.total = 0
            XToLevel.db.char.data.timer.paused = false
            XToLevel.db.char.data.timer.timePlayed_accumulated = 0
            XToLevel.db.char.data.timer.lastUnpausedTime = time()
            XToLevel.db.char.data.timer.combatTime_accumulated = 0
            XToLevel.db.char.data.timer.movementTime_accumulated = 0
            XToLevel.db.char.data.timer.oocMovementTime_accumulated = 0
            XToLevel.db.char.data.timer.idleTime_accumulated = 0
            XToLevel.db.char.data.timer.lastActivity = time()
            XToLevel.db.char.data.timer.manuallyPaused = false
            XToLevel.db.char.data.timer.autoPaused = false
            XToLevel.db.char.data.timer.unknownTime_accumulated = 0
            XToLevel.db.char.data.timer.gains = {}
            if XToLevel.Player and XToLevel.Player.ResetActivityCounters then
                XToLevel.Player:ResetActivityCounters("session")
            end
            if XToLevel.Player and XToLevel.Player.ResetAutoTimerState then
                XToLevel.Player:ResetAutoTimerState()
            end
            XToLevel.db.char.data.timer.smaBuckets = {}
            XToLevel.db.char.data.timer.ema = 0
            XToLevel.db.char.data.timer.iema = 0
            XToLevel.db.char.data.timer.macdFast = 0
            XToLevel.db.char.data.timer.lastEmaUpdate = time()
			XToLevel.Average:UpdateTimer()
			XToLevel.LDB:UpdateTimer()
	    end,
	    timeout = 0,
	    whileDead = true,
	    hideOnEscape = true,
	}

    StaticPopupDialogs['XToLevelConfig_LdbReload'] = {
	    text = L["LDB Reload Dialog"],
	    button1 = L["Yes"],
	    button2 = L["No"],
	    OnAccept = function()
	        ReloadUI()
	    end,
	    timeout = 0,
	    whileDead = true,
	    hideOnEscape = true,
	}
    
    local head_frame_str = "XToLevelF";
    local A3CFG = LibStub("AceConfigDialog-3.0")
    self.frames.Information = A3CFG:AddToBlizOptions("XToLevelF", head_frame_str, nil, "Information")
    self.frames.General = A3CFG:AddToBlizOptions("XToLevelF", L["General Tab"], head_frame_str, "General")
    self.frames.Messages = A3CFG:AddToBlizOptions("XToLevelF", L["Messages Tab"], head_frame_str, "Messages")
    self.frames.Window = A3CFG:AddToBlizOptions("XToLevelF", L["Window Tab"], head_frame_str, "Window")
    self.frames.LDB = A3CFG:AddToBlizOptions("XToLevelF", L["LDB Tab"], head_frame_str, "LDB")
    self.frames.Data = A3CFG:AddToBlizOptions("XToLevelF", L["Data Tab"], head_frame_str, "Data")
    self.frames.Tooltip = A3CFG:AddToBlizOptions("XToLevelF", L["Tooltip"], head_frame_str, "Tooltip")
    self.frames.Timer = A3CFG:AddToBlizOptions("XToLevelF", L["Timer"], head_frame_str, "Timer")
    self.frames.DeathMarks = A3CFG:AddToBlizOptions("XToLevelF", L["Death Marks Tab"], head_frame_str, "DeathMarks")
    self.frames.GhostRace = A3CFG:AddToBlizOptions("XToLevelF", L["Ghost Racing"] or "Ghost Racing", head_frame_str, "GhostRace")
    self.frames.BuffReminder = A3CFG:AddToBlizOptions("XToLevelF", L["XP Buff Reminders"], head_frame_str, "BuffReminder")
end

function XToLevel.Config:Open(frameName)
    if InCombatLockdown and InCombatLockdown() then
        if UIErrorsFrame and ERR_NOT_IN_COMBAT then
            UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1.0, 0.1, 0.1, 1.0)
        end
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r " .. (ERR_NOT_IN_COMBAT or "Cannot open settings while in combat."))
        end
        return
    end

    if type(frameName) == "string" then
        frameName = frameName:lower()
        if frameName == "ldb" then frameName = "LDB"
        elseif frameName == "timer" then frameName = "Timer"
        elseif frameName == "average" or frameName == "window" then frameName = "Window"
        elseif frameName == "messages" then frameName = "Messages"
        elseif frameName == "general" then frameName = "General"
        elseif frameName == "data" then frameName = "Data"
        elseif frameName == "tooltip" then frameName = "Tooltip"
        elseif frameName == "deathmarks" or frameName == "danger" then frameName = "DeathMarks"
        elseif frameName == "ghost" or frameName == "ghostrace" then frameName = "GhostRace"
        elseif frameName == "buffreminder" or frameName == "buff" or frameName == "buffs" then frameName = "BuffReminder"
        end
    end

    local target = self.frames[frameName] or self.frames.Information
    if target then
        if Settings and Settings.OpenToCategory then
            local categoryID = target.categoryID or (target.ID) or (target.name) or target
            local ok = pcall(function() Settings.OpenToCategory(categoryID) end)
            if not ok and InterfaceOptionsFrame_OpenToCategory then
                pcall(InterfaceOptionsFrame_OpenToCategory, target)
            end
        elseif InterfaceOptionsFrame_OpenToCategory then
            pcall(InterfaceOptionsFrame_OpenToCategory, target)
        end
    end
end

XToLevel.Config.options = nil

local function BuildOptionsTable()
    local sections = {}

    
    local function buildSectionInformation()
        return {
                type = "group",
                name = L["General Tab"],
                args = {
                    addonDescription = {
                        order = 0,
                        type = "description",
                        name = L["MainDescription"],
                    },
                    infoHeader = {
                        order = 1,
                        type = "header",
                        name = L["AddOn Information"],
                    },
                    infoVersion = {
                        order = 2,
                        type = "description",
                        name = "|cFFFFAA00" .. L["Version"] .. "|r |cFF00FF00" .. tostring(XToLevel.version or (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName or "XToLevelF", "Version")) or (GetAddOnMetadata and GetAddOnMetadata(addonName or "XToLevelF", "Version")) or "Unknown") .. "|r",
                    },
                    infoAuthor = {
                        order = 3,
                        type = "description",
                        name = "|cFFFFAA00" .. L["Author"] .. "|r |cFFE07B02" .. "Creis based on Atli Þór (R4d1o4ct1v3_) work",
                    },
                    infoEmail = {
                        order = 4,
                        type = "description",
                        name = "|cFFFFAA00" .. L["Email"] .. "|r |cFFFFFFFF" .. "-",
                    },
                    infoWebsite = {
                        order = 5,
                        type = "description",
                        name = "|cFFFFAA00" .. L["Website"] .. "|r |cFF5555FF" .. "curseforge.com/wow/addons/xtolevel-forever",
                    },
                    infoCategory = {
                        order = 6,
                        type = "description",
                        name = "|cFFFFAA00" .. L["Category"] .. "|r |cFFFFFFFF" .. L["Info Category Value"],
                    },
                    infoLicense = {
                        order = 7,
                        type = "description",
                        name = "|cFFFFAA00" .. L["License"] .. "|r |cFFFFFFFF" .. L["Info License Value"],
                    },
                }
        }
    end

    sections.Information = buildSectionInformation()

    
    local function buildSectionGeneral()
        return {
                type = "group",
                name = L["General Tab"],
                args = {
                    localeHeader = {
                        order = 0,
                        type = "header",
                        name = L["Locale Header"],
                    },
                    localeSelect = {
                        order = 1,
                        type = "select",
                        name = L["Locale Select"],
                        desc = L["Locale Select Description"],
                        style = "dropdown",
                        values = XToLevelF.DISPLAY_LOCALES,
                        get = "GetLocale",
                        set = "SetLocale",
                    },
                    debugHeader = {
                        order = 2,
                        type = "header",
                        name = L["Misc Header"],
                    },
                    debugEnabled = {
                        order = 3,
                        type = "toggle",
                        name = L["Show Debug Info"],
                        desc = L["Debug Info Description"],
                        get = function(info) return XToLevel.db.profile.general.showDebug end,
                        set = function(info, value)
                            XToLevel.db.profile.general.showDebug = value
                            
                            
                            if XToLevel.SyncDebugProbes then XToLevel:SyncDebugProbes() end
                        end,
                    },
                    perfHeader = {
                        order = 4,
                        type = "header",
                        name = L["Performance Header"],
                    },
                    lowFootprint = {
                        order = 5,
                        type = "toggle",
                        width = "full",
                        name = L["Low Footprint Mode"],
                        desc = L["Low Footprint Mode Description"],
                        get = function(info) return XToLevel.db.profile.general.lowFootprint end,
                        set = function(info, value)
                            XToLevel.db.profile.general.lowFootprint = value
                            
                            if XToLevel.UpdateScheduler then XToLevel:UpdateScheduler() end
                        end,
                    },
                    onboardingHint = {
                        order = 6,
                        type = "toggle",
                        width = "full",
                        name = L["Show Onboarding Hint"],
                        desc = L["Show Onboarding Hint Description"],
                        get = function(info) return XToLevel.db.profile.general.showOnboardingHint ~= false end,
                        set = function(info, value)
                            XToLevel.db.profile.general.showOnboardingHint = value
                            
                            if value then XToLevel.db.profile.general.onboardingShown = nil end
                        end,
                    },
                    xpRateModifier = {
                        order = 7,
                        type = "range",
                        name = L["XP Rate Modifier"] or "XP Rate Modifier",
                        desc = L["XP Rate Modifier Description"] or "Adjust the XP calculation ratio multiplier (Default: 1.0). Useful for custom realms, server XP events, or specific XP buffs.",
                        min = 0.1,
                        max = 10,
                        step = 0.1,
                        bigStep = 0.5,
                        get = function(info) return XToLevel.db.profile.general.xpRateModifier or 1.0 end,
                        set = function(info, value) 
                            XToLevel.db.profile.general.xpRateModifier = tonumber(value) or 1.0 
                            XToLevel.Player.killAverage = nil
                            XToLevel.Player.questAverage = nil
                            XToLevel.Average:Update()
                            XToLevel.LDB:Update()
                        end,
                    },
                    visualizerHeader = {
                        order = 8,
                        type = "header",
                        name = L["Dashboard Title"],
                    },
                    fontSizeSelect = {
                        order = 9,
                        type = "select",
                        name = L["Dashboard Font Size Label"],
                        desc = L["Dashboard Font Size Description"],
                        style = "dropdown",
                        values = {
                            [1] = L["Dashboard Font Size Small"],
                            [2] = L["Dashboard Font Size Normal"],
                            [3] = L["Dashboard Font Size Large"],
                        },
                        get = function(info)
                            return (XToLevel.db.profile.visualizer and XToLevel.db.profile.visualizer.fontSize) or 2
                        end,
                        set = function(info, value)
                            if XToLevel.Visualizer and XToLevel.Visualizer.SetFontSizePreset then
                                XToLevel.Visualizer:SetFontSizePreset(value)
                            else
                                if not XToLevel.db.profile.visualizer then XToLevel.db.profile.visualizer = {} end
                                XToLevel.db.profile.visualizer.fontSize = value
                            end
                        end,
                    },
                    hideEmptyCharacters = {
                        order = 10,
                        type = "toggle",
                        width = "full",
                        name = L["Dashboard Hide Empty Characters"],
                        desc = L["Dashboard Hide Empty Characters Description"],
                        get = function(info)
                            local vz = XToLevel.db.profile.visualizer
                            return not vz or (vz.hideEmptyCharacters ~= false)
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.visualizer then XToLevel.db.profile.visualizer = {} end
                            XToLevel.db.profile.visualizer.hideEmptyCharacters = value
                            if XToLevel.Visualizer and XToLevel.Visualizer.RefreshCharDropdown then
                                XToLevel.Visualizer:RefreshCharDropdown()
                            end
                        end,
                    },
                    donorHeader = {
                        order = 11,
                        type = "header",
                        name = L["Third-Party Addons Connections"] or "Third-Party Addons Connections",
                    },
                    donorAutoBiographer = {
                        order = 12,
                        type = "toggle",
                        width = "full",
                        name = "AutoBiographer |cFFFF3333[" .. (L["Beta Feature"] or "Beta Feature") .. "]|r",
                        desc = L["Donor AutoBiographer Desc"] or "Enable integration with AutoBiographer to detect and import leveling history.",
                        get = function(info)
                            local gen = XToLevel.db.profile.general
                            return gen and gen.donorIntegrations and gen.donorIntegrations.AutoBiographer == true
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.general.donorIntegrations then
                                XToLevel.db.profile.general.donorIntegrations = {}
                            end
                            XToLevel.db.profile.general.donorIntegrations.AutoBiographer = value
                        end,
                    },
                    donorJourneyTracker = {
                        order = 13,
                        type = "toggle",
                        width = "full",
                        name = "JourneyTracker |cFFFF3333[" .. (L["Beta Feature"] or "Beta Feature") .. "]|r",
                        desc = L["Donor JourneyTracker Desc"] or "Enable integration with JourneyTracker to detect and import leveling history.",
                        get = function(info)
                            local gen = XToLevel.db.profile.general
                            return gen and gen.donorIntegrations and gen.donorIntegrations.JourneyTracker == true
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.general.donorIntegrations then
                                XToLevel.db.profile.general.donorIntegrations = {}
                            end
                            XToLevel.db.profile.general.donorIntegrations.JourneyTracker = value
                        end,
                    },
                    donorRoadToSixty = {
                        order = 14,
                        type = "toggle",
                        width = "full",
                        name = "RoadToSixty |cFFFF3333[" .. (L["Beta Feature"] or "Beta Feature") .. "]|r",
                        desc = L["Donor RoadToSixty Desc"] or "Enable integration with RoadToSixty to detect and import leveling history.",
                        get = function(info)
                            local gen = XToLevel.db.profile.general
                            return gen and gen.donorIntegrations and gen.donorIntegrations.RoadToSixty == true
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.general.donorIntegrations then
                                XToLevel.db.profile.general.donorIntegrations = {}
                            end
                            XToLevel.db.profile.general.donorIntegrations.RoadToSixty = value
                        end,
                    },
                }
        }
    end

    sections.General = buildSectionGeneral()

    
    local function buildSectionMessages()
        return {
                type = "group",
                name = L["Messages Tab"],
                args = {
                    playerHeader = {
                        order = 0,
                        type = "header",
                        name = L["Player Messages"],
                    },
                    playerFloating = {
                        order = 1,
                        type = "toggle",
                        name = L["Show Floating"],
                        get = function(info) return XToLevel.db.profile.messages.playerFloating end,
                        set = function(info, value) XToLevel.db.profile.messages.playerFloating = value end,
                    },
                    playerChat = {
                        order = 2,
                        type = "toggle",
                        name = L["Show In Chat"],
                        get = function(info) return XToLevel.db.profile.messages.playerChat end,
                        set = function(info, value) XToLevel.db.profile.messages.playerChat = value end,
                    },
                    playerBG = {
                        order = 3,
                        type = "toggle",
                        name =L["Show BG Objectives"],
                        get = function(info) return XToLevel.db.profile.messages.bgObjectives end,
                        set = function(info, value) XToLevel.db.profile.messages.bgObjectives = value end,
                    },
                    petHeader = {
                        order = 3.1,
                        type = "header",
                        name = L["Pet Messages"],
                    },
                    petFloating = {
                        order = 3.2,
                        type = "toggle",
                        name = L["Show Floating"],
                        get = function(info) return XToLevel.db.profile.messages.petFloating end,
                        set = function(info, value) XToLevel.db.profile.messages.petFloating = value end,
                    },
                    petChat = {
                        order = 3.3,
                        type = "toggle",
                        name = L["Show In Chat"],
                        get = function(info) return XToLevel.db.profile.messages.petChat end,
                        set = function(info, value) XToLevel.db.profile.messages.petChat = value end,
                    },
                    readyToDingHeader = {
                        order = 3.4,
                        type = "header",
                        name = L["'Ready to Ding' Alerts"],
                    },
                    readyToDingPulse = {
                        order = 3.5,
                        type = "toggle",
                        name = L["Pulse Frame on Ready to Ding"],
                        desc = L["Pulse Frame on Ready to Ding Description"],
                        get = function(info) return XToLevel.db.profile.messages.readyToDingPulse ~= false end,
                        set = function(info, value) XToLevel.db.profile.messages.readyToDingPulse = value end,
                    },
                    readyToDingFloating = {
                        order = 3.6,
                        type = "toggle",
                        name = L["Show Floating"],
                        desc = L["Show Floating Alert Description"],
                        get = function(info) return XToLevel.db.profile.messages.readyToDingFloating == true end,
                        set = function(info, value) XToLevel.db.profile.messages.readyToDingFloating = value end,
                    },
                    readyToDingChat = {
                        order = 3.7,
                        type = "toggle",
                        name = L["Show In Chat"],
                        desc = L["Show In Chat Description"],
                        get = function(info) return XToLevel.db.profile.messages.readyToDingChat == true end,
                        set = function(info, value) XToLevel.db.profile.messages.readyToDingChat = value end,
                    },
                    readyToDingSound = {
                        order = 3.8,
                        type = "toggle",
                        name = L["Play Sound Alert"],
                        desc = L["Play Sound Alert Description"],
                        get = function(info) return XToLevel.db.profile.messages.readyToDingSound == true end,
                        set = function(info, value) XToLevel.db.profile.messages.readyToDingSound = value end,
                    },
                    colorsHeader = {
                        order = 4,
                        type = "header",
                        name = L["Message Colors"],
                    },
                    colorKills = {
                        order = 5,
                        type = "color",
                        name = L["Player Kills"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.playerKill) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.playerKill = {r, g, b, a} end,
                    },
                    colorPetKills = {
                        order = 5.5,
                        type = "color",
                        name = L["Pet Kills"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.petKill or {0.72, 1, 0.71, 1}) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.petKill = {r, g, b, a} end,
                    },
                    colorQuests = {
                        order = 6,
                        type = "color",
                        name = L["Player Quests"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.playerQuest) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.playerQuest = {r, g, b, a} end,
                    },
                    colorDungeons = {
                        order = 7,
                        type = "color",
                        name = L["Player Dungeons"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.playerDungeon) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.playerDungeon = {r, g, b, a} end,
                    },
                    colorBattles = {
                        order = 8,
                        type = "color",
                        name = L["Player Battles"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.playerBattleground) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.playerBattleground = {r, g, b, a} end,
                    },
                    colorLevelup = {
                        order = 9,
                        type = "color",
                        name = L["Player Levelup"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.playerLevel) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.playerLevel = {r, g, b, a} end,
                    },
                    colorReadyToDing = {
                        order = 9.5,
                        type = "color",
                        name = L["Ready to Ding"],
                        hasAlpha = true,
                        get = function(info) return unpack(XToLevel.db.profile.messages.colors.readyToDing or {1.0, 0.82, 0.0, 1.0}) end,
                        set = function(info, r, g, b, a) XToLevel.db.profile.messages.colors.readyToDing = {r, g, b, a} end,
                    },
                    colorResetHeader = {
                        order = 11,
                        type = "header",
                        name = "",
                    },
                    colorResetBtn = {
                        order = 12,
                        type = "execute",
                        name = L["Color Reset"],
                        func = function() StaticPopup_Show("XToLevelConfig_MessageColorsReset") end,
                    },
                    
                    
                    systemHeader = {
                        order = 13,
                        type = "header",
                        name = L["System Messages"],
                    },
                    systemChat = {
                        order = 14,
                        type = "toggle",
                        width = "full",
                        name = L["Show System Messages"],
                        desc = L["Show System Messages Description"],
                        get = function(info) return XToLevel.db.profile.messages.systemChat ~= false end,
                        set = function(info, value) XToLevel.db.profile.messages.systemChat = value end,
                    },
                    restedExhausted = {
                        type = 'group',
                        name = L["Rested Exhaustion Notice"],
                        inline = true,
                        order = 35,
                        args = {
                            desc = {
                                type = 'description',
                                name = L["Notifies you when your rested XP bonus is fully depleted."],
                                order = 1,
                            },
                            chat = {
                                type = 'toggle',
                                name = L["Show In Chat"],
                                desc = L["Displays a message in your chat window when rested XP is exhausted."],
                                order = 2,
                                get = function(info) return XToLevel.db.profile.messages.restedExhaustedChat end,
                                set = function(info, val) XToLevel.db.profile.messages.restedExhaustedChat = val end,
                            },
                            floating = {
                                type = 'toggle',
                                name = L["Show Floating"],
                                desc = L["Displays a floating notification on your screen when rested XP is exhausted."],
                                order = 3,
                                get = function(info) return XToLevel.db.profile.messages.restedExhaustedFloating end,
                                set = function(info, val) XToLevel.db.profile.messages.restedExhaustedFloating = val end,
                            },
                            sound = {
                                type = 'toggle',
                                name = L["Play Sound Alert"],
                                desc = L["Plays an audio chime when rested XP is exhausted."],
                                order = 4,
                                get = function(info) return XToLevel.db.profile.messages.restedExhaustedSound end,
                                set = function(info, val) XToLevel.db.profile.messages.restedExhaustedSound = val end,
                            },
                            color = {
                                type = 'color',
                                name = L["Notice Color"],
                                desc = L["Sets the color for rested exhaustion notifications."],
                                hasAlpha = false,
                                order = 5,
                                get = function(info)
                                    local c = XToLevel.db.profile.messages.colors.restedExhausted or {0.5, 0.75, 1.0, 1.0}
                                    return c[1], c[2], c[3], c[4] or 1.0
                                end,
                                set = function(info, r, g, b, a)
                                    if not XToLevel.db.profile.messages.colors then
                                        XToLevel.db.profile.messages.colors = {}
                                    end
                                    XToLevel.db.profile.messages.colors.restedExhausted = {r, g, b, a or 1.0}
                                end,
                            },
                        },
                    },
                },
        }
    end

    sections.Messages = buildSectionMessages()

    
    local function buildSectionWindow()
        return {
                type = "group",
                name = L["Window Tab"],
                args = {
                    windowSelect = {
                        order = 0,
                        type = "select",
                        style = "dropdown",
                        name = L["Active Window Header"],
                        desc = L["Active Window Description"],
                        values = XToLevelF.AVERAGE_WINDOWS,
                        get = "GetActiveWindow",
                        set = "SetActiveWindow",
                    },
                    windowScale = {
                        order = 1,
                        type = "range",
                        name = L["UI Size"] .. " (%)",
                        min = 0.5,
                        max = 2.0,
                        step = 0.05,
                        isPercent = true,
                        width = "full",
                        get = function(info) return XToLevel.db.profile.averageDisplay.scale end,
                        set = function(info, value)
                            if XToLevel.Average and XToLevel.Average.SetScale then
                                XToLevel.Average:SetScale(value)
                            else
                                XToLevel.db.profile.averageDisplay.scale = value
                            end
                            if XToLevel.Average and XToLevel.Average.Update then
                                XToLevel.Average:Update()
                            end
                        end,
                    },
                    classicHeader = {
                        order = 2,
                        type = "header",
                        name = L["Classic Specific Options"],
                    },
                    classicShowBackdrop = {
                        order = 3,
                        type = "toggle",
                        name = L["Show Window Frame"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.backdrop end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.backdrop = value 
                            XToLevel.Average:Update()
                        end,
                    },
                    classicShowHeader = {
                        order = 4,
                        type = "toggle",
                        name = L["Show XToLevel Header"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.header end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.header = value 
                            XToLevel.Average:Update()
                        end,
                    },
                    classicShowVerbose = {
                        order = 5,
                        type = "toggle",
                        name = L["Show Verbose Text"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.verbose end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.verbose = value 
                            XToLevel.Average:Update()
                        end,
                    },
                    classicShowColored = {
                        order = 6,
                        type = "toggle",
                        name = L["Show Colored Text"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.colorText end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.colorText = value 
                            XToLevel.Average:Update()
                        end,
                    },
                    blockyHeader = {
                        order = 7,
                        type = "header",
                        name = L["Blocky Specific Options"],
                    },
                    blockyVerticalAlign = {
                        order = 8,
                        type = "toggle",
                        name = L["Vertical Align"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.orientation == "v" end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.orientation = value and "v" or "h"
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarHeader = {
                        order = 8.1,
                        type = "header",
                        name = L["XP Tracking Bar Header"],
                    },
                    xpBarEnabled = {
                        order = 8.2,
                        type = "toggle",
                        name = L["Enable XP Bar"],
                        width = "full",
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.enabled ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.enabled = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarPosH = {
                        order = 8.3,
                        type = "select",
                        name = L["Horizontal Bar Position"],
                        desc = L["Horizontal Bar Position Description"],
                        values = {
                            ["above"] = L["Above"],
                            ["below"] = L["Below"],
                        },
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return (cfg and cfg.positionH) or "above"
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.positionH = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarPosV = {
                        order = 8.4,
                        type = "select",
                        name = L["Vertical Bar Position"],
                        desc = L["Vertical Bar Position Description"],
                        values = {
                            ["left"] = L["Left"],
                            ["right"] = L["Right"],
                        },
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return (cfg and cfg.positionV) or "left"
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.positionV = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarThickness = {
                        order = 8.5,
                        type = "range",
                        name = L["Bar Thickness"],
                        min = 6,
                        max = 24,
                        step = 1,
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return (cfg and cfg.thickness) or 8
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.thickness = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowEmpty = {
                        order = 8.6,
                        type = "toggle",
                        name = L["Show Empty Bar Track"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showEmpty ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showEmpty = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowRegular = {
                        order = 8.7,
                        type = "toggle",
                        name = L["Show Regular XP"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showRegularXP ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showRegularXP = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowRested = {
                        order = 8.8,
                        type = "toggle",
                        name = L["Show Rested XP"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showRested ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showRested = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowQuest = {
                        order = 8.9,
                        type = "toggle",
                        name = L["Show Completed Quest XP"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showQuest ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showQuest = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowPB = {
                        order = 8.91,
                        type = "toggle",
                        name = L["Show PB Progress Line"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showPB ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showPB = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowPBc = {
                        order = 8.92,
                        type = "toggle",
                        name = L["Show PBc Progress Line"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and cfg.enabled == false
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showPBc ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showPBc = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowPBSolo = {
                        order = 8.93,
                        type = "toggle",
                        name = L["Personal Best Solo/Party Bar"],
                        desc = L["Personal Best Solo/Party Bar Desc"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and (cfg.enabled == false or cfg.showPB == false)
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showPBSoloParty ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showPBSoloParty = value
                            XToLevel.Average:Update()
                        end,
                    },
                    xpBarShowPBcSolo = {
                        order = 8.94,
                        type = "toggle",
                        name = L["Class Best Solo/Party Bar"],
                        desc = L["Class Best Solo/Party Bar Desc"],
                        width = 1.45,
                        disabled = function()
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg ~= nil and (cfg.enabled == false or cfg.showPBc == false)
                        end,
                        get = function(info)
                            local cfg = XToLevel.db.profile.averageDisplay.xpBar
                            return cfg == nil or cfg.showPBcSoloParty ~= false
                        end,
                        set = function(info, value)
                            if not XToLevel.db.profile.averageDisplay.xpBar then XToLevel.db.profile.averageDisplay.xpBar = {} end
                            XToLevel.db.profile.averageDisplay.xpBar.showPBcSoloParty = value
                            XToLevel.Average:Update()
                        end,
                    },
                    behaviorHeader = {
                        order = 9,
                        type = "header",
                        name = L["Window Behavior Header"],
                    },
                    behaviorLocked = {
                        order = 10,
                        type = "toggle",
                        name = L["Lock Avarage Display"],
                        get = function(info) return not XToLevel.db.profile.general.allowDrag end,
                        set = function(info, value) 
                            XToLevel.db.profile.general.allowDrag = not value 
                        end,
                    },
                    behaviorAllowClick = {
                        order = 11,
                        type = "toggle",
                        name = L["Allow Average Click"],
                        get = function(info) return XToLevel.db.profile.general.allowSettingsClick end,
                        set = function(info, value) 
                            XToLevel.db.profile.general.allowSettingsClick = value 
                        end,
                    },
                    behaviorShowTooltip = {
                        order = 12,
                        type = "toggle",
                        name = L["Show Tooltip"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.tooltip end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.tooltip = value 
                        end,
                    },
                    behaviorCombineTooltip = {
                        order = 13,
                        type = "toggle",
                        name = L["Combine Tooltip Data"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.combineTooltip end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.combineTooltip = value 
                        end,
                    },
                    behaviorProgressAsBars = {
                        order = 14,
                        type = "toggle",
                        name = L["Progress As Bars"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.progressAsBars end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.progressAsBars = value 
                            XToLevel.Average:Update()
                        end,
                    },
                    behaviorShowPetFrame = {
                        order = 15,
                        type = "toggle",
                        name = L["Show Pet Frame"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.showPetFrame end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.showPetFrame = value 
                            XToLevel.Average:Update()
                        end,
                    },
                    dataHeader = {
                        order = 16,
                        type = "header",
                        name = L["LDB Player Data Header"],
                    },
                    dataKills = {
                        order = 17,
                        type = "toggle",
                        name = L["Kills"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerKills end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerKills = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataQuests = {
                        order = 18,
                        type = "toggle",
                        name = L["Player Quests"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerQuests end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerQuests = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataDungeons = {
                        order = 19,
                        type = "toggle",
                        name = L["Player Dungeons"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerDungeons end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerDungeons = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataBattles = {
                        order = 20,
                        type = "toggle",
                        name = L["Player Battles"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerBGs end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerBGs = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataBattleObjectives = {
                        order = 21,
                        type = "toggle",
                        name = L["Player Objectives"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerBGOs end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerBGOs = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataProgress = {
                        order = 22,
                        type = "toggle",
                        name = L["Player Progress"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerProgress end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerProgress = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataTimer = {
                        order = 23,
                        type = "toggle",
                        name = L["Player Timer"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.playerTimer end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.playerTimer = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataPetHeader = {
                        order = 24,
                        type = "header",
                        name = L["LDB Pet Data Header"],
                    },
                    dataPetKills = {
                        order = 25,
                        type = "toggle",
                        name = L["Pet Kills"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.petKills end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.petKills = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                    dataPetProgress = {
                        order = 26,
                        type = "toggle",
                        name = L["Pet Progress"],
                        get = function(info) return XToLevel.db.profile.averageDisplay.petProgress end,
                        set = function(info, value) 
                            XToLevel.db.profile.averageDisplay.petProgress = value 
                            XToLevel.Average:Update()   
                        end,
                    },
                }
        }
    end

    sections.Window = buildSectionWindow()

    
    local function buildSectionLDB()
        return {
                type = "group",
                name = L["LDB Tab"],
                args = {
                    ldbEnabled = {
                        order = 0,
                        type = "toggle",
                        name = L["LDB Enabled"],
                        desc = L["LDB Enabled Description"],
                        get = function(i) return XToLevel.db.profile.ldb.enabled end,
                        set = function(i, v) 
                            XToLevel.db.profile.ldb.enabled = v
                            StaticPopup_Show("XToLevelConfig_LdbReload")
                        end
                    },
    
                    ldbPresetHeader = {
                        order = 1,
                        type = "header",
                        name = L["LDB Patterns Header"],
                    },
                    ldbPatternSelect = {
                        order = 2,
                        type = "select",
                        style = "dropdown",
                        name = L["LDB Pattern Select"],
                        values = XToLevel.LDB_PATTERNS,
                        get = "GetLdbPattern",
                        set = "SetLdbPattern",
                    },
                    ldbPatternInput = {
                        order = 3,
                        type = "input",
                        name = L["Custom Pattern Label"],
                        desc = L["Custom Pattern Description"],
                        width = "full",
                        multiline = true,
                        get = function(i) return XToLevel.db.char.customPattern end,
                        set = function(i,v) 
                            XToLevel.db.char.customPattern = v 
                            XToLevel.LDB:BuildAndCachePattern()
                            XToLevel.LDB:Update()
                        end,
                    },
    
                    ldbAppearenceHeader = {
                        order = 4,
                        type = "header",
                        name = L["LDB Appearence Header"],
                    },
                    ldbShowText = {
                        order = 5,
                        type = "toggle",
                        name = L["Show Text"],
                        get = function(i) return XToLevel.db.profile.ldb.showText end,
                        set = function(i,v) 
                            XToLevel.db.profile.ldb.showText = v
                            XToLevel.LDB:BuildAndCachePattern()
                            XToLevel.LDB:Update()
                        end,
                    },
                    ldbShowLabel = {
                        order = 6,
                        type = "toggle",
                        name = L["Show Label"],
                        get = function(i) return XToLevel.db.profile.ldb.showLabel end,
                        set = function(i,v) 
                            XToLevel.db.profile.ldb.showLabel = v
                            XToLevel.LDB:BuildAndCachePattern()
                            XToLevel.LDB:Update()
                        end,
                    },
                    ldbShowIcon = {
                        order = 7,
                        type = "toggle",
                        name = L["Show Icon"],
                        get = function(i) return XToLevel.db.profile.ldb.showIcon end,
                        set = function(i,v) 
                            XToLevel.db.profile.ldb.showIcon = v
                            XToLevel.LDB:BuildAndCachePattern()
                            XToLevel.LDB:Update()
                        end,
                    },
                    ldbColoredText = {
                        order = 8,
                        type = "toggle",
                        name = L["Allow Colored Text"],
                        get = function(i) return XToLevel.db.profile.ldb.allowTextColor end,
                        set = function(i,v) 
                    		XToLevel.db.profile.ldb.allowTextColor = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbColorByXp = {
                		order = 9,
                		type = "toggle",
                		name = L["Color By XP"],
                		get = function(i) return XToLevel.db.profile.ldb.text.colorValues end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.colorValues = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbProgressAsBars = {
                		order = 10,
                		type = "toggle",
                		name = L["Show Progress As Bars"],
                		get = function(i) return XToLevel.db.profile.ldb.text.xpAsBars end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.xpAsBars = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbShowVerbose = {
                		order = 11,
                		type = "toggle",
                		name = L["Show Verbose"],
                		get = function(i) return XToLevel.db.profile.ldb.text.verbose end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.verbose = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbShowXpRemaining = {
                		order = 12,
                		type = "toggle",
                		name = L["Show XP remaining"],
                		get = function(i) return XToLevel.db.profile.ldb.text.xpCountdown end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.xpCountdown = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbShortenXP = {
                		order = 13,
                		type = "toggle",
                		name = L["Show XP values"],
                		get = function(i) return XToLevel.db.profile.ldb.text.xpnumFormat end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.xpnumFormat = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
    
            		ldbDataHeader = {
                		order = 14,
                		type = "header",
                		name = L["LDB Player Data Header"],
            		},
            		ldbDataKills = {
                		order = 16,
                		type = "toggle",
                		name = L["Player Kills"],
                		get = function(i) return XToLevel.db.profile.ldb.text.kills end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.kills = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbDataQuests = {
                		order = 17,
                		type = "toggle",
                		name = L["Player Quests"],
                		get = function(i) return XToLevel.db.profile.ldb.text.quests end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.quests = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbDataDungeons = {
                		order = 18,
                		type = "toggle",
                		name = L["Player Dungeons"],
                		get = function(i) return XToLevel.db.profile.ldb.text.dungeons end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.dungeons = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbDataBattles = {
                		order = 19,
                		type = "toggle",
                		name = L["Player Battles"],
                		get = function(i) return XToLevel.db.profile.ldb.text.bgs end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.bgs = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbDataObjectives = {
                		order = 20,
                		type = "toggle",
                		name = L["Player Objectives"],
                		get = function(i) return XToLevel.db.profile.ldb.text.bgo end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.bgo = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbDataProgress = {
                		order = 21,
                		type = "toggle",
                		name = L["Player Progress"],
                		get = function(i) return XToLevel.db.profile.ldb.text.xp end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.xp = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
            		ldbDataExperience = {
                		order = 22,
                		type = "toggle",
                		name = L["Player Experience"],
                		get = function(i) return XToLevel.db.profile.ldb.text.xpnum end,
                		set = function(i,v) 
                    		XToLevel.db.profile.ldb.text.xpnum = v
                    		XToLevel.LDB:BuildAndCachePattern()
                    		XToLevel.LDB:Update()
                		end,
            		},
        		}
        }
    end

    sections.LDB = buildSectionLDB()

    
    local function buildSectionCustomPattern()
        return {
        		type = "group",
        		name = L["Custom Pattern Section"],
        		args = {
            		intro = {
                		order = 1,
                		type = "description",
                		name = L["Custom Pattern Intro"],
            		},
            		basicTags = {
                		order = 2,
                		type = "description",
                		name = L["Custom Pattern Tags"],
            		},
            		advanced = {
                		order = 3,
                		type = "description",
                		name = L["Custom Pattern Advanced"],
            		}
        		}
        }
    end

    sections.CustomPattern = buildSectionCustomPattern()

    
    local function buildSectionData()
        return {
        		type = "group",
        		name = L["Data Tab"],
        		args = {
            		dataRangeHeader = {
                		order = 0,
                		type = "header",
                		name = L["Data Range Header"],
            		},
            		dataRangeDescription = {
                		order = 1,
                		type = "description",
                		name = L["Data Range Subheader"],
            		},
            		dataRangeKills = {
                		order = 2,
                		type = "range",
                		name = L["Player Kills"],
                		min = 1,
                		max = 100,
                		step = 1,
                		get = function() return XToLevel.db.profile.averageDisplay.playerKillListLength end,
                		set = function(i,v) XToLevel.Player:SetKillAverageLength(v) end,
            		},
            		dataRangePetKills = {
                		order = 2.5,
                		type = "range",
                		name = L["Pet Kills"],
                		min = 1,
                		max = 100,
                		step = 1,
                		get = function() return XToLevel.db.profile.averageDisplay.petKillListLength end,
                		set = function(i,v) XToLevel.Pet:SetKillAverageLength(v) end,
            		},
            		dataRangeQuests = {
                		order = 3,
                		type = "range",
                		name = L["Player Quests"],
                		min = 1,
                		max = 100,
                		step = 1,
                		get = function() return XToLevel.db.profile.averageDisplay.playerQuestListLength end,
                		set = function(i,v) XToLevel.Player:SetQuestAverageLength(v) end,
            		},
            		dataRangeBattles = {
                		order = 5,
                		type = "range",
                		name = L["Player Battles"],
                		min = 1,
                		max = 100,
                		step = 1,
                		get = function() return XToLevel.db.profile.averageDisplay.playerBGListLength end,
                		set = function(i,v) XToLevel.Player:SetBattleAverageLength(v) end,
            		},
            		dataRangeObjectives = {
                		order = 6,
                		type = "range",
                		name = L["Player Objectives"],
                		min = 1,
                		max = 100,
                		step = 1,
                		get = function() return XToLevel.db.profile.averageDisplay.playerBGOListLength end,
                		set = function(i,v) XToLevel.Player:SetObjectiveAverageLength(v) end,
            		},
            		dataRangeDungeons = {
                		order = 7,
                		type = "range",
                		name = L["Player Dungeons"],
                		min = 1,
                		max = 100,
                		step = 1,
                		get = function() return XToLevel.db.profile.averageDisplay.playerDungeonListLength end,
                		set = function(i,v) XToLevel.Player:SetDungeonAverageLength(v) end,
            		},
            		dataClearHeader = {
                		order = 8,
                		type = "header",
                		name = L["Clear Data Header"],
            		},
            		dataClearDescription = {
                		order = 9,
                		type = "description",
                		name = L["Clear Data Subheader"],
            		},
            		dataClearKills = {
                		order = 10,
                		type = "execute",
                		name = L["Reset Player Kills"],
                		func = function() StaticPopup_Show("XToLevelConfig_ResetPlayerKills")  end,
            		},
            		dataClearPetKills = {
                		order = 10.5,
                		type = "execute",
                		name = L["Reset Pet Kills"],
                		func = function() StaticPopup_Show("XToLevelConfig_ResetPetKills")  end,
            		},
            		dataClearQuests = {
                		order = 11,
                		type = "execute",
                		name = L["Reset Player Quests"],
                		func = function() StaticPopup_Show("XToLevelConfig_ResetPlayerQuests")  end,
            		},
            		dataClearDungeons = {
                		order = 12,
                		type = "execute",
                		name = L["Reset Dungeons"],
                		func = function() StaticPopup_Show("XToLevelConfig_ResetDungeons")  end,
            		},
            		dataClearBattles = {
                		order = 13,
                		type = "execute",
                		name = L["Reset Battlegrounds"],
                		func = function() StaticPopup_Show("XToLevelConfig_ResetBattles")  end,
            		},
        		}
        }
    end

    sections.Data = buildSectionData()

    
    local function buildSectionTooltip()
        return {
        		type = "group",
        		name = L["Tooltip"],
        		args = {
            		sectionsHeader = {
                		order = 1,
                		type = "header",
                		name = L["Tooltip Sections Header"],
            		},
            		playerDetails = {
                		order = 2,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Player Details"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showDetails end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showDetails = v end,
            		},
            		playerExperience = {
                		order = 3,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Player Experience"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showExperience end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showExperience = v end,
            		},
            		petDetails = {
                		order = 4,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Pet Details"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showPetInfo end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showPetInfo = v end,
            		},
            		battleInfo = {
                		order = 5,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Battleground Info"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showBGInfo end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showBGInfo = v end,
            		},
            		dungeonInfo = {
                		order = 6,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Dungeon Info"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showDungeonInfo end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showDungeonInfo = v end,
            		},
            		timerDetails = {
                		order = 7,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Timer Details"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showTimerInfo end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showTimerInfo = v end,
            		},
            		totalTimePlayed = {
                		order = 8,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Total Time Played"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showTotalTimePlayed end,
                		set = function(i,v)
							XToLevel.db.profile.ldb.tooltip.showTotalTimePlayed = v
							if v and XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
								XToLevel:RequestTimePlayed(false)
							end
						end,
            		},
            		combatTime = {
                		order = 9,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Combat Time"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showCombatTime end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showCombatTime = v end,
            		},
            		oocMovementTime = {
                		order = 10,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show OOC Movement Time"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showOocMovementTime end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showOocMovementTime = v end,
            		},
            		idleTime = {
                		order = 11,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Idle Time"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showIdleTime end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showIdleTime = v end,
            		},
            		movementTime = {
                		order = 12,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Movement Time"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showMovementTime end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showMovementTime = v end,
            		},
            		unknownTime = {
                		order = 13,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Unknown Activity Time"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showUnknownTime end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showUnknownTime = v end,
            		},
            		activityEfficiency = {
                		order = 14,
                		type = "toggle",
                		width = 1.45,
                		name = L["Show Activity Efficiency"],
                		get = function(i) return XToLevel.db.profile.ldb.tooltip.showActivityEfficiency end,
                		set = function(i,v) XToLevel.db.profile.ldb.tooltip.showActivityEfficiency = v end,
            		},
            		showRestedExhaustion = {
                		type = 'toggle',
                		name = L["Show Rested Exhaustion"],
                		desc = L["Displays kills and estimated time until rested XP is depleted in tooltips."],
                		width = 1.45,
                		order = 15,
                		get = function(info) return XToLevel.db.profile.tooltip and XToLevel.db.profile.tooltip.showRestedExhaustion end,
                		set = function(info, val)
                            if not XToLevel.db.profile.tooltip then
                                XToLevel.db.profile.tooltip = {}
                            end
                            XToLevel.db.profile.tooltip.showRestedExhaustion = val
                        end,
            		},
            		miscHeader = {
                		order = 20,
                		type = "header",
                		name = L["Misc Header"],
            		},
            		npcTooltipData = {
                		order = 21,
                		type = "toggle",
                		name = L["Show kills needed in NPC tooltips"],
                		width = "full",
                		get = function(i) return XToLevel.db.profile.general.showNpcTooltipData end,
                		set = function(i,v) XToLevel.db.profile.general.showNpcTooltipData = v end,
            		},
            		npcEfficiency = {
                		order = 22,
                		type = "toggle",
                		name = L["Show effective XP/hr and spot efficiency"],
                		desc = L["Display effective mob XP/hr and percentage comparison vs current session pace in NPC tooltips."],
                		width = "full",
                		disabled = function() return not XToLevel.db.profile.general.showNpcTooltipData end,
                		get = function(i) return XToLevel.db.profile.general.showNpcEfficiency end,
                		set = function(i,v) XToLevel.db.profile.general.showNpcEfficiency = v end,
            		},
            		colorProfilesHeader = {
                		order = 30,
                		type = "header",
                		name = L["Color Profile"],
            		},
            		colorProfileSelect = {
                		order = 31,
                		type = "select",
                		style = "dropdown",
                		width = 1.45,
                		name = L["Active Color Profile"],
                		values = function()
                    		if XToLevel.Tooltip and XToLevel.Tooltip.GetAvailableColorProfiles then
                        		return XToLevel.Tooltip:GetAvailableColorProfiles()
                    		end
                    		return { ["Default"] = (L and L["Profile Default"]) or "Default", ["P2"] = (L and L["Profile P2"]) or "P2", ["P3"] = (L and L["Profile P3"]) or "P3" }
                		end,
                		get = function()
                    		if XToLevel.Tooltip and XToLevel.Tooltip.GetActiveColorProfileName then
                        		return XToLevel.Tooltip:GetActiveColorProfileName()
                    		end
                    		return (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip and XToLevel.db.profile.ldb.tooltip.colorProfile) or "Default"
                		end,
                		set = function(i, v)
                    		if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip then
                        		XToLevel.db.profile.ldb.tooltip.colorProfile = v
                    		end
                    		if XToLevel.Config and XToLevel.Config.InvalidateOptions then
                        		XToLevel.Config:InvalidateOptions()
                    		end
                		end,
            		},
            		deleteCustomProfile = {
                		order = 32,
                		type = "execute",
                		width = 1.45,
                		name = L["Delete Custom Profile"],
                		desc = L["Delete Custom Profile Desc"],
                		hidden = function()
                    		local name = "Default"
                    		if XToLevel.Tooltip and XToLevel.Tooltip.GetActiveColorProfileName then
                        		name = XToLevel.Tooltip:GetActiveColorProfileName()
                    		elseif XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ldb and XToLevel.db.profile.ldb.tooltip then
                        		name = XToLevel.db.profile.ldb.tooltip.colorProfile or "Default"
                    		end
                    		return (name == "Default" or name == "P2" or name == "P3")
                		end,
                		func = function()
                    		if XToLevel.Tooltip and XToLevel.Tooltip.DeleteCustomProfile then
                        		XToLevel.Tooltip:DeleteCustomProfile()
                    		end
                		end,
            		},
            		labelColorsHeader = {
                		order = 33,
                		type = "header",
                		name = L["Tooltip Label Colors"],
            		},
            		colorTimerData = {
                		order = 34,
                		type = "color",
                		name = L["Data"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerData")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerData", r, g, b) end end,
            		},
            		colorTimerTTL = {
                		order = 35,
                		type = "color",
                		name = L["Time to level"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerTTL")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerTTL", r, g, b) end end,
            		},
            		colorTimerElapsed = {
                		order = 36,
                		type = "color",
                		name = L["Time elapsed"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerElapsed")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerElapsed", r, g, b) end end,
            		},
            		colorTimerTotalPlayed = {
                		order = 37,
                		type = "color",
                		name = L["Total Played"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerTotalPlayed")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerTotalPlayed", r, g, b) end end,
            		},
            		colorTimerLevelPlayed = {
                		order = 38,
                		type = "color",
                		name = L["Level Played"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerLevelPlayed")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerLevelPlayed", r, g, b) end end,
            		},
            		colorTimerCombat = {
                		order = 39,
                		type = "color",
                		name = L["Combat Time"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerCombat")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerCombat", r, g, b) end end,
            		},
            		colorTimerOocMovement = {
                		order = 40,
                		type = "color",
                		name = L["OOC Movement Time"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerOocMovement")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerOocMovement", r, g, b) end end,
            		},
            		colorTimerIdle = {
                		order = 41,
                		type = "color",
                		name = L["Idle Time"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerIdle")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerIdle", r, g, b) end end,
            		},
            		colorTimerEfficiency = {
                		order = 42,
                		type = "color",
                		name = L["Activity Efficiency"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerEfficiency")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerEfficiency", r, g, b) end end,
            		},
            		colorTimerMovement = {
                		order = 43,
                		type = "color",
                		name = L["Movement Time"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerMovement")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerMovement", r, g, b) end end,
            		},
            		colorTimerUnknown = {
                		order = 44,
                		type = "color",
                		name = L["Unknown Activity Time"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerUnknown")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerUnknown", r, g, b) end end,
            		},
            		colorTimerTotalXP = {
                		order = 45,
                		type = "color",
                		name = L["Total XP"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerTotalXP")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerTotalXP", r, g, b) end end,
            		},
            		colorTimerXPPerHour = {
                		order = 46,
                		type = "color",
                		name = L["XP per hour"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerXPPerHour")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerXPPerHour", r, g, b) end end,
            		},
            		colorTimerXPNeeded = {
                		order = 47,
                		type = "color",
                		name = L["XP Needed"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("timerXPNeeded")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("timerXPNeeded", r, g, b) end end,
            		},
            		colorPlayerKills = {
                		order = 48,
                		type = "color",
                		name = L["Kills"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("playerKills")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("playerKills", r, g, b) end end,
            		},
            		colorPlayerQuests = {
                		order = 49,
                		type = "color",
                		name = L["Quests"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("playerQuests")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("playerQuests", r, g, b) end end,
            		},
            		colorPlayerDungeons = {
                		order = 50,
                		type = "color",
                		name = L["Dungeons"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("playerDungeons")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("playerDungeons", r, g, b) end end,
            		},
            		colorPlayerBGs = {
                		order = 51,
                		type = "color",
                		name = L["Battlegrounds"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("playerBGs")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("playerBGs", r, g, b) end end,
            		},
            		colorPlayerExperience = {
                		order = 52,
                		type = "color",
                		name = L["Experience"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("playerExperience")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("playerExperience", r, g, b) end end,
            		},
            		colorPetDetails = {
                		order = 53,
                		type = "color",
                		name = L["Pet"],
                		width = 1.45,
                		hasAlpha = false,
                		get = function() return (XToLevel.Tooltip and XToLevel.Tooltip.GetLabelColor and XToLevel.Tooltip:GetLabelColor("petDetails")) or 0.75, 0.75, 0.75 end,
                		set = function(_, r, g, b) if XToLevel.Tooltip and XToLevel.Tooltip.SetLabelColor then XToLevel.Tooltip:SetLabelColor("petDetails", r, g, b) end end,
            		},
        		}
        }
    end

    sections.Tooltip = buildSectionTooltip()

    
    local function buildSectionTimer()
        return {
        		type = "group",
        		name = L["Timer"],
        		args = {
            		enableTimer = {
                		order = 0,
                		type = "toggle",
                		name = L["Enable Timer"],
                		get = function() return XToLevel.db.profile.timer.enabled end,
                		set = "SetTimerEnabled",
            		},
            		modeHeader = {
                		order = 1,
                		type = "header",
                		name = L["Mode"],
            		},
            		modeDesc = {
                		order = 2,
                		type = "description",
name = L["Timer Mode Description"],
            		},
            		modeSelect = {
                		order = 3,
                		type = "select",
                		style = "dropdown",
                		values = XToLevel.TIMER_MODES,
                		name = L["Mode"],
                		get = function() return XToLevel.db.profile.timer.mode end,
                		set = function(i,v)
							XToLevel.db.profile.timer.mode = v
							if (v == 2 or (v == 4 and XToLevel.db.profile.timer.allowLevelFallback ~= false)) and XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
								XToLevel:RequestTimePlayed(false)
							end
						end,
            		},
            		timerFallback = {
                		order = 4,
                		type = "toggle",
                		name = L["Timer Level Fallback"],
                		width = "full",
                		get = function() return XToLevel.db.profile.timer.allowLevelFallback end,
                		set = function(i,v)
							XToLevel.db.profile.timer.allowLevelFallback = v
							if v and XToLevel.db.profile.timer.mode == 4 and XToLevel.RequestTimePlayed and (not XToLevel.IsTimePlayedNeeded or XToLevel:IsTimePlayedNeeded()) then
								XToLevel:RequestTimePlayed(false)
							end
						end,
            		},
            		timerReset = {
                		order = 5,
                		type = "execute",
                		name = L["Timer Reset"],
                		desc = L["Timer Reset Description"],
                		func = function() StaticPopup_Show("XToLevelConfig_ResetTimer") end,
            		},
            		timeoutHeader = {
                		order = 6,
                		type = "header",
                		name = L["Session Timeout Header"],
            		},
            		timoutRange = {
                		order = 7,
                		type = "range",
                		name = L["Session Timeout Label"],
                		desc = L["Session Timeout Description"],
                		min = 0,
                		max = 60,
                		step = 1,
                		get = function() return XToLevel.db.profile.timer.sessionDataTimeout end,
                		set = function(i,v) XToLevel.db.profile.timer.sessionDataTimeout = v end,
            		},
            		afkHeader = {
                		order = 8,
                		type = "header",
                		name = L["Activity Efficiency"],
            		},
            		excludeAfkTime = {
                		order = 9,
                		type = "toggle",
                		width = "full",
                		name = L["Auto Pause On AFK"],
                		desc = L["Auto Pause On AFK Description"],
                		get = function() return XToLevel.db.profile.timer.excludeAfkTime end,
                		set = function(i,v) XToLevel.db.profile.timer.excludeAfkTime = v end,
            		},
            		activityPollingInterval = {
                		order = 10,
                		type = "range",
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		
                		guiHidden = true,
                		name = L["Activity Polling Interval"],
                		desc = L["Activity Polling Interval Description"],
                		min = 1,
                		max = 10,
                		step = 1,
                		get = function() return XToLevel.db.profile.timer.activityPollingInterval end,
                		set = function(i,v) XToLevel.db.profile.timer.activityPollingInterval = v end,
            		},
            		smoothingHeader = {
                		order = 11,
                		type = "header",
                		name = L["Advanced XP Smoothing"],
            		},
            		separateSmoothing = {
                		order = 11.5,
                		type = "toggle",
                		width = "full",
                		name = L["Separate Mob & Quest Smoothing"],
                		desc = L["Separate Mob & Quest Smoothing Description"],
                		get = function() return XToLevel.db.profile.timer.separateSmoothing end,
                		set = function(i,v) 
                    		XToLevel.db.profile.timer.separateSmoothing = v
                    		XToLevel.Average:UpdateTimer()
                    		XToLevel.LDB:UpdateTimer()
                		end,
            		},
            		killSmoothingMethod = {
                		order = 12,
                		type = "select",
                		name = L["Kill Smoothing Algorithm"],
                		desc = L["Kill Smoothing Algorithm Description"],
                		values = {
                    		[1] = L["Smoothing Algorithm Cumulative"],
                    		[2] = L["Smoothing Algorithm Rolling"],
                    		[3] = L["Smoothing Algorithm SMA"],
                    		[4] = L["Smoothing Algorithm EMA"],
                		},
                		hidden = function() return not XToLevel.db.profile.timer.separateSmoothing end,
                		get = function() return XToLevel.db.profile.timer.killSmoothingMethod end,
                		set = function(i,v) 
                    		XToLevel.db.profile.timer.killSmoothingMethod = v
                    		XToLevel.Average:UpdateTimer()
                    		XToLevel.LDB:UpdateTimer()
                		end,
            		},
            		killMovingAverageWindow = {
                		order = 13,
                		type = "range",
                		name = L["Kill Window Length"],
                		desc = L["Kill Window Length Description"],
                		min = 1,
                		max = 15,
                		step = 1,
                		hidden = function() return not XToLevel.db.profile.timer.separateSmoothing or XToLevel.db.profile.timer.killSmoothingMethod ~= 2 end,
                		get = function() return XToLevel.db.profile.timer.killMovingAverageWindow end,
                		set = function(i,v) XToLevel.db.profile.timer.killMovingAverageWindow = v end,
            		},
            		questSmoothingMethod = {
                		order = 14,
                		type = "select",
                		name = L["Quest Smoothing Algorithm"],
                		desc = L["Quest Smoothing Algorithm Description"],
                		values = {
                    		[1] = L["Quest Smoothing Algorithm Cumulative Level"],
                    		[2] = L["Quest Smoothing Algorithm Rolling"],
                		},
                		hidden = function() return not XToLevel.db.profile.timer.separateSmoothing end,
                		get = function() return XToLevel.db.profile.timer.questSmoothingMethod end,
                		set = function(i,v) 
                    		XToLevel.db.profile.timer.questSmoothingMethod = v
                    		XToLevel.Average:UpdateTimer()
                    		XToLevel.LDB:UpdateTimer()
                		end,
            		},
            		questMovingAverageWindow = {
                		order = 15,
                		type = "range",
                		name = L["Quest Window Length"],
                		desc = L["Quest Window Length Description"],
                		min = 15,
                		max = 30,
                		step = 1,
                		hidden = function() return not XToLevel.db.profile.timer.separateSmoothing or XToLevel.db.profile.timer.questSmoothingMethod ~= 2 end,
                		get = function() return XToLevel.db.profile.timer.questMovingAverageWindow end,
                		set = function(i,v) XToLevel.db.profile.timer.questMovingAverageWindow = v end,
            		},
            		seedPriorLevelQuestPace = {
                		order = 16,
                		type = "toggle",
                		width = "full",
                		name = L["Seed Prior Level Quest Pace"],
                		desc = L["Seed Prior Level Quest Pace Description"],
                		hidden = function() return not XToLevel.db.profile.timer.separateSmoothing or XToLevel.db.profile.timer.questSmoothingMethod ~= 1 end,
                		get = function() return XToLevel.db.profile.timer.seedPriorLevelQuestPace end,
                		set = function(i,v) XToLevel.db.profile.timer.seedPriorLevelQuestPace = v end,
            		},
            		smoothingMethod = {
                		order = 17,
                		type = "select",
                		name = L["Smoothing Algorithm"],
                		desc = L["Smoothing Algorithm Description"],
                		values = {
                    		[1] = L["Smoothing Algorithm Cumulative"],
                    		[2] = L["Smoothing Algorithm Rolling"],
                    		[3] = L["Smoothing Algorithm SMA"],
                    		[4] = L["Smoothing Algorithm EMA"],
                    		[5] = L["Smoothing Algorithm IEMA"],
                		},
                		hidden = function() return XToLevel.db.profile.timer.separateSmoothing end,
                		get = function() return XToLevel.db.profile.timer.smoothingMethod end,
                		set = function(i,v) 
                    		XToLevel.db.profile.timer.smoothingMethod = v
                    		XToLevel.Average:UpdateTimer()
                    		XToLevel.LDB:UpdateTimer()
                		end,
            		},
            		movingAverageWindow = {
                		order = 18,
                		type = "range",
                		name = L["Moving Average Window"],
                		desc = L["Moving Average Window Description"],
                		min = 1,
                		max = 20,
                		step = 1,
                		hidden = function() return XToLevel.db.profile.timer.separateSmoothing end,
                		get = function() return XToLevel.db.profile.timer.movingAverageWindow end,
                		set = function(i,v) XToLevel.db.profile.timer.movingAverageWindow = v end,
            		},
            		showSmoothingDebug = {
                		order = 19,
                		type = "toggle",
                		width = "full",
                		name = L["Show Smoothing Debug"],
                		desc = L["Show Smoothing Debug Description"],
                		get = function() return XToLevel.db.profile.timer.showSmoothingDebug end,
                		set = function(i,v) XToLevel.db.profile.timer.showSmoothingDebug = v end,
            		},
        		}
        }
    end

    sections.Timer = buildSectionTimer()

    
    local function buildSectionDeathMarks()
        return {
                type = "group",
                name = L["DM Section"],
                args = {
                    mapHeader = {
                        order = 0,
                        type = "header",
                        name = L["DM Map Header"],
                    },
                    enabled = {
                        order = 1,
                        type = "toggle",
                        width = "full",
                        name = L["DM Enable"],
                        desc = L["DM Enable Description"],
                        get = function() return XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.enabled end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.enabled = v
                            if XToLevel.DeathMarks then
                                
                                
                                
                                
                                
                                XToLevel.DeathMarks:InvalidateCache()
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    showAllCharacters = {
                        order = 4,
                        type = "toggle",
                        width = "full",
                        name = L["DM Show All Characters"],
                        desc = L["DM Show All Characters Description"],
                        get = function() return XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.showAllCharacters end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.showAllCharacters = v
                            if XToLevel.DeathMarks then
                                XToLevel.DeathMarks:InvalidateCache()
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    
                    
                    
                    visibility = {
                        order = 2,
                        type = "select",
                        width = 1.45,
                        name = L["DM Visibility"],
                        desc = L["DM Visibility Description"],
                        values = {
                            [1] = L["DM Visibility None"],
                            [2] = L["DM Visibility Zone"],
                            [3] = L["DM Visibility Continent"],
                            [4] = L["DM Visibility World"],
                        },
                        get = function()
                            local dmCfg = XToLevel.db.profile.deathMarks
                            if XToLevel.DeathMarks and XToLevel.DeathMarks.GetVisibility then
                                return XToLevel.DeathMarks:GetVisibility()
                            end
                            return (dmCfg and dmCfg.visibility) or 4
                        end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.visibility = tonumber(v) or 4
                            if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    
                    
                    
                    
                    
                    hideOnMaxLevel = {
                        order = 3,
                        type = "toggle",
                        width = "full",
                        name = L["DM Hide On Max Level"],
                        desc = L["DM Hide On Max Level Description"],
                        get = function()
                            return not not (XToLevel.db.profile.deathMarks
                                and XToLevel.db.profile.deathMarks.hideOnMaxLevel)
                        end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.hideOnMaxLevel = not not v
                            
                            
                            
                            
                            if XToLevel.DeathMarks then
                                XToLevel.DeathMarks:InvalidateCache()
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    dotSize = {
                        order = 5,
                        type = "range",
                        width = 1.45,
                        name = L["DM Dot Size"],
                        desc = L["DM Dot Size Description"],
                        min = 10,
                        max = 32,
                        step = 1,
                        get = function() return (XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.dotSize) or 16 end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.dotSize = v
                            if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    dotAlpha = {
                        order = 6,
                        type = "range",
                        width = 1.45,
                        name = L["DM Dot Alpha"],
                        desc = L["DM Dot Alpha Description"],
                        min = 0.3,
                        max = 1.0,
                        step = 0.05,
                        get = function() return (XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.dotAlpha) or 0.85 end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.dotAlpha = v
                            if XToLevel.DeathMarks and XToLevel.DeathMarks.RefreshMap then
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    proximityHeader = {
                        order = 10,
                        type = "header",
                        name = L["DM Proximity Header"],
                    },
                    proximityAlert = {
                        order = 11,
                        type = "toggle",
                        width = "full",
                        name = L["DM Proximity Enable"],
                        desc = L["DM Proximity Enable Description"],
                        get = function() return XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.proximityAlert end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.proximityAlert = v
                            if v and XToLevel.DeathMarks and XToLevel.DeathMarks.StartProximityEngine then
                                XToLevel.DeathMarks:StartProximityEngine()
                            end
                        end,
                    },
                    proximityRadius = {
                        order = 12,
                        type = "range",
                        width = 1.4,
                        name = L["DM Proximity Radius"],
                        desc = L["DM Proximity Radius Description"],
                        min = 15,
                        max = 100,
                        step = 1,
                        get = function() return (XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.proximityRadius) or 40 end,
                        set = function(_, v) XToLevel.db.profile.deathMarks.proximityRadius = v end,
                    },
                    alertChat = {
                        order = 13,
                        type = "toggle",
                        width = 1.45,
                        name = L["DM Alert Chat"],
                        desc = L["DM Alert Chat Description"],
                        get = function() return XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.alertChat end,
                        set = function(_, v) XToLevel.db.profile.deathMarks.alertChat = v end,
                    },
                    alertScreen = {
                        order = 14,
                        type = "toggle",
                        width = 1.45,
                        name = L["DM Alert Screen"],
                        desc = L["DM Alert Screen Description"],
                        get = function() return XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.alertScreen end,
                        set = function(_, v) XToLevel.db.profile.deathMarks.alertScreen = v end,
                    },
                    alertSound = {
                        order = 15,
                        type = "toggle",
                        width = 1.45,
                        name = L["DM Alert Sound"],
                        desc = L["DM Alert Sound Description"],
                        get = function() return XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.alertSound end,
                        set = function(_, v) XToLevel.db.profile.deathMarks.alertSound = v end,
                    },
                    soundChoice = {
                        order = 16,
                        type = "select",
                        width = 1.45,
                        name = L["DM Sound Choice"],
                        desc = L["DM Sound Choice Description"],
                        values = {
                            [1] = "Raid Warning (Default)",
                            [2] = L["DM Sound Murloc Aggro"],
                            [3] = L["DM Sound Alarm Bell"],
                            [4] = L["DM Sound Ready Check"],
                        },
                        get = function() return (XToLevel.db.profile.deathMarks and XToLevel.db.profile.deathMarks.soundChoice) or 1 end,
                        set = function(_, v)
                            XToLevel.db.profile.deathMarks.soundChoice = v
                            if XToLevel.DeathMarks and XToLevel.DeathMarks.PlayAlertSound then
                                XToLevel.DeathMarks:PlayAlertSound()
                            end
                        end,
                    },
                    exclusionsHeader = {
                        order = 20,
                        type = "header",
                        name = L["DM Exclusions Header"],
                    },
                    exclusionsInfo = {
                        order = 21,
                        type = "description",
                        name = "|cFF888888" .. L["DM Exclusions Note"] .. "|r",
                    },
                    excludeCurrentZoneBtn = {
                        order = 22,
                        type = "execute",
                        width = 1.45,
                        name = function()
                            local curZone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "Current Zone"
                            local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
                            local isEx = XToLevel.DeathMarks and XToLevel.DeathMarks.IsZoneExcluded and XToLevel.DeathMarks:IsZoneExcluded(curMap, curZone)
                            if isEx then
                                return string.format(L["DM Reinclude Current"], curZone)
                            else
                                return string.format(L["DM Exclude Current"], curZone)
                            end
                        end,
                        desc = L["DM Exclude Current Description"],
                        func = function()
                            local curZone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "Current Zone"
                            local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
                            if XToLevel.DeathMarks and XToLevel.DeathMarks.IsZoneExcluded then
                                local isEx = XToLevel.DeathMarks:IsZoneExcluded(curMap, curZone)
                                XToLevel.DeathMarks:SetZoneExcluded(curMap, curZone, not isEx)
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    addZoneSelect = {
                        order = 23,
                        type = "select",
                        width = 1.45,
                        name = L["DM Exclude Zone"],
                        desc = L["DM Exclude Zone Description"],
                        sorting = function()
                            local orderList = { 0 }
                            local zones = (XToLevel.DeathMarks and XToLevel.DeathMarks.GetDiscoveredZonesList and XToLevel.DeathMarks:GetDiscoveredZonesList()) or {}
                            local sorted = {}
                            for id, name in pairs(zones) do
                                if id ~= 0 and not (XToLevel.DeathMarks and XToLevel.DeathMarks:IsZoneExcluded(id, name)) then
                                    sorted[#sorted + 1] = { id = id, name = name }
                                end
                            end
                            table.sort(sorted, function(a, b) return a.name < b.name end)
                            for _, item in ipairs(sorted) do
                                orderList[#orderList + 1] = item.id
                            end
                            return orderList
                        end,
                        values = function()
                            local res = {
                                [0] = "|cFF888888" .. L["DM Select Zone Prompt"] .. "|r",
                            }
                            local zones = (XToLevel.DeathMarks and XToLevel.DeathMarks.GetDiscoveredZonesList and XToLevel.DeathMarks:GetDiscoveredZonesList()) or {}
                            for id, name in pairs(zones) do
                                if id ~= 0 and not (XToLevel.DeathMarks and XToLevel.DeathMarks:IsZoneExcluded(id, name)) then
                                    res[id] = name
                                end
                            end
                            return res
                        end,
                        get = function() return 0 end,
                        set = function(_, mapID)
                            local id = tonumber(mapID)
                            if id and id > 0 then
                                if XToLevel.DeathMarks and XToLevel.DeathMarks.SetZoneExcluded then
                                    XToLevel.DeathMarks:SetZoneExcluded(id, nil, true)
                                    XToLevel.DeathMarks:RefreshMap()
                                end
                            end
                        end,
                    },
                    excludedZonesList = {
                        order = 24,
                        type = "multiselect",
                        name = L["DM Excluded Zones"],
                        desc = L["DM Excluded Zones Description"],
                        values = function()
                            return (XToLevel.DeathMarks and XToLevel.DeathMarks.GetExcludedZonesDisplayList and XToLevel.DeathMarks:GetExcludedZonesDisplayList()) or {}
                        end,
                        get = function(info, key)
                            return true
                        end,
                        set = function(info, key, state)
                            if not state and XToLevel.DeathMarks and XToLevel.DeathMarks.SetZoneExcluded then
                                XToLevel.DeathMarks:SetZoneExcluded(tonumber(key) or key, nil, false)
                                XToLevel.DeathMarks:RefreshMap()
                            end
                        end,
                    },
                    manageSpotsHeader = {
                        order = 30,
                        type = "header",
                        name = L["DM Manage Spots Header"],
                    },
                    manageSpotsDesc = {
                        order = 31,
                        type = "description",
                        name = function()
                            local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
                            local numIgnored = 0
                            local numBanned = 0
                            local numRemoved = 0
                            if cfg and cfg.ignoredDeathSpots then
                                for _ in pairs(cfg.ignoredDeathSpots) do numIgnored = numIgnored + 1 end
                            end
                            if cfg and cfg.bannedDeathSpots then
                                for _ in pairs(cfg.bannedDeathSpots) do numBanned = numBanned + 1 end
                            end
                            if cfg and cfg.removedDeathSpots then
                                for _ in pairs(cfg.removedDeathSpots) do numRemoved = numRemoved + 1 end
                            end
                            return string.format(L["DM Manage Spots Summary"], numIgnored, numBanned, numRemoved)
                        end,
                    },
                    
                    
                    
                    
                    manageMarksBtn = {
                        order = 32,
                        type = "execute",
                        width = 1.45,
                        name = L["DM Manage Spots"],
                        desc = L["DM Manage Spots Description"],
                        func = function()
                            if XToLevel.DeathMarks and (XToLevel.DeathMarks.ToggleManageMarksDialog or XToLevel.DeathMarks.ShowManageMarksDialog) then
                                (XToLevel.DeathMarks.ToggleManageMarksDialog or XToLevel.DeathMarks.ShowManageMarksDialog)(XToLevel.DeathMarks)
                            end
                        end,
                    },
                }
        }
    end

    sections.DeathMarks = buildSectionDeathMarks()

    
    local function buildSectionImportExport()
        return {
            type = "group",
            name = L["Export Button"] or "Export / Import",
            order = 10,
            args = {
                desc = {
                    order = 1,
                    type = "description",
                    name = "Export your leveling history and records to share or back up across characters, or import data from other players.",
                },
                exportHeader = {
                    order = 2,
                    type = "header",
                    name = L["Export Title"] or "Export",
                },
                btnExportAll = {
                    order = 3,
                    type = "execute",
                    name = L["Export All"] or "Export All Characters",
                    desc = "Opens the export dialog containing all characters and level history.",
                    func = function()
                        if XToLevel.ImportExport then
                            XToLevel.ImportExport:OpenExportDialog("ALL")
                        end
                    end,
                },
                btnExportChar = {
                    order = 4,
                    type = "execute",
                    name = L["Export Char"] or "Export Character",
                    desc = "Opens the export dialog for the current character.",
                    func = function()
                        if XToLevel.ImportExport then
                            local cKey = XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char
                            XToLevel.ImportExport:OpenExportDialog("CHAR", cKey)
                        end
                    end,
                },
                importHeader = {
                    order = 5,
                    type = "header",
                    name = L["Import Title"] or "Import",
                },
                btnImport = {
                    order = 6,
                    type = "execute",
                    name = L["Import Title"] or "Import Data",
                    desc = "Opens the import dialog to paste and merge leveling data.",
                    func = function()
                        if XToLevel.ImportExport then
                            XToLevel.ImportExport:OpenImportDialog()
                        end
                    end,
                },
            }
        }
    end

    sections.ImportExport = buildSectionImportExport()

    
    local function buildSectionGhostRace()
        local selectedDeleteRunId = nil
        return {
            type = "group",
            name = L["Ghost Racing"] or "Ghost Racing",
            args = {
                ghostHeader = {
                    order = 0,
                    type = "header",
                    width = "full",
                    name = L["Ghost Racing"] or "Ghost Racing",
                },
                enabled = {
                    order = 1,
                    type = "toggle",
                    width = "full",
                    name = L["Enable Ghost Racing"] or "Enable Ghost Racing",
                    desc = L["Display real-time comparison experience bars against alts or imported runs."] or "Display real-time comparison experience bars against alts or imported runs.",
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.enabled
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.enabled = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
                            XToLevel.GhostRace:RebuildActiveCurves(true)
                        end
                        if XToLevel.Average and XToLevel.Average.Update then
                            XToLevel.Average:Update()
                        end
                    end,
                },
                raceMode = {
                    order = 2,
                    type = "select",
                    width = 1.45,
                    name = L["Comparison Scope"] or "Comparison Scope",
                    values = {
                        ["level"] = L["Per-Level Split (Resets each level)"] or "Per-Level Split (Resets each level)",
                        ["cumulative"] = L["Cumulative Run (From Level 1)"] or "Cumulative Run (From Level 1)",
                    },
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.mode
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.mode = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
                            XToLevel.GhostRace:RebuildActiveCurves(true)
                        end
                        if XToLevel.Average and XToLevel.Average.Update then
                            XToLevel.Average:Update()
                        end
                    end,
                },
                dockMode = {
                    order = 3,
                    type = "select",
                    width = 1.45,
                    name = L["Bar Placement"] or "Bar Placement",
                    desc = L["Ghost Dock Description"] or "Docked mode attaches to the XToLevel companion XP bar (requires XP bar enabled). Detached mode allows independent placement.",
                    values = {
                        ["docked"] = L["Docked to XToLevel Window"] or "Docked to XToLevel Window",
                        ["detached"] = L["Detached (Free Movable Frame)"] or "Detached (Free Movable Frame)",
                    },
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.dockMode
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.dockMode = v
                        end
                        if v == "detached" and XToLevel.GhostRace and XToLevel.GhostRace.DetachFromDock then
                            XToLevel.GhostRace:DetachFromDock()
                        elseif XToLevel.GhostRace and XToLevel.GhostRace.Update then
                            XToLevel.GhostRace:Update()
                        end
                        if XToLevel.Average and XToLevel.Average.Update then
                            XToLevel.Average:Update()
                        end
                    end,
                },
                detachedOrientation = {
                    order = 3.5,
                    type = "select",
                    width = 1.45,
                    name = L["Detached Orientation"] or "Detached Orientation",
                    desc = L["Orientation of the detached ghost bars."] or "Orientation of the detached ghost bars.",
                    values = {
                        ["h"] = L["Horizontal"] or "Horizontal",
                        ["v"] = L["Vertical"] or "Vertical",
                    },
                    get = function()
                        local gr = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace
                        return (gr and gr.detachedOrientation) or (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.orientation) or "h"
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.detachedOrientation = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.Update then
                            XToLevel.GhostRace:Update()
                        end
                    end,
                    hidden = function()
                        local gr = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace
                        return not (gr and gr.dockMode == "detached")
                    end,
                },
                thickness = {
                    order = 4,
                    type = "range",
                    width = 1.45,
                    name = L["Bar Thickness"] or "Bar Thickness",
                    min = 6,
                    max = 24,
                    step = 1,
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.thickness
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.thickness = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.Update then
                            XToLevel.GhostRace:Update()
                        end
                        if XToLevel.Average and XToLevel.Average.Update then
                            XToLevel.Average:Update()
                        end
                    end,
                },
                deltaFormat = {
                    order = 5,
                    type = "select",
                    width = 1.45,
                    name = L["Inline Delta Format"] or "Inline Delta Format",
                    values = {
                        ["both"] = L["XP & Time Delta"] or "XP & Time Delta",
                        ["xp"]   = L["XP Delta Only"] or "XP Delta Only",
                        ["time"] = L["Time Delta Only"] or "Time Delta Only",
                    },
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.deltaFormat
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.deltaFormat = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.Update then
                            XToLevel.GhostRace:Update()
                        end
                    end,
                },
                showPlayerMarker = {
                    order = 6,
                    type = "toggle",
                    width = 1.45,
                    name = L["Show Player Hairline Marker"] or "Show Player Hairline Marker",
                    desc = L["Hairline Marker Description"] or "Draws a 1px reference line at your current XP%. Turns green when you are leading the ghost, and red when you are falling behind.",
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.showPlayerMarker
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.showPlayerMarker = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.Update then
                            XToLevel.GhostRace:Update()
                        end
                    end,
                },
                showEventTicks = {
                    order = 7,
                    type = "toggle",
                    width = 1.45,
                    name = L["Show Quest/Dungeon/Death Ticks"] or "Show Quest/Dungeon/Death Ticks",
                    get = function()
                        return XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.showEventTicks
                    end,
                    set = function(_, v)
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace then
                            XToLevel.db.profile.ghostRace.showEventTicks = v
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.Update then
                            XToLevel.GhostRace:Update()
                        end
                    end,
                },
                rosterHeader = {
                    order = 10,
                    type = "header",
                    width = "full",
                    name = L["Active Ghost Targets (Max 5)"] or "Active Ghost Targets (Max 5)",
                },
                activeGhostsList = {
                    order = 11,
                    type = "multiselect",
                    name = L["Active Ghost Targets (Uncheck to Remove)"] or "Active Ghost Targets (Uncheck to Remove)",
                    values = function()
                        local list = {}
                        local active = (XToLevel.GhostRace and XToLevel.GhostRace.GetActiveGhosts and XToLevel.GhostRace:GetActiveGhosts()) or {}
                        for idx, gId in ipairs(active) do
                            local desc = XToLevel.GhostRace and XToLevel.GhostRace.ResolveGhostDescriptor and XToLevel.GhostRace:ResolveGhostDescriptor(gId)
                            if desc then
                                local colorHex = "cff00ccff"
                                if XToLevel.Lib and XToLevel.Lib.GetClassColor then
                                    local r, g, b = XToLevel.Lib:GetClassColor(desc.class)
                                    colorHex = string.format("cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
                                end
                                list[gId] = string.format("|%s%s|r", colorHex, desc.name or gId)
                            else
                                local cleanName = gId:gsub("^char:", ""):gsub("^import:", "")
                                list[gId] = cleanName
                            end
                        end
                        return list
                    end,
                    get = function(info, key)
                        return true
                    end,
                    set = function(info, key, state)
                        if not state and XToLevel.GhostRace and XToLevel.GhostRace.RemoveActiveGhost then
                            XToLevel.GhostRace:RemoveActiveGhost(key)
                            if XToLevel.GhostRace.RebuildActiveCurves then
                                XToLevel.GhostRace:RebuildActiveCurves(true)
                            end
                            if XToLevel.Average and XToLevel.Average.Update then
                                XToLevel.Average:Update()
                            end
                        end
                    end,
                    hidden = function()
                        local active = (XToLevel.GhostRace and XToLevel.GhostRace.GetActiveGhosts and XToLevel.GhostRace:GetActiveGhosts()) or {}
                        return #active == 0
                    end,
                },
                noActiveNotice = {
                    order = 11.1,
                    type = "description",
                    name = "|cff888888" .. (L["No active ghost targets selected. Select a ghost from the dropdown below to begin."] or "No active ghost targets selected. Select a ghost from the dropdown below to begin.") .. "|r",
                    hidden = function()
                        local active = (XToLevel.GhostRace and XToLevel.GhostRace.GetActiveGhosts and XToLevel.GhostRace:GetActiveGhosts()) or {}
                        return #active > 0
                    end,
                },
                addGhostSelect = {
                    order = 12,
                    type = "select",
                    width = "full",
                    name = L["Add Ghost (Alt or Imported Run)"] or "Add Ghost (Alt or Imported Run)",
                    values = function()
                        local all = (XToLevel.GhostRace and XToLevel.GhostRace.GetAvailableGhostsList and XToLevel.GhostRace:GetAvailableGhostsList()) or {}
                        local active = (XToLevel.GhostRace and XToLevel.GhostRace.GetActiveGhosts and XToLevel.GhostRace:GetActiveGhosts()) or {}
                        local activeSet = {}
                        for _, id in ipairs(active) do activeSet[id] = true end
                        local filtered = {}
                        for id, label in pairs(all) do
                            if not activeSet[id] then
                                filtered[id] = label
                            end
                        end
                        return filtered
                    end,
                    get = function() return "" end,
                    set = function(_, ghostId)
                        if not ghostId or ghostId == "" then return end
                        if XToLevel.GhostRace and XToLevel.GhostRace.AddActiveGhost then
                            local ok = XToLevel.GhostRace:AddActiveGhost(ghostId)
                            if ok then
                                if XToLevel.GhostRace.RebuildActiveCurves then
                                    XToLevel.GhostRace:RebuildActiveCurves(true)
                                end
                                if XToLevel.Average and XToLevel.Average.Update then
                                    XToLevel.Average:Update()
                                end
                            end
                        end
                    end,
                },
                clearGhostsBtn = {
                    order = 13,
                    type = "execute",
                    name = L["Clear Active Ghosts"] or "Clear Active Ghosts",
                    func = function()
                        if XToLevel.GhostRace and XToLevel.GhostRace.ClearActiveGhosts then
                            XToLevel.GhostRace:ClearActiveGhosts()
                        end
                        if XToLevel.db and XToLevel.db.char and XToLevel.db.char.ghostRace and type(XToLevel.db.char.ghostRace.activeGhosts) == "table" then
                            wipe(XToLevel.db.char.ghostRace.activeGhosts)
                        end
                        if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.ghostRace and type(XToLevel.db.profile.ghostRace.activeGhosts) == "table" then
                            wipe(XToLevel.db.profile.ghostRace.activeGhosts)
                        end
                        if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
                            XToLevel.GhostRace:RebuildActiveCurves(true)
                        end
                        if XToLevel.Average and XToLevel.Average.Update then
                            XToLevel.Average:Update()
                        end
                    end,
                },
                manageHeader = {
                    order = 20,
                    type = "header",
                    width = "full",
                    name = L["Manage Imported Ghost Runs"] or "Manage Imported Ghost Runs",
                },
                deleteImportSelect = {
                    order = 21,
                    type = "select",
                    width = 1.45,
                    name = L["Delete Imported Ghost Run"] or "Delete Imported Ghost Run",
                    desc = L["Select an imported ghost run to permanently delete."] or "Select an imported ghost run to permanently delete.",
                    values = function()
                        local list = {}
                        local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
                        if type(runs) == "table" then
                            for rId, rData in pairs(runs) do
                                local colorHex = "cff00ccff"
                                if XToLevel.Lib and XToLevel.Lib.GetClassColor then
                                    local r, g, b = XToLevel.Lib:GetClassColor(rData.class)
                                    colorHex = string.format("cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
                                end
                                local rangeStr = (rData.minLevel and rData.maxLevel)
                                    and string.format(" [Lv %d-%d]", rData.minLevel, rData.maxLevel)
                                    or (rData.levelRange and string.format(" [Lv %s]", rData.levelRange) or "")
                                list[rId] = string.format("|%s%s|r%s", colorHex, rData.name or rId, rangeStr)
                            end
                        end
                        return list
                    end,
                    get = function()
                        return selectedDeleteRunId or ""
                    end,
                    set = function(_, v)
                        selectedDeleteRunId = v
                    end,
                    hidden = function()
                        local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
                        return not runs or next(runs) == nil
                    end,
                },
                deleteImportBtn = {
                    order = 22,
                    type = "execute",
                    width = 1.45,
                    name = "|cFFFF5555" .. (L["Delete Run"] or "Delete Run") .. "|r",
                    desc = L["Permanently delete the selected imported ghost run."] or "Permanently delete the selected imported ghost run.",
                    disabled = function()
                        local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
                        return not selectedDeleteRunId or selectedDeleteRunId == "" or not runs or not runs[selectedDeleteRunId]
                    end,
                    hidden = function()
                        local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
                        return not runs or next(runs) == nil
                    end,
                    func = function()
                        if selectedDeleteRunId and selectedDeleteRunId ~= "" then
                            if XToLevel.GhostRace and XToLevel.GhostRace.DeleteImportedGhostRun then
                                local ok, runName = XToLevel.GhostRace:DeleteImportedGhostRun(selectedDeleteRunId)
                                if ok and XToLevel.Messages and XToLevel.Messages.Print then
                                    local fmt = (L and L["Ghost run '%s' deleted."]) or "Ghost run '%s' deleted."
                                    XToLevel.Messages:Print(string.format(fmt, runName or selectedDeleteRunId))
                                end
                            end
                            selectedDeleteRunId = nil
                        end
                    end,
                },
                noImportedNotice = {
                    order = 23,
                    type = "description",
                    name = "|cff888888" .. (L["No imported ghost runs found."] or "No imported ghost runs found.") .. "|r",
                    hidden = function()
                        local runs = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns
                        return runs and next(runs) ~= nil
                    end,
                },
            },
        }
    end

    sections.GhostRace = buildSectionGhostRace()

    
    local function buildSectionBuffReminder()
        return {
            type = 'group',
            name = L["XP Buff Reminders"],
            desc = L["XP Buff Reminders Description"],
            order = 110,
            args = {
                enabled = {
                    type = 'toggle',
                    name = L["Enable XP Buff Reminders"],
                    desc = L["Enable XP Buff Reminders Description"],
                    order = 1,
                    get = function() return XToLevel.db.profile.buffReminder.enabled end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.enabled = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                    width = "full",
                },
                food = {
                    type = 'toggle',
                    name = L["Food XP Reminder"],
                    desc = L["Food XP Reminder Description"],
                    order = 2,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.food end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.food = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                sleepingBag = {
                    type = 'toggle',
                    name = L["Sleeping Bag Reminder"],
                    desc = L["Sleeping Bag Reminder Description"],
                    order = 3,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.sleepingBag end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.sleepingBag = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                sleepingBagMinStacks = {
                    type = 'range',
                    name = L["Sleeping Bag Min Stacks"],
                    desc = L["Sleeping Bag Min Stacks Description"],
                    order = 4,
                    min = 1, max = 3, step = 1,
                    disabled = function() return not (XToLevel.db.profile.buffReminder.enabled and XToLevel.db.profile.buffReminder.sleepingBag) end,
                    get = function() return XToLevel.db.profile.buffReminder.sleepingBagMinStacks end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.sleepingBagMinStacks = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                checkCooldown = {
                    type = 'toggle',
                    name = L["Check Sleeping Bag Cooldown"],
                    desc = L["Check Sleeping Bag Cooldown Description"],
                    order = 5,
                    disabled = function() return not (XToLevel.db.profile.buffReminder.enabled and XToLevel.db.profile.buffReminder.sleepingBag) end,
                    get = function() return XToLevel.db.profile.buffReminder.checkCooldown end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.checkCooldown = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                showBadges = {
                    type = 'toggle',
                    name = L["Show Badges on XP Bar"],
                    desc = L["Show Badges on XP Bar Description"],
                    order = 6,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.showBadges end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.showBadges = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                showTooltip = {
                    type = 'toggle',
                    name = L["Show in Tooltip"],
                    desc = L["Show in Tooltip Description"],
                    order = 7,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.showTooltip end,
                    set = function(_, val) XToLevel.db.profile.buffReminder.showTooltip = val end,
                },
                disableInBattlegrounds = {
                    type = 'toggle',
                    name = L["Disable in Battlegrounds"],
                    desc = L["Disable in Battlegrounds Description"],
                    order = 8,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.disableInBattlegrounds end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.disableInBattlegrounds = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                disableInInstances = {
                    type = 'toggle',
                    name = L["Disable in Instances"],
                    desc = L["Disable in Instances Description"],
                    order = 9,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.disableInInstances end,
                    set = function(_, val)
                        XToLevel.db.profile.buffReminder.disableInInstances = val
                        if XToLevel.BuffReminder and XToLevel.BuffReminder.UpdateDisplay then XToLevel.BuffReminder:UpdateDisplay() end
                    end,
                },
                chatAlert = {
                    type = 'toggle',
                    name = L["Chat Notification on Combat Exit"],
                    desc = L["Chat Notification on Combat Exit Description"],
                    order = 10,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.chatAlert end,
                    set = function(_, val) XToLevel.db.profile.buffReminder.chatAlert = val end,
                },
                soundAlert = {
                    type = 'toggle',
                    name = L["Play Sound Chime"],
                    desc = L["Play Sound Chime Description"],
                    order = 11,
                    disabled = function() return not XToLevel.db.profile.buffReminder.enabled end,
                    get = function() return XToLevel.db.profile.buffReminder.soundAlert end,
                    set = function(_, val) XToLevel.db.profile.buffReminder.soundAlert = val end,
                },
                throttleMinutes = {
                    type = 'range',
                    name = L["Alert Throttle (Minutes)"],
                    desc = L["Alert Throttle Description"],
                    order = 12,
                    min = 1, max = 30, step = 1,
                    disabled = function() return not (XToLevel.db.profile.buffReminder.enabled and XToLevel.db.profile.buffReminder.chatAlert) end,
                    get = function() return XToLevel.db.profile.buffReminder.throttleMinutes end,
                    set = function(_, val) XToLevel.db.profile.buffReminder.throttleMinutes = val end,
                },
            }
        }
    end

    sections.BuffReminder = buildSectionBuffReminder()
    sections.buffReminder = sections.BuffReminder

    return {
        name = L["XToLevel"],
        type = "group",
        handler = XToLevel.Config,
        args = sections,
    }
end

function XToLevel.Config:GetOptions()
    if not XToLevel.Config.options then
        XToLevel.Config.options = BuildOptionsTable()
    end
    return XToLevel.Config.options
end

function XToLevel.Config:InvalidateOptions()
    XToLevel.Config.options = nil
end

function XToLevel.Config:SetLocale(info, value)
    StaticPopupDialogs['XToLevelConfig_LocaleReload'] = {
		text = L["Config Language Reload Prompt"],
		button1 = L["Yes"],
		button2 = L["No"],
		OnAccept = function() 
            XToLevel.db.profile.general.displayLocale = value
            ReloadUI()
        end,
		timeout = 30,
		whileDead = true,
		hideOnEscape = true,
	}
	StaticPopup_Show("XToLevelConfig_LocaleReload");
end
function XToLevel.Config:GetLocale(info)
    return XToLevel.db.profile.general.displayLocale
end

function XToLevel.Config:SetActiveWindow(info, value)
    XToLevel.db.profile.averageDisplay.mode = value
    XToLevel.Average:Update()
end
function XToLevel.Config:GetActiveWindow(info)
    return XToLevel.db.profile.averageDisplay.mode
end

function XToLevel.Config:SetLdbPattern(info, value)
    local thestr = nil
    for i, v in ipairs(XToLevel.LDB_PATTERNS) do
        if i == value then
            thestr = v
        end
    end
    if thestr then
        XToLevel.db.profile.ldb.textPattern = thestr
        XToLevel.LDB:BuildAndCachePattern()
        XToLevel.LDB:Update()
    else
        console:log("Could not switch pattern. Pattern not found...")
    end
end
function XToLevel.Config:GetLdbPattern(info)
    for i, v in ipairs(XToLevel.LDB_PATTERNS) do
        if XToLevel.db.profile.ldb.textPattern == v then
            return i
        end
    end
end

function XToLevel.Config:SetTimerEnabled(info, value)
    XToLevel.db.profile.timer.enabled = value
    if XToLevel.db.profile.timer.enabled then
		XToLevel.Player.timerHandler = XToLevel.timer:ScheduleRepeatingTimer(XToLevel.Player.TriggerTimerUpdate, XToLevel.Player.xpPerSecTimeout)
	elseif XToLevel.Player.timerHandler then
		XToLevel.timer:CancelTimer(XToLevel.Player.timerHandler)
	end
    XToLevel.Average:UpdateTimer(nil)
	XToLevel.LDB:UpdateTimer()
end

function XToLevel.Config:GetDefaults()
    local defaults = {
        global = {
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            pb = {},
            dict = {},
            ghostRuns = {},
        },
        profile = {
            visualizer = {
                fontSize = 2,
                dashWidth = 1030,
                dashHeight = 500,
                hideEmptyCharacters = true,
            },
            buffReminder = {
                enabled = true,
                food = true,
                sleepingBag = true,
                sleepingBagMinStacks = 3,
                checkCooldown = true,
                showBadges = true,
                showTooltip = true,
                disableInBattlegrounds = true,
                disableInInstances = false,
                chatAlert = false,
                soundAlert = false,
                throttleMinutes = 5,
            },
            deathMarks = {
                enabled = true,
                showAllCharacters = true,
                
                visibility = 3,
                
                
                
                hideOnMaxLevel = false,
                dotSize = 16,
                dotAlpha = 0.85,
                proximityAlert = true,
                proximityRadius = 40,
                alertChat = true,
                alertScreen = true,
                alertSound = true,
                soundChoice = 1,
                excludedZones = {},
                ignoredDeathSpots = {},
                bannedDeathSpots = {},
                removedDeathSpots = {},
            },
            general = {
		        allowDrag = true,
		        allowSettingsClick = true,
		        displayLocale = GetLocale(),
		        showDebug = false,
	            xpRateModifier = 1.0,
                showNpcTooltipData = true,
                showNpcEfficiency = true,
                
                
                
                lowFootprint = false,
                
                showOnboardingHint = true,
                onboardingShown = false,
                donorIntegrations = {
                    AutoBiographer = false,
                    JourneyTracker = false,
                    RoadToSixty = false,
                },
	        },
            messages = {
			displayLevelDetails = false,
		        playerFloating = true,
		        playerChat = false,
		        petFloating = true,
		        petChat = false,
		        bgObjectives = true,
                
                systemChat = true,
                readyToDingPulse = true,
                readyToDingFloating = false,
                readyToDingChat = false,
                readyToDingSound = false,
                restedExhaustedChat = false,
                restedExhaustedFloating = false,
                restedExhaustedSound = false,
		        colors = {
			        playerKill = {0.72, 1, 0.71, 1},
			        playerQuest = {0.5, 1, 0.7, 1},
			        playerBattleground = {1, 0.5, 0.5, 1},
			        playerDungeon = {1, 0.75, 0.35, 1},
			                            playerLevel = {0.35, 1, 0.35, 1},
                    petKill = {0.72, 1, 0.71, 1},
                    readyToDing = {1.0, 0.82, 0.0, 1.0},
                    restedExhausted = { 0.5, 0.75, 1.0, 1.0 },
		        },
	        },
            averageDisplay = {
		        visible = true,
		        mode = 1, 
                scale = 1.0,
                position = nil,
		        backdrop = true,
		        verbose = true,
		        colorText = true,
                header = true,
		        tooltip = true,
		        combineTooltip = false,
		        orientation = 'v',
		        playerKills = true,
		        playerQuests = true,
                		        playerDungeons = true,
			    		        playerBGs = true,
		        playerBGOs = false,
                                		        playerProgress = true,
		        playerTimer = true,
		        progress = true, 
                progressAsBars = false,
                showPetFrame = true,
                petKills = true,
                petProgress = true,
                		        playerKillListLength = 10,
                		        petKillListLength = 10,
		        playerQuestListLength = 10,
                		        playerBGListLength = 15,
		        playerBGOListLength = 15,
		        playerDungeonListLength = 15,
			                    guildProgress = true,
                guildProgressType = 1,
                xpBar = {
                    enabled = true,
                    positionH = "above",
                    positionV = "left",
                    thickness = 8,
                    showRegularXP = true,
                    showRested = true,
                    showQuest = true,
                    showEmpty = true,
                    showPB = true,
                    showPBc = true,
                    showPBSoloParty = true,
                    showPBcSoloParty = true,
                },
	        },
	        ldb = {
                enabled = true,
		        allowTextColor = true,
		        showIcon = true,
		        showLabel = false,
		        showText = true,
		        textPattern = "default",
		        text = {
			        kills = true,
			        quests = true,
			        dungeons = true,
			        			        bgs = true,
			        bgo = false,
                                        			        xp = true,
			        xpnum = true,
			        xpnumFormat = true,
			        xpAsBars = false,
			        xpCountdown = false,
			        timer = true,
                    guildxp = true,
                    guilddaily = true,
			        colorValues = true,
			        verbose = true,
			        rested = true,
			        restedp = true,
			        restedkills = true,
			        restedtime = true,
		        },
		        tooltip = {
			        showDetails = true,
			        showExperience = true,
			        showPetInfo = true,
			        showBGInfo = true,
			        showDungeonInfo = true,
			        showTimerInfo = true,
                    showGuildInfo = true,
                    showTotalTimePlayed = true,
                    showCombatTime = true,
                    showOocMovementTime = true,
                    showIdleTime = true,
                    showMovementTime = true,
                    showUnknownTime = true,
                    showActivityEfficiency = true,
                    colorProfile = "Default",
                    customColorProfiles = {},
		        }
	        },
	        tooltip = {
                showRestedExhaustion = true,
            },
	        timer = {
		        enabled = true,
		        mode = 4, 
		        allowLevelFallback = true,
                sessionDataTimeout = 5.0, 
                excludeAfkTime = false,
                activityPollingInterval = 3,
                smoothingMethod = 2,
                movingAverageWindow = 5,
                showSmoothingDebug = false,
                separateSmoothing = true,
                killSmoothingMethod = 2,
                killMovingAverageWindow = 5,
                questSmoothingMethod = 1,
                questMovingAverageWindow = 20,
                seedPriorLevelQuestPace = true,
	        },
            ghostRace = {
                enabled = true,
                mode = "level",            
                dockMode = "docked",       
                detachedPos = nil,
                detachedOrientation = nil,
                detachedWidth = 220,
                scale = 1.0,
                thickness = 10,
                spacing = 2,
                showLabels = true,
                deltaFormat = "both",      
                showPlayerMarker = true,
                showEventTicks = true,
                activeGhosts = {},
            },
        },
        char = {
            ghostRace = {
                activeGhosts = {},
            },
            data = {
                total = {
                    startedRecording = time(),
                    mobKills = 0,
                    dungeonKills = 0,
                                        pvpKills = 0,
                    quests = 0,
                    objectives = 0
                },
		        killAverage = 0,
		        questAverage = 0,
		        killList = {},
		        questList = {},
		        bgList = {},
		        dungeonList = {},
			                    petBattleList = {},
		        timer = {
			        start = nil,
			        total = nil,
			        xpPerSec = nil,
		        },
                gathering = {},
                digs = {},
                npcXP = { },
                levelHistory = {}, 
                levelStartTimestamp = nil, 
	        },
            pet = {
		        killAverage = 0,
		        killList = {},
		        xpList = {}
	        },
	        customPattern = nil,
        }
    }
    setmetatable(defaults, {
        __index = function(t, k)
            if t.profile and t.profile[k] then
                return t.profile[k]
            end
        end,
    })
    return defaults
end

XToLevel.Config.SCHEMA_VERSION = 7

function XToLevel.Config:NormalizeCharName(name)
    if type(name) ~= "string" then return nil end
    local n = name:gsub("%s+", " "):match("^%s*(.-)%s*$")
    if n == "" or n == "Unknown" or n == "Unknown Being" then return nil end
    return n:lower()
end

function XToLevel.Config:SplitLegacyCharKey(key)
    if type(key) ~= "string" then return nil, nil end
    local dash = key:find("%-%s") or key:find("%s%-")
    if not dash then return key, nil end
    local name = key:sub(1, dash - 1):match("^%s*(.-)%s*$")
    local realm = key:sub(dash + 1):match("^%s*(.-)%s*$")
    if name == "" then return nil, nil end
    return name, realm
end

function XToLevel.Config:ResolveStableCharKey(svChar, name)
    local norm = self:NormalizeCharName(name)
    if not norm or type(svChar) ~= "table" then return nil, nil, false end

    
    
    
    
    local sv = _G["XToLevelFDB"]
    if type(sv) ~= "table" then return nil, nil, false end
    local index = sv.charIndex
    if type(index) ~= "table" then
        index = {}
        sv.charIndex = index
    end

    
    local remembered = index[norm]
    if type(remembered) == "string" and svChar[remembered] ~= nil then
        return remembered, svChar[remembered], false
    end

    
    if type(name) == "string" and svChar[name] ~= nil then
        index[norm] = name
        return name, svChar[name], false
    end

    
    
    
    
    
    
    
    
    
    
    
    local best, bestScore, bestCount = nil, 0, 0
    for k in pairs(svChar) do
        if k ~= name then
            local knorm = self:NormalizeCharName(self:SplitLegacyCharKey(k))
            local inorm = self:NormalizeCharName(svChar[k] and svChar[k].info and svChar[k].info.name)
            if knorm == norm or inorm == norm then
                bestCount = bestCount + 1
                local score = self:ProfileDataScore(svChar[k])
                if best == nil or score > bestScore then
                    best, bestScore = k, score
                end
            end
        end
    end
    if best and (bestCount == 1 or bestScore > 0) then
        index[norm] = best
        return best, svChar[best], false
    end

    
    
    
    
    index[norm] = name
    return name, nil, true
end

function XToLevel.Config:ProfileBelongsToName(entry, name)
    local norm = self:NormalizeCharName(name)
    if not norm or type(entry) ~= "table" then return false end
    local inorm = self:NormalizeCharName(entry.info and entry.info.name)
    return inorm ~= nil and inorm == norm
end

function XToLevel.Config:RecoverSplitLevelHistories()
    local sv = _G["XToLevelFDB"]
    local svChar = sv and sv.char
    if type(svChar) ~= "table" then return 0, 0 end

    
    local groups, order = {}, {}
    for k, entry in pairs(svChar) do
        if type(k) == "string" and type(entry) == "table" then
            
            
            local knorm = self:NormalizeCharName(entry.info and entry.info.name)
                or self:NormalizeCharName(self:SplitLegacyCharKey(k))
            if knorm then
                if not groups[knorm] then groups[knorm] = {}; order[#order + 1] = knorm end
                table.insert(groups[knorm], k)
            end
        end
    end

    local recovered, removed = 0, 0
    for _, knorm in ipairs(order) do
        local keys = groups[knorm]
        if #keys > 1 then
            
            local best, bestScore
            for _, k in ipairs(keys) do
                local s = self:ProfileDataScore(svChar[k])
                if best == nil or s > bestScore then best, bestScore = k, s end
            end
            local target = svChar[best]
            if type(target) == "table" then
                if type(target.data) ~= "table" then target.data = {} end
                if type(target.data.levelHistory) ~= "table" then target.data.levelHistory = {} end
                local targetLH = target.data.levelHistory

                for _, k in ipairs(keys) do
                    if k ~= best then
                        local donor = svChar[k]
                        local donorLH = donor and donor.data and donor.data.levelHistory
                        if type(donorLH) == "table" then
                            
                            for lvl, rec in pairs(donorLH) do
                                if targetLH[lvl] == nil then
                                    targetLH[lvl] = rec
                                    recovered = recovered + 1
                                end
                            end
                            
                            
                            local ok = true
                            for lvl in pairs(donorLH) do
                                if targetLH[lvl] == nil then ok = false break end
                            end
                            if ok and self:ProfileDataScore(svChar[best]) >= self:ProfileDataScore(donor) then
                                svChar[k] = nil
                                if sv.profileKeys and sv.profileKeys[k] then sv.profileKeys[k] = nil end
                                removed = removed + 1
                            end
                        end
                    end
                end
            end
        end
    end
    return recovered, removed
end

function XToLevel.Config:ProfileDataScore(entry)
    if type(entry) ~= "table" then return 0 end
    local score = 0
    local data = entry.data
    if type(data) == "table" then
        local lh = data.levelHistory
        if type(lh) == "table" then
            for _ in pairs(lh) do score = score + 100 end
        end
        local ld = data.levelData
        if type(ld) == "table" then
            if type(ld.deaths) == "table" and next(ld.deaths) then score = score + 10 end
            if type(ld.zones) == "table" and next(ld.zones) then score = score + 5 end
        end
    end
    return score
end

function XToLevel.Config:MigrateLegacyStorage()
    if sData and type(sData) == "table" then
        if sData.customPattern and not XToLevel.db.char.customPattern then
            XToLevel.db.char.customPattern = sData.customPattern
        end
        if sData.pet and not XToLevel.db.char.pet then
            XToLevel.db.char.pet = sData.pet
        end
        sData = nil
    end
    if sConfig and type(sConfig) == "table" then
        XToLevel.db.profile.general = sConfig.general
        XToLevel.db.profile.messages = sConfig.messages
        XToLevel.db.profile.averageDisplay = sConfig.averageDisplay
        XToLevel.db.profile.ldb = sConfig.ldb
        XToLevel.db.profile.timer = sConfig.timer
        sConfig = nil
    end
end

XToLevel.Config.LEGACY_PB_LEVEL = "bestSplits"     
XToLevel.Config.LEGACY_PB_CUMULATIVE = "speedrun" 

XToLevel.Config.PB_LEGACY_SCOPE = "*"

function XToLevel.Config:MigratePersonalBests()
    local db = XToLevel.db
    if type(db) ~= "table" then return false end
    if type(db.global) ~= "table" then db.global = {} end
    if type(db.global.pb) ~= "table" then db.global.pb = {} end

    local pb = db.global.pb
    local changed = false

    
    local legacyLevel = db.global[self.LEGACY_PB_LEVEL]
    if type(legacyLevel) == "table" then
        local scope = pb[self.PB_LEGACY_SCOPE]
        if type(scope) ~= "table" then
            scope = {}
            pb[self.PB_LEGACY_SCOPE] = scope
        end
        for level, value in pairs(legacyLevel) do
            
            
            local lvl = tonumber(level)
            if type(lvl) == "number" and lvl == math.floor(lvl) and lvl >= 1 and lvl <= 200
                and type(value) == "number" and value == value and value > 0 then
                local entry = scope[lvl]
                if type(entry) ~= "table" then
                    entry = {}
                    scope[lvl] = entry
                end
                if type(entry.levelBest) ~= "number" or value < entry.levelBest then
                    entry.levelBest = value
                    changed = true
                end
            end
        end
        db.global[self.LEGACY_PB_LEVEL] = nil
        changed = true
    end

    
    
    local raw = _G["XToLevelFDB"]
    local legacyCum = raw and raw[self.LEGACY_PB_CUMULATIVE]
    if type(legacyCum) == "table" then
        for class, levels in pairs(legacyCum) do
            
            
            
            
            
            local canonical = (type(class) == "string" and class ~= "") and class:upper() or nil
            if canonical then
                local scope = pb[canonical]
                if type(scope) ~= "table" then
                    scope = {}
                    pb[canonical] = scope
                end
                local discard = nil
                if canonical ~= class and type(pb[class]) == "table" then
                    discard = pb[class]
                end
                for level, value in pairs(levels) do
                    local lvl = tonumber(level)
                    if type(lvl) == "number" and lvl == math.floor(lvl) and lvl >= 1 and lvl <= 200
                        and type(value) == "number" and value == value and value > 0 then
                        local entry = scope[lvl]
                        if type(entry) ~= "table" then
                            entry = {}
                            scope[lvl] = entry
                        end
                        if type(entry.cumulativeBest) ~= "number" or value < entry.cumulativeBest then
                            entry.cumulativeBest = value
                            entry.estimated = false
                            changed = true
                        end
                    end
                end
                if discard then
                    pb[class] = nil
                    changed = true
                end
            end
        end
        raw[self.LEGACY_PB_CUMULATIVE] = nil
        changed = true
    end

    return changed
end

function XToLevel.Config:RepairPersonalBests()
    local db = XToLevel.db
    if type(db) ~= "table" or type(db.global) ~= "table" then return false end
    if type(db.global.pb) ~= "table" then
        db.global.pb = {}
        return true
    end

    local pb = db.global.pb
    local changed = false

    
    local scopes = {}
    for class in pairs(pb) do
        scopes[#scopes + 1] = class
    end
    table.sort(scopes)

    for _, class in ipairs(scopes) do
        local scope = pb[class]
        if type(scope) ~= "table" then
            pb[class] = nil
            changed = true
        else
            
            
            
            
            local levels, badKeys = {}, {}
            for level in pairs(scope) do
                if tonumber(level) == nil then
                    badKeys[#badKeys + 1] = level
                else
                    levels[#levels + 1] = level
                end
            end
            for _, key in ipairs(badKeys) do
                scope[key] = nil
                changed = true
            end
            
            table.sort(levels, function(a, b) return tonumber(a) < tonumber(b) end)

            local lastCumulative = nil
            for _, level in ipairs(levels) do
                local entry = scope[level]
                if type(entry) ~= "table" or tonumber(level) == nil then
                    scope[level] = nil
                    changed = true
                else
                    for _, field in ipairs({ "levelBest", "cumulativeBest" }) do
                        local value = entry[field]
                        if value ~= nil
                            and (type(value) ~= "number" or value ~= value or value <= 0) then
                            entry[field] = nil
                            changed = true
                        end
                    end
                    if entry.estimated ~= nil and type(entry.estimated) ~= "boolean" then
                        entry.estimated = nil
                        changed = true
                    end

                    
                    
                    
                    local cumulative = entry.cumulativeBest
                    if cumulative and lastCumulative and cumulative < lastCumulative then
                        entry.cumulativeBest = nil
                        changed = true
                        cumulative = nil
                    end
                    if cumulative then
                        lastCumulative = cumulative
                    end

                    
                    
                    if entry.levelBest == nil and entry.cumulativeBest == nil then
                        scope[level] = nil
                        changed = true
                    end
                end
            end

            if next(scope) == nil then
                pb[class] = nil
                changed = true
            end
        end
    end

    return changed
end

function XToLevel.Config:GetPersonalBest(class, level)
    local db = XToLevel.db
    if type(db) ~= "table" or type(db.global) ~= "table" then return nil end
    local pb = db.global.pb
    if type(pb) ~= "table" then return nil end

    local classEntry, legacyEntry
    if type(class) == "string" and class ~= "" then
        
        
        
        local token = class:upper()
        local scope = pb[token]
        if type(scope) == "table" then
            classEntry = scope[level]
        end
        if classEntry == nil and token ~= class then
            local legacyCase = pb[class]
            if type(legacyCase) == "table" then
                classEntry = legacyCase[level]
            end
        end
    end
    local legacy = pb[self.PB_LEGACY_SCOPE]
    if type(legacy) == "table" then
        legacyEntry = legacy[level]
    end

    if type(classEntry) ~= "table" then
        return type(legacyEntry) == "table" and legacyEntry or nil
    end
    if type(legacyEntry) ~= "table" then
        return classEntry
    end

    
    
    
    if classEntry.levelBest ~= nil and classEntry.cumulativeBest ~= nil then
        return classEntry
    end
    
    
    
    local merged = {}
    merged.levelBest = classEntry.levelBest
    if merged.levelBest == nil then merged.levelBest = legacyEntry.levelBest end
    merged.cumulativeBest = classEntry.cumulativeBest
    if merged.cumulativeBest == nil then merged.cumulativeBest = legacyEntry.cumulativeBest end
    merged.estimated = classEntry.estimated
    if merged.estimated == nil then merged.estimated = legacyEntry.estimated end
    return merged
end

function XToLevel.Config:SetPersonalBest(class, level, field, value, estimated, soloTime, partyTime)
    if field ~= "levelBest" and field ~= "cumulativeBest" then return false end
    if type(class) ~= "string" or class == "" then return false end
    
    
    
    class = class:upper()

    local lvl = tonumber(level)
    if type(lvl) ~= "number" or lvl ~= math.floor(lvl) or lvl < 1 then return false end
    if type(value) ~= "number" or value ~= value or value <= 0 then return false end
    
    if value == math.huge or value == -math.huge then return false end

    local isEstimate = (estimated == true)

    local db = XToLevel.db
    if type(db) ~= "table" or type(db.global) ~= "table" then return false end
    if type(db.global.pb) ~= "table" then db.global.pb = {} end
    local pb = db.global.pb
    if type(pb[class]) ~= "table" then
        pb[class] = {}
    end
    local scope = pb[class]

    if field == "cumulativeBest" then
        
        for other, otherEntry in pairs(scope) do
            local otherLvl = tonumber(other)
            if type(otherEntry) == "table" and type(otherEntry.cumulativeBest) == "number"
                and type(otherLvl) == "number" then
                if otherLvl < lvl and otherEntry.cumulativeBest > value then
                    return false
                elseif otherLvl > lvl and otherEntry.cumulativeBest < value then
                    return false
                end
            end
        end
    end

    local entry = scope[lvl]
    if type(entry) ~= "table" then
        entry = {}
        scope[lvl] = entry
    end
    local current = entry[field]
    local currentIsEstimated = (entry.estimated == true)

    
    
    if current and not currentIsEstimated and isEstimate then
        return false
    end

    
    if current and not currentIsEstimated and not isEstimate then
        if current <= value then
            return false
        end
    end

    
    if current and currentIsEstimated and isEstimate then
        if current <= value then
            return false
        end
    end

    
    
    

    entry[field] = value
    entry.estimated = isEstimate
    if type(soloTime) == "number" and type(partyTime) == "number" and (soloTime + partyTime) > 0 then
        if field == "levelBest" then
            entry.soloTime = soloTime
            entry.partyTime = partyTime
            entry.soloRatio = soloTime / (soloTime + partyTime)
        elseif field == "cumulativeBest" then
            entry.cumulativeSoloTime = soloTime
            entry.cumulativePartyTime = partyTime
            entry.cumulativeSoloRatio = soloTime / (soloTime + partyTime)
        end
    end
    return true
end

function XToLevel.Config:IsSchemaValid(target)
    if type(target) == "table" and not target.char then
        local p = target.profile or target
        if type(p) ~= "table" then return false end
        if type(p.messages) ~= "table" then return false end
        if type(p.messages.restedExhaustedChat) ~= "boolean" then return false end
        if type(p.messages.restedExhaustedFloating) ~= "boolean" then return false end
        if type(p.messages.restedExhaustedSound) ~= "boolean" then return false end
        if type(p.messages.colors) ~= "table" or type(p.messages.colors.restedExhausted) ~= "table" then return false end
        if type(p.tooltip) ~= "table" or type(p.tooltip.showRestedExhaustion) ~= "boolean" then return false end
        if type(p.ghostRace) ~= "table" then return false end
        return true
    end

    local db = target or XToLevel.db
    if type(db) ~= "table" or type(db.profile) ~= "table" or type(db.char) ~= "table" then return false end
    if type(db.char.data) ~= "table" or type(db.char.data.timer) ~= "table" then return false end

    local data = db.char.data
    local listFields = { "questList", "bgList", "dungeonList", "killList", "petBattleList",
                         "gathering", "digs", "npcXP", "levelHistory" }
    for i = 1, #listFields do
        if type(data[listFields[i]]) ~= "table" then return false end
    end

    local timerFields = { "gains", "activeSnapshots", "activeEvents", "smaBuckets" }
    for i = 1, #timerFields do
        if type(data.timer[timerFields[i]]) ~= "table" then return false end
    end

    if type(db.profile.general) ~= "table" or type(db.profile.messages) ~= "table" then return false end
    if type(db.profile.averageDisplay) ~= "table" or type(db.profile.ldb) ~= "table" then return false end
    if type(db.profile.timer) ~= "table" or type(db.profile.deathMarks) ~= "table" then return false end
    if type(db.profile.ghostRace) ~= "table" then return false end
    if type(db.profile.messages.colors) ~= "table" then return false end
    if type(db.char.pet) ~= "table" or type(db.char.pet.killList) ~= "table" then return false end
    if type(data.total) ~= "table" then return false end
    if type(data.timer.unknownTime_accumulated) ~= "number" then return false end
    if type(data.levelData) == "table" then
        if type(data.levelData.combatTime) ~= "number"
            or type(data.levelData.oocMovementTime) ~= "number"
            or type(data.levelData.idleTime) ~= "number"
            or type(data.levelData.unknownTime) ~= "number" then
            return false
        end
    end

    
    
    if type(data.migratedCompression) ~= "boolean" then return false end

    
    
    
    
    if type(data.levelData) == "table" and type(data.levelData.zones) == "table" then
        if data.levelData.zones[""] ~= nil then return false end
    end
    if type(data.levelData) == "table" and type(data.levelData.zoneOrder) ~= "number" then return false end

    
    
    
    if type(db.global) ~= "table" or type(db.global.pb) ~= "table" then return false end
    if type(db.global.ghostRuns) ~= "table" then return false end
    if type(db.profile) ~= "table" or type(db.profile.ghostRace) ~= "table" then return false end
    if db.global[self.LEGACY_PB_LEVEL] ~= nil then return false end
    local raw = _G["XToLevelFDB"]
    if type(raw) == "table" and raw[self.LEGACY_PB_CUMULATIVE] ~= nil then return false end

    return true
end

function XToLevel.Config:Verify(mode)
    if type(mode) == "table" then
        local target = mode
        self:Repair(target)
        return true
    end

    if mode ~= "runtime" then
        self:MigrateLegacyStorage()
    end

    
    
    
    
    local db = XToLevel.db
    if mode == "runtime"
        and type(db) == "table"
        and type(db.char) == "table"
        and type(db.char.data) == "table"
        and db.char.data.verifiedVersion == self.SCHEMA_VERSION
        and self:IsSchemaValid() then
        return false
    end

    self:Repair()

    if type(db) == "table" and type(db.char) == "table" and type(db.char.data) == "table" then
        db.char.data.verifiedVersion = self.SCHEMA_VERSION
    end
    return true
end

local function repairBuffReminder(p)
    if type(p) ~= "table" then return end
    if type(p.buffReminder) ~= "table" then p.buffReminder = {} end
    local br = p.buffReminder
    if type(br.enabled) ~= "boolean" then br.enabled = true end
    if type(br.food) ~= "boolean" then br.food = true end
    if type(br.sleepingBag) ~= "boolean" then br.sleepingBag = true end
    if type(br.sleepingBagMinStacks) ~= "number" or br.sleepingBagMinStacks < 1 or br.sleepingBagMinStacks > 3 then
        br.sleepingBagMinStacks = 3
    end
    if type(br.checkCooldown) ~= "boolean" then br.checkCooldown = true end
    if type(br.showBadges) ~= "boolean" then br.showBadges = true end
    if type(br.showTooltip) ~= "boolean" then br.showTooltip = true end
    if type(br.disableInBattlegrounds) ~= "boolean" then br.disableInBattlegrounds = true end
    if type(br.disableInInstances) ~= "boolean" then br.disableInInstances = false end
    if type(br.chatAlert) ~= "boolean" then br.chatAlert = false end
    if type(br.soundAlert) ~= "boolean" then br.soundAlert = false end
    if type(br.throttleMinutes) ~= "number" or br.throttleMinutes < 1 or br.throttleMinutes > 30 then
        br.throttleMinutes = 5
    end
end

function XToLevel.Config:Repair(target)
    if type(target) == "table" then
        local p = target.profile or target
        if type(p) == "table" then
            repairBuffReminder(p)
            if type(p.messages) ~= "table" then p.messages = {} end
            if type(p.messages.restedExhaustedChat) ~= "boolean" then p.messages.restedExhaustedChat = false end
            if type(p.messages.restedExhaustedFloating) ~= "boolean" then p.messages.restedExhaustedFloating = false end
            if type(p.messages.restedExhaustedSound) ~= "boolean" then p.messages.restedExhaustedSound = false end
            if type(p.messages.colors) ~= "table" then p.messages.colors = {} end
            if type(p.messages.colors.restedExhausted) ~= "table" then p.messages.colors.restedExhausted = { 0.5, 0.75, 1.0, 1.0 } end
            if type(p.tooltip) ~= "table" then p.tooltip = {} end
            if type(p.tooltip.showRestedExhaustion) ~= "boolean" then p.tooltip.showRestedExhaustion = true end
            if type(p.ghostRace) ~= "table" then
                p.ghostRace = {
                    enabled = true,
                    mode = "level",
                    dockMode = "docked",
                    detachedPos = nil,
                    detachedWidth = 220,
                    scale = 1.0,
                    thickness = 10,
                    spacing = 2,
                    showLabels = true,
                    deltaFormat = "both",
                    showPlayerMarker = true,
                    showEventTicks = true,
                    activeGhosts = {},
                }
            else
                local gr = p.ghostRace
                if gr.enabled == nil then gr.enabled = true end
                if gr.mode ~= "level" and gr.mode ~= "cumulative" then gr.mode = "level" end
                if gr.dockMode ~= "docked" and gr.dockMode ~= "detached" then gr.dockMode = "docked" end
                if type(gr.detachedWidth) ~= "number" then gr.detachedWidth = 220 end
                if type(gr.scale) ~= "number" then gr.scale = 1.0 end
                if type(gr.thickness) ~= "number" then gr.thickness = 10 end
                if type(gr.spacing) ~= "number" then gr.spacing = 2 end
                if gr.showLabels == nil then gr.showLabels = true end
                if gr.deltaFormat ~= "both" and gr.deltaFormat ~= "xp" and gr.deltaFormat ~= "time" then gr.deltaFormat = "both" end
                if gr.showPlayerMarker == nil then gr.showPlayerMarker = true end
                if gr.showEventTicks == nil then gr.showEventTicks = true end
                if type(gr.activeGhosts) ~= "table" then gr.activeGhosts = {} end
            end
        end
        local c = target.char
        if type(c) == "table" then
            if type(c.ghostRace) ~= "table" then
                c.ghostRace = { activeGhosts = {} }
            elseif type(c.ghostRace.activeGhosts) ~= "table" then
                local pActive = p and p.ghostRace and p.ghostRace.activeGhosts
                if type(pActive) == "table" and #pActive > 0 then
                    local t = {}
                    for _, id in ipairs(pActive) do t[#t + 1] = id end
                    c.ghostRace.activeGhosts = t
                else
                    c.ghostRace.activeGhosts = {}
                end
            end
        end
        if not target.char and not target.global and target ~= XToLevel.db then
            return true
        end
    end

    
    
    
    if type(XToLevel.db) ~= "table" then return false end

    if type(XToLevel.db.profile) ~= "table" then XToLevel.db.profile = {} end
    if type(XToLevel.db.profile.general) ~= "table" then XToLevel.db.profile.general = {} end
    if type(XToLevel.db.profile.messages) ~= "table" then XToLevel.db.profile.messages = {} end
    if type(XToLevel.db.profile.tooltip) ~= "table" then XToLevel.db.profile.tooltip = {} end
    if type(XToLevel.db.profile.averageDisplay) ~= "table" then XToLevel.db.profile.averageDisplay = {} end
    if type(XToLevel.db.profile.ldb) ~= "table" then XToLevel.db.profile.ldb = {} end
    if type(XToLevel.db.profile.timer) ~= "table" then XToLevel.db.profile.timer = {} end
    if type(XToLevel.db.profile.timer.mode) ~= "number" or XToLevel.db.profile.timer.mode < 1 or XToLevel.db.profile.timer.mode > 4 then
        XToLevel.db.profile.timer.mode = 4
    end
    if type(XToLevel.db.profile.timer.movingAverageWindow) ~= "number" then XToLevel.db.profile.timer.movingAverageWindow = 5 end
    if type(XToLevel.db.profile.timer.activityPollingInterval) ~= "number" then XToLevel.db.profile.timer.activityPollingInterval = 3 end
    if type(XToLevel.db.profile.timer.smoothingMethod) ~= "number" or XToLevel.db.profile.timer.smoothingMethod < 1 or XToLevel.db.profile.timer.smoothingMethod > 5 then XToLevel.db.profile.timer.smoothingMethod = 2 end
    if type(XToLevel.db.profile.timer.separateSmoothing) ~= "boolean" then XToLevel.db.profile.timer.separateSmoothing = true end
    if type(XToLevel.db.profile.timer.killSmoothingMethod) ~= "number" or XToLevel.db.profile.timer.killSmoothingMethod < 1 or XToLevel.db.profile.timer.killSmoothingMethod > 4 then XToLevel.db.profile.timer.killSmoothingMethod = 2 end
    if type(XToLevel.db.profile.timer.killMovingAverageWindow) ~= "number" or XToLevel.db.profile.timer.killMovingAverageWindow < 1 or XToLevel.db.profile.timer.killMovingAverageWindow > 20 then XToLevel.db.profile.timer.killMovingAverageWindow = 5 end
    if type(XToLevel.db.profile.timer.questSmoothingMethod) ~= "number" or XToLevel.db.profile.timer.questSmoothingMethod < 1 or XToLevel.db.profile.timer.questSmoothingMethod > 2 then XToLevel.db.profile.timer.questSmoothingMethod = 1 end
    if type(XToLevel.db.profile.timer.questMovingAverageWindow) ~= "number" or XToLevel.db.profile.timer.questMovingAverageWindow < 5 or XToLevel.db.profile.timer.questMovingAverageWindow > 60 then XToLevel.db.profile.timer.questMovingAverageWindow = 20 end
    if type(XToLevel.db.profile.timer.seedPriorLevelQuestPace) ~= "boolean" then XToLevel.db.profile.timer.seedPriorLevelQuestPace = true end
    if type(XToLevel.db.profile.timer.sessionDataTimeout) ~= "number" then XToLevel.db.profile.timer.sessionDataTimeout = 5.0 end
    if type(XToLevel.db.char) ~= "table" then XToLevel.db.char = {} end
    if type(XToLevel.db.char.data) ~= "table" then XToLevel.db.char.data = {} end
    if type(XToLevel.db.char.data.timer) ~= "table" then XToLevel.db.char.data.timer = {} end
    if type(XToLevel.db.char.data.questList) ~= "table" then XToLevel.db.char.data.questList = {} end
    if type(XToLevel.db.char.data.bgList) ~= "table" then XToLevel.db.char.data.bgList = {} end
    if type(XToLevel.db.char.data.dungeonList) ~= "table" then XToLevel.db.char.data.dungeonList = {} end
    if type(XToLevel.db.char.data.killList) ~= "table" then XToLevel.db.char.data.killList = {} end
    if type(XToLevel.db.char.data.petBattleList) ~= "table" then XToLevel.db.char.data.petBattleList = {} end
    if type(XToLevel.db.char.data.gathering) ~= "table" then XToLevel.db.char.data.gathering = {} end
    if type(XToLevel.db.char.data.digs) ~= "table" then XToLevel.db.char.data.digs = {} end
    if type(XToLevel.db.char.data.npcXP) ~= "table" then XToLevel.db.char.data.npcXP = {} end
    if type(XToLevel.db.char.data.total) ~= "table" then
        XToLevel.db.char.data.total = {
            startedRecording = time(),
            mobKills = 0,
            dungeonKills = 0,
            pvpKills = 0,
            quests = 0,
            objectives = 0
        }
    end
    if type(XToLevel.db.char.data.levelHistory) ~= "table" then XToLevel.db.char.data.levelHistory = {} end
    if type(XToLevel.db.char.data.levelStartTimestamp) ~= "number" then XToLevel.db.char.data.levelStartTimestamp = time() end
    if not XToLevel.db.global then XToLevel.db.global = {} end
    if type(XToLevel.db.global.pb) ~= "table" then XToLevel.db.global.pb = {} end
    
    
    
    self:MigratePersonalBests()
    self:RepairPersonalBests()
    if type(XToLevel.db.global.dict) ~= "table" then XToLevel.db.global.dict = {} end
    if type(XToLevel.db.global.ghostRuns) ~= "table" then XToLevel.db.global.ghostRuns = {} end
    if type(XToLevel.db.profile.general.xpRateModifier) ~= "number" or XToLevel.db.profile.general.xpRateModifier <= 0 then XToLevel.db.profile.general.xpRateModifier = 1.0 end
    if type(XToLevel.db.profile.general.showNpcEfficiency) ~= "boolean" then
        XToLevel.db.profile.general.showNpcEfficiency = true
    end
    if type(XToLevel.db.profile.general.donorIntegrations) ~= "table" then
        XToLevel.db.profile.general.donorIntegrations = {
            AutoBiographer = false,
            JourneyTracker = false,
            RoadToSixty = false,
        }
    else
        local di = XToLevel.db.profile.general.donorIntegrations
        if di.AutoBiographer == nil then di.AutoBiographer = false end
        if di.JourneyTracker == nil then di.JourneyTracker = false end
        if di.RoadToSixty == nil then di.RoadToSixty = false end
    end
    if type(XToLevel.db.profile.visualizer) ~= "table" then XToLevel.db.profile.visualizer = {} end
    if type(XToLevel.db.profile.visualizer.fontSize) ~= "number" then XToLevel.db.profile.visualizer.fontSize = 2 end
    if type(XToLevel.db.profile.deathMarks) ~= "table" then XToLevel.db.profile.deathMarks = {} end
    local dm = XToLevel.db.profile.deathMarks
    if dm.enabled == nil then dm.enabled = true end
    if dm.showAllCharacters == nil then dm.showAllCharacters = true end
    if type(dm.visibility) ~= "number" or dm.visibility < 1 or dm.visibility > 4 then dm.visibility = 4 end
    
    
    
    
    if dm.hideOnMaxLevel == nil then dm.hideOnMaxLevel = false end
    if type(dm.hideOnMaxLevel) ~= "boolean" then dm.hideOnMaxLevel = false end
    if type(dm.dotSize) ~= "number" or dm.dotSize < 10 then dm.dotSize = 16 end
    if type(dm.dotAlpha) ~= "number" or dm.dotAlpha < 0.3 then dm.dotAlpha = 0.85 end
    if dm.proximityAlert == nil then dm.proximityAlert = true end
    if type(dm.proximityRadius) ~= "number" then dm.proximityRadius = 40 end
    if dm.alertChat == nil then dm.alertChat = true end
    if dm.alertScreen == nil then dm.alertScreen = true end
    if dm.alertSound == nil then dm.alertSound = true end
    if type(dm.soundChoice) ~= "number" then dm.soundChoice = 1 end
    if type(dm.excludedZones) ~= "table" then dm.excludedZones = {} end
    if type(dm.ignoredDeathSpots) ~= "table" then dm.ignoredDeathSpots = {} end
    if type(dm.bannedDeathSpots) ~= "table" then dm.bannedDeathSpots = {} end
    if type(dm.removedDeathSpots) ~= "table" then dm.removedDeathSpots = {} end
    if type(XToLevel.db.profile.ghostRace) ~= "table" then
        XToLevel.db.profile.ghostRace = {
            enabled = true,
            mode = "level",
            dockMode = "docked",
            detachedPos = nil,
            detachedWidth = 220,
            scale = 1.0,
            thickness = 10,
            spacing = 2,
            showLabels = true,
            deltaFormat = "both",
            showPlayerMarker = true,
            showEventTicks = true,
            activeGhosts = {},
        }
    else
        local gr = XToLevel.db.profile.ghostRace
        if gr.enabled == nil then gr.enabled = true end
        if gr.mode ~= "level" and gr.mode ~= "cumulative" then gr.mode = "level" end
        if gr.dockMode ~= "docked" and gr.dockMode ~= "detached" then gr.dockMode = "docked" end
        if gr.detachedOrientation ~= nil and gr.detachedOrientation ~= "h" and gr.detachedOrientation ~= "v" then gr.detachedOrientation = nil end
        if type(gr.detachedWidth) ~= "number" then gr.detachedWidth = 220 end
        if type(gr.scale) ~= "number" then gr.scale = 1.0 end
        if type(gr.thickness) ~= "number" then gr.thickness = 10 end
        if type(gr.spacing) ~= "number" then gr.spacing = 2 end
        if gr.showLabels == nil then gr.showLabels = true end
        if gr.deltaFormat ~= "both" and gr.deltaFormat ~= "xp" and gr.deltaFormat ~= "time" then gr.deltaFormat = "both" end
        if gr.showPlayerMarker == nil then gr.showPlayerMarker = true end
        if gr.showEventTicks == nil then gr.showEventTicks = true end
        if type(gr.activeGhosts) ~= "table" then gr.activeGhosts = {} end
    end
    repairBuffReminder(XToLevel.db.profile)

    if type(XToLevel.db.char) == "table" then
        if type(XToLevel.db.char.ghostRace) ~= "table" then
            XToLevel.db.char.ghostRace = { activeGhosts = {} }
        elseif type(XToLevel.db.char.ghostRace.activeGhosts) ~= "table" then
            local pActive = XToLevel.db.profile and XToLevel.db.profile.ghostRace and XToLevel.db.profile.ghostRace.activeGhosts
            if type(pActive) == "table" and #pActive > 0 then
                local t = {}
                for _, id in ipairs(pActive) do t[#t + 1] = id end
                XToLevel.db.char.ghostRace.activeGhosts = t
            else
                XToLevel.db.char.ghostRace.activeGhosts = {}
            end
        end
    end

    
    
    
    
    
    
    
    
    
    
    
    local function repairZoneTable(zones)
        if type(zones) ~= "table" then return end
        local blank = zones[""]
        if blank == nil then return end
        zones[""] = nil

        if type(blank) ~= "table" then
            zones["Unknown"] = zones["Unknown"] or { time = 0, xp = 0, deaths = 0 }
            return
        end

        local target = zones["Unknown"]
        if type(target) ~= "table" then
            zones["Unknown"] = blank
            return
        end

        
        target.time   = (target.time   or 0) + (blank.time   or 0)
        target.xp     = (target.xp     or 0) + (blank.xp     or 0)
        target.deaths = (target.deaths or 0) + (blank.deaths or 0)
        
        
        if type(blank.firstSeen) == "number" then
            if type(target.firstSeen) ~= "number" or blank.firstSeen < target.firstSeen then
                target.firstSeen = blank.firstSeen
            end
        end
    end

    
    
    local function repairAllZoneTables(data)
        if type(data) ~= "table" then return end
        if type(data.levelData) == "table" then
            repairZoneTable(data.levelData.zones)
            if type(data.levelData.zoneOrder) ~= "number" then
                local maxOrder = 0
                for _, z in pairs(data.levelData.zones or {}) do
                    if type(z) == "table" and type(z.order) == "number" and z.order > maxOrder then
                        maxOrder = z.order
                    end
                end
                data.levelData.zoneOrder = maxOrder
            end
        end
        if type(data.levelHistory) == "table" then
            for _, lvl in pairs(data.levelHistory) do
                if type(lvl) == "table" then repairZoneTable(lvl.zones) end
            end
        end
    end

    local activeFullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player"))
    if not activeFullName or activeFullName == "" or activeFullName == "Unknown" or activeFullName == "Unknown Being" then
        activeFullName = (UnitName and UnitName("player")) or "Unknown"
    end
    local activeNameNorm = self:NormalizeCharName(activeFullName)

    
    local svChar = (_G["XToLevelFDB"] and _G["XToLevelFDB"].char)
    if svChar and type(svChar) == "table" then
        
        
        
        
        if type(self.RecoverSplitLevelHistories) == "function" then
            pcall(function() self:RecoverSplitLevelHistories() end)
        end

        local initialCharKey = (XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)

        
        
        
        
        
        
        
        
        
        
        
        
        local primaryKey, resolvedEntry = self:ResolveStableCharKey(svChar, activeFullName)
        if not primaryKey then
            
            primaryKey = initialCharKey
        end

        if primaryKey and activeFullName and activeFullName ~= "Unknown" and activeFullName ~= "Unknown Being" then
            
            
            
            
            local currentTarget = svChar[primaryKey] or resolvedEntry
            if not currentTarget then
                
                
                
                
                
                
                local live = XToLevel.db and XToLevel.db.char
                if live then
                    
                    
                    local liveIsMine = self:ProfileBelongsToName(live, activeFullName)
                    local liveHasNoName = not self:NormalizeCharName(live.info and live.info.name)
                    if liveIsMine or liveHasNoName then currentTarget = live end
                end
            end
            if not currentTarget then currentTarget = {} end
            svChar[primaryKey] = currentTarget

            
            
            
            
            
            
            if XToLevel.db then
                if not XToLevel.db.keys then XToLevel.db.keys = {} end
                XToLevel.db.keys.char = primaryKey
                rawset(XToLevel.db, "char", currentTarget)
            end

            
            if initialCharKey and initialCharKey ~= primaryKey and svChar[initialCharKey] and svChar[initialCharKey] ~= currentTarget then
                local initEntry = svChar[initialCharKey]
                local initLH = initEntry.data and initEntry.data.levelHistory
                local initHasLH = type(initLH) == "table" and next(initLH) ~= nil
                local initInfo = initEntry.info
                local initHasInfo = type(initInfo) == "table" and initInfo.name and initInfo.name ~= "" and initInfo.name ~= "Unknown"
                if not initHasLH and not initHasInfo then
                    svChar[initialCharKey] = nil
                    if _G["XToLevelFDB"].profileKeys and _G["XToLevelFDB"].profileKeys[initialCharKey] then
                        _G["XToLevelFDB"].profileKeys[initialCharKey] = nil
                    end
                end
            end
            if currentTarget then
                if not currentTarget.data then currentTarget.data = {} end
                currentTarget.data.levelHistory = currentTarget.data.levelHistory or {}
                if type(currentTarget.data.questList) ~= "table" then currentTarget.data.questList = {} end
                if type(currentTarget.data.bgList) ~= "table" then currentTarget.data.bgList = {} end
                if type(currentTarget.data.dungeonList) ~= "table" then currentTarget.data.dungeonList = {} end
                if type(currentTarget.data.killList) ~= "table" then currentTarget.data.killList = {} end
                if type(currentTarget.data.petBattleList) ~= "table" then currentTarget.data.petBattleList = {} end
                if type(currentTarget.data.gathering) ~= "table" then currentTarget.data.gathering = {} end
                if type(currentTarget.data.digs) ~= "table" then currentTarget.data.digs = {} end
                if type(currentTarget.data.npcXP) ~= "table" then currentTarget.data.npcXP = {} end
                if type(currentTarget.data.total) ~= "table" then
                    currentTarget.data.total = {
                        startedRecording = time(),
                        mobKills = 0,
                        dungeonKills = 0,
                        pvpKills = 0,
                        quests = 0,
                        objectives = 0
                    }
                end
                if type(currentTarget.data.timer) ~= "table" then
                    currentTarget.data.timer = {
                        start = time(),
                        total = 0,
                        lastUpdated = time(),
                        activeSnapshots = {},
                        activeEvents = {}
                    }
                end

                
                repairAllZoneTables(currentTarget.data)
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                local function donorBelongsToActive(donorKey, donorEntry)
                    local donorName = self:SplitLegacyCharKey(donorKey)
                    local donorNorm = self:NormalizeCharName(donorName)
                    if donorNorm and donorNorm == activeNameNorm then return true end

                    
                    local infoName = donorEntry and donorEntry.info and donorEntry.info.name
                    local infoNorm = self:NormalizeCharName(infoName)
                    if infoNorm and infoNorm == activeNameNorm then return true end

                    
                    
                    if activeFullName and activeFullName:find("%s") then
                        local firstName = activeFullName:match("^(%S+)")
                        local firstNorm = self:NormalizeCharName(firstName)
                        if firstNorm and donorNorm == firstNorm then
                            
                            if not infoNorm or infoNorm == firstNorm or infoNorm == activeNameNorm then
                                return true
                            end
                        end
                    end

                    return false
                end

                for k, entry in pairs(svChar) do
                    if k ~= primaryKey and entry and type(entry) == "table" then
                        local isMatch = donorBelongsToActive(k, entry)

                        if isMatch then
                            
                            if entry.data and entry.data.levelHistory then
                                for lvlNum, lvlData in pairs(entry.data.levelHistory) do
                                    if not currentTarget.data.levelHistory[lvlNum] then
                                        currentTarget.data.levelHistory[lvlNum] = lvlData
                                    end
                                end
                            end
                            
                            if entry.data and entry.data.levelData then
                                local eLD = entry.data.levelData
                                if not currentTarget.data.levelData then
                                    currentTarget.data.levelData = eLD
                                else
                                    local cLD = currentTarget.data.levelData
                                    if type(eLD.deaths) == "table" then
                                        cLD.deaths = cLD.deaths or {}
                                        for _, d in ipairs(eLD.deaths) do
                                            local isDuplicate = false
                                            for _, existingD in ipairs(cLD.deaths) do
                                                if (d.timestamp and existingD.timestamp and math.abs(d.timestamp - existingD.timestamp) < 2)
                                                    or (d.t and existingD.t and d.t == existingD.t and d.killerName == existingD.killerName) then
                                                    isDuplicate = true
                                                    break
                                                end
                                            end
                                            if not isDuplicate then
                                                table.insert(cLD.deaths, d)
                                            end
                                        end
                                    end
                                    if (cLD.killsXP or 0) == 0 and (eLD.killsXP or 0) > 0 then cLD.killsXP = eLD.killsXP end
                                    if (cLD.questsXP or 0) == 0 and (eLD.questsXP or 0) > 0 then cLD.questsXP = eLD.questsXP end
                                    if (cLD.partyXP or 0) == 0 and (eLD.partyXP or 0) > 0 then cLD.partyXP = eLD.partyXP end
                                    if (cLD.soloXP or 0) == 0 and (eLD.soloXP or 0) > 0 then cLD.soloXP = eLD.soloXP end
                                    if (cLD.soloTime or 0) == 0 and (eLD.soloTime or 0) > 0 then cLD.soloTime = eLD.soloTime end
                                    if (cLD.partyTime or 0) == 0 and (eLD.partyTime or 0) > 0 then cLD.partyTime = eLD.partyTime end
                                    if (cLD.totalQuests or 0) == 0 and (eLD.totalQuests or 0) > 0 then cLD.totalQuests = eLD.totalQuests end
                                    if type(eLD.groupTime) == "table" then
                                        if type(cLD.groupTime) ~= "table" then cLD.groupTime = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 } end
                                        for s = 1, 5 do
                                            if (cLD.groupTime[s] or 0) == 0 and (eLD.groupTime[s] or 0) > 0 then
                                                cLD.groupTime[s] = eLD.groupTime[s]
                                            end
                                        end
                                    end
                                    if type(eLD.groupXP) == "table" then
                                        if type(cLD.groupXP) ~= "table" then cLD.groupXP = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 } end
                                        for s = 1, 5 do
                                            if (cLD.groupXP[s] or 0) == 0 and (eLD.groupXP[s] or 0) > 0 then
                                                cLD.groupXP[s] = eLD.groupXP[s]
                                            end
                                        end
                                    end
                                    if type(eLD.zones) == "table" then
                                        cLD.zones = cLD.zones or {}
                                        for zName, zData in pairs(eLD.zones) do
                                            if not cLD.zones[zName] then
                                                cLD.zones[zName] = zData
                                            else
                                                cLD.zones[zName].time = (cLD.zones[zName].time or 0) + (zData.time or 0)
                                                cLD.zones[zName].xp = (cLD.zones[zName].xp or 0) + (zData.xp or 0)
                                            end
                                        end
                                    end
                                end
                            end
                            
                            if type(entry.data and entry.data.questList) == "table" and #entry.data.questList > 0 then
                                if #currentTarget.data.questList == 0 then
                                    currentTarget.data.questList = entry.data.questList
                                end
                            end
                            if type(entry.data and entry.data.killList) == "table" and #entry.data.killList > 0 then
                                if #currentTarget.data.killList == 0 then
                                    currentTarget.data.killList = entry.data.killList
                                end
                            end
                            if (currentTarget.data.killAverage or 0) == 0 and (entry.data and entry.data.killAverage or 0) > 0 then
                                currentTarget.data.killAverage = entry.data.killAverage
                            end
                            if (currentTarget.data.questAverage or 0) == 0 and (entry.data and entry.data.questAverage or 0) > 0 then
                                currentTarget.data.questAverage = entry.data.questAverage
                            end
                            
                            if entry.info and type(entry.info) == "table" then
                                currentTarget.info = currentTarget.info or {}
                                for infK, infV in pairs(entry.info) do
                                    if currentTarget.info[infK] == nil or currentTarget.info[infK] == "" or currentTarget.info[infK] == "Unknown" then
                                        currentTarget.info[infK] = infV
                                    end
                                end
                            end

                            
                            
                            
                            
                            
                            
                            
                            
                            local safeToDelete = true
                            local donorLH = entry.data and entry.data.levelHistory
                            if type(donorLH) == "table" then
                                local targetLH = currentTarget.data.levelHistory
                                if type(targetLH) ~= "table" then safeToDelete = false end
                                if safeToDelete then
                                    for lvlNum in pairs(donorLH) do
                                        if targetLH[lvlNum] == nil then
                                            safeToDelete = false
                                            break
                                        end
                                    end
                                end
                            end

                            if safeToDelete then
                                svChar[k] = nil
                                if _G["XToLevelFDB"].profileKeys and _G["XToLevelFDB"].profileKeys[k] then
                                    _G["XToLevelFDB"].profileKeys[k] = nil
                                end
                            end
                        end
                    end
                end

                
                if XToLevel.db then
                    if XToLevel.db.keys then
                        XToLevel.db.keys.char = primaryKey
                    end
                    rawset(XToLevel.db, "char", currentTarget)
                end
                if _G["XToLevelFDB"] and _G["XToLevelFDB"].profileKeys then
                    _G["XToLevelFDB"].profileKeys[primaryKey] = _G["XToLevelFDB"].profileKeys[primaryKey] or "Default"
                end
            end
        end
    end

    if not XToLevel.db.profile.visualizer then XToLevel.db.profile.visualizer = {} end
    if type(XToLevel.db.profile.visualizer.hideEmptyCharacters) ~= "boolean" then
        XToLevel.db.profile.visualizer.hideEmptyCharacters = true
    end

    if not XToLevel.db.profile.averageDisplay then XToLevel.db.profile.averageDisplay = {} end
    if type(XToLevel.db.profile.averageDisplay.playerKillListLength) ~= "number" or XToLevel.db.profile.averageDisplay.playerKillListLength <= 0 then XToLevel.db.profile.averageDisplay.playerKillListLength = 10 end
    if type(XToLevel.db.profile.averageDisplay.petKillListLength) ~= "number" or XToLevel.db.profile.averageDisplay.petKillListLength <= 0 then XToLevel.db.profile.averageDisplay.petKillListLength = 10 end
    if type(XToLevel.db.profile.averageDisplay.showPetFrame) ~= "boolean" then XToLevel.db.profile.averageDisplay.showPetFrame = true end
    if type(XToLevel.db.profile.averageDisplay.petKills) ~= "boolean" then XToLevel.db.profile.averageDisplay.petKills = true end
    if type(XToLevel.db.profile.averageDisplay.petProgress) ~= "boolean" then XToLevel.db.profile.averageDisplay.petProgress = true end
    if type(XToLevel.db.profile.averageDisplay.scale) ~= "number" or XToLevel.db.profile.averageDisplay.scale < 0.5 or XToLevel.db.profile.averageDisplay.scale > 2.0 then
        XToLevel.db.profile.averageDisplay.scale = 1.0
    end
    if XToLevel.db.profile.averageDisplay.position ~= nil then
        if type(XToLevel.db.profile.averageDisplay.position) ~= "table" then
            XToLevel.db.profile.averageDisplay.position = nil
        else
            local pos = XToLevel.db.profile.averageDisplay.position
            if type(pos.point) ~= "string" or type(pos.relativePoint) ~= "string" or type(pos.x) ~= "number" or type(pos.y) ~= "number" then
                XToLevel.db.profile.averageDisplay.position = nil
            end
        end
    end
    if not XToLevel.db.profile.averageDisplay.xpBar or type(XToLevel.db.profile.averageDisplay.xpBar) ~= "table" then
        XToLevel.db.profile.averageDisplay.xpBar = {
            enabled = true,
            positionH = "above",
            positionV = "left",
            thickness = 8,
            showRegularXP = true,
            showRested = true,
            showQuest = true,
            showEmpty = true,
            showPB = true,
            showPBc = true,
            showPBSoloParty = true,
            showPBcSoloParty = true,
        }
    else
        local xb = XToLevel.db.profile.averageDisplay.xpBar
        if type(xb.enabled) ~= "boolean" then xb.enabled = true end
        if xb.positionH ~= "above" and xb.positionH ~= "below" then xb.positionH = "above" end
        if xb.positionV ~= "left" and xb.positionV ~= "right" then xb.positionV = "left" end
        if type(xb.thickness) ~= "number" or xb.thickness < 6 or xb.thickness > 24 then xb.thickness = 8 end
        if type(xb.showRegularXP) ~= "boolean" then xb.showRegularXP = true end
        if type(xb.showRested) ~= "boolean" then xb.showRested = true end
        if type(xb.showQuest) ~= "boolean" then xb.showQuest = true end
        if type(xb.showEmpty) ~= "boolean" then xb.showEmpty = true end
        if type(xb.showPB) ~= "boolean" then xb.showPB = true end
        if type(xb.showPBc) ~= "boolean" then xb.showPBc = true end
        if type(xb.showPBSoloParty) ~= "boolean" then xb.showPBSoloParty = true end
        if type(xb.showPBcSoloParty) ~= "boolean" then xb.showPBcSoloParty = true end
    end

    if not XToLevel.db.profile.ldb then XToLevel.db.profile.ldb = {} end
    if not XToLevel.db.profile.ldb.tooltip then XToLevel.db.profile.ldb.tooltip = {} end
    if type(XToLevel.db.profile.ldb.tooltip.showPetInfo) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showPetInfo = true end
    if type(XToLevel.db.profile.ldb.tooltip.showDetails) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showDetails = true end
    if type(XToLevel.db.profile.ldb.tooltip.showExperience) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showExperience = true end
    if type(XToLevel.db.profile.ldb.tooltip.showBGInfo) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showBGInfo = true end
    if type(XToLevel.db.profile.ldb.tooltip.showDungeonInfo) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showDungeonInfo = true end
    if type(XToLevel.db.profile.ldb.tooltip.showTimerInfo) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showTimerInfo = true end
    if type(XToLevel.db.profile.ldb.tooltip.showTotalTimePlayed) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showTotalTimePlayed = true end
    if type(XToLevel.db.profile.ldb.tooltip.showCombatTime) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showCombatTime = true end
    if type(XToLevel.db.profile.ldb.tooltip.showOocMovementTime) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showOocMovementTime = true end
    if type(XToLevel.db.profile.ldb.tooltip.showIdleTime) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showIdleTime = true end
    if type(XToLevel.db.profile.ldb.tooltip.showMovementTime) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showMovementTime = true end
    if type(XToLevel.db.profile.ldb.tooltip.showUnknownTime) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showUnknownTime = true end
    if type(XToLevel.db.profile.ldb.tooltip.showActivityEfficiency) ~= "boolean" then XToLevel.db.profile.ldb.tooltip.showActivityEfficiency = true end
    if type(XToLevel.db.profile.ldb.tooltip.colorProfile) ~= "string" then XToLevel.db.profile.ldb.tooltip.colorProfile = "Default" end
    if type(XToLevel.db.profile.ldb.tooltip.customColorProfiles) ~= "table" then XToLevel.db.profile.ldb.tooltip.customColorProfiles = {} end

    if not XToLevel.db.profile.messages then XToLevel.db.profile.messages = {} end
    if type(XToLevel.db.profile.messages.petFloating) ~= "boolean" then XToLevel.db.profile.messages.petFloating = true end
    if type(XToLevel.db.profile.messages.petChat) ~= "boolean" then XToLevel.db.profile.messages.petChat = false end
    if type(XToLevel.db.profile.messages.readyToDingPulse) ~= "boolean" then XToLevel.db.profile.messages.readyToDingPulse = true end
    if type(XToLevel.db.profile.messages.readyToDingFloating) ~= "boolean" then XToLevel.db.profile.messages.readyToDingFloating = false end
    if type(XToLevel.db.profile.messages.readyToDingChat) ~= "boolean" then XToLevel.db.profile.messages.readyToDingChat = false end
    if type(XToLevel.db.profile.messages.readyToDingSound) ~= "boolean" then XToLevel.db.profile.messages.readyToDingSound = false end
    if not XToLevel.db.profile.messages.colors then XToLevel.db.profile.messages.colors = {} end
    if type(XToLevel.db.profile.messages.colors.petKill) ~= "table" then XToLevel.db.profile.messages.colors.petKill = {0.72, 1, 0.71, 1} end
    if type(XToLevel.db.profile.messages.colors.readyToDing) ~= "table" then XToLevel.db.profile.messages.colors.readyToDing = {1.0, 0.82, 0.0, 1.0} end
    if type(XToLevel.db.profile.messages.restedExhaustedChat) ~= "boolean" then XToLevel.db.profile.messages.restedExhaustedChat = false end
    if type(XToLevel.db.profile.messages.restedExhaustedFloating) ~= "boolean" then XToLevel.db.profile.messages.restedExhaustedFloating = false end
    if type(XToLevel.db.profile.messages.restedExhaustedSound) ~= "boolean" then XToLevel.db.profile.messages.restedExhaustedSound = false end
    if type(XToLevel.db.profile.messages.colors.restedExhausted) ~= "table" then XToLevel.db.profile.messages.colors.restedExhausted = {0.5, 0.75, 1.0, 1.0} end
    if not XToLevel.db.profile.tooltip then XToLevel.db.profile.tooltip = {} end
    if type(XToLevel.db.profile.tooltip.showRestedExhaustion) ~= "boolean" then XToLevel.db.profile.tooltip.showRestedExhaustion = true end

    if not XToLevel.db.char.pet then XToLevel.db.char.pet = {} end
    if type(XToLevel.db.char.pet.killList) ~= "table" then XToLevel.db.char.pet.killList = {} end

    if type(XToLevel.db.char.data.timer.lastUpdated) ~= "number" or time() - XToLevel.db.char.data.timer.lastUpdated > (XToLevel.db.profile.timer.sessionDataTimeout * 60) or time() - XToLevel.db.char.data.timer.start <= 0 then
        XToLevel.db.char.data.timer.start = time();
        XToLevel.db.char.data.timer.total = 0;
        XToLevel.db.char.data.timer.lastUpdated = time();
        XToLevel.db.char.data.timer.paused = false;
        XToLevel.db.char.data.timer.timePlayed_accumulated = 0;
        XToLevel.db.char.data.timer.lastUnpausedTime = time();
        XToLevel.db.char.data.timer.combatTime_accumulated = 0;
        XToLevel.db.char.data.timer.movementTime_accumulated = 0;
        XToLevel.db.char.data.timer.oocMovementTime_accumulated = 0;
        XToLevel.db.char.data.timer.idleTime_accumulated = 0;
        XToLevel.db.char.data.timer.unknownTime_accumulated = 0;
        XToLevel.db.char.data.timer.gains = {};
        XToLevel.db.char.data.timer.smaBuckets = {};
        XToLevel.db.char.data.timer.ema = 0;
        XToLevel.db.char.data.timer.iema = 0;
        XToLevel.db.char.data.timer.macdFast = 0;
        XToLevel.db.char.data.timer.lastEmaUpdate = time();
        if XToLevel.Player and XToLevel.Player.ResetActivityCounters then
            XToLevel.Player:ResetActivityCounters("session")
        end
        if XToLevel.Player and XToLevel.Player.ResetAutoTimerState then
            XToLevel.Player:ResetAutoTimerState()
        end
        if XToLevel.Player then
            XToLevel.Player.lastIemaUpdate = nil
        end
    end
    
    if type(XToLevel.db.char.data.timer.paused) ~= "boolean" then XToLevel.db.char.data.timer.paused = false end
    if type(XToLevel.db.char.data.timer.timePlayed_accumulated) ~= "number" then XToLevel.db.char.data.timer.timePlayed_accumulated = 0 end
    if type(XToLevel.db.char.data.timer.lastUnpausedTime) ~= "number" then XToLevel.db.char.data.timer.lastUnpausedTime = time() end
    if type(XToLevel.db.char.data.timer.combatTime_accumulated) ~= "number" then XToLevel.db.char.data.timer.combatTime_accumulated = 0 end
    if type(XToLevel.db.char.data.timer.movementTime_accumulated) ~= "number" then XToLevel.db.char.data.timer.movementTime_accumulated = 0 end
    if type(XToLevel.db.char.data.timer.oocMovementTime_accumulated) ~= "number" then XToLevel.db.char.data.timer.oocMovementTime_accumulated = 0 end
    if type(XToLevel.db.char.data.timer.idleTime_accumulated) ~= "number" then XToLevel.db.char.data.timer.idleTime_accumulated = 0 end
    if type(XToLevel.db.char.data.timer.unknownTime_accumulated) ~= "number" then XToLevel.db.char.data.timer.unknownTime_accumulated = 0 end

    
    
    
    
    
    
    do
        local ld = XToLevel.db.char.data.levelData
        if type(ld) == "table" then
            if type(ld.combatTime) ~= "number" then ld.combatTime = 0 end
            if type(ld.movementTime) ~= "number" then ld.movementTime = 0 end
            if type(ld.oocMovementTime) ~= "number" then ld.oocMovementTime = 0 end
            if type(ld.idleTime) ~= "number" then ld.idleTime = 0 end
            if type(ld.unknownTime) ~= "number" then ld.unknownTime = 0 end
        end
    end

    if type(XToLevel.db.char.data.timer.lastActivity) ~= "number" then XToLevel.db.char.data.timer.lastActivity = time() end
    if type(XToLevel.db.char.data.timer.manuallyPaused) ~= "boolean" then XToLevel.db.char.data.timer.manuallyPaused = false end
    if type(XToLevel.db.char.data.timer.autoPaused) ~= "boolean" then XToLevel.db.char.data.timer.autoPaused = false end
    if type(XToLevel.db.char.data.timer.gains) ~= "table" then XToLevel.db.char.data.timer.gains = {} end
    if type(XToLevel.db.char.data.timer.activeSnapshots) ~= "table" then XToLevel.db.char.data.timer.activeSnapshots = {} end
    if type(XToLevel.db.char.data.timer.activeEvents) ~= "table" then XToLevel.db.char.data.timer.activeEvents = {} end
    if type(XToLevel.db.char.data.timer.smaBuckets) ~= "table" then XToLevel.db.char.data.timer.smaBuckets = {} end
    if type(XToLevel.db.char.data.timer.ema) ~= "number" then XToLevel.db.char.data.timer.ema = 0 end
    if type(XToLevel.db.char.data.timer.iema) ~= "number" then XToLevel.db.char.data.timer.iema = 0 end
    if type(XToLevel.db.char.data.timer.macdFast) ~= "number" then XToLevel.db.char.data.timer.macdFast = 0 end
    if type(XToLevel.db.char.data.timer.lastEmaUpdate) ~= "number" then XToLevel.db.char.data.timer.lastEmaUpdate = time() end
    
    if type(XToLevel.db.char.data.dungeonList) ~= "table" then XToLevel.db.char.data.dungeonList = {} end
    for index = 1, # XToLevel.db.char.data.dungeonList, 1 do
    	if not XToLevel.db.char.data.dungeonList[index].rested then
    		XToLevel.db.char.data.dungeonList[index].rested = 0
    	end
    end

    if type(XToLevel.db.char.data.npcXP) == "table" and (#XToLevel.db.char.data.npcXP > 0) and (type(XToLevel.db.char.data.npcXP[1]) ~= "table" or type(XToLevel.db.char.data.npcXP[1].name) ~= "string") then
        table.wipe(XToLevel.db.char.data.npcXP)
        XToLevel.db.char.data.npcXP = { }
    end

    
    if XToLevel.Lib and XToLevel.Lib.InitStringDictionary then
        XToLevel.Lib:InitStringDictionary()
    end
    if XToLevel.Lib and XToLevel.Lib.MigrateAllLegacyLevels then
        XToLevel.Lib:MigrateAllLegacyLevels()
    end

    
    
    if type(XToLevel.db.char.data.migratedCompression) ~= "boolean" then
        XToLevel.db.char.data.migratedCompression = true
    end

    
    
    
    
    
    repairAllZoneTables(XToLevel.db.char.data)
end
