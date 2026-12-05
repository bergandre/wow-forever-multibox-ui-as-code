local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local PLUGIN = "ProfessionTrainers"
local TITLE = "Profession Trainers"
ns.PLUGIN, ns.TITLE = PLUGIN, TITLE

local C_Map, C_Spell, C_Texture = C_Map, C_Spell, C_Texture
local GameTooltip, UIParent, Minimap = GameTooltip, UIParent, Minimap
local format, ipairs, pairs, type, next, floor, unpack = string.format, ipairs, pairs, type, next, math.floor, unpack

local L = {
	ABOUT = "Shows every profession trainer in WoW Forever on your world map and minimap, and the highest rank each one teaches. Artisan trainers stand out with a purple ring and glow.",
	DISPLAY = "Display",
	ICON_SCALE = "Icon scale",
	ICON_SCALE_DESC = "Size of the trainer icons. Artisan trainers are a little bigger.",
	ICON_ALPHA = "Icon opacity",
	ICON_ALPHA_DESC = "Opacity of the trainer icons.",
	RING = "Show the circle around the icons",
	RING_DESC = "The circle's color shows the highest rank a trainer teaches: grey Apprentice, green Journeyman, blue Expert, purple Artisan and orange for specializations. Turn it off to only show the profession; Artisan trainers keep their glow.",
	WORLD_MAP = "Show on the world map",
	MINIMAP = "Show on the minimap",
	CONTINENT = "Show on continent maps",
	CONTINENT_DESC = "Also show the trainers on the Kalimdor and Eastern Kingdoms maps.",
	FILTERS = "Filters",
	OTHER_FACTION = "Show the other faction's trainers",
	NEUTRAL = "Show trainers who train both factions",
	MINE = "Only my professions",
	MINE_DESC = "Each character only sees trainers for the professions and secondary skills it has learned. Until it has learned a profession, it sees all profession trainers; until it has learned a secondary skill, all Cooking, First Aid and Fishing trainers.",
	PRIMARY = "Professions",
	SECONDARY = "Secondary skills",
	TIERS = "Highest rank taught",
	TIERS_DESC = "Ring colours: grey Apprentice, green Journeyman, blue Expert, purple Artisan.",
	SPECS = "Specialization trainers",
	SPECS_SHORT = "Specializations",
	SPECS_DESC = "Trainers for Armorsmith, Weaponsmith, Gnomish and Goblin Engineering, and Dragonscale, Elemental and Tribal Leatherworking (orange ring).",
	UNKNOWN_TIER = "Not known yet",
	UNKNOWN_TIER_DESC = "Trainers new in WoW Forever whose highest rank isn't known yet (dark ring).",
	HIDDEN = "Hidden trainers",
	HIDDEN_DESC = "Right-click a trainer on the world map to hide it.",
	HIDDEN_COUNT = "Hidden trainers: %d",
	RESTORE = "Show hidden trainers again",
	RUN_SETUP = "Run setup again",
	RUN_SETUP_DESC = "Walk through the first-time setup again.",
	RESET = "Reset to defaults",
	BOTH_FACTIONS = "Alliance & Horde",
	UNKNOWN_SIDE = "Faction not known yet",
	HIGHEST = "Highest rank: %s",
	HIGHEST_UNKNOWN = "Highest rank: not known yet",
	SPECIALIZATION = "Specialization: %s",
	INSIDE = "Inside %s",
	HIDE_HINT = "Left-click to hide the icons here for %d seconds.",
	HINT = "Right-click for a waypoint, or to hide this trainer.",
	MENU_TOMTOM = "Add TomTom waypoint",
	MENU_PIN = "Set map pin",
	MENU_HIDE = "Hide this trainer",
	WAYPOINT_SET = "Waypoint set to %s.",
	WAYPOINT_FAILED = "A waypoint can't be placed on this map.",
	HIDDEN_ONE = "%s is hidden. Type /proftrainers to show hidden trainers again.",
	TIER = { "Apprentice", "Journeyman", "Expert", "Artisan" },
	PROFESSION = {
		ALCHEMY = "Alchemy", BLACKSMITHING = "Blacksmithing", ENCHANTING = "Enchanting", ENGINEERING = "Engineering",
		HERBALISM = "Herbalism", LEATHERWORKING = "Leatherworking", MINING = "Mining", SKINNING = "Skinning",
		TAILORING = "Tailoring", COOKING = "Cooking", FIRSTAID = "First Aid", FISHING = "Fishing",
	},
	SPEC = {
		ARMORSMITH = "Armorsmith", WEAPONSMITH = "Weaponsmith", SWORDSMITH = "Master Swordsmith",
		HAMMERSMITH = "Master Hammersmith", AXESMITH = "Master Axesmith", GNOMISH = "Gnomish Engineer",
		GOBLIN = "Goblin Engineer", DRAGONSCALE = "Dragonscale Leatherworking", ELEMENTAL = "Elemental Leatherworking",
		TRIBAL = "Tribal Leatherworking",
	},
}
ns.L = L

local PRIMARY = { "ALCHEMY", "BLACKSMITHING", "ENCHANTING", "ENGINEERING", "HERBALISM", "LEATHERWORKING", "MINING", "SKINNING", "TAILORING" }
local SECONDARY = { "COOKING", "FIRSTAID", "FISHING" }
local TIER_KEYS = { "apprentice", "journeyman", "expert", "artisan" }

-- Each profession's spell (for its name in the client's language) and icon (file IDs in the Forever client).
local PROFESSION_SPELL = {
	ALCHEMY = 2259, BLACKSMITHING = 2018, ENCHANTING = 7411, ENGINEERING = 4036, HERBALISM = 2366, LEATHERWORKING = 2108,
	MINING = 2575, SKINNING = 8613, TAILORING = 3908, COOKING = 2550, FIRSTAID = 3273, FISHING = 7620,
}
local PROFESSION_ART = {
	ALCHEMY = 136240, BLACKSMITHING = 136241, ENCHANTING = 136244, ENGINEERING = 136243, HERBALISM = 136065,
	LEATHERWORKING = 133611, MINING = 136248, SKINNING = 134366, TAILORING = 136249, COOKING = 133971,
	FIRSTAID = 135966, FISHING = 136245,
}
local SPEC_SPELL = {
	ARMORSMITH = 9788, WEAPONSMITH = 9787, SWORDSMITH = 17039, HAMMERSMITH = 17040, AXESMITH = 17041,
	GNOMISH = 20219, GOBLIN = 20222, DRAGONSCALE = 10656, ELEMENTAL = 10658, TRIBAL = 10660,
}
local SPEC_ART = {
	ARMORSMITH = 132739, WEAPONSMITH = 135326, SWORDSMITH = 135351, HAMMERSMITH = 133060, AXESMITH = 132396,
	GNOMISH = 132996, GOBLIN = 135826, DRAGONSCALE = 134305, ELEMENTAL = 135830, TRIBAL = 136069,
}
local ARTISAN_SCALE = 1.25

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
		mine = false,
		professions = { ["*"] = true },
		tiers = { apprentice = true, journeyman = true, expert = true, artisan = true, unknown = true },
		specs = true,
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

-- The professions this character has learned, from the game's profession list (skill line IDs).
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

-- The character's professions, in the options' order.
function ns.KnownProfessions()
	local list = {}
	for _, group in ipairs({ PRIMARY, SECONDARY }) do
		for _, prof in ipairs(group) do
			if known[prof] then list[#list + 1] = prof end
		end
	end
	return list
end

-- "Only my professions" shows the ones the character has learned. Until it has learned a profession it sees all
-- profession trainers (so it can find one), and the same goes for the secondary skills.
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

-- "artisan", "spec" or "unknown": what decides a trainer's ring and its filter.
local function Kind(node)
	if node.spec then return "spec" end
	return TIER_KEYS[node.tier] or "unknown"
end

-- Artisan trainers are a little bigger.
function ns.NodeScale(node)
	return Kind(node) == "artisan" and ARTISAN_SCALE or 1
end

-- Trainers whose faction isn't known yet count as neutral.
function ns.IsVisible(node, settings)
	local s = settings or db
	local side = node.side or "N"
	if side == "N" then
		if not s.neutral then return false end
	elseif playerSide and side ~= playerSide and not s.otherFaction then
		return false
	end
	if not ns.ShowsProfession(node.prof, s) then return false end
	local kind = Kind(node)
	if kind == "spec" then
		if not s.specs then return false end
	elseif not s.tiers[kind] then
		return false
	end
	return true
end

-- Pins hidden with right-click.
function ns.IsHidden(uiMapID, coord)
	return db.hidden[HiddenKey(uiMapID, coord)] and true or false
end
local IsVisible = ns.IsVisible

local function ProfessionName(prof)
	return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(PROFESSION_SPELL[prof])) or L.PROFESSION[prof]
end

local function SpecName(spec)
	return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(SPEC_SPELL[spec])) or L.SPEC[spec]
end

---------------------------------------------------------
-- Icons
--
-- Every pin is a round talent-node ring in the colour of the highest rank the trainer teaches, like item quality:
-- grey Apprentice, green Journeyman, blue Expert and purple Artisan (with a glow, and a little bigger). Orange
-- marks specialization trainers, dark the trainers whose rank isn't known yet. Pins.lua masks the profession's
-- icon into the ring's centre. With the ring switched off (the "ring" setting), the icon fills the whole pin
-- instead, and Artisan trainers keep their glow.

local RINGS = {
	apprentice = { atlas = "talents-node-circle-gray" },
	journeyman = { atlas = "talents-node-circle-green" },
	expert = { atlas = "talents-node-circle-gray", r = 0.2, g = 0.55, b = 1 },
	artisan = { atlas = "talents-node-circle-gray", r = 0.75, g = 0.3, b = 1 },
	spec = { atlas = "talents-node-circle-gray", r = 1, g = 0.55, b = 0.1 },
	unknown = { atlas = "talents-node-circle-locked" },
}
local RING_COLOR = {
	apprentice = { 0.85, 0.85, 0.85 }, journeyman = { 0.12, 1, 0 }, expert = { 0.2, 0.55, 1 },
	artisan = { 0.75, 0.3, 1 }, spec = { 1, 0.55, 0.1 }, unknown = { 0.6, 0.6, 0.6 },
}
local RING_FALLBACK = "Interface\\Minimap\\Tracking\\Profession"
ns.ART_SIZE = 0.74

local ringCache = {}

function ns.RingIcon(node)
	local key = Kind(node)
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
	local c = RING_COLOR[Kind(node)]
	return c[1], c[2], c[3]
end

-- Artisan trainers keep a purple glow.
function ns.Aura(node)
	if Kind(node) == "artisan" then
		local c = RING_COLOR.artisan
		return c[1], c[2], c[3]
	end
end

-- The sharp art that goes inside the ring. Icon art has a frame painted into its edge, so that is cut off.
local function ArtFile(node)
	return (node.spec and SPEC_ART[node.spec]) or PROFESSION_ART[node.prof]
end

function ns.SetArt(texture, node)
	texture:SetTexture(ArtFile(node))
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

-- The icon HandyNotes gets for a trainer, which Pins.lua then decorates.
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
-- Hiding trainers for a moment
--
-- Trainers that stand close together cover each other and the NPCs themselves on the map. Left-clicking one hides it
-- and the trainers stacked with it (ns.PinStack) on that map, the world map or the minimap, for a few seconds, so
-- what's under them can be seen. Meanwhile each one slowly fades back in where it stands (ns.ShowGhost). HandyNotes
-- only passes clicks on to plugins on the world map, so Pins.lua does it for our minimap pins. Hiding a trainer for
-- good with right-click (db.hidden) is separate from this.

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
	for i, trainer in ipairs(stack) do
		hiddenForNow[where][trainer.node] = true
		ghosts[i] = ns.ShowGhost(trainer, where == "minimap", HIDE_TIME)
	end
	Redraw(where)
	C_Timer.After(HIDE_TIME, function()
		for i, trainer in ipairs(stack) do
			hiddenForNow[where][trainer.node] = nil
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
				return entry.coord, entry.mapID, PinIcon(node), Kind(node) == "artisan" and scale * ARTISAN_SCALE or scale, alpha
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
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(ProfessionName(node.prof), 1, 1, 1)
	local r, g, b = ns.RingColor(node)
	if node.spec then
		GameTooltip:AddLine(L.SPECIALIZATION:format(SpecName(node.spec)), r, g, b)
	end
	if node.tier then
		local tr, tg, tb = unpack(RING_COLOR[TIER_KEYS[node.tier]])
		GameTooltip:AddLine(L.HIGHEST:format(L.TIER[node.tier]), tr, tg, tb)
	elseif not node.spec then
		GameTooltip:AddLine(L.HIGHEST_UNKNOWN, 0.6, 0.6, 0.6)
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

-- Left-click hides the trainer and the ones stacked with it for a moment, on the world map and the minimap. Right-click
-- only does something on the world map.
function ns:OnClick(button, down, uiMapID, coord)
	if down then return end
	local node = FindNode(uiMapID, coord)
	if not node then return end
	if button == "LeftButton" then
		HideStack(self, node, uiMapID, coord)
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

local function ProfessionToggles(list)
	local args = {}
	for i, prof in ipairs(list) do
		args[prof] = { type = "toggle", order = i, name = ProfessionName(prof), width = "normal" }
	end
	return args
end

local function TierToggles()
	local args = {}
	for i, key in ipairs(TIER_KEYS) do
		local c = RING_COLOR[key]
		args[key] = {
			type = "toggle", order = i, width = "normal",
			name = format("|cff%02x%02x%02x%s|r", floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5), L.TIER[i]),
		}
	end
	args.unknown = { type = "toggle", order = 5, width = "normal", name = L.UNKNOWN_TIER, desc = L.UNKNOWN_TIER_DESC }
	return args
end

local function GroupAccess(field)
	return function(info) return db[field][info[#info]] end, function(info, value)
		db[field][info[#info]] = value
		ns:Refresh()
	end
end

local function BuildOptions()
	local profGet, profSet = GroupAccess("professions")
	local tierGet, tierSet = GroupAccess("tiers")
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
			mine = { type = "toggle", order = 23, width = "full", name = L.MINE, desc = L.MINE_DESC },
			primary = {
				type = "group", inline = true, order = 30, name = L.PRIMARY,
				disabled = function() return db.mine end,
				get = profGet, set = profSet, args = ProfessionToggles(PRIMARY),
			},
			secondary = {
				type = "group", inline = true, order = 31, name = L.SECONDARY,
				disabled = function() return db.mine end,
				get = profGet, set = profSet, args = ProfessionToggles(SECONDARY),
			},
			tiers = {
				type = "group", inline = true, order = 32, name = L.TIERS, desc = L.TIERS_DESC,
				get = tierGet, set = tierSet, args = TierToggles(),
			},
			specs = { type = "toggle", order = 33, width = "full", name = L.SPECS, desc = L.SPECS_DESC },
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

local ALL_PROFESSIONS = {}
for _, group in ipairs({ PRIMARY, SECONDARY }) do
	for _, prof in ipairs(group) do ALL_PROFESSIONS[#ALL_PROFESSIONS + 1] = prof end
end
local ALL_TIERS = { "apprentice", "journeyman", "expert", "artisan", "unknown" }

local function AllOn(keys)
	local t = {}
	for _, key in ipairs(keys) do t[key] = true end
	return t
end

local function Names(list)
	local names = {}
	for _, prof in ipairs(list) do names[#names + 1] = ProfessionName(prof) end
	return table.concat(names, ", ")
end

-- What "Only my professions" shows this character: " (Blacksmithing, Mining, Cooking)". Secondary skills all show
-- until it has learned one, and every profession shows until it has learned one.
local function KnownText()
	local shown, all = {}, true
	for _, prof in ipairs(ALL_PROFESSIONS) do
		if ns.ShowsProfession(prof, { mine = true }) then shown[#shown + 1] = prof else all = false end
	end
	if all then return " (none learned yet, so all of them for now)" end
	return " (" .. Names(shown) .. ")"
end

local TIER_INDEX = { apprentice = 1, journeyman = 2, expert = 3, artisan = 4 }

local function TierName(key)
	return key == "unknown" and L.UNKNOWN_TIER or L.TIER[TIER_INDEX[key]]
end

local function ColorText(text, c)
	return format("|cff%02x%02x%02x%s|r", floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5), text)
end

-- The profession shown inside the rank examples: the character's first one, or Blacksmithing.
local function ExampleProfession()
	return ns.KnownProfessions()[1] or "BLACKSMITHING"
end

local function ProfessionChecks()
	local items = {}
	for _, prof in ipairs(ALL_PROFESSIONS) do
		items[#items + 1] = { key = prof, group = "professions", label = ProfessionName(prof), node = { prof = prof, tier = 1 } }
	end
	return items
end

local function RankChecks()
	local items = {}
	for i, key in ipairs(TIER_KEYS) do
		items[#items + 1] = { key = key, group = "tiers", label = ColorText(TierName(key), RING_COLOR[key]),
			node = function() return { prof = ExampleProfession(), tier = i } end }
	end
	items[#items + 1] = { key = "unknown", group = "tiers", label = ColorText(TierName("unknown"), RING_COLOR.unknown),
		node = function() return { prof = ExampleProfession() } end }
	items[#items + 1] = { key = "specs", label = ColorText(L.SPECS_SHORT, RING_COLOR.spec),
		node = { prof = "BLACKSMITHING", spec = "WEAPONSMITH" } }
	return items
end

-- "all", or the ones that are on.
local function Picked(group, keys, name)
	local names, all = {}, true
	for _, key in ipairs(keys) do
		if group[key] then names[#names + 1] = name(key) else all = false end
	end
	return all and "all" or table.concat(names, ", ")
end

ns.SETUP = {
	portrait = PROFESSION_ART.BLACKSMITHING,
	slash = "/proftrainers",
	noun = { one = "trainer", many = "trainers", Many = "Trainers" },
	-- Previews start at the trainer nearest to the character, or else in Stormwind City, Orgrimmar or on Zephras Isle.
	hubs = { A = 1453, H = 1454, N = 2521 },
	view = function()
		return { neutral = true, mine = false, specs = true, professions = AllOn(ALL_PROFESSIONS), tiers = AllOn(ALL_TIERS) }
	end,
	settings = { "mine", "specs" },
	tables = { professions = ALL_PROFESSIONS, tiers = ALL_TIERS },
	text = {
		ICONS_TEXT = "Pick a size and an opacity for the trainer icons. The preview shows them on your map; Artisan trainers are a little bigger.",
	},
	pages = {
		{
			type = "question", key = "mine",
			title = "Only show trainers for your professions?",
			text = "Each character then only sees trainers for the professions and secondary skills it has learned. One that hasn't learned any yet sees them all.",
			yes = function() return "Yes, only my professions" .. KnownText() end,
			no = "No, let me pick the professions",
			summary = function(a)
				if a.mine then return "Professions: only your own" .. KnownText() end
			end,
		},
		{
			type = "checks", key = "professions",
			title = "Which professions do you want to see?",
			text = "Trainers for the professions you tick show up on your maps.",
			items = ProfessionChecks(),
			empty = "Pick at least one profession.",
			skip = function(a) return a.mine end,
			summary = function(a) return "Professions: " .. Picked(a.professions, ALL_PROFESSIONS, ProfessionName) end,
		},
		{
			type = "checks", key = "ranks",
			title = "Which trainers do you want to see?",
			text = "The ring shows the highest rank a trainer teaches. Once you're past Journeyman, the Expert and Artisan trainers may be all you need.",
			items = RankChecks(),
			summary = function(a)
				local ranks = {}
				for _, key in ipairs(ALL_TIERS) do
					if a.tiers[key] then ranks[#ranks + 1] = TierName(key) end
				end
				if a.specs then ranks[#ranks + 1] = L.SPECS_SHORT end
				return "Ranks: " .. (#ranks == #ALL_TIERS + 1 and "all" or table.concat(ranks, ", "))
			end,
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
	self.db = LibStub("AceDB-3.0"):New("HandyNotes_ProfessionTrainersDB", defaults, true)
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

SLASH_HANDYNOTESPROFESSIONTRAINERS1 = "/proftrainers"
SLASH_HANDYNOTESPROFESSIONTRAINERS2 = "/professiontrainers"
SlashCmdList.HANDYNOTESPROFESSIONTRAINERS = function(message)
	if (message or ""):lower():match("^%s*setup%s*$") and ns.OpenSetup then
		ns.OpenSetup()
	else
		ns.OpenOptions()
	end
end
