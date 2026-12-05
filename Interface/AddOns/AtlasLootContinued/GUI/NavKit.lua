-- ----------------------------------------------------------------------------
-- "Atlas Nav", the foundation: what every part of the window and every other Atlas Nav window is built from.
--
-- The look (the sizes G, the colours C, the theme TH), the layouts (LAYOUT, LAYOUTS, ApplyLayout), the small building
-- blocks (Solid, Label, Icon, Panel, Box, Switch, ScrollBar, the drop-down list, ...) and the hook that restyles them when
-- the accent colour changes (OnStyle). Nothing here knows the main window: GUI/Nav.lua builds the window from it, and the
-- settings, favourites, What's new and theme choice windows build theirs from the public part, Nav.Kit (at the end).
--
-- This file creates the Nav table (GUI.Nav). What GUI/Nav.lua needs besides that is handed over in GUI.NavCore at the end;
-- state that changes after loading lives in a table (G.WIDTH, G.HEIGHT, Nav.chrome), never in a local, because a local
-- cannot be shared between files.
--
-- Rounded corners: WoW has no rounded rectangles, so a rounded box is nine textures (four corner pieces cut from
-- Images\Nav\corner16/32.tga, four edges, a centre). See Panel and Box below.
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local GUI = AtlasLoot.GUI
local AL = AtlasLoot.Locales

-- lua
local type, pairs, ipairs, unpack, pcall, tostring, tonumber = type, pairs, ipairs, unpack, pcall, tostring, tonumber
local floor, mmax, mmin = math.floor, math.max, math.min
local sformat, sgsub, slower, sfind, supper = string.format, string.gsub, string.lower, string.find, string.upper

-- WoW
local CreateFrame = CreateFrame


local Nav = { active = false, dirty = true }
GUI.Nav = Nav

local Theme = GUI.NavTheme -- GUI\NavTheme.lua, loaded before this file
local Chrome = GUI.NavChrome -- GUI\NavChrome.lua, loaded before this file: the game's own window frames

-- Where the window frame, the panels and the tabs come from: "blizzard" (the game's own templates, NavChrome.lua) or
-- "custom" (drawn here). Decided once, when the main window is built (Nav.lua, BuildWindow), which sets it; the layout reads it.
-- Every part that has a "blizzard" form also has a "custom" one it falls back to.
Nav.chrome = "custom"

-- ----------------------------------------------------------------------------
-- Look
-- ----------------------------------------------------------------------------
local WIDTH, HEIGHT = 920, 600
local RAIL_W = 56
local HEADER_H = 40
local CONTROLS_H = 96 -- title and subtitle; the list moves up into the lower part (see List:SetLift)
-- Everything that depends on the layout: where the tree, the main area and the loot list are, and how big a loot row
-- is. The values here are the layout "nav" (a sidebar: rail, tree, main area). A theme can name another layout (see
-- NavTheme.lua), and ApplyLayout sets the values of that one before anything is built. The layout decides where things
-- are, the theme how they look.
local G = {
	-- the size of the window; the layout can make it bigger (ApplyLayout, ChromeGeometry), so it is read from here
	WIDTH = WIDTH, HEIGHT = HEIGHT,
	TREE_X = RAIL_W, TREE_TOP = 1, TREE_BOTTOM = 1, TREE_W = 232,
	SEARCH_X = 10, SEARCH_Y = -12, SEARCH_W = 212, SEARCH_H = 30, SCROLL_Y = -52, TREE_VIEW_H = HEIGHT - 56 - 8,
	MAIN_X = RAIL_W + 232, -- 288, the main area is 632 wide
	CONTENT_X = RAIL_W + 232 + 36, -- the loot list is 560 wide, like the legacy content frame
	LIST_Y = HEADER_H + CONTROLS_H + 8, -- 144
	CONTENT_Y = HEADER_H + CONTROLS_H + 8 - 30, -- the legacy content frame starts with a 30 pixel top bar
	LIST_W = 560, LIST_H = 450, LIFT = 36,
	ROW_H = 38, ROW_PITCH = 40,
	ICON = 30, ICON_X = 5, SLOT_PAD = 3, SLOT_BORDER = 1,
	NAME_X = 46, NAME_GAP = 8, NAME_SIZE = 13, EXTRA_SIZE = 11,
	TITLE_X = RAIL_W + 232 + 36, TITLE_Y = HEADER_H + 10, TITLE_W = 560, TITLE_SIZE = 22,
	TAB = 38, TAB_W = 38, TAB_GAP = 6, TAB_TOP = 62, TAB_BOTTOM = 12, TAB_LIFT = 0,
	-- the header bar (breadcrumb, version, close) and the close button in it
	BAR_X = RAIL_W + 232, BAR_Y = 1, BAR_W = WIDTH - RAIL_W - 232 - 1, BAR_H = HEADER_H - 1,
	CRUMB_LEFT = 20, CRUMB_RIGHT = -200, CRUMB_TITLE = false, MODULE_ONLY = false,
	CLOSE_H = 26, CLOSE_X = -10, VERSION_X = -132, -- the version text, from the right edge of the bar
	TREE_BOX = false, TIP_LEFT = false,
}
local CAT_H, INST_H, BOSS_H = 26, 30, 28 -- instance and boss rows are 28 and 26 pixels high with 2 pixels between them
local HIT_H = 42 -- a search result with a second line (an item or a boss and where it is)

local WHITE = "Interface\\Buttons\\WHITE8X8"
local ICON_PATH = "Interface\\AddOns\\AtlasLootContinued\\Images\\Nav\\"

local C = {
	bg      = { 0.071, 0.078, 0.102, 1 },
	rail    = { 0.047, 0.055, 0.071, 1 },
	panel   = { 0.059, 0.067, 0.086, 1 },
	line    = { 0.118, 0.133, 0.165, 1 },
	field   = { 0.094, 0.106, 0.133, 1 },
	guide   = { 0.137, 0.157, 0.192, 1 }, -- the line down the left of the boss rows
	edge    = { 0.165, 0.184, 0.227, 1 },
	text    = { 0.867, 0.886, 0.918, 1 },
	muted   = { 0.486, 0.522, 0.580, 1 },
	dim     = { 0.365, 0.396, 0.447, 1 },
	ink     = { 0.043, 0.063, 0.125, 1 }, -- text on an accent coloured surface
	-- The rest are what a theme can change without Atlas Nav looking different when it does not (see NavTheme.lua).
	title     = { 0.867, 0.886, 0.918, 1 }, -- the page title
	inst      = { 0.486, 0.522, 0.580, 1 }, -- an instance row of the tree, and the open one
	instOpen  = { 0.867, 0.886, 0.918, 1 },
	plate     = { 0.094, 0.106, 0.133, 1 }, -- group names of the tree as plates (themes with `plates`)
	plateEdge = { 0.165, 0.184, 0.227, 1 },
	slot      = { 0.094, 0.106, 0.133, 1 }, -- a framed icon (themes with the "slot" rail or item icons)
	slotEdge  = { 0.165, 0.184, 0.227, 1 },
	stripe    = { 1, 1, 1, 0.03 },          -- every second loot row (themes with `stripes`)
	hover     = { 1, 1, 1, 0.05 },          -- the background of a row or button under the mouse
	fieldHover = { 0.13, 0.145, 0.18, 1 },  -- a field or button under the mouse
	tip       = { 0.098, 0.110, 0.141, 1 }, -- tooltips and dropdown lists
	closeFill = { 0.094, 0.106, 0.133, 1 }, -- the close button (themes with the red one)
	closeEdge = { 0.165, 0.184, 0.227, 1 },
	closeText = { 0.486, 0.522, 0.580, 1 },
	titlebar  = { 0.047, 0.055, 0.071, 1 }, -- the title bar and the header of the main area (layout "foreverbronze")
	btnDown   = { 0.094, 0.106, 0.133, 1 }, -- a selected button that is pressed in (themes with `pressedSelect`)
	selTop    = { 0.094, 0.106, 0.133, 1 }, -- the selected row of the tree, top and bottom of its gradient (themes with `selOutline`)
	selBottom = { 0.094, 0.106, 0.133, 1 },
	newTag    = { 0.302, 0.820, 1.000, 1 }, -- the "NEW" on the "Upgrades for you" row of the tree (Forever only); cyan blue in every theme
}
local DEFAULT_ACCENT = { r = 0.357, g = 0.553, b = 0.937 }

-- The look of the session's theme. TH.font, TH.rail and so on are the fields of NavTheme.lua; the colours are in C.
local TH = setmetatable({}, { __index = function(_, key) return Theme.Active(C)[key] end })

-- the rail icon of a module, by the part of its addon name after the underscore
local MODULE_ICON = {
	DungeonsAndRaids = "castle",
	Collections = "grid",
	Crafting = "hammer",
	Factions = "shield",
	PvP = "swords",
	BiS = "trophy",
	Upgrades = "star",
}

local function DB()
	return AtlasLoot.db and AtlasLoot.db.GUI
end

local function Accent()
	local theme = Theme.Active(C)
	local a
	if theme.accentLocked then
		a = theme.accent
	else
		local db = DB()
		a = db and db.nav and db.nav.accent
	end
	a = a or DEFAULT_ACCENT
	return a.r or DEFAULT_ACCENT.r, a.g or DEFAULT_ACCENT.g, a.b or DEFAULT_ACCENT.b
end

-- the alpha of the tint of a selected row: `base` in Atlas Nav, stronger in themes that ask for it
local function SelAlpha(base)
	return mmin(base * TH.selScale, 1)
end

-- The fill and the text colour of a selected button: the accent colour with dark text, or (themes with pressedSelect) a
-- dark pressed-in fill with the title colour.
local function SelButton()
	if TH.pressedSelect then
		return C.btnDown[1], C.btnDown[2], C.btnDown[3], C.title
	end
	local r, g, b = Accent()
	return r, g, b, C.ink
end

-- A vertical colour gradient on a texture, `top` and `bottom` being { r, g, b }. The clients take it in two ways
-- (SetGradient with colour objects, or with the numbers), and one that takes neither gets the colour in the middle.
local function SetVerticalGradient(texture, top, bottom)
	texture:SetColorTexture(1, 1, 1, 1)
	local done = false
	if _G.CreateColor then
		done = pcall(function()
			texture:SetGradient("VERTICAL", _G.CreateColor(bottom[1], bottom[2], bottom[3], 1), _G.CreateColor(top[1], top[2], top[3], 1))
		end)
	end
	if not done then
		done = pcall(function()
			texture:SetGradient("VERTICAL", bottom[1], bottom[2], bottom[3], top[1], top[2], top[3])
		end)
	end
	if not done then
		texture:SetColorTexture((top[1] + bottom[1]) / 2, (top[2] + bottom[2]) / 2, (top[3] + bottom[3]) / 2, 1)
	end
end

-- ----------------------------------------------------------------------------
-- Layout
-- ----------------------------------------------------------------------------
-- "nav": rail on the left, tree, main area (the values of G above). "foreverbronze": the layout of the game's own
-- panels: a title bar with a portrait medallion, the module tabs on the right edge outside the frame, the tree and the
-- main area as two panels, a header strip with the page title and the difficulty drop-down. The layout is fixed with the
-- theme of the session, before the first window part is built.
-- LAYOUT is the layout in use. LAYOUTS has what each layout changes: `geometry` (values of G that differ from the
-- defaults above, which are the layout "nav") and, registered once the builders exist (see the end of the builders), the
-- functions that build the parts only that layout has: Rail(frame), Controls(frame), Before(frame, built) and
-- After(frame, built) for the decorations, AfterRail(nav, module) after the rail is refreshed and AfterSubtitle(nav) after
-- the subtitle is set. The code that is the same for
-- every layout never asks which one it is: it reads G and calls these.
local LAYOUT = {}
local LAYOUTS = {
	nav = { geometry = {} },
	foreverbronze = { geometry = {
		-- the tree panel: 8 pixels in, below the title bar, 224 wide; the search field starts below the medallion, which
		-- hangs over the top left corner of the panel
		TREE_X = 8, TREE_TOP = 44, TREE_BOTTOM = 8, TREE_W = 224, TREE_BOX = true,
		SEARCH_X = 8, SEARCH_Y = -18, SEARCH_W = 208, SEARCH_H = 28, SCROLL_Y = -56, TREE_VIEW_H = HEIGHT - 44 - 8 - 56 - 6,
		-- the main panel, its header strip and the loot list inside it
		MAIN_X = 240, MAIN_W = 672, MAIN_TOP = 44, MAIN_RIGHT = 8, MAIN_BOTTOM = 8, HEAD_H = 50,
		LIST_Y = 100, CONTENT_X = 248, CONTENT_Y = 70, LIST_W = 646, LIST_H = 488, LIFT = 0,
		-- loot rows of one line (the default row size "compact"): the name, and from EXTRA_X on its type (or recipe) line;
		-- half the height of two lines. The player can choose the rows of two lines instead, see `tallRows` below.
		ROW_H = 28, ROW_PITCH = 28, ONE_LINE = true, EXTRA_X = 300,
		-- the quality coloured frame of a loot icon sits right against the art: 1 pixel in the compact rows, so it stays
		-- thin next to a 22 pixel icon (the rows of two lines have 2 pixels, see `tallRows`)
		ICON = 22, ICON_X = 6, SLOT_PAD = 1, SLOT_BORDER = 1,
		NAME_X = 38, NAME_GAP = 10, NAME_SIZE = 14, EXTRA_SIZE = 12,
		TITLE_X = 256, TITLE_Y = 55, TITLE_W = 340, TITLE_SIZE = 20,
		-- the tabs: 52 x 56 pixels at the right edge, flat against the frame with the outer corners cut; the open one is
		-- marked by its gold border and the glow inside it, no tab moves
		TAB = 56, TAB_W = 52, TAB_GAP = 4, TAB_TOP = 0, TAB_BOTTOM = 0, TAB_LIFT = 0, TIP_LEFT = true,
		-- the title bar across the window right of the medallion, with the name of the module centred in it
		BAR_X = 34, BAR_Y = 1, BAR_W = WIDTH - 35, BAR_H = 33,
		CRUMB_LEFT = 240, CRUMB_RIGHT = -240, CRUMB_TITLE = true, MODULE_ONLY = true,
		CLOSE_H = 24, CLOSE_X = -6,
	},
	-- the values of G for the loot rows of two lines (the row size "normal"), which replace the compact ones
	tallRows = { ROW_H = 54, ROW_PITCH = 54, ONE_LINE = false, ICON = 40, SLOT_PAD = 2, SLOT_BORDER = 2, NAME_X = 58, NAME_GAP = 12 } },
}

-- The layout "foreverbronze" with the game's own frames (CHROME "blizzard"): the same parts in the same order, but the
-- panels start where the game's frame templates start theirs, below the title bar and the portrait (which no longer hangs
-- over the tree), so the window is that much taller and the loot list keeps its size. The title bar is the frame's own;
-- the bar of ours that holds the info button, the game version logo and the close button lies in the strip below it. The tabs are the game's: 2 pixels between them, their size is read
-- from the first one (CreateRailButton).
local CHROME_TOP = 60
-- The game's window frame has frames of its own in the title bar (the title, the close button: level 510 on Forever, where a
-- new frame of the window has level 2) that lie above the frames that Nav.lua adds to the window at their default level.
-- What has to be seen in the title bar (the info button, the game version logo) is raised above them by this many levels.
local CHROME_RAISE = 600

local function ChromeGeometry()
	local shift = CHROME_TOP - G.TREE_TOP -- 16
	G.HEIGHT = G.HEIGHT + shift
	G.TREE_TOP, G.MAIN_TOP = CHROME_TOP, CHROME_TOP
	G.SEARCH_Y, G.SCROLL_Y = -10, -48
	G.TREE_VIEW_H = G.HEIGHT - CHROME_TOP - G.TREE_BOTTOM - 48 - 6
	G.LIST_Y, G.CONTENT_Y, G.TITLE_Y = G.LIST_Y + shift, G.CONTENT_Y + shift, G.TITLE_Y + shift
	-- the bar of the info button and the game version logo lies in the title bar (20 pixels high, right of the portrait), with
	-- room at its right end for the window frame's own close button in the corner; ours is only a spacer there
	G.BAR_X, G.BAR_Y, G.BAR_W, G.BAR_H = 60, 1, G.WIDTH - 64, 20
	G.CLOSE_H, G.CLOSE_X = 20, -6
	G.VERSION_X = -66 -- the version number: left of the info button, which is left of the corner (the logo hangs below it)
	G.TAB_GAP, G.TAB_TOP = 2, 0
end

-- The tree of the layout "foreverbronze" is this much wider than the geometry below says, and the window with it: the
-- level range after a dungeon name (shown by the setting "Show level range if available") fits. The main area keeps its size.
local TREE_WIDER = 20

local function ApplyLayout()
	if LAYOUT.name then return end
	local name = TH.layout == "foreverbronze" and "foreverbronze" or "nav"
	local spec = LAYOUTS[name]
	LAYOUT.name = name
	for key, value in pairs(spec.geometry) do G[key] = value end
	if name == "foreverbronze" then
		G.WIDTH = G.WIDTH + TREE_WIDER
		G.TREE_W, G.SEARCH_W = G.TREE_W + TREE_WIDER, G.SEARCH_W + TREE_WIDER
		G.MAIN_X, G.CONTENT_X, G.TITLE_X, G.BAR_W = G.MAIN_X + TREE_WIDER, G.CONTENT_X + TREE_WIDER, G.TITLE_X + TREE_WIDER, G.BAR_W + TREE_WIDER
		if Nav.chrome == "blizzard" then ChromeGeometry() end
	end
	if spec.tallRows then
		local db = DB()
		local nav = db and db.nav
		if nav and nav.rowSize == "normal" then
			for key, value in pairs(spec.tallRows) do G[key] = value end
		end
	end
	for _, key in ipairs({ "Rail", "Controls", "Before", "After", "AfterRail", "AfterSubtitle" }) do LAYOUT[key] = spec[key] end
end

-- ----------------------------------------------------------------------------
-- Small building blocks
-- ----------------------------------------------------------------------------
local function Solid(parent, layer, c, alpha, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
	t:SetColorTexture(c[1], c[2], c[3], alpha or c[4] or 1)
	return t
end

-- The windows are set in Inter, like the drafts, instead of the game's Friz Quadrata: three weights shipped in the
-- addon (Fonts\Inter-*.ttf, cut down by tools/images/make_nav_fonts.py). Inter has no Chinese or Korean letters, so
-- those clients keep the game's font, and so does any client where a font file cannot be loaded (a file added while
-- the game runs is only found after a restart).
local FONT_DIR = "Interface\\AddOns\\AtlasLootContinued\\Fonts\\Inter-"
local FONT_FILES = { regular = "Regular", medium = "Medium", semibold = "SemiBold" }
local NO_INTER = { zhCN = true, zhTW = true, koKR = true }
local fontPaths = {}

local function FontPath(weight)
	local path = fontPaths[weight]
	if path then return path end
	path = _G.STANDARD_TEXT_FONT
	local locale = _G.GetLocale and _G.GetLocale()
	if TH.font ~= "game" and FONT_FILES[weight] and not NO_INTER[locale] then
		local probe = _G.UIParent:CreateFontString(nil, "OVERLAY")
		local file = FONT_DIR..FONT_FILES[weight]..".ttf"
		local ok = probe:SetFont(file, 12, "")
		if ok == nil then ok = probe:GetFont() ~= nil end
		if ok then path = file end
	end
	if Theme.active then fontPaths[weight] = path end -- before the session's theme is fixed the font is not final
	return path
end

-- weight: "regular", "medium" (the default for text) or "semibold" (titles and the small capitals labels)
local function SetFont(fs, size, weight, flags)
	if not weight then weight = (size >= 14 or size <= 10) and "semibold" or "medium" end
	fs:SetFont(FontPath(weight), size, flags or "")
end

local function Label(parent, size, c, justify, weight)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	SetFont(fs, size, weight)
	fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
	fs:SetJustifyH(justify or "LEFT")
	if fs.SetWordWrap then fs:SetWordWrap(false) end
	return fs
end

-- Icon textures. The game scales a texture without smoothing it first, so an icon is sharpest when the texture has as
-- many pixels as the icon is shown at on the screen, and that depends on the screen and the UI scale. Every icon file
-- exists in four sizes (tools/images/make_nav_icons.py, which has the same table and rules): ICON_NATIVE (its size in UI
-- units) times 1, 1.5, 2 and 3. SetIcon picks the one closest to the pixel scale of the texture's window, and shows only
-- the corner of the (power of two) file that holds the icon. flip = true mirrors it left to right.
local ICON_NATIVE = {
	castle = 20, grid = 20, hammer = 20, shield = 20, swords = 20, trophy = 20, star = 20, gear = 20, dot = 20,
	chevron_right = 12, chevron_down = 12, close = 12,
	search = 14, info = 14, check = 14, map = 14, plus = 14, minus = 14, pan = 14, rotate = 14, reset = 14,
}
local ICON_VARIANTS = { { "", 1 }, { "_x15", 1.5 }, { "_x2", 2 }, { "_x3", 3 } }
local iconRegistry = setmetatable({}, { __mode = "k" }) -- texture -> { name, flip }, for RefreshIcons

-- screen pixels per UI unit where the texture is drawn
local function PixelScale(texture)
	local physical = _G.GetPhysicalScreenSize and select(2, _G.GetPhysicalScreenSize())
	local height = _G.GetScreenHeight and _G.GetScreenHeight()
	if not physical or not height or height <= 0 then return 1 end
	local parent = texture.GetParent and texture:GetParent()
	local scale = parent and parent.GetEffectiveScale and parent:GetEffectiveScale()
	local ui = _G.UIParent.GetEffectiveScale and _G.UIParent:GetEffectiveScale()
	if not scale or not ui or ui <= 0 then return 1 end
	return physical / height * scale / ui
end

local function SetIcon(texture, name, flip)
	iconRegistry[texture] = { name, flip }
	local native = ICON_NATIVE[name]
	if not native then
		texture:SetTexture(ICON_PATH..name)
		texture:SetTexCoord(0, 1, 0, 1)
		return
	end
	local scale = PixelScale(texture)
	local best, bestDistance = ICON_VARIANTS[1], nil
	for i = 1, #ICON_VARIANTS do
		local distance = math.abs(math.log(ICON_VARIANTS[i][2] / scale))
		if not bestDistance or distance < bestDistance then
			best, bestDistance = ICON_VARIANTS[i], distance
		end
	end
	local pixels = floor(native * best[2] + 0.5)
	local file = 16
	while file < pixels do file = file * 2 end
	local part = pixels / file
	texture:SetTexture(ICON_PATH..name..best[1])
	if flip then
		texture:SetTexCoord(part, 0, 0, part)
	else
		texture:SetTexCoord(0, part, 0, part)
	end
end

-- picks the sizes again, after a window's scale changed
local function RefreshIcons()
	for texture, icon in pairs(iconRegistry) do
		SetIcon(texture, icon[1], icon[2])
	end
end

local function Icon(parent, name, size, c)
	local t = parent:CreateTexture(nil, "ARTWORK")
	SetIcon(t, name)
	t:SetSize(size, size)
	if c then t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
	return t
end

-- A rounded rectangle without a border: nine textures. `o` has
--   r        corner radius (the corner pieces are cut from a 16 or 32 pixel texture)
--   anchor   the region it covers (default: the host)
--   inset    pixels to stay inside the anchor on every side
--   corners  { tl, tr, bl, br } = true for the corners that are rounded (default: all)
--   layer, sub  draw layer and sub layer of the textures
local CORNER_FLIPS = { tl = { 0, 1, 0, 1 }, tr = { 1, 0, 0, 1 }, bl = { 0, 1, 1, 0 }, br = { 1, 0, 1, 0 } }
local ALL_CORNERS = { tl = true, tr = true, bl = true, br = true }

-- the corner radius a box really gets: themes can limit how round a corner is
local function Radius(r)
	local limit = TH.maxRadius
	if limit and r > limit then return limit end
	return r
end

local function Panel(host, o)
	local r = Radius(o.r or 6)
	local anchor = o.anchor or host
	local i = o.inset or 0
	local layer, sub = o.layer or "BACKGROUND", o.sub or 0
	local corners = o.corners or ALL_CORNERS
	local panel = { pieces = {}, solid = {} }
	local cornerTexture = ICON_PATH..(r <= 8 and "corner16" or "corner32")

	local function Piece(solid)
		local t = host:CreateTexture(nil, layer, nil, sub)
		panel.pieces[#panel.pieces + 1] = t
		panel.solid[#panel.pieces] = solid
		return t
	end
	local function Rect(p1, rel1, x1, y1, p2, rel2, x2, y2)
		local t = Piece(true)
		t:SetPoint(p1, anchor, rel1, x1, y1)
		t:SetPoint(p2, anchor, rel2, x2, y2)
	end
	local function Corner(key, point, x, y)
		local rounded = corners[key]
		local t = Piece(not rounded)
		t:SetSize(r, r)
		t:SetPoint(point, anchor, point, x, y)
		if rounded then
			t:SetTexture(cornerTexture)
			t:SetTexCoord(CORNER_FLIPS[key][1], CORNER_FLIPS[key][2], CORNER_FLIPS[key][3], CORNER_FLIPS[key][4])
		end
	end
	Rect("TOPLEFT", "TOPLEFT", i + r, -(i + r), "BOTTOMRIGHT", "BOTTOMRIGHT", -(i + r), i + r) -- centre
	Rect("TOPLEFT", "TOPLEFT", i + r, -i, "BOTTOMRIGHT", "TOPRIGHT", -(i + r), -(i + r)) -- top
	Rect("TOPLEFT", "BOTTOMLEFT", i + r, i + r, "BOTTOMRIGHT", "BOTTOMRIGHT", -(i + r), i) -- bottom
	Rect("TOPLEFT", "TOPLEFT", i, -(i + r), "BOTTOMRIGHT", "BOTTOMLEFT", i + r, i + r) -- left
	Rect("TOPLEFT", "TOPRIGHT", -(i + r), -(i + r), "BOTTOMRIGHT", "BOTTOMRIGHT", -i, i + r) -- right
	Corner("tl", "TOPLEFT", i, -i)
	Corner("tr", "TOPRIGHT", -i, -i)
	Corner("bl", "BOTTOMLEFT", i, i)
	Corner("br", "BOTTOMRIGHT", -i, i)

	function panel:SetColor(red, green, blue, alpha)
		for n = 1, #self.pieces do
			if self.solid[n] then
				self.pieces[n]:SetColorTexture(red, green, blue, alpha or 1)
			else
				self.pieces[n]:SetVertexColor(red, green, blue, alpha or 1)
			end
		end
	end
	function panel:Show()
		for n = 1, #self.pieces do self.pieces[n]:Show() end
	end
	function panel:Hide()
		for n = 1, #self.pieces do self.pieces[n]:Hide() end
	end
	return panel
end

-- A rounded rectangle with a one pixel border: an edge coloured panel with a fill coloured panel one pixel inside.
-- Use an opaque fill when there is an edge; a see-through fill would show the edge colour through it.
local function Box(host, o)
	local box = {}
	local r = Radius(o.r or 6)
	local inset = o.inset or 0
	if o.edge then
		box.edge = Panel(host, { r = r, anchor = o.anchor, inset = inset, layer = o.layer, sub = (o.sub or 0) - 1, corners = o.corners })
		box.edge:SetColor(o.edge[1], o.edge[2], o.edge[3], o.edge[4] or 1)
	end
	local border = o.edge and (o.border or 1) or 0
	box.fill = Panel(host, {
		r = o.edge and mmax(r - border, 1) or r, anchor = o.anchor, inset = inset + border,
		layer = o.layer, sub = o.sub or 0, corners = o.corners,
	})
	box.fill:SetColor(o.fill[1], o.fill[2], o.fill[3], o.fill[4] or 1)
	function box:SetFill(red, green, blue, alpha) self.fill:SetColor(red, green, blue, alpha) end
	function box:SetEdge(red, green, blue, alpha)
		if self.edge then self.edge:SetColor(red, green, blue, alpha) end
	end
	function box:Show()
		if self.edge then self.edge:Show() end
		self.fill:Show()
	end
	function box:Hide()
		if self.edge then self.edge:Hide() end
		self.fill:Hide()
	end
	return box
end

-- The rounded box behind a whole window: its fill and one pixel border, and, in themes that have a frame, the rings
-- of the frame. The rings are drawn outside the window's rectangle, so a frame takes no room from the layout.
local function WindowBox(host, o)
	o = o or {}
	local rings = TH.frame -- first: this also fixes the session's theme, whose colours the next line reads
	local box = Box(host, { r = 10, fill = C.bg, edge = C.edge, sub = o.sub or -7 })
	if rings then
		local textures = {}
		local inner = 0
		for i = 1, #rings do
			local width, color = rings[i][1], rings[i][2]
			local outer = inner + width
			-- the four strips of a ring; the top and bottom ones also cover the corners
			local strips = {
				{ "TOPLEFT", "TOPLEFT", -outer, outer, "BOTTOMRIGHT", "TOPRIGHT", outer, inner },
				{ "TOPLEFT", "BOTTOMLEFT", -outer, -inner, "BOTTOMRIGHT", "BOTTOMRIGHT", outer, -outer },
				{ "TOPLEFT", "TOPLEFT", -outer, inner, "BOTTOMRIGHT", "BOTTOMLEFT", -inner, -inner },
				{ "TOPLEFT", "TOPRIGHT", inner, inner, "BOTTOMRIGHT", "BOTTOMRIGHT", outer, -inner },
			}
			for n = 1, #strips do
				local s = strips[n]
				local t = host:CreateTexture(nil, "BACKGROUND", nil, -8)
				t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
				t:SetPoint(s[1], host, s[2], s[3], s[4])
				t:SetPoint(s[5], host, s[6], s[7], s[8])
				textures[#textures + 1] = t
			end
			inner = outer
		end
		local showBox, hideBox = box.Show, box.Hide
		function box:Show()
			showBox(self)
			for i = 1, #textures do textures[i]:Show() end
		end
		function box:Hide()
			hideBox(self)
			for i = 1, #textures do textures[i]:Hide() end
		end
	end
	return box
end

-- The close button of a window: Atlas Nav draws only the X; a theme can have a red square behind it ("red") or use the
-- client's own close button ("game": UIPanelCloseButton, which is the red and gold one in the Forever client). `icon` is
-- the X of ours.
local function SkinClose(close, icon)
	if TH.closeButton == "game" then
		-- the game's button sits on top of ours, which only keeps the place and the click
		local game = CreateFrame("Button", nil, close, "UIPanelCloseButton")
		game:SetSize(32, 32)
		game:SetPoint("CENTER", close, "CENTER", 0, 0)
		game:SetFrameLevel(close:GetFrameLevel() + 2)
		game:SetScript("OnClick", function()
			local click = close:GetScript("OnClick")
			if click then click(close) end
		end)
		icon:Hide()
		close.game = game
		return
	end
	if TH.closeButton ~= "red" then return end
	close.skin = Box(close, { r = 4, fill = C.closeFill, edge = C.closeEdge, sub = -1 })
	icon:SetVertexColor(C.closeText[1], C.closeText[2], C.closeText[3], 1)
end

-- The close button of a window: the X on a rounded highlight (what SkinClose makes of it in a theme). `o.height` and `o.x`
-- place it at the right of `parent` (default 26 and -10). `onClick` runs when it is pressed.
local function CloseButton(parent, onClick, o)
	local close = CreateFrame("Button", nil, parent)
	close:SetSize(26, o and o.height or 26)
	close:SetPoint("RIGHT", parent, "RIGHT", o and o.x or -10, 0)
	close.hl = Panel(close, { r = 6 })
	close.hl:SetColor(1, 1, 1, 0.08)
	close.hl:Hide()
	close.icon = Icon(close, "close", 12, C.muted)
	close.icon:SetPoint("CENTER", close, "CENTER", 0, 0)
	if o and o.placeholder then
		-- the window frame has its own close button; this one only keeps the place that the things beside it are anchored to
		close.icon:Hide()
		close:EnableMouse(false)
		close.placeholder = true
		return close
	end
	SkinClose(close, close.icon)
	close:SetScript("OnEnter", function(self) self.hl:Show() end)
	close:SetScript("OnLeave", function(self) self.hl:Hide() end)
	close:SetScript("OnClick", onClick)
	return close
end

-- The header of a window: a bar across the top with a line under it, the title on the left and the close button on the
-- right, which hides the window. `o.height` is the height with the line, `o.title` the title. With `o.drag` the bar moves
-- the window (it has to be movable), and `o.onMoved` runs after a move. Returns the bar, with .title and .close.
local function WindowHeader(frame, o)
	local head = CreateFrame("Frame", nil, frame)
	head:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
	head:SetHeight(o.height - 1)
	if o.drag then
		head:EnableMouse(true)
		head:SetScript("OnMouseDown", function() frame:StartMoving() end)
		head:SetScript("OnMouseUp", function()
			frame:StopMovingOrSizing()
			if o.onMoved then o.onMoved() end
		end)
	end
	local line = Solid(head, "BORDER", C.line)
	line:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
	line:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
	line:SetHeight(1)
	head.title = Label(head, 14, C.title)
	head.title:SetPoint("LEFT", head, "LEFT", 20, 0)
	head.title:SetText(o.title or "")
	head.close = CloseButton(head, function() frame:Hide() end)
	return head
end

-- A plain button of a size; the caller decides how it looks.
local function Button(parent, w, h)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	return b
end

-- A button that looks like an input field: a rounded box in the field colours that lights up under the mouse. `radius`
-- is 8 unless given. The box is b.box.
local function Field(parent, w, h, radius)
	local b = Button(parent, w, h)
	b.box = Box(b, { r = radius or 8, fill = C.field, edge = C.edge })
	b:SetScript("OnEnter", function(self) self.box:SetFill(C.fieldHover[1], C.fieldHover[2], C.fieldHover[3], 1) end)
	b:SetScript("OnLeave", function(self) self.box:SetFill(C.field[1], C.field[2], C.field[3], 1) end)
	return b
end

-- A switch: a pill with a knob, accent coloured while on. `clickable` makes it a button of its own (the caller sets its
-- OnClick); otherwise it is a plain frame in a row that takes the click. :SetOn(on, dimmed) shows a state, .on is the last.
local function Switch(parent, clickable)
	local switch = CreateFrame(clickable and "Button" or "Frame", nil, parent)
	switch:SetSize(34, 19)
	switch.track = Panel(switch, { r = 9, sub = 0 })
	switch.knob = CreateFrame("Frame", nil, switch)
	switch.knob:SetSize(15, 15)
	Panel(switch.knob, { r = 7, sub = 1 }):SetColor(1, 1, 1, 1)
	function switch:SetOn(on, dimmed)
		on = on and true or false
		self.on = on
		if on then
			local r, g, b = Accent()
			self.track:SetColor(r, g, b, dimmed and 0.4 or 1)
		else
			self.track:SetColor(C.edge[1], C.edge[2], C.edge[3], 1)
		end
		self.knob:ClearAllPoints()
		self.knob:SetPoint(on and "RIGHT" or "LEFT", self, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
	end
	switch:SetOn(false)
	return switch
end

-- A scroll bar for a scroll frame: a thin track along its right edge with a thumb on it that can be dragged. `getRange()`
-- is how far the content can scroll (0 or less: no bar). The window's own mouse wheel code calls :Update() after it has
-- scrolled, and whenever the range or the content changed. The bar is one frame on top of the scroll frame (bar.frame),
-- so it is not hidden by the rows; bar:Hide() hides it (:Update() shows it again when there is something to scroll).
local function ScrollBar(parent, scroll, getRange)
	local bar = {}
	bar.frame = CreateFrame("Frame", nil, parent)
	bar.frame:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
	bar.frame:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)
	bar.frame:SetWidth(8)
	bar.track = bar.frame:CreateTexture(nil, "ARTWORK")
	bar.track:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
	bar.track:SetWidth(2)
	bar.track:SetPoint("TOPRIGHT", bar.frame, "TOPRIGHT", -2, 0)
	bar.track:SetPoint("BOTTOMRIGHT", bar.frame, "BOTTOMRIGHT", -2, 0)
	bar.thumb = CreateFrame("Button", nil, bar.frame)
	bar.thumb:SetSize(6, 30)
	bar.thumbBox = Panel(bar.thumb, { r = 3 })
	bar.thumbBox:SetColor(C.edge[1] + 0.08, C.edge[2] + 0.08, C.edge[3] + 0.08, 1)
	function bar:Update()
		local range = getRange()
		if range <= 0 then
			self.frame:Hide()
			return
		end
		local viewH = scroll:GetHeight()
		local h = mmax(30, viewH * viewH / (viewH + range))
		local pos = mmin(1, scroll:GetVerticalScroll() / range) * (viewH - h)
		self.thumb:SetHeight(h)
		self.thumb:ClearAllPoints()
		self.thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, -pos)
		self.frame:Show()
		self.range, self.thumbHeight = range, h
	end
	function bar:Hide() self.frame:Hide() end
	bar.thumb:SetScript("OnMouseDown", function(thumb)
		local _, y = _G.GetCursorPosition()
		bar.dragY, bar.dragScroll = y / thumb:GetEffectiveScale(), scroll:GetVerticalScroll()
	end)
	bar.thumb:SetScript("OnMouseUp", function() bar.dragY = nil end)
	bar.thumb:SetScript("OnUpdate", function(thumb)
		if not bar.dragY then return end
		local _, y = _G.GetCursorPosition()
		local travel = scroll:GetHeight() - (bar.thumbHeight or 30)
		if travel <= 0 then return end
		local value = bar.dragScroll + (bar.dragY - y / thumb:GetEffectiveScale()) * (bar.range or 0) / travel
		scroll:SetVerticalScroll(mmax(0, mmin(bar.range or 0, value)))
		bar:Update()
	end)
	return bar
end

-- rounds the corners of a texture (an item icon) with a mask; older clients without masks keep square icons
-- With a size, the mask is that many pixels square and centred on the texture, so it also crops the texture's edge.
local function MaskTexture(host, texture, size)
	if not host.CreateMaskTexture or not texture.AddMaskTexture then return nil end
	local mask = host:CreateMaskTexture()
	mask:SetTexture(ICON_PATH.."mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	if size then
		mask:SetPoint("CENTER", texture, "CENTER", 0, 0)
		mask:SetSize(size, size)
	else
		mask:SetAllPoints(texture)
	end
	texture:AddMaskTexture(mask)
	return mask
end

-- Clips `texture` to the shape of a mask texture file, laid over `region` (default: the texture); clients without masks
-- keep the unclipped texture.
local function ShapeMask(host, texture, path, region)
	if not host.CreateMaskTexture or not texture.AddMaskTexture then return nil end
	local mask = host:CreateMaskTexture()
	mask:SetTexture(path, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(region or texture)
	texture:AddMaskTexture(mask)
	return mask
end

-- a round mask (the game's own portrait mask), for the discs of the medallion
local function CircleMask(host, texture)
	return ShapeMask(host, texture, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
end

-- The side tab of the layout "foreverbronze": flat on the side that meets the frame, the outer corners cut, a bevelled
-- bronze border (gold on the open tab) and a soft glow on the inside of the border. The shapes are textures
-- (Images/Nav/tab_*.tga, drawn by tools/images/make_nav_tabs.py). Returns the pieces a rail button works with.
local TAB_ART = ICON_PATH.."tab_"

local function TabShape(b, fillColor)
	local function Piece(file, layer, sub)
		local t = b:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(TAB_ART..file)
		t:SetAllPoints(b)
		local piece = { texture = t }
		function piece:SetColor(r, g, bl, a) t:SetVertexColor(r, g, bl, a or 1) end
		function piece:Show() t:Show() end
		function piece:Hide() t:Hide() end
		return piece
	end
	local fill = Piece("fill", "BACKGROUND", -4)
	local ring = Piece("ring", "BACKGROUND", -3)
	local glow = Piece("glow", "OVERLAY", 1) -- inside the border, above the icon
	local hover = Piece("fill", "OVERLAY", 0)
	fill:SetColor(fillColor[1], fillColor[2], fillColor[3], 1)
	glow:Hide()
	hover:Hide()
	local body = {}
	function body:SetSelected(selected)
		ring.texture:SetTexture(TAB_ART..(selected and "ring_gold" or "ring"))
	end
	function body:Show() fill:Show() ring:Show() end
	function body:Hide() fill:Hide() ring:Hide() end
	return body, glow, hover
end

-- Tooltips of the Atlas Nav controls: a rounded card in the window's colours instead of the game's tooltip.
local tooltip

local function GetTooltip()
	if tooltip then return tooltip end
	tooltip = CreateFrame("Frame", nil, _G.UIParent)
	tooltip:SetFrameStrata("TOOLTIP")
	tooltip:SetClampedToScreen(true)
	Box(tooltip, { r = 8, fill = C.tip, edge = TH.plates and C.plateEdge or C.edge })
	tooltip.title = Label(tooltip, 12, C.text)
	tooltip.title:SetPoint("TOPLEFT", tooltip, "TOPLEFT", 10, -9)
	tooltip.body = tooltip:CreateFontString(nil, "OVERLAY")
	SetFont(tooltip.body, 11, "regular")
	tooltip.body:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	tooltip.body:SetJustifyH("LEFT")
	tooltip.body:SetJustifyV("TOP")
	if tooltip.body.SetWordWrap then tooltip.body:SetWordWrap(true) end
	tooltip:Hide()
	return tooltip
end

local TOOLTIP_MAX_W = 240

-- opts (optional): maxW, the widest the card may get; below, the card hangs under the owner (right edges aligned)
-- instead of standing to its right, for controls at the right edge of a window
local function ShowTip(owner, title, text, opts)
	if not title and not text then return end
	if text == "" then text = nil end
	local maxW = opts and opts.maxW or TOOLTIP_MAX_W
	local tip = GetTooltip()
	tip.title:SetText(title or "")
	tip.body:SetText(text or "")
	local w = mmax(tip.title:GetStringWidth(), text and mmin(maxW, tip.body:GetUnboundedStringWidth()) or 0, 40)
	w = mmin(w, maxW)
	tip.title:SetWidth(w)
	local height = 9 + 14 + 9
	tip.body:ClearAllPoints()
	if text then
		tip.body:SetWidth(w)
		tip.body:SetPoint("TOPLEFT", tip, "TOPLEFT", 10, -29)
		tip.body:Show()
		height = height + 6 + tip.body:GetStringHeight()
	else
		tip.body:Hide()
	end
	tip:SetSize(w + 20, height)
	tip:ClearAllPoints()
	if opts and opts.below then
		tip:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -6)
	elseif opts and opts.left then
		tip:SetPoint("RIGHT", owner, "LEFT", -10, 0)
	else
		tip:SetPoint("LEFT", owner, "RIGHT", 10, 0)
	end
	tip:Show()
end

local function HideTip()
	if tooltip then tooltip:Hide() end
end

-- The "i" button of the main and favourites windows: lists the click shortcuts of the loot buttons. Replaces the
-- legacy info button (which draws the game's gold "i" and a game tooltip); the lines are the same ones.
local function InfoLines()
	local key = sformat("|cff%02x%02x%02x", floor(C.text[1] * 255 + 0.5), floor(C.text[2] * 255 + 0.5), floor(C.text[3] * 255 + 0.5))
	local lines = {}
	local function add(shortcut, what) lines[#lines + 1] = key..shortcut.."|r  "..what end
	add(AL["Shift + Left Click"], AL["Add item into chat"])
	add(AL["Ctrl + Left Click"], AL["Shows the item in the Dressing room"])
	add(AL["Alt + Left Click"], AL["Set/Remove the item as favourite"])
	if AtlasLoot.db and AtlasLoot.db.enableWoWHeadIntegration then
		add(AL["Shift + Right Click"], AL["Shows a copyable link for WoWHead"])
	end
	return table.concat(lines, "\n")
end

local function CreateInfoButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(22, 26)
	b.hl = Panel(b, { r = 6 })
	b.hl:SetColor(1, 1, 1, 0.08)
	b.hl:Hide()
	b.icon = Icon(b, "info", 14, C.muted)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		self.hl:Show()
		ShowTip(self, "AtlasLoot", InfoLines(), { maxW = 380, below = true })
	end)
	b:SetScript("OnLeave", function(self)
		self.hl:Hide()
		HideTip()
	end)
	return b
end

-- The class filter switch of the main window (the class icon, lit while "Grey out loot my class can't use" is on): the
-- same setting as in Options > AtlasLoot (GUI.SetClassFilter), for people who want to switch it while looking at loot.
-- The classic window has this button in its bottom bar, which Atlas Nav does not show.
-- The layout "foreverbronze" has it as a disc, a little larger; the other layouts a plain square icon like the info button.
local function ClassFilterSize()
	return LAYOUT.name == "foreverbronze" and 30 or 26
end

local function CreateClassFilterButton(parent)
	local round = LAYOUT.name == "foreverbronze"
	local size = ClassFilterSize()
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	if not round then
		-- the round button has no hover highlight: a box can not follow the circle (it showed as a square)
		b.hl = Panel(b, { r = 6 })
		b.hl:SetColor(1, 1, 1, 0.08)
		b.hl:Hide()
	end
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	if round then
		-- the class icon on a dark disc inside the gold ring: smaller than the opening of the ring, and cropped so the
		-- square rim of the picture is cut away and the disc shows the figure only
		b.icon:SetSize(size - 6, size - 6)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.well = b:CreateTexture(nil, "BACKGROUND", nil, 1)
		b.well:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.well:SetSize(size - 4, size - 4)
		b.well:SetColorTexture(0.05, 0.04, 0.03, 1)
		b.wellMask = CircleMask(b, b.well)
		b.mask = CircleMask(b, b.icon)
	else
		b.icon:SetSize(18, 18)
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	end
	if round then
		-- the golden border: a drawn ring (Images/Nav/class_ring.tga, tools/images/make_class_ring.py) over the edge of the disc
		b.ring = b:CreateTexture(nil, "OVERLAY", nil, 2)
		b.ring:SetTexture(ICON_PATH.."class_ring")
		b.ring:SetAllPoints(b)
	end
	local function Tip(self)
		local on = AtlasLoot.db and AtlasLoot.db.GUI and AtlasLoot.db.GUI.classFilter
		ShowTip(self, AL["Class Filter"], AL["Greys out the loot your class can not use."].."\n"
			..(on and AL["Click to switch it off."] or AL["Click to switch it on."]), { maxW = 260, below = true })
	end
	b:SetScript("OnEnter", function(self)
		if self.hl then self.hl:Show() end
		Tip(self)
	end)
	b:SetScript("OnLeave", function(self)
		if self.hl then self.hl:Hide() end
		HideTip()
	end)
	b:SetScript("OnClick", function(self)
		local db = AtlasLoot.db and AtlasLoot.db.GUI
		if not db then return end
		GUI.SetClassFilter(not db.classFilter)
		Tip(self)
	end)
	return b
end

-- the icon is the class the filter is for, in colour while the filter is on and grey and dim while it is off
function Nav:RefreshClassFilter()
	local b = self.header and self.header.classFilter
	if not b then return end
	local db = AtlasLoot.db and AtlasLoot.db.GUI
	local on = db and db.classFilter and true or false
	local class = GUI.GetFilterClass and GUI.GetFilterClass()
	local paths = ALPrivate.CLASS_ICON_PATH
	b.icon:SetTexture((paths and paths[class]) or "Interface\\Icons\\INV_Misc_QuestionMark")
	if b.icon.SetDesaturated then b.icon:SetDesaturated(not on) end
	b.icon:SetAlpha(on and 1 or 0.6)
end

-- the legacy info button stays in the window, hidden; Nav:Revert (and the favourites window's Revert) show it again
local function NoShow() end

local function HideLegacyInfo(button)
	button:Hide()
	button.Show = NoShow
end

local function ShowLegacyInfo(button)
	if not button then return end
	button.Show = nil
	button:Show()
end

-- Names as Atlas Nav shows them: without an inline icon ("|Tpath:0:0|t Name") and without the level range the
-- classic window appends to an instance name ("  (|cffff804013|r - |cff40bf4018|r)").
local function Plain(text)
	text = sgsub(text or "", "|T.-|t%s*", "")
	return (sgsub(text, "%s*%(|c%x%x%x%x%x%x%x%x%d+|r[^%)]-%)", ""))
end

-- The name of an instance row of the tree: Plain, but with the level range kept (in the colours of the classic window)
-- while the setting "Show level range if available" (Options > AtlasLoot, db.showLvlRange) is on.
local function InstanceName(text)
	local db = AtlasLoot.db
	if db and db.showLvlRange then return (sgsub(text or "", "|T.-|t%s*", "")) end
	return Plain(text)
end

local function SavePoints(region)
	local pts = {}
	for i = 1, region:GetNumPoints() do
		pts[i] = { region:GetPoint(i) }
	end
	return pts
end

local function RestorePoints(region, pts)
	region:ClearAllPoints()
	for i = 1, #pts do
		local p = pts[i]
		region:SetPoint(p[1], p[2], p[3], p[4], p[5])
	end
end

-- the id of the selected entry of a legacy Select ("selected" is { index, id }, or a bare id before it resolved)
local function SelectedId(select)
	local s = select and select.selected
	if type(s) == "table" then return s[2] end
	return s
end

-- ----------------------------------------------------------------------------
-- Style: everything that depends on the accent colour registers here
-- ----------------------------------------------------------------------------
local styleFuncs = {}

local function OnStyle(func)
	styleFuncs[#styleFuncs + 1] = func
	func()
end

local function ClearLegacyBackgrounds(content)
	-- the legacy top bar, loot area and bottom bar are drawn as coloured rectangles; Atlas Nav draws none
	content.topBG:SetColorTexture(0, 0, 0, 0)
	content.itemBG:SetColorTexture(0, 0, 0, 0)
	content.downBG:SetColorTexture(0, 0, 0, 0)
end

function Nav:RefreshStyle()
	local frame = GUI.frame
	if not frame then return end
	local content = frame.contentFrame
	if content then
		ClearLegacyBackgrounds(content)
		SetFont(content.title, G.TITLE_SIZE, "semibold")
		content.title:SetTextColor(C.title[1], C.title[2], C.title[3], 1)
	end
	for i = 1, #styleFuncs do
		styleFuncs[i]()
	end
	RefreshIcons()
	Nav.dirty = true
end

-- called whenever the legacy window refreshes the colours of the content area
function Nav:RefreshContent()
	local content = GUI.frame and GUI.frame.contentFrame
	if not content then return end
	ClearLegacyBackgrounds(content)
end

-- A dropdown list for the other Atlas Nav windows: entries { { key =, text = }, ... } below `owner`, `onPick(key)` on a
-- click, closed by a click anywhere else. One list is shared by all of them.
local dropdown

local function OpenDropdown(owner, entries, current, onPick, opts)
	if not dropdown then
		local d = CreateFrame("Frame", nil, _G.UIParent)
		d:SetFrameStrata("TOOLTIP")
		d:Hide()
		d.catcher = CreateFrame("Button", nil, _G.UIParent)
		d.catcher:SetFrameStrata("FULLSCREEN_DIALOG")
		d.catcher:SetAllPoints(_G.UIParent)
		d.catcher:Hide()
		d.catcher:SetScript("OnClick", function() d:Hide() end)
		d:SetScript("OnShow", function() d.catcher:Show() end)
		d:SetScript("OnHide", function() d.catcher:Hide() end)
		Box(d, { r = 8, fill = C.tip, edge = TH.plates and C.plateEdge or C.edge })
		d.rows, d.offset = {}, 0
		d:EnableMouseWheel(true)
		d:SetScript("OnMouseWheel", function(_, delta)
			d.offset = mmax(0, mmin(d.offset - delta, mmax(0, #d.entries - d.visible)))
			d:Refresh()
		end)
		function d:Refresh()
			local r, g, b = Accent()
			for i = 1, self.visible do
				local row, e = self.rows[i], self.entries[self.offset + i]
				if e then
					row.key = e.key
					row.text:SetText(e.text)
					if e.key == self.current then
						row.sel:SetColor(r, g, b, SelAlpha(0.18))
						row.sel:Show()
						row.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
					else
						row.sel:Hide()
						row.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
					end
					row:Show()
				else
					row:Hide()
				end
			end
		end
		dropdown = d
	end
	local d = dropdown
	if d:IsShown() and d.owner == owner then
		d:Hide()
		return
	end
	d.owner, d.entries, d.current, d.offset, d.onPick = owner, entries, current, 0, onPick
	d.visible = mmin(#entries, 10)
	for i = 1, d.visible do
		if not d.rows[i] then
			local row = CreateFrame("Button", nil, d)
			row:SetHeight(24)
			row.sel = Panel(row, { r = 6, sub = 0 })
			row.sel:Hide()
			row.hover = Panel(row, { r = 6, sub = -1 })
			row.hover:SetColor(C.hover[1], C.hover[2], C.hover[3], mmax(C.hover[4], 0.06))
			row.hover:Hide()
			row.text = Label(row, 12, C.muted)
			row.text:SetPoint("LEFT", row, "LEFT", 10, 0)
			row.text:SetPoint("RIGHT", row, "RIGHT", -10, 0)
			row:SetScript("OnEnter", function(self) self.hover:Show() end)
			row:SetScript("OnLeave", function(self) self.hover:Hide() end)
			row:SetScript("OnClick", function(self)
				d:Hide()
				if d.onPick then d.onPick(self.key) end
			end)
			d.rows[i] = row
		end
		d.rows[i]:ClearAllPoints()
		d.rows[i]:SetPoint("TOPLEFT", d, "TOPLEFT", 4, -4 - (i - 1) * 24)
		d.rows[i]:SetPoint("TOPRIGHT", d, "TOPRIGHT", -4, -4 - (i - 1) * 24)
	end
	for i = d.visible + 1, #d.rows do d.rows[i]:Hide() end
	d:SetSize(mmax(owner:GetWidth(), 160), d.visible * 24 + 8)
	d:ClearAllPoints()
	if opts and opts.right then
		d:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -4)
	else
		d:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -4)
	end
	d:Refresh()
	d:Show()
	return d
end

Nav.OpenDropdown = OpenDropdown

-- The building blocks, for the other windows in the Atlas Nav style (the settings window in AtlasLootContinued_Options).
Nav.Kit = {
	C = C, TH = TH, WHITE = WHITE, ICON_PATH = ICON_PATH,
	WindowBox = WindowBox, SkinClose = SkinClose, SelAlpha = SelAlpha, SelButton = SelButton,
	WindowHeader = WindowHeader, CloseButton = CloseButton, Switch = Switch, ScrollBar = ScrollBar,
	Solid = Solid, Label = Label, Icon = Icon, Panel = Panel, Box = Box, Accent = Accent, Button = Button, Field = Field,
	ShowTip = ShowTip, HideTip = HideTip, Plain = Plain, OpenDropdown = OpenDropdown, MaskTexture = MaskTexture,
	SetFont = SetFont, SetIcon = SetIcon, RefreshIcons = RefreshIcons, CreateInfoButton = CreateInfoButton, HideLegacyInfo = HideLegacyInfo, ShowLegacyInfo = ShowLegacyInfo,
}

-- ----------------------------------------------------------------------------
-- Handed to GUI/Nav.lua (not for the other windows: they use Nav.Kit)
-- ----------------------------------------------------------------------------
GUI.NavCore = {
	Accent = Accent, ApplyLayout = ApplyLayout, BOSS_H = BOSS_H, Box = Box, C = C,
	CAT_H = CAT_H, CHROME_RAISE = CHROME_RAISE, CHROME_TOP = CHROME_TOP, CircleMask = CircleMask, ClassFilterSize = ClassFilterSize,
	CloseButton = CloseButton, CONTROLS_H = CONTROLS_H, CreateClassFilterButton = CreateClassFilterButton, CreateInfoButton = CreateInfoButton, DB = DB,
	G = G, HEADER_H = HEADER_H, HideLegacyInfo = HideLegacyInfo, HideTip = HideTip, HIT_H = HIT_H,
	Icon = Icon, iconRegistry = iconRegistry, INST_H = INST_H, InstanceName = InstanceName, Label = Label,
	LAYOUT = LAYOUT, LAYOUTS = LAYOUTS, MaskTexture = MaskTexture, MODULE_ICON = MODULE_ICON, NoShow = NoShow,
	OnStyle = OnStyle, Panel = Panel, Plain = Plain, RAIL_W = RAIL_W, RefreshIcons = RefreshIcons,
	RestorePoints = RestorePoints, SavePoints = SavePoints, ScrollBar = ScrollBar, SelAlpha = SelAlpha, SelButton = SelButton,
	SelectedId = SelectedId, SetFont = SetFont, SetIcon = SetIcon, SetVerticalGradient = SetVerticalGradient, ShapeMask = ShapeMask,
	ShowLegacyInfo = ShowLegacyInfo, ShowTip = ShowTip, Solid = Solid, TAB_ART = TAB_ART, TabShape = TabShape,
	TH = TH, WindowBox = WindowBox,
}
