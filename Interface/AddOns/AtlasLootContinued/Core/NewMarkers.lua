-- ----------------------------------------------------------------------------
-- "NEW" markers: what the player has not looked at yet, in one place.
--
-- Two kinds, one pair of functions (NewMarkers:IsNew(id) / NewMarkers:Mark(id)):
--
--  * Pages. A content table of a loot module with NewPage = "<release date>" (see the skill new-pages) is NEW until the
--    player has opened it. The id is NewMarkers:PageKey(module, content), "<tag>><module>><content>": the tag is part of it,
--    so a later release that sets a new tag shows NEW again. The list of pages (GUI.lua) gives every page that is NEW a
--    `newKey` and the windows (Nav.lua, the classic window) draw the marker from it, so they never decide anything.
--    A player who installed the addon for the first time does not get the markers of what was already there: when the
--    store is made on a first install, `since` is the date of the newest changelog entry of that build, and a tag that is
--    not newer than `since` is not NEW for that player. A player who had the addon before has since = "": everything.
--
--  * Named markers: the one-off banners of the rail (the Favourites button, the Upgrades tab) and the "Upgrades for you"
--    entry. Every player sees them once, new or not, so no `since`; their flags keep the names they had in AtlasLootDB
--    global, so nobody sees a banner again that has been dismissed.
--
-- A window that shows a marker asks to be told when one changes (NewMarkers:OnChange(fn), fn(id) is called when Mark has
-- changed something), so whoever marks (a button, a window that was opened) only calls Mark and the marker is gone
-- everywhere it is drawn.
--
-- What has been opened is kept per account: AtlasLootDB global NewMarkers = { since = "", seen = { [pageKey] = true } }.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot

local type, tostring = type, tostring

local NewMarkers = {}
AtlasLoot.NewMarkers = NewMarkers

local NAMED = {
	favourites    = { flag = "favouritesBannerSeen", forever = true }, -- the Favourites button of the rail (Forever only)
	upgradesTab   = { flag = "upgradesBannerSeen" },                   -- the Upgrades tab of the rail
	upgradesEntry = { flag = "upgradesPageSeen", forever = true },     -- "Upgrades for you" below Trash of a dungeon (Forever only)
}

local listeners = {}

--- fn(id) is called after Mark has set something that was not set before (not for a marker that was done already).
function NewMarkers:OnChange(fn)
	listeners[#listeners + 1] = fn
end

local function Changed(id)
	for i = 1, #listeners do listeners[i](id) end
end

local function Store()
	local global = AtlasLoot.dbGlobal
	return global and global.NewMarkers
end

--- Called once the saved data is there (AtlasLoot:OnInitialize, after previousAddonRevision is known). A first install
--- (no previous session) is not shown what is already in this build.
function NewMarkers:Init()
	local global = AtlasLoot.dbGlobal
	if not global or global.NewMarkers then return end
	local since = ""
	if not AtlasLoot.previousAddonRevision and AtlasLoot.Changelog and AtlasLoot.Changelog.GetLatestDate then
		since = AtlasLoot.Changelog:GetLatestDate() or ""
	end
	global.NewMarkers = { since = since, seen = {} }
end

--- The id of the marker of a page, or nil for a page without NewPage. Whether it is NEW is IsNew's answer.
function NewMarkers:PageKey(module, content)
	local page = module and content and AtlasLoot.ItemDB:Get(module)
	page = page and page[content]
	if not (page and page.NewPage) then return nil end
	return tostring(page.NewPage)..">"..module..">"..content
end

--- Is this marker to be shown? A named marker (favourites, upgradesTab, upgradesEntry) or a page key.
function NewMarkers:IsNew(id)
	local named = NAMED[id]
	if named then
		local global = AtlasLoot.dbGlobal
		if not global or global[named.flag] then return false end
		return not (named.forever and not AtlasLoot.IS_FOREVER)
	end
	local store = type(id) == "string" and Store()
	if not store or store.seen[id] then return false end
	return (id:match("^([^>]*)>") or "") > store.since
end

--- The player has looked at it: it is not shown again.
function NewMarkers:Mark(id)
	local named = NAMED[id]
	if named then
		local global = AtlasLoot.dbGlobal
		if global and not global[named.flag] then
			global[named.flag] = true
			Changed(id)
		end
		return
	end
	local store = type(id) == "string" and Store()
	if store and not store.seen[id] then
		store.seen[id] = true
		Changed(id)
	end
end
