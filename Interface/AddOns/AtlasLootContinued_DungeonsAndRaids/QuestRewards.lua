-- ----------------------------------------------------------------------------
-- World of Warcraft: Forever: the quest rewards of a dungeon. Below "Trash" a page gets the entry "Quest Rewards": for every
-- quest of the dungeon that the player can take (their side) a text row with the quest and then what it rewards. The data is
-- private.DUNGEON_QUESTS (data-forever-quests.lua, made by tools/wowhead/make_dungeon_quests.py); a dungeon that is not in it
-- gets no entry.
--
-- The entry is made once, when the module loads, for the faction of the player (it never changes in a session), and is an
-- entry like any other: its items are in the search index of the window and are judged by "Upgrades for you" (the entry of
-- InstanceUpgrades.lua, which loads after this file and is the last one). A quest whose side is the other one is not in it.
-- ----------------------------------------------------------------------------
local addonname, private = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
if AtlasLoot:GameVersion_LT(AtlasLoot.FOREVER_VERSION_NUM) then return end
local AL = AtlasLoot.Locales

local pairs, ipairs, type, string = pairs, ipairs, type, string

local QUESTS = private and private.DUNGEON_QUESTS
local data = AtlasLoot.ItemDB:Get(addonname)
if type(QUESTS) ~= "table" or not data then return end

local QUEST_ICON = "INV_Misc_Note_01"
local PAGE_SIZE = 30 -- the positions of a loot page: 1-30, the next page starts at 101
local PAGE_STEP = 100
local SIDE = { Alliance = 1, Horde = 2 }

local playerSide = SIDE[_G.UnitFactionGroup and _G.UnitFactionGroup("player") or ""]

-- the next free position at or after `pos` that is on a page (the loot page has 30 places, the rest of the number is skipped)
local function OnPage(pos)
	local inPage = (pos - 1) % PAGE_STEP + 1
	if inPage > PAGE_SIZE then
		return (pos - 1) - (pos - 1) % PAGE_STEP + PAGE_STEP + 1
	end
	return pos
end

-- the rows of the entry for the quests of the player's side: a text row, then the items, a gap between two quests
local function Rows(quests)
	local rows, pos = {}, 1
	for _, quest in ipairs(quests) do
		local side, required, items = quest[3], quest[4], quest[5]
		if (side ~= 1 and side ~= 2 or not playerSide or side == playerSide) and type(items) == "table" and #items > 0 then
			if #rows > 0 then pos = pos + 1 end -- a gap before the next quest
			pos = OnPage(pos)
			if OnPage(pos + 1) ~= pos + 1 then pos = OnPage(pos + 1) end -- the text row is not left alone at the end of a page
			rows[#rows + 1] = { pos, QUEST_ICON, nil, quest[2], required and required > 0 and string.format(AL["Level %d"], required) or nil }
			pos = pos + 1
			for _, item in ipairs(items) do
				pos = OnPage(pos)
				rows[#rows + 1] = { pos, item }
				pos = pos + 1
			end
		end
	end
	return rows
end

-- every difficulty one of the entries of the page has loot for
local function Difficulties(content)
	local found, list = {}, {}
	for _, boss in ipairs(content.items) do
		if type(boss) == "table" then
			for dif in pairs(boss) do
				if type(dif) == "number" and not found[dif] then
					found[dif] = true
					list[#list + 1] = dif
				end
			end
		end
	end
	return list
end

for key, quests in pairs(QUESTS) do
	local content = data[key]
	if type(content) == "table" and type(content.items) == "table" then
		local difficulties = Difficulties(content)
		local rows = Rows(quests)
		if #difficulties > 0 and #rows > 0 then
			local entry = { name = AL["Quest Rewards"], ExtraList = true }
			for _, dif in ipairs(difficulties) do
				local copy = {}
				for i, row in ipairs(rows) do copy[i] = row end
				entry[dif] = copy
			end
			content.items[#content.items + 1] = entry
		end
	end
end
