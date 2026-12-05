-- The settings of the Upgrades tab: how many levels ahead it looks, whether it lists items that are no upgrade, and the
-- weights of the profiles of the player's class (what a point of agility, a percent of crit, ... is worth to the search).
-- The Upgrades module is loaded when this window is, so that its profiles are known; see Upgrades.lua for what a weight is.
local _G = getfenv(0)

local AtlasLoot = _G.AtlasLoot
local Options = AtlasLoot.Options
local AL = AtlasLoot.Locales

local format = _G.string.format
local tostring = _G.tostring

local Upgrades = AtlasLoot.Upgrades
if not Upgrades and AtlasLoot.Loader then
	AtlasLoot.Loader:LoadModule("AtlasLootContinued_Upgrades")
	Upgrades = AtlasLoot.Upgrades
end
-- the module could not be loaded (in combat, or switched off): no page
if not Upgrades or not Upgrades.GetWeightList then return end

local function Number(value)
	local text = format("%.3f", value)
	text = text:gsub("0+$", ""):gsub("%.$", "")
	return text
end

-- the sliders of one profile
local function ProfileOptions(profile)
	local args = {
		info = {
			order = 1,
			type = "description",
			name = AL["A weight says how much one point of a stat is worth next to one point of attack power or spell power, which is 1. Percentages (crit, hit, haste, ...) are worth that much per 1%. The search lists the items that beat what you wear by these weights."],
			width = "full",
		},
		reset = {
			order = 2,
			type = "execute",
			name = AL["Reset to default"],
			desc = AL["Sets every weight of this profile back to the value that comes with the addon."],
			disabled = function() return not Upgrades:HasCustomWeights(profile.key) end,
			confirm = true,
			func = function() Upgrades:ResetWeights(profile.key) end,
		},
	}
	local current = Upgrades:GetProfile(profile.key)
	local list = Upgrades:GetWeightList(current)
	for i = 1, #list do
		local stat = list[i]
		args[stat.key] = {
			order = 10 + i,
			type = "range",
			name = stat.name,
			desc = format(AL["Default: %s"], Number(stat.default)),
			min = stat.min,
			max = stat.max,
			step = stat.step,
			width = "full",
			get = function()
				local weights = Upgrades:GetProfile(profile.key).weights
				return weights[stat.key] or 0
			end,
			set = function(_, value) Upgrades:SetWeight(profile.key, stat.key, value) end,
		}
	end
	return args
end

Options.orderNumber = Options.orderNumber + 1
local group = {
	type = "group",
	name = AL["Upgrades"],
	childGroups = "tab",
	order = Options.orderNumber,
	args = {
		levelAhead = {
			order = 1,
			type = "range",
			name = AL["Levels ahead"],
			desc = AL["How many levels above you an item may need."],
			min = 0,
			max = 10,
			step = 1,
			width = "full",
			get = function() return Upgrades:GetDb().levelAhead or 0 end,
			set = function(_, value)
				Upgrades:GetDb().levelAhead = value
				Upgrades:Refresh()
			end,
		},
		showAll = {
			order = 2,
			type = "toggle",
			name = AL["List items that are no upgrade as well."],
			width = "full",
			get = function() return Upgrades:GetDb().showAll and true or false end,
			set = function(_, value)
				Upgrades:GetDb().showAll = value and true or false
				Upgrades:Refresh()
			end,
		},
	},
}

local profiles = Upgrades:GetProfiles()
for i = 1, #profiles do
	local profile = profiles[i]
	group.args[profile.key] = {
		order = 10 + i,
		type = "group",
		name = profile.name,
		args = ProfileOptions(profile),
	}
end

-- The tabs only choose whose weights are edited, but they should open on the profile the player uses, not on the first one.
-- The Atlas Nav settings window asks for it when it draws the tabs for the first time (SettingsNav.lua, DrawGroup); the
-- AceConfigDialog window remembers its tab in a status table that is seeded here.
-- Choosing a tab also chooses that profile (Upgrades:ChooseProfile): the page and the dungeon lists follow it.
-- (AceConfig refuses fields it does not know on an option, so they sit in `arg`, which it leaves alone.)
group.arg = {
	defaultChild = function() return Upgrades:GetProfile().key end,
	onSelectChild = function(key) Upgrades:ChooseProfile(key) end,
}
local AceConfigDialog = _G.LibStub("AceConfigDialog-3.0")
local tabStatus = { selected = Upgrades:GetProfile().key }
AceConfigDialog:GetStatusTable("AtlasLoot", { "upgrades" }).groups = _G.setmetatable({}, {
	__index = tabStatus,
	__newindex = function(_, field, value)
		tabStatus[field] = value
		if field == "selected" then group.arg.onSelectChild(value) end
	end,
})

Options.config.args.upgrades = group
