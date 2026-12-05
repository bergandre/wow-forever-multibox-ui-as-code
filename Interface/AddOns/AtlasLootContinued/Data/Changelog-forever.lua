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
	id = 5,
	date = "2026-11-22",
	title = "Find upgrades for your equipment, and Tarnished Undermine Real",
	summary = "|cffffd100Find upgrades for your equipment|r\n"
		.."There is a new Upgrades tab. Pick an equipment slot and it lists the items from the AtlasLoot loot tables that are better than what you wear, best first, with the gain and where each one comes from.\n"
		.."\n"
		.."|cffffd100Slots and profiles|r\n"
		.."Every slot of your character has an entry. Choose a profile to say what the stats are worth to you, for example Arms / Fury or Protection for a warrior. The weights are rough estimates, so use the list as a guide.\n"
		.."\n"
		.."|cffffd100What is listed|r\n"
		.."Only items your class can use and that you are the level for. Items that need reputation are listed when you have it, or when you can earn it at your level (those are shown in orange, as a goal). The list updates when you wear something new or gain a level. To look ahead, type /al upgrades ahead 5 to include items up to 5 levels above you, or /al upgrades all on to list items that are no upgrade as well."
		.."\n\n"
		.."|cffffd100Tarnished Undermine Real|r\n"
		.."We have added the Tarnished Undermine Real to these dungeons and bosses:\n"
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

AtlasLoot.Changelog:Add({
	id = 7,
	date = "2026-11-23",
	title = "Adjustable upgrades, Mage scrolls, better food lists and tooltips with sources",
	summary = "|cffffd100Upgrades|r\n"
		.."- Click an item in the Upgrades tab to open the dungeon, boss or vendor it comes from.\n"
		.."- It now offers the armor your class can really wear at your level. A hunter sees leather and mail from level 40 (and leather before that), a warrior sees plate from level 40, and everyone can wear cloth.\n"
		.."- New settings page, Options > Upgrades: set what each stat is worth to you per profile, for example more agility. A button puts a profile back to the default, and the two slash settings (levels ahead, list items that are no upgrade) are on the page too. The page needs one restart of the game to appear.\n"
		.."\n"
		.."|cffffd100Crafting|r\n"
		.."- Mage: a new page lists the Study spell and every scroll the Bundle of Scrolls can give (imbue, combat and utility scrolls, familiars, weapon scrolls), and the Comprehension scrolls you study with it.\n"
		.."- Cooking: foods are listed by what they give in Forever, not by what they gave in Classic. Mightfish Steak is under Attack Power now, Nightfin Soup under Spell Damage and Grilled Squid under Critical Strike. The new categories are Attack Power, Spell Damage, Healing Power, Critical Strike, Armor and Skill.\n"
		.."- Blacksmithing, Leatherworking and Tailoring list armor sets (Officer's, ...) again, next to the slot categories.\n"
		.."\n"
		.."|cffffd100Windows|r\n"
		.."- Forever Bronze shows the loot in rows of one line, so more items fit. For the two-line rows, set Options > AtlasLoot > Loot row size to Normal and reload.\n"
		.."- Loot tables with more than one page have page arrows below the list.\n"
		.."- Options > AtlasLoot > Sort dungeons lists the dungeons by level instead of by name.\n"
		.."- Fixed rows that showed only their second item (Darkmoon, Factions and Crafting)."
		.."\n\n"
		.."|cffffd100Tooltips|r\n"
		.."- Item tooltips (bags, the loot window and chat links) show where an item comes from again: the dungeon and boss, the recipe source and profession rank, the vendor price, favourites, the item id and the item level. The game's new tooltip system no longer told the addon when an item was shown.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 9,
	date = "2026-11-25",
	title = "Upgrades for you in every dungeon, a new Favourites window with outfits, the game's own window frame and tooltips with sources for the new dungeons",
	summary = "|cffffd100Tooltips|r\n"
		.."- Recipes (Plans, Patterns, ...) show where they drop; their tooltips were read as the item they make. Items of the Forever dungeons that were not in the old source list (Krol'dok Stronghold and the other new dungeons, and the new items of the old ones) now show their dungeon and boss in item tooltips, in your bags too."
		.."\n\n"
		.."|cffffd100Upgrades|r\n"
		.."- Every dungeon and raid page has a new entry, Upgrades for you, at the bottom of its list below Trash. It shows the items of that dungeon that are better than what you wear, for your class and profile, best first, with the gain, the slot and the boss. Each difficulty has its own list. Click an item to open the boss it drops from, and click the first row to switch to another profile (spec) of your class.\n"
		.."- Gear you wear with a bonus such as \"of the Wolf\" is now measured with its real stats. Before, it counted as plain armor, so almost anything looked like a big upgrade.\n"
		.."- Armor of a lighter type than your class wears best counts for less: a hunter at level 40 or more prefers mail over leather and cloth, and a warrior or paladin prefers plate.\n"
		.."- Hunters are no longer offered off-hand weapons. A worn item that is worth nothing to your profile is no longer called an empty slot.\n"
		.."- New slash command /al upgrades worn: shows what the Upgrades search reads of each item you wear. /al upgrades also works straight after a reload now."
		.."\n\n"
		.."|cffffd100Windows|r\n"
		.."- Forever Bronze now uses the game's own window frame: its border, title bar with the round portrait of the open module, close button, inner panels and the module tabs on the right edge. The window is a little taller. If you prefer the drawn frame, type /al chrome custom and reload; /al chrome default goes back."
		.."\n- The dungeons in the list show their level range again. Options > AtlasLoot > Show level range if available turns it off."
		.."\n\n"
		.."|cffffd100Favourites|r\n"
		.."- Favourites has a new window in the same frame as the main window, with Outfits, a character model and your items shown as previews on your character. Only available with the Atlas Nav window style; /al style legacy brings the old Favourites window back.\n"
		.."- On the left are your Outfits. Every favourites list you already have is there, profile lists first and then the global ones, with the items you had chosen for each slot. Click an outfit to wear it. Right-click it to rename, duplicate or remove it (the two base lists are emptied and hidden instead of deleted). New outfit makes another, Show worn gear shows what you wear now.\n"
		.."- Next to the Outfits are the model and the equipment slots. On the right the items are shown on your character, 15 to a page. Favourites shows the items of the outfit; All items shows every item there is for the slot you click, for example all shoulders, also the ones from vendors, crafting and quests that no boss drops, with a search field and a switch that keeps only what your class can wear.\n"
		.."- Click an item to try it on the model; Alt + click adds it to your favourites. Trying on does not save anything: Save outfit keeps the look in the slots as the outfit, and it lights up while there is something to save."
			.."\n\n"
			.."|cffffd100Profiles|r\n"
			.."- The profile you pick in the options (also Default or one shared by your characters) is now kept after a reload. Before, a character could fall back to its own profile at the next reload or login.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 10,
	date = "2026-11-26",
	title = "World Blues and Quest Blues pages, Forever tabards, mounts and pets, where recipes come from, and 39 more dungeon items",
	summary = "|cffffd100Collections|r\n"
		.."- New page World Blues: all 269 blue items that drop in the open world, sorted by armor and weapon type.\n"
		.."- New page Quest Blues: the 244 blue items that quests give, with the quest beside each item.\n"
		.."- World Epics are back on their page, with the items that were missing.\n"
		.."- Tabards, Mounts and Companions list what only Forever has: 14 tabards (the Farholde Keep Tabard, ...) and the new mounts and pets, grouped by Quest, Vendor, Drops or Misc. Wrath tabards that do not exist on Forever are gone.\n"
		.."- Legendarys: the weaker Thunderfury and Sulfuras of item level 45 that Forever added are listed next to the Classic ones, with a blue \"Forever\" tag, and Ashbringer is listed too.\n"
		.."- Items that the Forever servers do not have (they showed as empty rows) are removed from the Collections pages, and from the Factions pages: 18 recipes of Cenarion Circle, Hydraxian Waterlords and Timbermaw Hold."
		.."\n\n"
		.."|cffffd100Dungeons|r\n"
		.."- 39 more items that drop in the Forever dungeons: Stratholme, Scholomance, Dire Maul East, Blackrock Depths, Upper Blackrock Spire (the Pattern: Black Dragonscale Helm), Uldaman, Blackmaw Hold, Alcaz Prison and Shaper's Terrace, among them 13 recipes (Formulas, Patterns, Plans and Schematics) on the page of the mob that drops them."
		.."\n\n"
		.."|cffffd100Tooltips|r\n"
		.."- An item that rare monsters drop in the open world names them: Zone - Name of the rare.\n"
		.."- A quest reward shows Quest - the quest (Completed, In progress or Available).\n"
		.."- Recipes you can not find on a loot page (748 of them) say where they come from: the monsters that drop them, the zones for recipes that many bosses drop, the vendors (only the ones your faction can use) and the quests. The item a recipe makes shows the same under its profession, so the Black Dragonscale Helm says it can be crafted and where its pattern drops."
		.."\n\n"
		.."|cffffd100Search|r\n"
		.."- The search of the main window finds crafted items (Elixir of the Mongoose) and enchants by name."
		.."\n\n"
		.."|cffffd100Favourites|r\n"
		.."- The Favourites button has a banner with an arrow until you have opened the new window.\n"
		.."- All items has a Filter button: only your class, and the armor and weapon types (Cloth, Leather, Mail, Plate, Shields, axes, swords, bows, ...).\n"
		.."- Only my class knows the class of Forever's own items, and leaves out the set pieces of other classes (a hunter no longer gets the shaman Earthshatter Headpiece)."
		.."\n\n"
		.."|cffffd100Options|r\n"
		.."- Upgrades: the settings tabs open on the profile you use, and choosing a tab makes it the profile in use.\n"
		.."- The minimap button keeps its position and settings for all your characters.\n"
		.."- Fixed an error when the information of a cleared set row arrived late.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 11,
	date = "2026-11-27",
	title = "PvP Premier gear and Darkspear Islands, NEW markers for Upgrades, grey out loot your class can't use, and 15 dungeon rows that do not exist removed",
	summary = "|cffffd100PvP|r\n"
		.."- New Premier sections on the Armor, Weapons and Insignia pages: the honor gear of the PvP vendors that costs Honor and Marks of Honor, for your faction. 128 items that no page listed: bracers, belts, shoulders, helms, robes, gloves, cloaks, tabards, the 8 Emboldened Seals, weapons, shields, tomes and the Greater and Sergeant's Insignia.\n"
		.."- New page Darkspear Islands: the new battleground's reputation rewards (Theramore Expeditionary Force for the Alliance, Darkspear Raiders for the Horde) by standing, and its Mark of Honor and care packages as quest rewards.\n"
		.."- The tooltip of a PvP vendor item says what it costs: the Honor, the gold and the Mark of Honor (Vendor: ...). It follows Options > Show vendor prices.\n"
		.."- The empty PvP Ranks list is gone from the PvP pages; it showed nothing in the game."
		.."\n\n"
		.."|cffffd100Upgrades|r\n"
		.."- The Upgrades tab on the left of the window has a NEW banner, like the Favourites button, until you have opened the tab or closed the banner. Its tooltip tells what is new.\n"
		.."- The Upgrades for you entry below Trash on every dungeon page has a cyan NEW until you have opened it once."
		.."\n\n"
		.."|cffffd100Options|r\n"
		.."- New setting Options > AtlasLoot > Grey out loot my class can't use: the items on the loot pages that your class can not use are dimmed, and you can still point at them for the tooltip. The class icon next to the game logo at the top right of the window switches it too. It was a button in the bottom bar of the old window."
		.."\n\n"
		.."|cffffd100Dungeons|r\n"
		.."- 15 rows are removed that the game does not have, so they no longer show as blank rows: Sever (Shadowfang Keep), Revanchion (Dire Maul West), Lord Blackwood (Scholomance), Atiesh and Andonisus (Stratholme), Rockfist (Blackrock Depths), Chillpike (Lower Blackrock Spire), Pristine Hide of the Beast (Upper Blackrock Spire), Darkshade Gloves and Detention Strap (Scholomance), and the Waistband and Staff of Balzaphon.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 12,
	date = "2026-11-28",
	title = "Ten new faction pages",
	summary = "|cffffd100Factions|r\n"
		.."- New faction page Barkskin Burrow (Mount Hyjal): what Dala Fairmaw sells at Friendly, Honored, Revered and Exalted for Deadwood Tribal Beads, and the items its quests give.\n"
		.."- Nine more factions that have items on Wowhead Forever and no page yet: Nightclaw Druids (48 plans and patterns), Kirin Tor (Alliance) and Earthen Ring (Horde), Guardians of Hyjal, The Watchers (18 items), and the Steamwheedle towns Booty Bay, Gadgetzan, Everlook, Ratchet and Powderfuse. Wowhead does not say at which standing these items unlock, so they are listed per vendor."
		.."\n\n"
		.."|cffffd100Window|r\n"
		.."- The list of updates in the What's new window scrolls and stays above the footer.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 13,
	date = "2026-11-29",
	title = "New Skinning page",
	summary = "|cffffd100Crafting|r\n"
		.."- New Skinning page under the gathering professions. It lists the 44 materials that creatures give when they are skinned, as Wowhead Forever lists them: leather, hides, scales (dragonscales, whelp scales, Deviate and scorpid scales), special leathers (Chimera, Warbear, Frostsaber, Devilsaur, Primal Bat and Tiger, silithid carapace and chitin) and the scales that only raid bosses give. It includes the Forever items Pristine Leather, Hide and Scale and Fel Leather and Fel Hide.\n"
		.."- The leather and Cured Hide recipes (Light to Rugged Leather, Cured Light to Rugged Hide and Faintly Glowing Leather) moved from the Leatherworking page, under Misc, to the new page. Leatherworking keeps the armor kits and the Heavy Leather Ball.",
	sections = {},
})

AtlasLoot.Changelog:Add({
	id = 14,
	date = "2026-12-02",
	title = "Quest Rewards for 32 dungeons, a Keys page, Upgrades offers items the professions make, and Alterac Valley quest rewards on Quest Blues",
	summary = "|cffffd100Dungeons|r\n"
		.."- Stratholme is now two pages, Stratholme - Living and Stratholme - Undead, like the Scarlet Monastery wings. Living has Skul, the Stratholme Courier, Hearthsinger Forresten, The Unforgiven, Postmaster Malown, Timmy the Cruel, Malor the Zealous, Crimson Hammersmith, Cannon Master Willey, Archivist Galford, Balnazzar and Ezra Grimm; Undead has Magistrate Barthilas, Stonespine, Baroness Anastari, the Black Guard Swordsmith, Nerub'enkan, Maleki the Pallid, Ramstein the Gorger and Baron Rivendare. Each page has its own Trash, with the items that drop from the creatures of that side; an item that drops on both sides is on both pages."
		.."\n"
		.."- Baron Aquanis is back on the Blackfathom Deeps page, with the Strange Water Globe and Pattern: Filigreed Flame Circlet, the drops Wowhead Forever shows for him."
		.."\n"
		.."- 15 boss levels on the dungeon pages are corrected or filled in, among them Balnazzar (62 instead of the skull), Archmage Arugal, Bloodmage Thalnos, Dustwraith, Avatar of Hakkar, Death Knight Darkreaver, Lord Valthalak, Kormok and Mor Grayhoof."
		.."\n"
		.."- 32 dungeon pages have a new entry, Quest Rewards, below Trash: the quests of the dungeon for your side and the items each one rewards, for example Beastslayer's Trident from Mapping the Way Forward in The Shaper's Terrace or the Shadowshard pendants in Maraudon. The items are found by the search and are offered by Upgrades for you too. Dungeons with no quest that rewards an item on Wowhead Forever (Dire Maul West, Stratholme) and the raids have no entry; the quests of Dire Maul East and North and of Razorfen Kraul are only the ones we know of."
		.."\n"
		.."- The dungeons no longer list all the keys of the game. 17 dungeon pages have a new entry, Misc, below Trash. It holds the one key that belongs to the dungeon (The Scarlet Key in the four Scarlet Monastery wings, the Crescent Key in Dire Maul West, the Gordok Courtyard Key in Dire Maul North, the Skeleton Key in Scholomance, the Key to the City in the two Stratholme pages, the Shadowforge Key in Blackrock Depths and the Workshop Key in Gnomeregan) and the small lists that were entries of their own, each under its own heading: Defias Gunpowder in The Deadmines; Jordan's Smithing Hammer, The Book of Ur and the Black Tome in Shadowfang Keep; Baelog's Chest, the Conspicuous Urn, the Shadowforge Cache and the Tablet of Will in Uldaman; The Nameless Prophet and the five Khans (Kolk, Gelk, Magra, Maraudos and Veng) with their gems in Maraudon; Henry Stern in Razorfen Downs; Scorn in the Scarlet Monastery Graveyard; the Darkstone Tablet in Upper Blackrock Spire; the Shen'dralar Provisioner and Lord Hel'nurath in Dire Maul West; Balzaphon in Stratholme - Living. Dire Maul East has none."
		.."\n\n"
		.."|cffffd100PvP|r\n"
		.."- The Armor, Weapons and Insignia pages only list the Premier gear now. The Classic rank gear (the Sergeant Major's and First Sergeant's bracers, the Grand Marshal's and High Warlord's weapons, the Master and Senior Sergeant's Insignia, the Sergeant's capes and cloaks, the Private's and Scout's Tabards, the class Insignia and the two rank books) is no longer in the game, so it no longer shows."
		.."\n"
		.."- The Rare Class Sets page no longer lists the 11 sets that only have Classic pieces, for example Dreadgear, Guard, Pursuance, Battlearmor, Redoubt, Arcanum and Stormcaller: 5 for the Alliance and 6 for the Horde. Only the sets with Premier pieces are left."
		.."\n\n"
		.."|cffffd100Collections|r\n"
		.."- New Keys page: the keys of the game and the items that open a dungeon or a raid in one place, for example the Skeleton Key, the Shadowforge Key, the Drakefire Amulet, the Seal of Ascension and the Aqual Quintessence."
		.."\n\n"
		.."|cffffd100Upgrades|r\n"
		.."- The Upgrades tab and Upgrades for you now also list items that a profession makes, when they can be bought from the crafter: items that are not bound when picked up (bind on equip), like the armor and weapons you can buy from a crafter. The source is the profession page, for example Leatherworking - Armor - Cloak. Items that are bound when picked up are still left out, because only the crafter can wear them."
		.."\n"
		.."- Upgrades no longer offers items from raids that are not in the game yet. Items that only drop in Molten Core, Blackwing Lair, Naxxramas and other Classic raids that Forever has no page for are left out. An item that also comes from a dungeon, PvP or a profession is still offered, with that place as its source."
		.."\n\n"
		.."|cffffd100Quest Blues|r\n"
		.."- Three rewards of the Alterac Valley quests were missing from the Quest Blues page: Bloodseeker (Ranged Weapons), Ice Barbed Spear (Two-Handed Weapons) and Cold Forged Hammer (One-Handed Weapons). Wand of Biting Cold, which the same quests give, was already there. The Korrak quests and Hero of the Stormpike and Hero of the Frostwolf let you choose one of them (the hammer only from the two Hero quests).",
	sections = {},
})
