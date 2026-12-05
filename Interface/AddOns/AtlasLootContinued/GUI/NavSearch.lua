-- ----------------------------------------------------------------------------
-- The search of the "Atlas Nav" window: finds the pages, entries and items of the module that is open (for Dungeons
-- and Raids: instances, bosses and items) and says where each one is.
--
-- This file knows nothing about frames. Nav.lua owns the search box and the result rows, and asks this for the data:
--
--   Search:Start(module)    the module that is open (the one Pump works on); loads it when it is not loaded yet
--   Search:Activate(module) the search box is in use: Start, and from now on Pump indexes the module and names its items
--   Search:Query(text, module)   what matches the text, see below
--   Search:Pump()           one step of indexing the module, then of naming its items; called often while Search:IsBusy()
--   Search:OnItemInfo(id, success)   the game answered a name request (GET_ITEM_INFO_RECEIVED)
--
-- In the Crafting module the tables hold recipe spells: the item a spell makes is found by the name of the item, and a
-- spell that makes no item (an enchant) by the name of the spell, which the game gives (Search:ResolveSpell). Both are
-- listed with the items in the results, but are kept out of index.ids/sources, which other modules read as loot.
--
-- The loot tables of the module say which item is on which page and entry. They do not say what the items are called:
-- that is asked from the game, a batch every step, from the moment the search box is first used (focused or typed in)
-- and for the modules opened after that. Opening a module costs nothing until then: indexing and asking for ten
-- thousand items is a stall the player would feel on the first open of every module after a reload. The index is made
-- a few milliseconds per step, so the window stays responsive; a query made before it is finished finishes it at once.
-- The client keeps what it learned, so after the first time the names are there at once. A search by item id does not
-- wait for names, the id is looked up directly.
--
-- Search:Query returns nil for an empty text, and otherwise
--   {
--     module,
--     instances = { { content, name } },
--     bosses    = { { content, boss, extra, name, instance } },
--     items     = { { id, content, boss, diffs, diffLabel, extra, name, color, icon, bossName, instance, exact } },
--     moreBosses, moreItems   how many matches did not fit in the lists above
--     byId      true when the text is an item id (or an item link) that is looked up directly
--     loading   the module is not loaded yet
--     progress  nil, or how much of the item naming is done (0 to 1)
--   }
-- content and boss are what the legacy instance and boss widgets select; extra is true for an entry of the extra
-- list of a page (trash, tokens, ...) which is selected in the extra widget instead of the boss widget. diffs are the
-- difficulties the item is in (what the difficulty widget selects), diffLabel their names when the item is not in all.
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local GUI = AtlasLoot.GUI
local AL = AtlasLoot.Locales

-- lua
local type, pairs, ipairs, pcall, tonumber = type, pairs, ipairs, pcall, tonumber
local slower, sfind, sgsub, smatch, sgmatch = string.lower, string.find, string.gsub, string.match, string.gmatch
local tsort = table.sort

local Search = { started = false, wanted = false, mods = {}, building = {}, names = {}, requestedAt = {}, failed = {}, outstanding = 0, spellNames = {}, spellFailed = {} }
GUI.NavSearch = Search

local BATCH = 100 -- items looked at per step
local INDEX_MS = 4 -- milliseconds per step spent on indexing a module
local MAX_OUTSTANDING = 600 -- names asked from the game and not answered yet
local TIMEOUT = 4 -- seconds until an item that the game does not answer is given up
local SPELL_PASSES, SPELL_PAUSE = 3, 1 -- a spell the game has no name for yet is tried again this many times, this many seconds apart
local MIN_ITEM_TEXT = 2 -- letters needed before a text is looked up in the item names
local LIMIT_INSTANCES, LIMIT_BOSSES, LIMIT_ITEMS = 12, 25, 40

-- text as the search compares it: no colour codes or inline icons, no spaces at either end
local function Strip(text)
	if type(text) ~= "string" then return "" end
	text = sgsub(text, "|T.-|t", "")
	text = sgsub(text, "|A.-|a", "")
	text = sgsub(text, "|c%x%x%x%x%x%x%x%x", "")
	text = sgsub(text, "|r", "")
	text = sgsub(text, "^%s+", "")
	return (sgsub(text, "%s+$", ""))
end
Search.Strip = Strip

local function ModuleData(module)
	local itemDB = AtlasLoot.ItemDB
	return itemDB and module and itemDB.Storage and itemDB.Storage[module], itemDB
end

local function LoadedModule(name)
	local loader = AtlasLoot.Loader
	return loader and loader:IsModuleLoaded(name) and true or false
end

-- ----------------------------------------------------------------------------
-- Loading
-- ----------------------------------------------------------------------------
-- called by Nav.lua when something the search shows changed (a module arrived, names came in)
Search.onChange = nil

local function Changed()
	if Search.onChange then Search.onChange() end
end

function Search:Invalidate()
	self.mods = {}
	self.building = {}
end

-- the index of the modules is made again the next time a module is searched; the item names are the game's own and stay
AtlasLoot.Caches:Register("NavSearch.index", function() Search:Invalidate() end)

-- The search box is in use: the open module is indexed and its items are named from now on.
function Search:Activate(module)
	self.wanted = true
	self:Start(module or self.module)
end

-- the module that is open: the one to index and name items of
function Search:Start(module)
	self.started = true
	if not module then return end
	self.module = module
	local loader = AtlasLoot.Loader
	if loader and not LoadedModule(module) then
		self.asked = self.asked or {}
		if not self.asked[module] then
			self.asked[module] = true
			loader:LoadModule(module, function()
				Search.mods[module] = nil
				Changed()
			end)
		end
	end
end

-- ----------------------------------------------------------------------------
-- The index of a module: its pages and entries, and the items on them
-- ----------------------------------------------------------------------------
-- the item ids of a loot table: the columns of the table that hold an item (the others hold spells, sets, icons ...)
-- addCrafted is called for the item that a Profession column makes (the column holds the spell): the search finds crafted
-- items by name, but they are not loot, so the Favourites catalog (which reads ids/sources) never sees them. Upgrades reads sids/ssources, which
-- have them, and offers a crafted item that is not bound when picked up (it can be bought from the crafter).
-- addSpell is called for a Profession spell that makes no item (an enchant): it is found by the name of the spell.
local function CollectItems(data, content, boss, diffTable, add, addCrafted, addSpell)
	local typeIndex = diffTable.TableType or boss.TableType or content.items.TableType or content.TableType or 1
	local format = data.GetItemTableType and data:GetItemTableType(typeIndex)
	for i = 1, #diffTable do
		local entry = diffTable[i]
		if type(entry) == "table" then
			if format then
				for column = 1, #format do
					local value = entry[column + 1]
					if type(value) == "number" then
						if format[column] == "Item" then
							add(value)
						elseif format[column] == "Profession" and addCrafted then
							local profession = AtlasLoot.Data and AtlasLoot.Data.Profession
							local created = profession and profession.GetCreatedItemID(value)
							if created then
								addCrafted(created)
							elseif profession and addSpell and profession.IsProfessionSpell(value) then
								addSpell(value)
							end
						end
					end
				end
			elseif type(entry[2]) == "number" then
				add(entry[2])
			end
		end
	end
end

-- The state of an index that is being made. Returns nil when the module cannot be indexed (not loaded).
local function BeginIndex(module)
	local data, itemDB = ModuleData(module)
	if not data or not itemDB or not itemDB.GetModuleList then return nil end
	local ok, list = pcall(itemDB.GetModuleList, itemDB, module)
	if not ok or type(list) ~= "table" then return nil end
	local token = AtlasLoot.Data and AtlasLoot.Data.Token
	return {
		module = module, data = data, list = list, pos = 1,
		comingSoon = AL["Coming Soon"],
		dummy = token and token.GetTokenDummyNumberRange and token.GetTokenDummyNumberRange() or math.huge,
		contents = {}, bossInfo = {}, ids = {}, sources = {},
		sids = {}, ssources = {}, -- what the search itself looks in: ids/sources plus the items that are crafted
		spells = {}, spsources = {}, -- the spells (enchants) that make no item: they are found by their own name
	}
end

-- the page `key` of the module: its entry, and the items on each of its bosses
local function IndexPage(state, key)
	local data, comingSoon, dummy = state.data, state.comingSoon, state.dummy
	local contents, bossInfo, ids, sources = state.contents, state.bossInfo, state.ids, state.sources
	local sids, ssources = state.sids, state.ssources
	local spells, spsources = state.spells, state.spsources
	local content = data[key]
	if type(content) == "table" and type(content.items) == "table" then
		local nameOk, name = pcall(content.GetName, content, true)
		name = nameOk and Strip(name) or ""
		if name ~= "" then
			local entry = { content = key, name = name, lower = slower(name), bosses = {}, items = {}, levelRange = content.LevelRange } -- levelRange: { level to enter, lowest, highest } of an instance; items = { { id, boss, diffs } }: what is on the page, entry by entry
			local bosses = {}
			for b = 1, #content.items do
				local boss = content.items[b]
				if type(boss) == "table" and not boss.NoIndex then -- NoIndex: an entry with no loot of its own (the live "Upgrades for you" entry of a page)
					local bossOk, bossName = pcall(content.GetNameForItemTable, content, b, true)
					bossName = bossOk and Strip(bossName) or ""
					if bossName ~= "" and bossName ~= comingSoon then
						local record = { id = b, name = bossName, lower = slower(bossName), extra = boss.ExtraList and true or false }
						entry.bosses[#entry.bosses + 1] = record
						bosses[b] = record
						-- The items of every difficulty of the entry (a table that is a link or an alias holds none of its own).
						-- An item is listed once per entry, with the difficulties it is in: a Horde mount is not on the Alliance
						-- page of the same entry, so opening the item has to open its difficulty too.
						local here, hereOrder, difficulties = {}, {}, 0
						local crafted, craftedOrder = {}, {}
						local spellHere, spellOrder = {}, {}
						local currentDif
						local function Collector(map, order, anyId)
							return function(id)
								if anyId or id < dummy then -- a spell id has no dummy range
									local list = map[id]
									if not list then
										list = {}
										map[id] = list
										order[#order + 1] = id
									end
									if list[#list] ~= currentDif then list[#list + 1] = currentDif end
								end
							end
						end
						local addItem, addCrafted = Collector(here, hereOrder), Collector(crafted, craftedOrder)
						local addSpell = Collector(spellHere, spellOrder, true)
						for dif, diffTable in pairs(boss) do
							if type(dif) == "number" and type(diffTable) == "table" then
								difficulties = difficulties + 1
								currentDif = dif
								pcall(CollectItems, data, content, boss, diffTable, addItem, addCrafted, addSpell)
							end
						end
						record.difficulties = difficulties
						local function Record(idList, map, id, list)
							local found = map[id]
							if not found then
								found = {}
								map[id] = found
								idList[#idList + 1] = id
							end
							found[#found + 1] = key
							found[#found + 1] = b
							found[#found + 1] = list
						end
						for n = 1, #hereOrder do
							local id = hereOrder[n]
							local list = here[id]
							tsort(list)
							Record(ids, sources, id, list)
							Record(sids, ssources, id, list)
							entry.items[#entry.items + 1] = { id = id, boss = b, diffs = list }
						end
						for n = 1, #craftedOrder do
							local id = craftedOrder[n]
							if not here[id] then -- an item that is loot of this entry as well is there already
								local list = crafted[id]
								tsort(list)
								Record(sids, ssources, id, list)
							end
						end
						for n = 1, #spellOrder do
							local id = spellOrder[n]
							local list = spellHere[id]
							tsort(list)
							Record(spells, spsources, id, list)
						end
					end
				end
			end
			contents[#contents + 1] = entry
			contents[key] = entry
			bossInfo[key] = bosses
		end
	end
end

local function NowMs()
	return _G.debugprofilestop and _G.debugprofilestop() or 0
end

-- Indexes pages of the module until `budget` milliseconds have gone (all of it without a budget). Returns the index
-- when it is complete, nil while pages are left (or when the module cannot be indexed).
function Search:StepIndex(module, budget)
	local state = self.building[module]
	if not state then
		state = BeginIndex(module)
		if not state then return nil end
		self.building[module] = state
	end
	local list = state.list
	local started = budget and NowMs()
	local count = 0
	while state.pos <= #list do
		local key = list[state.pos]
		state.pos = state.pos + 1
		pcall(IndexPage, state, key)
		count = count + 1
		-- without a clock (the budget cannot be measured) a few pages per step
		if budget and ((started == 0 and count >= 5) or (started ~= 0 and NowMs() - started >= budget)) then break end
	end
	if state.pos <= #list then return nil end
	tsort(state.ids)
	tsort(state.sids)
	tsort(state.spells)
	local index = { module = module, contents = state.contents, bossInfo = state.bossInfo, ids = state.ids, sources = state.sources,
		sids = state.sids, ssources = state.ssources, spells = state.spells, spsources = state.spsources, cursor = 1, spellCursor = 1, spellQueue = state.spells, spellPass = 0, spellNext = 0 }
	self.mods[module] = index
	self.building[module] = nil
	return index
end

function Search:BuildIndex(module)
	return self:StepIndex(module)
end

function Search:GetIndex(module)
	return module and (self.mods[module] or self:BuildIndex(module)) or nil
end

-- is the page in the list the window shows (the list depends on the game version the window is set to)?
local function Available(data, entry)
	local content = data[entry.content]
	if not content then return false end
	local db = AtlasLoot.db and AtlasLoot.db.GUI
	local ok, version = pcall(data.GetAviableGameVersion, data, db and db.selectedGameVersion)
	if not ok then return true end
	return content.gameVersion == version or content.gameVersion == 0
end

-- ----------------------------------------------------------------------------
-- Naming the items (asked from the game)
-- ----------------------------------------------------------------------------
local function ColorOf(link)
	return type(link) == "string" and smatch(link, "|c(%x%x%x%x%x%x%x%x)") or nil
end

-- the name of an item, when the game has it; asking for it is what makes the game load it
function Search:Resolve(id)
	local compat = AtlasLoot.Compat
	if not compat or not compat.GetItemInfo then return false end
	local name, link, _, _, _, _, _, _, _, icon = compat.GetItemInfo(id)
	if type(name) ~= "string" or name == "" then return false end
	if not icon and compat.GetItemIconByID then icon = compat.GetItemIconByID(id) end
	self.names[id] = { name = name, lower = slower(name), color = ColorOf(link), icon = icon }
	self.failed[id] = nil
	return true
end

-- the name of a spell (an enchant), when the game has it
function Search:ResolveSpell(id)
	local compat = AtlasLoot.Compat
	local info = compat and compat.GetSpellInfo and compat.GetSpellInfo(id)
	local name = type(info) == "table" and info.name
	if type(name) ~= "string" or name == "" then return false end
	self.spellNames[id] = { name = name, lower = slower(name), color = "ffffff00", icon = info.iconID }
	return true
end

function Search:IsBusy()
	if not self.wanted or not self.module then return false end
	local index = self.mods[self.module]
	if not index then return ModuleData(self.module) ~= nil end
	return index.cursor <= #index.sids or self.outstanding > 0 or #index.spellQueue > 0
end

-- One step of naming the items of the open module. Returns true when names arrived.
function Search:Pump()
	if not self.wanted or not self.module then return false end
	local index = self.mods[self.module] or self:StepIndex(self.module, INDEX_MS)
	if not index then return false end
	local now = _G.GetTime()
	local changed = false
	local ids, names = index.sids, self.names
	local budget = BATCH
	while index.cursor <= #ids and budget > 0 and self.outstanding < MAX_OUTSTANDING do
		local id = ids[index.cursor]
		index.cursor = index.cursor + 1
		budget = budget - 1
		if not names[id] and not self.failed[id] and not self.requestedAt[id] then
			if self:Resolve(id) then
				changed = true
			else
				self.requestedAt[id] = now
				self.outstanding = self.outstanding + 1
			end
		end
	end
	-- the spells that make no item: their names are there at once or after a few tries
	local queue = index.spellQueue
	local spellBudget = BATCH
	while index.spellCursor <= #queue and spellBudget > 0 do
		local id = queue[index.spellCursor]
		index.spellCursor = index.spellCursor + 1
		spellBudget = spellBudget - 1
		if not self.spellNames[id] and self:ResolveSpell(id) then changed = true end
	end
	if #queue > 0 and index.spellCursor > #queue and now >= index.spellNext then
		local left = {}
		for i = 1, #queue do
			if not self.spellNames[queue[i]] then left[#left + 1] = queue[i] end
		end
		index.spellPass = index.spellPass + 1
		if #left > 0 and index.spellPass < SPELL_PASSES then
			index.spellQueue, index.spellCursor, index.spellNext = left, 1, now + SPELL_PAUSE
		else
			for i = 1, #left do self.spellFailed[left[i]] = true end
			index.spellQueue = {}
			changed = true
		end
	end
	-- an item the game never answers (a number that is not an item) is given up after a while
	if self.outstanding > 0 then
		for id, at in pairs(self.requestedAt) do
			if now - at > TIMEOUT then
				self.requestedAt[id] = nil
				self.outstanding = self.outstanding - 1
				self.failed[id] = true
				changed = true
			end
		end
	end
	if changed then Changed() end
	return changed
end

function Search:OnItemInfo(id, success)
	if self.requestedAt[id] then
		self.requestedAt[id] = nil
		self.outstanding = self.outstanding - 1
	end
	if success == false then
		self.failed[id] = true
		return false
	end
	if self:Resolve(id) then
		Changed()
		return true
	end
	return false
end

-- how much of the naming of a module is done: nil when there is nothing left to wait for
function Search:Progress(index)
	if not index then return nil end
	local total = #index.sids + #index.spells
	if total == 0 then return nil end
	if index.cursor > #index.sids and self.outstanding == 0 and #index.spellQueue == 0 then return nil end
	local done = 0
	local names, failed = self.names, self.failed
	for i = 1, #index.sids do
		local id = index.sids[i]
		if names[id] or failed[id] then done = done + 1 end
	end
	local spellNames, spellFailed = self.spellNames, self.spellFailed
	for i = 1, #index.spells do
		local id = index.spells[i]
		if spellNames[id] or spellFailed[id] then done = done + 1 end
	end
	if done >= total then return nil end
	return done / total
end

-- ----------------------------------------------------------------------------
-- Query
-- ----------------------------------------------------------------------------
local function Rank(lower, query)
	if lower == query then return 0 end
	if sfind(lower, query, 1, true) == 1 then return 1 end
	if sfind(lower, " "..query, 1, true) or sfind(lower, ":"..query, 1, true) then return 2 end
	return 3
end

local function MatchesAll(lower, words)
	for i = 1, #words do
		if not sfind(lower, words[i], 1, true) then return false end
	end
	return true
end

local function ByRank(a, b)
	if a.rank ~= b.rank then return a.rank < b.rank end
	if a.lower ~= b.lower then return a.lower < b.lower end
	if a.where ~= b.where then return a.where < b.where end
	return a.order < b.order
end

local function Trim(list, limit)
	local more = #list - limit
	if more > 0 then
		for i = #list, limit + 1, -1 do list[i] = nil end
		return more
	end
	return 0
end

-- The text as a query: its words, and the item id when it is one ("18608", "#18608", "item:18608" or a pasted link)
local function Parse(text)
	local lower = slower(Strip(text))
	if lower == "" then return nil end
	local id = smatch(lower, "item:(%d+)") or smatch(lower, "^#?(%d+)$")
	local words = {}
	if not smatch(lower, "item:%d+") then
		for word in sgmatch(lower, "%S+") do words[#words + 1] = word end
	end
	return lower, words, id and tonumber(id) or nil
end

function Search:Query(text, module)
	local lower, words, id = Parse(text)
	if not lower then return nil end
	module = module or self.module
	self.wanted = true
	local res = { module = module, instances = {}, bosses = {}, items = {}, moreBosses = 0, moreItems = 0, byId = id and true or false }
	if module and module ~= self.module then self:Start(module) end
	local data = ModuleData(module)
	local index = data and self:GetIndex(module)
	if not index then
		res.loading = true
		return res
	end
	local contents = index.contents
	local available = {}
	local function Shown(key)
		local v = available[key]
		if v == nil then
			v = Available(data, contents[key])
			available[key] = v
		end
		return v
	end

	local order = 0
	-- pages and entries by name
	if #words > 0 then
		local bosses = {}
		for c = 1, #contents do
			local entry = contents[c]
			if Shown(entry.content) then
				if MatchesAll(entry.lower, words) then
					order = order + 1
					res.instances[#res.instances + 1] = { content = entry.content, name = entry.name, rank = Rank(entry.lower, lower), lower = entry.lower, where = "", order = order }
				end
				for b = 1, #entry.bosses do
					local boss = entry.bosses[b]
					if MatchesAll(boss.lower, words) then
						order = order + 1
						bosses[#bosses + 1] = { content = entry.content, boss = boss.id, extra = boss.extra, name = boss.name, instance = entry.name,
							rank = Rank(boss.lower, lower), lower = boss.lower, where = entry.lower, order = order }
					end
				end
			end
		end
		tsort(res.instances, ByRank)
		Trim(res.instances, LIMIT_INSTANCES)
		tsort(bosses, ByRank)
		res.bosses = bosses
		res.moreBosses = Trim(res.bosses, LIMIT_BOSSES)
	end

	-- items: by id straight from the loot tables, by name from what the game has told us so far
	local hits = {}
	local function AddItem(itemId, record, exact, sources)
		sources = sources or index.ssources[itemId]
		for s = 1, #sources, 3 do
			local content, boss, diffs = sources[s], sources[s + 1], sources[s + 2]
			if Shown(content) then
				local bossRecord = index.bossInfo[content][boss]
				-- the difficulties, named, when the item is not in all of the entry's
				local label
				if bossRecord.difficulties and bossRecord.difficulties > 1 and #diffs < bossRecord.difficulties and data.GetDifficultyName then
					local names = {}
					for d = 1, #diffs do
						local ok, name = pcall(data.GetDifficultyName, data, diffs[d])
						if ok and type(name) == "string" then names[#names + 1] = Strip(name) end
					end
					if #names > 0 then label = table.concat(names, " / ") end
				end
				order = order + 1
				hits[#hits + 1] = {
					id = itemId, content = content, boss = boss, diffs = diffs, diffLabel = label, extra = bossRecord.extra, exact = exact,
					name = record and record.name or nil, color = record and record.color or nil, icon = record and record.icon or nil,
					bossName = bossRecord.name, instance = contents[content].name,
					rank = exact and -1 or Rank(record and record.lower or "", lower), lower = record and record.lower or "", where = contents[content].lower, order = order,
				}
			end
		end
	end
	if id and index.ssources[id] then
		local record = self.names[id]
		if not record and AtlasLoot.Compat and AtlasLoot.Compat.GetItemIconByID then
			record = { icon = AtlasLoot.Compat.GetItemIconByID(id) }
		end
		AddItem(id, record, true)
	end
	if #words > 0 and #lower >= MIN_ITEM_TEXT then
		local names = self.names
		for i = 1, #index.sids do
			local itemId = index.sids[i]
			local record = names[itemId]
			if record and itemId ~= id and MatchesAll(record.lower, words) then
				AddItem(itemId, record, false)
			end
		end
		-- the spells that make no item (enchants): in the same list, by the name of the spell
		for i = 1, #index.spells do
			local spellId = index.spells[i]
			local record = self.spellNames[spellId]
			if record and MatchesAll(record.lower, words) then
				AddItem(spellId, record, false, index.spsources[spellId])
			end
		end
	end
	tsort(hits, ByRank)
	res.items = hits
	res.moreItems = Trim(res.items, LIMIT_ITEMS)
	for i = 1, #res.items do
		if not res.items[i].name then res.items[i].name = AL["Item"].." "..res.items[i].id end
	end
	res.progress = self:Progress(index)
	return res
end
