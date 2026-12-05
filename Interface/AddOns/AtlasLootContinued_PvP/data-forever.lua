if AtlasLoot:GameVersion_LT(AtlasLoot.FOREVER_VERSION_NUM) then return end
-----------------------------------------------------------------------
-- Upvalued Lua API.
-----------------------------------------------------------------------
local _G = getfenv(0)
local select = _G.select
local string = _G.string
local format = string.format

-- WoW

-- ----------------------------------------------------------------------------
-- AddOn namespace.
-- ----------------------------------------------------------------------------
local addonname, private = ...
local AtlasLoot = _G.AtlasLoot
local data = AtlasLoot.ItemDB:Add(addonname, 1, AtlasLoot.FOREVER_VERSION_NUM)

local AL = AtlasLoot.Locales
local ALIL = AtlasLoot.IngameLocales

local NORMAL_DIFF = data:AddDifficulty(AL["Normal"], "n", 1, nil, true)
local ALLIANCE_DIFF
local HORDE_DIFF
local LOAD_DIFF

if UnitFactionGroup("player") == "Horde" then
	HORDE_DIFF = data:AddDifficulty(FACTION_HORDE, "horde", nil, 1)
	ALLIANCE_DIFF = data:AddDifficulty(FACTION_ALLIANCE, "alliance", nil, 1)
	LOAD_DIFF = HORDE_DIFF
else
	ALLIANCE_DIFF = data:AddDifficulty(FACTION_ALLIANCE, "alliance", nil, 1)
	HORDE_DIFF = data:AddDifficulty(FACTION_HORDE, "horde", nil, 1)
	LOAD_DIFF = ALLIANCE_DIFF
end

local NORMAL_ITTYPE = data:AddItemTableType("Item", "Item")
local SET_ITTYPE = data:AddItemTableType("Set", "Item")
local ICON_ITTYPE = data:AddItemTableType("Dummy")

local QUEST_EXTRA_ITTYPE = data:AddExtraItemTableType("Quest")
local PRICE_EXTRA_ITTYPE = data:AddExtraItemTableType("Price")
local SET_EXTRA_ITTYPE = data:AddExtraItemTableType("Set")

local SOD_CONTENT = data:AddContentType(AL["Seasonal"], ATLASLOOT_RAID20_COLOR)
local PVP_CONTENT = data:AddContentType(AL["Battlegrounds"], ATLASLOOT_PVP_COLOR)
local GENERAL_CONTENT = data:AddContentType(GENERAL, ATLASLOOT_RAID40_COLOR)

local KEYS = {	-- Keys
	name = AL["Keys"],
	TableType = NORMAL_ITTYPE,
	ExtraList = true,
	[NORMAL_DIFF] = {
		{ 1, "INV_Box_01", nil, AL["Key"], nil },
		{ 2, 16309,},
		{ 3, 12344,},
		{ 4, 17191,},
		{ 5, 7146, },
		{ 6, 12382,},
		{ 7, 6893, },
		{ 8, 11000,},
		{ 9, 11140,},
		{ 10, 18249, },
		{ 11, 13704, },
		{ 12, 11197, },
		{ 13, 18266, },
		{ 14, 18268, },
		{ 15, 13873, },
		{ 16, "INV_Box_01", nil, AL["Misc"], nil },
		{ 17, 19931 },
		{ 18, 18250 },
		{ 19, 9240 },
		{ 20, 17333 },
		{ 21, 22754 },
		{ 22, 13523 },
		{ 23, 18746 },
		{ 24, 18663 },
		{ 25, 19974 },
		{ 26, 7733 },
		{ 27, 10818 },
		{ 29, 22057 },
		{ 30, 21986 },
	},
}

--[[
0 - Unknown
1 - Hated
2 - Hostile
3 - Unfriendly
4 - Neutral
5 - Friendly
6 - Honored
7 - Revered
8 - Exalted
]]--

data["AlteracValleyForever"] = {
	MapID = 2597,
	AtlasMapID = "AlteracValley",
	ContentType = PVP_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 4,
	items = {
		{ -- AVRepExalted
			name = _G["FACTION_STANDING_LABEL8"],
			[ALLIANCE_DIFF] = {
				{ 1, "f730rep8" },

				{ 2,  19312 }, -- Lei of the Lifegiver
				{ 3,  19315 }, -- Therazane's Touch
				{ 4,  19308 }, -- Tome of Arcane Domination
				{ 5,  19311 }, -- Tome of Fiery Arcana
				{ 6,  19309 }, -- Tome of Shadow Force
				{ 7, 19310 }, -- Tome of the Ice Lord
				{ 8, 19325 }, -- Don Julio's Band
				{ 9, 21563 }, -- Don Rodrigo's Band
				{ 10, 19321 }, -- The Immovable Object
				{ 11, 19324 }, -- The Lobotomizer
				{ 12, 19323 }, -- The Unstoppable Force

				{ 17,  19030 }, -- Stormpike Battle Charger
			},
			[HORDE_DIFF] = {
				{ 1, "f729rep8" },

				{ 2, 19312 }, -- Lei of the Lifegiver
				{ 3, 19315 }, -- Therazane's Touch
				{ 4, 19308 }, -- Tome of Arcane Domination
				{ 5, 19311 }, -- Tome of Fiery Arcana
				{ 6, 19309 }, -- Tome of Shadow Force
				{ 7, 19310 }, -- Tome of the Ice Lord
				{ 8, 19325 }, -- Don Julio's Band
				{ 9, 21563 }, -- Don Rodrigo's Band
				{ 10, 19321 }, -- The Immovable Object
				{ 11, 19324 }, -- The Lobotomizer
				{ 12, 19323 }, -- The Unstoppable Force

				{ 17, 19029 }, -- Horn of the Frostwolf Howler
			},
		},
		{ -- AVRepRevered
			name = _G["FACTION_STANDING_LABEL7"],
			[ALLIANCE_DIFF] = {
				{ 1, "f730rep7" },
				{ 2,  19045 }, -- Stormpike Battle Standard
				{ 3,  19320 }, -- Gnoll Skin Bandolier
				{ 4,  19319 }, -- Harpy Hide Quiver
				{ 5,  19100 }, -- Electrified Dagger
				{ 6,  19104 }, -- Stormstrike Hammer
				{ 7,  19102 }, -- Crackling Staff
			},
			[HORDE_DIFF] = {
				{ 1, "f729rep7" },
				{ 2, 19046 }, -- Frostwolf Battle Standard
				{ 3, 19320 }, -- Gnoll Skin Bandolier
				{ 4, 19319 }, -- Harpy Hide Quiver
				{ 5, 19099 }, -- Glacial Blade
				{ 6, 19103 }, -- Frostbite
				{ 7, 19101 }, -- Whiteout Staff
			},
		},
		{ -- AVRepHonored
			name = _G["FACTION_STANDING_LABEL6"],
			[ALLIANCE_DIFF] = {
				{ 1, "f730rep6" },
				{ 2,  19098 }, -- Stormpike Sage's Pendant
				{ 3,  19097 }, -- Stormpike Soldier's Pendant
				{ 4,  19086 }, -- Stormpike Sage's Cloak
				{ 5,  19084 }, -- Stormpike Soldier's Cloak
				{ 6,  19094 }, -- Stormpike Cloth Girdle
				{ 7,  19093 }, -- Stormpike Leather Girdle
				{ 8,  19092 }, -- Stormpike Mail Girdle
				{ 9, 19091 }, -- Stormpike Plate Girdle
				{ 17, 19316 }, -- Ice Threaded Arrow
				{ 18, 19317 }, -- Ice Threaded Bullet
				{ 19, 19301 }, -- Alterac Manna Biscuit
				{ 20, 17348 }, -- Major Healing Draught
				{ 21, 17351 }, -- Major Mana Draught
			},
			[HORDE_DIFF] = {
				{ 1, "f729rep6" },
				{ 2, 19096 }, -- Frostwolf Advisor's Pendant
				{ 3, 19095 }, -- Frostwolf Legionnaire's Pendant
				{ 4, 19085 }, -- Frostwolf Advisor's Cloak
				{ 5, 19083 }, -- Frostwolf Legionnaire's Cloak
				{ 6, 19090 }, -- Frostwolf Cloth Belt
				{ 7, 19089 }, -- Frostwolf Leather Belt
				{ 8, 19088 }, -- Frostwolf Mail Belt
				{ 9, 19087 }, -- Frostwolf Plate Belt
				{ 17, 19316 }, -- Ice Threaded Arrow
				{ 18, 19317 }, -- Ice Threaded Bullet
				{ 19, 19301 }, -- Alterac Manna Biscuit
				{ 20, 17348 }, -- Major Healing Draught
				{ 21, 17351 }, -- Major Mana Draught
			},
		},
		{ -- AVRepFriendly
			name = _G["FACTION_STANDING_LABEL5"],
			[ALLIANCE_DIFF] = {
				{ 1, "f730rep5" },
				{ 2,  19318 }, -- Bottled Alterac Spring Water
				{ 3,  19307 }, -- Alterac Heavy Runecloth Bandage
				{ 4,  17349 }, -- Superior Healing Draught
				{ 5,  17352 }, -- Superior Mana Draught
				{ 17,  19032 }, -- Stormpike Battle Tabard
			},
			[HORDE_DIFF] = {
				{ 1, "f729rep5" },
				{ 2, 19318 }, --  Spring Water
				{ 3, 19307 }, -- Alterac Heavy Runecloth Bandage
				{ 4, 17349 }, -- Superior Healing Draught
				{ 5, 17352 }, -- Superior Mana Draught
				{ 17, 19031 }, -- Frostwolf Battle Tabard
			},
		},
	},
}

data["WarsongGulchForever"] = {
	MapID = 3277,
	AtlasMapID = "WarsongGulch",
	ContentType = PVP_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 1,
	items = {
		{ -- WSGRepExalted
			name = _G["FACTION_STANDING_LABEL8"],
			[ALLIANCE_DIFF] = {
				{ 1, "f890rep8" },
				{ 2, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepExalted4049
				{ 3,  19597 }, -- Dryad's Wrist Bindings
				{ 4,  19590 }, -- Forest Stalker's Bracers
				{ 5,  19584 }, -- Windtalker's Wristguards
				{ 6,  19581 }, -- Berserker Bracers
				{ 8, "INV_Box_01", nil, "50 - 59", nil }, -- WSGRepExalted5059
				{ 9,  19596 }, -- Dryad's Wrist Bindings
				{ 10,  19589 }, -- Forest Stalker's Bracers
				{ 11,  19583 }, -- Windtalker's Wristguards
				{ 12,  19580 }, -- Berserker Bracers
				{ 17, "INV_Box_01", nil, "60", nil }, -- WSGRepExalted60
				{ 18,  19595 }, -- Dryad's Wrist Bindings
				{ 19,  19587 }, -- Forest Stalker's Bracers
				{ 20,  19582 }, -- Windtalker's Wristguards
				{ 21,  19578 }, -- Berserker Bracers
				{ 22,  22752 }, -- Sentinel's Silk Leggings
				{ 23,  22749 }, -- Sentinel's Leather Pants
				{ 24, 22750 }, -- Sentinel's Lizardhide Pants
				{ 25, 22748 }, -- Sentinel's Chain Leggings
				{ 26, 22753 }, -- Sentinel's Lamellar Legguards
				{ 27, 22672 }, -- Sentinel's Plate Legguards
				{ 28, 19506 }, -- Silverwing Battle Tabard
			},
			[HORDE_DIFF] = {
				{ 1, "f889rep8" },
				{ 2, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepExalted4049
				{ 3, 19597 }, -- Dryad's Wrist Bindings
				{ 4, 19590 }, -- Forest Stalker's Bracers
				{ 5, 19584 }, -- Windtalker's Wristguards
				{ 6, 19581 }, -- Berserker Bracers
				{ 8, "INV_Box_01", nil, "50 - 59", nil }, -- WSGRepExalted5059
				{ 9, 19596 }, -- Dryad's Wrist Bindings
				{ 10, 19589 }, -- Forest Stalker's Bracers
				{ 11, 19583 }, -- Windtalker's Wristguards
				{ 12, 19580 }, -- Berserker Bracers
				{ 17, "INV_Box_01", nil, "60", nil }, -- WSGRepExalted60
				{ 18, 19595 }, -- Dryad's Wrist Bindings
				{ 19, 19587 }, -- Forest Stalker's Bracers
				{ 20, 19582 }, -- Windtalker's Wristguards
				{ 21, 19578 }, -- Berserker Bracers
				{ 22, 22747 }, -- Outrider's Silk Leggings
				{ 23, 22740 }, -- Outrider's Leather Pants
				{ 24, 22741 }, -- Outrider's Lizardhide Pants
				{ 25, 22673 }, -- Outrider's Chain Leggings
				{ 26, 22676 }, -- Outrider's Mail Leggings
				{ 27, 22651 }, -- Outrider's Plate Legguards
				{ 28, 19505 }, -- Warsong Battle Tabard
			},
		},
		{ -- WSGRepRevered
			name = _G["FACTION_STANDING_LABEL7"],
			[ALLIANCE_DIFF] = {
				{ 1, "f890rep7" },
				{ 2, "INV_Box_01", nil, "10 - 19", nil }, -- WSGRepRevered1019
				{ 3, 20438 }, -- Outrunner's Bow
				{ 4, 20443 }, -- Sentinel's Blade
				{ 5, 20440 }, -- Protector's Sword
				{ 6, 20434 }, -- Lorekeeper's Staff
				{ 8, "INV_Box_01", nil, "20 - 29", nil }, -- WSGRepRevered2029
				{ 9, 19565 }, -- Outrunner's Bow
				{ 10, 19549 }, -- Sentinel's Blade
				{ 11, 19557 }, -- Protector's Sword
				{ 12, 19573 }, -- Lorekeeper's Staff
				{ 17, "INV_Box_01", nil, "30 - 39", nil }, -- WSGRepRevered3039
				{ 18, 19564 }, -- Outrunner's Bow
				{ 19, 19548 }, -- Sentinel's Blade
				{ 20, 19556 }, -- Protector's Sword
				{ 21, 19572 }, -- Lorekeeper's Staff
				{ 23, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepRevered4049
				{ 24, 19563 }, -- Outrunner's Bow
				{ 25, 19547 }, -- Sentinel's Blade
				{ 26, 19555 }, -- Protector's Sword
				{ 27, 19571 }, -- Lorekeeper's Staff
				{ 101, "f890rep7" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- WSGRepRevered5059
				{ 103, 19562 }, -- Outrunner's Bow
				{ 104, 19546 }, -- Sentinel's Blade
				{ 105, 19554 }, -- Protector's Sword
				{ 106, 19570 }, -- Lorekeeper's Staff
			},
			[HORDE_DIFF] = {
				{ 1, "f889rep7" },
				{ 2, "INV_Box_01", nil, "10 - 19", nil }, -- WSGRepRevered1019
				{ 3, 20437 }, -- Outrider's Bow
				{ 4, 20441 }, -- Scout's Blade
				{ 5, 20430 }, -- Legionnaire's Sword
				{ 6, 20425 }, -- Advisor's Gnarled Staff
				{ 8, "INV_Box_01", nil, "20 - 29", nil }, -- WSGRepRevered2029
				{ 9, 19561 }, -- Outrider's Bow
				{ 10, 19545 }, -- Scout's Blade
				{ 11, 19553 }, -- Legionnaire's Sword
				{ 12, 19569 }, -- Advisor's Gnarled Staff
				{ 17, "INV_Box_01", nil, "30 - 39", nil }, -- WSGRepRevered3039
				{ 18, 19560 }, -- Outrider's Bow
				{ 19, 19544 }, -- Scout's Blade
				{ 20, 19552 }, -- Legionnaire's Sword
				{ 21, 19568 }, -- Advisor's Gnarled Staff
				{ 23, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepRevered4049
				{ 24, 19559 }, -- Outrider's Bow
				{ 25, 19543 }, -- Scout's Blade
				{ 26, 19551 }, -- Legionnaire's Sword
				{ 27, 19567 }, -- Advisor's Gnarled Staff
				{ 101, "f889rep7" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- WSGRepRevered5059
				{ 103, 19558 }, -- Outrider's Bow
				{ 104, 19542 }, -- Scout's Blade
				{ 105, 19550 }, -- Legionnaire's Sword
				{ 106, 19566 }, -- Advisor's Gnarled Staff
			},
		},
		{ -- WSGRepHonored
			name = _G["FACTION_STANDING_LABEL6"],
			[ALLIANCE_DIFF] = {
				{ 1, "f890rep6" },
				{ 2, "INV_Box_01", nil, "10 - 19", nil }, -- WSGRepHonored1019
				{ 3, 20444 }, -- Sentinel's Medallion
				{ 4, 20428 }, -- Caretaker's Cape
				{ 5, 20431 }, -- Lorekeeper's Ring
				{ 6, 20439 }, -- Protector's Band
				{ 8, "INV_Box_01", nil, "20 - 29", nil }, -- WSGRepHonored2029
				{ 9, 19541 }, -- Sentinel's Medallion
				{ 10, 19533 }, -- Caretaker's Cape
				{ 11, 19525 }, -- Lorekeeper's Ring
				{ 12, 19517 }, -- Protector's Band
				{ 17, "INV_Box_01", nil, "30 - 39", nil }, -- WSGRepHonored3039
				{ 18, 19540 }, -- Sentinel's Medallion
				{ 19, 19532 }, -- Caretaker's Cape
				{ 20, 19524 }, -- Lorekeeper's Ring
				{ 21, 19515 }, -- Protector's Band
				{ 23, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepHonored4049
				{ 24, 19539 }, -- Sentinel's Medallion
				{ 25, 19531 }, -- Caretaker's Cape
				{ 26, 19523 }, -- Lorekeeper's Ring
				{ 27, 19516 }, -- Protector's Band
				{ 28, 17348 }, -- Major Healing Draught
				{ 29, 17351 }, -- Major Mana Draught
				{ 101, "f890rep6" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- WSGRepHonored5059
				{ 103, 19538 }, -- Sentinel's Medallion
				{ 104, 19530 }, -- Caretaker's Cape
				{ 105, 19522 }, -- Lorekeeper's Ring
				{ 106, 19514 }, -- Protector's Band
			},
			[HORDE_DIFF] = {
				{ 1, "f889rep6" },
				{ 2, "INV_Box_01", nil, "10 - 19", nil }, -- WSGRepHonored1019
				{ 3, 20442 }, -- Scout's Medallion
				{ 4, 20427 }, -- Battle Healer's Cloak
				{ 5, 20426 }, -- Advisor's Ring
				{ 6, 20429 }, -- Legionnaire's Band
				{ 8, "INV_Box_01", nil, "20 - 29", nil }, -- WSGRepHonored2029
				{ 9, 19537 }, -- Scout's Medallion
				{ 10, 19529 }, -- Battle Healer's Cloak
				{ 11, 19521 }, -- Advisor's Ring
				{ 12, 19513 }, -- Legionnaire's Band
				{ 17, "INV_Box_01", nil, "30 - 39", nil }, -- WSGRepHonored3039
				{ 18, 19536 }, -- Scout's Medallion
				{ 19, 19528 }, -- Battle Healer's Cloak
				{ 20, 19520 }, -- Advisor's Ring
				{ 21, 19512 }, -- Legionnaire's Band
				{ 23, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepHonored4049
				{ 24, 19535 }, -- Scout's Medallion
				{ 25, 19527 }, -- Battle Healer's Cloak
				{ 26, 19519 }, -- Advisor's Ring
				{ 27, 19511 }, -- Legionnaire's Band
				{ 28, 17348 }, -- Major Healing Draught
				{ 29, 17351 }, -- Major Mana Draught
				{ 101, "f889rep6" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- WSGRepHonored5059
				{ 103, 19534 }, -- Scout's Medallion
				{ 104, 19526 }, -- Battle Healer's Cloak
				{ 105, 19518 }, -- Advisor's Ring
				{ 106, 19510 }, -- Legionnaire's Band
			},
		},
		{ -- WSGRepFriendly
			name = _G["FACTION_STANDING_LABEL5"],
			[ALLIANCE_DIFF] = {
				{ 1, "f890rep5" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- WSGRepFriendly2029
				{ 3,  21568 }, -- Rune of Duty
				{ 4,  21566 }, -- Rune of Perfection
				{ 5,  19062 }, -- Warsong Gulch Field Ration
				{ 6,  19068 }, -- Warsong Gulch Silk Bandage
				{ 8, "INV_Box_01", nil, "30 - 39", nil }, -- WSGRepFriendly3039
				{ 9,  19061 }, -- Warsong Gulch Iron Ration
				{ 10,  19067 }, -- Warsong Gulch Mageweave Bandage
				{ 11,  17349 }, -- Superior Healing Draught
				{ 12, 17352 }, -- Superior Mana Draught
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepFriendly4049
				{ 18,  21567 }, -- Rune of Duty
				{ 19,  21565 }, -- Rune of Perfection
				{ 20,  19060 }, -- Warsong Gulch Enriched Ration
				{ 21,  19066 }, -- Warsong Gulch Runecloth Bandage
			},
			[HORDE_DIFF] = {
				{ 1, "f889rep5" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- WSGRepFriendly2029
				{ 3, 21568 }, -- Rune of Duty
				{ 4, 21566 }, -- Rune of Perfection
				{ 5, 19062 }, -- Warsong Gulch Field Ration
				{ 6, 19068 }, -- Warsong Gulch Silk Bandage
				{ 8, "INV_Box_01", nil, "30 - 39", nil }, -- WSGRepFriendly3039
				{ 9, 19061 }, -- Warsong Gulch Iron Ration
				{ 10, 19067 }, -- Warsong Gulch Mageweave Bandage
				{ 11, 17349 }, -- Superior Healing Draught
				{ 12, 17352 }, -- Superior Mana Draught
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- WSGRepFriendly4049
				{ 18, 21567 }, -- Rune of Duty
				{ 19, 21565 }, -- Rune of Perfection
				{ 20, 19060 }, -- Warsong Gulch Enriched Ration
				{ 21, 19066 }, -- Warsong Gulch Runecloth Bandage
			},
		},
	},
}

data["ArathiBasinForever"] = {
	MapID = 3358,
	AtlasMapID = "ArathiBasin",
	ContentType = PVP_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 2,
	items = {
		{ -- ABRepRevered
			name = _G["FACTION_STANDING_LABEL8"],
			[ALLIANCE_DIFF] = {
				{ 1, "f509rep8" },
				{ 2,  20061 }, -- Highlander's Epaulets
				{ 3,  20060 }, -- Highlander's Lizardhide Shoulders
				{ 4,  20059 }, -- Highlander's Leather Shoulders
				{ 5,  20055 }, -- Highlander's Chain Pauldrons
				{ 6,  20058 }, -- Highlander's Lamellar Spaulders
				{ 7,  20057 }, -- Highlander's Plate Spaulders
				{ 8, 20073 }, -- Cloak of the Honor Guard
				{ 9, 20070 }, -- Sageclaw
				{ 10, 20069 }, -- Ironbark Staff
				{ 17, 20132 }, -- Arathor Battle Tabard
			},
			[HORDE_DIFF] = {
				{ 1, "f510rep8" },
				{ 2, 20176 }, -- Defiler's Epaulets
				{ 3, 20175 }, -- Defiler's Lizardhide Shoulders
				{ 4, 20194 }, -- Defiler's Leather Shoulders
				{ 5, 20158 }, -- Defiler's Chain Pauldrons
				{ 6, 20203 }, -- Defiler's Mail Pauldrons
				{ 7, 20212 }, -- Defiler's Plate Spaulders
				{ 8, 20068 }, -- Deathguard's Cloak
				{ 9, 20214 }, -- Mindfang
				{ 10, 20220 }, -- Ironbark Staff
				{ 17, 20131 }, -- Battle Tabard of the Defilers
			},
		},
		{ -- ABRepRevered
			name = _G["FACTION_STANDING_LABEL7"],
			[ALLIANCE_DIFF] = {
				{ 1, "f509rep7" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- ABRepRevered2029
				{ 3,  20096 }, -- Highlander's Cloth Boots
				{ 4,  20114 }, -- Highlander's Leather Boots
				{ 5,  20102 }, -- Highlander's Lizardhide Boots
				{ 6,  20093 }, -- Highlander's Chain Greaves
				{ 7,  20111 }, -- Highlander's Lamellar Greaves
				{ 8,  20129 }, -- Highlander's Plate Greaves
				{ 10, "INV_Box_01", nil, "30 - 39", nil }, -- ABRepRevered3039
				{ 11,  20095 }, -- Highlander's Cloth Boots
				{ 12,  20113 }, -- Highlander's Leather Boots
				{ 13,  20101 }, -- Highlander's Lizardhide Boots
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- ABRepRevered4049
				{ 18,  20094 }, -- Highlander's Cloth Boots
				{ 19,  20112 }, -- Highlander's Leather Boots
				{ 20,  20100 }, -- Highlander's Lizardhide Boots
				{ 21,  20091 }, -- Highlander's Chain Greaves
				{ 22,  20109 }, -- Highlander's Lamellar Greaves
				{ 23,  20127 }, -- Highlander's Plate Greaves
				{ 24, 20092 }, -- Highlander's Chain Greaves
				{ 25, 20110 }, -- Highlander's Lamellar Greaves
				{ 26, 20128 }, -- Highlander's Plate Greaves
				{ 101, "f509rep7" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- ABRepRevered5059
				{ 103,  20054 }, -- Highlander's Cloth Boots
				{ 104,  20052 }, -- Highlander's Leather Boots
				{ 105,  20053 }, -- Highlander's Lizardhide Boots
				{ 106,  20050 }, -- Highlander's Chain Greaves
				{ 107,  20049 }, -- Highlander's Lamellar Greaves
				{ 108,  20048 }, -- Highlander's Plate Greaves
			},
			[HORDE_DIFF] = {
				{ 1, "f510rep7" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- ABRepRevered2029
				{ 3, 20162 }, -- Defiler's Cloth Boots
				{ 4, 20188 }, -- Defiler's Leather Boots
				{ 5, 20169 }, -- Defiler's Lizardhide Boots
				{ 6, 20157 }, -- Defiler's Chain Greaves
				{ 7, 20201 }, -- Defiler's Mail Greaves
				{ 8, 20210 }, -- Defiler's Plate Greaves
				{ 10, "INV_Box_01", nil, "30 - 39", nil }, -- ABRepRevered3039
				{ 11, 20161 }, -- Defiler's Cloth Boots
				{ 12, 20187 }, -- Defiler's Leather Boots
				{ 13, 20168 }, -- Defiler's Lizardhide Boots
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- ABRepRevered4049
				{ 18, 20160 }, -- Defiler's Cloth Boots
				{ 19, 20189 }, -- Defiler's Leather Boots
				{ 20, 20170 }, -- Defiler's Lizardhide Boots
				{ 21, 20155 }, -- Defiler's Chain Greaves
				{ 22, 20202 }, -- Defiler's Mail Greaves
				{ 23, 20211 }, -- Defiler's Plate Greaves
				{ 24, 20156 }, -- Defiler's Chain Greaves
				{ 25, 20200 }, -- Defiler's Mail Greaves
				{ 26, 20209 }, -- Defiler's Plate Greaves
				{ 101, "f510rep7" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- ABRepRevered5059
				{ 103, 20159 }, -- Defiler's Cloth Boots
				{ 104, 20186 }, -- Defiler's Leather Boots
				{ 105, 20167 }, -- Defiler's Lizardhide Boots
				{ 106, 20154 }, -- Defiler's Chain Greaves
				{ 107, 20199 }, -- Defiler's Mail Greaves
				{ 108, 20208 }, -- Defiler's Plate Greaves
			},
		},
		{ -- ABRepHonored
			name = _G["FACTION_STANDING_LABEL6"],
			[ALLIANCE_DIFF] = {
				{ 1, "f509rep6" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- ABRepHonored2029
				{ 3,  20099 }, -- Highlander's Cloth Girdle
				{ 4,  20117 }, -- Highlander's Leather Girdle
				{ 5,  20105 }, -- Highlander's Lizardhide Girdle
				{ 6,  20090 }, -- Highlander's Chain Girdle
				{ 7,  20108 }, -- Highlander's Lamellar Girdle
				{ 8,  20126 }, -- Highlander's Plate Girdle
				{ 10, "INV_Box_01", nil, "30 - 39", nil }, -- ABRepHonored3039
				{ 11,  20098 }, -- Highlander's Cloth Girdle
				{ 12,  20116 }, -- Highlander's Leather Girdle
				{ 13,  20104 }, -- Highlander's Lizardhide Girdle
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- ABRepHonored4049
				{ 18,  20097 }, -- Highlander's Cloth Girdle
				{ 19,  20115 }, -- Highlander's Leather Girdle
				{ 20,  20103 }, -- Highlander's Lizardhide Girdle
				{ 21,  20088 }, -- Highlander's Chain Girdle
				{ 22,  20106 }, -- Highlander's Lamellar Girdle
				{ 23,  20124 }, -- Highlander's Plate Girdle
				{ 24, 20089 }, -- Highlander's Chain Girdle
				{ 25, 20107 }, -- Highlander's Lamellar Girdle
				{ 26, 20125 }, -- Highlander's Plate Girdle
				{ 101, "f509rep6" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- ABRepHonored5059
				{ 103,  20047 }, -- Highlander's Cloth Girdle
				{ 104,  20045 }, -- Highlander's Leather Girdle
				{ 105,  20046 }, -- Highlander's Lizardhide Girdle
				{ 106,  20043 }, -- Highlander's Chain Girdle
				{ 107,  20042 }, -- Highlander's Lamellar Girdle
				{ 108,  20041 }, -- Highlander's Plate Girdle
			},
			[HORDE_DIFF] = {
				{ 1, "f510rep6" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- ABRepHonored2029
				{ 3, 20164 }, -- Defiler's Cloth Girdle
				{ 4, 20191 }, -- Defiler's Leather Girdle
				{ 5, 20172 }, -- Defiler's Lizardhide Girdle
				{ 6, 20152 }, -- Defiler's Chain Girdle
				{ 7, 20197 }, -- Defiler's Mail Girdle
				{ 8, 20207 }, -- Defiler's Plate Girdle
				{ 10, "INV_Box_01", nil, "30 - 39", nil }, -- ABRepHonored3039
				{ 11, 20166 }, -- Defiler's Cloth Girdle
				{ 12, 20192 }, -- Defiler's Leather Girdle
				{ 13, 20173 }, -- Defiler's Lizardhide Girdle
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- ABRepHonored4049
				{ 18, 20165 }, -- Defiler's Cloth Girdle
				{ 19, 20193 }, -- Defiler's Leather Girdle
				{ 20, 20174 }, -- Defiler's Lizardhide Girdle
				{ 21, 20151 }, -- Defiler's Chain Girdle
				{ 22, 20196 }, -- Defiler's Mail Girdle
				{ 23, 20205 }, -- Defiler's Plate Girdle
				{ 24, 20153 }, -- Defiler's Chain Girdle
				{ 25, 20198 }, -- Defiler's Mail Girdle
				{ 26, 20206 }, -- Defiler's Plate Girdle
				{ 101, "f510rep6" },
				{ 102, "INV_Box_01", nil, "50 - 59", nil }, -- ABRepHonored5059
				{ 103, 20163 }, -- Defiler's Cloth Girdle
				{ 104, 20190 }, -- Defiler's Leather Girdle
				{ 105, 20171 }, -- Defiler's Lizardhide Girdle
				{ 106, 20150 }, -- Defiler's Chain Girdle
				{ 107, 20195 }, -- Defiler's Mail Girdle
				{ 108, 20204 }, -- Defiler's Plate Girdle
			},
		},
		{ -- ABRepFriendly
			name = _G["FACTION_STANDING_LABEL5"],
			[ALLIANCE_DIFF] = {
				{ 1, "f509rep5" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- ABRepFriendly2029
				{ 3,  21119 }, -- Talisman of Arathor
				{ 4,  20226 }, -- Highlander's Field Ration
				{ 5,  20244 }, -- Highlander's Silk Bandage
				{ 7, "INV_Box_01", nil, "30 - 39", nil }, -- ABRepFriendly3039
				{ 8,  21118 }, -- Talisman of Arathor
				{ 9,  20227 }, -- Highlander's Iron Ration
				{ 10,  20237 }, -- Highlander's Mageweave Bandage
				{ 11,  17349 }, -- Superior Healing Draught
				{ 12,  17352 }, -- Superior Mana Draught
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- ABRepFriendly4049
				{ 18,  21117 }, -- Talisman of Arathor
				{ 19,  20225 }, -- Highlander's Enriched Ration
				{ 20,  20243 }, -- Highlander's Runecloth Bandage
				{ 22, "INV_Box_01", nil, "50 - 59", nil }, -- ABRepFriendly5059
				{ 23,  20071 }, -- Talisman of Arathor
			},
			[HORDE_DIFF] = {
				{ 1, "f510rep5" },
				{ 2, "INV_Box_01", nil, "20 - 29", nil }, -- ABRepFriendly2029
				{ 3, 21120 }, -- Defiler's Talisman
				{ 4, 20223 }, -- Defiler's Field Ration
				{ 5, 20235 }, -- Defiler's Silk Bandage
				{ 7, "INV_Box_01", nil, "30 - 39", nil }, -- ABRepFriendly3039
				{ 8, 21116 }, -- Defiler's Talisman
				{ 9, 20224 }, -- Defiler's Iron Ration
				{ 10, 20232 }, -- Defiler's Mageweave Bandage
				{ 11, 17349 }, -- Superior Healing Draught
				{ 12, 17352 }, -- Superior Mana Draught
				{ 17, "INV_Box_01", nil, "40 - 49", nil }, -- ABRepFriendly4049
				{ 18, 21115 }, -- Defiler's Talisman
				{ 19, 20222 }, -- Defiler's Enriched Ration
				{ 20, 20234 }, -- Defiler's Runecloth Bandage
				{ 22, "INV_Box_01", nil, "50 - 59", nil }, -- ABRepFriendly5059
				{ 23, 20072 }, -- Defiler's Talisman
			},
		},
	},
}

data["DarkspearIslandsForever"] = {
	name = AL["Darkspear Islands"],
	ContentType = PVP_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 1,
	items = {
		{ -- DarkspearRepExalted
			name = _G["FACTION_STANDING_LABEL8"],
			[ALLIANCE_DIFF] = {
				{ 1, "f2799rep8" },
				{ 2, 271956 }, -- Theramore Epaulets (item level 65)
				{ 3, 271957 }, -- Theramore Mantle (item level 65)
				{ 4, 271955 }, -- Theramore Pauldrons (item level 65)
				{ 5, 272957 }, -- Theramore Shoulderguards (item level 65)
				{ 6, 271953 }, -- Theramore Shoulderpads (item level 65)
				{ 7, 271954 }, -- Theramore Shoulders (item level 65)
				{ 8, 271959 }, -- Theramore Spaulders (item level 65)
				{ 16, 271940 }, -- Theramore Gauntlets (item level 65)
				{ 17, 271941 }, -- Theramore Gauntlets (item level 55)
				{ 18, 271948 }, -- Theramore Gloves (item level 65)
				{ 19, 271949 }, -- Theramore Gloves (item level 55)
				{ 20, 271950 }, -- Theramore Handguards (item level 65)
				{ 21, 271951 }, -- Theramore Handguards (item level 55)
				{ 22, 271945 }, -- Theramore Handwraps (item level 65)
				{ 23, 271946 }, -- Theramore Handwraps (item level 55)
			},
			[HORDE_DIFF] = {
				{ 1, "f2798rep8" },
				{ 2, 272106 }, -- Darkspear Epaulets (item level 65)
				{ 3, 272107 }, -- Darkspear Mantle (item level 65)
				{ 4, 272105 }, -- Darkspear Pauldrons (item level 65)
				{ 5, 272958 }, -- Darkspear Shoulderguards (item level 65)
				{ 6, 272103 }, -- Darkspear Shoulderpads (item level 65)
				{ 7, 272104 }, -- Darkspear Shoulders (item level 65)
				{ 8, 272108 }, -- Darkspear Spaulders (item level 65)
				{ 16, 272095 }, -- Raider Gauntlets (item level 65)
				{ 17, 272096 }, -- Raider Gauntlets (item level 55)
				{ 18, 272099 }, -- Raider Gloves (item level 65)
				{ 19, 272100 }, -- Raider Gloves (item level 55)
				{ 20, 272101 }, -- Raider Handguards (item level 65)
				{ 21, 272102 }, -- Raider Handguards (item level 55)
				{ 22, 272097 }, -- Raider Handwraps (item level 65)
				{ 23, 272098 }, -- Raider Handwraps (item level 55)
			},
		},
		{ -- DarkspearRepRevered
			name = _G["FACTION_STANDING_LABEL7"],
			[ALLIANCE_DIFF] = {
				{ 1, "f2799rep7" },
				{ 2, 271924 }, -- Rebels' Rugged Reaper (item level 63)
				{ 3, 271925 }, -- Rebels' Rugged Reaper (item level 53)
				{ 4, 271926 }, -- Rebels' Rugged Reaper (item level 43)
				{ 6, 271928 }, -- Clever Expeditionary's Spellblade (item level 63)
				{ 7, 271929 }, -- Clever Expeditionary's Spellblade (item level 53)
				{ 8, 271930 }, -- Clever Expeditionary's Spellblade (item level 43)
				{ 10, 271936 }, -- Guerrilla's Jagged Mace (item level 63)
				{ 11, 271937 }, -- Guerrilla's Jagged Mace (item level 53)
				{ 12, 271938 }, -- Guerrilla's Jagged Mace (item level 43)
				{ 16, 271932 }, -- Insurgent's Manifesto (item level 63)
				{ 17, 271933 }, -- Insurgent's Manifesto (item level 53)
				{ 18, 271934 }, -- Insurgent's Manifesto (item level 43)
			},
			[HORDE_DIFF] = {
				{ 1, "f2798rep7" },
				{ 2, 272079 }, -- Darkspear Raider's Reaper (item level 63)
				{ 3, 272080 }, -- Darkspear Raider's Reaper (item level 53)
				{ 4, 272081 }, -- Darkspear Raider's Reaper (item level 43)
				{ 5, 272082 }, -- Darkspear Raider's Reaper (item level 33)
				{ 7, 272083 }, -- Darkspear Insurgent's Spellblade (item level 63)
				{ 8, 272084 }, -- Darkspear Insurgent's Spellblade (item level 53)
				{ 9, 272085 }, -- Darkspear Insurgent's Spellblade (item level 43)
				{ 10, 272086 }, -- Darkspear Insurgent's Spellblade (item level 33)
				{ 12, 272091 }, -- Darkspear Skirmisher's Bludgeon (item level 63)
				{ 13, 272092 }, -- Darkspear Skirmisher's Bludgeon (item level 53)
				{ 14, 272093 }, -- Darkspear Skirmisher's Bludgeon (item level 43)
				{ 15, 272094 }, -- Darkspear Skirmisher's Bludgeon (item level 33)
				{ 17, 272087 }, -- Tome of the Darkspear Prophecy (item level 63)
				{ 18, 272088 }, -- Tome of the Darkspear Prophecy (item level 53)
				{ 19, 272089 }, -- Tome of the Darkspear Prophecy (item level 43)
				{ 20, 272090 }, -- Tome of the Darkspear Prophecy (item level 33)
			},
		},
		{ -- DarkspearRepHonored
			name = _G["FACTION_STANDING_LABEL6"],
			[ALLIANCE_DIFF] = {
				{ 1, "f2799rep6" },
				{ 2, 271917 }, -- Seal of the Expedition (item level 63)
				{ 3, 271918 }, -- Seal of the Expedition (item level 53)
				{ 4, 271919 }, -- Seal of the Expedition (item level 43)
				{ 6, 271913 }, -- Militant's Band (item level 63)
				{ 7, 271914 }, -- Militant's Band (item level 53)
				{ 8, 271915 }, -- Militant's Band (item level 43)
				{ 10, 271908 }, -- Theramore Signet (item level 63)
				{ 11, 271909 }, -- Theramore Signet (item level 53)
				{ 12, 271910 }, -- Theramore Signet (item level 43)
				{ 16, 271907 }, -- Expeditionary's Cape (item level 63)
				{ 17, 271921 }, -- Expeditionary's Cape (item level 53)
				{ 18, 271922 }, -- Expeditionary's Cape (item level 43)
			},
			[HORDE_DIFF] = {
				{ 1, "f2798rep6" },
				{ 2, 272072 }, -- Darkspear Warding Pendant (item level 63)
				{ 3, 272073 }, -- Darkspear Warding Pendant (item level 53)
				{ 4, 272074 }, -- Darkspear Warding Pendant (item level 43)
				{ 5, 272075 }, -- Darkspear Warding Pendant (item level 33)
				{ 7, 272068 }, -- Darkspear Signet (item level 63)
				{ 8, 272069 }, -- Darkspear Signet (item level 53)
				{ 9, 272070 }, -- Darkspear Signet (item level 43)
				{ 10, 272071 }, -- Darkspear Signet (item level 33)
				{ 12, 272064 }, -- Insurgent's Band (item level 63)
				{ 13, 272065 }, -- Insurgent's Band (item level 53)
				{ 14, 272066 }, -- Insurgent's Band (item level 43)
				{ 15, 272067 }, -- Insurgent's Band (item level 33)
				{ 17, 272063 }, -- Darkspear Raider's Cloak (item level 63)
				{ 18, 272076 }, -- Darkspear Raider's Cloak (item level 53)
				{ 19, 272077 }, -- Darkspear Raider's Cloak (item level 43)
				{ 20, 272078 }, -- Darkspear Raider's Cloak (item level 33)
			},
		},
		{ -- DarkspearRepFriendly
			name = _G["FACTION_STANDING_LABEL5"],
			[ALLIANCE_DIFF] = {
				{ 1, "f2799rep5" },
				{ 2, 271903 }, -- Enriched Seal (item level 53)
				{ 3, 271905 }, -- Enriched Seal (item level 38)
				{ 5, 271906 }, -- Volunteer's Lucky Seal (item level 53)
				{ 6, 271904 }, -- Volunteer's Lucky Seal (item level 38)
			},
			[HORDE_DIFF] = {
				{ 1, "f2798rep5" },
				{ 2, 272061 }, -- Darkspear Voodoo Seal (item level 53)
				{ 3, 272059 }, -- Darkspear Voodoo Seal (item level 38)
				{ 5, 272060 }, -- Relentless Raider's Seal (item level 53)
				{ 6, 272062 }, -- Relentless Raider's Seal (item level 38)
			},
		},
		{ -- DarkspearQuests
			name = AL["Quest Rewards"],
			[ALLIANCE_DIFF] = {
				{ 1, 274895 }, -- Darkspear Islands Mark of Honor
				{ 2, 285168 }, -- Theramore Basic Care Package
				{ 3, 285169 }, -- Theramore Standard Care Package
				{ 4, 285170 }, -- Theramore Advanced Care Package
			},
			[HORDE_DIFF] = {
				{ 1, 274895 }, -- Darkspear Islands Mark of Honor
				{ 2, 285171 }, -- Darkspear Basic Care Package
				{ 3, 285172 }, -- Darkspear Standard Care Package
				{ 4, 285173 }, -- Darkspear Advanced Care Package
			},
		},
	},
}

data["ClassSetsForever"] = {
	name = AL["Class Sets"],
	ContentType = GENERAL_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = SET_ITTYPE,
	ContentPhase = 2,
	items = {
		{ -- Epic
			name = ALIL["Epic"],
			ContentPhase = 2,
			[ALLIANCE_DIFF] = {
				{ 1, 392 }, -- Warlock (Threads)
				{ 2, 389 }, -- Priest (Raiment)
				{ 3, 2074 }, -- Priest (Investiture)
				{ 4, 388 }, -- Mage (Regalia)
				{ 5, 394 }, -- Rogue (Vestments)
				{ 6, 397 }, -- Druid (Sanctuary)
				{ 7, 2077 }, -- Druid (Refuge)
				{ 8, 2078 }, -- Druid (Wildhide)
				{ 9, 395 }, -- Hunter (Pursuit)
				{ 10, 384 }, -- Warrior (Battlegear)
				{ 11, 402 }, -- Paladin (Aegis)
				{ 12, 2087 }, -- Paladin (Vindication)
				{ 13, 2089 }, -- Shaman (Earthshaker)
				{ 14, 2093 }, -- Shaman (Wartide)
				{ 15, 2097 }, -- Shaman (Thunderfist)
			},

			[HORDE_DIFF] = {
				{ 1, 391 }, -- Warlock (Threads)
				{ 2, 390 }, -- Priest (Raiment)
				{ 3, 2073 }, -- Priest (Investiture)
				{ 4, 387 }, -- Mage (Regalia)
				{ 5, 393 }, -- Rogue (Vestments)
				{ 6, 398 }, -- Druid (Sanctuary)
				{ 7, 2076 }, -- Druid (Refuge)
				{ 8, 2079 }, -- Druid (Wildhide)
				{ 9, 396 }, -- Hunter (Pursuit)
				{ 10, 383 }, -- Warrior (Battlegear)
				{ 11, 2083 }, -- Paladin (Aegis)
				{ 12, 2085 }, -- Paladin (Vindication)
				{ 13, 386 }, -- Shaman (Earthshaker)
				{ 14, 2091 }, -- Shaman (Wartide)
				{ 15, 2095 }, -- Shaman (Thunderfist)
			},
		},
		{ -- Rare
			name = ALIL["Rare"],
			ContentPhase = 2,
			[ALLIANCE_DIFF] = {
				{ 1, 346 }, -- Warlock (Threads)
				{ 2, 344 }, -- Priest (Raiment)
				{ 3, 2075 }, -- Priest (Investiture)
				{ 4, 343 }, -- Mage (Regalia)
				{ 5, 348 }, -- Rogue (Vestments)
				{ 6, 381 }, -- Druid (Sanctuary)
				{ 7, 551 }, -- Druid (Refuge)
				{ 8, 2081 }, -- Druid (Wildhide)
				{ 9, 362 }, -- Hunter (Pursuit)
				{ 10, 282 }, -- Warrior (Battlegear)
				{ 11, 401 }, -- Paladin (Aegis)
				{ 12, 2086 }, -- Paladin (Vindication)
				{ 13, 2088 }, -- Shaman (Earthshaker)
				{ 14, 2092 }, -- Shaman (Wartide)
				{ 15, 2096 }, -- Shaman (Thunderfist)
			},

			[HORDE_DIFF] = {
				{ 1, 345 }, -- Warlock (Threads)
				{ 2, 549 }, -- Priest (Raiment)
				{ 3, 2072 }, -- Priest (Investiture)
				{ 4, 546 }, -- Mage (Regalia)
				{ 5, 522 }, -- Rogue (Vestments)
				{ 6, 382 }, -- Druid (Sanctuary)
				{ 7, 539 }, -- Druid (Refuge)
				{ 8, 2080 }, -- Druid (Wildhide)
				{ 9, 361 }, -- Hunter (Pursuit)
				{ 10, 281 }, -- Warrior (Battlegear)
				{ 11, 2082 }, -- Paladin (Aegis)
				{ 12, 2084 }, -- Paladin (Vindication)
				{ 13, 301 }, -- Shaman (Earthshaker)
				{ 14, 2090 }, -- Shaman (Wartide)
				{ 15, 2094 }, -- Shaman (Thunderfist)
			},
		},
	},
}

data["ArmorForever"] = {
	name = AL["Armor"],
	ContentType = GENERAL_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 2,
	NewPage = "2026-12-02", -- NEW in the page list until opened
	items = {
		{ -- PremierArmorWristWaist
			name = AL["Premier Wrists and Belts"],
			[ALLIANCE_DIFF] = {
				{ 1, 272795 }, -- Premier Dreadweave Bracers
				{ 2, 273444 }, -- Premier Mooncloth Cuffs
				{ 3, 272702 }, -- Premier Silk Cuffs
				{ 4, 272811 }, -- Premier Voidcloth Cuffs
				{ 5, 272707 }, -- Premier Beasthide Armsplints
				{ 6, 272834 }, -- Premier Dreamhide Armsplints
				{ 7, 272706 }, -- Premier Leather Bracers
				{ 8, 272835 }, -- Premier Lunarhide Armsplints
				{ 9, 272830 }, -- Premier Chainmail Armguards
				{ 10, 274182 }, -- Premier Flatmail Wristguards
				{ 11, 274223 }, -- Premier Linkmail Wristguards
				{ 12, 274215 }, -- Premier Scalemail Wristguards
				{ 13, 272721 }, -- Premier Chevalier Armsplints
				{ 14, 273364 }, -- Premier Luminous Armsplints
				{ 15, 272828 }, -- Premier Plate Wristguards
				{ 16, 272797 }, -- Premier Dreadweave Belt
				{ 17, 273449 }, -- Premier Mooncloth Cord
				{ 18, 272700 }, -- Premier Silk Sash
				{ 19, 272813 }, -- Premier Voidcloth Cord
				{ 20, 272711 }, -- Premier Beasthide Girdle
				{ 21, 273378 }, -- Premier Dreamhide Girdle
				{ 22, 272710 }, -- Premier Leather Belt
				{ 23, 273369 }, -- Premier Lunarhide Girdle
				{ 24, 272712 }, -- Premier Chainmail Girdle
				{ 25, 274214 }, -- Premier Flatmail Girdle
				{ 26, 274224 }, -- Premier Linkmail Girdle
				{ 27, 274225 }, -- Premier Scalemail Girdle
				{ 28, 272720 }, -- Premier Chevalier Cinch
				{ 29, 273366 }, -- Premier Luminous Cinch
				{ 30, 273325 }, -- Premier Plate Girdle
			},
			[HORDE_DIFF] = {
				{ 1, 272551 }, -- Premier Felweave Bracers
				{ 2, 272454 }, -- Premier Magus Cuffs
				{ 3, 272567 }, -- Premier Satin Cuffs
				{ 4, 273450 }, -- Premier Silken Cuffs
				{ 5, 272582 }, -- Premier Dragonhide Armguards
				{ 6, 272461 }, -- Premier Kodohide Armguards
				{ 7, 272465 }, -- Premier Shadowhide Armguards
				{ 8, 273381 }, -- Premier Wyrmhide Armguards
				{ 9, 272483 }, -- Premier Chain Bracers
				{ 10, 272497 }, -- Premier Linked Wristguards
				{ 11, 273353 }, -- Premier Mail Wristguards
				{ 12, 273361 }, -- Premier Ringmail Wristguards
				{ 13, 274257 }, -- Premier Lamellar Armsplints
				{ 14, 272579 }, -- Premier Mortarplate Bracers
				{ 15, 274229 }, -- Premier Scaled Armsplints
				{ 16, 272550 }, -- Premier Felweave Belt
				{ 17, 272456 }, -- Premier Magus Belt
				{ 18, 272566 }, -- Premier Satin Sash
				{ 19, 275437 }, -- Premier Silken Sash
				{ 20, 272463 }, -- Premier Dragonhide Waistband
				{ 21, 273367 }, -- Premier Kodohide Waistband
				{ 22, 272468 }, -- Premier Shadowhide Girdle
				{ 23, 273388 }, -- Premier Wyrmhide Waistband
				{ 24, 272494 }, -- Premier Chain Girdle
				{ 25, 273352 }, -- Premier Linked Girdle
				{ 26, 273372 }, -- Premier Mail Girdle
				{ 27, 273362 }, -- Premier Ringmail Girdle
				{ 28, 274259 }, -- Premier Lamellar Cinch
				{ 29, 273324 }, -- Premier Mortarplate Girdle
				{ 30, 274228 }, -- Premier Scaled Cinch
			},
		},
		{ -- PremierArmorOther
			name = AL["Premier Armor, Cloaks and Seals"],
			[ALLIANCE_DIFF] = {
				{ 1, 272727 }, -- Premier Leather Veil
				{ 2, 272729 }, -- Premier Leather Spaulders
				{ 4, 272699 }, -- Premier Sergeant's Cape
				{ 5, 272698 }, -- Premier Sergeant's Cloak
				{ 7, 272694 }, -- Private's Tabard
				{ 8, 272695 }, -- Knight's Colors
				{ 16, 275229 }, -- Premier Emboldened Shoulder Seal
				{ 17, 275238 }, -- Premier Emboldened Chest Seal
				{ 18, 275239 }, -- Premier Emboldened Hands Seal
				{ 19, 275240 }, -- Premier Emboldened Wrist Seal
				{ 20, 275241 }, -- Premier Emboldened Head Seal
				{ 21, 275242 }, -- Premier Emboldened Legs Seal
				{ 22, 275243 }, -- Premier Emboldened Feet Seal
				{ 23, 275244 }, -- Premier Emboldened Belt Seal
			},
			[HORDE_DIFF] = {
				{ 1, 272491 }, -- Premier Chain Headguard
				{ 2, 272480 }, -- Premier Mortarplate Headguard
				{ 3, 272640 }, -- Premier Chain Shoulders
				{ 4, 272637 }, -- Premier Mortarplate Shoulders
				{ 5, 272548 }, -- Premier Felweave Robe
				{ 6, 272553 }, -- Premier Felweave Gloves
				{ 8, 272589 }, -- Premier Sergeant's Cape
				{ 9, 272578 }, -- Premier Sergeant's Cloak
				{ 11, 272449 }, -- Scout's Tabard
				{ 12, 272450 }, -- Stone Guard's Herald
				{ 16, 275229 }, -- Premier Emboldened Shoulder Seal
				{ 17, 275238 }, -- Premier Emboldened Chest Seal
				{ 18, 275239 }, -- Premier Emboldened Hands Seal
				{ 19, 275240 }, -- Premier Emboldened Wrist Seal
				{ 20, 275241 }, -- Premier Emboldened Head Seal
				{ 21, 275242 }, -- Premier Emboldened Legs Seal
				{ 22, 275243 }, -- Premier Emboldened Feet Seal
				{ 23, 275244 }, -- Premier Emboldened Belt Seal
			},
		},
	},
}

data["WeaponsForever"] = {
	name = AL["Weapons"],
	ContentType = GENERAL_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 2,
	NewPage = "2026-12-02", -- NEW in the page list until opened
	items = {
		{ -- PremierWeapons
			name = AL["Premier Weapons"],
			[ALLIANCE_DIFF] = {
				{ 1, 272843 }, -- Premier Grand Marshal's Dirk
				{ 2, 272839 }, -- Premier Grand Marshal's Handaxe
				{ 3, 272845 }, -- Premier Grand Marshal's Left Hand Blade
				{ 4, 272693 }, -- Premier Grand Marshal's Longsword
				{ 5, 272856 }, -- Premier Grand Marshal's Mageblade
				{ 6, 272847 }, -- Premier Grand Marshal's Punisher
				{ 7, 272844 }, -- Premier Grand Marshal's Right Hand Blade
				{ 8, 272859 }, -- Premier Grand Marshal's Swiftblade
				{ 9, 272857 }, -- Premier Grand Marshal's Warhammer
				{ 11, 272841 }, -- Premier Grand Marshal's Bullseye
				{ 12, 272846 }, -- Premier Grand Marshal's Hand Cannon
				{ 13, 272842 }, -- Premier Grand Marshal's Repeater
				{ 16, 272848 }, -- Premier Grand Marshal's Battle Hammer
				{ 17, 272851 }, -- Premier Grand Marshal's Claymore
				{ 18, 272858 }, -- Premier Grand Marshal's Demolisher
				{ 19, 272849 }, -- Premier Grand Marshal's Glaive
				{ 20, 272850 }, -- Premier Grand Marshal's Stave
				{ 21, 272840 }, -- Premier Grand Marshal's Sunderer
				{ 23, 272838 }, -- Premier Grand Marshal's Aegis
				{ 24, 278468 }, -- Premier Grand Marshal's Barricade
				{ 26, 278158 }, -- Premier Grand Marshal's Tome of Power
				{ 27, 278157 }, -- Premier Grand Marshal's Tome of Restoration
			},
			[HORDE_DIFF] = {
				{ 1, 272681 }, -- Premier High Warlord's Battle Mace
				{ 2, 272452 }, -- Premier High Warlord's Blade
				{ 3, 272600 }, -- Premier High Warlord's Bludgeon
				{ 4, 272592 }, -- Premier High Warlord's Cleaver
				{ 5, 272598 }, -- Premier High Warlord's Left Claw
				{ 6, 272684 }, -- Premier High Warlord's Quickblade
				{ 7, 272596 }, -- Premier High Warlord's Razor
				{ 8, 272597 }, -- Premier High Warlord's Right Claw
				{ 9, 272683 }, -- Premier High Warlord's Spellblade
				{ 11, 272595 }, -- Premier High Warlord's Crossbow
				{ 12, 272594 }, -- Premier High Warlord's Recurve
				{ 13, 272599 }, -- Premier High Warlord's Street Sweeper
				{ 16, 272593 }, -- Premier High Warlord's Battle Axe
				{ 17, 272682 }, -- Premier High Warlord's Destroyer
				{ 18, 272604 }, -- Premier High Warlord's Greatsword
				{ 19, 272602 }, -- Premier High Warlord's Pig Sticker
				{ 20, 272601 }, -- Premier High Warlord's Pulverizer
				{ 21, 272603 }, -- Premier High Warlord's War Staff
				{ 23, 278469 }, -- Premier High Warlord's Barricade
				{ 24, 272591 }, -- Premier High Warlord's Shield Wall
				{ 26, 272685 }, -- Premier High Warlord's Tome of Destruction
				{ 27, 272686 }, -- Premier High Warlord's Tome of Mending
			},
		},
	},
}

data["PvPMountsForever"] = {
	name = ALIL["Mounts"],
	ContentType = GENERAL_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 2,
	CorrespondingFields = private.MOUNTS_LINK,
	items = {
		{ -- PvPMountsPvP
			name = ALIL["Mounts"],
			[ALLIANCE_DIFF] = {
				{ 1,  19030 }, -- Stormpike Battle Charger
				{ 3,  18244 }, -- Black War Ram
				{ 4,  18243 }, -- Black Battlestrider
				{ 5,  18241 }, -- Black War Steed Bridle
				{ 6,  18242 }, -- Reins of the Black War Tiger
			},
			[HORDE_DIFF] = {
				{ 1, 19029 }, -- Horn of the Frostwolf Howler
				{ 3, 18245 }, -- Horn of the Black War Wolf
				{ 4, 18247 }, -- Black War Kodo
				{ 5, 18246 }, -- Whistle of the Black War Raptor
				{ 6, 18248 }, -- Red Skeletal Warhorse
			},
		},
	},
}

data["InsigniaForever"] = {
	name = AL["Insignia"],
	ContentType = GENERAL_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 2,
	NewPage = "2026-12-02", -- NEW in the page list until opened
	items = {
		{ -- PremierInsignia
			name = AL["Premier Insignia"],
			[ALLIANCE_DIFF] = {
				{ 1, 274445 }, -- Greater Insignia of the Alliance
				{ 2, 274969 }, -- Premier Master Sergeant's Insignia
			},
			[HORDE_DIFF] = {
				{ 1, 274444 }, -- Greater Insignia of the Horde
				{ 2, 274968 }, -- Premier Senior Sergeant's Insignia
			},
		},
	},
}

