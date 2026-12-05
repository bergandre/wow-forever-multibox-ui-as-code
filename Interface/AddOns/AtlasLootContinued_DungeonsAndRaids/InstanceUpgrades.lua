-- ----------------------------------------------------------------------------
-- "Upgrades for you": the last entry of the extra list of every page that has loot (below "Trash"). Its table is not
-- written down here: it is a live table that, when the window asks for it, lists the items of the page that are better
-- than what the player wears, for the player's class and profile (spec), in the difficulty that is open. The search is
-- the one of the Upgrades module (AtlasLootContinued_Upgrades, Upgrades:NewInstanceJob), which is loaded when the entry
-- is first opened; this file only makes the entries and asks that module for the rows.
--
-- The entry is marked NoIndex: the search index of the window (GUI/NavSearch.lua) does not read it, so what it lists is
-- never taken for loot of the page.
-- ----------------------------------------------------------------------------
local addonname = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local AL = AtlasLoot.Locales

local pairs, type, tsort = pairs, type, table.sort

local UPGRADES_MODULE = "AtlasLootContinued_Upgrades"
local STATUS_ICON = "INV_Box_01"
local ITEM_TABLE_TYPE = 1 -- "Item", "Item": the first type data.lua makes, every client loads it

local data = AtlasLoot.ItemDB:Get(addonname)
if not data then return end

local Request

-- the module is there: its tables take over from here
local function Start(tab)
	local upgrades = AtlasLoot.Upgrades
	if not upgrades then return false end
	if tab.OnRequest == Request then upgrades:AddTable(tab) end -- AddTable gives the table the request of the module
	tab:OnRequest()
	return true
end

-- is the table the one the window shows (the favourites count reads every table of a page, and must not load the module)
local function IsSelected(tab)
	local gui = AtlasLoot.db and AtlasLoot.db.GUI
	local selected = gui and gui.selected
	return selected and selected[1] == tab.module and selected[2] == tab.content and selected[3] == tab.boss and selected[4] == tab.dif or false
end

-- the window asks for the table: load the Upgrades module (it loads at once; only combat or a disabled module holds it back)
Request = function(tab)
	if not IsSelected(tab) then return end
	if Start(tab) then return end
	local state = AtlasLoot.Loader:LoadModule(UPGRADES_MODULE, function() Start(tab) end)
	if AtlasLoot.Upgrades then
		Start(tab)
		return
	end
	for i = #tab, 1, -1 do tab[i] = nil end
	tab[1] = { 1, STATUS_ICON, nil, state == "InCombat" and AL["The upgrades are looked for after combat."] or AL["The Upgrades module is not available."] }
end

-- the difficulties of a page: every one that one of its entries has loot for, in the order of their ids
local function Difficulties(content, comingSoon)
	local found, list = {}, {}
	local real = false
	for b = 1, #content.items do
		local boss = content.items[b]
		if type(boss) == "table" and boss.name ~= comingSoon then
			for dif in pairs(boss) do
				if type(dif) == "number" then
					real = true
					if not found[dif] then
						found[dif] = true
						list[#list + 1] = dif
					end
				end
			end
		end
	end
	tsort(list)
	return real and list or nil
end

local comingSoon = AL["Coming Soon"]
for key, content in pairs(data) do
	if type(content) == "table" and type(content.items) == "table" then
		local difficulties = Difficulties(content, comingSoon)
		if difficulties then
			local entry = {
				name = AL["Upgrades for you"],
				ExtraList = true,
				NoIndex = true,
				UpgradesEntry = true, -- the window marks it as new on Forever (GUI.lua, Nav.lua)
				info = AL["The items of this page that are better than what you wear, for your class and profile."],
			}
			content.items[#content.items + 1] = entry
			for i = 1, #difficulties do
				entry[difficulties[i]] = {
					module = addonname, content = key, boss = #content.items, dif = difficulties[i],
					instance = true, TableType = ITEM_TABLE_TYPE, OnRequest = Request,
				}
			end
		end
	end
end
