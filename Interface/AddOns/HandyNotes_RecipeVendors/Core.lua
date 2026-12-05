local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local PLUGIN = "RecipeVendors"
local TITLE = "Recipe Vendors"
ns.PLUGIN, ns.TITLE = PLUGIN, TITLE

local C_Map, C_Spell, C_Item, C_Texture = C_Map, C_Spell, C_Item, C_Texture
local GameTooltip, UIParent, Minimap = GameTooltip, UIParent, Minimap
local format, ipairs, pairs, type, next = string.format, ipairs, pairs, type, next

local L = {
	ABOUT = "Shows the vendors in WoW Forever who sell recipes, patterns, plans, formulas, schematics and manuals in limited supply or for reputation, and what each one sells.",
	DISPLAY = "Display",
	ICON_SCALE = "Icon scale",
	ICON_SCALE_DESC = "Size of the vendor icons.",
	ICON_ALPHA = "Icon opacity",
	ICON_ALPHA_DESC = "Opacity of the vendor icons.",
	RING = "Show the circle around the icons",
	RING_DESC = "The circle's color shows the faction: blue for the Alliance, red for the Horde, gold for both. Turn it off to only show the profession.",
	WORLD_MAP = "Show on the world map",
	MINIMAP = "Show on the minimap",
	CONTINENT = "Show on continent maps",
	CONTINENT_DESC = "Also show the vendors on the Kalimdor and Eastern Kingdoms maps.",
	FILTERS = "Filters",
	OTHER_FACTION = "Show the other faction's vendors",
	NEUTRAL = "Show vendors who sell to both factions",
	PROFESSIONS = "Professions",
	COMMON = "Also show vendors whose recipes never run out",
	COMMON_DESC = "Vendors whose recipes are all in unlimited supply and need no reputation, like most cooking and fishing suppliers.",
	MINE = "Only my professions",
	MINE_DESC = "Each character only sees the recipes for the professions and secondary skills it has learned. One that hasn't learned a profession yet sees the recipes of every profession, and one without a secondary skill sees all Cooking, First Aid and Fishing recipes.",
	HIDDEN = "Hidden vendors",
	HIDDEN_DESC = "Right-click a vendor on the world map to hide it.",
	HIDDEN_COUNT = "Hidden vendors: %d",
	RESTORE = "Show hidden vendors again",
	RUN_SETUP = "Run setup again",
	RUN_SETUP_DESC = "Walk through the first-time setup again.",
	RESET = "Reset to defaults",
	BOTH_FACTIONS = "Alliance & Horde",
	UNKNOWN_SIDE = "Faction not known yet",
	LIMITED = "limited",
	SKILL = "%d",
	REPUTATION = "    Requires %s with %s",
	STOCK_UNKNOWN = "Stock limits not known yet for some recipes.",
	MORE = "...and %d more",
	INSIDE = "Inside %s",
	HINT = "Right-click for a waypoint, or to hide this vendor.",
	HIDE_HINT = "Left-click to hide the icons here for %d seconds.",
	MENU_TOMTOM = "Add TomTom waypoint",
	MENU_PIN = "Set map pin",
	MENU_HIDE = "Hide this vendor",
	WAYPOINT_SET = "Waypoint set to %s.",
	WAYPOINT_FAILED = "A waypoint can't be placed on this map.",
	HIDDEN_ONE = "%s is hidden. Type /recipevendors to show hidden vendors again.",
	PROFESSION = {
		ALCHEMY = "Alchemy", BLACKSMITHING = "Blacksmithing", ENCHANTING = "Enchanting", ENGINEERING = "Engineering",
		LEATHERWORKING = "Leatherworking", TAILORING = "Tailoring", COOKING = "Cooking", FIRSTAID = "First Aid",
		FISHING = "Fishing",
	},
}
ns.L = L

-- Each profession's spell (for its name in the client's language) and icon (file IDs in the Forever client).
local PROFESSION_SPELL = {
	ALCHEMY = 2259, BLACKSMITHING = 2018, ENCHANTING = 7411, ENGINEERING = 4036, LEATHERWORKING = 2108,
	TAILORING = 3908, COOKING = 2550, FIRSTAID = 3273, FISHING = 7620,
}
local PROFESSION_ART = {
	ALCHEMY = 136240, BLACKSMITHING = 136241, ENCHANTING = 136244, ENGINEERING = 136243, LEATHERWORKING = 133611,
	TAILORING = 136249, COOKING = 133971, FIRSTAID = 135966, FISHING = 136245,
}
-- The professions the vendors sell recipes for, in a fixed order.
local PROFESSIONS = {}
do
	local present = {}
	for _, recipe in pairs(ns.recipes) do present[recipe.prof] = true end
	for _, prof in ipairs({ "ALCHEMY", "BLACKSMITHING", "ENCHANTING", "ENGINEERING", "LEATHERWORKING", "TAILORING",
		"COOKING", "FIRSTAID", "FISHING" }) do
		if present[prof] then PROFESSIONS[#PROFESSIONS + 1] = prof end
	end
end
local MAX_LINES = 20

local defaults = {
	profile = {
		icon_scale = 1.5,
		icon_alpha = 1.0,
		ring = true,
		worldmap = true,
		minimap = true,
		continent = false,
		otherFaction = false,
		neutral = true,
		common = false,
		mine = false,
		professions = { ["*"] = true },
		hidden = {},
	},
	global = {
		setupDone = false,
	},
}

local db
local playerSide

LibStub("AceAddon-3.0"):NewAddon(ns, ADDON_NAME, "AceEvent-3.0")

local function UpdatePlayer()
	local faction = UnitFactionGroup("player")
	playerSide = (faction == "Alliance" and "A") or (faction == "Horde" and "H") or nil
end

function ns.PlayerSide() return playerSide end

-- The professions this character has learned, from the game's profession list (skill line IDs). Gathering
-- professions have no recipes, but they count as learned professions.
local SKILL_LINES = {
	[171] = "ALCHEMY", [164] = "BLACKSMITHING", [333] = "ENCHANTING", [202] = "ENGINEERING", [182] = "HERBALISM",
	[165] = "LEATHERWORKING", [186] = "MINING", [393] = "SKINNING", [197] = "TAILORING", [185] = "COOKING",
	[129] = "FIRSTAID", [356] = "FISHING",
	-- Forever's client also has a skill line under each profession (its ParentSkillLineID is the profession's).
	[2937] = "ALCHEMY", [2938] = "BLACKSMITHING", [2940] = "ENCHANTING", [2941] = "ENGINEERING", [2944] = "HERBALISM",
	[2945] = "LEATHERWORKING", [2946] = "MINING", [2947] = "SKINNING", [2948] = "TAILORING", [2939] = "COOKING",
	[2942] = "FIRSTAID", [2943] = "FISHING",
}
local IS_SECONDARY = { COOKING = true, FIRSTAID = true, FISHING = true }
local known, knownPrimary, knownSecondary = {}, false, false

local function AddProfessions(...)
	for i = 1, select("#", ...) do
		local index = select(i, ...)
		local prof = index and SKILL_LINES[select(7, GetProfessionInfo(index))]
		if prof then
			known[prof] = true
			if IS_SECONDARY[prof] then knownSecondary = true else knownPrimary = true end
		end
	end
end

local function UpdateProfessions()
	wipe(known)
	knownPrimary, knownSecondary = false, false
	if GetProfessions and GetProfessionInfo then AddProfessions(GetProfessions()) end
end

-- The character's professions that have recipes, in the options' order.
function ns.KnownProfessions()
	local list = {}
	for _, prof in ipairs(PROFESSIONS) do
		if known[prof] then list[#list + 1] = prof end
	end
	return list
end

-- "Only my professions" shows the recipes of the professions the character has learned. Until it has learned a
-- profession it sees all of them, and the same goes for the secondary skills.
function ns.ShowsProfession(prof, settings)
	local s = settings or db
	if s.mine then
		if known[prof] then return true end
		if IS_SECONDARY[prof] then return not knownSecondary end
		return not knownPrimary
	end
	return s.professions[prof] and true or false
end

local function HiddenKey(uiMapID, coord)
	return uiMapID .. ":" .. coord
end

-- How many recipes of each profession a vendor sells.
local countCache = {}
local function Counts(node)
	local counts = countCache[node]
	if not counts then
		counts = {}
		for _, item in ipairs(node.recipes) do
			local prof = ns.recipes[item].prof
			counts[prof] = (counts[prof] or 0) + 1
		end
		countCache[node] = counts
	end
	return counts
end

-- The shown profession the vendor sells most recipes for.
local function MainProfession(node, settings)
	local best, bestCount
	for prof, count in pairs(Counts(node)) do
		if ns.ShowsProfession(prof, settings) and (not best or count > bestCount or (count == bestCount and prof < best)) then
			best, bestCount = prof, count
		end
	end
	return best
end

-- Vendors whose faction isn't known yet count as neutral.
function ns.IsVisible(node, settings)
	local s = settings or db
	local side = node.side or "N"
	if side == "N" then
		if not s.neutral then return false end
	elseif playerSide and side ~= playerSide and not s.otherFaction then
		return false
	end
	if node.common and not s.common then return false end
	if not MainProfession(node, s) then return false end
	return true
end

-- Pins hidden with right-click.
function ns.IsHidden(uiMapID, coord)
	return db.hidden[HiddenKey(uiMapID, coord)] and true or false
end
local IsVisible = ns.IsVisible

local function ProfessionName(prof)
	return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(PROFESSION_SPELL[prof])) or L.PROFESSION[prof] or prof
end

local function ItemName(item)
	return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item)) or ns.recipes[item].name
end

local function FactionName(faction)
	local data = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(faction)
	return (data and data.name) or ns.factionNames[faction] or tostring(faction)
end

---------------------------------------------------------
-- Icons
--
-- Every pin is a round talent-node ring in the faction's colour (blue for the Alliance, red for the Horde, gold for
-- vendors who sell to both). Pins.lua then masks the icon of the vendor's main profession into its centre.
-- With the ring switched off (the "ring" setting), that icon fills the whole pin instead.

local RINGS = {
	A = { atlas = "talents-node-circle-gray", r = 0.35, g = 0.62, b = 1 },
	H = { atlas = "talents-node-circle-red" },
	N = { atlas = "talents-node-circle-yellow" },
	U = { atlas = "talents-node-circle-locked" },
}
local RING_COLOR = { A = { 0.35, 0.62, 1 }, H = { 1, 0.25, 0.25 }, N = { 1, 0.82, 0 }, U = { 0.6, 0.6, 0.6 } }
local RING_FALLBACK = "Interface\\Minimap\\Tracking\\Profession"
ns.ART_SIZE = 0.74

local function RingKey(node)
	return node.side or "U"
end

local ringCache = {}

function ns.RingIcon(node)
	local key = RingKey(node)
	local icon = ringCache[key]
	if not icon then
		local ring = RINGS[key]
		local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ring.atlas)
		local file = info and (info.file or info.filename)
		if file then
			icon = {
				icon = file,
				tCoordLeft = info.leftTexCoord, tCoordRight = info.rightTexCoord,
				tCoordTop = info.topTexCoord, tCoordBottom = info.bottomTexCoord,
				r = ring.r or 1, g = ring.g or 1, b = ring.b or 1, a = 1,
			}
		else
			icon = RING_FALLBACK
		end
		ringCache[key] = icon
	end
	return icon
end

function ns.RingColor(node)
	local c = RING_COLOR[RingKey(node)]
	return c[1], c[2], c[3]
end

function ns.Aura()
	return nil
end

-- The sharp art that goes inside the ring. Icon art has a frame painted into its edge, so that is cut off.
local function ArtFile(node, settings)
	return PROFESSION_ART[node.prof or MainProfession(node, settings) or ns.recipes[node.recipes[1]].prof]
end

function ns.SetArt(texture, node, settings)
	texture:SetTexture(ArtFile(node, settings))
	texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

-- Without the ring, Pins.lua puts the art over the whole pin, round. HandyNotes then gets the art on its own,
-- square, which is what shows if the art can't be put on the pin.
function ns.RoundArt(_, settings)
	return (settings or db).ring == false
end

local plainIcons = {}

local function PlainIcon(node)
	local file = ArtFile(node) or RING_FALLBACK
	local icon = plainIcons[file]
	if not icon then
		icon = { icon = file, tCoordLeft = 0.08, tCoordRight = 0.92, tCoordTop = 0.08, tCoordBottom = 0.92 }
		plainIcons[file] = icon
	end
	return icon
end

-- The icon HandyNotes gets for a vendor (ns.ShowGhost copies it).
local function PinIcon(node)
	if db.ring then return ns.RingIcon(node) end
	return PlainIcon(node)
end
ns.PinIcon = PinIcon

---------------------------------------------------------
-- Node lists

local byMap, byContinent = {}, {}

local function BuildLists()
	for mapID, nodes in pairs(ns.points) do
		local list = {}
		for coord, node in pairs(nodes) do
			list[#list + 1] = { coord = coord, mapID = mapID, node = node }
		end
		table.sort(list, function(a, b) return a.coord < b.coord end)
		byMap[mapID] = list
	end
end

local function ContinentOf(mapID)
	local info = C_Map.GetMapInfo(mapID)
	for _ = 1, 8 do
		if not info then return nil end
		if info.mapType == Enum.UIMapType.Continent then return info.mapID end
		if not info.parentMapID or info.parentMapID == 0 then return nil end
		info = C_Map.GetMapInfo(info.parentMapID)
	end
end

local function ContinentList(uiMapID)
	local list = byContinent[uiMapID]
	if list == nil then
		list = false
		local info = C_Map.GetMapInfo(uiMapID)
		if info and info.mapType == Enum.UIMapType.Continent then
			list = {}
			for mapID, entries in pairs(byMap) do
				if ContinentOf(mapID) == uiMapID then
					for _, entry in ipairs(entries) do
						list[#list + 1] = entry
					end
				end
			end
			table.sort(list, function(a, b)
				if a.mapID ~= b.mapID then return a.mapID < b.mapID end
				return a.coord < b.coord
			end)
		end
		byContinent[uiMapID] = list
	end
	return list or nil
end

---------------------------------------------------------
-- Hiding vendors for a moment
--
-- Vendors who stand close together cover each other and the NPCs themselves on the map. Left-clicking one hides it and
-- the vendors stacked with it (ns.PinStack) on that map, the world map or the minimap, for a few seconds, so what's
-- under them can be seen. Meanwhile each one slowly fades back in where it stands (ns.ShowGhost). This is separate from
-- hiding a vendor with right-click (db.hidden). HandyNotes only passes clicks on to plugins on the world map, so
-- Pins.lua does it for our minimap pins.

local HIDE_TIME = 10
local hiddenForNow = { minimap = {}, worldmap = {} }

local function Redraw(where)
	if not HandyNotes:IsEnabled() then return end
	if where == "minimap" then
		HandyNotes:UpdateMinimapPlugin(PLUGIN)
	else
		HandyNotes:UpdateWorldMapPlugin(PLUGIN)
	end
end

local function HideStack(pin, node, uiMapID, coord)
	local where = pin:GetParent() == Minimap and "minimap" or "worldmap"
	ns.OnLeave(pin)
	local stack = ns.PinStack(pin, node, uiMapID, coord)
	local ghosts = {}
	for i, vendor in ipairs(stack) do
		hiddenForNow[where][vendor.node] = true
		ghosts[i] = ns.ShowGhost(vendor, where == "minimap", HIDE_TIME)
	end
	Redraw(where)
	C_Timer.After(HIDE_TIME, function()
		for i, vendor in ipairs(stack) do
			hiddenForNow[where][vendor.node] = nil
			if ghosts[i] then ns.RemoveGhost(ghosts[i]) end
		end
		Redraw(where)
	end)
end

---------------------------------------------------------
-- HandyNotes plugin handler

local function noop() end

function ns:GetNodes2(uiMapID, minimap)
	if not db then return noop end
	local list = byMap[uiMapID]
	if minimap then
		if not db.minimap then return noop end
	else
		if not db.worldmap then return noop end
		if not list and db.continent then
			list = ContinentList(uiMapID)
		end
	end
	if not list then return noop end

	local i, scale, alpha = 0, db.icon_scale, db.icon_alpha
	local hiddenHere = minimap and hiddenForNow.minimap or hiddenForNow.worldmap
	return function()
		while true do
			i = i + 1
			local entry = list[i]
			if not entry then return nil end
			local node = entry.node
			if IsVisible(node, db) and not db.hidden[HiddenKey(entry.mapID, entry.coord)] and not hiddenHere[node] then
				return entry.coord, entry.mapID, PinIcon(node), scale, alpha
			end
		end
	end
end

local function SideText(side)
	if side == "A" then return FACTION_ALLIANCE or "Alliance", 0.25, 0.55, 1 end
	if side == "H" then return FACTION_HORDE or "Horde", 1, 0.25, 0.25 end
	if side == "N" then return L.BOTH_FACTIONS, 1, 0.82, 0 end
	return L.UNKNOWN_SIDE, 0.6, 0.6, 0.6
end

local function FindNode(uiMapID, coord)
	local nodes = ns.points[uiMapID]
	return nodes and nodes[coord]
end
ns.FindNode = FindNode

local function MapName(uiMapID)
	local info = uiMapID and C_Map.GetMapInfo(uiMapID)
	return info and info.name or ""
end

-- The recipes of the shown professions, profession by profession, lowest skill first (as in Data.lua).
local function AddRecipes(node)
	local professions = {}
	for prof in pairs(Counts(node)) do
		if ns.ShowsProfession(prof, db) then professions[#professions + 1] = prof end
	end
	table.sort(professions, function(a, b) return ProfessionName(a) < ProfessionName(b) end)
	local lines, left = 0, 0
	for _, prof in ipairs(professions) do
		if lines < MAX_LINES then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(ProfessionName(prof), 1, 0.82, 0)
		end
		for _, item in ipairs(node.recipes) do
			local recipe = ns.recipes[item]
			if recipe.prof == prof then
				if lines >= MAX_LINES then
					left = left + 1
				else
					lines = lines + 1
					local right = recipe.skill and L.SKILL:format(recipe.skill) or ""
					if node.limited and node.limited[item] then
						right = right .. " |cffff9933" .. L.LIMITED .. "|r"
					end
					GameTooltip:AddDoubleLine(ItemName(item), right, 1, 1, 1, 0.8, 0.8, 0.8)
					if recipe.rep then
						local standing = _G["FACTION_STANDING_LABEL" .. (recipe.standing + 1)] or tostring(recipe.standing)
						GameTooltip:AddLine(L.REPUTATION:format(standing, FactionName(recipe.rep)), 0.5, 0.8, 1)
					end
				end
			end
		end
	end
	if left > 0 then
		GameTooltip:AddLine(L.MORE:format(left), 0.7, 0.7, 0.7)
	end
	if node.unknown then
		GameTooltip:AddLine(L.STOCK_UNKNOWN, 0.6, 0.6, 0.6, true)
	end
end

function ns:OnEnter(uiMapID, coord)
	local node = FindNode(uiMapID, coord)
	if not node then return end
	if ns.Highlight then ns.Highlight(self, node, true) end

	local cx = self:GetCenter()
	if cx and cx > (UIParent:GetCenter()) then
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	else
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	end

	GameTooltip:AddLine(node.name, 1, 1, 1)
	if node.title then
		GameTooltip:AddLine(node.title, 1, 0.82, 0)
	end
	GameTooltip:AddLine(SideText(node.side))
	if node.inside then
		GameTooltip:AddLine(L.INSIDE:format(node.inside), 0.9, 0.9, 0.9)
	end
	AddRecipes(node)

	local x, y = HandyNotes:getXY(coord)
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine(MapName(uiMapID), format("%.1f, %.1f", x * 100, y * 100), 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
	local onMinimap = self:GetParent() == Minimap
	if not onMinimap or ns.minimapClicks then
		GameTooltip:AddLine(L.HIDE_HINT:format(HIDE_TIME), 0.5, 0.8, 1)
	end
	if not onMinimap then
		GameTooltip:AddLine(L.HINT, 0.5, 0.8, 1)
	end
	GameTooltip:Show()
end

function ns:OnLeave()
	if ns.Highlight then ns.Highlight(self, nil, false) end
	GameTooltip:Hide()
end

local function Print(message)
	print(format("|cff33ff99%s|r: %s", TITLE, message))
end
ns.Print = Print

---------------------------------------------------------
-- Clicks: left-click hides the icons for a moment (HideStack), the right-click menu gives a waypoint or hides the pin

function ns:Refresh()
	self:SendMessage("HandyNotes_NotifyUpdate", PLUGIN)
end

local function NotifyOptions()
	local registry = LibStub("AceConfigRegistry-3.0", true)
	if registry then registry:NotifyChange("HandyNotes") end
end
ns.NotifyOptions = NotifyOptions

local function TomTomReady()
	local tomtom = _G.TomTom
	return tomtom and tomtom.AddWaypoint and tomtom
end

local function CanPin(uiMapID)
	return UiMapPoint and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(uiMapID)
end

local function SetWaypoint(uiMapID, x, y, name)
	local tomtom = TomTomReady()
	if tomtom then
		tomtom:AddWaypoint(uiMapID, x, y, { title = name, from = TITLE, persistent = nil, minimap = true, world = true })
		return
	end
	if CanPin(uiMapID) then
		C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(uiMapID, x, y))
		if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
			C_SuperTrack.SetSuperTrackedUserWaypoint(true)
		end
		Print(L.WAYPOINT_SET:format(name))
	else
		Print(L.WAYPOINT_FAILED)
	end
end

local function HideNode(uiMapID, coord, name)
	db.hidden[HiddenKey(uiMapID, coord)] = true
	ns:Refresh()
	NotifyOptions()
	Print(L.HIDDEN_ONE:format(name))
end

function ns:OnClick(button, down, uiMapID, coord)
	if down then return end
	local node = FindNode(uiMapID, coord)
	if not node then return end
	if button == "LeftButton" then
		HideStack(self, node, uiMapID, coord)
		return
	end
	-- Pins.lua passes minimap clicks on as well, but right-click only does something on the world map.
	if button ~= "RightButton" or self:GetParent() == Minimap then return end
	local x, y = HandyNotes:getXY(coord)
	local name = node.name
	if not (MenuUtil and MenuUtil.CreateContextMenu) then
		-- No menu on this client: Shift-right-click hides, right-click sets a waypoint.
		if IsShiftKeyDown() then
			HideNode(uiMapID, coord, name)
		else
			SetWaypoint(uiMapID, x, y, name)
		end
		return
	end
	MenuUtil.CreateContextMenu(self, function(_, root)
		root:CreateTitle(name)
		if TomTomReady() then
			root:CreateButton(L.MENU_TOMTOM, function() SetWaypoint(uiMapID, x, y, name) end)
		elseif CanPin(uiMapID) then
			root:CreateButton(L.MENU_PIN, function() SetWaypoint(uiMapID, x, y, name) end)
		end
		root:CreateButton(L.MENU_HIDE, function() HideNode(uiMapID, coord, name) end)
	end)
end

---------------------------------------------------------
-- Options

local function HiddenCount()
	local count = 0
	for _ in pairs(db.hidden) do count = count + 1 end
	return count
end

-- A switch for every profession the vendors sell recipes for.
local function ProfessionToggles()
	local present = {}
	for _, recipe in pairs(ns.recipes) do present[recipe.prof] = true end
	local list = {}
	for prof in pairs(present) do list[#list + 1] = prof end
	table.sort(list, function(a, b) return ProfessionName(a) < ProfessionName(b) end)
	local args = {}
	for i, prof in ipairs(list) do
		args[prof] = { type = "toggle", order = i, name = ProfessionName(prof), width = "normal" }
	end
	return args
end

local function BuildOptions()
	return {
		type = "group",
		name = TITLE,
		desc = L.ABOUT,
		get = function(info) return db[info[#info]] end,
		set = function(info, value)
			db[info[#info]] = value
			ns:Refresh()
		end,
		args = {
			about = { type = "description", order = 0, name = L.ABOUT .. "\n" },
			displayHeader = { type = "header", order = 10, name = L.DISPLAY },
			icon_scale = { type = "range", order = 11, name = L.ICON_SCALE, desc = L.ICON_SCALE_DESC, min = 0.5, max = 3, step = 0.05, bigStep = 0.1 },
			icon_alpha = { type = "range", order = 12, name = L.ICON_ALPHA, desc = L.ICON_ALPHA_DESC, min = 0.1, max = 1, step = 0.05, isPercent = true },
			ring = { type = "toggle", order = 13, width = "full", name = L.RING, desc = L.RING_DESC },
			worldmap = { type = "toggle", order = 14, width = "full", name = L.WORLD_MAP },
			minimap = { type = "toggle", order = 15, width = "full", name = L.MINIMAP },
			continent = { type = "toggle", order = 16, width = "full", name = L.CONTINENT, desc = L.CONTINENT_DESC },
			filterHeader = { type = "header", order = 20, name = L.FILTERS },
			otherFaction = { type = "toggle", order = 21, width = "full", name = L.OTHER_FACTION },
			neutral = { type = "toggle", order = 22, width = "full", name = L.NEUTRAL },
			common = { type = "toggle", order = 23, width = "full", name = L.COMMON, desc = L.COMMON_DESC },
			mine = { type = "toggle", order = 24, width = "full", name = L.MINE, desc = L.MINE_DESC },
			professions = {
				type = "group", inline = true, order = 30, name = L.PROFESSIONS,
				disabled = function() return db.mine end,
				get = function(info) return db.professions[info[#info]] end,
				set = function(info, value)
					db.professions[info[#info]] = value
					ns:Refresh()
				end,
				args = ProfessionToggles(),
			},
			hiddenHeader = { type = "header", order = 40, name = L.HIDDEN },
			hiddenCount = {
				type = "description", order = 41,
				name = function() return L.HIDDEN_COUNT:format(HiddenCount()) .. "\n" .. L.HIDDEN_DESC .. "\n" end,
			},
			restore = {
				type = "execute", order = 42, name = L.RESTORE,
				disabled = function() return next(db.hidden) == nil end,
				func = function()
					wipe(db.hidden)
					ns:Refresh()
				end,
			},
			setup = {
				type = "execute", order = 49, name = L.RUN_SETUP, desc = L.RUN_SETUP_DESC,
				func = function()
					if ns.OpenSetup then ns.OpenSetup() end
				end,
			},
			reset = {
				type = "execute", order = 50, name = L.RESET,
				func = function()
					ns.db:ResetProfile()
					NotifyOptions()
				end,
			},
		},
	}
end

function ns.OpenOptions()
	local dialog = LibStub("AceConfigDialog-3.0", true)
	if dialog then
		dialog:Open("HandyNotes")
		dialog:SelectGroup("HandyNotes", "plugins", PLUGIN)
	end
end

---------------------------------------------------------
-- First-time setup (Setup.lua): what this plugin asks

local function Names(list)
	local names = {}
	for _, prof in ipairs(list) do names[#names + 1] = ProfessionName(prof) end
	return table.concat(names, ", ")
end

-- What "Only my professions" shows this character: " (Tailoring, Cooking)". Gathering professions have no recipes,
-- secondary skills all show until it has learned one, and every profession shows until it has learned one.
local function KnownText()
	local shown, all = {}, true
	for _, prof in ipairs(PROFESSIONS) do
		if ns.ShowsProfession(prof, { mine = true }) then shown[#shown + 1] = prof else all = false end
	end
	if all then return " (none learned yet, so all of them for now)" end
	if #shown == 0 then return " (none of them has recipes)" end
	return " (" .. Names(shown) .. ")"
end

local function ProfessionChecks()
	local items = {}
	for _, prof in ipairs(PROFESSIONS) do
		items[#items + 1] = { key = prof, group = "professions", label = ProfessionName(prof),
			node = function() return { side = ns.PlayerSide() or "N", prof = prof } end }
	end
	return items
end

local function AllOn(keys)
	local t = {}
	for _, key in ipairs(keys) do t[key] = true end
	return t
end

ns.SETUP = {
	portrait = 134939,
	slash = "/recipevendors",
	noun = { one = "vendor", many = "vendors", Many = "Vendors" },
	-- Previews start at the vendor nearest to the character, or else in Stormwind City, Orgrimmar or Booty Bay.
	hubs = { A = 1453, H = 1454, N = 1434 },
	view = function() return { neutral = true, common = true, mine = false, professions = AllOn(PROFESSIONS) } end,
	settings = { "mine", "common" },
	tables = { professions = PROFESSIONS },
	pages = {
		{
			type = "question", key = "mine",
			title = "Only show recipes for your professions?",
			text = "Each character then only sees vendors with recipes for the professions and secondary skills it has learned. One that hasn't learned any yet sees them all.",
			yes = function() return "Yes, only my professions" .. KnownText() end,
			no = "No, let me pick the professions",
			summary = function(a)
				if a.mine then return "Professions: only your own" .. KnownText() end
			end,
		},
		{
			type = "checks", key = "professions",
			title = "Which professions' recipes do you want?",
			text = "Vendors with recipes for the professions you tick show up on your maps.",
			items = ProfessionChecks(),
			empty = "Pick at least one profession.",
			skip = function(a) return a.mine end,
			summary = function(a)
				local names, all = {}, true
				for _, prof in ipairs(PROFESSIONS) do
					if a.professions[prof] then names[#names + 1] = ProfessionName(prof) else all = false end
				end
				return "Professions: " .. (all and "all" or table.concat(names, ", "))
			end,
		},
		{
			type = "question", key = "common",
			title = "Also show vendors whose recipes never run out?",
			text = "Some vendors only sell recipes that are always in stock and need no reputation, like most cooking and fishing suppliers.",
			yes = "Yes, show every recipe vendor",
			no = "No, only limited-supply and reputation recipes",
			summary = function(a) return "Recipes that never run out: " .. (a.common and "Yes" or "No") end,
		},
	},
}

---------------------------------------------------------
-- Initialisation

function ns:OnProfileChanged()
	db = self.db.profile
	self:Refresh()
end

function ns:OnInitialize()
	self.db = LibStub("AceDB-3.0"):New("HandyNotes_RecipeVendorsDB", defaults, true)
	self.db.RegisterCallback(self, "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
	db = self.db.profile
	BuildLists()
end

function ns:OnPlayerChanged()
	UpdatePlayer()
	UpdateProfessions()
	self:Refresh()
end

-- Learning or unlearning a profession changes what "Only my professions" shows.
function ns:OnProfessionsChanged()
	UpdateProfessions()
	if db.mine then self:Refresh() end
end

function ns:OnEnable()
	UpdatePlayer()
	UpdateProfessions()
	HandyNotes:RegisterPluginDB(PLUGIN, self, BuildOptions())
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnPlayerChanged")
	self:RegisterEvent("NEUTRAL_FACTION_SELECT_RESULT", "OnPlayerChanged")
	self:RegisterEvent("SKILL_LINES_CHANGED", "OnProfessionsChanged")
	self:Refresh()
end

SLASH_HANDYNOTESRECIPEVENDORS1 = "/recipevendors"
SLASH_HANDYNOTESRECIPEVENDORS2 = "/hnrecipes"
SlashCmdList.HANDYNOTESRECIPEVENDORS = function(message)
	if (message or ""):lower():match("^%s*setup%s*$") and ns.OpenSetup then
		ns.OpenSetup()
	else
		ns.OpenOptions()
	end
end
