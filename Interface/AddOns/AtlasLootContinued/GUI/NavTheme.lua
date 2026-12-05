-- ----------------------------------------------------------------------------
-- Atlas Nav themes
--
-- Atlas Nav has layouts and themes. A layout says where the parts of the main window are (GUI\Nav.lua: "nav", the
-- sidebar, and "foreverbronze", the layout of the game's own panels); a theme says how they are drawn, with the fields
-- below, and names the layout it is made for. Within a layout every theme has the same parts in the same places. The
-- settings, favourites and What's new windows are built on the same kit and follow the theme, not the layout. Nav.lua
-- reads the fields through its `TH` table; a theme file never touches the layout code.
--
-- A new theme is one file in GUI\Themes\ that calls GUI.NavTheme.Register(key, definition) and is listed in the TOCs. The
-- theme choice window shows a picture of it, Images\Nav\preview_<key>.tga (tools/images/make_nav_previews.py).
-- It only has to name what differs from the Atlas Nav look: every field it leaves out has the Atlas Nav value (BASE
-- below, and the colours in Nav.lua's C table).
--
-- The player picks the theme in the settings (AtlasLoot.db.GUI.nav.theme, or /al theme <key>). A theme applies when the
-- interface is loaded: the first window that is drawn fixes the theme of the session, so a change takes a reload.
--
-- Fields
--   name, description   shown in the settings
--   layout              "nav" (the default) or "foreverbronze": where the parts of the main window are
--   chrome              "custom" (the default: the window frame, panels and tabs are drawn by Nav.lua) or "blizzard" (the game's
--                       own frame templates, GUI\NavChrome.lua). Only the layout "foreverbronze" has it, and a theme that asks for
--                       it gets it on Forever (the player can choose either with /al chrome); a client without the
--                       templates draws the parts itself
--   font                "inter" (the Inter files shipped in Fonts\) or "game" (the client's own font)
--   accent, accentLocked   a theme can set its own accent colour; the one the player chose is then not used
--   maxRadius           no corner is rounder than this many pixels (a rounded box has radius 6 to 13 otherwise)
--   frame               rings drawn around the outside of every window, from the inside out: { { width, { r, g, b, a } }, ... }
--   rail                "icon" (a line icon on a rounded tile) or "slot" (a game icon in a framed square)
--   railIcons           for "slot": the texture of each module (the part of the module's addon name after the underscore),
--                       and of "favourites" and "settings"
--   expander            "chevron" or "plusminus" (the game's + and - boxes) on the instance rows of the tree
--   plates              the group names of the tree (Dungeons, Raids) as plates, in the mixed case they are written in
--   stripes             every second loot row has a lighter background
--   itemIcons           "round" (a rounded icon) or "slot" (a square icon in a frame in the item quality's colour)
--   closeButton         "plain", "red" (a red square with a gold edge) or "game" (the client's own close button)
--   selScale            how much stronger than Atlas Nav the tint of a selected row is
--   selOutline, selBar  a selected row has an outline in the accent colour / a bar on its left
--   pressedSelect       a selected button is pressed in (dark, with gold text) instead of filled with the accent colour
--   colors              any of the colours of Nav.lua's C table: { r, g, b, a }
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local GUI = AtlasLoot.GUI
local AL = AtlasLoot.Locales

-- lua
local type, pairs, ipairs, setmetatable, tostring = type, pairs, ipairs, setmetatable, tostring

-- the default theme: the look of the game's own panels on Forever, the look Atlas Nav has always had on the other clients
local Theme = { themes = {}, order = {}, default = AtlasLoot.IS_FOREVER and "foreverbronze" or "nav" }
GUI.NavTheme = Theme

local BASE = {
	layout = "nav",
	chrome = "custom",
	font = "inter",
	accentLocked = false,
	maxRadius = nil,
	frame = nil,
	rail = "icon",
	railIcons = nil,
	expander = "chevron",
	plates = false,
	stripes = false,
	itemIcons = "round",
	closeButton = "plain",
	selScale = 1,
	selOutline = false,
	selBar = true,
	pressedSelect = false,
	colors = nil,
}
Theme.BASE = BASE
local META = { __index = BASE }

function Theme.Register(key, def)
	if type(key) ~= "string" or type(def) ~= "table" then return false end
	def.key = key
	def.name = def.name or key
	setmetatable(def, META)
	if not Theme.themes[key] then Theme.order[#Theme.order + 1] = key end
	Theme.themes[key] = def
	return true
end

local function NavDB()
	local db = AtlasLoot.db and AtlasLoot.db.GUI
	return db and db.nav
end

-- the key of the theme the player chose; a key that is not registered (a theme file that is gone) is the default
function Theme.GetKey()
	local nav = NavDB()
	local key = nav and nav.theme
	if key and Theme.themes[key] then return key end
	return Theme.default
end

function Theme.Get(key)
	return Theme.themes[key or Theme.GetKey()] or Theme.themes[Theme.default]
end

-- { { key =, name = }, ... } in the order the themes were registered
function Theme.List()
	local list = {}
	for i = 1, #Theme.order do
		local def = Theme.themes[Theme.order[i]]
		list[#list + 1] = { key = def.key, name = def.name, description = def.description }
	end
	return list
end

-- The classic window is offered next to the themes in the settings and in the theme choice window: it is not a theme (it
-- is not drawn by Nav.lua at all) but a look the player can pick. Theme.Looks() lists the themes and then the classic
-- window; its key is Theme.LEGACY, and Nav.GetLook / Nav.SetLook (Nav.lua) work with these keys.
Theme.LEGACY = "legacy"

function Theme.Looks()
	local list = Theme.List()
	list[#list + 1] = {
		key = Theme.LEGACY, legacy = true, name = AL["Classic window"],
		description = AL["The original AtlasLoot window and settings window, as before Atlas Nav."],
	}
	return list
end

-- Stores the player's choice. Returns false for a key that is not a theme.
function Theme.SetKey(key)
	local def = Theme.themes[key]
	local nav = NavDB()
	if not def or not nav then return false end
	nav.theme = key
	return true
end

-- The theme of this session. The first call with a database fixes it and copies its colours into `colors` (the C table
-- of Nav.lua) in place, so every reference to one of its entries sees them; later calls only return it. Before the
-- database exists nothing is fixed and the default theme is returned, so an early call cannot decide the session.
function Theme.Active(colors)
	if Theme.active then return Theme.active end
	if not NavDB() then return Theme.themes[Theme.default] or BASE end
	local def = Theme.Get()
	Theme.active = def
	local own = def.colors
	if own and colors then
		for name, value in pairs(own) do
			local target = colors[name]
			if not target then
				target = {}
				colors[name] = target
			end
			target[1], target[2], target[3] = value[1], value[2], value[3]
			target[4] = value[4] or 1
		end
	end
	return def
end
