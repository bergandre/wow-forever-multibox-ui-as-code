local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local PLUGIN = "FlightMasters"
local TITLE = "Flight Masters"
ns.PLUGIN, ns.TITLE = PLUGIN, TITLE

local C_Map, C_Texture = C_Map, C_Texture
local GameTooltip, UIParent, Minimap = GameTooltip, UIParent, Minimap
local format, ipairs, pairs, type, next, pcall = string.format, ipairs, pairs, type, next, pcall

local L = {
	ABOUT = "Shows every flight master in WoW Forever on your world map and minimap, with the flight point they look after, where you can fly from there and which flight points you still have to discover.",
	DISPLAY = "Display",
	ICON_SCALE = "Icon scale",
	ICON_SCALE_DESC = "Size of the flight master icons.",
	ICON_ALPHA = "Icon opacity",
	ICON_ALPHA_DESC = "Opacity of the flight master icons.",
	RING = "Show the circle around the icons",
	RING_DESC = "The circle's color shows the faction: blue for the Alliance, red for the Horde, gold for both. Turn it off to only show the boot.",
	WORLD_MAP = "Show on the world map",
	MINIMAP = "Show on the minimap",
	CONTINENT = "Show on continent maps",
	CONTINENT_DESC = "Also show the flight masters on the Kalimdor and Eastern Kingdoms maps.",
	FILTERS = "Filters",
	OTHER_FACTION = "Show the other faction's flight masters",
	NEUTRAL = "Show flight masters for both factions",
	NEUTRAL_DESC = "Flight masters both factions fly with, like the ones in Ratchet, Marshal's Refuge and on Mount Hyjal.",
	DISCOVERED = "Show flight points you already know",
	DISCOVERED_DESC = "Turn this off to only see the flight points this character hasn't discovered yet.",
	DISCOVERED_UNAVAILABLE = "Talk to a flight master first: the flight map shows which flight points this character knows.",
	OTHER_CLASSES = "Show flight masters for other classes",
	OTHER_CLASSES_DESC = "Flight masters who only fly one class, like the two in Moonglade who fly Druids home.",
	HIDDEN = "Hidden flight masters",
	HIDDEN_DESC = "Right-click a flight master on the world map to hide it.",
	HIDDEN_COUNT = "Hidden flight masters: %d",
	RESTORE = "Show hidden flight masters again",
	RUN_SETUP = "Run setup again",
	RUN_SETUP_DESC = "Walk through the first-time setup again.",
	RESET = "Reset to defaults",
	BOTH_FACTIONS = "Alliance & Horde",
	UNKNOWN_SIDE = "Faction not known yet",
	KNOWN = "You know this flight point",
	NOT_KNOWN = "Not discovered yet",
	PENDING = "Talk to any flight master on this continent to see whether you know this flight point.",
	CLASS_ONLY = "%s only",
	FLIES_TO = "Flies to",
	INSIDE = "Inside %s",
	HINT = "Right-click for a waypoint, or to hide this flight master.",
	HIDE_HINT = "Left-click to hide the icons here for %d seconds.",
	MENU_TOMTOM = "Add TomTom waypoint",
	MENU_PIN = "Set map pin",
	MENU_HIDE = "Hide this flight master",
	WAYPOINT_SET = "Waypoint set to %s.",
	WAYPOINT_FAILED = "A waypoint can't be placed on this map.",
	HIDDEN_ONE = "%s is hidden. Type /flightmasters to show hidden flight masters again.",
}
ns.L = L

-- The art in the middle of every pin: the winged boot of the game's flight map, grey for flight points the character
-- hasn't discovered yet.
local ART, ART_UNDISCOVERED = "Taxi_Frame_Yellow", "Taxi_Frame_Gray"
local ART_FALLBACK = "Interface\\Minimap\\Tracking\\FlightMaster"
-- The setup window's portrait: the Golden Gryphon icon (file ID in the Forever client).
local PORTRAIT = 294468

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
		discovered = true,
		otherClasses = false,
		hidden = {},
	},
	global = {
		setupDone = false,
		-- [UnitGUID] = what the flight maps showed this character: known[flight point] = true, and seen[flight point] =
		-- true for every flight point on a flight network a flight map showed. Keyed by GUID: WoW Forever's characters
		-- have surnames, and two of them can share the first name a "Name - Realm" key goes by.
		characters = { ["*"] = { known = {}, seen = {} } },
	},
}

local db
local playerSide, playerClass, playerGUID

LibStub("AceAddon-3.0"):NewAddon(ns, ADDON_NAME, "AceEvent-3.0")

-- WoW Forever keeps some values from addons (UnitGUID can be one): those can't be compared or used as a key.
local function Plain(value)
	local secret = issecretvalue
	return not (secret and secret(value))
end

local function UpdatePlayer()
	local faction = UnitFactionGroup("player")
	playerSide = (faction == "Alliance" and "A") or (faction == "Horde" and "H") or nil
	local _, class = UnitClass("player")
	playerClass = class
	local guid = UnitGUID and UnitGUID("player")
	playerGUID = Plain(guid) and type(guid) == "string" and guid or nil
end

function ns.PlayerSide() return playerSide end

local function HiddenKey(uiMapID, coord)
	return uiMapID .. ":" .. coord
end

---------------------------------------------------------
-- Discovered flight points
--
-- Only the flight map says which flight points a character knows: in WoW Forever, C_TaxiMap.GetTaxiNodesForMap calls
-- flight points discovered that the character has never been to. So whenever a flight map opens, this character's
-- flight points are saved: the ones it shows as where the character is or as reachable (on the old taxi map also as
-- unreachable) are known, and the other flight points on their flight network aren't discovered yet. Until a flight
-- map has shown a network, its flight points are neither: nothing is marked or hidden.

-- [flight point] = every flight point joined to it by flights, directly or through others (itself included)
local networks = {}

local function BuildNetworks()
	local links = {}
	for id, point in pairs(ns.flightPoints) do
		links[id] = links[id] or {}
		for _, to in ipairs(point.flights or {}) do
			if ns.flightPoints[to] then
				links[id][to] = true
				links[to] = links[to] or {}
				links[to][id] = true
			end
		end
	end
	for id in pairs(ns.flightPoints) do
		if not networks[id] then
			local members, queue = {}, { id }
			networks[id] = members
			while #queue > 0 do
				local point = table.remove(queue)
				members[#members + 1] = point
				for to in pairs(links[point]) do
					if not networks[to] then
						networks[to] = members
						queue[#queue + 1] = to
					end
				end
			end
		end
	end
end

local function Learned()
	return playerGUID and ns.db.global.characters[playerGUID]
end

-- Flight points this character can discover: its faction's and both factions', but not a class's own flight (like
-- the Moonglade flights for Druids).
local function Learnable(id)
	local point = id and ns.flightPoints[id]
	return point ~= nil and point.discoverable ~= false
		and (not playerSide or point.side == "N" or point.side == playerSide)
end

-- True when the character has discovered the flight point, false when not yet. Nil when that isn't known (no flight
-- map has shown its network yet) or there's nothing to discover (another faction's, a class's own flight).
local function PointDiscovered(id)
	if not Learnable(id) then return nil end
	local learned = Learned()
	if not learned then return nil end
	if learned.known[id] then return true end
	if learned.seen[id] then return false end
	return nil
end

function ns.Discovered(node)
	return PointDiscovered(node.taxi)
end

-- Whether a flight map has shown which flight points this character knows.
function ns.KnowsDiscovered()
	local learned = Learned()
	return learned ~= nil and next(learned.seen) ~= nil
end

-- A flight point this character can discover, whose network no flight map has shown it yet.
function ns.DiscoveryPending(node)
	return Learnable(node.taxi) and PointDiscovered(node.taxi) == nil
end

local STATE = Enum and Enum.FlightPathState or {}
local CURRENT, REACHABLE = STATE.Current or 0, STATE.Reachable or 1
-- The old taxi map's names for the flight points the character knows. It hides the distant ones, which are only on
-- the way.
local KNOWN_TYPE = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }

-- Whether the flight map shows that the character knows this flight point: it is there, or can fly to it. The flight
-- map shows the ones along a route as unreachable too, so only the old taxi map tells which unreachable ones it knows.
local function ShownKnown(info)
	local transition = info.isMapLayerTransition
	if not Plain(transition) or transition == true then return false end
	local state = info.state
	if Plain(state) and (state == CURRENT or state == REACHABLE) then return true end
	local slot = info.slotIndex
	if not (TaxiNodeGetType and Plain(slot) and type(slot) == "number") then return false end
	local ok, kind = pcall(TaxiNodeGetType, slot)
	return ok and Plain(kind) and type(kind) == "string" and KNOWN_TYPE[kind] == true
end

-- Saves which flight points the open flight map shows this character knows. True when that changed anything.
local function LearnFromFlightMap()
	local learned = Learned()
	local getNodes = C_TaxiMap and C_TaxiMap.GetAllTaxiNodes
	local mapID = GetTaxiMapID and GetTaxiMapID()
	if not (learned and getNodes and Plain(mapID) and type(mapID) == "number") then return false end
	local ok, nodes = pcall(getNodes, mapID)
	if not (ok and Plain(nodes) and type(nodes) == "table") then return false end
	local changed = false
	for _, info in ipairs(nodes) do
		local id = Plain(info) and type(info) == "table" and info.nodeID
		if Plain(id) and type(id) == "number" and networks[id] and ShownKnown(info) then
			if not learned.known[id] then
				learned.known[id] = true
				changed = true
			end
			for _, other in ipairs(networks[id]) do
				if not learned.seen[other] then
					learned.seen[other] = true
					changed = true
				end
			end
		end
	end
	return changed
end

-- Flight masters who fly the character's class (all of them while the class isn't known).
function ns.ForClass(node)
	return not node.classes or not playerClass or node.classes[playerClass] == true
end

-- Flight masters whose faction isn't known yet count as neutral.
function ns.IsVisible(node, settings)
	local s = settings or db
	local side = node.side or "N"
	if side == "N" then
		if not s.neutral then return false end
	elseif playerSide and side ~= playerSide and not s.otherFaction then
		return false
	end
	if not s.otherClasses and not ns.ForClass(node) then return false end
	if not s.discovered and ns.Discovered(node) then return false end
	return true
end

-- Pins hidden with right-click.
function ns.IsHidden(uiMapID, coord)
	return db.hidden[HiddenKey(uiMapID, coord)] and true or false
end
local IsVisible = ns.IsVisible

---------------------------------------------------------
-- Icons
--
-- Every pin is a round talent-node ring in the faction's colour (blue for the Alliance, red for the Horde, gold for
-- flight masters of both factions, dark when the faction isn't known). Pins.lua then masks the winged boot into its
-- centre. With the ring switched off (the "ring" setting), HandyNotes gets the boot itself and that art stays empty.

local RINGS = {
	A = { atlas = "talents-node-circle-gray", r = 0.35, g = 0.62, b = 1 },
	H = { atlas = "talents-node-circle-red" },
	N = { atlas = "talents-node-circle-yellow" },
	U = { atlas = "talents-node-circle-locked" },
}
local RING_COLOR = { A = { 0.35, 0.62, 1 }, H = { 1, 0.25, 0.25 }, N = { 1, 0.82, 0 }, U = { 0.6, 0.6, 0.6 } }
local RING_FALLBACK = "Interface\\Minimap\\Tracking\\FlightMaster"
ns.ART_SIZE = 0.74

local function RingKey(node)
	return node.side or "U"
end

-- An atlas as a HandyNotes icon, or nil when the client doesn't have it.
local function AtlasIcon(atlas, r, g, b)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	local file = info and (info.file or info.filename)
	if not file then return nil end
	return {
		icon = file,
		tCoordLeft = info.leftTexCoord, tCoordRight = info.rightTexCoord,
		tCoordTop = info.topTexCoord, tCoordBottom = info.bottomTexCoord,
		r = r or 1, g = g or 1, b = b or 1, a = 1,
	}
end

local ringCache, bootCache = {}, {}

function ns.RingIcon(node)
	local key = RingKey(node)
	local icon = ringCache[key]
	if not icon then
		local ring = RINGS[key]
		icon = AtlasIcon(ring.atlas, ring.r, ring.g, ring.b) or RING_FALLBACK
		ringCache[key] = icon
	end
	return icon
end

-- The golden boot, or the grey one for a flight point the character hasn't discovered yet.
local function BootAtlas(node)
	return (node and ns.Discovered(node) == false) and ART_UNDISCOVERED or ART
end

-- The boot on its own, for HandyNotes to draw while the ring is switched off.
local function BootIcon(node)
	local atlas = BootAtlas(node)
	local icon = bootCache[atlas]
	if not icon then
		icon = AtlasIcon(atlas) or ART_FALLBACK
		bootCache[atlas] = icon
	end
	return icon
end

-- What HandyNotes draws for a pin: the ring, or the boot on its own while the ring is switched off.
local function PinIcon(node)
	if db.ring then return ns.RingIcon(node) end
	return BootIcon(node)
end
ns.PinIcon = PinIcon

function ns.RingColor(node)
	local c = RING_COLOR[RingKey(node)]
	return c[1], c[2], c[3]
end

-- Flight masters don't get a lasting glow; ProfessionTrainers uses this for Artisan trainers.
function ns.Aura()
	return nil
end

-- The sharp art that goes inside the ring: the golden boot, or the grey one for a flight point the character hasn't
-- discovered yet. Without the ring HandyNotes already draws the boot, so the art stays empty. `settings` are the ones
-- the pin is shown with: the setup's previews pass their answers, which leave the ring on.
function ns.SetArt(texture, node, settings)
	if (settings or db).ring == false then
		texture:SetTexture(nil)
		return
	end
	local atlas = BootAtlas(node)
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
		texture:SetAtlas(atlas)
	else
		texture:SetTexture(ART_FALLBACK)
		texture:SetTexCoord(0, 1, 0, 1)
	end
end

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
-- Hiding flight masters for a moment
--
-- Flight masters who stand close together, like the Alliance and Horde ones in Booty Bay, cover each other and the NPCs
-- themselves on the map. Left-clicking one hides it and the flight masters stacked with it (ns.PinStack) on that map,
-- the world map or the minimap, for a few seconds, so what's under them can be seen. Meanwhile each one slowly fades back
-- in where it stands (ns.ShowGhost). This has nothing to do with hiding a flight master with right-click, which lasts.
-- HandyNotes only passes clicks on to plugins on the world map, so Pins.lua does it for our minimap pins.

local HIDE_TIME = 10
-- [node] = true while its icon is hidden on that map
local hiddenForNow = { minimap = {}, worldmap = {} }

local function Redraw(where)
	if not HandyNotes:IsEnabled() then return end
	if where == "minimap" then
		HandyNotes:UpdateMinimapPlugin(PLUGIN)
	else
		HandyNotes:UpdateWorldMapPlugin(PLUGIN)
	end
end

local function HideForNow(pin, node, uiMapID, coord)
	local where = pin:GetParent() == Minimap and "minimap" or "worldmap"
	ns.OnLeave(pin)
	local stack = ns.PinStack(pin, node, uiMapID, coord)
	local ghosts = {}
	for i, entry in ipairs(stack) do
		hiddenForNow[where][entry.node] = true
		ghosts[i] = ns.ShowGhost(entry, where == "minimap", HIDE_TIME)
	end
	Redraw(where)
	C_Timer.After(HIDE_TIME, function()
		for i, entry in ipairs(stack) do
			hiddenForNow[where][entry.node] = nil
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

local function ClassNames(classes)
	local names = {}
	for class in pairs(classes) do
		local name = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]
		names[#names + 1] = name or (class:sub(1, 1) .. class:sub(2):lower())
	end
	table.sort(names)
	return table.concat(names, ", ")
end

-- The flight points the flight master flies to, for the faction that flies with it (for flight masters of both
-- factions: the character's faction).
local function Destinations(node)
	local point = node.taxi and ns.flightPoints[node.taxi]
	local list = {}
	if not (point and point.flights) then return list end
	local side = (node.side == "A" or node.side == "H") and node.side or playerSide
	for _, id in ipairs(point.flights) do
		local to = ns.flightPoints[id]
		if to and (not side or not to.side or to.side == "N" or to.side == side) then
			list[#list + 1] = id
		end
	end
	return list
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
	local point = node.taxi and ns.flightPoints[node.taxi]
	if point then
		GameTooltip:AddLine(point.name, 0.9, 0.9, 0.9)
	end
	GameTooltip:AddLine(SideText(node.side))
	if node.classes then
		GameTooltip:AddLine(L.CLASS_ONLY:format(ClassNames(node.classes)), 1, 0.5, 0.25)
	end
	local discovered = ns.Discovered(node)
	if discovered == true then
		GameTooltip:AddLine(L.KNOWN, 0.25, 1, 0.25)
	elseif discovered == false then
		GameTooltip:AddLine(L.NOT_KNOWN, 0.6, 0.6, 0.6)
	elseif ns.DiscoveryPending(node) then
		GameTooltip:AddLine(L.PENDING, 0.6, 0.6, 0.6, true)
	end
	if node.inside then
		GameTooltip:AddLine(L.INSIDE:format(node.inside), 0.9, 0.9, 0.9)
	end

	local destinations = Destinations(node)
	if #destinations > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L.FLIES_TO, 1, 0.82, 0)
		for _, id in ipairs(destinations) do
			-- Flight points the character hasn't discovered yet are grey.
			if PointDiscovered(id) == false then
				GameTooltip:AddLine(ns.flightPoints[id].name, 0.5, 0.5, 0.5)
			else
				GameTooltip:AddLine(ns.flightPoints[id].name, 1, 1, 1)
			end
		end
	end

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
-- Right-click menu: a waypoint, or hide the pin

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

-- Left-click hides the icons here for a moment, on the world map and the minimap. Right-click only does something on
-- the world map.
function ns:OnClick(button, down, uiMapID, coord)
	if down then return end
	local node = FindNode(uiMapID, coord)
	if not node then return end
	if button == "LeftButton" then
		HideForNow(self, node, uiMapID, coord)
		return
	end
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
			neutral = { type = "toggle", order = 22, width = "full", name = L.NEUTRAL, desc = L.NEUTRAL_DESC },
			discovered = {
				type = "toggle", order = 23, width = "full", name = L.DISCOVERED,
				desc = function() return ns.KnowsDiscovered() and L.DISCOVERED_DESC or L.DISCOVERED_UNAVAILABLE end,
				disabled = function() return not ns.KnowsDiscovered() end,
			},
			otherClasses = { type = "toggle", order = 24, width = "full", name = L.OTHER_CLASSES, desc = L.OTHER_CLASSES_DESC },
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

ns.SETUP = {
	portrait = PORTRAIT,
	slash = "/flightmasters",
	noun = { one = "flight master", many = "flight masters", Many = "Flight masters" },
	-- Previews start at the flight master nearest to the character, or else in Stormwind City, Orgrimmar or Ratchet.
	hubs = { A = 1453, H = 1454, N = 1413 },
	view = function() return { neutral = true, discovered = true, otherClasses = true } end,
	settings = { "discovered", "otherClasses" },
	text = {
		FACTION_TEXT = "Most flight masters fly one faction. An icon's color shows which: blue for the Alliance, red for the Horde, gold for both.",
	},
	pages = {
		{
			type = "question", key = "discovered",
			-- Only when the game tells which flight points the character knows.
			skip = function() return not ns.KnowsDiscovered() end,
			-- The preview starts at the nearest flight point the character knows, so the answer shows on it.
			focus = function(node) return ns.Discovered(node) == true end,
			title = "Show the flight points you already know?",
			text = "A grey boot marks a flight point this character hasn't discovered yet. Hide the ones you know to see at a glance which are left.",
			yes = "Yes, show every flight master",
			no = "No, only the flight points I haven't discovered yet",
			summary = function(a) return "Flight points you know: " .. (a.discovered and "Shown" or "Hidden") end,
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
	self.db = LibStub("AceDB-3.0"):New("HandyNotes_FlightMastersDB", defaults, true)
	self.db.RegisterCallback(self, "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
	db = self.db.profile
	BuildLists()
	BuildNetworks()
end

function ns:OnPlayerChanged()
	UpdatePlayer()
	self:Refresh()
end

-- Talking to a flight master: its flight map shows which flight points this character knows.
function ns:OnTaxiMapOpened()
	if LearnFromFlightMap() then
		self:Refresh()
		NotifyOptions()
	end
end

function ns:OnEnable()
	UpdatePlayer()
	HandyNotes:RegisterPluginDB(PLUGIN, self, BuildOptions())
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnPlayerChanged")
	self:RegisterEvent("NEUTRAL_FACTION_SELECT_RESULT", "OnPlayerChanged")
	self:RegisterEvent("TAXIMAP_OPENED", "OnTaxiMapOpened")
	self:Refresh()
end

SLASH_HANDYNOTESFLIGHTMASTERS1 = "/flightmasters"
SLASH_HANDYNOTESFLIGHTMASTERS2 = "/hnflights"
SlashCmdList.HANDYNOTESFLIGHTMASTERS = function(message)
	if (message or ""):lower():match("^%s*setup%s*$") and ns.OpenSetup then
		ns.OpenSetup()
	else
		ns.OpenOptions()
	end
end
