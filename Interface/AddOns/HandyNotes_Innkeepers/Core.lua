local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local PLUGIN = "Innkeepers"
local TITLE = "Innkeepers"
ns.PLUGIN, ns.TITLE = PLUGIN, TITLE

local C_Map, C_Texture = C_Map, C_Texture
local GameTooltip, UIParent, Minimap = GameTooltip, UIParent, Minimap
local format, ipairs, pairs, type, next = string.format, ipairs, pairs, type, next

local L = {
	ABOUT = "Shows every innkeeper in WoW Forever on your world map and minimap, with the town and inn they look after.",
	DISPLAY = "Display",
	ICON_SCALE = "Icon scale",
	ICON_SCALE_DESC = "Size of the innkeeper icons.",
	ICON_ALPHA = "Icon opacity",
	ICON_ALPHA_DESC = "Opacity of the innkeeper icons.",
	RING = "Show the circle around the icons",
	RING_DESC = "The circle's color shows the faction: blue for the Alliance, red for the Horde, gold for neutral towns. Turn it off to only show the Hearthstone.",
	WORLD_MAP = "Show on the world map",
	MINIMAP = "Show on the minimap",
	CONTINENT = "Show on continent maps",
	CONTINENT_DESC = "Also show the innkeepers on the Kalimdor and Eastern Kingdoms maps.",
	FILTERS = "Filters",
	OTHER_FACTION = "Show the other faction's innkeepers",
	NEUTRAL = "Show innkeepers in neutral towns",
	NEUTRAL_DESC = "Innkeepers who serve both factions, like the ones in Booty Bay, Gadgetzan, Ratchet and Everlook.",
	HIDDEN = "Hidden innkeepers",
	HIDDEN_DESC = "Right-click an innkeeper on the world map to hide it.",
	HIDDEN_COUNT = "Hidden innkeepers: %d",
	RESTORE = "Show hidden innkeepers again",
	RUN_SETUP = "Run setup again",
	RUN_SETUP_DESC = "Walk through the first-time setup again.",
	RESET = "Reset to defaults",
	NEUTRAL_SIDE = "Neutral",
	UNKNOWN_SIDE = "Faction not known yet",
	INN_IN_TOWN = "%s, %s",
	INSIDE = "Inside %s",
	HINT = "Right-click for a waypoint, or to hide this innkeeper.",
	HIDE_HINT = "Left-click to hide the icons here for %d seconds.",
	MENU_TOMTOM = "Add TomTom waypoint",
	MENU_PIN = "Set map pin",
	MENU_HIDE = "Hide this innkeeper",
	WAYPOINT_SET = "Waypoint set to %s.",
	WAYPOINT_FAILED = "A waypoint can't be placed on this map.",
	HIDDEN_ONE = "%s is hidden. Type /innkeepers to show hidden innkeepers again.",
}
ns.L = L

-- The art in the middle of every pin: the Hearthstone (file ID in the Forever client).
local ART = 134414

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

local function HiddenKey(uiMapID, coord)
	return uiMapID .. ":" .. coord
end

-- Innkeepers whose faction isn't known yet count as neutral.
function ns.IsVisible(node, settings)
	local s = settings or db
	local side = node.side or "N"
	if side == "N" then
		if not s.neutral then return false end
	elseif playerSide and side ~= playerSide and not s.otherFaction then
		return false
	end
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
-- neutral towns, dark when the faction isn't known). Pins.lua then masks the Hearthstone into its centre.
-- With the ring switched off (the "ring" setting), the Hearthstone fills the whole pin instead.

local RINGS = {
	A = { atlas = "talents-node-circle-gray", r = 0.35, g = 0.62, b = 1 },
	H = { atlas = "talents-node-circle-red" },
	N = { atlas = "talents-node-circle-yellow" },
	U = { atlas = "talents-node-circle-locked" },
}
local RING_COLOR = { A = { 0.35, 0.62, 1 }, H = { 1, 0.25, 0.25 }, N = { 1, 0.82, 0 }, U = { 0.6, 0.6, 0.6 } }
local RING_FALLBACK = "Interface\\Minimap\\Tracking\\Innkeeper"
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

-- Innkeepers don't get a lasting glow; ProfessionTrainers uses this for Artisan trainers.
function ns.Aura()
	return nil
end

-- The sharp art that goes inside the ring. Icon art has a frame painted into its edge, so that is cut off.
function ns.SetArt(texture)
	texture:SetTexture(ART)
	texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

-- Without the ring, Pins.lua puts the art over the whole pin, round. HandyNotes then gets the art on its own,
-- square, which is what shows if the art can't be put on the pin.
function ns.RoundArt(_, settings)
	return (settings or db).ring == false
end

local PLAIN_ICON = { icon = ART, tCoordLeft = 0.08, tCoordRight = 0.92, tCoordTop = 0.08, tCoordBottom = 0.92 }

local function PlainIcon()
	return PLAIN_ICON
end

-- The icon HandyNotes gets for an innkeeper. Pins.lua's fading copies (ns.ShowGhost) show it too.
function ns.PinIcon(node)
	if db.ring then return ns.RingIcon(node) end
	return PlainIcon(node)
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
-- Hiding innkeepers for a moment
--
-- An innkeeper's icon can cover the NPC, and innkeepers who stand close together cover each other. Left-clicking one
-- hides it and the innkeepers stacked with it (ns.PinStack) on that map, the world map or the minimap, for a few
-- seconds, so what's under them can be seen. Meanwhile each one slowly fades back in where it stands (ns.ShowGhost).
-- HandyNotes only passes clicks on to plugins on the world map, so Pins.lua does it for our minimap pins.
-- This is apart from hiding an innkeeper with right-click (db.hidden), which lasts until it's shown again.

local HIDE_TIME = 10
local hiddenNow = { minimap = {}, worldmap = {} }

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
	for i, innkeeper in ipairs(stack) do
		hiddenNow[where][innkeeper.node] = true
		ghosts[i] = ns.ShowGhost(innkeeper, where == "minimap", HIDE_TIME)
	end
	Redraw(where)
	C_Timer.After(HIDE_TIME, function()
		for i, innkeeper in ipairs(stack) do
			hiddenNow[where][innkeeper.node] = nil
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
	local hiddenHere = minimap and hiddenNow.minimap or hiddenNow.worldmap
	return function()
		while true do
			i = i + 1
			local entry = list[i]
			if not entry then return nil end
			local node = entry.node
			if IsVisible(node, db) and not db.hidden[HiddenKey(entry.mapID, entry.coord)] and not hiddenHere[node] then
				return entry.coord, entry.mapID, ns.PinIcon(node), scale, alpha
			end
		end
	end
end

local function SideText(side)
	if side == "A" then return FACTION_ALLIANCE or "Alliance", 0.25, 0.55, 1 end
	if side == "H" then return FACTION_HORDE or "Horde", 1, 0.25, 0.25 end
	if side == "N" then return L.NEUTRAL_SIDE, 1, 0.82, 0 end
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
	if node.inn and node.town then
		GameTooltip:AddLine(L.INN_IN_TOWN:format(node.inn, node.town), 1, 0.82, 0)
	elseif node.inn or node.town then
		GameTooltip:AddLine(node.inn or node.town, 1, 0.82, 0)
	end
	GameTooltip:AddLine(SideText(node.side))
	if node.inside then
		GameTooltip:AddLine(L.INSIDE:format(node.inside), 0.9, 0.9, 0.9)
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

function ns:OnClick(button, down, uiMapID, coord)
	if down then return end
	local node = FindNode(uiMapID, coord)
	if not node then return end
	if button == "LeftButton" then
		HideStack(self, node, uiMapID, coord)
		return
	end
	-- Right-click is for the world map: on the minimap it does nothing, as before Pins.lua passed minimap clicks on.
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
	portrait = ART,
	slash = "/innkeepers",
	noun = { one = "innkeeper", many = "innkeepers", Many = "Innkeepers" },
	-- Previews start at the innkeeper nearest to the character, or else in Goldshire, Razor Hill or Booty Bay.
	hubs = { A = 1429, H = 1411, N = 1434 },
	view = function() return { neutral = true } end,
	text = {
		FACTION_TEXT = "Most inns serve one faction. An icon's color shows which: blue for the Alliance, red for the Horde, gold for neutral towns.",
	},
	pages = {
		{
			type = "question", key = "neutral", afterFaction = true,
			-- The preview starts at the neutral inn nearest to the character, so the answer shows on it.
			focus = function(node) return node.side == "N" end,
			title = "Show innkeepers in neutral towns?",
			text = "Neutral towns like Booty Bay, Gadgetzan, Ratchet and Everlook have inns for both factions.",
			yes = "Yes, show the neutral towns' innkeepers",
			no = "No, only my faction's innkeepers",
			summary = function(a) return "Neutral towns: " .. (a.neutral and "Yes" or "No") end,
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
	self.db = LibStub("AceDB-3.0"):New("HandyNotes_InnkeepersDB", defaults, true)
	self.db.RegisterCallback(self, "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
	db = self.db.profile
	BuildLists()
end

function ns:OnPlayerChanged()
	UpdatePlayer()
	self:Refresh()
end

function ns:OnEnable()
	UpdatePlayer()
	HandyNotes:RegisterPluginDB(PLUGIN, self, BuildOptions())
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnPlayerChanged")
	self:RegisterEvent("NEUTRAL_FACTION_SELECT_RESULT", "OnPlayerChanged")
	self:Refresh()
end

SLASH_HANDYNOTESINNKEEPERS1 = "/innkeepers"
SLASH_HANDYNOTESINNKEEPERS2 = "/hninnkeepers"
SlashCmdList.HANDYNOTESINNKEEPERS = function(message)
	if (message or ""):lower():match("^%s*setup%s*$") and ns.OpenSetup then
		ns.OpenSetup()
	else
		ns.OpenOptions()
	end
end
