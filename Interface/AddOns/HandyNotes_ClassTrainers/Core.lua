local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local PLUGIN = "ClassTrainers"
local TITLE = "Class Trainers"
ns.PLUGIN, ns.TITLE = PLUGIN, TITLE

local C_Map, C_Spell, C_Texture = C_Map, C_Spell, C_Texture
local GameTooltip, UIParent, Minimap = GameTooltip, UIParent, Minimap
local format, ipairs, pairs, type, floor = string.format, ipairs, pairs, type, math.floor

local L = {
	ABOUT = "Shows every class trainer in WoW Forever on your world map and minimap, including the trainers added for the new race and class combinations and the Skyborne.",
	DISPLAY = "Display",
	ICON_SCALE = "Icon scale",
	ICON_SCALE_DESC = "Size of the trainer icons.",
	ICON_ALPHA = "Icon opacity",
	ICON_ALPHA_DESC = "Opacity of the trainer icons.",
	RING = "Show the circle around the icons",
	RING_DESC = "The circle shows the trainer's class color. Turn it off to only show the class art in the middle.",
	MINIMAP = "Show on the minimap",
	CONTINENT = "Show on continent maps",
	CONTINENT_DESC = "Also show the trainers on the Kalimdor and Eastern Kingdoms maps. Works best together with \"Only my class\".",
	FILTERS = "Filters",
	MY_CLASS = "Only my class",
	MY_CLASS_DESC = "Only show the trainers for the class you are playing. Each of your characters sees its own class.",
	OTHER_FACTION = "Show the other faction's trainers",
	CLASSES = "Classes",
	CLASSES_LOCKED = "Turn off \"Only my class\" to pick classes.",
	SPECIAL = "Special trainers",
	PET = "Hunter pet trainers",
	DEMON = "Warlock demon trainers",
	PORTAL = "Mage portal trainers",
	RUN_SETUP = "Run setup again",
	RUN_SETUP_DESC = "Walk through the first-time setup again.",
	RESET = "Reset to defaults",
	BOTH_FACTIONS = "Alliance & Horde",
	WAYPOINT_HINT = "Right-click to set a waypoint.",
	WAYPOINT_SET = "Waypoint set to %s.",
	WAYPOINT_FAILED = "A waypoint can't be placed on this map.",
	HIDE_HINT = "Left-click to hide the icons here for %d seconds.",
	NOTE_PET = "Teaches your pet new abilities.",
	NOTE_DEMON = "Sells grimoires that teach your demons new abilities.",
	NOTE_PORTAL = "Teaches the mage Portal spells.",
}
ns.L = L

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local CLASS_TITLE = {
	WARRIOR = "Warrior Trainer", PALADIN = "Paladin Trainer", HUNTER = "Hunter Trainer",
	ROGUE = "Rogue Trainer", PRIEST = "Priest Trainer", SHAMAN = "Shaman Trainer",
	MAGE = "Mage Trainer", WARLOCK = "Warlock Trainer", DRUID = "Druid Trainer",
}
local KINDS = { "pet", "demon", "portal" }
local KIND_CLASS = { pet = "HUNTER", demon = "WARLOCK", portal = "MAGE" }
local KIND_NAME = { pet = L.PET, demon = L.DEMON, portal = L.PORTAL }
local KIND_TITLE = { pet = "Pet Trainer", demon = "Demon Trainer", portal = "Portal Trainer" }
local KIND_NOTE = { pet = L.NOTE_PET, demon = L.NOTE_DEMON, portal = L.NOTE_PORTAL }
-- Tame Beast, Summon Imp and Portal: Stormwind / Portal: Orgrimmar give the special trainers their art.
local KIND_SPELL = { pet = 1515, demon = 688, portal = { A = 10059, H = 11417 } }
local KIND_FALLBACK = {
	pet = "Interface\\Icons\\Ability_Hunter_BeastTaming",
	demon = "Interface\\Icons\\Spell_Shadow_SummonImp",
	portal = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
}
ns.CLASSES, ns.KINDS, ns.KIND_CLASS, ns.KIND_NAME, ns.KIND_NOTE = CLASSES, KINDS, KIND_CLASS, KIND_NAME, KIND_NOTE

local defaults = {
	profile = {
		icon_scale = 1.5,
		icon_alpha = 1.0,
		ring = true,
		minimap = true,
		continent = false,
		myClassOnly = false,
		otherFaction = false,
		pet = true,
		demon = true,
		portal = true,
		classes = { ["*"] = true },
	},
	global = {
		setupDone = false,
	},
}

local db
local playerClass, playerSide

LibStub("AceAddon-3.0"):NewAddon(ns, ADDON_NAME, "AceEvent-3.0")

local function UpdatePlayer()
	playerClass = select(2, UnitClass("player"))
	local faction = UnitFactionGroup("player")
	playerSide = (faction == "Alliance" and "A") or (faction == "Horde" and "H") or nil
end

function ns.PlayerClass() return playerClass end
function ns.PlayerSide() return playerSide end

-- `settings` is the profile, or the setup screen's answers while they're being previewed.
function ns.IsVisible(node, settings)
	local s = settings or db
	local class = node.class
	if s.myClassOnly and playerClass then
		if class ~= playerClass then return false end
	elseif not s.classes[class] then
		return false
	end
	if node.kind and not s[node.kind] then return false end
	if node.side ~= "N" and playerSide and node.side ~= playerSide and not s.otherFaction then return false end
	return true
end
local IsVisible = ns.IsVisible

---------------------------------------------------------
-- Icons
--
-- Every pin is Forever's round class icon (the one the group finder uses: class coloured ring, dark rim).
-- Pins.lua then masks sharp, full size art into the ring: the class icon, or for pet, demon and portal
-- trainers the spell they're known for. With the ring switched off (the "ring" setting), that art fills the whole
-- pin instead.

local function AtlasIcon(atlas)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	local file = info and (info.file or info.filename)
	if file then
		return {
			icon = file,
			tCoordLeft = info.leftTexCoord, tCoordRight = info.rightTexCoord,
			tCoordTop = info.topTexCoord, tCoordBottom = info.bottomTexCoord,
		}
	end
end

local CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles"

local function CircleIcon(class)
	local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
	if c then
		return { icon = CIRCLES, tCoordLeft = c[1], tCoordRight = c[2], tCoordTop = c[3], tCoordBottom = c[4] }
	end
end

local ringCache = {}

function ns.RingIcon(class)
	local icon = ringCache[class]
	if not icon then
		icon = AtlasIcon("groupfinder-icon-class-" .. class:lower()) or CircleIcon(class)
			or AtlasIcon("classicon-" .. class:lower()) or "Interface\\Icons\\INV_Misc_QuestionMark"
		ringCache[class] = icon
	end
	return icon
end

-- Puts an icon from ns.RingIcon on a texture, the way HandyNotes does.
function ns.SetIcon(texture, icon)
	if type(icon) == "table" then
		texture:SetTexture(icon.icon)
		texture:SetTexCoord(icon.tCoordLeft or 0, icon.tCoordRight or 1, icon.tCoordTop or 0, icon.tCoordBottom or 1)
	else
		texture:SetTexture(icon)
		texture:SetTexCoord(0, 1, 0, 1)
	end
end

local function KindSpell(node)
	local spell = KIND_SPELL[node.kind]
	if type(spell) == "table" then spell = spell[node.side] or spell.A end
	return spell
end

-- The sharp art that goes inside the ring.
function ns.SetArt(texture, node)
	if node.kind then
		local file = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(KindSpell(node))
		texture:SetTexture(file or KIND_FALLBACK[node.kind])
		texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		return
	end
	local atlas = "classicon-" .. node.class:lower()
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
		texture:SetAtlas(atlas)
	else
		local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[node.class]
		texture:SetTexture(CIRCLES)
		if c then texture:SetTexCoord(c[1], c[2], c[3], c[4]) end
	end
end

-- Without the ring, Pins.lua puts the art over the whole pin, round. HandyNotes then gets the art on its own,
-- which is what shows if the art can't be put on the pin.
function ns.RoundArt(_, settings)
	return (settings or db).ring == false
end

local plainIcons = {}

local function PlainIcon(node)
	local key = node.kind and (node.kind .. (node.side or "")) or node.class
	local icon = plainIcons[key]
	if not icon then
		if node.kind then
			local file = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(KindSpell(node))
			icon = { icon = file or KIND_FALLBACK[node.kind], tCoordLeft = 0.08, tCoordRight = 0.92, tCoordTop = 0.08, tCoordBottom = 0.92 }
		else
			icon = AtlasIcon("classicon-" .. node.class:lower()) or CircleIcon(node.class) or ns.RingIcon(node.class)
		end
		plainIcons[key] = icon
	end
	return icon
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
-- only passes clicks on to plugins on the world map, so Pins.lua does it for our minimap pins.

local HIDE_TIME = 10
local hidden = { minimap = {}, worldmap = {} }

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
		hidden[where][trainer.node] = true
		ghosts[i] = ns.ShowGhost(trainer, where == "minimap", HIDE_TIME)
	end
	Redraw(where)
	C_Timer.After(HIDE_TIME, function()
		for i, trainer in ipairs(stack) do
			hidden[where][trainer.node] = nil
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
	elseif not list and db.continent then
		list = ContinentList(uiMapID)
	end
	if not list then return noop end

	local i, scale, alpha, ring = 0, db.icon_scale, db.icon_alpha, db.ring
	local hiddenHere = minimap and hidden.minimap or hidden.worldmap
	return function()
		while true do
			i = i + 1
			local entry = list[i]
			if not entry then return nil end
			local node = entry.node
			if IsVisible(node) and not hiddenHere[node] then
				return entry.coord, entry.mapID, ring and ns.RingIcon(node.class) or PlainIcon(node), scale, alpha
			end
		end
	end
end

local function ClassColor(class)
	local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
	local c = colors and colors[class]
	if c then return c.r, c.g, c.b end
	return 1, 0.82, 0
end
ns.ClassColor = ClassColor

local function ClassName(class)
	return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or CLASS_TITLE[class]:match("^(%S+)")
end
ns.ClassName = ClassName

function ns.ColoredClassName(class)
	local r, g, b = ClassColor(class)
	return format("|cff%02x%02x%02x%s|r", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5), ClassName(class))
end

local function SideText(side)
	if side == "A" then return FACTION_ALLIANCE or "Alliance", 0.25, 0.55, 1 end
	if side == "H" then return FACTION_HORDE or "Horde", 1, 0.25, 0.25 end
	return L.BOTH_FACTIONS, 1, 0.82, 0
end

local function FindNode(uiMapID, coord)
	local nodes = ns.points[uiMapID]
	return nodes and nodes[coord]
end
ns.FindNode = FindNode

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
	local r, g, b = ClassColor(node.class)
	GameTooltip:AddLine(node.title or KIND_TITLE[node.kind] or CLASS_TITLE[node.class], r, g, b)
	GameTooltip:AddLine(SideText(node.side))
	local note = node.note or KIND_NOTE[node.kind]
	if note then
		GameTooltip:AddLine(note, 1, 0.82, 0, true)
	end

	local x, y = HandyNotes:getXY(coord)
	local info = C_Map.GetMapInfo(uiMapID)
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine(info and info.name or "", format("%.1f, %.1f", x * 100, y * 100), 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
	local onMinimap = self:GetParent() == Minimap
	if not onMinimap or ns.minimapClicks then
		GameTooltip:AddLine(L.HIDE_HINT:format(HIDE_TIME), 0.5, 0.8, 1)
	end
	if not onMinimap then
		GameTooltip:AddLine(L.WAYPOINT_HINT, 0.5, 0.8, 1)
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

local function SetWaypoint(uiMapID, x, y, name)
	local tomtom = _G.TomTom
	if tomtom and tomtom.AddWaypoint then
		tomtom:AddWaypoint(uiMapID, x, y, { title = name, from = TITLE, persistent = nil, minimap = true, world = true })
		return
	end
	if UiMapPoint and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(uiMapID) then
		C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(uiMapID, x, y))
		if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
			C_SuperTrack.SetSuperTrackedUserWaypoint(true)
		end
		Print(L.WAYPOINT_SET:format(name))
	else
		Print(L.WAYPOINT_FAILED)
	end
end

function ns:OnClick(button, down, uiMapID, coord)
	if down then return end
	local node = FindNode(uiMapID, coord)
	if not node then return end
	if button == "LeftButton" then
		HideStack(self, node, uiMapID, coord)
	elseif button == "RightButton" and self:GetParent() ~= Minimap then
		local x, y = HandyNotes:getXY(coord)
		SetWaypoint(uiMapID, x, y, node.name)
	end
end

---------------------------------------------------------
-- Options

function ns:Refresh()
	self:SendMessage("HandyNotes_NotifyUpdate", PLUGIN)
end

local function NotifyOptions()
	local registry = LibStub("AceConfigRegistry-3.0", true)
	if registry then registry:NotifyChange("HandyNotes") end
end
ns.NotifyOptions = NotifyOptions

local function BuildOptions()
	local classArgs = {}
	for i, class in ipairs(CLASSES) do
		classArgs[class] = {
			type = "toggle",
			name = ns.ColoredClassName(class),
			order = i,
			width = "normal",
		}
	end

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
			minimap = { type = "toggle", order = 14, width = "full", name = L.MINIMAP },
			continent = { type = "toggle", order = 15, width = "full", name = L.CONTINENT, desc = L.CONTINENT_DESC },
			filterHeader = { type = "header", order = 20, name = L.FILTERS },
			myClassOnly = { type = "toggle", order = 21, width = "full", name = L.MY_CLASS, desc = L.MY_CLASS_DESC },
			otherFaction = { type = "toggle", order = 22, width = "full", name = L.OTHER_FACTION },
			classes = {
				type = "group", inline = true, order = 30, name = L.CLASSES, desc = L.CLASSES_LOCKED,
				disabled = function() return db.myClassOnly end,
				get = function(info) return db.classes[info[#info]] end,
				set = function(info, value)
					db.classes[info[#info]] = value
					ns:Refresh()
				end,
				args = classArgs,
			},
			special = {
				type = "group", inline = true, order = 40, name = L.SPECIAL,
				args = {
					pet = { type = "toggle", order = 1, name = L.PET },
					demon = { type = "toggle", order = 2, name = L.DEMON },
					portal = { type = "toggle", order = 3, name = L.PORTAL },
				},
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
-- Initialisation

function ns:OnProfileChanged()
	db = self.db.profile
	self:Refresh()
end

function ns:OnInitialize()
	self.db = LibStub("AceDB-3.0"):New("HandyNotes_ClassTrainersDB", defaults, true)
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

SLASH_HANDYNOTESCLASSTRAINERS1 = "/classtrainers"
SLASH_HANDYNOTESCLASSTRAINERS2 = "/ctrainers"
SlashCmdList.HANDYNOTESCLASSTRAINERS = function(message)
	if (message or ""):lower():match("^%s*setup%s*$") and ns.OpenSetup then
		ns.OpenSetup()
	else
		ns.OpenOptions()
	end
end
