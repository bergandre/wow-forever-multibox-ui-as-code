local ALName, ALPrivate = ...

local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local Compat = AtlasLoot.Compat
local Addons = AtlasLoot.Addons
local AL = AtlasLoot.Locales
local ALIL = AtlasLoot.IngameLocales
local Sources = Addons:RegisterNewAddon("Sources")
local Tooltip = AtlasLoot.Tooltip
local Droprate = AtlasLoot.Data.Droprate
local Profession = AtlasLoot.Data.Profession
local Recipe = AtlasLoot.Data.Recipe
local VendorPrice = AtlasLoot.Data.VendorPrice

-- lua
local type = type
local format = format
local str_split = string.split

-- WoW
local GetCurrencyInfo, GetItemIcon = C_CurrencyInfo.GetCurrencyInfo, Compat.GetItemIconByID

-- AtlasLoot
local PRICE_INFO = VendorPrice.GetPriceInfoList()
local PRICE_ICON_REPLACE = ALPrivate.PRICE_ICON_REPLACE
local DIFFICULTY = AtlasLoot.DIFFICULTY
local TOKEN_NUMBER_DUMMY = AtlasLoot.Data.Token.GetTokenDummyNumberRange()


-- locals
local TT_F = "%s |cFF00ccff%s|r"
local DUMMY_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local TEXTURE_ICON_F, TEXTURE_ICON_FN, ATLAS_ICON_F = "|T%s:0|t ", "|T%d:0|t ", "|A:%s:0:0|a "
local TT_F_PRICE_T, TT_F_PRICE_TN = "|T%s:0|t|cFFffffff%s|r", "|T%d:0|t|cFFffffff%s|r"
local RECIPE_ICON = format(TEXTURE_ICON_F, "134939")
local ICON_TEXTURE = {
	[0]  = format(TEXTURE_ICON_F, DUMMY_ICON),                    -- UNKNOWN
	[1]  = format(ATLAS_ICON_F, "ParagonReputation_Bag"),         -- Loot
	[2]  = format(ATLAS_ICON_F, "QuestNormal"),                   -- Quest
	[3]  = format(ATLAS_ICON_F, "Auctioneer"),                    -- Buy
	[4]  = format(TEXTURE_ICON_F, Compat.GetSpellTexture(3273)), -- First Aid
	[5]  = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2018)), -- Blacksmithing
	[6]  = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2108)), -- Leatherworking
	[7]  = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2259)), -- Alchemy
	[8]  = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2366)), -- Herbalism
	[9]  = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2550)), -- Cooking
	[10] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2575)), -- Mining
	[11] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(3908)), -- Tailoring
	[12] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(4036)), -- Engineering
	[13] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(7411)), -- Enchanting
	[14] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(7732)), -- Fishing
	[15] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(8618)), -- Skinning
	[16] = format(TEXTURE_ICON_F, Compat.GetSpellTexture(2842)), -- Rogue: Poisons
	[17] = format(TEXTURE_ICON_F, 134071),                        -- Jewelcrafting
	[18] = format(TEXTURE_ICON_F, 237171),                        -- Inscription
}
local SOURCE_TYPES = {
	[0]  = UNKNOWN,                              -- UNKNOWN
	[1]  = AL["Loot"],                           -- Loot
	[2]  = AL["Quest"],                          -- Quest
	[3]  = AL["Vendor"],                         -- Buy
	[4]  = ALIL["First Aid"],                    -- First Aid
	[5]  = ALIL["Blacksmithing"],                -- Blacksmithing
	[6]  = ALIL["Leatherworking"],               -- Leatherworking
	[7]  = ALIL["Alchemy"],                      -- Alchemy
	[8]  = ALIL["Herbalism"],                    -- Herbalism
	[9]  = ALIL["Cooking"],                      -- Cooking
	[10] = ALIL["Mining"],                       -- Mining
	[11] = ALIL["Tailoring"],                    -- Tailoring
	[12] = ALIL["Engineering"],                  -- Engineering
	[13] = ALIL["Enchanting"],                   -- Enchanting
	[14] = ALIL["Fishing"],                      -- Fishing
	[15] = ALIL["Skinning"],                     -- Skinning
	[16] = ALIL["ROGUE"]..": "..ALIL["Poisons"], -- Rogue: Poisons
	[17] = ALIL["Jewelcrafting"],                -- Jewelcrafting
	[18] = ALIL["Inscription"],                  -- Inscription
}
local SOURCE_DATA = {}
-- World of Warcraft: Forever: the rare NPCs that drop an item of the World Blues page, [itemID] = { { zoneID, "NPC" }, ... }
-- (Data/source-forever-world.lua, made by tools/wowhead/make_world_sources.py). The tooltip says "<zone> - <NPC>".
local WORLD_DATA = {}
local WorldLinesAdded = {} -- itemID -> true once its lines are in TooltipTextCache
-- World of Warcraft: Forever: the quests that reward an item of the Quest Blues page, [itemID] = { { questID, "quest", side }, ... }
-- (Data/source-forever-quest.lua, made by tools/wowhead/make_quest_sources.py). side: 1 Alliance, 2 Horde, 0 or nil both.
-- The tooltip says "Quest - <quest> (<status>)"; the status is asked at every tooltip, so it is not cached.
local QUEST_DATA = {}
-- World of Warcraft: Forever: what the items of the PvP vendors cost, [itemID] = { honor, copper, markItemID, markCount }
-- (Data/source-forever-pvp.lua, made by tools/wowhead/make_pvp_sources.py). The tooltip says "Vendor: <honor> & <marks>".
local PVP_DATA = {}
local QUEST_FACTION = { Alliance = 1, Horde = 2 }
local QUEST_STATUS_COLOR = { completed = "|cff40bf40", progress = "|cffffff00", available = "|cffffffff" }
-- World of Warcraft: Forever: where the recipes that no loot page lists come from (Data/source-forever-recipes.lua, made by
-- tools/wowhead/make_recipe_sources.py): [recipeItemID] = { drops = { { zoneID, "NPC" } }, zones = { zoneID },
-- vendors = { { zoneID, "NPC", side } }, quests = { { questID, "quest", side } } }. The recipe's own tooltip and the tooltip of
-- the item it crafts say it ("Recipe: <source>").
local RECIPE_DATA = {}
local MAX_VENDOR_LINES = 3
local KEY_WEAK_MT = { __mode = "k" }
local AL_MODULE = "AtlasLootContinued_DungeonsAndRaids"
local PRICE_STRING_SPLIT_OR = "-"
local PRICE_STRING_SPLIT_AND = ":"
local PRICE_DELIMITER = " |cFFffffff&|r  "
local PRICE_INFO_TT_START = format(TT_F.."  ", ICON_TEXTURE[3], AL["Vendor"]..":")
local DIFF_SPLIT_STRING = " / "

local TooltipsHooked = false
local TooltipCache = AtlasLoot.Caches:New("Sources.itemID") -- item link -> item id
local TooltipTextCache -- cache: registered as "Sources.tooltipText"

-- The lines of an item's tooltip (TooltipTextCache) and the flags that say which items already have their world lines in
-- them (WorldLinesAdded) go together: an item that is flagged but is not in the cache would never get its world lines again.
local function ResetTooltipText()
	TooltipTextCache = setmetatable({}, KEY_WEAK_MT)
	wipe(WorldLinesAdded)
end
AtlasLoot.Caches:Register("Sources.tooltipText", ResetTooltipText)

-- Addon
Sources.DbDefaults = {
	enabled = true,
	showDropRate = true,
	showProfRank = true,
	showRecipeSource = true,
	showLineBreak = true,
	showVendorPrices = true,
	["Sources"] = {
		["*"] = true,
		[16] = false,
	}
}

--Sources.GlobalDbDefaults = {}
-- Does an entry of the Forever source data (side 1 Alliance only, 2 Horde only, 0 or nil both) apply to the player?
local function SideApplies(side)
	local playerSide = QUEST_FACTION[UnitFactionGroup("player")]
	return not ((side == 1 or side == 2) and playerSide and side ~= playerSide)
end

local function ZoneName(zone)
	return zone and zone > 0 and C_Map.GetAreaInfo(zone) or nil
end

-- "Quest - <quest> (<status>)" for the quests of the player's faction that reward the item; nil when there are none.
-- completed: the player has handed it in, in progress: it is in the quest log, available: neither. Without withStatus the
-- status is left out (the text of a crafted item's tooltip is cached, the status is not).
local function GetQuestTexts(quests, withStatus)
	local texts
	for i = 1, #quests do
		local questID, name, side = quests[i][1], quests[i][2], quests[i][3]
		if SideApplies(side) then
			local text = AL["Quest"].." - "..name
			if withStatus then
				local state = "available"
				if Compat.IsQuestFlaggedCompleted(questID) then
					state = "completed"
				elseif (Compat.GetLogIndexForQuestID(questID) or 0) > 0 then
					state = "progress"
				end
				text = text.." ("..QUEST_STATUS_COLOR[state]..AL[state == "completed" and "Completed" or state == "progress" and "In progress" or "Available"].."|r)"
			end
			texts = texts or {}
			texts[#texts + 1] = text
		end
	end
	return texts
end

-- The lines of RECIPE_DATA for a recipe item: { { iconIndex, text }, ... }, nil when it has no data. The same lines go on the
-- recipe's own tooltip (with the quest status) and, after the recipe icon, on the tooltip of the item it crafts (without).
local function GetRecipeTexts(recipe, withStatus)
	local data = RECIPE_DATA[recipe]
	if not data then return nil end
	local texts = {}
	for i = 1, #(data.drops or {}) do
		local zoneName, npc = ZoneName(data.drops[i][1]), data.drops[i][2]
		texts[#texts + 1] = { 1, zoneName and (zoneName.." - "..npc) or npc }
	end
	if data.zones then
		local names = {}
		for i = 1, #data.zones do
			names[#names + 1] = ZoneName(data.zones[i])
		end
		if #names > 0 then
			texts[#texts + 1] = { 1, AL["Drops in"]..": "..table.concat(names, ", ") }
		end
	end
	local shown = 0
	for i = 1, #(data.vendors or {}) do
		local zone, npc, side = data.vendors[i][1], data.vendors[i][2], data.vendors[i][3]
		if shown < MAX_VENDOR_LINES and SideApplies(side) then
			shown = shown + 1
			local zoneName = ZoneName(zone)
			texts[#texts + 1] = { 3, AL["Vendor"].." - "..(zoneName and (zoneName.." - "..npc) or npc) }
		end
	end
	local quests = data.quests and GetQuestTexts(data.quests, withStatus)
	for i = 1, #(quests or {}) do
		texts[#texts + 1] = { 2, quests[i] }
	end
	return #texts > 0 and texts or nil
end

local function BuildSource(ini, boss, typ, item, diffID)
	if typ and typ > 3 then
		-- Profession
		local src = ""
		--RECIPE_ICON
		if Sources.db.showRecipeSource then
			local recipe = Recipe.GetRecipeForSpell(item)
			local sourceData
			for i = #SOURCE_DATA, 1, -1 do
				if recipe and SOURCE_DATA[i].ItemData[recipe] then
					sourceData = SOURCE_DATA[i]
				end
			end
			if recipe and sourceData then
				if type(sourceData.ItemData[item]) == "number" then
					sourceData.ItemData[item] = sourceData.ItemData[sourceData.ItemData[item]]
				end

				local data = sourceData.ItemData[recipe]
				if type(data[1]) == "table" then
					for i = 1, #data do
						src = src..format(TT_F, RECIPE_ICON, BuildSource(sourceData.AtlasLootIDs[data[i][1]], data[i][2], data[i][3], data[i][4] or item))..(i == #data and "" or "\n")
					end
				else
					src = src..format(TT_F, RECIPE_ICON, BuildSource(sourceData.AtlasLootIDs[data[1]], data[2], data[3], data[4] or item))
				end
			end
		end
		if Sources.db.showProfRank then
			local prof = Profession.GetProfessionData(item)
			if prof and prof[3] > 1 then
				return SOURCE_TYPES[typ].." ("..prof[3]..")"..(src ~= "" and "\n"..src or src)
			else
				return SOURCE_TYPES[typ]..(src ~= "" and "\n"..src or src)
			end
		else
			return SOURCE_TYPES[typ]..src
		end
	end
	if ini then
		local iniName, bossName = AtlasLoot.ItemDB:GetNameData_UNSAFE(AL_MODULE, ini, boss)
		local dropRate
		if Sources.db.showDropRate then
			local npcID = AtlasLoot.ItemDB:GetNpcID_UNSAFE(AL_MODULE, ini, boss)
			if type(npcID) == "table" then npcID = npcID[1] end
			dropRate = Droprate:GetData(npcID, item)
		end
		if bossName and diffID then
			-- diff 0 means just heroic
			if diffID == 0 then
				bossName = bossName.." <"..DIFFICULTY.HEROIC.sourceLoc..">"
			elseif type(diffID) == "table" then
				local diffString
				for i = 1, #diffID do
					diffString = i > 1 and (diffString..DIFF_SPLIT_STRING..DIFFICULTY[diffID[i]].sourceLoc) or (DIFFICULTY[diffID[i]].sourceLoc)
				end
				if diffString then
					bossName = bossName.." <"..diffString..">"
				end
			else
				bossName = bossName.." <"..DIFFICULTY[diffID].sourceLoc..">"
			end
		end
		if iniName and bossName then
			if dropRate then
				return iniName.." - "..bossName.." ("..dropRate.."%)"
			else
				return iniName.." - "..bossName
			end
		elseif iniName then
			if dropRate then
				return iniName.." ("..dropRate.."%)"
			else
				return iniName
			end
		end
	end
	return ""
end

local function GetPriceToolTipString(icon, value)
	if type(icon) == "number" then
		return format(TT_F_PRICE_TN, icon, value)
	else
		return format(TT_F_PRICE_T, icon, value)
	end
end

-- "Vendor: <gold> & <honor> & <marks>" for an item of PVP_DATA; the parts that the item does not cost are left out.
local function GetPvPCostText(cost)
	local text = PRICE_INFO_TT_START
	local parts = 0
	local function add(piece)
		text = text..(parts > 0 and PRICE_DELIMITER or "")..piece
		parts = parts + 1
	end
	local honor, copper, mark, markCount = cost[1] or 0, cost[2] or 0, cost[3] or 0, cost[4] or 0
	if copper > 0 and PRICE_INFO.money and PRICE_INFO.money.func then add(PRICE_INFO.money.func(copper)) end
	if honor > 0 then add(GetPriceToolTipString(PRICE_ICON_REPLACE.honor or DUMMY_ICON, honor)) end
	if mark > 0 then add(GetPriceToolTipString(GetItemIcon(mark) or DUMMY_ICON, markCount)) end
	return parts > 0 and text or nil
end

local function GetPriceFormatString(priceList)
	local fullString = PRICE_INFO_TT_START
	for i = 1, #priceList, 2 do
		local priceType, priceValue = priceList[i], priceList[i + 1]
		if i > 1 then fullString = fullString..PRICE_DELIMITER end

		if PRICE_INFO[priceType] then
			if PRICE_INFO[priceType].func then
				fullString = fullString..PRICE_INFO[priceType].func(priceValue)
			elseif PRICE_INFO[priceType].icon then
				fullString = fullString..GetPriceToolTipString(PRICE_INFO[priceType].icon, priceValue)
			elseif PRICE_INFO[priceType].currencyID then
				local info = GetCurrencyInfo(PRICE_INFO[priceType].currencyID)
				if info then
					fullString = fullString..GetPriceToolTipString(PRICE_ICON_REPLACE[priceType] or info.iconFileID, priceValue)
				end
			elseif PRICE_INFO[priceType].itemID then
				PRICE_INFO[priceType].icon = GetItemIcon(PRICE_INFO[priceType].itemID)
				fullString = fullString..GetPriceToolTipString(PRICE_INFO[priceType].icon, priceValue)
			end
		elseif tonumber(priceType) then
			fullString = fullString..GetPriceToolTipString(GetItemIcon(priceType), priceValue)
		end
	end

	return fullString ~= PRICE_INFO_TT_START and fullString or nil
end

local function GetTokenIcon(token)
	if token >= TOKEN_NUMBER_DUMMY then
		return ICON_TEXTURE[1]
	else
		return format(TEXTURE_ICON_FN, GetItemIcon(token))
	end
end

local function BuildSourceFromItemData(item, destTable, itemData, sourceData, iconTexture)
	if not item or not itemData[item] then return end
	if type(itemData[item][1]) == "table" then
		for i, data in ipairs(itemData[item]) do
			if data[3] and Sources.db.Sources[data[3]] then
				destTable[#destTable + 1] = format(TT_F, iconTexture or ICON_TEXTURE[data[3] or 0], BuildSource(sourceData.AtlasLootIDs[data[1]], data[2], data[3], data[4] or item, data[5]))
			end
		end
	else
		local data = itemData[item]
		if data[3] and Sources.db.Sources[data[3]] then
			destTable[#destTable + 1] = format(TT_F, iconTexture or ICON_TEXTURE[data[3] or 0], BuildSource(sourceData.AtlasLootIDs[data[1]], data[2], data[3], data[4] or item, data[5]))
		end
	end
end

-- World of Warcraft: Forever. The static source data (Data/source*.lua) was made
-- for the Classic pages and is not extended with every new Forever page, so the
-- items of Krol'dok Stronghold, the new items of the old dungeons, ... have no
-- entry in it. For those the pages of the Forever loot tables are read once, at
-- the first item tooltip, into one more source data table of the same shape
-- ("AtlasLootIDs" and "ItemData"). It is added after the static ones. For an item
-- that is in both, the Forever page wins when the static entry is plain loot (the
-- Classic pages order and split some bosses differently, e.g. Blackrock Depths);
-- token, quest and profession entries of the static data are kept. The crafted
-- items are read from the profession spells of the client: an item that a spell
-- makes and that the static data does not know (the new Forever recipes, e.g. the
-- Black Dragonscale Helm) gets the profession entry, {[3] = type, [4] = spell}, like
-- the static ones, so its tooltip says it can be crafted and where the recipe drops.
-- Other clients never build it.
local ForeverSourceBuilt = false
local ForeverSource = nil

local function IsPlainLoot(data)
	if type(data) ~= "table" or data[6] then return false end
	if type(data[1]) == "table" then
		for i = 1, #data do
			if data[i][3] ~= 1 then return false end
		end
		return true
	end
	return data[3] == 1
end

local function BuildForeverSource()
	if ForeverSourceBuilt or not ALPrivate.IS_FOREVER then return end
	local itemDB = AtlasLoot.ItemDB
	local data = itemDB and itemDB.Storage and itemDB.Storage[AL_MODULE]
	if not data or not AtlasLoot.Loader:IsModuleLoaded(AL_MODULE) then return end -- tried again with the next tooltip
	local ok, list = pcall(itemDB.GetModuleList, itemDB, AL_MODULE)
	if not ok or type(list) ~= "table" then return end
	ForeverSourceBuilt = true

	local comingSoon = AL["Coming Soon"]
	local dummy = TOKEN_NUMBER_DUMMY
	local ids, itemData = {}, {}
	-- IgnoreAsSource marks lists that are no drop (Keys, Books, Plans) or doubles of
	-- another page: they are read in a second round and only for an item that no
	-- other page gave a source
	for round = 1, 2 do
	for n = 1, #list do
		local key = list[n]
		local content = data[key]
		if type(content) == "table" and type(content.items) == "table" and content.gameVersion == AtlasLoot.FOREVER_VERSION_NUM then
			local iniIndex
			for b = 1, #content.items do
				local boss = content.items[b]
				-- NoIndex: the live "Upgrades for you" entry, it has no loot of its own
				if type(boss) == "table" and not boss.NoIndex and boss.name ~= comingSoon and (boss.IgnoreAsSource and true or false) == (round == 2) then
					for dif, diffTable in pairs(boss) do
						if type(dif) == "number" and type(diffTable) == "table" and not diffTable.OnRequest and not diffTable.__linkedInfo then
							local typeIndex = diffTable.TableType or boss.TableType or content.items.TableType or content.TableType or 1
							local fok, format = pcall(data.GetItemTableType, data, typeIndex)
							for i = 1, #diffTable do
								local entry = diffTable[i]
								if type(entry) == "table" then
									for column = 1, (fok and type(format) == "table") and #format or 1 do
										local id = entry[column + 1]
										if type(id) == "number" and id < dummy and (not fok or type(format) ~= "table" or format[column] == "Item") then
											if not iniIndex then
												ids[#ids + 1] = key
												iniIndex = #ids
											end
											local found = itemData[id]
											if not found then
												itemData[id] = { iniIndex, b, 1 }
											elseif round == 1 and (found[1] ~= iniIndex or found[2] ~= b) then
												if type(found[1]) ~= "table" then
													found = { found }
													itemData[id] = found
												end
												local known
												for k = 1, #found do
													if found[k][1] == iniIndex and found[k][2] == b then known = true end
												end
												if not known then
													found[#found + 1] = { iniIndex, b, 1 }
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	end -- rounds

	-- crafted items: Profession ids 1 to 15 are the source types 4 to 18 (First Aid .. Inscription)
	local static = {}
	for i = 1, #SOURCE_DATA do static[#static + 1] = SOURCE_DATA[i].ItemData end
	for spell, spellData in Profession.IterateSpells() do
		local crafted, prof = spellData[1], spellData[2]
		if type(crafted) == "number" and crafted > 0 and type(prof) == "number" and prof >= 1 and prof <= 15 and not itemData[crafted] then
			local known
			for i = 1, #static do
				if static[i][crafted] then known = true break end
			end
			if not known then
				itemData[crafted] = { [3] = prof + 3, [4] = spell }
			end
		end
	end
	if next(itemData) then
		ForeverSource = { AtlasLootIDs = ids, ItemData = itemData }
		SOURCE_DATA[#SOURCE_DATA + 1] = ForeverSource
	end
end

local function OnTooltipSetItem_Hook(self)
	if self:IsForbidden() or not SOURCE_DATA or not Sources.db.enabled then return end
	local _, item = Tooltip.GetItem(self)
	if Tooltip.trace then AtlasLoot:Print("trace: Sources hook, item read "..tostring(item).." ("..Tooltip.Describe(self)..")") end
	if not item then return end
	if not TooltipCache[item] then
		TooltipCache[item] = tonumber(strmatch(item, "item:(%d+)"))
	end

	item = TooltipCache[item]

	BuildForeverSource()

	local sourceData
	for i = #SOURCE_DATA, 1, -1 do
		if item and SOURCE_DATA[i].ItemData[item] then
			sourceData = SOURCE_DATA[i]
		end
	end
	if item and ForeverSource and sourceData ~= ForeverSource and ForeverSource.ItemData[item]
		and (not sourceData or IsPlainLoot(sourceData.ItemData[item])) then
		sourceData = ForeverSource
	end

	if item then
		local newAdded
		-- sources from loot tables
		if sourceData and TooltipTextCache[item] ~= false and not TooltipTextCache[item] then
			TooltipTextCache[item] = {}

			-- token data
			if type(sourceData.ItemData[item]) == "number" then
				BuildSourceFromItemData(sourceData.ItemData[item], TooltipTextCache[item], sourceData.ItemData, sourceData, GetTokenIcon(sourceData.ItemData[item]))
			else
				if sourceData.ItemData[item][6] then
					for i, v in ipairs(sourceData.ItemData[item][6]) do
						BuildSourceFromItemData(v, TooltipTextCache[item], sourceData.ItemData, sourceData, GetTokenIcon(v))
					end
				end
				BuildSourceFromItemData(item, TooltipTextCache[item], sourceData.ItemData, sourceData)
			end


			if #TooltipTextCache[item] < 1 then
				TooltipTextCache[item] = false
			end
			newAdded = true
		end

		-- rare NPCs of a world drop (World of Warcraft: Forever)
		local worldNpcs = WORLD_DATA[item]
		if worldNpcs and not WorldLinesAdded[item] then
			WorldLinesAdded[item] = true
			if not TooltipTextCache[item] then
				TooltipTextCache[item] = {}
			end
			for i = 1, #worldNpcs do
				local zone, npc = worldNpcs[i][1], worldNpcs[i][2]
				local zoneName = zone and zone > 0 and C_Map.GetAreaInfo(zone)
				TooltipTextCache[item][#TooltipTextCache[item] + 1] = format(TT_F, ICON_TEXTURE[1], zoneName and (zoneName.." - "..npc) or npc)
			end
			newAdded = true
		end

		-- price sources
		if Sources.db.showVendorPrices and (newAdded or not TooltipTextCache[item]) and VendorPrice.ItemHasVendorPrice(item) then
			if not TooltipTextCache[item] then
				TooltipTextCache[item] = {}
			end
			local priceString = VendorPrice.GetVendorPriceForItem(item)
			-- split the price string into parts
			local priceInfo = { str_split(PRICE_STRING_SPLIT_OR, priceString) }
			if priceInfo[2] then
				for i = 1, #priceInfo do
					priceInfo[i] = { str_split(PRICE_STRING_SPLIT_AND, priceInfo[i]) }
				end
			else
				priceInfo = { { str_split(PRICE_STRING_SPLIT_AND, priceInfo[1]) } }
			end

			for priceSumCount = 1, #priceInfo do
				TooltipTextCache[item][#TooltipTextCache[item] + 1] = GetPriceFormatString(priceInfo[priceSumCount])
			end
		end
		if Tooltip.trace then
			AtlasLoot:Print("trace: Sources item "..tostring(item)..", table "..tostring(sourceData and "found" or "none")
				..", lines "..tostring(TooltipTextCache[item] and #TooltipTextCache[item] or TooltipTextCache[item]))
		end
		local questTexts = QUEST_DATA[item] and GetQuestTexts(QUEST_DATA[item], true)
		local recipeTexts = GetRecipeTexts(item, true)
		local pvpText = Sources.db.showVendorPrices and PVP_DATA[item] and GetPvPCostText(PVP_DATA[item])
		if TooltipTextCache[item] or questTexts or recipeTexts or pvpText then
			if Sources.db.showLineBreak then
				self:AddLine(" ")
			end
			if TooltipTextCache[item] then
				for i = 1, #TooltipTextCache[item] do
					self:AddLine(TooltipTextCache[item][i])
				end
			end
			for i = 1, #(questTexts or {}) do
				self:AddLine(format(TT_F, ICON_TEXTURE[2], questTexts[i]))
			end
			for i = 1, #(recipeTexts or {}) do
				self:AddLine(format(TT_F, ICON_TEXTURE[recipeTexts[i][1]], recipeTexts[i][2]))
			end
			if pvpText then
				self:AddLine(pvpText)
			end
		end
	end
end

local function InitTooltips()
	if TooltipsHooked then return end
	Tooltip:AddHookFunction("OnTooltipSetItem", OnTooltipSetItem_Hook)
	TooltipsHooked = true
end

function Sources:UpdateDb()
	self.db = self:GetDb()

	ResetTooltipText()

	if self.db.enabled then
		AtlasLoot.Loader:LoadModule("AtlasLootContinued_Data", InitTooltips)
		if self.db.showDropRate then
			AtlasLoot.Loader:LoadModule("AtlasLootContinued_DungeonsAndRaids")
		end
	end
end

function Sources.OnInitialize()
	Sources:UpdateDb()
end

function Sources:OnProfileChanged()
	Sources:UpdateDb()
end

function Sources:OnStatusChanged()
	Sources:UpdateDb()
end

function Sources:SetQuestData(dataTable)
	QUEST_DATA = dataTable or {}
end

-- World of Warcraft: Forever: what an item of the World Blues or Quest Blues page is better named by than its group, for the
-- source line of the Upgrades finder: the rare NPC that drops it most often, or else the first quest of the player's faction
-- that rewards it (the quest's name). nil for any other item.
function Sources:GetSourceDetail(item)
	local npcs = WORLD_DATA[item]
	if npcs and npcs[1] and npcs[1][2] then return npcs[1][2] end
	local quests = QUEST_DATA[item]
	for i = 1, quests and #quests or 0 do
		if SideApplies(quests[i][3]) then return quests[i][2] end
	end
	return nil
end

-- World of Warcraft: Forever: how many levels below the level of a quest the player must be at least to take it, for a
-- quest whose required level the data does not give (an estimate: most quests ask for 4 to 9 levels below their own).
local QUEST_LEVEL_SLACK = 8

-- The level a player needs to get the item from a quest: that of the easiest quest of the player's faction that rewards it
-- (its required level, or its level less QUEST_LEVEL_SLACK when only that is known). nil when the item has no quest, or is
-- also dropped by a rare NPC of the World Blues page (that one has no level to ask). The second value is true when the item
-- has quests but none of them is for the player's faction (a Horde quest reward, for an Alliance player).
function Sources:GetQuestMinLevel(item)
	local quests = QUEST_DATA[item]
	if not quests or #quests == 0 or (WORLD_DATA[item] and WORLD_DATA[item][1]) then return nil end
	local lowest
	for i = 1, #quests do
		local quest = quests[i]
		if SideApplies(quest[3]) then
			local needed = quest[5] or (quest[4] and math.max(1, quest[4] - QUEST_LEVEL_SLACK)) or 1
			if not lowest or needed < lowest then lowest = needed end
		end
	end
	return lowest, lowest == nil
end

function Sources:SetPvPData(dataTable)
	PVP_DATA = dataTable or {}
end

function Sources:SetRecipeData(dataTable)
	RECIPE_DATA = dataTable or {}
end

function Sources:SetWorldData(dataTable)
	WORLD_DATA = dataTable or {}
end

function Sources:SetData(dataTable)
	SOURCE_DATA[#SOURCE_DATA + 1] = dataTable
end

function Sources:GetSourceTypes()
	return SOURCE_TYPES
end

function Sources:ItemSourcesUpdated(itemID)
	-- The cache is created in UpdateDb; vendor scans can fire before the addon is initialized
	if not itemID or not TooltipTextCache then return end
	TooltipTextCache[itemID] = nil
	WorldLinesAdded[itemID] = nil -- its lines are made again, the world lines too
end

-- /al sources [itemID]: says why an item tooltip has or has no source line
if AtlasLoot.SlashCommands then AtlasLoot.SlashCommands:Add("sources", function(arg)
	local function say(text) AtlasLoot:Print("Sources: "..text) end
	if arg == "trace" then
		Tooltip.trace = not Tooltip.trace
		say("trace "..(Tooltip.trace and "on: hover an item, then /al sources trace to turn it off" or "off"))
		return
	end
	say("enabled "..tostring(Sources.db and Sources.db.enabled)..", hook added "..tostring(TooltipsHooked)
		..", source tables "..#SOURCE_DATA..", Forever table built "..tostring(ForeverSourceBuilt))
	local used = Tooltip.GetTooltip()
	for _, tt in ipairs({ used, _G.GameTooltip, _G.ItemRefTooltip }) do
		local state, registered = Tooltip:GetItemHookState(tt)
		say((tt.GetName and tt:GetName() or "?")..(tt == used and " (loot window)" or "")..": hooks through "..tostring(state)
			..(state ~= "script" and (", post call registered "..tostring(registered)) or ""))
	end
	BuildForeverSource()
	local item = tonumber(arg)
	if not item then
		say("give an item id: /al sources 251362")
		return
	end
	local found = 0
	for i = 1, #SOURCE_DATA do
		local data = SOURCE_DATA[i].ItemData[item]
		if data then
			found = found + 1
			local list = {}
			BuildSourceFromItemData(item, list, SOURCE_DATA[i].ItemData, SOURCE_DATA[i])
			say("table "..i..": "..(#list > 0 and table.concat(list, " | ") or "an entry that gives no line"))
		end
	end
	if found == 0 then say("item "..item.." is in no source table") end
	-- what the game tooltip gets when the loot window shows the item
	local tt = _G.GameTooltip
	local ok, err = pcall(function()
		tt:SetOwner(_G.UIParent, "ANCHOR_CURSOR")
		tt:SetItemByID(item)
		local _, link = Tooltip.GetItem(tt)
		say("GameTooltip:SetItemByID: item read "..tostring(link)..", lines "..tostring(tt:NumLines()))
		for i = math.max(1, tt:NumLines() - 3), tt:NumLines() do
			local fs = _G["GameTooltipTextLeft"..i]
			say("  line "..i..": "..tostring(fs and fs:GetText()))
		end
		tt:Hide()
	end)
	if not ok then say("GameTooltip test failed: "..tostring(err)) end
end, "/al sources <itemID> - Show why an item tooltip has or has no source line.") end

Sources:Finalize()
