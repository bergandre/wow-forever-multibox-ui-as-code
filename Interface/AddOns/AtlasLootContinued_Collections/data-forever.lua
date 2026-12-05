if AtlasLoot:GameVersion_LT(AtlasLoot.FOREVER_VERSION_NUM) then return end
-----------------------------------------------------------------------
-- Upvalued Lua API.
-----------------------------------------------------------------------
local _G = getfenv(0)
local select = _G.select
local string = _G.string
local format = string.format

-- WoW
local function C_Map_GetAreaInfo(id)
	local d = C_Map.GetAreaInfo(id)
	return d or "GetAreaInfo"..id
end

-- ----------------------------------------------------------------------------
-- AddOn namespace.
-- ----------------------------------------------------------------------------
local addonname, private = ...
local AtlasLoot = _G.AtlasLoot

local data = AtlasLoot.ItemDB:Add(addonname, 1, 0)

local AL = AtlasLoot.Locales
local ALIL = AtlasLoot.IngameLocales

local GetForVersion = AtlasLoot.ReturnForGameVersion

local NORMAL_DIFF = data:AddDifficulty("NORMAL", nil, nil, nil, true)
local HEROIC_DIFF = data:AddDifficulty("HEROIC", nil, nil, nil, true)

local RARE_DIFF = data:AddDifficulty(AL["Rare"],"rare",0)
local EPIC_DIFF = data:AddDifficulty(AL["Epic"],"rare",0)
local T1_DIFF = data:AddDifficulty(AL["Tier 1"],"rare",0)
local PVP_DIFF = data:AddDifficulty(AL["PVP"],"rare",0)

local CLOTH_DIFF = data:AddDifficulty(AL["Cloth"],"rare",0)
local LEATHER_DIFF = data:AddDifficulty(AL["Leather"],"rare",0)
local MAIL_DIFF = data:AddDifficulty(AL["Mail"],"rare",0)
local PLATE_DIFF = data:AddDifficulty(AL["Plate"],"rare",0)

local RAID10_DIFF = data:AddDifficulty("10RAID")
local RAID10H_DIFF = data:AddDifficulty("10RAIDH")
local RAID25_DIFF = data:AddDifficulty("25RAID")
local RAID25H_DIFF = data:AddDifficulty("25RAIDH")

local VENDOR_DIFF = data:AddDifficulty(AL["Vendor"], "vendor", 0)
local T10_1_DIFF = data:AddDifficulty(AL["10H / 25 / 25H"], "T10_1", 0)
local T10_2_DIFF = data:AddDifficulty(AL["25 Raid Heroic"], "T10_2", 0)

local ALLIANCE_DIFF, HORDE_DIFF, LOAD_DIFF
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

local QUEST_EXTRA_ITTYPE = data:AddExtraItemTableType("Quest")
local PRICE_EXTRA_ITTYPE = data:AddExtraItemTableType("Price")
local SET_EXTRA_ITTYPE = data:AddExtraItemTableType("Set")

local SOD_CONTENT = data:AddContentType(AL["Seasonal"], ATLASLOOT_RAID20_COLOR)
local VENDOR_CONTENT = data:AddContentType(AL["Vendor"], ATLASLOOT_DUNGEON_COLOR)
local SET_CONTENT = data:AddContentType(AL["Sets"], ATLASLOOT_PVP_COLOR)
--local WORLD_BOSS_CONTENT = data:AddContentType(AL["World Bosses"], ATLASLOOT_WORLD_BOSS_COLOR)
local COLLECTIONS_CONTENT = data:AddContentType(AL["Collections"], ATLASLOOT_COLLECTIONS_COLOR)
local WORLD_EVENT_CONTENT = data:AddContentType(AL["World Events"], ATLASLOOT_SEASONALEVENTS_COLOR)

-- colors
local BLUE = "|cff6666ff%s|r"
--local GREY = "|cff999999%s|r"
local GREEN = "|cff66cc33%s|r"
local _RED = "|cffcc6666%s|r"
local PURPLE = "|cff9900ff%s|r"
--local WHIT = "|cffffffff%s|r"

data["ZGSetsForever"] = {
	name = format(AL["%s Sets"], C_Map_GetAreaInfo(1977)),
	ContentType = SET_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = SET_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	ContentPhase = 4,
	items = {
		{
			name = format(AL["%s Sets"], C_Map_GetAreaInfo(1977)),
			[ALLIANCE_DIFF] = {
				{ 1,  481 }, -- Warlock
				{ 3,  480 }, -- Priest
				{ 16, 482 }, -- Mage
				{ 5,  478 }, -- Rogue
				{ 20, 479 }, -- Druid
				{ 7,  477 }, -- Hunter
				{ 9,  474 }, -- Warrior
				{ 24, 475 }, -- Paladin
			},
			[HORDE_DIFF] = {
				GetItemsFromDiff = ALLIANCE_DIFF,
				{ 22, 476 }, -- Shaman
				{ 24 }, -- Paladin
			},
		},
	},
}

data["AQSetsForever"] = {
	name = format(AL["%s Sets"], C_Map_GetAreaInfo(3428)),
	ContentType = SET_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = SET_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	ContentPhase = 5,
	items = {
		{ -- AQ20
			name = format(AL["%s Sets"], C_Map_GetAreaInfo(3428).." 20"),
			[ALLIANCE_DIFF] = {
				{ 1,  500 }, -- Warlock
				{ 3,  508 }, -- Priest
				{ 16, 504 }, -- Mage
				{ 5,  498 }, -- Rogue
				{ 20, 494 }, -- Druid
				{ 7,  510 }, -- Hunter
				{ 9,  495 }, -- Warrior
				{ 24, 506 }, -- Paladin
			},
			[HORDE_DIFF] = {
				GetItemsFromDiff = ALLIANCE_DIFF,
				{ 22, 502 }, -- Shaman
				{ 24 }, -- Paladin
			},
		},
		{ -- AQ40
			name = format(AL["%s Sets"], C_Map_GetAreaInfo(3428).." 40"),
			[ALLIANCE_DIFF] = {
				{ 1,  499 }, -- Warlock
				{ 3,  507 }, -- Priest
				{ 16, 503 }, -- Mage
				{ 5,  497 }, -- Rogue
				{ 20, 493 }, -- Druid
				{ 7,  509 }, -- Hunter
				{ 9,  496 }, -- Warrior
				{ 24, 505 }, -- Paladin
			},
			[HORDE_DIFF] = {
				GetItemsFromDiff = ALLIANCE_DIFF,
				{ 22, 501 }, -- Shaman
				{ 24 }, -- Paladin
			},
		},
	},
}

data["MiscSetsForever"] = {
	name = format(AL["%s Sets"], AL["Misc"]),
	ContentType = SET_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = SET_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- Cloth
			name = ALIL["Cloth"],
			[NORMAL_DIFF] = {
				{ 1,  421 }, -- Bloodvine Garb / 65
				{ 2,  520 }, -- Ironweave Battlesuit / 61-63
				{ 3,  122 }, -- Necropile Raiment / 61
				{ 4,  81 }, -- Twilight Trappings / 61
				{ 5,  492 }, -- Twilight Trappings / 60
			},
		},
		{ -- Leather
			name = ALIL["Leather"],
			[NORMAL_DIFF] = {
				{ 1,  442 }, -- Blood Tiger Harness / 65
				{ 2,  441 }, -- Primal Batskin / 65
				{ 3,  121 }, -- Cadaverous Garb / 61
				{ 4,  142 }, -- Stormshroud Armor / 55-62
				{ 5,  141 }, -- Volcanic Armor / 54-61
				{ 6,  143 }, -- Devilsaur Armor / 58-60
				{ 7,  144 }, -- Ironfeather Armor / 54-58
				{ 9,  161 }, -- Defias Leather / 18-24
				{ 10,  162 }, -- Embrace of the Viper / 19-23
				{ 16,  221 }, -- Garb of Thero-shan / 32-42
			},
		},
		{ -- Mail
			name = ALIL["Mail"],
			[NORMAL_DIFF] = {
				{ 1,  443 }, -- Bloodsoul Embrace / 65
				{ 2,  123 }, -- Bloodmail Regalia / 61
				{ 3,  489 }, -- Black Dragon Mail / 58-62
				{ 4,  491 }, -- Blue Dragon Mail / 57-60
				{ 5,  1 }, -- The Gladiator / 57
				{ 6,  490 }, -- Green Dragon Mail / 52-56
				{ 7,  163 }, -- Chain of the Scarlet Crusade / 35-43
			},
		},
		{ -- Plate
			name = ALIL["Plate"],
			[NORMAL_DIFF] = {
				{ 1,  444 }, -- The Darksoul / 65
				{ 2,  124 }, -- Deathbone Guardian / 61
				{ 3,  321 }, -- Imperial Plate / 53-61
			},
		},
		{ -- Misc
			name = format(AL["%s Sets"], AL["Misc"]),
			[NORMAL_DIFF] = {
				-- Fist weapons
				-- Swords
				{ 3,  41 }, -- Dal'Rend's Arms
				-- Dagger / Mace
				{ 5,  65 }, -- Spider's Kiss
				-- Trinket
			},
		},
	},
}

data["WorldEpicsForever"] = {
	name = AL["World Epics"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.WORLD_EPICS,
	items = {
		{
			name = AL["One-Handed Weapons"],
			[NORMAL_ITTYPE] = {
				-- Mace
				{ 1, 2243 }, -- Hand of Edward the Odd
				{ 2, 810 }, -- Hammer of the Northern Wind
				{ 3, 868 }, -- Ardent Custodian
				-- Axe
				{ 7, 811 }, -- Axe of the Deep Woods
				{ 8, 871 }, -- Flurry Axe
				-- Sword
				{ 16, 1728 }, -- Teebu's Blazing Longsword
				{ 18, 2244 }, -- Krol Blade
				{ 19, 809 }, -- Bloodrazor
				{ 20, 869 }, -- Dazzling Longsword
				-- Dagger
				{ 22, 14555 }, -- Alcor's Sunrazor
				{ 23, 2163 }, -- Shadowblade
				{ 24, 2164 }, -- Gut Ripper
			},
		},
		{
			name = AL["Two-Handed Weapons"],
			[NORMAL_ITTYPE] = {
				-- Axe
				{ 1, 2801 }, -- Blade of Hanna
				{ 2, 647 }, -- Destiny
				{ 3, 2291 }, -- Kang the Decapitator
				{ 4, 870 }, -- Fiery War Axe
				-- Mace
				{ 6, 2915 }, -- Taran Icebreaker
				-- Sword
				{ 16, 1263 }, -- Brain Hacker
				{ 17, 1982 }, -- Nightblade
				-- Staff
				{ 21, 944 }, -- Elemental Mage Staff
				{ 22, 812 }, -- Glowing Brightwood Staff
				{ 23, 943 }, -- Warden Staff
				{ 24, 873 }, -- Staff of Jordan
			},
		},
		{
			name = AL["Ranged Weapons"].." & "..ALIL["Shield"],
			[NORMAL_ITTYPE] = {
				-- Bow
				{ 1, 2824 }, -- Hurricane
				{ 2, 2825 }, -- Bow of Searing Arrows
				-- Gun
				{ 4, 2099 }, -- Dwarven Hand Cannon
				{ 5, 2100 }, -- Precisely Calibrated Boomstick
				-- Shield
				{ 16, 1168 }, -- Skullflame Shield
				{ 17, 1979 }, -- Wall of the Dead
				{ 18, 1169 }, -- Blackskull Shield
				{ 19, 1204 }, -- The Green Tower
			},
		},
		{
			name = ALIL["Trinket"].." & "..ALIL["Finger"].." & "..ALIL["Neck"],
			[NORMAL_ITTYPE] = {
				-- Trinket
				{ 1, 14557 }, -- The Lion Horn of Stormwind
				{ 2, 833 }, -- Lifestone
				-- Neck
				{ 6,  14558 }, -- Lady Maye's Pendant
				{ 7,  1443 }, -- Jeweled Amulet of Cainwyn
				{ 8,  1315 }, -- Lei of Lilies
				--Finger
				{ 16,  2246 }, -- Myrmidon's Signet
				{ 17,  942 }, -- Freezing Band
				{ 18,  1447 }, -- Ring of Saviors
				{ 19,  1980 }, -- Underworld Band
			},
		},
		{
			name = AL["Equip"],
			[NORMAL_ITTYPE] = {
				-- Cloth
				{ 1,  3075 }, -- Eye of Flame
				{ 2,  940 }, -- Robes of Insight
				-- Mail
				{ 4,  2245 }, -- Helm of Narv
				{ 5,  17007 }, -- Stonerender Gauntlets
				{ 6,  14551 }, -- Edgemaster's Handguards
				{ 7,  1981 }, -- Icemail Jerkin
				-- Back
				{ 9,  3475 }, -- Cloak of Flames
				-- Leather
				{ 16,  14553 }, -- Sash of Mercy
				{ 17,  867 }, -- Gloves of Holy Might
				-- Plate
				{ 19,  14554 }, -- Cloudkeeper Legplates
				{ 20,  14552 }, -- Stockade Pauldrons
				{ 21,  14549 }, -- Boots of Avoidance
			},
		},
	},
}

-- Rare (blue) items that drop in the open world, not from a dungeon or raid boss: from many mobs, or from one named NPC
-- (its name is in the comment). By type, sorted by required level. Source: the Wowhead Forever item pages (dropped-by).
-- Epic world drops are on the World Epics page.
data["WorldBluesForever"] = {
	name = AL["World Blues"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{
			name = ALIL["Cloth"],
			[NORMAL_ITTYPE] = {
				{ 1, 4768 }, -- Adept's Gloves (level 12, Elder Mystic Razorsnout)
				{ 2, 12977 }, -- Magefist Gloves (level 15)
				{ 3, 285345 }, -- Feather Padded Treads (level 16, Sister Rathtalon)
				{ 4, 12979 }, -- Firebane Cloak (level 16)
				{ 5, 285329 }, -- Raptor Hide Cloak (level 16, Takk the Leaper)
				{ 6, 12987 }, -- Darkweave Breeches (level 17)
				{ 7, 2911 }, -- Keller's Girdle (level 18)
				{ 8, 2059 }, -- Sentry Cloak (level 19)
				{ 9, 277213 }, -- Dro'zem's Tunic (level 20, Dro'zem the Blasphemous)
				{ 10, 12998 }, -- Magician's Mantle (level 20)
				{ 11, 2800 }, -- Black Velvet Robes (level 21)
				{ 12, 13005 }, -- Amy's Blanket (level 23)
				{ 13, 13099 }, -- Moccasins of the White Hare (level 24)
				{ 14, 284401 }, -- Sorrow's Shroud (level 24, Sorrow Wing)
				{ 15, 284399 }, -- Seared Grove Shoulderpads (level 25, Sister Riven)
				{ 16, 13106 }, -- Glowing Magical Bracelets (level 26)
				{ 17, 284383 }, -- Faerie Dragon's Skin (level 27, Nal'taszar)
				{ 18, 2721 }, -- Holy Shroud (level 27)
				{ 19, 9395 }, -- Gloves of Old (level 29)
				{ 20, 13108 }, -- Tigerstrike Mantle (level 29)
				{ 21, 2277 }, -- Necromancer Leggings (level 30)
				{ 22, 13105 }, -- Sutarn's Ring (level 32)
				{ 23, 286639 }, -- Ambassador's Bloodrobes (level 33, Ambassador Bloodrage)
				{ 24, 13103 }, -- Pads of the Venom Spider (level 33)
				{ 25, 13121 }, -- Wing of the Whelpling (level 33)
				{ 26, 5257 }, -- Dark Hooded Cape (level 34, Nimar the Slayer)
				{ 27, 9434 }, -- Elemental Raiment (level 36)
				{ 28, 282704 }, -- Shadow Council Apprentice's Mantle (level 36, Darbel Montrose)
				{ 29, 13100 }, -- Furen's Boots (level 39)
				{ 30, 13102 }, -- Cassandra's Grace (level 42)
				{ 101, 286552 }, -- Sandcaster's Mantle (level 43, Jin'Zallah the Sandbringer)
				{ 102, 17050 }, -- Chan's Imperial Robes (level 47, Mith'rethis the Enchanter)
				{ 103, 13008 }, -- Dalewind Trousers (level 47)
				{ 104, 282633 }, -- Mastrogonde's Sinister Gown (level 48, Highlord Mastrogonde)
				{ 105, 13144 }, -- Serenity Belt (level 48)
				{ 106, 13122 }, -- Dark Phantom Cape (level 50)
				{ 107, 13013 }, -- Elder Wizard's Mantle (level 51)
				{ 108, 282558 }, -- Firebird's Cowl (level 53, Zaricotl)
				{ 109, 13007 }, -- Mageflame Cloak (level 53)
				{ 110, 13101 }, -- Wolfrunner Shoes (level 54)
				{ 111, 13107 }, -- Magiskull Cuffs (level 57)
				{ 112, 278570 }, -- Mardenholde Armbands (level 58, Scarlet Interrogator)
			},
		},
		{
			name = ALIL["Leather"],
			[NORMAL_ITTYPE] = {
				{ 1, 12988 }, -- Starsight Tunic (level 17)
				{ 2, 1121 }, -- Feet of the Lynx (level 19)
				{ 3, 12999 }, -- Drakewing Bands (level 20)
				{ 4, 13011 }, -- Silver-lined Belt (level 22)
				{ 5, 285338 }, -- Kodohide Legguards (level 24, Brontus)
				{ 6, 284403 }, -- Shapeshifting Sentinel's Strides (level 24, Sentinel Amarassan)
				{ 7, 13114 }, -- Troll's Bane Leggings (level 25)
				{ 8, 2278 }, -- Forest Tracker Epaulets (level 26)
				{ 9, 3020 }, -- Enduring Cap (level 28)
				{ 10, 13110 }, -- Wolffear Harness (level 31)
				{ 11, 285177 }, -- Nature's Sting Legguards (level 32, Vile Sting)
				{ 12, 2276 }, -- Swampwalker Boots (level 32)
				{ 13, 13119 }, -- Enchanted Kodo Bracers (level 34)
				{ 14, 9375 }, -- Expert Goldminer's Helmet (level 35, Digmaster Shovelphlange)
				{ 15, 13117 }, -- Ogron's Sash (level 37)
				{ 16, 13115 }, -- Sheepshear Mantle (level 40)
				{ 17, 13112 }, -- Winged Helm (level 43)
				{ 18, 2564 }, -- Elven Spirit Claws (level 45)
				{ 19, 13009 }, -- Cow King's Hide (level 46)
				{ 20, 13111 }, -- Sandals of the Insurgent (level 49)
				{ 21, 13118 }, -- Serpentine Sash (level 52)
				{ 22, 284215 }, -- Ancient Lichen Vestments (level 53, Dessecus)
				{ 23, 9402 }, -- Earthborn Kilt (level 55)
				{ 24, 13116 }, -- Spaulders of the Unseen (level 56)
				{ 25, 284086 }, -- Scarlet Executioner's Guise (level 57, Scarlet Executioner)
				{ 26, 13113 }, -- Feathermoon Headdress (level 58)
			},
		},
		{
			name = ALIL["Mail"],
			[NORMAL_ITTYPE] = {
				{ 1, 285339 }, -- Centaur War Chain (level 14, Rocklance)
				{ 2, 12978 }, -- Stormbringer Belt (level 15)
				{ 3, 12982 }, -- Silver-linked Footguards (level 16)
				{ 4, 12994 }, -- Thorbia's Gauntlets (level 18)
				{ 5, 13010 }, -- Dreamsinger Legguards (level 21)
				{ 6, 284400 }, -- Foreman's Helm (level 21, Foreman Rigger)
				{ 7, 13012 }, -- Yorgen Bracers (level 22)
				{ 8, 13131 }, -- Sparkleshell Mantle (level 24)
				{ 9, 13127 }, -- Frostreaver Crown (level 27)
				{ 10, 9405 }, -- Girdle of Golem Strength (level 28)
				{ 11, 13124 }, -- Ravasaur Scale Boots (level 30)
				{ 12, 9435 }, -- Reticulated Bone Gauntlets (level 31)
				{ 13, 13129 }, -- Firemane Leggings (level 34)
				{ 14, 13199 }, -- Crushridge Bindings (level 36)
				{ 15, 13132 }, -- Skeletal Shoulders (level 38)
				{ 16, 282560 }, -- Earth-Infused Rockguards (level 42, Anathemus)
				{ 17, 13128 }, -- High Bergg Helm (level 42)
				{ 18, 13134 }, -- Belt of the Gladiator (level 44)
				{ 19, 13125 }, -- Elven Chain Boots (level 45)
				{ 20, 13126 }, -- Battlecaller Gauntlets (level 48)
				{ 21, 13130 }, -- Windrunner Legguards (level 51)
				{ 22, 280084 }, -- Furbolg Rib Protector (level 52, Sabella No-Eyes)
				{ 23, 13135 }, -- Lordly Armguards (level 54)
				{ 24, 13133 }, -- Drakesfire Epaulets (level 56)
				{ 25, 13123 }, -- Dreamwalker Armor (level 57)
			},
		},
		{
			name = ALIL["Plate"],
			[NORMAL_ITTYPE] = {
				{ 1, 13145 }, -- Enormous Ogre Belt (level 40)
				{ 2, 13068 }, -- Obsidian Greaves (level 40)
				{ 3, 13071 }, -- Plated Fist of Hakoo (level 40)
				{ 4, 13074 }, -- Golem Shard Leggings (level 41)
				{ 5, 285063 }, -- Black Brood Battleguards (level 42, Brimgore)
				{ 6, 282008 }, -- Wyrmak's Cuirass (level 42, Lord Captain Wyrmak)
				{ 7, 13076 }, -- Giantslayer Bracers (level 43)
				{ 8, 13066 }, -- Wyrmslayer Spaulders (level 46)
				{ 9, 284064 }, -- Cliffbreaker's Pauldrons (level 47, Grimungous)
				{ 10, 13073 }, -- Mugthol's Helm (level 47)
				{ 11, 13067 }, -- Hydralick Armor (level 49)
				{ 12, 13077 }, -- Girdle of Uther (level 52)
				{ 13, 13070 }, -- Sapphiron's Scale Boots (level 53)
				{ 14, 13072 }, -- Stonegrip Gauntlets (level 55)
				{ 15, 284261 }, -- Magically Fortified Legguards (level 56, Azurous)
				{ 16, 286590 }, -- Silithid Queen's Husk (level 56, Zora)
				{ 17, 13075 }, -- Direwing Legguards (level 58)
				{ 18, 284091 }, -- Scarlet Forgemaster's Bindings (level 59, Foreman Jerris)
			},
		},
		{
			name = AL["One-Handed Weapons"],
			[NORMAL_ITTYPE] = {
				{ 1, 12976 }, -- Ironpatch Blade (level 15)
				{ 2, 282639 }, -- Emogg's "Crusher" (level 16, Emogg the Crusher)
				{ 3, 5426 }, -- Serpent's Kiss (level 16, Trigore the Lasher)
				{ 4, 12990 }, -- Razor's Edge (level 18)
				{ 5, 2256 }, -- Skeletal Club (level 19)
				{ 6, 284386 }, -- Whipfang's Skinsearer (level 19, Taskmaster Whipfang)
				{ 7, 2236 }, -- Blackfang (level 20)
				{ 8, 2194 }, -- Diamond Hammer (level 20)
				{ 9, 2011 }, -- Twisted Sabre (level 21)
				{ 10, 285346 }, -- Alliance Outrunner's Sword (level 22, Thora Feathermoon)
				{ 11, 1493 }, -- Heavy Marauder Scimitar (level 22, Galak Marauder)
				{ 12, 4446 }, -- Blackvenom Blade (level 23, Rohh the Silent)
				{ 13, 4454 }, -- Talon of Vultros (level 23, Vultros)
				{ 14, 13024 }, -- Beazel's Basher (level 24)
				{ 15, 2878 }, -- Bearded Boneaxe (level 25)
				{ 16, 13048 }, -- Looming Gavel (level 26)
				{ 17, 12974 }, -- The Black Knight (level 26)
				{ 18, 2912 }, -- Claw of the Shadowmancer (level 27)
				{ 19, 13033 }, -- Zealot Blade (level 29)
				{ 20, 13025 }, -- Deadwood Sledge (level 32)
				{ 21, 6331 }, -- Howling Blade (level 33, Skhowl)
				{ 22, 936 }, -- Midnight Mace (level 33)
				{ 23, 8223 }, -- Blade of the Basilisk (level 34, Ironeye the Invincible)
				{ 24, 1265 }, -- Scorpion Sting (level 34)
				{ 25, 8006 }, -- The Ziggler (level 34)
				{ 26, 9378 }, -- Shovelphlange's Mining Axe (level 35, Digmaster Shovelphlange)
				{ 27, 13034 }, -- Speedsteel Rapier (level 36)
				{ 28, 2815 }, -- Curve-bladed Ripper (level 40)
				{ 29, 13026 }, -- Heaven's Light (level 40)
				{ 30, 4090 }, -- Mug O' Hurt (level 41)
				{ 101, 281665 }, -- Twilight Forgehammer (level 41, Twilight Forgemaster)
				{ 102, 4091 }, -- Widowmaker (level 42)
				{ 103, 13035 }, -- Serpent Slicer (level 44)
				{ 104, 17055 }, -- Changuk Smasher (level 47, Omgorn the Lost)
				{ 105, 13014 }, -- Axe of Rin'ji (level 48)
				{ 106, 13027 }, -- Bonesnapper (level 48)
				{ 107, 8190 }, -- Hanzo Sword (level 50)
				{ 108, 6660 }, -- Julie's Dagger (level 50)
				{ 109, 13036 }, -- Assassination Blade (level 52)
				{ 110, 284101 }, -- Blade of Senseless Slaughter (level 57, Duke Ragereaver)
				{ 111, 286613 }, -- King Mosh's Tooth (level 57, King Mosh)
				{ 112, 5267 }, -- Scarlet Kris (level 58)
				{ 113, 6622 }, -- Sword of Zeal (level 58)
			},
		},
		{
			name = AL["Two-Handed Weapons"],
			[NORMAL_ITTYPE] = {
				{ 1, 12975 }, -- Prospector Axe (level 15)
				{ 2, 12983 }, -- Rakzur Club (level 16)
				{ 3, 5423 }, -- Boahn's Fang (level 17, Boahn)
				{ 4, 12992 }, -- Searing Blade (level 18)
				{ 5, 285332 }, -- Puncturing Spear (level 19, Swinegart Spearhide)
				{ 6, 12989 }, -- Gargoyle's Bite (level 20)
				{ 7, 285350 }, -- Alliance Outrunner Staff (level 21, Marcus Bel)
				{ 8, 13041 }, -- Guardian Blade (level 21)
				{ 9, 13016 }, -- Killmaim (level 21)
				{ 10, 286540 }, -- The Skyblade (level 22, Azzere the Skyblade)
				{ 11, 13057 }, -- Bloodpike (level 23)
				{ 12, 3203 }, -- Dense Triangle Mace (level 23)
				{ 13, 285328 }, -- Taurenbane's Family Cleaver (level 23, Hagg Taurenbane)
				{ 14, 13049 }, -- Deanship Claymore (level 26)
				{ 15, 284459 }, -- Dendweller's Hammer (level 26, Brother Ravenoak)
				{ 16, 2299 }, -- Burning War Axe (level 28)
				{ 17, 2877 }, -- Combatant Claymore (level 28)
				{ 18, 13045 }, -- Viscous Hammer (level 30)
				{ 19, 9385 }, -- Archaic Defender (level 31)
				{ 20, 13054 }, -- Grim Reaper (level 35)
				{ 21, 13017 }, -- Hellslayer Battle Axe (level 35)
				{ 22, 13042 }, -- Sword of the Magistrate (level 36)
				{ 23, 6327 }, -- The Pacifier (level 36, Lo'Grosh)
				{ 24, 13058 }, -- Khoo's Point (level 39)
				{ 25, 13051 }, -- Witchfury (level 39)
				{ 26, 13055 }, -- Bonechewer (level 43)
				{ 27, 13018 }, -- Executioner's Cleaver (level 43)
				{ 28, 13043 }, -- Blade of the Titans (level 44)
				{ 29, 282007 }, -- Emerald Watcher's Dreamstaff (level 44, Jade)
				{ 30, 281648 }, -- Gul'gash's Greathammer (level 44, Gul'gash)
				{ 101, 13046 }, -- Blanchard's Stout (level 45)
				{ 102, 13059 }, -- Stoneraven (level 47)
				{ 103, 13052 }, -- Warmonger (level 47)
				{ 104, 13056 }, -- Frenzied Striker (level 51)
				{ 105, 13003 }, -- Lord Alexander's Battle Axe (level 51)
				{ 106, 13044 }, -- Demonslayer (level 52)
				{ 107, 13047 }, -- Twig of the World Tree (level 53)
				{ 108, 284257 }, -- Icesworn Decapitator (level 54, General Colbatann)
				{ 109, 16039 }, -- Ta'Kierthan Songblade (level 54, Lord Darkscythe)
				{ 110, 13060 }, -- The Needler (level 55)
				{ 111, 13000 }, -- Staff of Hale Magefire (level 57)
			},
		},
		{
			name = AL["Ranged Weapons"].." & "..ALIL["Shield"],
			[NORMAL_ITTYPE] = {
				{ 1, 13136 }, -- Lil Timmy's Peashooter (level 16)
				{ 2, 12984 }, -- Skycaller (level 16)
				{ 3, 12997 }, -- Redbeard Crest (level 19)
				{ 4, 3021 }, -- Ranger Bow (level 20)
				{ 5, 285347 }, -- Alliance Outrunner Bow (level 22, Aean Swiftriver)
				{ 6, 2098 }, -- Double-barreled Shotgun (level 22)
				{ 7, 13062 }, -- Thunderwood (level 22)
				{ 8, 285344 }, -- Guard Captain's Barrier (level 24, Captain Gerogg Hammertoe)
				{ 9, 282710 }, -- Dun Garok Rifle (level 25, Tamra Stormpike)
				{ 10, 13079 }, -- Shield of Thorsen (level 25)
				{ 11, 13037 }, -- Crystalpine Stinger (level 27)
				{ 12, 13019 }, -- Harpyclaw Short Bow (level 27)
				{ 13, 13137 }, -- Ironweaver (level 29)
				{ 14, 13063 }, -- Starfaller (level 29)
				{ 15, 13081 }, -- Skullance Shield (level 33)
				{ 16, 13038 }, -- Swiftwind (level 35)
				{ 17, 13064 }, -- Jaina's Firestarter (level 37)
				{ 18, 282561 }, -- Siegebreaker's Blaster (level 37, Siege Golem)
				{ 19, 13138 }, -- The Silencer (level 37)
				{ 20, 281650 }, -- Dragonscale Buckler (level 38, Scaldaron)
				{ 21, 287070 }, -- Skypierce Javelin (level 40)
				{ 22, 13082 }, -- Mountainside Buckler (level 41)
				{ 23, 13021 }, -- Needle Threader (level 42)
				{ 24, 13039 }, -- Skull Splitting Crossbow (level 43)
				{ 25, 13139 }, -- Guttbuster (level 45)
				{ 26, 13065 }, -- Wand of Allistarj (level 45)
				{ 27, 1203 }, -- Aegis of Stormwind (level 49)
				{ 28, 13022 }, -- Gryphonwing Long Bow (level 50)
				{ 29, 13040 }, -- Heartseeking Crossbow (level 51)
				{ 30, 280083 }, -- Truesight Rifle (level 52, Sabella No-Eyes)
				{ 101, 13146 }, -- Shell Launcher Shotgun (level 53)
				{ 102, 13004 }, -- Torch of Austen (level 53)
				{ 103, 13083 }, -- Garrett Family Crest (level 57)
				{ 104, 13023 }, -- Eaglehorn Long Bow (level 58)
			},
		},
		{
			name = AL["Misc"],
			[NORMAL_ITTYPE] = {
				{ 1, 2879 }, -- Antipodean Rod (level 17)
				{ 2, 5183 }, -- Pulsating Hydra Heart (level 17, Gesharahan)
				{ 3, 12985 }, -- Ring of Defense (level 17)
				{ 4, 12996 }, -- Band of Purification (level 18)
				{ 5, 285330 }, -- Signet of the Zhevra (level 18, Swiftmane)
				{ 6, 6332 }, -- Black Pearl Ring (level 19, Lady Vespira)
				{ 7, 285331 }, -- Mark of the Pack Leader (level 20, Humar the Pridelord)
				{ 8, 285348 }, -- Alliance Outrunner Healing Rod (level 21, Hannah Bladeleaf)
				{ 9, 13097 }, -- Thunderbrow Ring (level 24)
				{ 10, 13094 }, -- The Queen's Jewel (level 25)
				{ 11, 13087 }, -- River Pride Choker (level 28)
				{ 12, 285190 }, -- Wyvern Heart Band (level 29, Heartrazor)
				{ 13, 13084 }, -- Kaleidoscope Chain (level 30)
				{ 14, 2565 }, -- Rod of Molten Fire (level 30)
				{ 15, 2951 }, -- Ring of the Underwood (level 31)
				{ 16, 13093 }, -- Blush Ember Ring (level 32)
				{ 17, 281657 }, -- Corrupted Riverglades Pendant (level 36, Mad Marrius)
				{ 18, 13088 }, -- Gazlowe's Charm (level 36)
				{ 19, 282705 }, -- Ruul's Secondstone (level 36, Ruul Onestone)
				{ 20, 2802 }, -- Blazing Emblem (level 38)
				{ 21, 13095 }, -- Assault Band (level 39)
				{ 22, 282706 }, -- Rotting Meat (level 39, Foulbelly)
				{ 23, 282778 }, -- Mark of the Red Flight (level 41, Narillasanz)
				{ 24, 286554 }, -- Warleader's Signet (level 42, Warleader Krazzilak)
				{ 25, 13089 }, -- Skibi's Pendant (level 44)
				{ 26, 284282 }, -- Queen Guard's Royal Seal (level 45, Varo'then's Ghost)
				{ 27, 13085 }, -- Horizon Choker (level 46)
				{ 28, 7734 }, -- Six Demon Bag (level 46)
				{ 29, 11302 }, -- Uther's Strength (level 47)
				{ 30, 286556 }, -- Winds of Tanaris (level 48, Soul of Tanaris)
				{ 101, 286614 }, -- Gruff's Tough Tongue (level 54, Gruff)
				{ 102, 13002 }, -- Lady Alizabeth's Pendant (level 54)
				{ 103, 4696 }, -- Lapidis Tankard of Tidesippe (level 54)
				{ 104, 1973 }, -- Orb of Deception (level 54)
				{ 105, 13096 }, -- Band of the Hierophant (level 55)
				{ 106, 13001 }, -- Maiden's Circle (level 55)
				{ 107, 284253 }, -- Eternally Frozen Band (level 57, Kashoch the Reaver)
				{ 108, 284102 }, -- Signet of the Soulless Rider (level 57, Death Knight Soulbearer)
				{ 109, 284231 }, -- Sayaad Charm (level 58, Lady Hederine)
				{ 110, 284079 }, -- High Clerist's Seal (level 60, Scarlet High Clerist)
			},
		},
	},
}

-- Rare (blue) items that quests reward and that no other page lists. By type, sorted by required level; the comment names the
-- quest that rewards it (the one of the lowest level when there are several). The item tooltip lists the quests with
-- their status (Data/source-forever-quest.lua). Source: the Wowhead Forever item pages (reward-from-q).
data["QuestBluesForever"] = {
	name = AL["Quest Blues"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	NewPage = "2026-12-02",
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{
			name = ALIL["Cloth"],
			[NORMAL_ITTYPE] = {
				{ 1, 16975 }, -- Warsong Sash (Warsong Supplies)
				{ 2, 270036 }, -- Magistrate's Pantaloons (The Fury Runs Deep)
				{ 3, 277205 }, -- Cloak of the Divine Storm (Return to Delgren)
				{ 4, 271716 }, -- Explorer's League Dustcover (Prehistoric Prism)
				{ 5, 271719 }, -- Furs of the Earthen Ring (Earthen Echo)
				{ 6, 281319 }, -- Golem War Cloak (Gleaning Our Future)
				{ 7, 279843 }, -- Enchanted Sandals (Heart of Disruption)
				{ 8, 9623 }, -- Civinad Robes (Rig Wars +1 more)
				{ 9, 6900 }, -- Enchanted Gold Bloodrobe (The Completed Robe)
				{ 10, 279878 }, -- Apprentice Sorcerer's Slacks (The Web of Magic)
				{ 11, 6832 }, -- Cloak of Blight (Nothing But The Truth)
				{ 12, 275023 }, -- Bolder'ok Loincloth (Dunston Checks Out)
				{ 13, 275021 }, -- Prisoner Handwraps (Dunston Checks Out)
				{ 14, 271810 }, -- Corpsefeeder's Shedding (Corpsefeeder's Carapace)
				{ 15, 271812 }, -- Discarded Circlet (Corpsefeeder's Carapace)
				{ 16, 270099 }, -- Magister Cowl (Divino-matic Rod)
				{ 17, 219343 }, -- Filcher's Cowl (Biding Our Time)
				{ 18, 19121 }, -- Deep Woodlands Cloak (WANTED: Vile Priestess Hexx and Her Minions)
				{ 19, 10751 }, -- Gemburst Circlet (The God Hakkar)
				{ 20, 11123 }, -- Rainstrider Leggings (Jammal'an the Prophet)
				{ 21, 270118 }, -- Cindercloth Gown (Abandoned Hope)
				{ 22, 11962 }, -- Manacle Cuffs (The Love Potion)
				{ 23, 260212 }, -- Bad Hat (Deadliest Catch +1 more)
				{ 24, 20218 }, -- Faded Hakkari Cloak (Confront Yeh'kinya)
				{ 25, 20219 }, -- Tattered Hakkari Cape (Confront Yeh'kinya)
				{ 26, 13958 }, -- Wyrmthalak's Shackles (Warlord's Command +1 more)
				{ 27, 275711 }, -- Chimaera Wing Cape (Bait the Beast)
				{ 28, 279931 }, -- Lost Researcher's Hood (Digestible Research)
				{ 29, 279932 }, -- Slime-Resistant Shroud (Essence of Seeping Slimes)
				{ 30, 13986 }, -- Crown of Caer Darrow (The Lich, Ras Frostwhisper)
				{ 101, 15421 }, -- Shroud of the Exile (In Dreams)
			},
		},
		{
			name = ALIL["Leather"],
			[NORMAL_ITTYPE] = {
				{ 1, 16977 }, -- Warsong Boots (Warsong Supplies)
				{ 2, 270032 }, -- Cultist's Armguards (Blackfathom Villainy +1 more)
				{ 3, 270031 }, -- Dark Ritual Leggings (Blackfathom Villainy +1 more)
				{ 4, 270043 }, -- Dreamer's Chestguard (Baron Aquanis)
				{ 5, 279840 }, -- Renewing Footpads (Heart of Disruption)
				{ 6, 9624 }, -- Triprunner Dungarees (Rig Wars +1 more)
				{ 7, 279879 }, -- Rune-Etched Epaulets (The Web of Magic)
				{ 8, 9534 }, -- Engineer's Guild Headpiece (Divino-matic Rod)
				{ 9, 272186 }, -- Overgrown Cuffs (Rot and Regret)
				{ 10, 270117 }, -- Shapeshifter's Helm (The God Hakkar)
				{ 11, 270115 }, -- Leggings of Freedom and Sorrow (Jammal'an the Prophet)
				{ 12, 12041 }, -- Windshear Leggings (Abandoned Hope)
				{ 13, 11866 }, -- Nagmara's Whipping Belt (The Love Potion)
				{ 14, 260183 }, -- Sacred Bangle (Blackmaw Counter-Offensive)
				{ 15, 260211 }, -- Panic Hands (Deadliest Catch +1 more)
				{ 16, 270124 }, -- Warpwood Bracers (Lethtendris's Web +1 more)
				{ 17, 18368 }, -- Gordok's Gloves (Unfinished Gordok Business +1 more)
				{ 18, 13961 }, -- Halycon's Muzzle (Warlord's Command +1 more)
				{ 19, 13962 }, -- Vosh'gajin's Strand (Warlord's Command +1 more)
				{ 20, 275708 }, -- Ghansurok Hide Tunic (Bait the Beast)
				{ 21, 275739 }, -- Wild Wristguards (Work Well Done)
				{ 22, 279906 }, -- Potent Treads (Crystalline Elements)
				{ 23, 279905 }, -- Ravasaur Hide Footpads (Panic at the Digsite)
			},
		},
		{
			name = ALIL["Mail"],
			[NORMAL_ITTYPE] = {
				{ 1, 6087 }, -- Chausses of Westfall (The Defias Brotherhood)
				{ 2, 6972 }, -- Fire Hardened Hauberk (Furen's Armor)
				{ 3, 279842 }, -- Battle Spaulders (Heart of Disruption)
				{ 4, 279839 }, -- Spellguard Pauldrons (Heart of Disruption)
				{ 5, 6742 }, -- Stonefist Girdle (The Crone of the Kraul +1 more)
				{ 6, 9625 }, -- Dual Reinforced Leggings (Rig Wars +1 more)
				{ 7, 279881 }, -- Intrepid Explorer's Chainmail (Findings for the Explorer's League)
				{ 8, 271811 }, -- Clacking Carapace Spaulders (Corpsefeeder's Carapace)
				{ 9, 11124 }, -- Helm of Exile (Jammal'an the Prophet)
				{ 10, 270120 }, -- Boots of Requite (The Love Potion)
				{ 11, 260185 }, -- Hippogryph Hide Boots (Blackmaw Counter-Offensive)
				{ 12, 270125 }, -- Satyrhide Armbands (Lethtendris's Web +1 more)
				{ 13, 18367 }, -- Gordok's Gauntlets (Unfinished Gordok Business +1 more)
				{ 14, 13963 }, -- Voone's Vice Grips (Warlord's Command +1 more)
				{ 15, 275737 }, -- Hermit's Pauldron (Work Well Done)
				{ 16, 275741 }, -- Ketharas' Linked Belt (Work Well Done)
				{ 17, 279904 }, -- Crystalline Pauldrons (Crystalline Elements)
				{ 18, 279903 }, -- Diemetradon Scale Spaulders (Panic at the Digsite)
				{ 19, 18807 }, -- Helm of Latent Power (The Darkreaver Menace)
			},
		},
		{
			name = ALIL["Plate"],
			[NORMAL_ITTYPE] = {
				{ 1, 277236 }, -- Pauldrons of Vindication (Aeonas the Vindicated)
				{ 2, 272187 }, -- Thornplated Cord (Rot and Regret)
				{ 3, 20517 }, -- Razorsteel Shoulders (Voodoo Feathers)
				{ 4, 10749 }, -- Avenguard Helm (The God Hakkar)
				{ 5, 12021 }, -- Shieldplate Sabatons (Abandoned Hope)
				{ 6, 270121 }, -- Private Rocknot's Spare Bracers (The Love Potion)
				{ 7, 260184 }, -- Cliff Walker's Cinch (Blackmaw Counter-Offensive)
				{ 8, 18366 }, -- Gordok's Handguards (Unfinished Gordok Business +1 more)
				{ 9, 13959 }, -- Omokk's Girth Restrainer (Warlord's Command +1 more)
				{ 10, 279901 }, -- Expeditionary Legplates (Digestible Research)
				{ 11, 279902 }, -- Reinforced Muck Protectors (Essence of Seeping Slimes)
				{ 12, 15413 }, -- Ornate Adamantium Breastplate (In Dreams)
			},
		},
		{
			name = AL["One-Handed Weapons"],
			[NORMAL_ITTYPE] = {
				{ 1, 15445 }, -- Hammer of Orgrimmar (Hidden Enemies)
				{ 2, 15443 }, -- Kris of Orgrimmar (Hidden Enemies)
				{ 3, 6504 }, -- Wingblade (Leaders of the Fang)
				{ 4, 281314 }, -- Subdued Dragon's Fang (Stopping the Cycle)
				{ 5, 277246 }, -- Ruby-Adorned Blade (The Eye of Bhossca)
				{ 6, 271802 }, -- Bludgeon of Betrayed Virtues (Khan Jehn)
				{ 7, 271804 }, -- Soulsplatter Mace (Khan Jehn)
				{ 8, 280607 }, -- Lightning's Grasp (The Tempest's Weapons +1 more)
				{ 9, 280605 }, -- Tidebringer's Claw (The Tempest's Weapons +1 more)
				{ 10, 279887 }, -- I'lalai Flayer (A Tale Spun Around the Fire)
				{ 11, 279886 }, -- Sacrificial Sword (A Tale Spun Around the Fire)
				{ 12, 6831 }, -- Black Menace (In the Name of the Light)
				{ 13, 6829 }, -- Sword of Serenity (In the Name of the Light)
				{ 14, 6802 }, -- Sword of Omen (Into The Scarlet Monastery)
				{ 15, 10823 }, -- Vanquisher's Sword (Bring the End +1 more)
				{ 16, 275025 }, -- Dunston's Ogre Duster (Dunston Checks Out)
				{ 17, 279852 }, -- Rock on Stick (Eye of Mugg +1 more)
				{ 18, 17705 }, -- Thrash Blade (Corruption of Earth and Seed +1 more)
				{ 19, 10750 }, -- Lifeforce Dirk (The God Hakkar)
				{ 20, 279474 }, -- Dustwallow Dirk (Shaw Needs To Know +1 more)
				{ 21, 18491 }, -- Lorespinner (Lethtendris's Web +1 more)
				{ 22, 227935 }, -- Hammer of the Fallen Thane (A Thane's Gratitude)
				{ 23, 281586 }, -- Elderwild Construction Hammer (Head Scratcher)
				{ 24, 281587 }, -- Greatflank Flayer (Head Scratcher)
				{ 25, 15806 }, -- Mirah's Song (Kirtonos the Herald)
				{ 26, 13246 }, -- Argent Avenger (The Argent Hold)
				{ 27, 279908 }, -- Crystal-Infused Cleaver (Mapping the Way Forward +1 more)
				{ 28, 13984 }, -- Darrowspike (The Lich, Ras Frostwhisper)
				{ 29, 20648 }, -- Cold Forged Hammer (Hero of the Stormpike +1 more)
			},
		},
		{
			name = AL["Two-Handed Weapons"],
			[NORMAL_ITTYPE] = {
				{ 1, 15424 }, -- Axe of Orgrimmar (Hidden Enemies)
				{ 2, 279895 }, -- Ironforge Greathammer (Old Ironforge Incursion)
				{ 3, 15444 }, -- Staff of Orgrimmar (Hidden Enemies)
				{ 4, 6505 }, -- Crescent Staff (Leaders of the Fang)
				{ 5, 251533 }, -- Forsaken Greataxe (The Wrath of Rath'mael)
				{ 6, 251534 }, -- Gnarled Necromancer's Staff (The Wrath of Rath'mael)
				{ 7, 270018 }, -- Hammerbone (Leaders of the Fang)
				{ 8, 6953 }, -- Verigan's Fist (The Test of Righteousness)
				{ 9, 15109 }, -- Staff of Soran'ruk (The Orb of Soran'ruk)
				{ 10, 267369 }, -- Wolfsbane (Old Fire-Eye)
				{ 11, 1264 }, -- Headbasher (The Fury Runs Deep)
				{ 12, 271767 }, -- Healer's Staff (Earthen Echo +1 more)
				{ 13, 271766 }, -- Heavehammer (Earthen Echo +1 more)
				{ 14, 279841 }, -- Defender of Dalaran (Heart of Disruption)
				{ 15, 279844 }, -- Striking Staff (Heart of Disruption)
				{ 16, 281312 }, -- Fallen Dragon's Scepter (Stopping the Cycle)
				{ 17, 281313 }, -- Trusty Sword (Stopping the Cycle)
				{ 18, 271801 }, -- Abandoned Ferocity (Khan Jehn)
				{ 19, 271803 }, -- Greatstaff of the Necrokhans (Khan Jehn)
				{ 20, 271800 }, -- Scavenged Magram Armament (Khan Jehn)
				{ 21, 9517 }, -- Celestial Stave (Celestial Power)
				{ 22, 280604 }, -- Rage of the Storm (The Tempest's Weapons +1 more)
				{ 23, 6975 }, -- Whirlwind Axe (Whirlwind Weapon)
				{ 24, 6977 }, -- Whirlwind Sword (Whirlwind Weapon)
				{ 25, 6976 }, -- Whirlwind Warhammer (Whirlwind Weapon)
				{ 26, 279885 }, -- Ceremonial Mallet (A Tale Spun Around the Fire)
				{ 27, 6830 }, -- Bonebiter (In the Name of the Light)
				{ 28, 11265 }, -- Cragwood Maul (Nothing But The Truth)
				{ 29, 279480 }, -- Bigger Rock on Bigger Stick (Eye of Mugg +1 more)
				{ 30, 279853 }, -- Stick No Rock (Eye of Mugg +1 more)
				{ 101, 17743 }, -- Resurgence Rod (Corruption of Earth and Seed +1 more)
				{ 102, 221518 }, -- Whisper (The Price of Hope)
				{ 103, 286408 }, -- Sword of Mourning (The Reliquary of Tyr)
				{ 104, 208222 }, -- Old Guard Retaliator (Legacy of Valor)
				{ 105, 15854 }, -- Dancing Sliver (Dawn's Gambit)
				{ 106, 281588 }, -- Nature's Cull (Head Scratcher)
				{ 107, 13249 }, -- Argent Crusader (The Argent Hold)
				{ 108, 279910 }, -- Beastslayer's Trident (Mapping the Way Forward +1 more)
				{ 109, 15418 }, -- Shimmering Platinum Warhammer (In Dreams)
				{ 110, 13982 }, -- Warblade of Caer Darrow (The Lich, Ras Frostwhisper)
				{ 111, 19106 }, -- Ice Barbed Spear (The Legend of Korrak +3 more)
			},
		},
		{
			name = AL["Ranged Weapons"].." & "..ALIL["Shield"],
			[NORMAL_ITTYPE] = {
				{ 1, 279894 }, -- Calibrated Blunderbuss (Old Ironforge Incursion)
				{ 2, 279896 }, -- Deepblaze (Old Ironforge Incursion)
				{ 3, 7002 }, -- Arctic Buckler (Blackfathom Villainy +1 more)
				{ 4, 7001 }, -- Gravestone Scepter (Blackfathom Villainy +1 more)
				{ 5, 6725 }, -- Marbled Buckler (The Crone of the Kraul +1 more)
				{ 6, 274084 }, -- Quilboar Blaster (The Crone of the Kraul +1 more)
				{ 7, 17508 }, -- Forcestone Buckler (Compendium of the Fallen)
				{ 8, 7747 }, -- Vile Protector (Compendium of the Fallen)
				{ 9, 280696 }, -- Elementalist's Guard (The Tempest's Weapons +1 more)
				{ 10, 11263 }, -- Nether Force Wand (Mage's Wand)
				{ 11, 277258 }, -- Crest of Elucidation (Greater Friend of the Library)
				{ 12, 277254 }, -- Truthseeker's Bow (Greater Friend of the Library)
				{ 13, 17753 }, -- Verdant Keeper's Aim (Corruption of Earth and Seed +1 more)
				{ 14, 279831 }, -- Fatebound Buckler (Shaw Needs To Know +1 more)
				{ 15, 276754 }, -- Sunderbark Vigil (The Dying Ancients)
				{ 16, 260210 }, -- A Bigger Shield (Deadliest Catch +1 more)
				{ 17, 281637 }, -- Antique Bulwark (Greater Friend of the Library)
				{ 18, 13243 }, -- Argent Defender (The Argent Hold)
				{ 19, 16996 }, -- Gorewood Bow (The Scarlet Oracle, Demetria +1 more)
				{ 20, 16998 }, -- Sacred Protector (The Scarlet Oracle, Demetria +1 more)
				{ 21, 16997 }, -- Stormrager (The Scarlet Oracle, Demetria +1 more)
				{ 22, 14002 }, -- Darrowshire Strongguard (The Lich, Ras Frostwhisper)
				{ 23, 19108 }, -- Wand of Biting Cold (The Legend of Korrak +3 more)
				{ 24, 19107 }, -- Bloodseeker (The Legend of Korrak +3 more)
			},
		},
		{
			name = AL["Misc"],
			[NORMAL_ITTYPE] = {
				{ 1, 281291 }, -- Mathystra Channeling Orb (Baron Marinous)
				{ 2, 281292 }, -- Onu's Patience (Baron Marinous)
				{ 3, 277210 }, -- Pyrewood Signet Ring (The Horn of Xelthos)
				{ 4, 2933 }, -- Seal of Wrynn (An Audience with the King)
				{ 5, 281321 }, -- Giantstone Medallion (Gleaning Our Future)
				{ 6, 281320 }, -- Rune-Etched Ring (Gleaning Our Future)
				{ 7, 281634 }, -- Field Researcher's Loop (Greater Friend of the Library)
				{ 8, 281635 }, -- Philanthropist's Ring (Greater Friend of the Library)
				{ 9, 9538 }, -- Talvash's Gold Ring (Gnome Improvement)
				{ 10, 271805 }, -- Thrice-Damned Effigy (Khan Jehn)
				{ 11, 276899 }, -- Knucklebound Thimble (Past Due)
				{ 12, 276898 }, -- Salve and Salvation (Past Due)
				{ 13, 7746 }, -- Explorers' League Commendation (Mythology of the Titans)
				{ 14, 18585 }, -- Band of Allegiance (Service to the Horde)
				{ 15, 18586 }, -- Lonetree's Circle (Service to the Horde)
				{ 16, 7515 }, -- Celestial Orb (Celestial Power)
				{ 17, 15108 }, -- Orb of Dar'Orahil (The Completed Orb of Dar'Orahil)
				{ 18, 15107 }, -- Orb of Noh'Orahil (The Completed Orb of Noh'Orahil)
				{ 19, 279880 }, -- Ancient Voodoo Pouch (Findings for the Explorer's League)
				{ 20, 11262 }, -- Orb of Lorica (In the Name of the Light)
				{ 21, 277260 }, -- Researcher's Night Light (Greater Friend of the Library)
				{ 22, 10824 }, -- Amberglow Talisman (Bring the End +1 more)
				{ 23, 279850 }, -- Curio-Adorned Necklace (Curios of Curiosity)
				{ 24, 6803 }, -- Prophetic Cane (Into The Scarlet Monastery)
				{ 25, 270081 }, -- Purified Ring (Bring the End +1 more)
				{ 26, 7888 }, -- Jarkal's Enhancing Necklace (Necklace Recovery, Take 3)
				{ 27, 275043 }, -- Bloodmaster's Ring (Bloodmaster's Ring)
				{ 28, 275044 }, -- Bloodsport Band (Bloodmaster's Ring)
				{ 29, 275045 }, -- Ogre Horn Ring (Bloodmaster's Ring)
				{ 30, 221344 }, -- Personal Spellbook (A Lesson in Literacy)
				{ 101, 9533 }, -- Masons Fraternity Ring (Divino-matic Rod)
				{ 102, 219345 }, -- Infernal Lasso (Brought to Heel)
				{ 103, 19159 }, -- Woven Ivy Necklace (WANTED: Vile Priestess Hexx and Her Minions)
				{ 104, 279833 }, -- Courier's Clasp (Shaw Needs To Know +1 more)
				{ 105, 18762 }, -- Shard of the Green Flame (Kroshius' Infernal Core)
				{ 106, 277559 }, -- Shen'dralar Relic (Maul or Nothing!)
				{ 107, 221315 }, -- Traveler's Symbols (Ever After)
				{ 108, 277202 }, -- Artifact Seeker's Pendant (Greater Friend of the Library)
				{ 109, 270126 }, -- Conqueror's Pendant (Operation: Death to Angerforge)
				{ 110, 281636 }, -- Museum Keeper's Chain (Greater Friend of the Library)
				{ 111, 12548 }, -- Magni's Will (The Princess's Surprise)
				{ 112, 18536 }, -- Milli's Lexicon (Shards of the Felvine)
				{ 113, 12545 }, -- Eye of Orgrimmar (The Princess Saved?)
				{ 114, 17907 }, -- Frostwolf Insignia Rank 4 (Earned Reverence)
				{ 115, 17908 }, -- Frostwolf Insignia Rank 5 (Legendary Heroes)
				{ 116, 15857 }, -- Magebane Scion (Hidden Treasures)
				{ 117, 15873 }, -- Ragged John's Neverending Cup (Mother's Milk)
				{ 118, 17902 }, -- Stormpike Insignia Rank 4 (Earned Reverence)
				{ 119, 17903 }, -- Stormpike Insignia Rank 5 (Legendary Heroes)
				{ 120, 12544 }, -- Thrall's Resolve (The Princess Saved?)
				{ 121, 18602 }, -- Tome of Sacrifice (Suppression)
				{ 122, 275736 }, -- Horn of Ve'han (Work Well Done)
				{ 123, 275738 }, -- Jereman's Bauble (Return to Jereman)
				{ 124, 15805 }, -- Penelope's Rose (Kirtonos the Herald)
				{ 125, 275740 }, -- Ring of Nature's Cycles (Work Well Done)
				{ 126, 13209 }, -- Seal of the Dawn (The Active Agent)
				{ 127, 14022 }, -- Barov Peasant Caller (The Last Barov)
				{ 128, 14023 }, -- Barov Peasant Caller (The Last Barov)
				{ 129, 260217 }, -- Eagle's Head Signet (Blackmaw Reclamation)
				{ 130, 17001 }, -- Elemental Circle (Ramstein)
				{ 201, 260219 }, -- Engraved Band (Blackmaw Reclamation)
				{ 202, 279912 }, -- Faintly Glowing Orb (Mapping the Way Forward +1 more)
				{ 203, 260218 }, -- Malefactor's End (Blackmaw Reclamation)
				{ 204, 260216 }, -- Ouroboros Ring (Blackmaw Reclamation)
				{ 205, 18022 }, -- Royal Seal of Alexis (Ramstein)
				{ 206, 15411 }, -- Mark of Fordring (In Dreams)
				{ 207, 18399 }, -- Ocean's Breeze (A Hero's Reward)
				{ 208, 18398 }, -- Tidal Loop (A Hero's Reward)
			},
		},
	},
}

data["MountsForever"] = {
	name = ALIL["Mounts"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.MOUNTS,
	items = {
		--[228746] = "money:8000000:1:13325", --Fluorescent Green Mechanostrider (100% Riding Speed)
		{ -- Drops
			name = AL["Seasonal"],
			[NORMAL_DIFF] = {
				{ 1, 13325 }, -- Fluorescent Green Mechanostrider
			},
		},
		{
			name = AL["Faction Mounts"],
			[ALLIANCE_DIFF] = {
				{ 1,  18785 }, -- Swift White Ram
				{ 2,  18786 }, -- Swift Brown Ram
				{ 3,  18787 }, -- Swift Gray Ram
				{ 16,  5873 }, -- White Ram
				{ 17,  5872 }, -- Brown Ram
				{ 18,  5864 }, -- Gray Ram
				{ 5,  18772 }, -- Swift Green Mechanostrider
				{ 6,  18773 }, -- Swift White Mechanostrider
				{ 7,  18774 }, -- Swift Yellow Mechanostrider
				{ 20,  13321 }, -- Green Mechanostrider
				{ 21,  13322 }, -- Unpainted Mechanostrider
				{ 22,  8563 }, -- Red Mechanostrider
				{ 23,  8595 }, -- Blue Mechanostrider
				{ 10,  18776 }, -- Swift Palomino
				{ 11,  18777 }, -- Swift Brown Steed
				{ 12,  18778 }, -- Swift White Steed
				{ 25,  2414 }, -- Pinto Bridle
				{ 26,  5656 }, -- Brown Horse Bridle
				{ 27,  5655 }, -- Chestnut Mare Bridle
				{ 28,  2411 }, -- Black Stallion Bridle
				{ 101,  18902 }, -- Reins of the Swift Stormsaber
				{ 102,  18767 }, -- Reins of the Swift Mistsaber
				{ 103,  18766 }, -- Reins of the Swift Frostsaber
				{ 116,  8632 }, -- Reins of the Spotted Frostsaber
				{ 117,  8631 }, -- Reins of the Striped Frostsaber
				{ 118,  8629 }, -- Reins of the Striped Nightsaber
			},
			[HORDE_DIFF] = {
				{ 1,  18798 }, -- Horn of the Swift Gray Wolf
				{ 2,  18797 }, -- Horn of the Swift Timber Wolf
				{ 3,  18796 }, -- Horn of the Swift Brown Wolf
				{ 16,  5668 }, -- Horn of the Brown Wolf
				{ 17,  5665 }, -- Horn of the Dire Wolf
				{ 18,  1132 }, -- Horn of the Timber Wolf
				{ 5,  18795 }, -- Great Gray Kodo
				{ 6,  18794 }, -- Great Brown Kodo
				{ 7,  18793 }, -- Great White Kodo
				{ 20,  15290 }, -- Brown Kodo
				{ 21,  15277 }, -- Gray Kodo
				{ 9,  18790 }, -- Swift Orange Raptor
				{ 10,  18789 }, -- Swift Olive Raptor
				{ 11,  18788 }, -- Swift Blue Raptor
				{ 24,  8592 }, -- Whistle of the Violet Raptor
				{ 25,  8591 }, -- Whistle of the Turquoise Raptor
				{ 26,  8588 }, -- Whistle of the Emerald Raptor
				{ 13,  18791 }, -- Purple Skeletal Warhorse
				{ 14,  13334 }, -- Green Skeletal Warhorse
				{ 28,  13333 }, -- Brown Skeletal Horse
				{ 29,  13332 }, -- Blue Skeletal Horse
				{ 30,  13331 }, -- Red Skeletal Horse
			},
		},
		{ -- PvPMountsPvP
			name = AL["PvP"],
			[ALLIANCE_DIFF] = {
				{ 1,  19030 }, -- Stormpike Battle Charger
				{ 3,  18244 }, -- Black War Ram
				{ 4,  18243 }, -- Black Battlestrider
				{ 5,  18241 }, -- Black War Steed Bridle
				{ 6,  18242 }, -- Reins of the Black War Tiger
			},
			[HORDE_DIFF] = {
				{ 1, 19029 }, -- Horn of the Frostwolf Howler
				{ 3,  18245 }, -- Horn of the Black War Wolf
				{ 4,  18247 }, -- Black War Kodo
				{ 5,  18246 }, -- Whistle of the Black War Raptor
				{ 6,  18248 }, -- Red Skeletal Warhorse
			},
		},
		{ -- Drops
			name = AL["Drops"],
			[NORMAL_DIFF] = {
				{ 1, 13335 }, -- Deathcharger's Reins
				{ 3, 19872 }, -- Swift Razzashi Raptor
				{ 5, 19902 }, -- Swift Zulian Tiger
				{ 7, 13325 }, -- Fluorescent Green Mechanostrider
			},
		},
		{ -- Reputation
			name = AL["Reputation"],
			[ALLIANCE_DIFF] = {
				{ 1, 13086 }, -- Reins of the Winterspring Frostsaber
			}
		},
		{
			name = ALIL["Special"],
			[NORMAL_DIFF] = {
				{ 1, 21176 }, -- Black Qiraji Resonating Crystal
				{ 3, 23720 }, -- Riding Turtle
			},
		},
		{ -- AQ40
			MapID = 3428,
			[NORMAL_DIFF] = {
				{ 1, 21218 }, -- Blue Qiraji Resonating Crystal
				{ 2, 21323 }, -- Green Qiraji Resonating Crystal
				{ 3, 21321 }, -- Red Qiraji Resonating Crystal
				{ 4, 21324 }, -- Yellow Qiraji Resonating Crystal
			},
		},
		{
			name = AL["Quest"],
			[NORMAL_DIFF] = {
				{ 1, 269671 }, -- Swift Empyrean Galestrider
				{ 2, 269678 }, -- Swift Stormy Galestrider
				{ 3, 274933 }, -- Swift Umber Galestrider
				{ 4, 269681 }, -- Empyrean Galestrider
				{ 5, 269683 }, -- Stormy Galestrider
				{ 6, 274930 }, -- Umber Galestrider
				{ 7, 274706 }, -- Reins of the Striped Dawnsaber
				{ 8, 274799 }, -- Ochre Skeletal Warhorse
				{ 9, 276063 }, -- Black Skeletal Horse
				{ 10, 275993 }, -- White Kodo
				{ 11, 277960 }, -- Lavender Kodo
			},
		},
		{
			name = AL["Vendor"],
			[NORMAL_DIFF] = {
				{ 1, 262766 }, -- Reins of the Pack Kodo
			},
		},
		{
			name = AL["Misc"],
			[NORMAL_DIFF] = {
				{ 1, 265838 }, -- Green Skeletal Horse
				{ 2, 265839 }, -- Dark Skeletal Horse
				{ 3, 265840 }, -- Purple Skeletal Horse
				{ 4, 269673 }, -- Swift Regal Galestrider
				{ 5, 269682 }, -- Regal Galestrider
				{ 6, 277718 }, -- Reins of the Spectral Bear
				{ 7, 280544 }, -- Cerulean Prideclaw
				{ 8, 280611 }, -- Veteran Adventurer's Loyal Companion
			},
		},
	},
}

data["CompanionsForever"] = {
	name = ALIL["Companions"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.COMPANIONS,
	items = {
		{
			name = AL["Crafting"],
			[NORMAL_DIFF] = {
				{ 1, 15996 }, -- Lifelike Mechanical Toad
				{ 2, 11826 }, -- Lil' Smoky
				{ 3, 4401 }, -- Mechanical Squirrel Box
				{ 4, 11825 }, -- Pet Bombling
				{ 5, 21277 }, -- Tranquil Mechanical Yeti
			},
		},
		{
			name = AL["Drops"],
			[NORMAL_DIFF] = {
				{ 1, 8494 }, -- Parrot Cage (Hyacinth Macaw)
				{ 2, 8492 }, -- Parrot Cage (Green Wing Macaw)
				{ 4, 8498 }, -- Tiny Emerald Whelpling
				{ 5, 8499 }, -- Tiny Crimson Whelpling
				{ 6, 10822 }, -- Dark Whelpling
				{ 8, 8490 }, -- Cat Carrier (Siamese)
				{ 9, 8491 }, -- Cat Carrier (Black Tabby)
				{ 16, 20769 }, -- Disgusting Oozeling
				{ 17, 11110 }, -- Chicken Egg
				{ 10, 268503 }, -- Tiny Azure Whelpling
				{ 11, 282047 }, -- Baby Crocolisk
				{ 12, 282637 }, -- Shaking Egg
				{ 13, 284176 }, -- Tallstrider Hatchling
			},
		},
		{
			name = AL["Quest"],
			[NORMAL_DIFF] = {
				{ 1, 12264 }, -- Worg Carrier
				{ 2, 11474 }, -- Sprite Darter Egg
				{ 3, 12529 }, -- Smolderweb Carrier
				{ 4, 10398 }, -- Mechanical Chicken
				{ 5, 275682 }, -- Excitable Slime
				{ 6, 277714 }, -- Spectral Bear Cub
				{ 7, 280456 }, -- Weevil K. Neevil
			},
		},
		{
			name = AL["Vendor"],
			[NORMAL_DIFF] = {
				{ 1, 11023 }, -- Ancona Chicken
				{ 2, 10393 }, -- Cockroach
				{ 3, 10394 }, -- Prairie Dog Whistle
				{ 4, 10392 }, -- Crimson Snake
				{ 5, 8497 }, -- Rabbit Crate (Snowshoe)
				{ 7, 10360 }, -- Black Kingsnake
				{ 8, 10361 }, -- Brown Snake
				{ 10, 8500 }, -- Great Horned Owl
				{ 11, 8501 }, -- Hawk Owl
				{ 16, 8485 }, -- Cat Carrier (Bombay)
				{ 17, 8486 }, -- Cat Carrier (Cornish Rex)
				{ 18, 8487 }, -- Cat Carrier (Orange Tabby)
				{ 19, 8490 }, -- Cat Carrier (Siamese)
				{ 20, 8488 }, -- Cat Carrier (Silver Tabby)
				{ 21, 8489 }, -- Cat Carrier (White Kitten)
				{ 23, 8496 }, -- Parrot Cage (Cockatiel)
				{ 24, 8495 }, -- Parrot Cage (Senegal)
				{ 26, 11026 }, -- Tree Frog Box
				{ 27, 11027 }, -- Wood Frog Box
				{ 6, 276275 }, -- Bitter Baitling
				{ 9, 277508 }, -- Prairie Wolf Pup Carrier
				{ 12, 280347 }, -- Shadowgale Squirrel
				{ 13, 280697 }, -- Plagued Cockroach
				{ 14, 280699 }, -- Undercity Cockroach
				{ 15, 280703 }, -- Jungle Boa
				{ 22, 280794 }, -- Brown Ground Squirrel Whistle
				{ 25, 280795 }, -- Red Ground Squirrel Whistle
				{ 28, 280797 }, -- Rabbit Crate (Arctic)
				{ 29, 280801 }, -- Rabbit Crate (Brown)
				{ 30, 280803 }, -- Eagle Owl
				{ 101, 284664 }, -- Packmule Treat
			},
		},
		{
			name = AL["World Events"],
			[NORMAL_DIFF] = {
				{ 1, 21305 }, -- Red Helper Box
				{ 2, 21301 }, -- Green Helper Box
				{ 3, 21308 }, -- Jingling Bell
				{ 4, 21309 }, -- Snowman Kit
				{ 16, 22235 }, -- Truesilver Shafted Arrow
				{ 18, 23083 }, -- Captured Flame
				{ 20, 23015 }, -- Rat Cage
				{ 21, 22781 }, -- Polar Bear Collar
				{ 22, 23007 }, -- Piglet's Collar
				{ 23, 23002 }, -- Turtle Box
			},
		},
		{ -- Unobtainable
			name = AL["Unobtainable"],
			[NORMAL_DIFF] = {
				{ 1, 13582 }, -- Zergling Leash
				{ 2, 13584 }, -- Diablo Stone
				{ 3, 13583 }, -- Panda Collar
				{ 16, 22780 }, -- White Murloc Egg
				{ 17, 22114 }, -- Pink Murloc Egg
				{ 18, 20651 }, -- Orange Murloc Egg
				{ 19, 20371 }, -- Blue Murloc Egg
			},
		},
		{
			name = AL["Misc"],
			[NORMAL_DIFF] = {
				{ 1, 13342 }, -- Pet Fish
				{ 2, 13343 }, -- Pet Stone
				{ 3, 74610 }, -- Lunar Lantern
				{ 4, 74611 }, -- Festival Lantern
				{ 7, 268109 }, -- Musical Gustjumper
				{ 8, 268502 }, -- Tiny Bronze Whelpling
				{ 9, 269830 }, -- Snowy Wolf Pup
				{ 10, 274956 }, -- Wild Chicken Egg
				{ 12, 280614 }, -- Pachimari
				{ 13, 280615 }, -- Galestrider Chick
				{ 14, 281166 }, -- Panda Collar
				{ 15, 284214 }, -- Minfernal
				{ 16, 285354 }, -- Azurky
				{ 17, 286604 }, -- Spawn of Grubthor
			},
		},
	},
}

data["TabardsForever"] = {
	name = ALIL["Tabard"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.TABARDS,
	items = {
		{
			name = ALIL["Tabard"],
			[NORMAL_DIFF] = {
				{ 1, 23192 }, -- Tabard of the Scarlet Crusade
			},
		},
		{
			name = AL["Quest"],
			[NORMAL_DIFF] = {
				{ 1, 275042 }, -- Farholde Keep Tabard
			},
		},
		{
			name = AL["Vendor"],
			[NORMAL_DIFF] = {
				{ 1, 262764 }, -- Durotar Supply and Logistics Tabard
				{ 2, 262765 }, -- Azeroth Commerce Authority Tabard
				{ 3, 272449 }, -- Scout's Tabard
				{ 4, 274025 }, -- Guardians of Hyjal Tabard
				{ 5, 285327 }, -- Kirin Tor Tabard
			},
		},
		{
			name = AL["Misc"],
			[NORMAL_DIFF] = {
				{ 1, 276502 }, -- Darkspear Battle Tabard
				{ 2, 276504 }, -- Theramore Battle Tabard
				{ 3, 277717 }, -- Spectral Bear Tabard
				{ 4, 280404 }, -- Lordaeron Forever Tabard
				{ 5, 280449 }, -- Skyborne Tabard
				{ 6, 280729 }, -- Shen'dorei Tabard
				{ 7, 281631 }, -- Collector's Edition Tabard
				{ 8, 285352 }, -- Tabard of Eternal Exploration
			},
		},
		{ -- PvP
			name = AL["PvP"],
			[ALLIANCE_DIFF] = {
				{ 1, 15196 },	-- Private's Tabard
				{ 2, 15198 },	-- Knight's Colors
				{ 16, 19506 },	-- Silverwing Battle Tabard
				{ 17, 19032 },	-- Stormpike Battle Tabard
				{ 18, 20132 },	-- Arathor Battle Tabard
			},
			[HORDE_DIFF] = {
				{ 1, 15197 },	-- Scout's Tabard
				{ 2, 15199 },	-- Stone Guard's Herald
				{ 16, 19505 },	-- Warsong Battle Tabard
				{ 17, 19031 },	-- Frostwolf Battle Tabard
				{ 18, 20131 },	-- Battle Tabard of the Defilers
			},
		},
		{ -- Unobtainable Tabards
			name = AL["Unobtainable"],
			[NORMAL_DIFF] = {
				{ 1, 19160 },	-- Contest Winner's Tabard
				{ 16, "INV_Box_01", nil, AL["Card Game Tabards"], nil },
				{ 18, 23705 },	-- Tabard of Flame
				{ 19, 23709 },	-- Tabard of Frost
			},
		},
	},
}

-- Forever has a second, weaker version of these two legendaries beside the Classic ones (item level 45, no level
-- requirement, added in build 1.60.1.70862). The tag tells the two apart on the Legendarys page.
AtlasLoot.ItemTags[289294] = "Forever" -- Thunderfury, Blessed Blade of the Windseeker
AtlasLoot.ItemTags[289295] = "Forever" -- Sulfuras, Hand of Ragnaros

data["KeysForever"] = {
	name = AL["Keys"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	NewPage = "2026-12-02",
	items = {
		{
			name = AL["Keys"],
			IgnoreAsSource = true,
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Key"], nil },
				{ 2, 16309 }, -- Drakefire Amulet
				{ 3, 12344 }, -- Seal of Ascension
				{ 4, 17191 }, -- Scepter of Celebras
				{ 5, 7146 }, -- The Scarlet Key
				{ 6, 12382 }, -- Key to the City
				{ 7, 6893 }, -- Workshop Key
				{ 8, 11000 }, -- Shadowforge Key
				{ 9, 11140 }, -- Prison Cell Key
				{ 10, 18249 }, -- Crescent Key
				{ 11, 13704 }, -- Skeleton Key
				{ 12, 11197 }, -- Dark Keeper Key
				{ 13, 18266 }, -- Gordok Courtyard Key
				{ 14, 18268 }, -- Gordok Inner Door Key
				{ 15, 13873 }, -- Viewing Room Key
				{ 16, "INV_Box_01", nil, AL["Misc"], nil },
				{ 17, 19931 }, -- Gurubashi Mojo Madness
				{ 18, 18250 }, -- Gordok Shackle Key
				{ 19, 9240 }, -- Mallet of Zul'Farrak
				{ 20, 17333 }, -- Aqual Quintessence
				{ 21, 22754 }, -- Eternal Quintessence
				{ 22, 13523 }, -- Blood of Innocents
				{ 23, 18746 }, -- Divination Scryer
				{ 24, 18663 }, -- J'eevee's Jar
				{ 25, 19974 }, -- Mudskunk Lure
				{ 26, 7733 }, -- Staff of Prehistoria
				{ 27, 10818 }, -- Yeh'kinya's Scroll
				{ 29, 22057 }, -- Brazier of Invocation
				{ 30, 21986 }, -- Banner of Provocation
			},
		},
	},
}

data["LegendarysForever"] = {
	name = AL["Legendarys"],
	ContentType = COLLECTIONS_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.LEGENDARYS,
	items = {
		{
			name = AL["Legendarys"],
			[NORMAL_ITTYPE] = {
				{ 1,  19019 }, -- Thunderfury, Blessed Blade of the Windseeker
				{ 2,  289294 }, -- Thunderfury, Blessed Blade of the Windseeker (Forever version, item level 45)

				{ 3,  22631 }, -- Atiesh, Greatstaff of the Guardian / Priest
				{ 4,  22589 }, -- Atiesh, Greatstaff of the Guardian / Mage
				{ 5,  22630 }, -- Atiesh, Greatstaff of the Guardian / Warlock
				{ 6,  22632 }, -- Atiesh, Greatstaff of the Guardian / Druid

				{ 16,  17182 }, -- Sulfuras, Hand of Ragnaros
				{ 17,  289295 }, -- Sulfuras, Hand of Ragnaros (Forever version, item level 45)

				{ 18,  21176 }, -- Black Qiraji Resonating Crystal
				{ 20,  13262 }, -- Ashbringer (warcraftdb lists it as a quest reward; Wowhead Forever shows no source)
			},
		},
		{
			name = ALIL["Quest Item"],
			[NORMAL_ITTYPE] = {
				{ 1,  19018 }, -- Dormant Wind Kissed Blade
				{ 2,  19017 }, -- Essence of the Firelord
				{ 3,  19016 }, -- Vessel of Rebirth
				{ 4,  18564 }, -- Bindings of the Windseeker / Right
				{ 5,  18563 }, -- Bindings of the Windseeker / Left
				{ 7,  17204 }, -- Eye of Sulfuras
				{ 9,  17771 }, -- Elementium Bar
				{ 17,  22737 }, -- Atiesh, Greatstaff of the Guardian
				{ 18,  22733 }, -- Staff Head of Atiesh
				{ 19,  22734 }, -- Base of Atiesh
				{ 20,  22727 }, -- Frame of Atiesh
				{ 21,  22726 }, -- Splinter of Atiesh
			},
		},
		{
			name = AL["Unobtainable"],
			[NORMAL_ITTYPE] = {
				{ 1,  17782 }, -- Talisman of Binding Shard
				{ 16,  20221 }, -- Foror's Fabled Steed
			},
		},
	},
}

data["DarkmoonForever"] = {
	FactionID = 909,
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = LOAD_DIFF,
	ContentPhase = 3,
	items = {
		{ -- Exalted
			name = GetFactionInfoByID(909),
			[NORMAL_DIFF] = {
				{ 1,  19491, 19182, [ATLASLOOT_IT_AMOUNT2] = 1200 }, -- Amulet of the Darkmoon
				{ 2,  19426, 19182, [ATLASLOOT_IT_AMOUNT2] = 1200 }, -- Orb of the Darkmoon
				{ 4,  19293, 19182, [ATLASLOOT_IT_AMOUNT2] = 50 }, -- Last Year's Mutton
				{ 5,  19291, 19182, [ATLASLOOT_IT_AMOUNT2] = 50 }, -- Darkmoon Storage Box
				{ 7,  9249, 19182, [ATLASLOOT_IT_AMOUNT2] = 40 }, -- Schematic: Steam Tonk Controller
				{ 8,  19296, 19182, [ATLASLOOT_IT_AMOUNT2] = 40 }, -- Greater Darkmoon Prize
				{ 10,  19297, 19182, [ATLASLOOT_IT_AMOUNT2] = 12 }, -- Lesser Darkmoon Prize
				{ 12,  19292, 19182, [ATLASLOOT_IT_AMOUNT2] = 10 }, -- Last Month's Mutton
				{ 14,  19298, 19182, [ATLASLOOT_IT_AMOUNT2] = 5 }, -- Minor Darkmoon Prize
				{ 15,  19295, 19182, [ATLASLOOT_IT_AMOUNT2] = 5 }, -- Darkmoon Flower
			},
		},
		{
			name = AL["Classic"],
			[NORMAL_DIFF] = {
				{ 1,  19228 }, -- Darkmoon Card: Blue Dragon
				{ 2,  19267 }, -- Darkmoon Card: Maelstrom
				{ 3,  19257 }, -- Darkmoon Card: Heroism
				{ 4,  19277 }, -- Darkmoon Card: Twisting Nether
			},
		},
	},
}

data["GurubashiArenaForever"] = {
	name = AL["Gurubashi Arena"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- GurubashiArena
			name = AL["Gurubashi Arena"],
			[NORMAL_DIFF] = {
				{ 1,  18709 }, -- Arena Wristguards
				{ 2,  18710 }, -- Arena Bracers
				{ 3,  18711 }, -- Arena Bands
				{ 4,  18712 }, -- Arena Vambraces
				{ 16, 18706 }, -- Arena Master
			},
		},
	},
}

data["FishingExtravaganzaForever"] = {
	name = AL["Stranglethorn Fishing Extravaganza"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	items = {
		{ -- FishingExtravaganza
			name = AL["Stranglethorn Fishing Extravaganza"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["First Prize"] },
				{ 2,  19970 }, -- Arcanite Fishing Pole
				{ 3,  19979 }, -- Hook of the Master Angler
				{ 5, "INV_Box_01", nil, AL["Rare Fish"] },
				{ 6,  19805 }, -- Keefer's Angelfish
				{ 7,  19803 }, -- Brownell's Blue Striped Racer
				{ 8,  19806 }, -- Dezian Queenfish
				{ 9,  19808 }, -- Rockhide Strongfish
				{ 20, "INV_Box_01", nil, AL["Rare Fish Rewards"] },
				{ 21, 19972 }, -- Lucky Fishing Hat
				{ 22, 19969 }, -- Nat Pagle's Extreme Anglin' Boots
				{ 23, 19971 }, -- High Test Eternium Fishing Line
			},
		},
	},
}

data["LunarFestivalForever"] = {
	name = AL["Lunar Festival"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	items = {
		{ -- LunarFestival1
			name = AL["Lunar Festival"],
			[NORMAL_DIFF] = {
				{ 1,  21100 }, -- Coin of Ancestry
				{ 3,  21157 }, -- Festive Green Dress
				{ 4,  21538 }, -- Festive Pink Dress
				{ 5,  21539 }, -- Festive Purple Dress
				{ 6,  21541 }, -- Festive Black Pant Suit
				{ 7,  21544 }, -- Festive Blue Pant Suit
				{ 8,  21543 }, -- Festive Teal Pant Suit
			},
		},
		{
			name = AL["Lunar Festival Fireworks Pack"],
			[NORMAL_DIFF] = {
				{ 1, 21558 }, -- Small Blue Rocket
				{ 2, 21559 }, -- Small Green Rocket
				{ 3, 21557 }, -- Small Red Rocket
				{ 4, 21561 }, -- Small White Rocket
				{ 5, 21562 }, -- Small Yellow Rocket
				{ 7, 21537 }, -- Festival Dumplings
				{ 8, 21713 }, -- Elune's Candle
				{ 16, 21589 }, -- Large Blue Rocket
				{ 17, 21590 }, -- Large Green Rocket
				{ 18, 21592 }, -- Large Red Rocket
				{ 19, 21593 }, -- Large White Rocket
				{ 20, 21595 }, -- Large Yellow Rocket
			}
		},
		{
			name = AL["Lucky Red Envelope"],
			[NORMAL_DIFF] = {
				{ 1, 21540 }, -- Elune's Lantern
				{ 2, 21536 }, -- Elune Stone
				{ 16, 21744 }, -- Lucky Rocket Cluster
				{ 17, 21745 }, -- Elder's Moonstone
			}
		},
		{ -- LunarFestival2
			name = AL["Plans"],
			[NORMAL_DIFF] = {
				{ 1,  21722 }, -- Pattern: Festival Dress
				{ 3,  21738 }, -- Schematic: Firework Launcher
				{ 5,  21724 }, -- Schematic: Small Blue Rocket
				{ 6,  21725 }, -- Schematic: Small Green Rocket
				{ 7,  21726 }, -- Schematic: Small Red Rocket
				{ 9, 21727 }, -- Schematic: Large Blue Rocket
				{ 10, 21728 }, -- Schematic: Large Green Rocket
				{ 11, 21729 }, -- Schematic: Large Red Rocket
				{ 16, 21723 }, -- Pattern: Festive Red Pant Suit
				{ 18, 21737 }, -- Schematic: Cluster Launcher
				{ 20, 21730 }, -- Schematic: Blue Rocket Cluster
				{ 21, 21731 }, -- Schematic: Green Rocket Cluster
				{ 22, 21732 }, -- Schematic: Red Rocket Cluster
				{ 24, 21733 }, -- Schematic: Large Blue Rocket Cluster
				{ 25, 21734 }, -- Schematic: Large Green Rocket Cluster
				{ 26, 21735 }, -- Schematic: Large Red Rocket Cluster
			},
		},
	},
}

data["ValentinedayForever"] = {
	name = AL["Love is in the Air"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- Valentineday
			name = AL["Love is in the Air"],
			[NORMAL_DIFF] = {
				{ 1,  22206 }, -- Bouquet of Red Roses
				{ 3, "INV_ValentinesBoxOfChocolates02", nil, AL["Gift of Adoration"] },
				{ 4,  22279 }, -- Lovely Black Dress
				{ 5,  22235 }, -- Truesilver Shafted Arrow
				{ 6,  22200 }, -- Silver Shafted Arrow
				{ 7,  22261 }, -- Love Fool
				{ 8,  22218 }, -- Handful of Rose Petals
				{ 9,  21813 }, -- Bag of Candies
				{ 11, "INV_Box_02", nil, AL["Box of Chocolates"] },
				{ 12, 22237 }, -- Dark Desire
				{ 13, 22238 }, -- Very Berry Cream
				{ 14, 22236 }, -- Buttermilk Delight
				{ 15, 22239 }, -- Sweet Surprise
				{ 16, 22276 }, -- Lovely Red Dress
				{ 17, 22278 }, -- Lovely Blue Dress
				{ 18, 22280 }, -- Lovely Purple Dress
				{ 19, 22277 }, -- Red Dinner Suit
				{ 20, 22281 }, -- Blue Dinner Suit
				{ 21, 22282 }, -- Purple Dinner Suit
			},
		},
	},
}
data["NoblegardenForever"] = {
	name = AL["Noblegarden"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	items = {
		{ -- Noblegarden
			name = AL["Brightly Colored Egg"],
			[NORMAL_DIFF] = {
				{ 1,  19028 }, -- Elegant Dress
				{ 2,  6833 }, -- White Tuxedo Shirt
				{ 3,  6835 }, -- Black Tuxedo Pants
				{ 16,  7807 }, -- Candy Bar
				{ 17,  7808 }, -- Chocolate Square
				{ 18,  7806 }, -- Lollipop
			},
		},
	},
}

data["ChildrensWeekForever"] = {
	name = AL["Childrens Week"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- ChildrensWeek
			name = AL["Childrens Week"],
			[NORMAL_DIFF] = {
				{ 1,  23007 }, -- Piglet's Collar
				{ 2,  23015 }, -- Rat Cage
				{ 3,  23002 }, -- Turtle Box
				{ 4,  23022 }, -- Curmudgeon's Payoff
			},
		},
	},
}

data["MidsummerFestivalForever"] = {
	name = AL["Midsummer Festival"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- MidsummerFestival
			name = AL["Midsummer Festival"],
			[NORMAL_DIFF] = {
				{ 1,  23379 }, -- Cinder Bracers
				{ 3,  23323 }, -- Crown of the Fire Festival
				{ 4,  23324 }, -- Mantle of the Fire Festival
				{ 6,  23083 }, -- Captured Flame
				{ 7,  23247 }, -- Burning Blossom
				{ 8,  23246 }, -- Fiery Festival Brew
				{ 9,  23435 }, -- Elderberry Pie
				{ 10, 23327 }, -- Fire-toasted Bun
				{ 11, 23326 }, -- Midsummer Sausage
				{ 12, 23211 }, -- Toasted Smorc
			},
		},
	},
}

data["HarvestFestivalForever"] = {
	name = AL["Harvest Festival"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	items = {
		{ -- HarvestFestival
			name = AL["Harvest Festival"],
			[NORMAL_DIFF] = {
				{ 1,  19697 }, -- Bounty of the Harvest
				{ 2,  20009 }, -- For the Light!
				{ 3,  20010 }, -- The Horde's Hellscream
				{ 16,  19995 }, -- Harvest Boar
				{ 17,  19996 }, -- Harvest Fish
				{ 18,  19994 }, -- Harvest Fruit
				{ 19,  19997 }, -- Harvest Nectar
			},
		},
	},
}

data["HalloweenForever"] = {
	name = AL["Hallow's End"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.HALLOWEEN,
	items = {
		{ -- Halloween1
			name = AL["Hallow's End"].." - "..AL["Misc"],
			[NORMAL_DIFF] = {
				{ 1,  20400 }, -- Pumpkin Bag
				{ 3,  18633 }, -- Styleen's Sour Suckerpop
				{ 4,  18632 }, -- Moonbrook Riot Taffy
				{ 5,  18635 }, -- Bellara's Nutterbar
				{ 6,  20557 }, -- Hallow's End Pumpkin Treat
				{ 8,  20389 }, -- Candy Corn
				{ 9,  20388 }, -- Lollipop
				{ 10, 20390 }, -- Candy Bar
			},
		},
		{ -- Halloween1
			name = AL["Hallow's End"].." - "..AL["Wands"],
			[NORMAL_DIFF] = {
				{ 1, 20410 }, -- Hallowed Wand - Bat
				{ 2, 20409 }, -- Hallowed Wand - Ghost
				{ 3, 20399 }, -- Hallowed Wand - Leper Gnome
				{ 4, 20398 }, -- Hallowed Wand - Ninja
				{ 5, 20397 }, -- Hallowed Wand - Pirate
				{ 6, 20413 }, -- Hallowed Wand - Random
				{ 7, 20411 }, -- Hallowed Wand - Skeleton
				{ 8, 20414 }, -- Hallowed Wand - Wisp
			},
		},
		{ -- Halloween3
			name = AL["Hallow's End"].." - "..AL["Masks"],
			[NORMAL_DIFF] = {
				{ 1,  20561 }, -- Flimsy Male Dwarf Mask
				{ 2,  20391 }, -- Flimsy Male Gnome Mask
				{ 3,  20566 }, -- Flimsy Male Human Mask
				{ 4,  20564 }, -- Flimsy Male Nightelf Mask
				{ 5,  20570 }, -- Flimsy Male Orc Mask
				{ 6,  20572 }, -- Flimsy Male Tauren Mask
				{ 7,  20568 }, -- Flimsy Male Troll Mask
				{ 8,  20573 }, -- Flimsy Male Undead Mask
				{ 16, 20562 }, -- Flimsy Female Dwarf Mask
				{ 17, 20392 }, -- Flimsy Female Gnome Mask
				{ 18, 20565 }, -- Flimsy Female Human Mask
				{ 19, 20563 }, -- Flimsy Female Nightelf Mask
				{ 20, 20569 }, -- Flimsy Female Orc Mask
				{ 21, 20571 }, -- Flimsy Female Tauren Mask
				{ 22, 20567 }, -- Flimsy Female Troll Mask
				{ 23, 20574 }, -- Flimsy Female Undead Mask
			},
		},
	},
}

data["WinterVeilForever"] = {
	name = AL["Feast of Winter Veil"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	items = {
		{ -- Winterviel1
			name = AL["Misc"],
			[NORMAL_DIFF] = {
				{ 1,  21525 }, -- Green Winter Hat
				{ 2,  21524 }, -- Red Winter Hat
				{ 16,  17712 }, -- Winter Veil Disguise Kit
				{ 17,  17202 }, -- Snowball
				{ 18,  21212 }, -- Fresh Holly
				{ 19,  21519 }, -- Mistletoe
			},
		},
		{
			name = AL["Gaily Wrapped Present"],
			[NORMAL_DIFF] = {
				{ 1, 21301 }, -- Green Helper Box
				{ 2, 21308 }, -- Jingling Bell
				{ 3, 21305 }, -- Red Helper Box
				{ 4, 21309 }, -- Snowman Kit
			},
		},
		{
			name = AL["Festive Gift"],
			[NORMAL_DIFF] = {
				{ 1, 21328 }, -- Wand of Holiday Cheer
			},
		},
		{
			name = AL["Smokywood Pastures Special Gift"],
			[NORMAL_DIFF] = {
				{ 1, 17706 }, -- Plans: Edge of Winter
				{ 2, 17725 }, -- Formula: Enchant Weapon - Winter's Might
				{ 3, 17720 }, -- Schematic: Snowmaster 9000
				{ 4, 17722 }, -- Pattern: Gloves of the Greatfather
				{ 5, 17709 }, -- Recipe: Elixir of Frost Power
				{ 6, 17724 }, -- Pattern: Green Holiday Shirt
				{ 16, 21325 }, -- Mechanical Greench
				{ 17, 21213 }, -- Preserved Holly
			},
		},
		{
			name = AL["Gently Shaken Gift"],
			[NORMAL_DIFF] = {
				{ 1, 21235 }, -- Winter Veil Roast
				{ 2, 21241 }, -- Winter Veil Eggnog
			},
		},
		{
			name = AL["Smokywood Pastures"],
			[NORMAL_DIFF] = {
				{ 1,  17201 }, -- Recipe: Egg Nog
				{ 2,  17200 }, -- Recipe: Gingerbread Cookie
				{ 3,  17344 }, -- Candy Cane
				{ 4,  17406 }, -- Holiday Cheesewheel
				{ 5,  17407 }, -- Graccu's Homemade Meat Pie
				{ 6,  17408 }, -- Spicy Beefstick
				{ 7,  17404 }, -- Blended Bean Brew
				{ 8,  17405 }, -- Green Garden Tea
				{ 9, 17196 }, -- Holiday Spirits
				{ 10, 17403 }, -- Steamwheedle Fizzy Spirits
				{ 11, 17402 }, -- Greatfather's Winter Ale
				{ 12, 17194 }, -- Holiday Spices
				{ 16, 17303 }, -- Blue Ribboned Wrapping Paper
				{ 17, 17304 }, -- Green Ribboned Wrapping Paper
				{ 18, 17307 }, -- Purple Ribboned Wrapping Paper
			},
		},
	},
}

data["ElementalInvasionsForever"] = {
	name = AL["Elemental Invasions"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	ContentPhase = 2.5,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- ElementalInvasion
			name = AL["Elemental Invasions"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Baron Charr"] },
				{ 2,  18671 }, -- Baron Charr's Sceptre
				{ 3,  19268 }, -- Ace of Elementals
				{ 4,  18672 }, -- Elemental Ember
				{ 6, "INV_Box_01", nil, AL["Princess Tempestria"] },
				{ 7,  18678 }, -- Tempestria's Frozen Necklace
				{ 8,  19268 }, -- Ace of Elementals
				{ 9,  21548 }, -- Pattern: Stormshroud Gloves
				{ 10, 18679 }, -- Frigid Ring
				{ 16, "INV_Box_01", nil, AL["Avalanchion"] },
				{ 17, 18673 }, -- Avalanchion's Stony Hide
				{ 18, 19268 }, -- Ace of Elementals
				{ 19, 18674 }, -- Hardened Stone Band
				{ 21, "INV_Box_01", nil, AL["The Windreaver"] },
				{ 22, 18676 }, -- Sash of the Windreaver
				{ 23, 19268 }, -- Ace of Elementals
				{ 24, 21548 }, -- Pattern: Stormshroud Gloves
				{ 25, 18677 }, -- Zephyr Cloak
			},
		},
	},
}

data["SilithusAbyssalForever"] = {
	name = AL["Silithus Abyssal"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	ContentPhase = 5,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- AbyssalDukes
			name = AL["Abyssal Dukes"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["The Duke of Cynders"] },
				{ 4,  20514 }, -- Abyssal Signet
				{ 8, "INV_Box_01", nil, AL["The Duke of Fathoms"] },
				{ 11, 20514 }, -- Abyssal Signet
				{ 16, "INV_Box_01", nil, AL["The Duke of Zephyrs"] },
				{ 19, 20514 }, -- Abyssal Signet
				{ 23, "INV_Box_01", nil, AL["The Duke of Shards"] },
				{ 26, 20514 }, -- Abyssal Signet
			},
		},
		{ -- AbyssalLords
			name = AL["Abyssal Lords"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Prince Skaldrenox"] },
				{ 2,  20682 }, -- Elemental Focus Band
				{ 3,  20515 }, -- Abyssal Scepter
				{ 7, "INV_Box_01", nil, AL["Lord Skwol"] },
				{ 8,  20685 }, -- Wavefront Necklace
				{ 9,  20515 }, -- Abyssal Scepter
				{ 16, "INV_Box_01", nil, AL["High Marshal Whirlaxis"] },
				{ 18, 20515 }, -- Abyssal Scepter
				{ 22, "INV_Box_01", nil, AL["Baron Kazum"] },
				{ 24, 20515 }, -- Abyssal Scepter
			},
		},
		{ -- AbyssalTemplars
			name = AL["Abyssal Templars"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Crimson Templar"] },
				{ 5,  20513 }, -- Abyssal Crest
				{ 7, "INV_Box_01", nil, AL["Azure Templar"] },
				{ 11, 20513 }, -- Abyssal Crest
				{ 16, "INV_Box_01", nil, AL["Hoary Templar"] },
				{ 20, 20513 }, -- Abyssal Crest
				{ 22, "INV_Box_01", nil, AL["Earthen Templar"] },
				{ 26, 20513 }, -- Abyssal Crest
			},
		},
	},
}

data["AQOpeningForever"] = {
	name = AL["AQ opening"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	ContentPhase = 5,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{
			name = AL["AQ opening"],
			[NORMAL_DIFF] = {
				{ 1,  21138 }, -- Red Scepter Shard
				{ 2,  21529 }, -- Amulet of Shadow Shielding
				{ 3,  21530 }, -- Onyx Embedded Leggings
				{ 5,  21139 }, -- Green Scepter Shard
				{ 6,  21531 }, -- Drake Tooth Necklace
				{ 7,  21532 }, -- Drudge Boots
				{ 9,  21137 }, -- Blue Scepter Shard
				{ 10, 21517 }, -- Gnomish Turban of Psychic Might
				{ 11, 21527 }, -- Darkwater Robes
				{ 12, 21526 }, -- Band of Icy Depths
				{ 13, 21025 }, -- Recipe: Dirge's Kickin' Chimaerok Chops
				{ 16, 21175 }, -- The Scepter of the Shifting Sands
				{ 17, 21176 }, -- Black Qiraji Resonating Crystal
				{ 18, 21523 }, -- Fang of Korialstrasz
				{ 19, 21521 }, -- Runesword of the Red
				{ 20, 21522 }, -- Shadowsong's Sorrow
				{ 21, 21520 }, -- Ravencrest's Legacy
			},
		},
	},
}

data["ScourgeInvasionForever"] = {
	name = AL["Scourge Invasion"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	ContentPhase = 6,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	CorrespondingFields = private.SCOURGE_INVASION,
	items = {
		{ -- ScourgeInvasionEvent1
			name = AL["Scourge Invasion"],
			[NORMAL_DIFF] = {
				{ 1,  23123 }, -- Blessed Wizard Oil
				{ 2,  23122 }, -- Consecrated Sharpening Stone
				{ 3,  22999 }, -- Tabard of the Argent Dawn
				{ 4,  22484 }, -- Necrotic Rune
				{ 9,  23084 }, -- Gloves of Undead Cleansing
				{ 14, 23081 }, -- Handwraps of Undead Slaying
				{ 16, 23194 }, -- Lesser Mark of the Dawn
				{ 17, 23195 }, -- Mark of the Dawn
				{ 18, 23196 }, -- Greater Mark of the Dawn
				{ 24, 23082 }, -- Handguards of Undead Slaying
				{ 29, 23078 }, -- Gauntlets of Undead Slaying
			},
		},
		{
			name = C_Map_GetAreaInfo(2017).." - "..AL["Balzaphon"],
			[NORMAL_DIFF] = {
				{ 2,  23125 }, -- Chains of the Lich
			}
		},
		{
			name = AL["Scarlet Monastery - Graveyard"].." - "..AL["Scorn"],
			[NORMAL_DIFF] = {
				{ 1, 23169 }, -- Scorn's Icy Choker
			}
		},
	},
}

data["TarnishedUndermineRealForever"] = {
	name = AL["Tarnished Undermine Real"],
	ContentType = WORLD_EVENT_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	TableType = NORMAL_ITTYPE,
	gameVersion = AtlasLoot.FOREVER_VERSION_NUM,
	items = {
		{ -- TURGear
			name = AL["Gear"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Trinkets"] },
				{ 2, 272440, [PRICE_EXTRA_ITTYPE] = "TUF:125" }, -- Defender's Grip Stabilizer
				{ 3, 272439, [PRICE_EXTRA_ITTYPE] = "TUF:125" }, -- Serenity Field
				{ 4, 272438, [PRICE_EXTRA_ITTYPE] = "TUF:125" }, -- Weakness Analyzer
				{ 5, 272437, [PRICE_EXTRA_ITTYPE] = "TUF:125" }, -- Adaptive Combat Assistant
				{ 6, "INV_Box_01", nil, AL["Rings"] },
				{ 7, 272409, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Ring of Awareness
				{ 8, 272408, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Cutthroat's Signet
				{ 9, 272407, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Blessed Band of Light
				{ 10, 272406, [PRICE_EXTRA_ITTYPE] = "272407:1" }, -- Channeler's Ring (upgrade of Blessed Band of Light)
				{ 11, "INV_Box_01", nil, AL["Cloaks"] },
				{ 12, 272415, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Stalwart Cloak
				{ 13, 272414, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Howler's Furs
				{ 14, 272413, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Drape of Recovery
				{ 15, 272411, [PRICE_EXTRA_ITTYPE] = "TUF:75" }, -- Arcanoweave Cloak
			},
		},
		{ -- TURBelts
			name = AL["Belts"],
			[NORMAL_DIFF] = {
				{ 1, 272405, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Redeemer's Waistcord (Paladin)
				{ 2, 272404, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Vindicator's Belt (Paladin)
				{ 3, 272403, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Valiant's Waistguard (Warrior)
				{ 4, 272402, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Prophet's Waistcord (Shaman)
				{ 5, 272401, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Elunite Cord (Druid)
				{ 6, 272399, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Stormseeker's Girdle (Shaman)
				{ 7, 272398, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Caretaker's Cord (Druid)
				{ 8, 272397, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Ranger's Belt (Hunter)
				{ 9, 272396, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Shifter's Belt (Druid)
				{ 10, 272395, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Assassin's Waistguard (Rogue)
				{ 11, 272394, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Penitent's Cinch (Priest)
				{ 12, 272393, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Magician's Cord (Mage)
				{ 13, 272410, [PRICE_EXTRA_ITTYPE] = "TUF:100" }, -- Windseeker's Belt (Shaman)
			},
		},
		{ -- TURRelics
			name = AL["Relics"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Librams"] },
				{ 2, 272436, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Libram of Economy
				{ 3, 272435, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Libram of Law
				{ 4, 272434, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Sentinel's Libram
				{ 5, 228175, [PRICE_EXTRA_ITTYPE] = "TUF:15" }, -- Libram of Holy Alacrity
				{ 6, "INV_Box_01", nil, AL["Totems"] },
				{ 7, 272433, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Burning Totem
				{ 8, 272432, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Totem of the Storm
				{ 9, 272431, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Tidal Totem
				{ 10, 228176, [PRICE_EXTRA_ITTYPE] = "TUF:15" }, -- Totem of Thunder
				{ 11, "INV_Box_01", nil, AL["Idols"] },
				{ 12, 272430, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Swarming Idol
				{ 13, 272429, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Idol of Synthesis
				{ 14, 272428, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Enraged Idol
				{ 15, 272427, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Howling Idol
			},
		},
		{ -- TURMisc
			name = AL["Miscellaneous"],
			[NORMAL_DIFF] = {
				{ 1, "INV_Box_01", nil, AL["Supply Crate"] },
				{ 2, 226405, [PRICE_EXTRA_ITTYPE] = "TUF:5" }, -- Damaged Undermine Supply Crate
				{ 3, 272151, [PRICE_EXTRA_ITTYPE] = "TUF:5" }, -- Damaged Undermine Supply Crate
				{ 4, 236414, [PRICE_EXTRA_ITTYPE] = "TUF:10" }, -- Damaged Undermine Supply Crate
				{ 5, "INV_Box_01", nil, AL["Emblems"] },
				{ 6, 232457, [PRICE_EXTRA_ITTYPE] = "TUF:5" }, -- Emblem of the Worldcore
				{ 7, 232456, [PRICE_EXTRA_ITTYPE] = "TUF:5" }, -- Emblem of the Violet Eye
				{ 8, 232455, [PRICE_EXTRA_ITTYPE] = "TUF:5" }, -- Emblem of Dishonor
				{ 9, 232454, [PRICE_EXTRA_ITTYPE] = "TUF:5" }, -- Emblem of the Wild Gods
				{ 10, "INV_Box_01", nil, AL["Misc"] },
				{ 11, 228189, [PRICE_EXTRA_ITTYPE] = "TUF:25" }, -- Gift of Gob
				{ 16, "INV_Box_01", nil, AL["Materials"] },
				{ 17, 17012, [PRICE_EXTRA_ITTYPE] = "TUF:10" }, -- Core Leather
				{ 18, 17011, [PRICE_EXTRA_ITTYPE] = "TUF:15" }, -- Lava Core
				{ 19, 17010, [PRICE_EXTRA_ITTYPE] = "TUF:15" }, -- Fiery Core
				{ 21, "INV_Box_01", nil, AL["Recipe"] },
				{ 22, 13522, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Recipe: Flask of Chromatic Resistance
				{ 23, 13521, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Recipe: Flask of Supreme Power
				{ 24, 13520, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Recipe: Flask of Distilled Wisdom
				{ 25, 13519, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Recipe: Flask of the Titans
				{ 26, 13518, [PRICE_EXTRA_ITTYPE] = "TUF:50" }, -- Recipe: Flask of Petrification
			},
		},
		{ -- TURCrateContents
			name = AL["Supply Crate Contents"],
			[NORMAL_DIFF] = {
				{ 1, 272151 }, -- Damaged Undermine Supply Crate
				{ 2, 10620 }, -- Thorium Ore
				{ 3, 13466 }, -- Plaguebloom
				{ 4, 13467 }, -- Icecap
				{ 5, 13465 }, -- Mountain Silversage
				{ 6, 15417 }, -- Devilsaur Leather
				{ 7, 14344 }, -- Large Brilliant Shard
				{ 8, 13755 }, -- Raw Winter Squid
				{ 9, 13422 }, -- Stonescale Eel
				{ 10, 13463 }, -- Dreamfoil
				{ 11, 8846 }, -- Gromsblood
				{ 12, 16203 }, -- Greater Eternal Essence
				{ 13, 13468 }, -- Black Lotus
				{ 14, 7080 }, -- Essence of Water
				{ 15, 12820 }, -- Winterfall Firewater
				{ 16, 12811 }, -- Righteous Orb
				{ 17, 12363 }, -- Arcane Crystal
				{ 18, 7082 }, -- Essence of Air
				{ 19, 7078 }, -- Essence of Fire
			},
		},
	},
}
