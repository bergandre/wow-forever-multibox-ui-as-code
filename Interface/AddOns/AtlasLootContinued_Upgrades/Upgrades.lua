-- ----------------------------------------------------------------------------
-- The upgrade finder: for an equipment slot, which items of the loot tables are better than what the player wears.
--
-- The search itself knows nothing about frames (the section "The loot tables of the module" at the end shows its
-- result on the loot page of the main window). Its functions:
--
--   Upgrades:GetSlots()                 the slots that can be searched, in the order of the character sheet
--   Upgrades:GetProfiles()              the ways the player's class can be played (a profile is a set of stat weights)
--   Upgrades:GetWeightList(profile)     the stats of a profile the player can set a weight for, see "Settings of the weights"
--   Upgrades:SetWeight(key, stat, value) / ResetWeights(key)   the player's own weights of a profile of the class
--   Upgrades:GetEquipped(slotKey)       what is worn in the slot: { { inv, id, link, icon } }
--   Upgrades:NewJob(slotKey, options)   a search; options: profile, levelAhead, showAll, limit
--   Upgrades:NewInstanceJob(scope, options)   the same for every slot at once, over the items of one page of a loot module
--                                        (scope = { module, content, dif }); this is the "Upgrades for you" entry of a dungeon
--   Upgrades:Step(job, budgetMs)        one step of the search; returns job.state (see below), called every frame
--   Upgrades:GetSources(id)             where an item comes from: { { text, rate, detail } }, nearest first (detail: the rare NPC
--                                        or quest that text names instead of the group, for a World Blues or Quest Blues item, Forever)
--
-- How a search goes: the loot modules are loaded, their items are indexed (the index is the one of the Atlas Nav
-- search, GUI/NavSearch.lua, so it is made once and shared; the items a profession makes are in it too, and one that is
-- looted nowhere is offered only when it is not bound when picked up, since the player buys it from the crafter), every item is sorted by the slot it is worn in (the game
-- tells that without a server round trip: GetItemInfoInstant), and then the items of the slot are looked at one by
-- one: can the class use it (the class filter, the content phase, hands for weapons), is its required level within
-- reach, and what is it worth. The worth is the sum of its stats times the weights of the profile. What the game says
-- about the stats (GetItemStats) is used first; the "Equip:" lines the game does not report as stats (spell power,
-- healing, mana per 5 seconds and the percentages of Classic) are read from the item tooltip. An item the client has not
-- loaded yet is asked from the game and waited for, a few hundred at a time.
--
-- The weights are rough: they say what a stat is worth compared with the others, they do not come from a simulation, and
-- they ignore caps (hit, defense) and set bonuses. The result is a ranking to look at, not a verdict.
--
-- job.state is "loading" (modules), "indexing", "sorting" (items by slot), "evaluating", "done" or "failed" (job.error).
-- A search of an instance (job.scope) has no "sorting": the items of the page are all it looks at, and each is judged in the
-- slot (or slots: a one-handed weapon) it is worn in; the best gain of those counts.
-- ----------------------------------------------------------------------------
local addonname = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local Compat = AtlasLoot.Compat
local AL = AtlasLoot.Locales

local type, pairs, ipairs, pcall, tonumber, tostring, select, next = type, pairs, ipairs, pcall, tonumber, tostring, select, next
local tsort, tinsert = table.sort, table.insert
local sfind, smatch, sgsub = string.find, string.match, string.gsub
local mmax, mmin = math.max, math.min

local Upgrades = AtlasLoot.Addons:RegisterNewAddon("Upgrades")
AtlasLoot.Upgrades = Upgrades

-- The loot modules whose items are offered, in the order their sources are named.
local MODULES = {
	"AtlasLootContinued_DungeonsAndRaids",
	"AtlasLootContinued_PvP",
	"AtlasLootContinued_Factions",
	"AtlasLootContinued_Crafting",
	"AtlasLootContinued_Collections",
}

local INDEX_MS = 4 -- milliseconds per step spent on indexing and sorting
local EVAL_MS = 4 -- milliseconds per step spent on judging items
local MAX_PENDING = 300 -- items asked from the game and not answered yet
local RETRY_EVERY = 0.25 -- seconds between two looks at the items that are being loaded
local ITEM_TIMEOUT = 6 -- seconds until an item that the game does not answer is given up
local MODULE_TIMEOUT = 15 -- seconds until a module that does not load is given up
local DEFAULT_LIMIT = 100
local MAX_SOURCES = 3
local WORTHLESS_KEY = 999 -- ... and for a slot whose worn item is worth nothing to the profile (below an empty slot)
local EMPTY_SLOT_KEY = 1000 -- the ranking of an item for an empty slot in a search of an instance (above any gain in percent)

-- ----------------------------------------------------------------------------
-- Saved settings (per profile of the addon, created on first use)
-- ----------------------------------------------------------------------------
function Upgrades:GetDb()
	local addons = AtlasLoot.db and AtlasLoot.db.Addons
	if not addons then return { profile = {} } end
	if not addons.Upgrades then
		addons.Upgrades = { profile = {}, levelAhead = 0, showAll = false }
	end
	return addons.Upgrades
end

-- ----------------------------------------------------------------------------
-- Slots
-- ----------------------------------------------------------------------------
local function Loc(name, fallback)
	local value = _G[name]
	return type(value) == "string" and value or fallback
end

-- inv: the inventory slots of the character sheet; loc: the equip locations (INVTYPE_*) worn in it
local SLOTS = {
	{ key = "HEAD", name = Loc("HEADSLOT", "Head"), inv = { 1 }, loc = { "INVTYPE_HEAD" } },
	{ key = "NECK", name = Loc("NECKSLOT", "Neck"), inv = { 2 }, loc = { "INVTYPE_NECK" } },
	{ key = "SHOULDER", name = Loc("SHOULDERSLOT", "Shoulders"), inv = { 3 }, loc = { "INVTYPE_SHOULDER" } },
	{ key = "BACK", name = Loc("BACKSLOT", "Back"), inv = { 15 }, loc = { "INVTYPE_CLOAK" } },
	{ key = "CHEST", name = Loc("CHESTSLOT", "Chest"), inv = { 5 }, loc = { "INVTYPE_CHEST", "INVTYPE_ROBE" } },
	{ key = "WRIST", name = Loc("WRISTSLOT", "Wrist"), inv = { 9 }, loc = { "INVTYPE_WRIST" } },
	{ key = "HANDS", name = Loc("HANDSSLOT", "Hands"), inv = { 10 }, loc = { "INVTYPE_HAND" } },
	{ key = "WAIST", name = Loc("WAISTSLOT", "Waist"), inv = { 6 }, loc = { "INVTYPE_WAIST" } },
	{ key = "LEGS", name = Loc("LEGSSLOT", "Legs"), inv = { 7 }, loc = { "INVTYPE_LEGS" } },
	{ key = "FEET", name = Loc("FEETSLOT", "Feet"), inv = { 8 }, loc = { "INVTYPE_FEET" } },
	{ key = "FINGER", name = Loc("INVTYPE_FINGER", "Rings"), inv = { 11, 12 }, loc = { "INVTYPE_FINGER" } },
	{ key = "TRINKET", name = Loc("INVTYPE_TRINKET", "Trinkets"), inv = { 13, 14 }, loc = { "INVTYPE_TRINKET" } },
	{ key = "MAINHAND", name = Loc("MAINHANDSLOT", "Main Hand"), inv = { 16 }, loc = { "INVTYPE_WEAPON", "INVTYPE_WEAPONMAINHAND", "INVTYPE_2HWEAPON" } },
	{ key = "OFFHAND", name = Loc("SECONDARYHANDSLOT", "Off Hand"), inv = { 17 }, loc = { "INVTYPE_WEAPON", "INVTYPE_WEAPONOFFHAND", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE" } },
	{ key = "RANGED", name = Loc("RANGEDSLOT", "Ranged"), inv = { 18 }, loc = { "INVTYPE_RANGED", "INVTYPE_RANGEDRIGHT", "INVTYPE_THROWN", "INVTYPE_RELIC" } },
}
local SLOT_BY_KEY = {}
for i = 1, #SLOTS do SLOT_BY_KEY[SLOTS[i].key] = SLOTS[i] end
Upgrades.SLOTS = SLOTS

-- the slots an equip location can be worn in (a one-handed weapon in two)
local SLOT_BY_LOC = {}
for i = 1, #SLOTS do
	for n = 1, #SLOTS[i].loc do
		local loc = SLOTS[i].loc[n]
		SLOT_BY_LOC[loc] = SLOT_BY_LOC[loc] or {}
		SLOT_BY_LOC[loc][#SLOT_BY_LOC[loc] + 1] = SLOTS[i]
	end
end

-- The classes that can hold a one-handed weapon in the off hand (a talent or a trainer ability for some, which is not asked).
local DUAL_WIELD = { WARRIOR = true, ROGUE = true, HUNTER = true, SHAMAN = true, DEATHKNIGHT = true }

function Upgrades:GetSlots()
	return SLOTS
end

function Upgrades:GetSlot(key)
	return SLOT_BY_KEY[key]
end

-- ----------------------------------------------------------------------------
-- Stats
-- ----------------------------------------------------------------------------
-- what GetItemStats calls a stat -> the name used here. Ratings keep their own names: what a rating is worth depends on
-- the client (see RATING_PER_PERCENT), the percentages of Classic come from the tooltip.
local STAT_KEYS = {
	ITEM_MOD_STRENGTH_SHORT = "STR",
	ITEM_MOD_AGILITY_SHORT = "AGI",
	ITEM_MOD_STAMINA_SHORT = "STA",
	ITEM_MOD_INTELLECT_SHORT = "INT",
	ITEM_MOD_SPIRIT_SHORT = "SPI",
	ITEM_MOD_ATTACK_POWER_SHORT = "AP",
	ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "RAP",
	ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "FAP",
	ITEM_MOD_CRIT_RATING_SHORT = "CRIT_RATING",
	ITEM_MOD_CRIT_MELEE_RATING_SHORT = "CRIT_RATING",
	ITEM_MOD_CRIT_RANGED_RATING_SHORT = "CRIT_RATING",
	ITEM_MOD_CRIT_SPELL_RATING_SHORT = "CRIT_RATING",
	ITEM_MOD_HIT_RATING_SHORT = "HIT_RATING",
	ITEM_MOD_HIT_MELEE_RATING_SHORT = "HIT_RATING",
	ITEM_MOD_HIT_RANGED_RATING_SHORT = "HIT_RATING",
	ITEM_MOD_HIT_SPELL_RATING_SHORT = "HIT_RATING",
	ITEM_MOD_HASTE_RATING_SHORT = "HASTE_RATING",
	ITEM_MOD_HASTE_MELEE_RATING_SHORT = "HASTE_RATING",
	ITEM_MOD_HASTE_RANGED_RATING_SHORT = "HASTE_RATING",
	ITEM_MOD_HASTE_SPELL_RATING_SHORT = "HASTE_RATING",
	ITEM_MOD_EXPERTISE_RATING_SHORT = "EXP_RATING",
	ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = "ARP",
	ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "DEF_RATING",
	ITEM_MOD_DODGE_RATING_SHORT = "DODGE_RATING",
	ITEM_MOD_PARRY_RATING_SHORT = "PARRY_RATING",
	ITEM_MOD_BLOCK_RATING_SHORT = "BLOCK_RATING",
	ITEM_MOD_BLOCK_VALUE_SHORT = "BLOCKVAL",
	ITEM_MOD_RESILIENCE_RATING_SHORT = "RESIL",
	ITEM_MOD_SPELL_POWER_SHORT = "SP",
	ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "SD",
	ITEM_MOD_SPELL_HEALING_DONE_SHORT = "HEAL",
	ITEM_MOD_SPELL_PENETRATION_SHORT = "SPPEN",
	ITEM_MOD_MANA_REGENERATION_SHORT = "MP5",
	ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "DPS",
	RESISTANCE0_NAME = "ARMOR",
}

-- What the game does not report as a stat but writes on the item ("Equip: ..."), for the English client. Another
-- language gets the stats of GetItemStats only. A line counts for a name only when GetItemStats did not report it.
-- SP is damage and healing (what Wrath calls spell power), SD damage only, HEAL healing only.
local TOOLTIP_PATTERNS = {
	{ "SP", "Increases damage and healing done by magical spells and effects by up to (%d+)" },
	{ "SD", "Increases damage done by magical spells and effects by up to (%d+)" },
	{ "HEAL", "Increases healing done by spells and effects by up to (%d+)" },
	{ "MP5", "Restores (%d+) mana per 5 sec" },
	{ "AP", "Equip: %+(%d+) Attack Power%." },
	{ "AP", "Equip: Increases attack power by (%d+)%." },
	-- the main stats, for a client whose GetItemStats says nothing about an item (an item that is written on the tooltip only)
	{ "STR", "^%+(%d+) Strength" },
	{ "AGI", "^%+(%d+) Agility" },
	{ "STA", "^%+(%d+) Stamina" },
	{ "INT", "^%+(%d+) Intellect" },
	{ "SPI", "^%+(%d+) Spirit" },
	{ "RAP", "Equip: %+(%d+) Ranged Attack Power" },
	{ "CRIT_PCT", "chance to get a critical strike by (%d+)%%" },
	{ "SCRIT_PCT", "chance to get a critical strike with spells by (%d+)%%" },
	{ "HIT_PCT", "Improves your chance to hit by (%d+)%%" },
	{ "SHIT_PCT", "chance to hit with spells by (%d+)%%" },
	{ "DODGE_PCT", "chance to dodge an attack by (%d+)%%" },
	{ "PARRY_PCT", "chance to parry an attack by (%d+)%%" },
	{ "BLOCK_PCT", "chance to block attacks with your shield by (%d+)%%" },
	{ "BLOCKVAL", "Increases the block value of your shield by (%d+)" },
	{ "DEF_SKILL", "Increased Defense %+(%d+)" },
}

-- the percentage lines say "with spells", so the plain "critical strike by" pattern must not take a spell line
local function MatchTooltipLine(text)
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	for i = 1, #TOOLTIP_PATTERNS do
		local entry = TOOLTIP_PATTERNS[i]
		local value = smatch(text, entry[2])
		if value then
			if entry[1] == "CRIT_PCT" and sfind(text, "with spells", 1, true) then
				-- a spell line, taken by SCRIT_PCT
			elseif entry[1] == "HIT_PCT" and sfind(text, "with spells", 1, true) then
				-- same
			else
				return entry[1], tonumber(value)
			end
		end
	end
end

local scanTooltip
local SCAN_NAME = "AtlasLootUpgradesScanTooltip"
local function ScanTooltipLines(link, add, inv)
	if not scanTooltip then
		scanTooltip = _G.CreateFrame("GameTooltip", SCAN_NAME, nil, "GameTooltipTemplate")
	end
	scanTooltip:SetOwner(_G.UIParent, "ANCHOR_NONE")
	scanTooltip:ClearLines()
	-- a worn item is asked from the character sheet: that tooltip holds the stats of its random suffix whatever the link says
	if inv then scanTooltip:SetInventoryItem("player", inv) else scanTooltip:SetHyperlink(link) end
	for i = 2, scanTooltip:NumLines() do
		local fs = _G[SCAN_NAME.."TextLeft"..i]
		local text = fs and fs:GetText()
		if type(text) == "string" and not (Compat.issecretvalue and Compat.issecretvalue(text)) then
			add(text)
		end
	end
	scanTooltip:Hide()
end

-- The stats of an item as { NAME = value }, from the base item (no enchant, gems or random suffix, so that the item
-- worn and an item of a loot table are measured the same way).
local function ReadStats(id, wornLink, statsLink, inv)
	local raw = {}
	local link = wornLink or "item:"..id
	local stats = Compat.GetItemStats and Compat.GetItemStats(statsLink or link)
	if type(stats) == "table" then
		for stat, value in pairs(stats) do
			local name = STAT_KEYS[stat]
			if name and type(value) == "number" then raw[name] = (raw[name] or 0) + value end
		end
	end
	local found = {}
	pcall(ScanTooltipLines, link, function(text)
		local name, value = MatchTooltipLine(text)
		-- SP, SD and HEAL are each written once on an item; the other lines add up
		if name then found[name] = (found[name] or 0) + value end
	end, inv)
	for name, value in pairs(found) do
		if raw[name] == nil then raw[name] = value end
	end
	return raw
end
Upgrades.ReadStats = ReadStats

-- The rating points that are 1% (or one point of defense) at the level cap of the client. Classic has no ratings at all;
-- if World of Warcraft: Forever has them they are measured like the Burning Crusade ones.
local RATING_PER_PERCENT = {
	bc = { crit = 22.08, hit = 15.77, shit = 12.62, haste = 15.77, exp = 15.77, dodge = 18.92, parry = 23.65, block = 7.88, def = 2.37 },
	wrath = { crit = 45.91, hit = 32.79, shit = 26.23, haste = 32.79, exp = 32.79, dodge = 45.25, parry = 45.25, block = 16.39, def = 4.92 },
}

local function Conversion()
	return AtlasLoot.IS_WRATH and RATING_PER_PERCENT.wrath or RATING_PER_PERCENT.bc
end

-- the stats that are worth their value times a weight as they are
local PLAIN = { "STR", "AGI", "STA", "INT", "SPI", "AP", "RAP", "FAP", "BLOCKVAL", "SP", "SD", "HEAL", "SPPEN", "MP5", "ARMOR", "ARP", "RESIL" }

-- What an item is worth to a profile: its stats times the weights. kind says whether crit and hit are those of
-- melee and ranged attacks or of spells; slotKey whether the damage per second is that of a weapon or of a ranged weapon.
local function Score(raw, profile, slotKey)
	local w, conv = profile.weights, Conversion()
	local spell = profile.kind == "spell"
	local score = 0
	for i = 1, #PLAIN do
		local name = PLAIN[i]
		local weight, value = w[name], raw[name]
		if weight and value then score = score + weight * value end
	end
	if w.CRIT then
		score = score + w.CRIT * ((raw.CRIT_RATING or 0) / conv.crit + (spell and raw.SCRIT_PCT or raw.CRIT_PCT or 0))
	end
	if w.HIT then
		score = score + w.HIT * ((raw.HIT_RATING or 0) / (spell and conv.shit or conv.hit) + (spell and raw.SHIT_PCT or raw.HIT_PCT or 0))
	end
	if w.HASTE and raw.HASTE_RATING then score = score + w.HASTE * raw.HASTE_RATING / conv.haste end
	if w.EXP and raw.EXP_RATING then score = score + w.EXP * raw.EXP_RATING / conv.exp end
	if w.DODGE then score = score + w.DODGE * ((raw.DODGE_RATING or 0) / conv.dodge + (raw.DODGE_PCT or 0)) end
	if w.PARRY then score = score + w.PARRY * ((raw.PARRY_RATING or 0) / conv.parry + (raw.PARRY_PCT or 0)) end
	if w.BLOCK then score = score + w.BLOCK * ((raw.BLOCK_RATING or 0) / conv.block + (raw.BLOCK_PCT or 0)) end
	if w.DEF then score = score + w.DEF * ((raw.DEF_RATING or 0) / conv.def + (raw.DEF_SKILL or 0)) end
	local dpsWeight = slotKey == "RANGED" and w.RDPS or w.DPS
	if dpsWeight and raw.DPS then score = score + dpsWeight * raw.DPS end
	return score
end
Upgrades.Score = Score

-- ----------------------------------------------------------------------------
-- Profiles
-- ----------------------------------------------------------------------------
-- A profile is a set of weights, in points per stat (crit, hit, haste, expertise, dodge, parry and block per 1%,
-- defense per skill point). 1 attack power or 1 spell power is 1 point, the rest is relative to that.
local ARCHETYPES = {
	-- strength based melee: warriors, retribution paladins, death knights
	MELEE = { kind = "melee", weights = { STR = 2.2, AGI = 1.5, STA = 0.4, AP = 1, CRIT = 22, HIT = 28, HASTE = 16, EXP = 16, ARP = 0.8, DPS = 14, RDPS = 6, ARMOR = 0.03 } },
	-- agility based melee: rogues
	ROGUE = { kind = "melee", weights = { AGI = 2.3, STR = 1.2, STA = 0.3, AP = 1, CRIT = 22, HIT = 30, HASTE = 18, EXP = 16, ARP = 0.9, DPS = 14, RDPS = 6, ARMOR = 0.02 } },
	-- melee that also casts or shapeshifts: enhancement shamans, cat druids
	HYBRID = { kind = "melee", weights = { STR = 2.0, AGI = 1.8, STA = 0.4, INT = 0.3, AP = 1, FAP = 1, CRIT = 22, HIT = 26, HASTE = 16, EXP = 16, ARP = 0.8, DPS = 14, RDPS = 6, ARMOR = 0.03 } },
	TANK = { kind = "melee", weights = { STA = 1, ARMOR = 0.1, DEF = 3, DODGE = 15, PARRY = 15, BLOCK = 8, BLOCKVAL = 0.4, AGI = 1.1, STR = 0.4, AP = 0.3, FAP = 0.3, HIT = 5, EXP = 5, CRIT = 3, DPS = 3, RDPS = 1 } },
	HUNTER = { kind = "melee", weights = { AGI = 2.2, STR = 0.3, INT = 0.5, STA = 0.3, AP = 1, RAP = 1, CRIT = 24, HIT = 26, HASTE = 16, ARP = 0.8, MP5 = 0.2, DPS = 2, RDPS = 20, ARMOR = 0.02 } },
	CASTER = { kind = "spell", weights = { SP = 1, SD = 1, INT = 0.4, SPI = 0.1, STA = 0.15, CRIT = 12, HIT = 14, HASTE = 10, MP5 = 0.3, SPPEN = 0.8, RDPS = 3, ARMOR = 0.01 } },
	HEALER = { kind = "spell", weights = { SP = 1, HEAL = 1, INT = 0.7, SPI = 0.5, STA = 0.1, MP5 = 2.5, CRIT = 5, HASTE = 8, RDPS = 1, ARMOR = 0.01 } },
}

local function Extend(base, extra)
	local out = {}
	for k, v in pairs(base) do out[k] = v end
	for k, v in pairs(extra) do out[k] = v end
	return out
end

-- per class: key, name, archetype, and what differs from the archetype (weights), hands: "any", "1h" or "2h"
local CLASS_PROFILES = {
	WARRIOR = {
		{ key = "dps", name = AL["Arms / Fury"], arch = "MELEE" },
		{ key = "tank", name = AL["Protection"], arch = "TANK", hands = "1h" },
	},
	PALADIN = {
		{ key = "ret", name = AL["Retribution"], arch = "MELEE", hands = "2h", weights = { AGI = 0.8, INT = 0.3, SP = 0.2 } },
		{ key = "prot", name = AL["Protection"], arch = "TANK", hands = "1h", weights = { SP = 0.2, INT = 0.1 } },
		{ key = "holy", name = AL["Holy"], arch = "HEALER" },
	},
	HUNTER = {
		{ key = "hunter", name = AL["Hunter"], arch = "HUNTER", noOffhand = true },
	},
	ROGUE = {
		{ key = "rogue", name = AL["Rogue"], arch = "ROGUE", hands = "1h" },
	},
	PRIEST = {
		{ key = "holy", name = AL["Holy / Discipline"], arch = "HEALER" },
		{ key = "shadow", name = AL["Shadow"], arch = "CASTER", weights = { SPI = 0.3 } },
	},
	DEATHKNIGHT = {
		{ key = "dps", name = AL["Blood / Frost / Unholy"], arch = "MELEE" },
		{ key = "tank", name = AL["Tank"], arch = "TANK" },
	},
	SHAMAN = {
		{ key = "ele", name = AL["Elemental"], arch = "CASTER" },
		{ key = "enh", name = AL["Enhancement"], arch = "HYBRID" },
		{ key = "resto", name = AL["Restoration"], arch = "HEALER" },
	},
	MAGE = {
		{ key = "mage", name = AL["Mage"], arch = "CASTER" },
	},
	WARLOCK = {
		{ key = "warlock", name = AL["Warlock"], arch = "CASTER", weights = { STA = 0.3 } },
	},
	DRUID = {
		{ key = "balance", name = AL["Balance"], arch = "CASTER" },
		{ key = "cat", name = AL["Feral (cat)"], arch = "HYBRID", weights = { STR = 2.2, AGI = 2.0, INT = 0.1 } },
		{ key = "bear", name = AL["Feral (bear)"], arch = "TANK", weights = { AGI = 1.5 } },
		{ key = "resto", name = AL["Restoration"], arch = "HEALER" },
	},
}

local profileCache = {} -- cache: registered as "Upgrades"

-- The weights the player set (Upgrades:SetWeight) are kept apart from the profile's own: db.weights[class][profileKey][stat].
-- profile.defaults are the weights as they come with the addon, profile.weights what the search uses.
local function WithOverrides(class, key, defaults)
	local all = Upgrades:GetDb().weights
	local mine = all and all[class] and all[class][key]
	if not mine or not next(mine) then return defaults end
	local out = Extend(defaults, mine)
	return out
end

function Upgrades:GetClass()
	local _, class = _G.UnitClass("player")
	return class
end

-- the profiles of a class (the player's own without an argument), each { key, name, kind, hands, weights }
function Upgrades:GetProfiles(class)
	class = class or self:GetClass()
	if profileCache[class] then return profileCache[class] end
	local list = {}
	local defs = CLASS_PROFILES[class] or CLASS_PROFILES.WARRIOR
	for i = 1, #defs do
		local def = defs[i]
		local arch = ARCHETYPES[def.arch]
		local defaults = def.weights and Extend(arch.weights, def.weights) or arch.weights
		list[i] = {
			key = def.key,
			name = def.name,
			kind = arch.kind,
			hands = def.hands or "any",
			noOffhand = def.noOffhand,
			defaults = defaults,
			weights = WithOverrides(class, def.key, defaults),
		}
	end
	profileCache[class] = list
	return list
end

-- the profile the player chose for the class, or the first one
function Upgrades:GetProfile(key, class)
	local list = self:GetProfiles(class)
	key = key or self:GetDb().profile[class or self:GetClass()]
	for i = 1, #list do
		if list[i].key == key then return list[i] end
	end
	return list[1]
end

function Upgrades:SetProfile(key)
	self:GetDb().profile[self:GetClass()] = key
end

-- ----------------------------------------------------------------------------
-- Settings of the weights
--
-- The stats a profile can weigh, with the range of the setting (a weight is points per stat, crit, hit, haste and the like
-- per 1%, see Profiles above). onlyIfDefault: the stat is only offered to a profile that has a weight for it. kinds says
-- whether it is offered to the profiles of melee and ranged attackers, of casters, or both.
-- ----------------------------------------------------------------------------
local function StatName(global, fallback)
	local value = _G[global]
	return type(value) == "string" and value or fallback
end

local WEIGHT_STATS = {
	{ key = "STR", name = StatName("SPELL_STAT1_NAME", "Strength"), max = 5, step = 0.05, melee = true },
	{ key = "AGI", name = StatName("SPELL_STAT2_NAME", "Agility"), max = 5, step = 0.05, melee = true },
	{ key = "STA", name = StatName("SPELL_STAT3_NAME", "Stamina"), max = 5, step = 0.05, melee = true, spell = true },
	{ key = "INT", name = StatName("SPELL_STAT4_NAME", "Intellect"), max = 5, step = 0.05, melee = true, spell = true },
	{ key = "SPI", name = StatName("SPELL_STAT5_NAME", "Spirit"), max = 5, step = 0.05, melee = true, spell = true },
	{ key = "AP", name = AL["Attack power"], max = 3, step = 0.05, melee = true },
	{ key = "RAP", name = AL["Ranged attack power"], max = 3, step = 0.05, melee = true },
	{ key = "FAP", name = AL["Feral attack power"], max = 3, step = 0.05, onlyIfDefault = true },
	{ key = "SP", name = AL["Spell power"], max = 3, step = 0.05, spell = true },
	{ key = "SD", name = AL["Spell damage"], max = 3, step = 0.05, spell = true },
	{ key = "HEAL", name = AL["Healing power"], max = 3, step = 0.05, spell = true },
	{ key = "SPPEN", name = AL["Spell penetration"], max = 3, step = 0.05, spell = true },
	{ key = "MP5", name = AL["Mana per 5 seconds"], max = 6, step = 0.05, melee = true, spell = true },
	{ key = "CRIT", name = AL["Critical strike (per 1%)"], max = 60, step = 0.5, melee = true, spell = true },
	{ key = "HIT", name = AL["Hit (per 1%)"], max = 60, step = 0.5, melee = true, spell = true },
	{ key = "HASTE", name = AL["Haste (per 1%)"], max = 60, step = 0.5, melee = true, spell = true },
	{ key = "EXP", name = AL["Expertise (per 1%)"], max = 60, step = 0.5, melee = true },
	{ key = "ARP", name = AL["Armor penetration"], max = 3, step = 0.05, melee = true },
	{ key = "DODGE", name = AL["Dodge (per 1%)"], max = 40, step = 0.5, onlyIfDefault = true },
	{ key = "PARRY", name = AL["Parry (per 1%)"], max = 40, step = 0.5, onlyIfDefault = true },
	{ key = "BLOCK", name = AL["Block (per 1%)"], max = 30, step = 0.5, onlyIfDefault = true },
	{ key = "BLOCKVAL", name = AL["Block value"], max = 2, step = 0.05, onlyIfDefault = true },
	{ key = "DEF", name = AL["Defense (per skill point)"], max = 10, step = 0.1, onlyIfDefault = true },
	{ key = "ARMOR", name = StatName("ARMOR", "Armor"), max = 0.5, step = 0.005, melee = true, spell = true },
	{ key = "RESIL", name = AL["Resilience"], max = 5, step = 0.05, melee = true, spell = true },
	{ key = "DPS", name = AL["Weapon damage per second"], max = 40, step = 0.5, melee = true },
	{ key = "RDPS", name = AL["Ranged weapon damage per second"], max = 40, step = 0.5, melee = true, spell = true },
}

-- the stats the player can set a weight for in a profile, in the order they are shown: { key, name, min, max, step, default, value }
function Upgrades:GetWeightList(profile)
	profile = profile or self:GetProfile()
	local list = {}
	for i = 1, #WEIGHT_STATS do
		local stat = WEIGHT_STATS[i]
		local default = profile.defaults[stat.key]
		local offered = default ~= nil or (not stat.onlyIfDefault and (profile.kind == "spell" and stat.spell or profile.kind ~= "spell" and stat.melee))
		if offered then
			list[#list + 1] = {
				key = stat.key, name = stat.name, min = 0, max = stat.max, step = stat.step,
				default = default or 0, value = profile.weights[stat.key] or 0,
			}
		end
	end
	return list
end

-- the weights changed: what was found is out of date
local function WeightsChanged(class)
	profileCache[class] = nil
	Upgrades:Refresh()
end

-- sets the weight of a stat in a profile of the player's class; a weight equal to the default is no setting of the player's
function Upgrades:SetWeight(key, stat, value)
	value = tonumber(value)
	if not value or value < 0 then return end
	local class = self:GetClass()
	local db = self:GetDb()
	local profile = self:GetProfile(key, class)
	if not profile or profile.key ~= key then return end
	db.weights = db.weights or {}
	db.weights[class] = db.weights[class] or {}
	local mine = db.weights[class][key] or {}
	local default = profile.defaults[stat] or 0
	if _G.math.abs(value - default) < 0.0001 then
		mine[stat] = nil
	else
		mine[stat] = value
	end
	db.weights[class][key] = next(mine) and mine or nil
	WeightsChanged(class)
end

-- back to the weights that come with the addon: one profile of the player's class
function Upgrades:ResetWeights(key)
	local class = self:GetClass()
	local all = self:GetDb().weights
	if all and all[class] then all[class][key] = nil end
	WeightsChanged(class)
end

-- has the player changed the weights of the profile?
function Upgrades:HasCustomWeights(key)
	local all = self:GetDb().weights
	local mine = all and all[self:GetClass()] and all[self:GetClass()][key]
	return mine and next(mine) ~= nil or false
end

-- ----------------------------------------------------------------------------
-- Items
-- ----------------------------------------------------------------------------
local records = {} -- id -> what the game says about the item, once it has said it

-- the armor of the body slots comes in four types, from cloth (1) to plate (4); cloaks, rings and the like have none
local ARMOR_CLASS = 4
local BODY_LOCS = {
	INVTYPE_HEAD = true, INVTYPE_SHOULDER = true, INVTYPE_CHEST = true, INVTYPE_ROBE = true, INVTYPE_WAIST = true,
	INVTYPE_LEGS = true, INVTYPE_FEET = true, INVTYPE_WRIST = true, INVTYPE_HAND = true,
}

local function ArmorTypeOf(id, loc)
	if not BODY_LOCS[loc] or not Compat.GetItemInfoInstant then return nil end
	local _, _, _, _, _, classID, subClassID = Compat.GetItemInfoInstant(id)
	if classID == ARMOR_CLASS and type(subClassID) == "number" and subClassID >= 1 and subClassID <= 4 then return subClassID end
end

local function Record(id)
	local rec = records[id]
	if rec then return rec end
	local name, link, quality, ilvl, minLevel, _, _, _, equipLoc, icon, _, _, _, bindType = Compat.GetItemInfo(id)
	if type(name) ~= "string" or name == "" then return nil end
	rec = {
		id = id, name = name, link = link, quality = quality or 1, ilvl = ilvl or 0, minLevel = minLevel or 0,
		bindType = bindType, -- 0 none, 1 when picked up, 2 when equipped, 3 when used
		loc = equipLoc, icon = icon or (Compat.GetItemIconByID and Compat.GetItemIconByID(id)),
		raw = ReadStats(id), armorType = ArmorTypeOf(id, equipLoc),
	}
	records[id] = rec
	return rec
end
Upgrades.Record = Record

local function ItemIDOfLink(link)
	return type(link) == "string" and tonumber(smatch(link, "item:(%d+)")) or nil
end

-- The link that tells the game the stats of a worn item with a random suffix ("of the Eagle"): its stats are not in the
-- item itself. Enchants and gems are left out, so that the worn item is measured the same way as a loot item.
local function SuffixLink(link)
	if type(link) ~= "string" then return nil end
	local id, suffix, unique = smatch(link, "item:(%d+):[^:|]*:[^:|]*:[^:|]*:[^:|]*:[^:|]*:(%-?%d*):(%-?%d*)")
	if not id or suffix == "" or suffix == "0" then return nil end
	return "item:"..id..":0:0:0:0:0:"..suffix..":"..(unique ~= "" and unique or "0")
end

-- What the game says about a worn item: as Record, but with the stats that come with the item as it was made ("of the Wolf"
-- is a random suffix on one client and a bonus id on another), which the item itself does not have. They come from
-- GetItemStats asked with the link the game gave and, for the stats it tells none of (it does not on every client), from
-- the tooltip of the character sheet slot.
local function WornRecord(id, link, inv)
	local rec = Record(id)
	if not rec then return nil end
	local suffixLink = SuffixLink(link)
	local copy = {}
	for k, v in pairs(rec) do copy[k] = v end
	local itemLink = type(link) == "string" and smatch(link, "(item:[^|]+)") or nil
	copy.raw = ReadStats(id, suffixLink or ("item:"..id), itemLink, inv)
	return copy
end

function Upgrades:GetEquipped(slotKey)
	local slot = SLOT_BY_KEY[slotKey]
	local list = {}
	if not slot then return list end
	for i = 1, #slot.inv do
		local inv = slot.inv[i]
		local link = _G.GetInventoryItemLink("player", inv)
		local id = ItemIDOfLink(link)
		list[#list + 1] = { inv = inv, id = id, link = link, icon = id and Compat.GetItemIconByID and Compat.GetItemIconByID(id) or nil }
	end
	return list
end

-- ----------------------------------------------------------------------------
-- Sources: where an item comes from, by the indexes of the loot modules
-- ----------------------------------------------------------------------------
local indexes = {} -- module -> the index of GUI/NavSearch.lua
local NAME_SEPARATOR = " - "

-- The reputation a source asks for. The Factions module puts a row "f<faction>rep<standing>" (standing 1 Hated to
-- 8 Exalted) at the top of every page of rewards; that row is read here. Nothing else gates a source (friendship ranks,
-- 11 and up, are not checked).
local reputationCache = {} -- cache: registered as "Upgrades"

local function ReputationNeeded(module, content, boss, difs)
	local key = module..":"..tostring(content)..":"..tostring(boss)
	local cached = reputationCache[key]
	if cached ~= nil then return cached or nil end
	local needed = false
	local itemDB = AtlasLoot.ItemDB
	local ok, bossTable = pcall(itemDB.GetBossTable, itemDB, module, content, boss)
	if ok and type(bossTable) == "table" then
		for d = 1, #difs do
			local tab = bossTable[difs[d]]
			if type(tab) == "table" then
				for r = 1, #tab do
					local row = tab[r]
					local value = type(row) == "table" and row[2]
					if type(value) == "string" then
						local faction, standing = smatch(value, "^f(%d+)rep(%d+)$")
						if faction and tonumber(standing) <= 8 then
							needed = { faction = tonumber(faction), standing = tonumber(standing) }
							break
						end
					end
				end
			end
			if needed then break end
		end
	end
	reputationCache[key] = needed
	return needed or nil
end

-- the player's standing with a faction (1 Hated to 8 Exalted); nil when the client does not say
local function Standing(factionID)
	local ok, standing = pcall(function()
		if _G.GetFactionInfoByID then
			return select(3, _G.GetFactionInfoByID(factionID))
		end
		local reputation = _G.C_Reputation
		if reputation and reputation.GetFactionDataByID then
			local data = reputation.GetFactionDataByID(factionID)
			return data and data.reaction
		end
	end)
	return ok and type(standing) == "number" and standing or nil
end

-- The level from which reputation with a faction can be earned (where its quests, mobs, dungeons or battlegrounds
-- begin). My estimates, not game data: they only decide whether a reward is a goal worth showing at the player's level,
-- and a faction that is not listed has no limit of its own (the required level of the item still applies).
local REPUTATION_FROM_LEVEL = {
	[729] = 51, [730] = 51, -- Alterac Valley
	[509] = 20, [510] = 20, -- Arathi Basin
	[889] = 10, [890] = 10, -- Warsong Gulch
	[529] = 50, -- Argent Dawn
	[576] = 48, -- Timbermaw Hold
	[59] = 52, -- Thorium Brotherhood
	[609] = 55, -- Cenarion Circle
	[270] = 60, -- Zandalar Tribe
	[910] = 60, -- Brood of Nozdormu
	[749] = 60, -- Hydraxian Waterlords
	[589] = 60, -- Wintersaber Trainers
}
Upgrades.REPUTATION_FROM_LEVEL = REPUTATION_FROM_LEVEL

-- the source asks for no reputation, or the player has it (or the client cannot say what the player has)
local function ReputationMet(needed)
	if not needed then return true end
	local standing = Standing(needed.faction)
	return standing == nil or standing >= needed.standing
end

-- the reputation can be earned at the player's level (the level of the player, and the levels ahead that were asked for)
local function ReputationReachable(needed, level)
	if not needed then return true end
	return (REPUTATION_FROM_LEVEL[needed.faction] or 0) <= level
end

-- The loot tables keep what the Alliance and the Horde get apart as two difficulties of a page, named "alliance" and
-- "horde" (the Alterac Valley, Arathi Basin and Warsong Gulch reputations, the Honor Hold and Thrallmar pages, ...).
-- Is every one of the difficulties the item is listed in the other side's?
local OTHER_SIDE = { Alliance = "horde", Horde = "alliance" }

local function OtherSideOnly(module, difs)
	local side = OTHER_SIDE[_G.UnitFactionGroup("player") or ""]
	if not side or type(difs) ~= "table" or #difs == 0 then return false end
	local itemDB = AtlasLoot.ItemDB
	local data = itemDB.Get and itemDB:Get(module)
	if not data or not data.GetDifficultyUName then return false end
	for i = 1, #difs do
		local ok, name = pcall(data.GetDifficultyUName, data, difs[i])
		if not ok or name ~= side then return false end
	end
	return true
end

-- where the item comes from, what the player can get first; the second value is how many sources were left out because
-- they are for the other side (an item that has nothing else is not for this player); the third is how many were left out
-- because the window cannot show them (Forever: a page of Classic that has no page of Forever, e.g. Molten Core, Blackwing
-- Lair or Temple of Ahn'Qiraj, which the game does not have yet; an item that has nothing else is not offered)
function Upgrades:GetSources(id)
	local out, seen = {}, {}
	local otherSide, unreleased = 0, 0
	local level = (_G.UnitLevel("player") or 1) + (self:GetDb().levelAhead or 0)
	local showRate = AtlasLoot.db and AtlasLoot.db.showDropRate
	local gui = AtlasLoot.GUI
	for m = 1, #MODULES do
		local module = MODULES[m]
		local index = indexes[module]
		-- ssources: the places an item is looted plus the pages of the professions that make it
		local sourceMap = index and (index.ssources or index.sources)
		local found = sourceMap and sourceMap[id]
		if found then
			for n = 1, #found, 3 do
				local content, boss = found[n], found[n + 1]
				local contentEntry = index.contents[content]
				local bossEntry = index.bossInfo[content] and index.bossInfo[content][boss]
				local contentName = contentEntry and contentEntry.name
				local bossName = bossEntry and bossEntry.name
				local questLevel, questOtherSide
				if contentName and module == "AtlasLootContinued_Collections" then
					-- a quest reward (Quest Blues, Forever): the level the quest needs, or that only the other side has the quest
					local sourcesAddon = AtlasLoot.Addons.GetAddon and AtlasLoot.Addons:GetAddon("Sources")
					if sourcesAddon and sourcesAddon.GetQuestMinLevel then questLevel, questOtherSide = sourcesAddon:GetQuestMinLevel(id) end
				end
				if contentName and (questOtherSide or OtherSideOnly(module, found[n + 2])) then
					otherSide = otherSide + 1
				elseif contentName and AtlasLoot.IS_FOREVER and gui and gui.CanShowLocation and not gui:CanShowLocation({ module = module, content = content }) then
					unreleased = unreleased + 1
				elseif contentName then
					-- an item of the World Blues or Quest Blues page (Forever) is named by its rare NPC or its quest instead of
					-- the group of the page: "Quest Blues - Rig Wars"
					local detail
					if module == "AtlasLootContinued_Collections" then
						local sourcesAddon = AtlasLoot.Addons.GetAddon and AtlasLoot.Addons:GetAddon("Sources")
						detail = sourcesAddon and sourcesAddon.GetSourceDetail and sourcesAddon:GetSourceDetail(id) or nil
					end
					local text = (detail or bossName) and (contentName..NAME_SEPARATOR..(detail or bossName)) or contentName
					-- The same place can be in a module twice: on Forever a page of Classic and the page of Forever that
					-- replaces it have the same name. The one the window can show is the one that counts.
					local shown = not (gui and gui.CanShowLocation) or gui:CanShowLocation({ module = module, content = content })
					local at = seen[text]
					if not at or (shown and not out[at].shown) then
						local rate
						if showRate and AtlasLoot.Data.Droprate then
							local ok, npcID = pcall(AtlasLoot.ItemDB.GetNpcID_UNSAFE, AtlasLoot.ItemDB, module, content, boss)
							if ok then
								if type(npcID) == "table" then npcID = npcID[1] end
								rate = AtlasLoot.Data.Droprate:GetData(npcID, id)
							end
						end
						local needed = ReputationNeeded(module, content, boss, found[n + 2])
						local attainable = ReputationMet(needed)
						-- A quest the player is too low a level to be given, or an instance too high to enter. Forever items have no
						-- required level of their own, so what the item comes from is all that says it is too early.
						local enterLevel = contentEntry.levelRange and (contentEntry.levelRange[1] or contentEntry.levelRange[2])
						local tooLow = (questLevel and questLevel > level) or (enterLevel and enterLevel > level)
						seen[text] = at or #out + 1
						out[seen[text]] = {
							text = text, detail = detail, rate = rate, module = module, content = content, boss = boss, reputation = needed,
							diffs = found[n + 2], extra = bossEntry and bossEntry.extra or nil, shown = shown,
							attainable = attainable and not tooLow, reachable = not tooLow and (attainable or ReputationReachable(needed, level)),
							questLevel = questLevel,
						}
					end
				end
			end
		end
	end
	-- what the player can get now comes first, then the goals within reach, then the rest
	local ranked = {}
	for _, wanted in ipairs({ "attainable", "reachable", false }) do
		for i = 1, #out do
			local source = out[i]
			if (wanted and source[wanted]) or (not wanted and not source.reachable) then
				if not source.ranked then
					source.ranked = true
					ranked[#ranked + 1] = source
				end
			end
		end
	end
	local shown, hidden = {}, {}
	for i = 1, #ranked do
		local list = ranked[i].shown and shown or hidden
		list[#list + 1] = ranked[i]
	end
	for i = 1, #hidden do shown[#shown + 1] = hidden[i] end
	return shown, otherSide, unreleased
end

-- ----------------------------------------------------------------------------
-- A search
-- ----------------------------------------------------------------------------
local function NowMs()
	return _G.debugprofilestop and _G.debugprofilestop() or 0
end

-- the items sorted by the slot they are worn in, made once from the indexes: byLoc[equipLoc] = { id, ... }
local cache = { byLoc = nil, building = nil } -- cache: registered as "Upgrades"

-- Every cache of the module: the item index, the indexes of the loot modules, what the game said about the items, the profiles
-- of the class and the reputation lookups.
function Upgrades:ResetCache()
	cache.byLoc, cache.building = nil, nil
	for k in pairs(indexes) do indexes[k] = nil end
	for k in pairs(records) do records[k] = nil end
	for k in pairs(profileCache) do profileCache[k] = nil end
	for k in pairs(reputationCache) do reputationCache[k] = nil end
end

-- the repository clears the caches and makes every table search again (what was found came from them)
AtlasLoot.Caches:Register("Upgrades", function()
	Upgrades:ResetCache()
	Upgrades:Refresh()
end)

local function PlayerLevel()
	return _G.UnitLevel("player") or 1
end

local function BaseJob(self, options)
	return {
		state = "loading", results = {}, total = 0,
		profile = options.profile or self:GetProfile(),
		levelAhead = options.levelAhead or 0,
		showAll = options.showAll and true or false,
		limit = options.limit or DEFAULT_LIMIT,
		class = self:GetClass(), level = PlayerLevel(),
		startedAt = _G.GetTime(), asked = {}, skipped = {},
		pending = {}, pendingCount = 0, failed = 0, cursor = 1,
		progress = 0, modules = MODULES,
	}
end

function Upgrades:NewJob(slotKey, options)
	local job = BaseJob(self, options or {})
	job.slot = SLOT_BY_KEY[slotKey]
	if not job.slot then
		job.state, job.error = "failed", "unknown slot"
	end
	return job
end

-- a search over the items of one page of a loot module (scope.content of scope.module, in the difficulty scope.dif), in
-- every slot they can be worn in
function Upgrades:NewInstanceJob(scope, options)
	local job = BaseJob(self, options or {})
	job.scope = scope
	job.modules = { scope.module }
	return job
end

-- ---- loading
local function StepLoading(job)
	local loader = AtlasLoot.Loader
	local waiting = false
	local modules = job.modules
	for i = 1, #modules do
		local module = modules[i]
		if not job.skipped[module] then
			if loader:IsModuleLoaded(module) then
				-- loaded
			elseif not job.asked[module] then
				job.asked[module] = true
				-- an addon that is loaded on demand loads at once; only combat holds it back (the loader loads it afterwards)
				local state = loader:LoadModule(module)
				if state == "InCombat" then
					waiting = true
				elseif not loader:IsModuleLoaded(module) then
					job.skipped[module] = type(state) == "string" and state or "MISSING"
				end
			elseif _G.GetTime() - job.startedAt > MODULE_TIMEOUT then
				job.skipped[module] = "TIMEOUT"
			else
				waiting = true
			end
		end
	end
	if not waiting then
		job.state = "indexing"
		job.moduleCursor = 1
	end
end

-- ---- indexing
local function StepIndexing(job, budget)
	local search = AtlasLoot.GUI and AtlasLoot.GUI.NavSearch
	if not search then
		job.state, job.error = "failed", "the Atlas Nav search is missing"
		return
	end
	local started = NowMs()
	local modules = job.modules
	while job.moduleCursor <= #modules do
		local module = modules[job.moduleCursor]
		if job.skipped[module] or indexes[module] then
			job.moduleCursor = job.moduleCursor + 1
		else
			local index = search.mods[module] or search:StepIndex(module, budget)
			if index then
				indexes[module] = index
				job.moduleCursor = job.moduleCursor + 1
			elseif not search.building[module] then
				job.skipped[module] = "NOINDEX" -- not indexable (no data in this client)
				job.moduleCursor = job.moduleCursor + 1
			else
				break -- more of this module next step
			end
		end
		if budget and NowMs() - started >= budget then break end
	end
	job.progress = (job.moduleCursor - 1) / #modules
	if job.moduleCursor > #modules then
		job.moduleCursor, job.idCursor = 1, 1
		if job.scope then
			job.state = "evaluating"
			Upgrades:PrepareInstance(job)
		else
			job.state = cache.byLoc and "evaluating" or "sorting"
			if cache.byLoc then Upgrades:PrepareEvaluation(job) end
		end
	end
end

-- ---- sorting by slot
local function StepSorting(job, budget)
	if not cache.building then
		cache.building = { byLoc = {}, seen = {} }
	end
	local state = cache.building
	local getInstant = Compat.GetItemInfoInstant
	local started = NowMs()
	local clockless = started == 0
	local count = 0
	while job.moduleCursor <= #MODULES do
		local index = indexes[MODULES[job.moduleCursor]]
		local ids = index and (index.sids or index.ids) -- sids: the loot plus the items a profession makes
		if not ids then
			job.moduleCursor, job.idCursor = job.moduleCursor + 1, 1
		else
			while job.idCursor <= #ids do
				local id = ids[job.idCursor]
				job.idCursor = job.idCursor + 1
				if not state.seen[id] then
					state.seen[id] = true
					local _, _, _, loc = getInstant(id)
					if type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP" then
						local list = state.byLoc[loc]
						if not list then
							list = {}
							state.byLoc[loc] = list
						end
						list[#list + 1] = id
					end
				end
				count = count + 1
				if clockless then
					if count >= 2000 then return end
				elseif count % 50 == 0 and NowMs() - started >= budget then
					return
				end
			end
			job.moduleCursor, job.idCursor = job.moduleCursor + 1, 1
		end
	end
	cache.byLoc, cache.building = state.byLoc, nil
	job.state = "evaluating"
	Upgrades:PrepareEvaluation(job)
end

-- ---- judging
-- The heaviest armor type a class wears, and from which level (the heaviest of hunters, shamans, warriors and paladins
-- comes at 40). Armor of a lighter type is worth less than the same stats on the heavier one: it gives much less armor,
-- which the weight of one point of armor cannot tell, so each step below the best costs a fifth of the score.
local BEST_ARMOR = { PRIEST = 1, MAGE = 1, WARLOCK = 1, ROGUE = 2, DRUID = 2, HUNTER = 2, SHAMAN = 2, WARRIOR = 3, PALADIN = 3, DEATHKNIGHT = 4 }
local BEST_ARMOR_AT_40 = { HUNTER = 3, SHAMAN = 3, WARRIOR = 4, PALADIN = 4 }
local ARMOR_STEP_PENALTY, ARMOR_MIN_FACTOR = 0.2, 0.5

local function ArmorFactor(job, rec)
	if not rec or not rec.armorType then return 1 end
	local atLevel = job.level + job.levelAhead
	local best = atLevel >= 40 and BEST_ARMOR_AT_40[job.class] or BEST_ARMOR[job.class]
	if not best or rec.armorType >= best then return 1 end
	return _G.math.max(ARMOR_MIN_FACTOR, 1 - (best - rec.armorType) * ARMOR_STEP_PENALTY)
end

local function EquippedScore(job, rec, slotKey)
	return rec and Score(rec.raw, job.profile, slotKey) * ArmorFactor(job, rec) or 0
end

-- what is worn in an inventory slot, judged the way the slot judges it
local function LoadWorn(job, inv, slotKey)
	local link = _G.GetInventoryItemLink("player", inv)
	local id = ItemIDOfLink(link)
	local rec = id and WornRecord(id, link, inv)
	job.equipped[inv] = { id = id, rec = rec, score = EquippedScore(job, rec, slotKey) }
	if id then job.equippedIds[id] = true end
end

-- what the item has to beat, by how it is worn
local function Baseline(job, slot, loc)
	local equipped = job.equipped
	if slot.key == "FINGER" or slot.key == "TRINKET" then
		local low
		for i = 1, #slot.inv do
			local e = equipped[slot.inv[i]]
			local score = e and e.score or 0
			low = low and mmin(low, score) or score
		end
		return low or 0
	elseif slot.key == "MAINHAND" then
		local main, off = equipped[16], equipped[17]
		local mainScore = main and main.score or 0
		if loc == "INVTYPE_2HWEAPON" then
			-- a two-handed weapon replaces the off hand too, unless a two-handed weapon is worn already
			local mainIsTwoHand = main and main.rec and main.rec.loc == "INVTYPE_2HWEAPON"
			return mainScore + ((mainIsTwoHand or not off) and 0 or off.score)
		end
		return mainScore
	end
	local e = equipped[slot.inv[1]]
	return e and e.score or 0
end

function Upgrades:PrepareEvaluation(job)
	local slot = job.slot
	job.equipped, job.equippedIds = {}, {}
	for i = 1, #slot.inv do
		LoadWorn(job, slot.inv[i], slot.key)
	end
	-- the other hand matters for a two-handed weapon
	if slot.key == "MAINHAND" then LoadWorn(job, 17, slot.key) end
	-- the candidates: every item worn in one of the locations of the slot
	local list, have = {}, {}
	for i = 1, #slot.loc do
		local ids = cache.byLoc[slot.loc[i]]
		if ids then
			for n = 1, #ids do
				local id = ids[n]
				if not have[id] then
					have[id] = true
					list[#list + 1] = id
				end
			end
		end
	end
	job.candidates, job.cursor = list, 1
	job.emptySlot = true
	for i = 1, #slot.inv do
		if job.equipped[slot.inv[i]].id then job.emptySlot = false end
	end
	-- an off hand search of a profile that uses a two-handed weapon has nothing to offer
	if slot.key == "OFFHAND" and job.profile.hands == "2h" then
		job.candidates = {}
		job.note = AL["Your profile uses a two-handed weapon."]
	end
end

-- the search of an instance: what is worn in every slot, and the items of the page in the difficulty
function Upgrades:PrepareInstance(job)
	local scope = job.scope
	job.equipped, job.equippedIds, job.entries = {}, {}, {}
	for i = 1, #SLOTS do
		for n = 1, #SLOTS[i].inv do LoadWorn(job, SLOTS[i].inv[n], SLOTS[i].key) end
	end
	local index = indexes[scope.module]
	local page = index and index.contents[scope.content]
	local list = {}
	local items = page and page.items or {}
	for n = 1, #items do
		local entry = items[n]
		if not job.entries[entry.id] then
			for d = 1, #entry.diffs do
				if entry.diffs[d] == scope.dif then
					job.entries[entry.id] = entry
					list[#list + 1] = entry.id
					break
				end
			end
		end
	end
	job.candidates, job.cursor = list, 1
	if not page then job.note = AL["Nothing to judge on this page."] end
end

-- can the profile and the class use an item of this equip location in the slot (hands, dual wielding)
local function SlotAllows(job, slot, loc)
	local profile = job.profile
	if slot.key == "MAINHAND" then
		if profile.hands == "2h" and loc ~= "INVTYPE_2HWEAPON" then return false end
		if profile.hands == "1h" and loc == "INVTYPE_2HWEAPON" then return false end
	elseif slot.key == "OFFHAND" then
		if loc == "INVTYPE_WEAPON" and not DUAL_WIELD[job.class] then return false end
		-- a profile that uses a two-handed weapon has no off hand
		if profile.hands == "2h" then return false end
		-- and one that has no use for a melee weapon in it (a hunter's damage comes from the ranged weapon)
		if profile.noOffhand then return false end
	end
	return true
end

-- is the item one the class can wear at this time of the game
local function ItemAllowed(job, id)
	local phases = AtlasLoot.Data.ContentPhase
	if phases then
		local phase, active = phases:GetForItemID(id)
		if phase and not active then return false end
	end
	local filter = AtlasLoot.Data.ClassFilter
	if filter then
		local ok, usable = pcall(filter.ClassCanUseItem, job.class, id, job.level + job.levelAhead)
		if ok and usable == false then return false end
	end
	return true
end

local function Allowed(job, slot, id, loc)
	return SlotAllows(job, slot, loc) and ItemAllowed(job, id)
end

-- the order of the list: a search of a slot ranks by what the item is worth, a search of an instance (many slots, whose
-- scores are not comparable) by the gain in percent, an empty slot above all
local function SortBefore(a, b)
	if a.key ~= b.key then return a.key > b.key end
	if a.score ~= b.score then return a.score > b.score end
	if a.rec.ilvl ~= b.rec.ilvl then return a.rec.ilvl > b.rec.ilvl end
	return a.id < b.id
end

local function SortResults(job)
	local results = job.results
	tsort(results, SortBefore)
	for i = #results, job.limit + 1, -1 do results[i] = nil end
end

-- is a place of the slot empty (a ring or trinket: one of the two)
local function SlotIsEmpty(job, slot)
	local equipped = job.equipped
	for i = 1, #slot.inv do
		local e = equipped[slot.inv[i]]
		if not (e and e.id) then return true end
		if slot.key ~= "FINGER" and slot.key ~= "TRINKET" then break end
	end
	return false
end

-- An item that is better than what is worn by less than this many percent is not worth a suggestion (the page would show it as
-- "+0%"): it is not listed. The option "all" (job.showAll) lists everything, this too.
local MIN_GAIN_PCT = 1

-- Is the item made by a profession and looted nowhere? Such an item is only a suggestion when it can be bought from the
-- one who made it, so it has to be tradable (not bound when picked up, which a crafter can only keep for themselves).
local function IsCraftedOnly(id)
	local made = false
	for m = 1, #MODULES do
		local index = indexes[MODULES[m]]
		if index and index.sources and index.sources[id] then return false end
		if index and index.ssources and index.ssources[id] then made = true end
	end
	return made
end

-- what the item is worth in the slot, or nil when it is no upgrade there
local function Evaluate(job, slot, rec)
	if rec.quality < 1 then return end
	if rec.bindType == 1 and IsCraftedOnly(rec.id) then return end
	if rec.minLevel > job.level + job.levelAhead then return end
	local score = Score(rec.raw, job.profile, slot.key) * ArmorFactor(job, rec)
	local baseline = Baseline(job, slot, rec.loc)
	local delta = score - baseline
	if delta <= 0 and not job.showAll then return end
	if score <= 0 then return end
	local pct = baseline > 0 and delta / baseline * 100 or nil
	if pct and pct < MIN_GAIN_PCT and not job.showAll then return end
	-- no percentage: either nothing is worn there, or what is worn counts for nothing to the profile
	local empty = pct == nil and SlotIsEmpty(job, slot)
	return {
		id = rec.id, rec = rec, score = score, baseline = baseline, delta = delta, pct = pct, slot = slot, empty = empty,
		key = job.scope and (pct or (empty and EMPTY_SLOT_KEY or WORTHLESS_KEY)) or score,
		owned = (Compat.GetItemCount and (Compat.GetItemCount(rec.id, true) or 0) or 0) > 0,
	}
end

local function AddResult(job, result)
	job.total = job.total + 1
	local results = job.results
	if #results >= job.limit * 4 then SortResults(job) end -- keeps the list short while a long search goes on
	results[#results + 1] = result
end

local function Judge(job, rec)
	local result = Evaluate(job, job.slot, rec)
	if not result then return end
	-- an item whose every known source asks for reputation that the player does not have and cannot earn yet at this
	-- level is not a suggestion; reputation that can be earned at this level is a goal and stays
	local sources, otherSide, unreleased = Upgrades:GetSources(rec.id)
	if #sources > 0 and not sources[1].reachable then return end
	-- and one that is only for the other side (Horde reputation on an Alliance character) is not for the player at all,
	-- nor is one whose only places are pages the window does not have (a raid the game does not have yet)
	if #sources == 0 and (otherSide > 0 or unreleased > 0) then return end
	AddResult(job, result)
end

-- an item of an instance: judged in every slot it fits, the best of them counts
local function JudgeInstance(job, rec)
	local slots = SLOT_BY_LOC[rec.loc]
	if not slots then return end
	local best
	for i = 1, #slots do
		if SlotAllows(job, slots[i], rec.loc) then
			local result = Evaluate(job, slots[i], rec)
			if result and (not best or SortBefore(result, best)) then best = result end
		end
	end
	if not best then return end
	local entry = job.entries[rec.id]
	-- loot of the other side's difficulty (Horde only, on an Alliance character) is not for the player
	if entry and OtherSideOnly(job.scope.module, entry.diffs) then return end
	best.entry = entry
	AddResult(job, best)
end

-- can an item of this equip location be worn in a slot the search looks at, and can the class use it
local function AnyAllowed(job, id, loc)
	if not job.scope then return Allowed(job, job.slot, id, loc) end
	local slots = SLOT_BY_LOC[loc]
	if not slots then return false end
	for i = 1, #slots do
		if SlotAllows(job, slots[i], loc) then return ItemAllowed(job, id) end
	end
	return false
end

local function JudgeAny(job, rec)
	if job.scope then JudgeInstance(job, rec) else Judge(job, rec) end
end

-- asked before the game is asked for the item (so an item the class cannot wear is never loaded) and again once it is
-- known, because the stat filter of the class filter needs the stats
local function Consider(job, id, loc, now)
	if not AnyAllowed(job, id, loc) then return end
	local rec = Record(id)
	if rec then
		if AnyAllowed(job, id, rec.loc) then JudgeAny(job, rec) end
	else
		job.pending[id] = now
		job.pendingCount = job.pendingCount + 1
	end
end

local function StepEvaluating(job, budget)
	local now = _G.GetTime()
	local started = NowMs()
	local clockless = started == 0
	local list = job.candidates
	local count = 0
	while job.cursor <= #list and job.pendingCount < MAX_PENDING do
		local id = list[job.cursor]
		job.cursor = job.cursor + 1
		-- the cheap filters before the game is asked for the item
		local _, _, _, loc = Compat.GetItemInfoInstant(id)
		if loc and not job.equippedIds[id] then Consider(job, id, loc, now) end
		count = count + 1
		if clockless then
			if count >= 300 then break end
		elseif count % 20 == 0 and NowMs() - started >= budget then
			break
		end
	end
	-- the items the game was asked for
	if job.pendingCount > 0 and (not job.lastRetry or now - job.lastRetry >= RETRY_EVERY) then
		job.lastRetry = now
		for id, askedAt in pairs(job.pending) do
			local rec = Record(id)
			if rec then
				job.pending[id] = nil
				job.pendingCount = job.pendingCount - 1
				if AnyAllowed(job, id, rec.loc) then JudgeAny(job, rec) end
			elseif now - askedAt > ITEM_TIMEOUT then
				job.pending[id] = nil
				job.pendingCount = job.pendingCount - 1
				job.failed = job.failed + 1
			end
		end
	end
	local total = #list
	job.progress = total == 0 and 1 or mmin(1, (job.cursor - 1 - job.pendingCount) / total)
	if job.cursor > #list and job.pendingCount == 0 then
		SortResults(job)
		job.state, job.progress = "done", 1
	end
end

function Upgrades:Step(job, budget)
	budget = budget or INDEX_MS
	if job.state == "done" or job.state == "failed" then return job.state end
	local ok, err = pcall(function()
		if job.state == "loading" then
			StepLoading(job)
		elseif job.state == "indexing" then
			StepIndexing(job, budget)
		elseif job.state == "sorting" then
			StepSorting(job, budget)
		elseif job.state == "evaluating" then
			StepEvaluating(job, EVAL_MS)
		end
	end)
	if not ok then
		job.state, job.error = "failed", tostring(err)
	end
	return job.state
end

-- the results as they are now (sorted, cut to the limit); the list of a search that is still going is a snapshot
function Upgrades:Snapshot(job)
	local copy = {}
	for i = 1, #job.results do copy[i] = job.results[i] end
	tsort(copy, SortBefore)
	for i = #copy, job.limit + 1, -1 do copy[i] = nil end
	return copy
end

-- ----------------------------------------------------------------------------
-- The loot tables of the module
--
-- data.lua gives every slot a page and every profile a "difficulty", and makes the table of each (slot, profile) a
-- live table: ItemDB:GetItemTable calls its OnRequest when the main window asks for it. A request starts a search, but
-- only when the table is the one the window has selected (the favourites count and the search index read every table of a
-- module, and must not start fifteen searches). The search runs in a frame of its own, a few milliseconds per frame, and
-- the table shows what it is doing (one row of text) until it has the answer: then it holds the ranked items, one row
-- each, with the gain and the source as the description, and the loot page is asked to draw it again.
-- ----------------------------------------------------------------------------
local PAGE_SIZE = 30 -- the positions of a loot page: 1-30, the next page starts at 101
local PAGE_STEP = 100
local STATUS_ICON = "INV_Box_01"
local PROFILE_ICON = "INV_Misc_Note_01"
local REFRESH_EVERY = 0.5 -- seconds between two redraws of the status text
local tables = {} -- every live table
local active = {} -- the tables whose search is going
local generation = 1 -- changes when what was found is out of date (a new item worn, a level gained, a setting changed)
local driver

local function IsSelected(tab)
	local gui = AtlasLoot.db and AtlasLoot.db.GUI
	local selected = gui and gui.selected
	return selected and selected[1] == tab.module and selected[2] == tab.content and selected[3] == tab.boss and selected[4] == tab.dif or false
end

-- the loot page is showing the table: draw it again
local function RedrawIfShown(tab)
	if not IsSelected(tab) then return end
	local gui = AtlasLoot.GUI
	local frame = gui and gui.frame
	local itemFrame = gui and gui.ItemFrame
	if not (frame and frame:IsShown() and itemFrame and itemFrame.frame and frame.contentFrame.shownFrame == itemFrame.frame) then return end
	itemFrame:Refresh(true)
	if gui.RefreshNextPrevButtons then gui:RefreshNextPrevButtons() end
end

local function ClearRows(tab)
	for i = #tab, 1, -1 do tab[i] = nil end
end

local function PercentText(r)
	if r.pct == nil then return r.empty and AL["Empty slot"] or AL["Worn item has no useful stats"], "ff8fb4ff" end
	if r.delta <= 0 then return _G.string.format("%d%%", _G.math.floor(r.pct - 0.5)), "ffd95a5a" end
	return _G.string.format("+%d%%", _G.math.floor(r.pct + 0.5)), "ff66d973"
end

-- what a row says besides the item: the gain, and where the item comes from; the second value is that place, the one a
-- click on the row opens
local function RowDescription(r)
	local text, color = PercentText(r)
	local sources = Upgrades:GetSources(r.id)
	local where = sources[1] and (sources[1].rate and (sources[1].text.." ("..sources[1].rate.."%)") or sources[1].text) or AL["Source unknown"]
	-- a goal, not something to get now: its reputation is still to be earned
	if sources[1] and not sources[1].attainable then where = "|cffffa040"..where.."|r" end
	if #sources > 1 then where = where.." +"..(#sources - 1) end
	if r.owned then where = where.." ("..AL["You have this"]..")" end
	return "|c"..color..text.."|r  "..where, sources[1]
end

-- a click on the item opens the page and the boss it comes from (the window shows it, in the module it belongs to)
local function OpenSource(source)
	local gui = AtlasLoot.GUI
	if not (gui and gui.GoToLocation) then return end
	gui:GoToLocation({ module = source.module, content = source.content, boss = source.boss, extra = source.extra, diffs = source.diffs })
end

-- The row of an instance's table: the gain, the slot, and the entry of the page the item comes from. A click opens that
-- entry (the table is on the same page, so the window only selects another entry, and its difficulty when needed).
local function InstanceRowDescription(tab, r)
	local text, color = PercentText(r)
	local index = indexes[tab.module]
	local entry = r.entry
	local bossRecord = entry and index and index.bossInfo[tab.content] and index.bossInfo[tab.content][entry.boss]
	local where = r.slot.name
	if bossRecord then where = where..NAME_SEPARATOR..bossRecord.name end
	if r.owned then where = where.." ("..AL["You have this"]..")" end
	local source
	if bossRecord then
		source = { module = tab.module, content = tab.content, boss = entry.boss, extra = bossRecord.extra, diffs = entry.diffs, text = bossRecord.name }
	end
	return "|c"..color..text.."|r  "..where, source
end

-- the first row of an instance's table says whose upgrades these are, and a click goes to the next profile of the class
local function ProfileRow(tab)
	local profile = Upgrades:GetProfile()
	local list = Upgrades:GetProfiles()
	local row = { 0, PROFILE_ICON, nil, _G.string.format(AL["Upgrades for %s"], profile.name), AL["Gain over what you wear, best first."] }
	if #list > 1 then
		local at = 1
		for i = 1, #list do
			if list[i].key == profile.key then at = i end
		end
		local nextProfile = list[at % #list + 1]
		row[5] = AL["Gain over what you wear, best first."].."  "..AL["Click to change the profile."]
		row.onClick = function()
			Upgrades:SetProfile(nextProfile.key)
			Upgrades:Refresh()
		end
		row.onClickHint = _G.string.format(AL["Click to use %s"], nextProfile.name)
	end
	return row
end

-- the table in a state: one row of text while the search goes on or has nothing, otherwise the ranked items
local function Fill(tab)
	local job = tab.job
	ClearRows(tab)
	local rows = {}
	if tab.instance then rows[1] = ProfileRow(tab) end
	if job.state == "done" and #job.results > 0 then
		local results = Upgrades:Snapshot(job)
		for i = 1, #results do
			local description, source
			if tab.instance then
				description, source = InstanceRowDescription(tab, results[i])
			else
				description, source = RowDescription(results[i])
			end
			local row = { 0, results[i].id, nil, nil, description }
			if source and (tab.instance or source.shown) then
				row.onClick = function() OpenSource(source) end
				row.onClickHint = _G.string.format(AL["Click to open %s"], source.text)
			end
			rows[#rows + 1] = row
		end
	else
		local name, description
		if job.state == "failed" then
			name, description = AL["The search failed:"], tostring(job.error)
		elseif job.state == "done" then
			name = job.note or AL["No upgrades found."]
		else
			name = AL["Searching for upgrades..."]
			description = _G.string.format("%d%%", _G.math.floor((job.progress or 0) * 100))
			if job.state == "loading" then description = AL["Loading the loot tables..."] end
		end
		rows[#rows + 1] = { 0, STATUS_ICON, nil, name, description }
	end
	for i = 1, #rows do
		local page, place = _G.math.floor((i - 1) / PAGE_SIZE), (i - 1) % PAGE_SIZE + 1
		rows[i][1] = page * PAGE_STEP + place
		tab[i] = rows[i]
	end
end

local function Finish(tab)
	active[tab] = nil
	Fill(tab)
	RedrawIfShown(tab)
end

local function Tick(_, elapsed)
	for tab in pairs(active) do
		local job = tab.job
		if job.state == "done" or job.state == "failed" then
			Finish(tab)
		elseif not IsSelected(tab) then
			active[tab] = nil -- paused: the next request of the table goes on
		else
			Upgrades:Step(job)
			tab.sinceRedraw = (tab.sinceRedraw or 0) + elapsed
			if job.state == "done" or job.state == "failed" then
				Finish(tab)
			elseif tab.sinceRedraw >= REFRESH_EVERY then
				tab.sinceRedraw = 0
				Fill(tab)
				RedrawIfShown(tab)
			end
		end
	end
	if not next(active) then driver:Hide() end
end

function Upgrades:Request(tab)
	if not IsSelected(tab) then return end
	local db = self:GetDb()
	-- the profile and the page chosen last are what the module opens at next time (the table of an instance has no profile
	-- of its own, it follows the one chosen)
	if not tab.instance and db.profile[self:GetClass()] ~= tab.profileKey then self:SetProfile(tab.profileKey) end
	if tab.contentTable then tab.contentTable.LoadDifficulty = tab.dif end
	local job = tab.job
	if job and tab.generation == generation then
		if job.state ~= "done" and job.state ~= "failed" then
			active[tab] = true
			driver:Show()
		end
		return
	end
	tab.generation = generation
	tab.sinceRedraw = 0
	local options = { profile = self:GetProfile(tab.profileKey), levelAhead = db.levelAhead or 0, showAll = db.showAll }
	if tab.instance then
		tab.job = self:NewInstanceJob({ module = tab.module, content = tab.content, dif = tab.dif }, options)
	else
		tab.job = self:NewJob(tab.slotKey, options)
	end
	Fill(tab)
	active[tab] = true
	driver:Show()
end

-- called by data.lua for every table it makes, and by the "Upgrades for you" entry of a dungeon page (tab.instance, see
-- AtlasLootContinued_DungeonsAndRaids/InstanceUpgrades.lua) when the module has loaded
function Upgrades:AddTable(tab)
	tab.OnRequest = function(self) Upgrades:Request(self) end
	tables[#tables + 1] = tab
end

-- what was found is out of date: the selected table (if it is one of ours) searches again, the others when they are opened
function Upgrades:Refresh()
	generation = generation + 1
	for i = 1, #tables do
		if IsSelected(tables[i]) then
			Upgrades:Request(tables[i])
			RedrawIfShown(tables[i])
		end
	end
end

-- The player chose a profile outside the Upgrades page (the tab of Options > Upgrades): keep it as the profile in use, let
-- the page open on it next time and make the searches that follow the profile (the "Upgrades for you" entries) start again.
-- It does not search again for a table the window shows now: that one belongs to the difficulty it is on.
function Upgrades:ChooseProfile(key)
	local class = self:GetClass()
	if self:GetProfile(key, class).key ~= key or self:GetDb().profile[class] == key then return end
	self:SetProfile(key)
	for i = 1, #tables do
		local tab = tables[i]
		if tab.profileKey == key and tab.contentTable then tab.contentTable.LoadDifficulty = tab.dif end
	end
	generation = generation + 1
end

local function OnEvent(_, event)
	if event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP" then
		Upgrades:Refresh()
	end
end

-- /al upgrades why <item id or link>: every rule the search applies to one item, in the order it applies them, and the first
-- one that turns it away (for finding out why an item is not in a list). It runs a search of the slot far enough to have what
-- the rules need (the modules loaded and indexed, what is worn), so it can take a moment.
local function WhyJob(slot, profile, db)
	local job = Upgrades:NewJob(slot.key, { profile = profile, levelAhead = db.levelAhead or 0, showAll = db.showAll })
	for _ = 1, 3000 do
		if job.state == "evaluating" or job.state == "done" or job.state == "failed" then break end
		Upgrades:Step(job, 20)
	end
	return job
end

local function Why(value)
	local text = tostring(value or "")
	local id = tonumber(smatch(text, "item:(%d+)")) or tonumber(smatch(text, "(%d+)"))
	if not id then
		AtlasLoot:Print(AL["/al upgrades why <item id or link> - Which rule keeps an item out of the lists."])
		return
	end
	local function say(fmt, ...) AtlasLoot:Print(_G.string.format("Upgrades why %d: ", id)..(select("#", ...) > 0 and _G.string.format(fmt, ...) or fmt)) end
	local _, _, _, loc = Compat.GetItemInfoInstant(id)
	if type(loc) ~= "string" or loc == "" or loc == "INVTYPE_NON_EQUIP" then
		say("the game does not say this is something that is worn (equip location %s)", tostring(loc))
		return
	end
	local slots = SLOT_BY_LOC[loc]
	if not slots then say("%s is not worn in a slot the search looks at", loc) return end
	local db, profile = Upgrades:GetDb(), Upgrades:GetProfile()
	say("%s, profile %s, level %d (+%d ahead), all=%s", loc, tostring(profile.key), PlayerLevel(), db.levelAhead or 0, tostring(db.showAll and true or false))
	local mentioned, known
	for i = 1, #slots do
		local slot = slots[i]
		local job = WhyJob(slot, profile, db)
		if not mentioned then
			mentioned = true
			-- where the index has it
			for m = 1, #MODULES do
				local module = MODULES[m]
				local index = indexes[module]
				if job.skipped[module] then
					say("module %s is skipped: %s", module, tostring(job.skipped[module]))
				elseif index then
					local looted = index.sources and index.sources[id]
					local made = not looted and index.ssources and index.ssources[id]
					if looted then say("%s: looted at %d place(s)", module, #looted / 3)
					elseif made then say("%s: only made by a profession, at %d page(s)", module, #made / 3) end
				end
			end
			for m = 1, #MODULES do
				local index = indexes[MODULES[m]]
				if index and (index.ssources or index.sources or {})[id] then known = true end
			end
			local sources, otherSide, unreleased = Upgrades:GetSources(id)
			say("sources: %d usable, %d for the other side, %d on pages the game does not have yet%s", #sources, tonumber(otherSide) or 0, tonumber(unreleased) or 0,
				sources[1] and (", first: "..sources[1].text..(sources[1].reachable and "" or " (not reachable at this level or standing)")) or "")
		end
		if job.state ~= "evaluating" then
			say("%s: the search did not get as far as judging (state %s %s)", slot.key, tostring(job.state), tostring(job.error or ""))
		else
			local verdict
			local function reject(why) verdict = verdict or why; say("%s: NO - %s", slot.key, why) end
			if not known then reject("no loot page or profession page of the modules lists it, so the search never looks at it (the item is missing from the data)") end
			if job.equippedIds[id] then reject("you wear it") end
			if not SlotAllows(job, slot, loc) then reject("the profile has no use for it in this slot (hands, dual wield or off hand)") end
			local phases = AtlasLoot.Data.ContentPhase
			if phases then
				local phase, active = phases:GetForItemID(id)
				if phase and not active then reject("it belongs to phase "..tostring(phase)..", which is not out yet") end
			end
			local filter = AtlasLoot.Data.ClassFilter
			if filter then
				local level = job.level + job.levelAhead
				if filter.ClassCanEquipItem and filter.ClassCanEquipItem(job.class, id, level) == false then
					reject("the class cannot wear it (class restriction, armor or weapon type, or the level the type comes at)")
				elseif filter.ClassCanUseItem(job.class, id, level) == false then
					reject("the class filter turns away one of its stats (Options > class filter)")
				end
			end
			local rec = Record(id)
			if not rec then
				reject("the game has not told what the item is yet (it was asked; run the command again)")
			else
				if rec.quality < 1 then reject("poor quality") end
				if rec.minLevel > job.level + job.levelAhead then reject("it needs level "..rec.minLevel) end
				if rec.bindType == 1 and IsCraftedOnly(id) then reject("it is made by a profession and bound when picked up, so it cannot be bought") end
				local names = {}
				for stat, v in pairs(rec.raw) do names[#names + 1] = stat.."="..v end
				tsort(names)
				local score = Score(rec.raw, job.profile, slot.key) * ArmorFactor(job, rec)
				local baseline = Baseline(job, slot, rec.loc)
				say("%s: worth %.1f against %.1f worn | %s", slot.key, score, baseline, #names > 0 and _G.table.concat(names, " ") or "no stats read")
				if score <= 0 then reject("it is worth nothing to the profile (no stat the profile counts was read)")
				elseif score - baseline <= 0 and not job.showAll then reject("it is not better than what you wear")
				elseif baseline > 0 and (score - baseline) / baseline * 100 < MIN_GAIN_PCT and not job.showAll then
					reject(_G.string.format("it is better by only %.2f%%, under the %d%% that is listed (/al upgrades all on lists it)", (score - baseline) / baseline * 100, MIN_GAIN_PCT))
				end
				if not verdict then
					local result = Evaluate(job, slot, rec)
					local sources, otherSide, unreleased = Upgrades:GetSources(id)
					if not result then
						say("%s: NO - the search turns it away for a reason this list does not know", slot.key)
					elseif #sources > 0 and not sources[1].reachable then
						say("%s: NO - every place it comes from asks for reputation or a level you cannot reach yet", slot.key)
					elseif #sources == 0 and otherSide > 0 then
						say("%s: NO - it is only for the other side", slot.key)
					elseif #sources == 0 and unreleased > 0 then
						say("%s: NO - it only comes from pages the game does not have yet (a Classic raid or dungeon with no page of Forever)", slot.key)
					else
						say("%s: YES, it would be listed%s", slot.key, result.pct and _G.string.format(" (+%d%%)", _G.math.floor(result.pct + 0.5)) or " (empty slot)")
					end
				end
			end
		end
	end
end

-- ----------------------------------------------------------------------------
-- Settings: /al upgrades ahead <levels>, /al upgrades all <on|off>
-- ----------------------------------------------------------------------------
local function SlashCommand(setting, value)
	local db = Upgrades:GetDb()
	if setting == "ahead" then
		local levels = tonumber(value)
		if levels and levels >= 0 and levels <= 10 then
			db.levelAhead = levels
			Upgrades:Refresh()
		end
		AtlasLoot:Print(_G.string.format(AL["Upgrades: items up to %d levels above you are offered."], db.levelAhead or 0))
	elseif setting == "all" then
		if value == "on" or value == "off" then
			db.showAll = value == "on"
			Upgrades:Refresh()
		end
		AtlasLoot:Print(db.showAll and AL["Upgrades: items that are no upgrade are listed too."] or AL["Upgrades: only items that are an upgrade are listed."])
	elseif setting == "worn" then
		-- what the search sees of what the character wears (for finding out why a worn item is judged the way it is)
		local profile = Upgrades:GetProfile()
		local job = { class = Upgrades:GetClass(), level = PlayerLevel(), levelAhead = 0, profile = profile }
		AtlasLoot:Print(_G.string.format("Upgrades worn: %s, level %d, profile %s", tostring(job.class), job.level, tostring(profile.key)))
		for i = 1, #SLOTS do
			for n = 1, #SLOTS[i].inv do
				local inv = SLOTS[i].inv[n]
				local link = _G.GetInventoryItemLink("player", inv)
				local id = ItemIDOfLink(link)
				local rec = id and WornRecord(id, link, inv)
				if not id then
					AtlasLoot:Print(_G.string.format("  %s (%d): nothing worn", SLOTS[i].key, inv))
				elseif not rec then
					AtlasLoot:Print(_G.string.format("  %s (%d): item %d, the game has not told what it is yet", SLOTS[i].key, inv, id))
				else
					local names = {}
					for stat, value in pairs(rec.raw) do names[#names + 1] = stat.."="..value end
					tsort(names)
					AtlasLoot:Print(_G.string.format("  %s (%d): %d %s | score %.1f | %s | %s", SLOTS[i].key, inv, id, tostring(rec.name),
						EquippedScore(job, rec, SLOTS[i].key) + 0, #names > 0 and _G.table.concat(names, " ") or "no stats read",
						(smatch(link, "item:[^|]+") or ""):gsub("|", "||")))
				end
			end
		end
	elseif setting == "why" then
		Why(value)
	elseif setting == "source" then
		-- where the search thinks an item comes from, and whether a click on its row can open it (for finding out why not)
		local id = tonumber(_G.string.match(tostring(value or ""), "(%d+)"))
		if not id then
			AtlasLoot:Print(AL["/al upgrades source <item id or link> - Where the search finds an item, and whether its row can open it."])
			return
		end
		local ok, sources, otherSide, unreleased = pcall(Upgrades.GetSources, Upgrades, id)
		if not ok then
			AtlasLoot:Print("Upgrades source "..id..": error: "..tostring(sources))
			return
		end
		AtlasLoot:Print(_G.string.format("Upgrades source %d: %d found, %d for the other side, %d on pages the game does not have yet", id, #sources, tonumber(otherSide) or 0, tonumber(unreleased) or 0))
		for i = 1, #sources do
			local s = sources[i]
			AtlasLoot:Print(_G.string.format("  %d. %s | %s / %s / boss %s%s | shown=%s attainable=%s",
				i, tostring(s.text), tostring(s.module), tostring(s.content), tostring(s.boss), s.extra and " (extra)" or "",
				tostring(s.shown), tostring(s.attainable)))
		end
	else
		AtlasLoot:Print(AL["/al upgrades ahead <0-10> - How many levels above you an item may need."])
		AtlasLoot:Print(AL["/al upgrades all <on|off> - List items that are no upgrade as well."])
		AtlasLoot:Print(AL["/al upgrades worn - What the search reads of the items you wear."])
		AtlasLoot:Print(AL["/al upgrades why <item id or link> - Which rule keeps an item out of the lists."])
	end
end

-- The command "upgrades" is the core's (Core/SlashCommands.lua): it loads this module, which loads on demand, and then
-- calls this.
Upgrades.SlashCommand = SlashCommand
driver = _G.CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", Tick)
local events = _G.CreateFrame("Frame")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:SetScript("OnEvent", OnEvent)
Upgrades.driver = driver
