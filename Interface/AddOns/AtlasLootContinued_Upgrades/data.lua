-- ----------------------------------------------------------------------------
-- The Upgrades tab: one page, "Find upgrades", with a boss entry for every equipment slot and a difficulty for every
-- profile of the player's class (a profile says what the stats are worth, see Upgrades.lua). The table of a slot and a
-- profile is not written down here: it is a live table that fills itself with the items that beat what the player wears
-- when the loot page asks for it (Upgrades:AddTable, and ItemDB:GetItemTable calling OnRequest).
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local addonname = ...
local AtlasLoot = _G.AtlasLoot
local AL = AtlasLoot.Locales
local Upgrades = AtlasLoot.Upgrades

local data = AtlasLoot.ItemDB:Add(addonname, 1, 0)

local NORMAL_ITTYPE = data:AddItemTableType("Item", "Item")
local UPGRADES_CONTENT = data:AddContentType(AL["Upgrades"], _G.ATLASLOOT_COLLECTIONS_COLOR)

local CONTENT_KEY = "Upgrades"

-- one difficulty per profile of the class
local profiles = Upgrades:GetProfiles()
local diffs = {}
for i = 1, #profiles do
	diffs[i] = data:AddDifficulty(profiles[i].name, "upgrades_"..profiles[i].key, 0)
end
local chosen = Upgrades:GetProfile()
local loadDifficulty = diffs[1]
for i = 1, #profiles do
	if profiles[i].key == chosen.key then loadDifficulty = diffs[i] end
end

local items = {}
local slots = Upgrades:GetSlots()
for s = 1, #slots do
	local entry = { name = slots[s].name }
	for i = 1, #profiles do
		local tab = {
			module = addonname, content = CONTENT_KEY, boss = s, dif = diffs[i],
			slotKey = slots[s].key, profileKey = profiles[i].key,
		}
		Upgrades:AddTable(tab)
		entry[diffs[i]] = tab
	end
	items[s] = entry
end

data[CONTENT_KEY] = {
	name = AL["Find upgrades"],
	ContentType = UPGRADES_CONTENT,
	LoadDifficulty = loadDifficulty,
	TableType = NORMAL_ITTYPE,
	items = items,
}

-- the tables ask the page they are on for the profile that opens next time
local content = data[CONTENT_KEY]
for s = 1, #content.items do
	for i = 1, #profiles do
		content.items[s][diffs[i]].contentTable = content
	end
end
