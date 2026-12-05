-----------------------------------------------------------------------
-- Upvalued Lua API.
-----------------------------------------------------------------------
local _G = getfenv(0)

-- ----------------------------------------------------------------------------
-- AddOn namespace.
-- ----------------------------------------------------------------------------
local addonname = ...
local AtlasLoot = _G.AtlasLoot
if AtlasLoot:GameVersion_LT(AtlasLoot.FOREVER_VERSION_NUM) then return end

-- Not claiming the Forever version tag via ItemDB:Add() here on purpose: a page tagged with it makes
-- GetAviableGameVersion() return the Forever tag for this module, which hides every Classic-tagged faction instead of
-- falling back to them. The Forever-only pages at the end of the file carry the Classic tag too.
local AL = AtlasLoot.Locales
local ALIL = AtlasLoot.IngameLocales

-- The faction pages are the Classic ones (data.lua, shared by every client). A few Classic recipes do not exist in Forever:
-- the client knows the item, so the row is there, but the server, Wowhead Forever and warcraftdb have no such item (the
-- 2026-11-26 /al checkids factions all check), and the row shows blank with "Retrieving item information". They are taken
-- out here, for Forever only; Classic, TBC and Wrath keep them.
local NOT_IN_FOREVER = {
	[20382] = true, -- Pattern: Dreamscale Breastplate
	[20506] = true, [20507] = true, [20508] = true, -- Pattern: Spitfire Bracers, Gauntlets, Breastplate
	[20509] = true, [20510] = true, [20511] = true, -- Pattern: Sandstalker Bracers, Gauntlets, Breastplate
	[22209] = true, [22214] = true, -- Plans: Heavy, Light Obsidian Belt
	[22687] = true, [22695] = true, [22698] = true, -- Pattern: Glacial Wrists, Polar Bracers, Icy Scale Bracers
	[22766] = true, [22767] = true, [22768] = true, -- Plans: Ironvine Breastplate, Gloves, Belt
	[22769] = true, [22770] = true, [22771] = true, -- Pattern: Bramblewood Belt, Boots, Helm
}
-- the item Forever has under another id
local FOREVER_ITEM_ID = {
	[15754] = 20254, -- Pattern: Warbear Woolies
}

local storage = AtlasLoot.ItemDB and AtlasLoot.ItemDB.Storage and AtlasLoot.ItemDB.Storage[addonname]
if storage then
	for _, content in pairs(storage) do
		if type(content) == "table" and type(content.items) == "table" then
			for _, boss in ipairs(content.items) do
				for difficulty, rows in pairs(boss) do
					if type(difficulty) == "number" and type(rows) == "table" and not rows.OnRequest and not rows.__linkedInfo then
						for i = #rows, 1, -1 do
							local row = rows[i]
							if type(row) == "table" then
								if NOT_IN_FOREVER[row[2]] then
									table.remove(rows, i)
								elseif FOREVER_ITEM_ID[row[2]] then
									row[2] = FOREVER_ITEM_ID[row[2]]
								end
							end
						end
					end
				end
			end
		end
	end
end

-- Factions that only Forever has. They are filed like the Classic pages above (same module data, same tag), so the module keeps
-- showing the Classic factions as well: ItemDB:Add() returns the module's data and AddDifficulty/AddContentType give back
-- what data.lua made.
local data = AtlasLoot.ItemDB:Add(addonname, 1, 1)
local NORMAL_DIFF = data:AddDifficulty(AL["Normal"], "n", 1, nil, true)
local FACTIONS_CONTENT = data:AddContentType(AL["Factions"], ATLASLOOT_FACTION_COLOR)
local FACTIONS2_CONTENT = data:AddContentType(AL["Secondary factions"], {0.1, 0.3, 0.1, 1})
local ALLIANCE_DIFF = data:AddDifficulty(FACTION_ALLIANCE, "alliance", nil, 1)
local HORDE_DIFF = data:AddDifficulty(FACTION_HORDE, "horde", nil, 1)

-- Barkskin Burrow (Mount Hyjal, faction 2747, https://www.wowhead.com/forever/faction=2747): furbolgs, vendor Dala Fairmaw
-- (npc 256629), who sells for Deadwood Tribal Beads (item 263439, dropped by the Deadwood furbolgs). Standing and price of each
-- item are from the vendor page, the quest rewards from the faction page (checked against the item pages 2026-11-27).
data["BarkskinBurrow"] = {
	FactionID = 2747,
	ForeverOnly = true, -- the dev tools (/al checkids factions) count it as Forever content although it has the Classic tag
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Exalted
			name = ALIL["Exalted"],
			[NORMAL_DIFF] = {
				{ 1, "f2747rep8" },
				{ 2, 268873 }, -- Defender of the Barkskin (25 Deadwood Tribal Beads)
				{ 3, 13517 }, -- Recipe: Alchemist's Stone (10 Deadwood Tribal Beads)
				{ 17, 263439 }, -- Deadwood Tribal Beads
			},
		},
		{ -- Revered
			name = ALIL["Revered"],
			[NORMAL_DIFF] = {
				{ 1, "f2747rep7" },
				{ 2, 274417 }, -- Barkskin Baubles (10 Deadwood Tribal Beads)
				{ 3, 274418 }, -- Burrow Barricade (10 Deadwood Tribal Beads)
				{ 4, 274419 }, -- Bear Poking Stick (20 Deadwood Tribal Beads)
				{ 5, 274420 }, -- Wisepaw Totem (20 Deadwood Tribal Beads)
				{ 17, 263439 }, -- Deadwood Tribal Beads
			},
		},
		{ -- Honored
			name = ALIL["Honored"],
			[NORMAL_DIFF] = {
				{ 1, "f2747rep6" },
				{ 2, 262801 }, -- Barkskin Satchel (15 Deadwood Tribal Beads)
				{ 3, 254134 }, -- Pattern: Mooncloth Reagent Bag (10 Deadwood Tribal Beads)
				{ 4, 274424 }, -- Formula: Enchant Gloves - Lotus Claw (10 Deadwood Tribal Beads)
				{ 17, 263439 }, -- Deadwood Tribal Beads
			},
		},
		{ -- Friendly
			name = ALIL["Friendly"],
			[NORMAL_DIFF] = {
				{ 1, "f2747rep5" },
				{ 2, 274415 }, -- Recipe: Sweetpaw Jam (5 Deadwood Tribal Beads)
				{ 17, 263439 }, -- Deadwood Tribal Beads
			},
		},
		{ -- Quest rewards
			name = AL["Quest Rewards"],
			[NORMAL_DIFF] = {
				{ 2, 269741 }, -- Scented Runewood Brooch (Open Season)
				{ 4, 275291 }, -- Staff of the Deeproar (Deeproar Down)
				{ 5, 275293 }, -- Barkskin Scepter (Deeproar Down)
				{ 6, 275296 }, -- Deadwood Boomstick (Deeproar Down)
				{ 8, 275390 }, -- Shallow Bindings (Water of Hyjal)
				{ 9, 275434 }, -- Murkborn Girdle (Water of Hyjal)
				{ 17, 267341 }, -- Sweetpaw Jam (Sweetpaw Jam)
				{ 18, 18253 }, -- Major Rejuvenation Potion (Burrow Beetles)
			},
		},
	},
}

-- The other factions that Wowhead Forever lists reward items for and the Classic pages above do not have (the faction list and
-- the faction and vendor pages of 2026-11-27, tools/wowhead/forever_faction_pages.jsonl). Only the Barkskin Burrow vendor page
-- (Dala Fairmaw) gives the standing each item needs; for these the vendor page has none, so the items are listed per vendor.
-- Nightclaw Druids (Forever, faction 2758): Vayn Moongaze (npc 254151) sells the Cloudy and Azure plans and patterns. Wowhead does not give the standing each needs.
data["NightclawDruids"] = {
	FactionID = 2758,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Cloudy
			name = "Cloudy plans and patterns",
			[NORMAL_DIFF] = {
				{ 1, 276928 }, -- Plans: Cloudy Skyforged Chainmail
				{ 2, 276929 }, -- Plans: Cloudy Skyforged Wristguards
				{ 3, 276930 }, -- Plans: Cloudy Skyforged Gauntlets
				{ 4, 276931 }, -- Plans: Cloudy Skyforged Chain
				{ 5, 276932 }, -- Plans: Cloudy Skyforged Legguards
				{ 6, 276933 }, -- Plans: Cloudy Skyforged Greaves
				{ 8, 276934 }, -- Pattern: Cloudy Gustwoven Harness
				{ 9, 276935 }, -- Pattern: Cloudy Gustwoven Bracers
				{ 10, 276936 }, -- Pattern: Cloudy Gustwoven Gloves
				{ 11, 276937 }, -- Pattern: Cloudy Gustwoven Belt
				{ 12, 276938 }, -- Pattern: Cloudy Gustwoven Trousers
				{ 13, 276939 }, -- Pattern: Cloudy Gustwoven Boots
				{ 16, 276940 }, -- Pattern: Cloudy Windraveled Jerkin
				{ 17, 276941 }, -- Pattern: Cloudy Windraveled Armguards
				{ 18, 276942 }, -- Pattern: Cloudy Windraveled Mitts
				{ 19, 276943 }, -- Pattern: Cloudy Windraveled Strap
				{ 20, 276944 }, -- Pattern: Cloudy Windraveled Pants
				{ 21, 276945 }, -- Pattern: Cloudy Windraveled Footwraps
				{ 23, 276946 }, -- Pattern: Cloudy Stormsewn Vest
				{ 24, 276947 }, -- Pattern: Cloudy Stormsewn Cuffs
				{ 25, 276948 }, -- Pattern: Cloudy Stormsewn Handwraps
				{ 26, 276949 }, -- Pattern: Cloudy Stormsewn Cord
				{ 27, 276950 }, -- Pattern: Cloudy Stormsewn Leggings
				{ 28, 276951 }, -- Pattern: Cloudy Stormsewn Shoes
			},
		},
		{ -- Azure
			name = "Azure plans and patterns",
			[NORMAL_DIFF] = {
				{ 1, 276952 }, -- Plans: Azure Skyforged Chainmail
				{ 2, 276953 }, -- Plans: Azure Skyforged Wristguards
				{ 3, 276954 }, -- Plans: Azure Skyforged Gauntlets
				{ 4, 276955 }, -- Plans: Azure Skyforged Chain
				{ 5, 276956 }, -- Plans: Azure Skyforged Legguards
				{ 6, 276957 }, -- Plans: Azure Skyforged Greaves
				{ 8, 276958 }, -- Pattern: Azure Gustwoven Harness
				{ 9, 276959 }, -- Pattern: Azure Gustwoven Bracers
				{ 10, 276960 }, -- Pattern: Azure Gustwoven Gloves
				{ 11, 276961 }, -- Pattern: Azure Gustwoven Belt
				{ 12, 276962 }, -- Pattern: Azure Gustwoven Trousers
				{ 13, 276963 }, -- Pattern: Azure Gustwoven Boots
				{ 16, 276964 }, -- Pattern: Azure Windraveled Jerkin
				{ 17, 276965 }, -- Pattern: Azure Windraveled Armguards
				{ 18, 276966 }, -- Pattern: Azure Windraveled Mitts
				{ 19, 276967 }, -- Pattern: Azure Windraveled Strap
				{ 20, 276968 }, -- Pattern: Azure Windraveled Pants
				{ 21, 276969 }, -- Pattern: Azure Windraveled Footwraps
				{ 23, 276970 }, -- Pattern: Azure Stormsewn Vest
				{ 24, 276971 }, -- Pattern: Azure Stormsewn Cuffs
				{ 25, 276972 }, -- Pattern: Azure Stormsewn Handwraps
				{ 26, 276973 }, -- Pattern: Azure Stormsewn Cord
				{ 27, 276974 }, -- Pattern: Azure Stormsewn Leggings
				{ 28, 276975 }, -- Pattern: Azure Stormsewn Shoes
			},
		},
		{ -- Other
			name = "Other",
			[NORMAL_DIFF] = {
				{ 2, 280347 }, -- Shadowgale Squirrel
				{ 3, 280363 }, -- Nightclaw Mantle
			},
		},
	},
}

-- Kirin Tor (Forever, faction 2740, Alliance only): Archmage Alvareaux (npc 32287). Wowhead does not give the standing each item needs.
data["KirinTor"] = {
	FactionID = 2740,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS_CONTENT,
	LoadDifficulty = ALLIANCE_DIFF,
	items = {
		{ -- Archmage Alvareaux
			name = "Archmage Alvareaux",
			[ALLIANCE_DIFF] = {
				{ 1, 276984, [ATLASLOOT_IT_ALLIANCE] = true }, -- Plans: Azure Skyforged Helm
				{ 2, 276985, [ATLASLOOT_IT_ALLIANCE] = true }, -- Plans: Azure Skyforged Pauldrons
				{ 4, 276986, [ATLASLOOT_IT_ALLIANCE] = true }, -- Pattern: Azure Gustwoven Hood
				{ 5, 276987, [ATLASLOOT_IT_ALLIANCE] = true }, -- Pattern: Azure Gustwoven Spaulders
				{ 7, 276988, [ATLASLOOT_IT_ALLIANCE] = true }, -- Pattern: Azure Windraveled Cover
				{ 8, 276989, [ATLASLOOT_IT_ALLIANCE] = true }, -- Pattern: Azure Windraveled Drapes
				{ 10, 276990, [ATLASLOOT_IT_ALLIANCE] = true }, -- Pattern: Azure Stormsewn Cowl
				{ 11, 276991, [ATLASLOOT_IT_ALLIANCE] = true }, -- Pattern: Azure Stormsewn Epaulets
				{ 16, 285327, [ATLASLOOT_IT_ALLIANCE] = true }, -- Kirin Tor Tabard
			},
		},
	},
}

-- Earthen Ring (Forever, faction 2787, Horde only): Sutara Plainstalker (npc 264078). Wowhead does not give the standing each item needs.
data["EarthenRing"] = {
	FactionID = 2787,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS_CONTENT,
	LoadDifficulty = HORDE_DIFF,
	items = {
		{ -- Sutara Plainstalker
			name = "Sutara Plainstalker",
			[HORDE_DIFF] = {
				{ 1, 276976, [ATLASLOOT_IT_HORDE] = true }, -- Plans: Cloudy Skyforged Helm
				{ 2, 276977, [ATLASLOOT_IT_HORDE] = true }, -- Plans: Cloudy Skyforged Pauldrons
				{ 4, 276978, [ATLASLOOT_IT_HORDE] = true }, -- Pattern: Cloudy Gustwoven Hood
				{ 5, 276979, [ATLASLOOT_IT_HORDE] = true }, -- Pattern: Cloudy Gustwoven Spaulders
				{ 7, 276980, [ATLASLOOT_IT_HORDE] = true }, -- Pattern: Cloudy Windraveled Cover
				{ 8, 276981, [ATLASLOOT_IT_HORDE] = true }, -- Pattern: Cloudy Windraveled Drapes
				{ 10, 276982, [ATLASLOOT_IT_HORDE] = true }, -- Pattern: Cloudy Stormsewn Cowl
				{ 11, 276983, [ATLASLOOT_IT_HORDE] = true }, -- Pattern: Cloudy Stormsewn Epaulets
			},
		},
	},
}

-- Guardians of Hyjal (Forever, faction 2765): Rhylin Stonethorn (npc 255151). Wowhead does not give the standing each item needs.
data["GuardiansOfHyjal"] = {
	FactionID = 2765,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Rhylin Stonethorn
			name = "Rhylin Stonethorn",
			[NORMAL_DIFF] = {
				{ 2, 274025 }, -- Guardians of Hyjal Tabard
				{ 3, 274379 }, -- Rousing Seed Pod
			},
		},
	},
}

-- Powderfuse (Forever, faction 2827, a Steamwheedle town): Friz Frazzlespark (npc 255897) sells these next to his general goods. Wowhead does not give the standing each needs.
data["Powderfuse"] = {
	FactionID = 2827,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS2_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Friz Frazzlespark
			name = "Friz Frazzlespark",
			[NORMAL_DIFF] = {
				{ 2, 276199 }, -- Haughty Fellow's Monocle
				{ 3, 276200 }, -- Crawler's Clackers
				{ 4, 276201 }, -- Misplaced Pantaloons
				{ 5, 276202 }, -- Disengagement Ring
				{ 6, 276203 }, -- Primitive Fishing Pole
				{ 7, 276204 }, -- Thrash's Trash
			},
		},
	},
}

-- Booty Bay (Forever, faction 21): Gezzy Gunkgear (npc 265575) sells these. Wowhead does not give the standing each needs.
data["BootyBay"] = {
	FactionID = 21,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS2_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Gezzy Gunkgear
			name = "Gezzy Gunkgear",
			[NORMAL_DIFF] = {
				{ 2, 274022 }, -- Tough Guy's Eyepatch
				{ 3, 274745 }, -- Deckswabber's Mitts
				{ 4, 274746 }, -- Sea Giant's Toe Ring
				{ 5, 274747 }, -- Soggy Boots
				{ 6, 274748 }, -- Booty Bay Bruiser's Buckshot
				{ 7, 274749 }, -- Souvenir Sea Shell
			},
		},
	},
}

-- Gadgetzan (Forever, faction 369): Rettrick (npc 265576) sells these. Wowhead does not give the standing each needs.
data["Gadgetzan"] = {
	FactionID = 369,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS2_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Rettrick
			name = "Rettrick",
			[NORMAL_DIFF] = {
				{ 2, 274023 }, -- Stolen Wastewander Cowl
				{ 3, 274750 }, -- Reflective Wristguards
				{ 4, 274751 }, -- Sunburn Spaulders
				{ 5, 274752 }, -- Sandstorm Cover
				{ 6, 274753 }, -- Jhordy's Misplaced Screwdriver
				{ 7, 274754 }, -- Suspicious Spare Part
			},
		},
	},
}

-- Everlook (Forever, faction 577): Zippie Fizzbolt (npc 265577) sells these. Wowhead does not give the standing each needs.
data["Everlook"] = {
	FactionID = 577,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS2_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Zippie Fizzbolt
			name = "Zippie Fizzbolt",
			[NORMAL_DIFF] = {
				{ 2, 274024 }, -- Fizzbolt's Fashionable Fedora
				{ 3, 274755 }, -- Steamwheedle Grips
				{ 4, 274756 }, -- Impractical Headwarmer
				{ 5, 274757 }, -- Substandard Belt Chain
				{ 6, 274758 }, -- Coldmetal Guard
				{ 7, 274759 }, -- Everlook Pathcarver
				{ 8, 274760 }, -- Everlook Delivery Bot
				{ 9, 274761 }, -- Parachute-Priest Pager
			},
		},
	},
}

-- Ratchet (Forever, faction 470): Winklespark (npc 265574) sells these. Wowhead does not give the standing each needs.
data["Ratchet"] = {
	FactionID = 470,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS2_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Winklespark
			name = "Winklespark",
			[NORMAL_DIFF] = {
				{ 2, 274021 }, -- Barrens Headband
				{ 3, 274740 }, -- Quilted Cloak
				{ 4, 274741 }, -- Rumpled Kilt
				{ 5, 274742 }, -- Ratchet Wristwraps
				{ 6, 274743 }, -- Defective Samophlange
				{ 7, 274744 }, -- Barrens Basher
			},
		},
	},
}

-- The Watchers (Forever, faction 2819): the faction page of Wowhead lists these 18 items as the faction's rewards. Their quartermaster Nelanna Keeneye (npc 266861) has no vendor list on Wowhead, so who sells them and at which standing is not known.
data["TheWatchers"] = {
	FactionID = 2819,
	ForeverOnly = true,
	NewPage = "2026-11-28", -- NEW in the page list until opened; a new tag shows it again, removing it ends it (skill new-pages)
	ContentType = FACTIONS_CONTENT,
	LoadDifficulty = NORMAL_DIFF,
	items = {
		{ -- Rewards
			name = "Rewards",
			[NORMAL_DIFF] = {
				{ 2, 275968 }, -- Initiate's Signet of Ferocity
				{ 3, 275969 }, -- Initiate's Signet of Brilliance
				{ 4, 275970 }, -- Initiate's Signet of Resolve
				{ 5, 275971 }, -- Initiate's Signet of Vigilance
				{ 7, 275972 }, -- Tracker's Signet of Ferocity
				{ 8, 275973 }, -- Tracker's Signet of Brilliance
				{ 9, 275974 }, -- Tracker's Signet of Resolve
				{ 10, 275975 }, -- Tracker's Signet of Vigilance
				{ 12, 275976 }, -- Watcher's Signet of Ferocity
				{ 13, 275977 }, -- Watcher's Signet of Brilliance
				{ 14, 275979 }, -- Watcher's Signet of Resolve
				{ 15, 275980 }, -- Watcher's Signet of Vigilance
				{ 17, 275981 }, -- Warden's Signet of Ferocity
				{ 18, 275982 }, -- Warden's Signet of Brilliance
				{ 19, 275983 }, -- Warden's Signet of Resolve
				{ 20, 275984 }, -- Warden's Signet of Vigilance
				{ 17, 277153 }, -- Intricate Filigree
				{ 18, 277519 }, -- Nelanna's Enchanted Jewel
			},
		},
	},
}
