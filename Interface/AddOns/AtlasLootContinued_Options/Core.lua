local _G = getfenv(0)
local LibStub = _G.LibStub

local AtlasLoot = _G.AtlasLoot
local Options = {}
local AL = AtlasLoot.Locales

AtlasLoot.Options = Options
local db = AtlasLoot.db
local globalDb = AtlasLoot.dbGlobal

local AceGUI = LibStub("AceGUI-3.0")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceDBOptions = LibStub("AceDBOptions-3.0")
local AceConfigRegistry = LibStub("AceConfigRegistry-3.0")

Options.orderNumber = 0

-- The AceConfigDialog window (the classic style). The Atlas Nav style has its own window, SettingsNav.lua.
function Options.ShowClassic()
	AceConfigDialog:Open("AtlasLoot")
end

local warnedMissingNav

function Options:Show()
	local nav = Options.Nav
	if nav and nav:IsEnabled() and nav:Show() then return end
	if not nav and not warnedMissingNav and AtlasLoot.GUI.Nav and AtlasLoot.GUI.Nav.GetStyle() == "nav" then
		-- SettingsNav.lua is listed in the TOC, but the game only reads the file list of a TOC when it starts
		warnedMissingNav = true
		AtlasLoot:Print("The Atlas Nav settings window is not loaded yet, restart the game once (a UI reload is not enough). Opening the classic settings window.")
	end
	Options.ShowClassic()
end

function Options:Close()
	if Options.Nav then Options.Nav:Hide() end
	AceConfigDialog:Close("AtlasLoot")
end

function Options:NotifyChange()
	AceConfigRegistry:NotifyChange("AtlasLoot")
end

function Options:ShowAddon(addonName)
	local nav = Options.Nav
	if nav and nav:IsEnabled() and nav:Show({ "addons", addonName }) then return end
	AceConfigDialog:Open("AtlasLoot", nil, "addons", addonName)
end

-- https://www.wowace.com/projects/ace3/pages/ace-gui-3-0-widgets
-- https://www.wowace.com/projects/ace3/pages/ace-config-3-0-options-tables
Options.config = {
	type = "group",
	name = AL["AtlasLoot"],
	args = {
	},
}

AceConfig:RegisterOptionsTable("AtlasLoot", Options.config)
AceConfigDialog:SetDefaultSize("AtlasLoot", 810, 550)

-- Add profile on last position
Options.config.args.profiles = AceDBOptions:GetOptionsTable(AtlasLoot.dbRaw)
Options.config.args.profiles.order = -30