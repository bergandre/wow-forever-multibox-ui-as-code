-- Changelog entries for World of Warcraft: Forever. Core/Changelog.lua shows every entry the player has not seen yet,
-- once, after an update, and again on request with /al changelog.
--
-- Adding an entry: append a table to the list below with the next free id (ids only ever go up and are never reused),
-- the date, a title and a summary. Sections are instances, bosses list the items that were added; an item is its id or
-- { id, "English name" }. The name is only used while the client does not know the item (new Forever items often
-- are not cached); the client's own name replaces it. Boss and instance names go through AL like the loot tables.
-- An entry lists only what is new in its release. Earlier entries stay: the window lists all updates, and only the ones
-- a player has not seen yet are opened first.
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
if not AtlasLoot.IS_FOREVER then return end
local AL = AtlasLoot.Locales

AtlasLoot.Changelog:Add({
	id = 1,
	date = "2026-11-18",
	title = "New Forever dungeon loot and Crafting blueprints",
	summary = "137 items added to the Forever dungeon loot tables, each one listed for that boss, trash or chest on Wowhead Forever. Every Crafting profession page now ends with a Blueprints section that lists its 24 blueprints.",
	sections = {
		{
			name = AL["Wailing Caverns"],
			bosses = {
				{ name = AL["Lady Anacondra"], items = { { 273098, "Blueprint: Field Guide" } } },
			},
		},
		{
			name = AL["The Deadmines"],
			bosses = {
				{ name = AL["Trash Mobs"], items = { { 1943, "Goblin Mail Leggings" } } },
			},
		},
		{
			name = AL["Excavation Site: Wetlands"],
			bosses = {
				{ name = AL["Trash"], items = { { 286982, "Unearthed Barrier" }, { 286983, "Ancient Cleaver" }, { 286984, "Mark of the Marsh" }, { 286985, "Thicket Bindings" }, { 286986, "Abandoned Leggings" }, { 287068, "Excavated Dagger" } } },
			},
		},
		{
			name = AL["Scarlet Monastery: Graveyard"],
			bosses = {
				{ name = AL["Trash"], items = { { 5756, "Sliverblade" } } },
			},
		},
		{
			name = AL["City of Dalaran"],
			bosses = {
				{ name = AL["Trash"], items = { { 286990, "Arcane Remnant Leggings" }, { 286991, "Roused Nature Footwraps" }, { 286992, "Construct's Grips" }, { 286993, "Suffused Bindings" }, { 286994, "Tattered Kirin Tor Cloak" }, { 286995, "Guardian's Emblem" }, { 286996, "City Guard's Tarnished Blade" } } },
			},
		},
		{
			name = AL["Razorfen Kraul"],
			bosses = {
				{ name = AL["Roogug"], items = { { 6841, "Vial of Phlogiston" } } },
			},
		},
		{
			name = AL["Scarlet Monastery: Armory"],
			bosses = {
				{ name = AL["Trash"], items = { { 7758, "Ruthless Shiv" }, { 7760, "Warchief Kilt" } } },
			},
		},
		{
			name = AL["The Drowned City"],
			bosses = {
				{ name = AL["Zul'Alai"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Var'Taka"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Primeval Elemental"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Captain Dreadrise"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Deathless Marrow"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Min'loth the Serpent"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Gill"], items = { { 271718, "Linken's Boots of Iron" } } },
				{ name = AL["Trash"], items = { { 286998, "Deep Flora Bindings" }, { 286999, "Deathcrawler's Chest" }, { 287000, "Skin-Flayed Footguards" }, { 287001, "Waterlogged Shoulderpads" }, { 287002, "Risen Sentry's Links" }, { 287003, "Corroded Handguards" }, { 287004, "Touch of the Depths" }, { 287005, "Sword of Dismemberment" }, { 287006, "Resurged Axe" } } },
			},
		},
		{
			name = AL["Scarlet Monastery: Cathedral"],
			bosses = {
				{ name = AL["Trash"], items = { { 7758, "Ruthless Shiv" } } },
			},
		},
		{
			name = AL["Krol'dok Stronghold"],
			bosses = {
				{ name = AL["Kroog"], items = { { 279857, "Kroog's Backscratcher" }, { 279863, "Black Horn Necklace" } } },
				{ name = AL["Trash"], items = { { 287007, "Stretched Footpads" }, { 287008, "Ogre Magi's Mantle" }, { 287009, "Twilight Enforcer's Legs" }, { 287010, "Outrider's Gloves" }, { 287011, "Guise of Battle" }, { 287015, "Supreme Smasher" }, { 287016, "Shadow-Seer Orb" } } },
			},
		},
		{
			name = AL["Uldaman"],
			bosses = {
				{ name = AL["Ironaya"], items = { { 274484, "Axe of Inevitable Ruin" } } },
				{ name = AL["Ancient Stone Keeper"], items = { { 274431, "Sandstorm Staff" } } },
			},
		},
		{
			name = AL["Zul'Farrak"],
			bosses = {
				{ name = AL["Theka the Martyr"], items = { { 274638, "Sandfury Pauldrons" }, { 274639, "Sacrificial Chain Vest" }, { 274641, "Theka's Last Breath" } } },
				{ name = AL["Sandarr Dunereaver"], items = { { 274659, "Bloodsand Belt" }, { 274660, "Sandarr's Shoulders" } } },
				{ name = AL["Witch Doctor Zum'rah"], items = { { 274642, "Blood Ritual Ring" } } },
				{ name = AL["Nekrum Gutchewer"], items = { { 274643, "Gutcutter Hatchet" }, { 274644, "Undying Headdress" }, { 274645, "Desert Ziggurat Drape" } } },
				{ name = AL["Dustwraith"], items = { { 12469, "Mutilator" } } },
				{ name = AL["Sergeant Bly"], items = { { 274646, "Arch of the Covenant" }, { 274647, "Farraki Kris" }, { 274648, "The Desert Rose" } } },
				{ name = AL["Hydromancer Velratha"], items = { { 274651, "Zealot Plate" }, { 274652, "Wall of Water" }, { 274653, "Deep Ritual Girdle" } } },
				{ name = AL["Gahz'rilla"], items = { { 274657, "Hydra Leather Legs" } } },
				{ name = AL["Ruuzlu"], items = { { 274654, "Sandfury Guillotine" }, { 274655, "Peacekeeper Wand" } } },
				{ name = AL["Zerillis"], items = { { 274658, "Dune Hacker" } } },
			},
		},
		{
			name = AL["Maraudon"],
			bosses = {
				{ name = AL["Lord Vyletongue"], items = { { 275864, "Putridus Wall" } } },
			},
		},
		{
			name = AL["Alcaz Prison"],
			bosses = {
				{ name = AL["Overseer Wrex"], items = { { 276733, "Grips of Control" } } },
				{ name = AL["The Questioner"], items = { { 274029, "Ornate Shackle Key" } } },
				{ name = AL["Tidemistress Ca'zass"], items = { { 273883, "Ca'zass's Head" }, { 276735, "Tidesong Wand" } } },
				{ name = AL["Katerina the Cleaner"], items = { { 276738, "Katerina's Shanker" }, { 276739, "Cutthroat Chestguard" } } },
				{ name = AL["Blazeroar"], items = { { 276744, "Zarla's Snack Pouch" }, { 276745, "Beastbond Robe" }, { 276890, "Zarla's Journal" } } },
				{ name = AL["Trash"], items = { { 287017, "Chaplain's Mitre" }, { 287018, "Compound Gloves" }, { 287022, "Spaulders of Containment" }, { 287023, "Iron-Wrought Cuffs" }, { 287024, "Mark of Captivity" }, { 287025, "Enchantresses' Spire" } } },
			},
		},
		{
			name = AL["The Temple of Atal'Hakkar"],
			bosses = {
				{ name = AL["Avatar of Hakkar"], items = { { 10663, "Essence of Hakkar" } } },
				{ name = AL["Jammal'an the Prophet"], items = { { 273119, "Blueprint: Fishing Hut" } } },
				{ name = AL["Morphaz"], items = { { 20022, "Azure Key" } } },
			},
		},
		{
			name = AL["Blackrock Depths"],
			bosses = {
				{ name = AL["Grizzle"], items = { { 277117, "Savage Gladiator Shoulders" } } },
				{ name = AL["Golem Lord Argelmach"], items = { { 273113, "Blueprint: Master Forge" } } },
				{ name = AL["Guzzler"], items = { { 276877, "Brewmancer Nightcap" } } },
				{ name = AL["Phalanx"], items = { { 276879, "Backroom Bulwark" } } },
				{ name = AL["Ambassador Flamelash"], items = { { 273122, "Blueprint: Molten Foundry" } } },
				{ name = AL["Magmus"], items = { { 277129, "Fragment of the Firelands" } } },
			},
		},
		{
			name = AL["Lower Blackrock Spire"],
			bosses = {
				{ name = AL["Quartermaster Zigris"], items = { { 273115, "Blueprint: Iron Oven" } } },
			},
		},
		{
			name = AL["Blackmaw Hold"],
			bosses = {
				{ name = AL["Impaan the Imprisoner"], items = { { 280056, "Flameslash Crescent" }, { 280058, "Impish Chain Hood" } } },
				{ name = AL["Bonesnout the Unbroken"], items = { { 280060, "Lucky Shovelnose Tuft" }, { 280061, "Spike Crested Bracers" } } },
				{ name = AL["Elder Shaman Bloodmane"], items = { { 280069, "Shamanic Wristguards" }, { 280070, "Veilpiercer Girdle" } } },
				{ name = AL["Blackmaw Behemoth"], items = { { 280065, "Behemoth Bones" }, { 280067, "Blackmaw Chain Belt" } } },
				{ name = AL["Unbound Spirit"], items = { { 280073, "Burnished Pridescales" } } },
				{ name = AL["Varrox Bleakhoof"], items = { { 280075, "Bleak Eye Shoulderplates" } } },
				{ name = AL["Trash"], items = { { 287029, "Nature Guardian's Legguards" }, { 287030, "Blackmaw Bindings" }, { 287033, "Furbolg Berserker's Boots" }, { 287036, "Satyr's Touch" } } },
			},
		},
		{
			name = AL["Upper Blackrock Spire"],
			bosses = {
				{ name = AL["The Beast"], items = { { 273109, "Blueprint: Trapper's Workbench" } } },
				{ name = AL["Trash"], items = { { 16685, "Magister's Belt" }, { 16716, "Wildheart Belt" }, { 16717, "Wildheart Gloves" }, { 16736, "Belt of Valor" } } },
			},
		},
		{
			name = AL["Shaper's Terrace"],
			bosses = {
				{ name = AL["Cinder"], items = { { 280028, "Heartflame Gauntlets" } } },
				{ name = AL["Vitrix"], items = { { 280028, "Heartflame Gauntlets" } } },
				{ name = AL["Nanaya"], items = { { 273116, "Blueprint: Arcane Forge" } } },
				{ name = AL["Trash"], items = { { 287044, "Predator's Shroud" }, { 287045, "Ancient Mattock" } } },
			},
		},
		{
			name = AL["Dire Maul West"],
			bosses = {
				{ name = AL["Tendris Warpwood"], items = { { 273120, "Blueprint: Seed Hybridizer" } } },
			},
		},
		{
			name = AL["Dire Maul North"],
			bosses = {
				{ name = AL["Tribute"], items = { { 8766, "Morning Glory Dew" }, { 8952, "Roasted Quail" }, { 13444, "Major Mana Potion" }, { 13446, "Major Healing Potion" } } },
			},
		},
		{
			name = AL["Scholomance"],
			bosses = {
				{ name = AL["Vectus"], items = { { 273121, "Blueprint: Sewing Machine" } } },
				{ name = AL["Ras Frostwhisper"], items = { { 273112, "Blueprint: Alchemy Laboratory" } } },
				{ name = AL["Doctor Theolen Krastinov"], items = { { 273118, "Blueprint: Plague Doctor's Laboratory" } } },
				{ name = AL["Kormok"], items = { { 21984, "Left Piece of Lord Valthalak's Amulet" }, { 22046, "Right Piece of Lord Valthalak's Amulet" } } },
			},
		},
		{
			name = AL["Stratholme"],
			bosses = {
				{ name = AL["Malor the Zealous"], items = { { 276397, "Hand of the Zealous" }, { 276398, "Scarlet Malice" }, { 276399, "Plate of the Scarlet Bastion" } } },
				{ name = AL["Baroness Anastari"], items = { { 273124, "Blueprint: Loom" } } },
				{ name = AL["Ezra Grimm"], items = { { 13172, "Grimm's Premium Tobacco" }, { 273117, "Blueprint: Anarchist's Workbench" }, { 273129, "Essence of Anarchy" }, { 276394, "Luxurious Smoking Jacket" }, { 276395, "Grimm's Packing Gloves" }, { 276396, "Ezra's Seal of Authenticity" } } },
			},
		},
		{
			name = AL["Crafting: Alchemy"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273085, "Blueprint: Fermenter" }, { 273112, "Blueprint: Alchemy Laboratory" } } },
			},
		},
		{
			name = AL["Crafting: Blacksmithing"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273086, "Blueprint: Anvil" }, { 273113, "Blueprint: Master Forge" } } },
			},
		},
		{
			name = AL["Crafting: Cooking"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273087, "Blueprint: Journeyman Campfire" }, { 273102, "Blueprint: Cookie's Feast" }, { 273101, "Blueprint: Expert Campfire" }, { 273115, "Blueprint: Iron Oven" } } },
			},
		},
		{
			name = AL["Crafting: Enchanting"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273103, "Blueprint: Arcane Salvager" }, { 273116, "Blueprint: Arcane Forge" } } },
			},
		},
		{
			name = AL["Crafting: Engineering"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273092, "Blueprint: Repair Bot" }, { 273117, "Blueprint: Anarchist's Workbench" } } },
			},
		},
		{
			name = AL["Crafting: First Aid"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273105, "Blueprint: Toxin Study" }, { 273118, "Blueprint: Plague Doctor's Laboratory" } } },
			},
		},
		{
			name = AL["Crafting: Fishing"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273141, "Blueprint: Fishing Rack" }, { 273119, "Blueprint: Fishing Hut" } } },
			},
		},
		{
			name = AL["Crafting: Herbalism"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273106, "Blueprint: Greenhouse" }, { 273120, "Blueprint: Seed Hybridizer" } } },
			},
		},
		{
			name = AL["Crafting: Leatherworking"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273096, "Blueprint: Tanning Rack" }, { 273121, "Blueprint: Sewing Machine" } } },
			},
		},
		{
			name = AL["Crafting: Mining"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273097, "Blueprint: Rock Garden" }, { 273122, "Blueprint: Molten Foundry" } } },
			},
		},
		{
			name = AL["Crafting: Tailoring"],
			bosses = {
				{ name = AL["Blueprints"], items = { { 273099, "Blueprint: Spinning Wheel" }, { 273124, "Blueprint: Loom" } } },
			},
		},
	},
})

AtlasLoot.Changelog:Add({
	id = 2,
	date = "2026-11-20",
	title = "Removed recipes and loot that do not exist in Forever",
	summary = "These entries were copied from Classic and Season of Discovery, but the game has no such items, so they showed as blank rows or empty slots. They are gone now:\n"
		.."- Crafting: 55 recipes (Tailoring 21, Leatherworking 18, Blacksmithing 9, Engineering 5, Enchanting 2), among them Ironvine Breastplate, Gloves and Belt and Shifting Silver Breastplate.\n"
		.."- PvP Class Sets: the Lieutenant Commander's and Champion's sets (27 sets), because half of their pieces are not in the game.\n"
		.."- Razorfen Downs: Lady Falther'ess, none of her loot exists in Forever.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 3,
	date = "2026-11-21",
	title = "Themes for the AtlasLoot windows",
	summary = "You can now choose how AtlasLoot looks. In Forever it starts with Forever Bronze.\n"
		.."\n"
		.."|cffffd100Forever Bronze|r\n"
		.."The look of the game's own panels: a bronze frame, the game's icons and the tabs on the right edge.\n"
		.."\n"
		.."|cffffd100Atlas Nav|r\n"
		.."The sidebar look the addon had until now.\n"
		.."\n"
		.."|cffffd100Classic window|r\n"
		.."The original window. It replaces the \"Use the legacy window\" box.\n"
		.."\n"
		.."A window with a picture of each look opens once after this update. To open it again, type /al themes, or pick a look in Options > AtlasLoot > Theme. A new look applies after a reload.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 4,
	date = "2026-11-22",
	title = "Find upgrades for your equipment",
	summary = "There is a new Upgrades tab. Pick an equipment slot and it lists the items from the AtlasLoot loot tables that are better than what you wear, best first, with the gain and where each one comes from.\n"
		.."\n"
		.."|cffffd100Slots and profiles|r\n"
		.."Every slot of your character has an entry. Choose a profile to say what the stats are worth to you, for example Arms / Fury or Protection for a warrior. The weights are rough estimates, so use the list as a guide.\n"
		.."\n"
		.."|cffffd100What is listed|r\n"
		.."Only items your class can use and that you are the level for. Items that need reputation are listed when you have it, or when you can earn it at your level (those are shown in orange, as a goal). The list updates when you wear something new or gain a level. To look ahead, type /al upgrades ahead 5 to include items up to 5 levels above you, or /al upgrades all on to list items that are no upgrade as well.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 5,
	date = "2026-11-22",
	title = "Tarnished Undermine Real",
	summary = "We have added the Tarnished Undermine Real to these dungeons and bosses:\n"
		.."\n"
		.."|cffffd100The Temple of Atal'Hakkar|r\n"
		.."Atal'alarion, Avatar of Hakkar, Jammal'an the Prophet, Dreamscythe, Morphaz, Shade of Eranikus.\n"
		.."\n"
		.."|cffffd100Blackrock Depths|r\n"
		.."Lord Incendius, Golem Lord Argelmach, Magmus, Emperor Dagran Thaurissan.\n"
		.."\n"
		.."|cffffd100Lower Blackrock Spire|r\n"
		.."Highlord Omokk, Shadow Hunter Vosh'gajin, War Master Voone, Mother Smolderweb, Urok Doomhowl, Halycon, Gizrul the Slavener, Overlord Wyrmthalak.\n"
		.."\n"
		.."|cffffd100Upper Blackrock Spire|r\n"
		.."Pyroguard Emberseer, Warchief Rend Blackhand, General Drakkisath.\n"
		.."\n"
		.."|cffffd100Scholomance|r\n"
		.."Kirtonos the Herald, Jandice Barov, Rattlegore, Ras Frostwhisper, Instructor Malicia, Doctor Theolen Krastinov, Lorekeeper Polkelt, The Ravenian, Lord Alexei Barov, Lady Illucia Barov, Darkmaster Gandling.\n"
		.."\n"
		.."|cffffd100Stratholme|r\n"
		.."The Unforgiven, Timmy the Cruel, Malor the Zealous, Archivist Galford, Balnazzar, Magistrate Barthilas, Baroness Anastari, Maleki the Pallid, Ramstein the Gorger, Baron Rivendare.\n"
		.."\n"
		.."|cffffd100Vendor|r\n"
		.."The new page Collections > World Events > Tarnished Undermine Real lists the 53 items the vendor Pix Xizzix sells for it, with the price of each. It also lists what a Damaged Undermine Supply Crate contains.\n"
		.."\n"
		.."The vendor list, the prices and the drops come from Wowhead Forever. For 15 of the bosses, Wowhead's currency page lists the drop but the boss's own page does not yet, so check those in game.",
	sections = {},
})
