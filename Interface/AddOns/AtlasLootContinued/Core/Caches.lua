-- ----------------------------------------------------------------------------
-- The cache repository: every cache of the addon is registered here, so all of them can be listed and cleared in one call.
--
--   AtlasLoot.Caches:New(name, { weak = true })   a table that is cleared by wiping it (weak = a weak table); the usual way
--   AtlasLoot.Caches:Register(name, clear)       a cache that is more than one table, or that is cleared another way
--   AtlasLoot.Caches:Clear(name)                 true, or false and why
--   AtlasLoot.Caches:ClearAll()                  { cleared = { name, ... }, failed = { { name =, error = }, ... } }
--   AtlasLoot.Caches:List()                      the names, sorted
--   /al clearcache [list | <name>]               the same, for a developer
--
-- What is a cache: derived data that is kept to save work and can be thrown away at any time, because the next use makes
-- it again (an index, the text of a tooltip, a count, the name of a spell). A clear function leaves the cache empty or built
-- again, never half reset: when something else has to be reset together with the cache (the flags that say which items have
-- their lines in it), that goes in the same function. What is not a cache is not registered: the pools of free frames that
-- are reused (frames cannot be destroyed in the game, so emptying a pool would lose them), and settings. A file-level table
-- named *Cache* that is not registered says why in a comment ("-- cache: not registered (reason)"); python tools/check.py
-- caches reads those.
--
-- A cache registers in the file that has it, when the file loads (a module that is loaded on demand: when it loads). A name
-- is "Module.what". Registering a name again replaces the first.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot

local type, pairs, ipairs, pcall, tostring, setmetatable = type, pairs, ipairs, pcall, tostring, setmetatable
local tsort, tconcat = table.sort, table.concat
local wipe = _G.wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

local Caches = {}
AtlasLoot.Caches = Caches

local registry = {} -- name -> { clear = function, order = n }
local counter = 0

function Caches:Register(name, clear)
	if type(name) ~= "string" or name == "" then error("Caches:Register needs a name", 2) end
	if type(clear) ~= "function" then error("Caches:Register(" .. name .. ") needs a function that clears the cache", 2) end
	counter = counter + 1
	registry[name] = { clear = clear, order = counter }
end

function Caches:New(name, opts)
	local cache = {}
	if opts and opts.weak then setmetatable(cache, { __mode = "kv" }) end
	self:Register(name, function() wipe(cache) end)
	return cache
end

function Caches:Has(name)
	return registry[name] ~= nil
end

function Caches:List()
	local names = {}
	for name in pairs(registry) do names[#names + 1] = name end
	tsort(names)
	return names
end

function Caches:Clear(name)
	local entry = registry[name]
	if not entry then return false, "no such cache" end
	local ok, err = pcall(entry.clear)
	if not ok then return false, tostring(err) end
	return true
end

-- every cache, in the order they were registered; one that fails does not stop the others
function Caches:ClearAll()
	local names = {}
	for name, entry in pairs(registry) do names[#names + 1] = name end
	tsort(names, function(a, b) return registry[a].order < registry[b].order end)
	local result = { cleared = {}, failed = {} }
	for _, name in ipairs(names) do
		local ok, err = self:Clear(name)
		if ok then
			result.cleared[#result.cleared + 1] = name
		else
			result.failed[#result.failed + 1] = { name = name, error = err }
		end
	end
	return result
end

if AtlasLoot.SlashCommands then
	local AL = AtlasLoot.Locales
	AtlasLoot.SlashCommands:Add("clearcache", function(arg)
		if arg == "list" then
			AtlasLoot:Print(tconcat(Caches:List(), ", "))
		elseif arg and arg ~= "" then
			-- the command line is lower case: find the name that matches ignoring case
			local wanted = arg:lower()
			local found
			for _, name in ipairs(Caches:List()) do
				if name:lower() == wanted then found = name end
			end
			local ok, err = Caches:Clear(found or arg)
			AtlasLoot:Print(ok and ("cleared " .. found) or ("could not clear " .. arg .. ": " .. tostring(err) .. " (/al clearcache list)"))
		else
			local result = Caches:ClearAll()
			AtlasLoot:Print("cleared " .. #result.cleared .. " caches" .. (#result.failed > 0 and (", " .. #result.failed .. " failed: " .. result.failed[1].name .. ": " .. tostring(result.failed[1].error)) or ""))
		end
	end, "/al clearcache [list | <name>] - Clears every cache of the addon, or the one named (dev tool). list shows the names.")
end
