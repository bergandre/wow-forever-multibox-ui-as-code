-- ----------------------------------------------------------------------------
-- "Atlas Nav": the sidebar look of the main window.
--
-- This is a presentation layer on top of the classic ("legacy") window, not a second implementation. The legacy
-- window and its five selection widgets (module, instance, boss, difficulty, extra list) stay in charge of all
-- logic and state. Atlas Nav reads their data, shows it as a rail of modules, a tree of instances and bosses, a
-- difficulty switch and a row of extra-list chips, and answers a click by calling the same widget the legacy
-- window would have called. The loot buttons, model, sounds, search, class filter and map keep working: the loot
-- buttons are the same buttons, laid out as one scrolling list instead of two columns of 15.
--
-- It is the default style. It is only built when AtlasLoot.db.GUI.style is "nav" (see GUI:Create); "legacy" keeps
-- the classic window. If building it fails, or it fails later while refreshing, the legacy window is put back, so
-- a mistake here can never leave the player without a window.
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
	CLOSE_H = 26, CLOSE_X = -10,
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
		-- the quality coloured frame of a loot icon is 2 pixels and sits right against the art
		ICON = 20, ICON_X = 6, SLOT_PAD = 2, SLOT_BORDER = 2,
		NAME_X = 36, NAME_GAP = 10, NAME_SIZE = 14, EXTRA_SIZE = 12,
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
	tallRows = { ROW_H = 54, ROW_PITCH = 54, ONE_LINE = false, ICON = 40, NAME_X = 58, NAME_GAP = 12 } },
}

local function ApplyLayout()
	if LAYOUT.name then return end
	local name = TH.layout == "foreverbronze" and "foreverbronze" or "nav"
	local spec = LAYOUTS[name]
	LAYOUT.name = name
	for key, value in pairs(spec.geometry) do G[key] = value end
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

-- ----------------------------------------------------------------------------
-- Rail: one button per module, plus favourites and settings at the bottom
-- ----------------------------------------------------------------------------
local function CreateRailButton(rail, iconName)
	local b = CreateFrame("Button", nil, rail)
	b:SetSize(G.TAB_W, G.TAB)
	local shaped
	if TH.rail == "slot" then
		-- a framed tab with the game's icon in it, clipped to the shape of the tab, and a glow around the open one
		b.slot, b.glow, shaped = TabShape(b, C.slot)
		b.slot:Hide()
		-- the icon fills the inside of the border (4 units on the top, the bottom and the right, none on the open side)
		b.picture = b:CreateTexture(nil, "ARTWORK")
		b.picture:SetSize(G.TAB_W - 4, G.TAB - 8)
		b.picture:SetPoint("LEFT", b, "LEFT", 0, 0)
		ShapeMask(b, b.picture, TAB_ART.."mask", b)
		b.picture:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- without the dark frame baked into the game's icons, which would look like a second border; the mask cuts the outer corners
		b.picture:Hide()
	end
	b.hl = shaped or Panel(b, { r = 8, sub = 0 })
	b.hl:SetColor(C.hover[1], C.hover[2], C.hover[3], mmax(C.hover[4], 0.06))
	b.hl:Hide()
	b.sel = Panel(b, { r = 8, sub = 1 })
	b.sel:Hide()
	b.icon = Icon(b, iconName or "dot", 20, C.muted)
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		self.hl:Show()
		ShowTip(self, self.tipTitle, self.tipText, G.TIP_LEFT and { left = true } or nil)
	end)
	b:SetScript("OnLeave", function(self)
		self.hl:Hide()
		HideTip()
	end)
	return b
end

-- shows the module's game icon in its frame (themes with the "slot" rail) or the line icon; `key` names the module
local function StyleRailButton(b, key)
	local icons = TH.rail == "slot" and TH.railIcons
	local path = icons and key and icons[key]
	b.slotted = path and b.slot and true or false
	if b.slotted then
		b.picture:SetTexture(path)
		b.picture:Show()
		b.icon:Hide()
		b.slot:Show()
	else
		if b.slot then
			b.picture:Hide()
			b.slot:Hide()
		end
		b.icon:Show()
	end
end

local function SetRailSelected(b, selected)
	local r, g, bl = Accent()
	if b.slotted then
		b.sel:Hide()
		b.slot:SetSelected(selected)
		if selected then
			b.glow:SetColor(r, g, bl, 1)
			b.glow:Show()
			b.picture:SetVertexColor(1, 1, 1, 1)
		else
			b.glow:Hide()
			b.picture:SetVertexColor(0.9, 0.9, 0.9, 1)
		end
		return
	end
	if selected then
		b.sel:SetColor(r, g, bl, SelAlpha(0.16))
		b.sel:Show()
		b.icon:SetVertexColor(C.text[1], C.text[2], C.text[3], 1)
	else
		b.sel:Hide()
		b.icon:SetVertexColor(C.muted[1], C.muted[2], C.muted[3], 1)
	end
end

-- bottom of the rail: favourites and settings
local function AddUtilityButtons(rail)
	rail.settings = CreateRailButton(rail, "gear")
	rail.settings:SetPoint("BOTTOM", rail, "BOTTOM", 0, G.TAB_BOTTOM)
	StyleRailButton(rail.settings, "settings")
	SetRailSelected(rail.settings, false)
	rail.settings.tipTitle = AL["Settings"]
	rail.settings:SetScript("OnClick", function()
		AtlasLoot.SlashCommands:Run("options")
	end)

	rail.favourites = CreateRailButton(rail, "star")
	rail.favourites:SetPoint("BOTTOM", rail.settings, "TOP", 0, G.TAB_GAP)
	StyleRailButton(rail.favourites, "favourites")
	SetRailSelected(rail.favourites, false)
	rail.favourites.tipTitle = AL["Favourites"]
	rail.favourites:SetScript("OnClick", function()
		local favourites = AtlasLoot.Addons:GetAddon("Favourites")
		if favourites and favourites.GUI then
			favourites.GUI:Toggle()
		end
	end)
end

-- layout "foreverbronze": the module tabs stand on the right edge, outside the frame
local function BuildTabs(frame)
	local rail = CreateFrame("Frame", nil, frame)
	-- the tabs are connected to the outer edge of the frame: their flat side is where the rings of the window frame end
	-- (the rail is 64 wide and a tab 52, so a tab starts 6 pixels into it)
	local ringsWidth = 0
	for _, ring in ipairs(TH.frame or {}) do ringsWidth = ringsWidth + ring[1] end
	rail:SetPoint("TOPLEFT", frame, "TOPRIGHT", ringsWidth - 6, -66)
	rail:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", ringsWidth - 6, 14)
	rail:SetWidth(64)
	rail.moduleButtons = {}
	AddUtilityButtons(rail)
	return rail
end

local function BuildRail(frame)
	-- one pixel in from the window edge, so the window's border stays visible
	local rail = CreateFrame("Frame", nil, frame)
	rail:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	rail:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
	rail:SetWidth(RAIL_W - 1)
	-- only the two corners on the window's edge are rounded (the window's inner radius is 9)
	local bg = Box(rail, { r = 9, fill = C.rail, corners = { tl = true, bl = true } })
	local edge = Solid(rail, "BORDER", C.line)
	edge:SetPoint("TOPRIGHT", rail, "TOPRIGHT", 0, 0)
	edge:SetPoint("BOTTOMRIGHT", rail, "BOTTOMRIGHT", 0, 0)
	edge:SetWidth(1)

	local logo = CreateFrame("Frame", nil, rail)
	logo:SetSize(32, 32)
	logo:SetPoint("TOP", rail, "TOP", 0, -12)
	local logoBox = Panel(logo, { r = 8 })
	local logoText = Label(logo, 13, C.ink, "CENTER")
	logoText:SetAllPoints(logo)
	logoText:SetText("AL")
	OnStyle(function()
		local r, g, b = Accent()
		logoBox:SetColor(r, g, b, 1)
	end)

	rail.moduleButtons = {}
	AddUtilityButtons(rail)
	rail.bg = bg
	return rail
end

function Nav:RefreshRail()
	local rail = self.rail
	local select = GUI.frame.moduleSelect
	local entries = {}
	if select.data then
		for c = 1, #select.data do
			local cat = select.data[c]
			for i = 1, #cat do
				entries[#entries + 1] = cat[i]
			end
		end
	end
	local selected = select.selectedId
	local selectedKey
	for i = 1, #entries do
		local e = entries[i]
		local b = rail.moduleButtons[i]
		if not b then
			b = CreateRailButton(rail)
			b:SetScript("OnClick", function(self)
				local s = GUI.frame.moduleSelect
				if self.id and s.selectedId ~= self.id then
					-- the instance list of the module arrives a moment later; see ChooseInstance
					Nav.pendingModule, Nav.pendingTime = self.id, _G.GetTime()
					s:SetSelected(self.id, true)
				end
			end)
			rail.moduleButtons[i] = b
		end
		local suffix = e.id and tostring(e.id):match("_(%w+)$")
		SetIcon(b.icon, MODULE_ICON[suffix] or "dot")
		StyleRailButton(b, suffix)
		b.id = e.id
		b.tipTitle = Plain(e.name)
		b.tipText = e.tt_text
		b:ClearAllPoints()
		-- the open tab of the right edge layout is lifted out of the frame
		b:SetPoint("TOP", rail, "TOP", e.id == selected and -G.TAB_LIFT or 0, -(G.TAB_TOP + (i - 1) * (G.TAB + G.TAB_GAP)))
		b:Show()
		SetRailSelected(b, e.id == selected)
		if e.id == selected then selectedKey = suffix end
	end
	for i = #entries + 1, #rail.moduleButtons do
		rail.moduleButtons[i]:Hide()
	end
	if LAYOUT.AfterRail then LAYOUT.AfterRail(self, selectedKey) end
end

-- ----------------------------------------------------------------------------
-- Tree: instances grouped by category, the bosses of the selected instance below it
-- ----------------------------------------------------------------------------
local Tree = {}

local function HideBack(row)
	row.hoverInst:Hide()
	row.hoverBoss:Hide()
	row.selInst:Hide()
	row.selBoss:Hide()
	row.bar:Hide()
	if row.outlineInst then
		row.outlineInst:Hide()
		row.outlineBoss:Hide()
		row.gradInst:Hide()
		row.gradBoss:Hide()
	end
	if row.plate then row.plate:Hide() end
end

local function CreateRow(tree)
	local row = CreateFrame("Button", nil, tree.child)
	row:SetHeight(INST_H)
	-- An instance row is a rounded bar; a boss row starts at the guide line (15 pixels in) and is rounded on the right
	-- only, with a 2 pixel accent bar on its left when it is the selected one. Rows are 2 pixels apart.
	row.instBody = CreateFrame("Frame", nil, row)
	row.instBody:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
	row.instBody:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
	row.bossBody = CreateFrame("Frame", nil, row)
	row.bossBody:SetPoint("TOPLEFT", row, "TOPLEFT", 15, -1)
	row.bossBody:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
	local rightOnly = { tr = true, br = true }
	row.hoverInst = Panel(row, { r = 6, sub = 0, anchor = row.instBody })
	row.hoverBoss = Panel(row, { r = 6, sub = 0, anchor = row.bossBody, corners = rightOnly })
	-- with `selOutline` the fill sits one pixel inside the outline, which stays inside the scroll frame
	row.selInst = Panel(row, { r = 6, sub = 1, anchor = row.instBody, inset = TH.selOutline and 1 or 0 })
	row.selBoss = Panel(row, { r = 6, sub = 1, anchor = row.bossBody, corners = rightOnly })
	if TH.selOutline then
		-- a one pixel outline around the selected row, in the gap to its neighbours
		row.outlineInst = Panel(row, { r = 6, sub = -1, anchor = row.instBody })
		row.outlineBoss = Panel(row, { r = 6, sub = -1, anchor = row.bossBody, inset = -1, corners = rightOnly })
		-- the fill of the selected row is a gradient on top of the outline, which is then only its one pixel edge
		local function Gradient(body, inset)
			local t = row:CreateTexture(nil, "BACKGROUND", nil, 2)
			t:SetPoint("TOPLEFT", body, "TOPLEFT", inset, -inset)
			t:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -inset, inset)
			t:Hide()
			return t
		end
		row.gradInst = Gradient(row.instBody, 1)
		row.gradBoss = Gradient(row.bossBody, 0)
	end
	if TH.plates then
		-- the group names are plates
		row.plate = Box(row, { r = 4, fill = C.plate, edge = C.plateEdge, anchor = row.instBody, sub = 0 })
	end
	row.hoverInst:SetColor(C.hover[1], C.hover[2], C.hover[3], C.hover[4])
	row.hoverBoss:SetColor(C.hover[1], C.hover[2], C.hover[3], C.hover[4])
	row.guide = Solid(row, "BORDER", C.guide)
	row.guide:SetPoint("TOPLEFT", row, "TOPLEFT", 15, 0)
	row.guide:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 15, 0)
	row.guide:SetWidth(1)
	row.bar = Solid(row, "ARTWORK", C.guide, nil, 2)
	row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", 15, -1)
	row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 15, 1)
	row.bar:SetWidth(2)
	HideBack(row)
	row.chev = Icon(row, "chevron_right", 10, C.muted)
	row.chev:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.text = Label(row, 12, C.muted)
	-- the second line of a search result
	row.sub = Label(row, 10, C.dim, "LEFT", "regular")
	row.sub:Hide()
	row:SetScript("OnClick", function(self)
		if self.kind == "hit" then
			Nav:GoTo(self.hit)
		elseif self.kind == "inst" then
			local s = GUI.frame.subCatSelect
			if self.id and s.selectedId ~= self.id then
				s:SetSelected(self.id, true)
			elseif self.id then
				-- a click on the open instance folds its bosses away, or opens them again
				Nav.tree:ToggleFold(self.id)
			end
		elseif self.kind == "boss" then
			local s = GUI.frame.boss
			if self.id and SelectedId(s) ~= self.id then
				s:SetSelected(self.id)
			end
		elseif self.kind == "extra" then
			local s = GUI.frame.extra
			if self.id and SelectedId(s) ~= self.id then
				s:SetSelected(self.id)
			end
		end
	end)
	row:SetScript("OnEnter", function(self)
		if self.kind == "inst" or self.kind == "hit" then
			self.hoverInst:Show()
		elseif self.kind ~= "cat" then
			self.hoverBoss:Show()
		end
		ShowTip(self, self.tipTitle, self.tipText)
	end)
	row:SetScript("OnLeave", function(self)
		self.hoverInst:Hide()
		self.hoverBoss:Hide()
		HideTip()
	end)
	return row
end

local PLUS_TEXTURE = "Interface\\Buttons\\UI-PlusButton-Up"
local MINUS_TEXTURE = "Interface\\Buttons\\UI-MinusButton-Up"

-- the sign in front of an instance row: Atlas Nav's chevron, or the game's + and - boxes
local function SetExpander(icon, open)
	if TH.expander == "plusminus" then
		iconRegistry[icon] = nil -- RefreshIcons must not put the chevron back
		icon:SetTexture(open and MINUS_TEXTURE or PLUS_TEXTURE)
		icon:SetTexCoord(0, 1, 0, 1)
		icon:SetVertexColor(1, 1, 1, 1)
		icon:SetSize(14, 14)
	else
		SetIcon(icon, open and "chevron_down" or "chevron_right")
	end
end

-- group names are upper case small print in Atlas Nav, plates in the mixed case they are written in otherwise
local function GroupText(text)
	if TH.plates then return text end
	return supper(text)
end

-- leaf: an instance row that is selected and has no rows below it is the selection itself (a selected instance with
-- bosses is only opened: its chevron turns down and its text lightens, the selection is the boss)
local function StyleRow(row, kind, selected, leaf, folded)
	local r, g, b = Accent()
	HideBack(row)
	row.guide:Hide()
	row.chev:Hide()
	row.text:ClearAllPoints()
	row.text:SetJustifyH("LEFT")
	if kind == "cat" then
		row:EnableMouse(false)
		if row.plate then
			row.plate:Show()
			SetFont(row.text, 12)
			row.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
			row.text:SetJustifyH("CENTER")
			row.text:SetPoint("LEFT", row, "LEFT", 8, 0)
			row.text:SetPoint("RIGHT", row, "RIGHT", -8, 0)
		else
			SetFont(row.text, 10)
			row.text:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 1)
			row.text:SetPoint("LEFT", row, "LEFT", 8, -3)
			row.text:SetPoint("RIGHT", row, "RIGHT", -6, -3)
		end
	elseif kind == "inst" then
		row:EnableMouse(true)
		SetFont(row.text, 12)
		row.text:SetPoint("LEFT", row, "LEFT", 24, 0)
		row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		SetExpander(row.chev, selected and not folded)
		row.chev:Show()
		local text = selected and C.instOpen or C.inst
		if selected then
			if leaf then
				if TH.selOutline then
					row.outlineInst:SetColor(r, g, b, 1)
					row.outlineInst:Show()
					SetVerticalGradient(row.gradInst, C.selTop, C.selBottom)
					row.gradInst:Show()
				else
					row.selInst:SetColor(r, g, b, SelAlpha(0.16))
					row.selInst:Show()
				end
			end
		end
		row.text:SetTextColor(text[1], text[2], text[3], 1)
		if TH.expander ~= "plusminus" then row.chev:SetVertexColor(text[1], text[2], text[3], 1) end
	else -- boss
		row:EnableMouse(true)
		SetFont(row.text, 12)
		row.text:SetPoint("LEFT", row, "LEFT", 26, 0)
		row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.guide:Show()
		if selected then
			if TH.selOutline then
				row.outlineBoss:SetColor(r, g, b, 1)
				row.outlineBoss:Show()
				SetVerticalGradient(row.gradBoss, C.selTop, C.selBottom)
				row.gradBoss:Show()
			else
				row.selBoss:SetColor(r, g, b, SelAlpha(0.16))
				row.selBoss:Show()
			end
			if TH.selBar then
				row.bar:SetColorTexture(r, g, b, 1)
				row.bar:Show()
			end
			row.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		else
			row.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
		end
	end
end

local function MatchesFilter(name, filter)
	if not filter then return true end
	return sfind(slower(Plain(name)), filter, 1, true) ~= nil
end

-- The level range { level to enter, lowest, highest } of an instance of a module, or nil when it has none.
local function LevelRangeOf(module, id)
	local itemDB = AtlasLoot.ItemDB
	local storage = itemDB and itemDB.Get and itemDB:Get(module)
	local instance = storage and storage[id]
	local range = instance and instance.LevelRange
	return type(range) == "table" and range or nil
end

-- Puts the dungeons of a list in the order the player chose: by name (the default) or by level, which is the lowest and
-- then the highest level of the range, then the level to enter. A dungeon without a range comes after the others, and
-- dungeons that are equal stay in the order of the classic window.
local function SortDungeons(list, module)
	local order, byLevel = {}, Nav.GetDungeonSort() == "level"
	for i = 1, #list do order[list[i]] = i end
	local ranges = {}
	if byLevel then
		for i = 1, #list do ranges[list[i]] = LevelRangeOf(module, list[i].id) or false end
	end
	table.sort(list, function(x, y)
		if byLevel then
			local rx, ry = ranges[x], ranges[y]
			if rx and not ry then return true end
			if ry and not rx then return false end
			if rx and ry then
				for _, k in ipairs({ 2, 3, 1 }) do
					local a, b = rx[k] or 0, ry[k] or 0
					if a ~= b then return a < b end
				end
			end
		else
			local nx, ny = slower(Plain(x.name)), slower(Plain(y.name))
			if nx ~= ny then return nx < ny end
		end
		return order[x] < order[y]
	end)
end

function Tree:Rebuild()
	if self.filter and GUI.NavSearch then
		-- a text in the search box lists what matches in the whole database instead of the tree; if that cannot be
		-- drawn the box filters the instances of the open module, as it did before the search existed
		local ok, err = pcall(self.RebuildResults, self)
		if ok then return end
		if not self.searchFailed then
			self.searchFailed = true
			AtlasLoot:Print("Atlas Nav could not show the search results: "..tostring(err))
		end
	end
	self.firstHit, self.resultsFor = nil, nil
	local frame = GUI.frame
	local sub, boss = frame.subCatSelect, frame.boss
	local selInst = sub.selectedId
	local selBoss = SelectedId(boss)
	local filter = self.filter
	local y, used = 0, 0
	local selY

	local function NextRow(kind, height)
		used = used + 1
		local row = self.rows[used]
		if not row then
			row = CreateRow(self)
			self.rows[used] = row
		end
		row.kind = kind
		row.id, row.tipTitle, row.tipText, row.hit = nil, nil, nil, nil
		row:SetHeight(height)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", self.child, "TOPLEFT", 0, -y)
		row:SetPoint("TOPRIGHT", self.child, "TOPRIGHT", 0, -y)
		HideBack(row)
		row.sub:Hide()
		row:Show()
		y = y + height
		return row
	end

	local data = sub.data
	if data then
		for c = 1, #data do
			local cat = data[c]
			local matches = {}
			for i = 1, #cat do
				if MatchesFilter(cat[i].name, filter) then
					matches[#matches + 1] = cat[i]
				end
			end
			if #matches > 0 and cat.info and cat.info.name == AL["Dungeons"] then
				-- dungeons by name, or by level (the setting "Sort dungeons"); raids and the rest keep their order
				SortDungeons(matches, GUI.frame.moduleSelect.selectedId)
			end
			if #matches > 0 then
				local header = NextRow("cat", CAT_H)
				StyleRow(header, "cat")
				header.text:SetText(GroupText(Plain(cat.info and cat.info.name or "")))
				for m = 1, #matches do
					local e = matches[m]
					local selected = e.id == selInst
					local row = NextRow("inst", INST_H)
					row.id, row.tipTitle, row.tipText = e.id, e.tt_title, e.tt_text
					local hasChildren = selected and ((boss.data and #boss.data > 0) or (frame.extra.data and #frame.extra.data > 0))
					local folded = selected and hasChildren and self.fold and self.fold.inst == selInst and self.fold.boss == selBoss
					StyleRow(row, "inst", selected, selected and (folded or not hasChildren), folded)
					row.text:SetText(Plain(e.name))
					if selected and not folded then
						selY = y - INST_H
						local bosses = boss.data
						if bosses then
							for b = 1, #bosses do
								local be = bosses[b]
								local brow = NextRow("boss", BOSS_H)
								brow.id, brow.tipTitle, brow.tipText = be.id, be.tt_title, be.tt_text
								StyleRow(brow, "boss", be.id == selBoss)
								brow.text:SetText(be.name or "")
							end
						end
						-- the extra list of the instance (trash, tokens, ...) comes after its bosses
						local extras = frame.extra.data
						if extras and #extras > 0 then
							local selExtra = SelectedId(frame.extra)
							y = y + 4
							for x = 1, #extras do
								local ee = extras[x]
								local erow = NextRow("extra", BOSS_H)
								erow.id, erow.tipTitle, erow.tipText = ee.id, ee.tt_title, ee.tt_text
								StyleRow(erow, "boss", ee.id == selExtra)
								erow.text:SetText(ee.name or "")
							end
						end
					end
				end
			end
		end
	end
	for i = used + 1, #self.rows do
		self.rows[i]:Hide()
	end

	self.child:SetHeight(mmax(y, 1))
	self.maxScroll = mmax(0, y - self.viewH)
	local scroll = mmin(self.scroll:GetVerticalScroll(), self.maxScroll)
	if self.lastInst ~= selInst and selY then
		-- bring a newly selected instance into view
		scroll = mmin(mmax(selY - 36, 0), self.maxScroll)
		self.lastInst = selInst
	end
	self.scroll:SetVerticalScroll(scroll)
	self:UpdateThumb()
end

-- A search result row: one line, or two (the name, and where it is under it). `selected` marks the result the window
-- shows at the moment.
local function StyleHit(row, selected, twoLines)
	local r, g, b = Accent()
	HideBack(row)
	row.guide:Hide()
	row.chev:Hide()
	row:EnableMouse(true)
	row.text:ClearAllPoints()
	SetFont(row.text, 12)
	local lift = twoLines and 7 or 0
	row.text:SetPoint("LEFT", row, "LEFT", 10, lift)
	row.text:SetPoint("RIGHT", row, "RIGHT", -6, lift)
	if selected then
		row.selInst:SetColor(r, g, b, SelAlpha(0.16))
		row.selInst:Show()
		row.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	else
		row.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	end
	if twoLines then
		row.sub:ClearAllPoints()
		row.sub:SetPoint("LEFT", row, "LEFT", 10, -8)
		row.sub:SetPoint("RIGHT", row, "RIGHT", -6, -8)
		row.sub:Show()
	else
		row.sub:Hide()
	end
end

local function ItemText(hit)
	local text = hit.name or ""
	if hit.color then text = "|c"..hit.color..text.."|r" end
	if hit.icon then text = "|T"..hit.icon..":14:14:0:0:64:64:5:59:5:59|t "..text end
	return text
end

-- What the text in the search box finds, listed in place of the tree: the pages, entries and items of the module that
-- is open (for Dungeons and Raids: instances, bosses and items; see NavSearch.lua). A result opens its page and entry
-- when it is clicked.
function Tree:RebuildResults()
	local Search = GUI.NavSearch
	local frame = GUI.frame
	local module = frame.moduleSelect.selectedId
	local res = Search:Query(self.filter, module)
	local isRaids = type(module) == "string" and sfind(module, "DungeonsAndRaids$") ~= nil
	local y, used = 0, 0
	self.firstHit = nil

	local function NextRow(kind, height)
		used = used + 1
		local row = self.rows[used]
		if not row then
			row = CreateRow(self)
			self.rows[used] = row
		end
		row.kind = kind
		row.id, row.tipTitle, row.tipText, row.hit = nil, nil, nil, nil
		row:SetHeight(height)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", self.child, "TOPLEFT", 0, -y)
		row:SetPoint("TOPRIGHT", self.child, "TOPRIGHT", 0, -y)
		HideBack(row)
		row.sub:Hide()
		row:Show()
		y = y + height
		return row
	end
	local function Header(text)
		local row = NextRow("cat", CAT_H)
		StyleRow(row, "cat")
		row.text:SetText(text)
	end
	local function Hit(hit, height, selected, text, subText, tipTitle)
		local row = NextRow("hit", height)
		row.hit = hit
		-- the whole name and place, for a name that does not fit the row
		row.tipTitle, row.tipText = tipTitle, subText
		StyleHit(row, selected, subText ~= nil)
		row.text:SetText(text)
		if subText then row.sub:SetText(subText) end
		if not self.firstHit then self.firstHit = hit end
	end
	local function Count(shown, more)
		if more and more > 0 then return sformat("  ·  %d / %d", shown, shown + more) end
		return ""
	end

	if res then
		local selInst, selBoss, selExtra, selDiff = frame.subCatSelect.selectedId, SelectedId(frame.boss), SelectedId(frame.extra), SelectedId(frame.difficulty)
		local function IsCurrent(hit)
			if hit.content ~= selInst or not hit.boss then return false end
			if hit.boss ~= (hit.extra and selExtra or selBoss) then return false end
			if hit.diffs then
				-- an item is only shown where it is: in its own difficulties
				for i = 1, #hit.diffs do
					if hit.diffs[i] == selDiff then return true end
				end
				return false
			end
			return true
		end

		local sections = {}
		if #res.instances > 0 then sections[#sections + 1] = "instances" end
		if #res.bosses > 0 then sections[#sections + 1] = "bosses" end
		if #res.items > 0 then sections[#sections + 1] = "items" end
		for s = 1, #sections do
			local section = sections[s]
			if section == "instances" then
				Header(GroupText(isRaids and AL["Instances"] or AL["Categories"]))
				for i = 1, #res.instances do
					local e = res.instances[i]
					Hit({ module = module, content = e.content }, INST_H, false, e.name)
				end
			elseif section == "bosses" then
				Header(GroupText(isRaids and AL["Bosses"] or AL["Entries"])..Count(#res.bosses, res.moreBosses))
				for i = 1, #res.bosses do
					local e = res.bosses[i]
					Hit({ module = module, content = e.content, boss = e.boss, extra = e.extra }, HIT_H, IsCurrent(e), e.name, e.instance, e.name)
				end
			else
				Header(GroupText(AL["Items"])..Count(#res.items, res.moreItems))
				for i = 1, #res.items do
					local e = res.items[i]
					Hit({ module = module, content = e.content, boss = e.boss, extra = e.extra, diffs = e.diffs }, HIT_H, IsCurrent(e), ItemText(e),
						e.bossName.."  ·  "..e.instance..(e.diffLabel and "  ·  "..e.diffLabel or ""), e.name)
				end
			end
		end

		local note
		if res.loading then
			note = AL["Loading"].."..."
		elseif res.progress then
			note = sformat("%s  %d%%", AL["Looking up item names"], floor(res.progress * 100))
		elseif #sections == 0 then
			note = AL["No results"]
		end
		if note then
			local row = NextRow("cat", CAT_H)
			StyleRow(row, "cat")
			row.text:SetText(note)
		end
	end
	for i = used + 1, #self.rows do
		self.rows[i]:Hide()
	end

	self.child:SetHeight(mmax(y, 1))
	self.maxScroll = mmax(0, y - self.viewH)
	local scroll = mmin(self.scroll:GetVerticalScroll(), self.maxScroll)
	if self.resultsFor ~= self.filter then
		-- a new text starts at the top
		self.resultsFor = self.filter
		scroll = 0
	end
	self.scroll:SetVerticalScroll(scroll)
	self:UpdateThumb()
end

-- Folds the open instance (its bosses and extra list are hidden) or opens it again. The fold ends by itself when
-- another instance or another boss gets selected, so the tree never hides the selection of the window.
function Tree:ToggleFold(instId)
	if self.fold and self.fold.inst == instId then
		self.fold = nil
	else
		self.fold = { inst = instId, boss = SelectedId(GUI.frame.boss) }
	end
	self:Rebuild()
end

function Tree:UpdateThumb()
	-- the rows stop short of the scroll bar (6 pixels of thumb and a gap) while there is one, so they never run under it
	local width = G.TREE_W - (self.maxScroll > 0 and 26 or 18)
	if self.child:GetWidth() ~= width then self.child:SetWidth(width) end
	self.bar:Update()
end

local function BuildTree(frame)
	-- one pixel in from the window edge at the top and bottom, so the window's border stays visible
	local panel = CreateFrame("Frame", nil, frame)
	panel:SetPoint("TOPLEFT", frame, "TOPLEFT", G.TREE_X, -G.TREE_TOP)
	panel:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", G.TREE_X, G.TREE_BOTTOM)
	panel:SetWidth(G.TREE_W)
	if G.TREE_BOX then
		Box(panel, { r = 4, fill = C.panel, edge = C.edge })
	else
		local bg = Solid(panel, "BACKGROUND", C.panel)
		bg:SetAllPoints(panel)
		local edge = Solid(panel, "BORDER", C.line)
		edge:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
		edge:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
		edge:SetWidth(1)
	end

	local tree = setmetatable({ rows = {}, maxScroll = 0, filter = nil }, { __index = Tree })
	tree.panel = panel

	-- search field
	local box = CreateFrame("EditBox", nil, panel)
	box:SetSize(G.SEARCH_W, G.SEARCH_H)
	box:SetPoint("TOPLEFT", panel, "TOPLEFT", G.SEARCH_X, G.SEARCH_Y)
	SetFont(box, 12)
	box:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	box:SetTextInsets(28, 26, 0, 0)
	box:SetAutoFocus(false)
	box:SetMaxLetters(60)
	Box(box, { r = 8, fill = C.field, edge = C.edge })
	local boxIcon = Icon(box, "search", 14, C.muted)
	boxIcon:SetPoint("LEFT", box, "LEFT", 9, 0)
	local hint = Label(box, 12, C.muted)
	hint:SetPoint("LEFT", box, "LEFT", 28, 0)
	hint:SetText(AL["Search"])
	-- the X at the right end, shown while there is a text; it clears the box and keeps the cursor in it
	local clear = CreateFrame("Button", nil, box)
	clear:SetSize(20, 20)
	clear:SetPoint("RIGHT", box, "RIGHT", -6, 0)
	clear.hl = Panel(clear, { r = 5 })
	clear.hl:SetColor(1, 1, 1, 0.08)
	clear.hl:Hide()
	clear.icon = Icon(clear, "close", 12, C.muted)
	clear.icon:SetPoint("CENTER", clear, "CENTER", 0, 0)
	clear:SetScript("OnEnter", function(self) self.hl:Show() end)
	clear:SetScript("OnLeave", function(self) self.hl:Hide() end)
	clear:SetScript("OnClick", function()
		box:SetText("")
		box:SetFocus()
	end)
	clear:Hide()
	-- The search indexes the open module and asks the game for the names of its items (see NavSearch.lua). That starts
	-- when the box is first used, not when a module is opened: it is work the player would feel on every first open.
	local function StartSearch()
		local search = GUI.NavSearch
		if search then pcall(search.Activate, search, GUI.frame and GUI.frame.moduleSelect and GUI.frame.moduleSelect.selectedId) end
	end
	box:SetScript("OnTextChanged", function(self)
		local text = self:GetText()
		if text == "" then clear:Hide() else clear:Show() end
		if text == "" or not sfind(text, "%S") then
			tree.filter = nil
			if text == "" and not self:HasFocus() then hint:Show() end
		else
			tree.filter = slower(text)
			hint:Hide()
			StartSearch()
		end
		Nav.dirty = true
	end)
	box:SetScript("OnEditFocusGained", function()
		hint:Hide()
		StartSearch()
	end)
	box:SetScript("OnEditFocusLost", function(self)
		if self:GetText() == "" then hint:Show() end
	end)
	box:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	-- Enter opens the first result
	box:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		if tree.filter and tree.firstHit then Nav:GoTo(tree.firstHit) end
	end)
	tree.box, tree.clear = box, clear

	-- scrolling list
	tree.viewH = G.TREE_VIEW_H
	local scroll = CreateFrame("ScrollFrame", nil, panel)
	scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, G.SCROLL_Y)
	scroll:SetSize(G.TREE_W - 12, tree.viewH)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetWidth(G.TREE_W - 18)
	child:SetHeight(1)
	scroll:SetScrollChild(child)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local v = mmin(mmax(self:GetVerticalScroll() - delta * INST_H * 3, 0), tree.maxScroll)
		self:SetVerticalScroll(v)
		tree:UpdateThumb()
	end)
	tree.scroll, tree.child = scroll, child

	tree.bar = ScrollBar(panel, scroll, function() return tree.maxScroll end)
	return tree
end

-- ----------------------------------------------------------------------------
-- Header: breadcrumb, version, game version, close
-- ----------------------------------------------------------------------------
local function BuildHeader(frame)
	local head = CreateFrame("Frame", nil, frame)
	head:SetPoint("TOPLEFT", frame, "TOPLEFT", G.BAR_X, -G.BAR_Y)
	head:SetSize(G.BAR_W, G.BAR_H)
	local edge = Solid(head, "BORDER", C.line)
	edge:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
	edge:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
	edge:SetHeight(1)

	head.crumb = Label(head, 12, C.muted)
	if G.CRUMB_TITLE then
		-- a title: larger, in the title colour, centred
		SetFont(head.crumb, 14)
		head.crumb:SetTextColor(C.title[1], C.title[2], C.title[3], 1)
		head.crumb:SetJustifyH("CENTER")
	end
	head.crumb:SetPoint("LEFT", head, "LEFT", G.CRUMB_LEFT, 0)
	head.crumb:SetPoint("RIGHT", head, "RIGHT", G.CRUMB_RIGHT, 0)

	-- close
	head.close = CloseButton(head, function() GUI.frame:Hide() end, { height = G.CLOSE_H, x = G.CLOSE_X })

	-- The legacy game version logo is moved to the left of the close button when the legacy window is swapped out
	-- (see Swap), with the info button left of it: 8 + 52 + 6 + 22 pixels, so the version text sits just left of them.
	head.info = CreateInfoButton(head)
	head.info:Hide()
	head.version = Label(head, 10, C.dim, "RIGHT")
	head.version:SetPoint("RIGHT", head, "RIGHT", -132, 0)
	head.version:SetText(AtlasLoot.__addonversion or "")

	head.newVersion = Label(head, 10, { 0.29, 0.82, 0.54, 1 }, "RIGHT")
	head.newVersion:SetPoint("RIGHT", head.version, "LEFT", -8, 0)
	head.newVersion:SetText(AL["New version available!"])
	head.newVersion:Hide()
	return head
end

local function NameIn(select, id)
	if not select or not select.data or not id then return nil end
	for c = 1, #select.data do
		local cat = select.data[c]
		for i = 1, #cat do
			if cat[i].id == id then return cat[i].name_org or cat[i].name end
		end
	end
end

function Nav:RefreshHeader()
	local f = GUI.frame
	local parts = {}
	local module = NameIn(f.moduleSelect, f.moduleSelect.selectedId)
	local inst = NameIn(f.subCatSelect, f.subCatSelect.selectedId)
	local boss = f.boss
	local bossName
	local sel = boss.selected
	if type(sel) == "table" and boss.data and boss.data[sel[1]] then
		bossName = boss.data[sel[1]].name_org or boss.data[sel[1]].name
	end
	if not bossName then
		local extra = f.extra
		local es = extra.selected
		if type(es) == "table" and extra.data and extra.data[es[1]] then
			bossName = extra.data[es[1]].name_org or extra.data[es[1]].name
		end
	end
	if module then parts[#parts + 1] = Plain(module) end
	if inst then parts[#parts + 1] = Plain(inst) end
	local text = table.concat(parts, "  ›  ")
	if G.MODULE_ONLY then
		-- the title bar only has the module
		self.header.crumb:SetText(module and Plain(module) or "")
		self.instanceName = inst and Plain(inst) or nil
		return
	end
	if bossName then
		local c = C.text
		local code = sformat("|cff%02x%02x%02x", floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5))
		text = text..(text ~= "" and "  ›  " or "")..code..Plain(bossName).."|r"
	end
	self.header.crumb:SetText(text)
	self.instanceName = inst and Plain(inst) or nil
end

-- ----------------------------------------------------------------------------
-- Controls: title and subtitle (left), difficulty switch (right)
-- ----------------------------------------------------------------------------
local function CreateSegButton(parent, chip)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(chip and 26 or 24)
	if chip then
		b.box = Box(b, { r = 12, fill = C.field, edge = C.edge })
	else
		b.panel = Panel(b, { r = 6 })
		b.panel:Hide()
	end
	b.chip = chip
	b.text = Label(b, 12, C.muted, "CENTER")
	b.text:SetAllPoints(b)
	b:SetScript("OnEnter", function(self) ShowTip(self, self.tipTitle, self.tipText) end)
	b:SetScript("OnLeave", HideTip)
	return b
end

local function SetSegState(b, selected)
	local r, g, bl, text = SelButton()
	if b.chip then
		if selected then
			local ar, ag, ab = Accent()
			b.box:SetFill(r, g, bl, 1)
			b.box:SetEdge(ar, ag, ab, 1)
		else
			b.box:SetFill(C.field[1], C.field[2], C.field[3], 1)
			b.box:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
		end
	elseif selected then
		b.panel:SetColor(r, g, bl, 1)
		b.panel:Show()
	else
		b.panel:Hide()
	end
	if selected then
		b.text:SetTextColor(text[1], text[2], text[3], 1)
	else
		b.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	end
end

-- layout "foreverbronze": the header strip of the main panel. The page title (the legacy one, moved here in Swap) is on
-- its left with the subtitle behind it, the difficulty drop-down on its right.
local function BuildStrip(frame)
	local ctl = CreateFrame("Frame", nil, frame)
	ctl:SetPoint("TOPLEFT", frame, "TOPLEFT", G.MAIN_X + 1, -(G.MAIN_TOP + 1))
	ctl:SetSize(G.MAIN_W - 2, G.HEAD_H)
	local line = Solid(ctl, "BORDER", C.line)
	line:SetPoint("BOTTOMLEFT", ctl, "BOTTOMLEFT", 0, 0)
	line:SetPoint("BOTTOMRIGHT", ctl, "BOTTOMRIGHT", 0, 0)
	line:SetHeight(1)

	ctl.subtitle = Label(ctl, 12, C.muted)
	ctl.subtitle:SetPoint("BOTTOMLEFT", ctl, "BOTTOMLEFT", 16, 14)
	ctl.subtitle:SetSize(300, 14)

	local dd = CreateFrame("Button", nil, ctl)
	dd:SetSize(150, 28)
	dd:SetPoint("RIGHT", ctl, "RIGHT", -10, 0)
	-- square corners: at 3 pixels the rounded corner pieces of the border and the fill do not line up
	local square = { tl = false, tr = false, bl = false, br = false }
	dd.box = Box(dd, { r = 3, fill = C.field, edge = C.edge, corners = square })
	dd.text = Label(dd, 12, C.title, "CENTER")
	dd.text:SetPoint("LEFT", dd, "LEFT", 8, 0)
	dd.text:SetPoint("RIGHT", dd, "RIGHT", -30, 0)
	dd.arrowRect = CreateFrame("Frame", nil, dd)
	dd.arrowRect:SetSize(20, 20)
	dd.arrowRect:SetPoint("RIGHT", dd, "RIGHT", -4, 0)
	dd.arrow = Box(dd, { r = 3, fill = C.plate, edge = C.plateEdge, anchor = dd.arrowRect, sub = 1, corners = square })
	dd.arrowIcon = Icon(dd.arrowRect, "chevron_down", 11, C.title)
	dd.arrowIcon:SetPoint("CENTER", dd.arrowRect, "CENTER", 0, 0)
	dd:SetScript("OnClick", function(self)
		local diff = GUI.frame.difficulty
		local list = {}
		for i, e in ipairs(self.entries or {}) do list[#list + 1] = { key = e.id, text = Plain(e.name or "") } end
		self.opened = Nav.OpenDropdown(self, list, SelectedId(diff), function(id)
			if id ~= nil and SelectedId(diff) ~= id then diff:SetSelected(id) end
		end)
	end)
	dd:SetScript("OnEnter", function(self) ShowTip(self, self.tipTitle, self.tipText) end)
	dd:SetScript("OnLeave", HideTip)
	ctl.dd, ctl.difficulty = dd, dd
	function ctl:FillDifficulty(entries, selId)
		local name
		for i = 1, #entries do
			if entries[i].id == selId then name = entries[i].name end
		end
		dd.entries = entries
		dd.text:SetText(Plain(name or entries[1].name or ""))
	end
	return ctl
end

local function BuildSidebarControls(frame)
	local ctl = CreateFrame("Frame", nil, frame)
	ctl:SetPoint("TOPLEFT", frame, "TOPLEFT", G.MAIN_X, -HEADER_H)
	ctl:SetSize(WIDTH - G.MAIN_X - 1, CONTROLS_H)

	ctl.subtitle = Label(ctl, 12, C.muted)
	ctl.subtitle:SetPoint("TOPLEFT", ctl, "TOPLEFT", 36, -40)
	ctl.subtitle:SetSize(400, 14)

	local seg = CreateFrame("Frame", nil, ctl)
	seg:SetHeight(30)
	seg:SetPoint("TOPRIGHT", ctl, "TOPRIGHT", -36, -13)
	seg:SetWidth(10)
	Box(seg, { r = 8, fill = C.field, edge = C.edge })
	seg.buttons = {}
	ctl.seg, ctl.difficulty = seg, seg
	function ctl:FillDifficulty(entries, selId)
		local x = 3
		for i = 1, #entries do
			local e = entries[i]
			local b = seg.buttons[i]
			if not b then
				b = CreateSegButton(seg)
				b:SetScript("OnClick", function(self)
					local s = GUI.frame.difficulty
					if self.id and SelectedId(s) ~= self.id then
						s:SetSelected(self.id)
					end
				end)
				seg.buttons[i] = b
			end
			b.id, b.tipTitle, b.tipText = e.id, e.tt_title, e.tt_text
			b.text:SetText(e.name or "")
			local w = mmax(60, b.text:GetStringWidth() + 26)
			b:SetWidth(w)
			b:ClearAllPoints()
			b:SetPoint("LEFT", seg, "LEFT", x, 0)
			b:Show()
			SetSegState(b, e.id == selId)
			x = x + w + 2
		end
		for i = #entries + 1, #seg.buttons do
			seg.buttons[i]:Hide()
		end
		seg:SetWidth(x + 1)
	end
	return ctl
end

-- The difficulty control (the segments of the sidebar layout, the drop-down of the other one) is only there when there is
-- something to choose. Each layout's control fills itself in FillDifficulty.
function Nav:RefreshControls()
	local ctl = self.controls
	local diff = GUI.frame.difficulty
	local entries = diff.data or {}
	if #entries <= 1 then
		ctl.difficulty:Hide()
		return
	end
	ctl:FillDifficulty(entries, SelectedId(diff))
	ctl.difficulty:Show()
end

-- ----------------------------------------------------------------------------
-- Content area: rounded buttons, and the loot list
-- ----------------------------------------------------------------------------
-- The classic window's bottom bar (page arrows, Items, class filter, page search, map, model, sounds and phase
-- buttons) is not shown in Atlas Nav. The classic window shows and hides these buttons whenever it refreshes,
-- so each gets a Show that does nothing while Atlas Nav is active.
local BOTTOM_BUTTONS = { "prevPageButton", "nextPageButton", "itemsButton", "clasFilterButton", "searchBox", "mapButton", "modelButton", "soundsButton", "contentPhaseButton" }

local function HideBottomBar(content)
	for i = 1, #BOTTOM_BUTTONS do
		local b = content[BOTTOM_BUTTONS[i]]
		if b then
			b.Show = NoShow
			b:Hide()
		end
	end
	-- the class filter has no button here to switch it off, so it is switched off
	local db = DB()
	if db then db.classFilter = false end
	local selection = content.clasFilterButton and content.clasFilterButton.selectionFrame
	if selection then selection:Hide() end
end

-- gives the buttons back; the classic window decides again which of them are shown the next time it refreshes
local function ShowBottomBar(content)
	for i = 1, #BOTTOM_BUTTONS do
		local b = content[BOTTOM_BUTTONS[i]]
		if b then b.Show = nil end
	end
	for _, name in ipairs({ "itemsButton", "clasFilterButton", "searchBox", "contentPhaseButton" }) do
		if content[name] then content[name]:Show() end
	end
	pcall(GUI.RefreshNextPrevButtons, GUI)
end

-- ---- the loot list ----------------------------------------------------------
-- The legacy loot grid positions each button by the item's slot number: 1-15 in the left column, 16-30 in the right
-- one, with empty slots and header lines between groups. Atlas Nav shows the same buttons as one list in slot order,
-- with a little extra space where slots are skipped and between the two columns.
local List = {}

function List:Scroll(delta)
	local v = mmin(mmax(self.scroll:GetVerticalScroll() - delta * G.ROW_PITCH * 2, 0), self.maxScroll)
	self.scroll:SetVerticalScroll(v)
	self:UpdateThumb()
end

-- The list runs down to 12 pixels above the window edge, less the room of the page arrows when it has pages.
function List:Fit()
	self.viewH = HEIGHT - (G.LIST_Y - self.lift) - 12 - self.footer
	self.scroll:ClearAllPoints()
	self.scroll:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, self.lift)
	self.scroll:SetSize(G.LIST_W, self.viewH)
end

-- The row below the title is empty, so the list moves up into it.
function List:SetLift(lift)
	if self.lift == lift then return end
	self.lift = lift
	self:Fit()
end

local PAGER_H = 30

-- Room for the page arrows below the list: PAGER_H pixels, or none.
function List:SetFooter(height)
	if self.footer == height then return end
	self.footer = height
	self:Fit()
end

-- The page arrows of a loot table that has more than one page (30 items a page): previous, "2 / 3", next. The classic
-- window has them in its bottom bar, which Atlas Nav does not show. The loot page keeps the number of the open page in
-- the saved selection; GUI:SetItemPage opens another and refreshes the window.
function List:ShowPager(page, count)
	local pager = self.pager
	if count <= 1 then
		pager:Hide()
		self:SetFooter(0)
		return
	end
	self:SetFooter(PAGER_H)
	pager.text:SetText(sformat("%d / %d", page + 1, count))
	pager.prev.page, pager.next.page = page - 1, page + 1
	pager.prev:SetEnabled(page > 0)
	pager.next:SetEnabled(page + 1 < count)
	pager:Show()
end

local function BuildPagerButton(parent, flip)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(28, 22)
	b.box = Box(b, { r = 6, fill = C.field, edge = C.edge })
	b.icon = Icon(b, "chevron_right", 12, C.title)
	if flip then SetIcon(b.icon, "chevron_right", true) end
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		if self.enabled then self.box:SetFill(C.hover[1], C.hover[2], C.hover[3], 1) end
	end)
	b:SetScript("OnLeave", function(self) self.box:SetFill(C.field[1], C.field[2], C.field[3], 1) end)
	b:SetScript("OnClick", function(self)
		if self.enabled and self.page then GUI:SetItemPage(self.page) end
	end)
	function b:SetEnabled(on)
		self.enabled = on and true or false
		self.icon:SetAlpha(on and 1 or 0.3)
		self.box:SetFill(C.field[1], C.field[2], C.field[3], 1)
	end
	b:SetEnabled(false)
	return b
end

local function BuildPager(parent, scroll)
	local pager = CreateFrame("Frame", nil, parent)
	pager:SetPoint("TOPLEFT", scroll, "BOTTOMLEFT", 0, 0)
	pager:SetSize(G.LIST_W, PAGER_H)
	pager.text = Label(pager, 12, C.title, "CENTER")
	pager.text:SetPoint("CENTER", pager, "CENTER", 0, 0)
	pager.text:SetWidth(70)
	pager.prev = BuildPagerButton(pager, true)
	pager.prev:SetPoint("RIGHT", pager.text, "LEFT", -6, 0)
	pager.next = BuildPagerButton(pager, false)
	pager.next:SetPoint("LEFT", pager.text, "RIGHT", 6, 0)
	pager:Hide()
	return pager
end

function List:UpdateThumb()
	self.bar:Update()
end

local function BuildList(parent)
	local list = setmetatable({ maxScroll = 0, lift = 0, footer = 0, viewH = HEIGHT - (G.LIST_Y - G.LIFT) - 12, parent = parent }, { __index = List })
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	scroll:SetSize(G.LIST_W, G.LIST_H)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(G.LIST_W, 1)
	scroll:SetScrollChild(child)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta) list:Scroll(delta) end)
	list.scroll, list.child = scroll, child
	list.bar = ScrollBar(parent, scroll, function() return list.maxScroll end)
	list.pager = BuildPager(parent, scroll)
	list:SetLift(G.LIFT)
	return list
end

-- The loot button restyle. Only geometry, colours and the icon shape change; the buttons still fill in their own text.
local function SkinItemButton(b, list)
	if b.__navItem then return end
	local o = {
		parent = b:GetParent(),
		width = b:GetWidth(), height = b:GetHeight(),
		icon = SavePoints(b.icon), iconW = b.icon:GetWidth(), iconH = b.icon:GetHeight(),
		name = SavePoints(b.name), nameW = b.name:GetWidth(), nameH = b.name:GetHeight(), nameFont = { b.name:GetFont() },
		extra = SavePoints(b.extra), extraW = b.extra:GetWidth(), extraH = b.extra:GetHeight(), extraFont = { b.extra:GetFont() },
		sec = SavePoints(b.secButton),
		setQuality = b.overlay and b.overlay.SetQualityBorder,
	}
	b.__navItem = o
	b:SetParent(list.child)
	-- the classic gold hover bar: an empty path does not always clear it, so it is made invisible as well
	b:SetHighlightTexture("")
	local highlight = b.GetHighlightTexture and b:GetHighlightTexture()
	if highlight then highlight:SetAlpha(0) end

	if TH.stripes then
		-- every second row is lighter
		b.navStripe = Panel(b, { r = 4, sub = -6 })
		b.navStripe:SetColor(C.stripe[1], C.stripe[2], C.stripe[3], C.stripe[4])
		b.navStripe:Hide()
	end
	b.navHover = Panel(b, { r = 8, sub = -2 })
	b.navHover:SetColor(C.hover[1], C.hover[2], C.hover[3], C.hover[4])
	b.navHover:Hide()
	b.navHeader = Panel(b, { r = 8, sub = -5 })
	b.navHeader:SetColor(C.edge[1], C.edge[2], C.edge[3], 0.45)
	b.navHeader:Hide()
	b:HookScript("OnEnter", function(self) self.navHover:Show() end)
	b:HookScript("OnLeave", function(self) self.navHover:Hide() end)
	b:HookScript("OnMouseWheel", function(_, delta) list:Scroll(delta) end)

	b.icon:ClearAllPoints()
	if TH.itemIcons == "slot" then
		-- a square 30 pixel icon in a frame whose colour is the item's quality (the legacy quality border goes)
		b.icon:SetPoint("LEFT", b, "LEFT", G.ICON_X, 0)
		b.icon:SetSize(G.ICON, G.ICON)
		-- without the dark frame baked into the game's icons, which would look like a second border inside ours
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		-- the buttons are reused for every table, and the Dummy type puts the whole picture back (0, 1, 0, 1) when it clears its
		-- button: the crop would be gone for that button until the next reload. A request for the whole picture is the crop here.
		local setTexCoord = b.icon.SetTexCoord
		b.icon.SetTexCoord = function(self, left, right, top, bottom, ...)
			if left == 0 and right == 1 and top == 0 and bottom == 1 then
				left, right, top, bottom = 0.07, 0.93, 0.07, 0.93
			end
			return setTexCoord(self, left, right, top, bottom, ...)
		end
		b.navSlot = Box(b, { r = 3, fill = C.slot, edge = C.slotEdge, border = G.SLOT_BORDER, anchor = b.icon, inset = -G.SLOT_PAD, sub = -3 })
		if b.overlay then
			-- a button that is cleared, or shows something without a quality, hides the legacy border: the frame is plain again
			local hide = b.overlay.Hide
			b.overlay.Hide = function(self)
				hide(self)
				b.navSlot:SetEdge(C.slotEdge[1], C.slotEdge[2], C.slotEdge[3], 1)
			end
			b.overlay.SetQualityBorder = function(self, quality)
				self:Hide()
				local color = quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
				if color then
					b.navSlot:SetEdge(color.r, color.g, color.b, 1)
				else
					b.navSlot:SetEdge(C.slotEdge[1], C.slotEdge[2], C.slotEdge[3], 1)
				end
			end
		end
	else
		-- icon: 30 pixels, rounded; the quality is shown by the name colour, so the square quality frame goes
		-- (the icon is 34 pixels and the mask 30, centred: the mask also crops the dark edge baked into most icons)
		b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
		b.icon:SetSize(34, 34)
		o.mask = MaskTexture(b, b.icon, 30)
		if b.overlay then
			b.overlay.SetQualityBorder = function(self) self:Hide() end
		end
	end

	b.name:ClearAllPoints()
	if G.ONE_LINE then
		b.name:SetPoint("LEFT", b.icon, "RIGHT", G.NAME_GAP, 0)
	else
		b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", G.NAME_GAP, -4)
	end
	SetFont(b.name, G.NAME_SIZE, "medium")
	b.name:SetHeight(G.NAME_SIZE + 2)
	if b.name.SetWordWrap then b.name:SetWordWrap(false) end
	b.extra:ClearAllPoints()
	if G.ONE_LINE then
		b.extra:SetPoint("LEFT", b, "LEFT", G.EXTRA_X, 0)
	else
		b.extra:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -2)
	end
	SetFont(b.extra, G.EXTRA_SIZE, "regular")
	b.extra:SetHeight(G.EXTRA_SIZE + 1)
	b.extra:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	if b.extra.SetWordWrap then b.extra:SetWordWrap(false) end
end

local function UnskinItemButton(b)
	local o = b.__navItem
	if not o then return end
	b.__navItem = nil
	b:SetParent(o.parent)
	b:SetSize(o.width, o.height)
	b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
	local highlight = b.GetHighlightTexture and b:GetHighlightTexture()
	if highlight then highlight:SetAlpha(1) end
	b.navHover:Hide()
	b.navHeader:Hide()
	if b.navStripe then b.navStripe:Hide() end
	if b.navSlot then
		b.navSlot:Hide()
		b.icon.SetTexCoord = nil
		b.icon:SetTexCoord(0, 1, 0, 1)
	end
	RestorePoints(b.icon, o.icon)
	b.icon:SetSize(o.iconW, o.iconH)
	if o.mask and b.icon.RemoveMaskTexture then b.icon:RemoveMaskTexture(o.mask) end
	RestorePoints(b.name, o.name)
	b.name:SetSize(o.nameW, o.nameH)
	if o.nameFont[1] then b.name:SetFont(o.nameFont[1], o.nameFont[2], o.nameFont[3] or "") end
	RestorePoints(b.extra, o.extra)
	b.extra:SetSize(o.extraW, o.extraH)
	if o.extraFont[1] then b.extra:SetFont(o.extraFont[1], o.extraFont[2], o.extraFont[3] or "") end
	b.extra:SetTextColor(1, 1, 1, 1)
	RestorePoints(b.secButton, o.sec)
	if b.overlay and o.setQuality then b.overlay.SetQualityBorder = o.setQuality end
	if b.overlay then b.overlay.Hide = nil end
end

-- Lays the loot buttons out as one list. Runs after every refresh of the loot page.
function Nav:LayoutItems()
	local itemFrame = GUI.ItemFrame and GUI.ItemFrame.frame
	local list = self.list
	if not itemFrame or not list then return end
	local buttons = itemFrame.ItemButtons

	-- header lines (a coloured bar behind a row and its right-hand neighbour) become highlighted rows
	local headerRow = {}
	if itemFrame.HeaderLines then
		for k = 1, #itemFrame.HeaderLines do
			local line = itemFrame.HeaderLines[k]
			if line:IsShown() then
				headerRow[k], headerRow[k + 15] = true, true
				line:Hide()
			end
		end
	end

	-- page arrows, when the table has more than one page; they take room from the list, so first
	local selected = AtlasLoot.db and AtlasLoot.db.GUI and AtlasLoot.db.GUI.selected
	list:ShowPager(selected and selected[5] or 0, GUI.ItemFrame.pageCount or 1)

	local y, count, prev = 0, 0, nil
	for i = 1, #buttons do
		local b = buttons[i]
		if b:IsShown() then
			-- The loot tables leave slots empty to group items in the classic window's two columns; as one list every
			-- item gets the same distance, and only a group that starts with a header row gets some air above it.
			if prev and headerRow[i] then
				y = y + 8
			end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, -y)
			b:SetSize(G.LIST_W, G.ROW_H)
			y = y + G.ROW_PITCH
			prev = i
			count = count + 1

			-- room on the right for the second item of a row (a token or alternative), when it has one
			local secShown = b.secButton:IsShown()
			local reserve = 12
			b.secButton:ClearAllPoints()
			b.secButton:SetPoint("RIGHT", b, "RIGHT", -reserve, 0)
			local nameW = G.LIST_W - G.NAME_X - reserve - (secShown and 36 or 0) - 8
			if G.ONE_LINE then
				b.name:SetWidth(G.EXTRA_X - G.NAME_X - 8)
				b.extra:SetWidth(G.LIST_W - G.EXTRA_X - reserve - (secShown and 36 or 0) - 8)
			else
				b.name:SetWidth(nameW)
				b.extra:SetWidth(nameW)
			end
			if headerRow[i] then b.navHeader:Show() else b.navHeader:Hide() end
			if b.navStripe then
				if count % 2 == 1 then b.navStripe:Show() else b.navStripe:Hide() end
			end
		end
	end
	y = mmax(y, 1)
	list.child:SetHeight(y)
	list.maxScroll = mmax(0, y - list.viewH)
	list.scroll:SetVerticalScroll(mmin(list.scroll:GetVerticalScroll(), list.maxScroll))
	list:UpdateThumb()

	-- the subtitle under the page title
	local text = sformat("%d %s", count, AL["items"])
	if self.instanceName then text = text.."  ·  "..self.instanceName end
	self.controls.subtitle:SetText(text)
	if LAYOUT.AfterSubtitle then LAYOUT.AfterSubtitle(self) end
end

function Nav:SkinContent()
	HideBottomBar(GUI.frame.contentFrame)
end

-- ----------------------------------------------------------------------------
-- Refreshing from the legacy widgets
-- ----------------------------------------------------------------------------
function Nav:Refresh()
	self:RefreshRail()
	self.tree:Rebuild()
	self:RefreshHeader()
	self:RefreshControls()
	self:LayoutItems()
end

-- Which instance to show when a module is picked in the rail. The classic window would show the first one in the
-- module's own order (for Dungeons and Raids that is a raid, at the bottom of the tree). Atlas Nav shows the instance
-- the player is inside, and otherwise the first dungeon of the tree, which lists the dungeons by name.
-- Returns the instance id, and the boss id when the player is at a boss (and true as the third value when that "boss"
-- is an entry of the extra list). A search result that was clicked while another module was open decides first: see GoTo.
function Nav:ChooseInstance(data)
	if not data then return nil end
	local target = self.pendingTarget
	if target and self.pendingModule == target.module then
		for c = 1, #data do
			for i = 1, #data[c] do
				if data[c][i].id == target.content then return target.content, target.boss, target.extra end
			end
		end
	end
	local autoSelect = AtlasLoot.Data and AtlasLoot.Data.AutoSelect
	if autoSelect and autoSelect.GetCurrrentPlayerData then
		local ok, module, instance, boss = pcall(autoSelect.GetCurrrentPlayerData, autoSelect)
		if ok and module == self.pendingModule and instance then
			for c = 1, #data do
				for i = 1, #data[c] do
					if data[c][i].id == instance then return instance, boss end
				end
			end
		end
	end
	for c = 1, #data do
		local cat = data[c]
		if cat.info and cat.info.name == AL["Dungeons"] then
			local best, bestName
			for i = 1, #cat do
				local name = slower(Plain(cat[i].name))
				if not best or name < bestName then best, bestName = cat[i].id, name end
			end
			if best then return best end
		end
	end
	return nil
end

local PENDING_SECONDS = 10

-- is there an entry with this id in a legacy selection widget? (the module and instance widgets hold lists of
-- categories of entries, the boss and extra widgets a flat list)
local function HasEntry(select, id)
	local data = select and select.data
	if not data or id == nil then return false end
	for i = 1, #data do
		if data[i].id == id then return true end
		for j = 1, #data[i] do
			if data[i][j].id == id then return true end
		end
	end
	return false
end

-- the difficulty an item result is in, unless the open one has it too
function Nav:SelectDifficulty(hit)
	local widget = GUI.frame and GUI.frame.difficulty
	if not widget or not hit or not hit.diffs or #hit.diffs == 0 then return end
	local current = SelectedId(widget)
	for i = 1, #hit.diffs do
		if hit.diffs[i] == current then return end
	end
	if HasEntry(widget, hit.diffs[1]) then widget:SetSelected(hit.diffs[1]) end
end

-- The loot page ignores a refresh that comes within a tenth of a second of the one before (ItemFrame:Refresh), and
-- opening a result is a chain of selections (instance, boss, difficulty) that each ask for one in the same moment, so
-- the page would keep showing what an earlier link of the chain asked for. This asks once more, for the final state.
local function RefreshLootPage()
	local content = GUI.frame and GUI.frame.contentFrame
	local shown = content and content.shownFrame
	if shown and shown.Refresh then
		shown:Refresh(true)
	elseif GUI.ItemFrame and GUI.ItemFrame.Refresh then
		GUI.ItemFrame:Refresh(true)
	end
end

-- Opens a search result: its instance, and its boss (or extra list entry) in it. hit = { content, boss, extra }.
-- Like a click on the tree this calls the legacy widgets. Another module's instance list is not there until that
-- module is loaded, so the result waits in pendingTarget and ChooseInstance picks it up when the list arrives.
function Nav:GoTo(hit)
	local frame = GUI.frame
	if not frame or type(hit) ~= "table" or not hit.content then return end
	local modules = frame.moduleSelect
	local module = hit.module or modules.selectedId
	if modules.selectedId ~= module then
		self.pendingModule, self.pendingTime, self.pendingTarget = module, _G.GetTime(), hit
		modules:SetSelected(module, true)
		return
	end
	local instances = frame.subCatSelect
	if instances.selectedId ~= hit.content then
		if not HasEntry(instances, hit.content) then return end
		instances:SetSelected(hit.content, true)
	end
	if hit.boss then
		local widget = hit.extra and frame.extra or frame.boss
		if SelectedId(widget) ~= hit.boss and HasEntry(widget, hit.boss) then
			widget:SetSelected(hit.boss)
		end
	end
	self:SelectDifficulty(hit)
	RefreshLootPage()
end

local function HookInstanceChoice(widget)
	if not widget then return end
	local hooked = widget.SetData
	if type(hooked) ~= "function" then return end
	widget.SetData = function(self, data, start, ...)
		local pending = Nav.pendingModule
		if pending and _G.GetTime() - (Nav.pendingTime or 0) > PENDING_SECONDS then
			Nav.pendingModule, Nav.pendingTarget = nil, nil
			pending = nil
		end
		if not pending or not data then return hooked(self, data, start, ...) end
		local instance, boss, extra = Nav:ChooseInstance(data)
		local target = Nav.pendingTarget
		Nav.pendingModule, Nav.pendingTarget = nil, nil
		local a = hooked(self, data, instance or start, ...)
		local widget = GUI.frame and (extra and GUI.frame.extra or GUI.frame.boss)
		if instance and boss and widget then
			widget:SetSelected(boss)
			if target and target.content == instance and target.boss == boss then Nav:SelectDifficulty(target) end
			if target then RefreshLootPage() end
		end
		return a
	end
end

local HOOKED = { "SetData", "SetSelected", "Clear", "UpdateContent" }

local function HookWidget(widget)
	if not widget then return end
	for i = 1, #HOOKED do
		local name = HOOKED[i]
		local original = widget[name]
		if type(original) == "function" then
			widget[name] = function(...)
				Nav.dirty = true
				return original(...)
			end
		end
	end
end

-- ----------------------------------------------------------------------------
-- Building, applying and reverting
-- ----------------------------------------------------------------------------
local function Fail(err)
	AtlasLoot:Print("Atlas Nav could not be shown, the classic window is used instead: "..tostring(err))
end

-- The search indexes the open module and names its items in small steps (see NavSearch.lua), once the search box has
-- been used (until then it does nothing at all), so opening a module costs nothing extra.
-- This frame, a child of the driver so that it only runs while the window is shown, takes the steps and answers when
-- the game has a name; the results are drawn again a few times a second while that goes on. A mistake in the search is
-- reported once and never reverts the window.
local SEARCH_STEP, SEARCH_REDRAW = 0.05, 0.3

local function BuildSearchDriver(parent, tree)
	local driver = CreateFrame("Frame", nil, parent)
	local search = GUI.NavSearch
	if not search then return driver end
	local reported
	local function Safe(func, ...)
		local ok, result = pcall(func, ...)
		if not ok and not reported then
			reported = true
			AtlasLoot:Print("Atlas Nav search: "..tostring(result))
		end
		return ok and result
	end
	search.onChange = function() Nav.searchDirty = true end
	driver:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	driver:SetScript("OnEvent", function(_, _, id, success)
		if id then Safe(search.OnItemInfo, search, id, success) end
	end)
	local waited, sinceDraw = 0, 0
	driver:SetScript("OnUpdate", function(_, elapsed)
		waited = waited + (elapsed or 0)
		if waited < SEARCH_STEP then return end
		sinceDraw, waited = sinceDraw + waited, 0
		local modules = GUI.frame and GUI.frame.moduleSelect
		local module = modules and modules.selectedId
		if search.wanted and module and module ~= search.module then Safe(search.Start, search, module) end
		if search:IsBusy() then Safe(search.Pump, search) end
		if Nav.searchDirty and sinceDraw >= SEARCH_REDRAW then
			Nav.searchDirty, sinceDraw = false, 0
			if tree.filter then Nav.dirty = true end
		end
	end)
	return driver
end

-- layout "foreverbronze": the main panel and the bars (the title bar and the header strip of the panel), drawn on the
-- window itself so that they lie behind every frame of the window, the classic widgets that are still in it included
local function BuildMainPanel(frame)
	local rect = CreateFrame("Frame", nil, frame)
	rect:SetPoint("TOPLEFT", frame, "TOPLEFT", G.MAIN_X, -G.MAIN_TOP)
	rect:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -G.MAIN_RIGHT, G.MAIN_BOTTOM)
	local box = Box(frame, { r = 4, fill = C.panel, edge = C.edge, anchor = rect, sub = -5 })
	local bars = {}
	local function Bar(x, y, w, h)
		local t = frame:CreateTexture(nil, "BACKGROUND", nil, -4)
		t:SetColorTexture(C.titlebar[1], C.titlebar[2], C.titlebar[3], 1)
		t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
		t:SetSize(w, h)
		bars[#bars + 1] = t
	end
	Bar(G.BAR_X, G.BAR_Y, G.BAR_W, G.BAR_H) -- the title bar
	Bar(G.MAIN_X + 1, G.MAIN_TOP + 1, G.MAIN_W - 2, G.HEAD_H) -- the header strip
	local panel = {}
	function panel:Show()
		box:Show()
		for i = 1, #bars do bars[i]:Show() end
	end
	function panel:Hide()
		box:Hide()
		for i = 1, #bars do bars[i]:Hide() end
	end
	return panel
end

-- layout "foreverbronze": the round medallion over the top left corner, with the icon of the open module
local function BuildMedallion(frame)
	local medal = CreateFrame("Frame", nil, frame)
	medal:SetSize(66, 66)
	medal:SetPoint("TOPLEFT", frame, "TOPLEFT", -6, 6)
	medal:SetFrameLevel(frame:GetFrameLevel() + 30)
	local function Disc(sub, size, r, g, b)
		local t = medal:CreateTexture(nil, "BACKGROUND", nil, sub)
		t:SetColorTexture(r, g, b, 1)
		t:SetSize(size, size)
		t:SetPoint("CENTER", medal, "CENTER", 0, 0)
		CircleMask(medal, t)
		return t
	end
	Disc(-2, 66, 0, 0, 0)
	Disc(-1, 64, C.plateEdge[1], C.plateEdge[2], C.plateEdge[3])
	Disc(0, 58, C.slot[1] * 0.6, C.slot[2] * 0.6, C.slot[3] * 0.6)
	medal.icon = medal:CreateTexture(nil, "ARTWORK")
	medal.icon:SetSize(54, 54)
	medal.icon:SetPoint("CENTER", medal, "CENTER", 0, 0)
	medal.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	CircleMask(medal, medal.icon)
	medal.icon:Hide()
	return medal
end

-- The parts of each layout that only it has (see LAYOUTS)
LAYOUTS.nav.Rail = BuildRail
LAYOUTS.nav.Controls = BuildSidebarControls

LAYOUTS.foreverbronze.Rail = BuildTabs
LAYOUTS.foreverbronze.Controls = BuildStrip
LAYOUTS.foreverbronze.Before = function(frame, built) built.mainPanel = BuildMainPanel(frame) end
LAYOUTS.foreverbronze.After = function(frame, built)
	built.medal = BuildMedallion(frame)
	Nav.medal = built.medal
end
-- the medallion shows the icon of the open module
LAYOUTS.foreverbronze.AfterRail = function(nav, module)
	local medal = nav.medal
	local icons = TH.railIcons
	local path = icons and module and icons[module]
	if path then
		medal.icon:SetTexture(path)
		medal.icon:Show()
	else
		medal.icon:Hide()
	end
end
-- the subtitle follows the page title on the same line
LAYOUTS.foreverbronze.AfterSubtitle = function(nav)
	local title = GUI.frame.contentFrame.title
	-- measure the new text at the full width, or a long title would wrap at the width of the one before
	title:SetWidth(G.TITLE_W)
	local width = title.GetUnboundedStringWidth and title:GetUnboundedStringWidth() or title:GetStringWidth()
	title:SetWidth(mmin(width + 4, G.TITLE_W))
	nav.controls.subtitle:ClearAllPoints()
	nav.controls.subtitle:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 10, 3)
end

-- Phase 1: create every new frame and texture. Nothing of the legacy window is changed, so an error here changes nothing.
local function Build(frame, built)
	-- the rounded window: its fill and one pixel border, behind everything
	built.window = WindowBox(frame) -- this also fixes the theme, and so the layout
	ApplyLayout()
	if LAYOUT.Before then LAYOUT.Before(frame, built) end
	built.rail = LAYOUT.Rail(frame)
	built.tree = BuildTree(frame)
	built.header = BuildHeader(frame)
	built.controls = LAYOUT.Controls(frame)
	built.list = BuildList(GUI.ItemFrame.frame)
	if LAYOUT.After then LAYOUT.After(frame, built) end

	built.driver = CreateFrame("Frame", nil, frame)
	built.driver:SetScript("OnUpdate", function()
		if Nav.dirty and Nav.active then
			Nav.dirty = false
			local ok, err = pcall(Nav.Refresh, Nav)
			if not ok then
				Nav:Revert()
				Fail(err)
			end
		end
	end)
	built.searchDriver = BuildSearchDriver(built.driver, built.tree)
end

-- the loot page refresh, wrapped so the list is laid out again after every refresh
local function WrapItemFrameRefresh()
	local itemFrame = GUI.ItemFrame
	local original = itemFrame.Refresh
	Nav.originalRefresh = original
	local function Refresh(...)
		local a, b = original(...)
		if Nav.active then
			local ok, err = pcall(Nav.LayoutItems, Nav)
			if not ok then
				Nav:Revert()
				Fail(err)
			end
		end
		return a, b
	end
	itemFrame.Refresh = Refresh
	if itemFrame.frame and itemFrame.frame.Refresh == original then
		itemFrame.frame.Refresh = Refresh
	end
end

-- Phase 2: take the legacy selection widgets out of sight and move the content area into place.
local function Swap(frame, built)
	local content = frame.contentFrame
	Nav.rail, Nav.tree, Nav.header, Nav.controls, Nav.list, Nav.parts = built.rail, built.tree, built.header, built.controls, built.list, built

	frame:SetSize(WIDTH, HEIGHT)
	frame:SetBackdrop(nil) -- the rounded window box above replaces the legacy backdrop

	-- the legacy game version logo and info button move into the header
	local gv = frame.gameVersionButton
	gv:ClearAllPoints()
	gv:SetPoint("RIGHT", built.header.close, "LEFT", -8, 0)
	gv:SetSize(52, 26)
	-- the info button is replaced by a new one (the legacy one is only hidden, see Revert)
	HideLegacyInfo(frame.titleFrame.infoButton)
	built.header.info:ClearAllPoints()
	built.header.info:SetPoint("RIGHT", gv, "LEFT", -6, 0)
	built.header.info:Show()

	frame.titleFrame:Hide()
	frame.CloseButton:Hide()
	frame.moduleSelect.frame:Hide()
	frame.subCatSelect.frame:Hide()
	frame.difficulty.frame:Hide()
	frame.boss.frame:Hide()
	frame.extra.frame:Hide()
	if gv.Box then
		for i = 1, #gv.Box do
			gv.Box[i]:Hide()
		end
	end
	frame.titleFrame.newVersion = built.header.newVersion

	-- the content frame (title, loot list, bottom bar) moves under the controls
	content:ClearAllPoints()
	content:SetPoint("TOPLEFT", frame, "TOPLEFT", G.CONTENT_X, -G.CONTENT_Y)

	-- The legacy loot area is dimmed by a black overlay whenever no map is shown; Atlas Nav only wants the dimming
	-- when a map really is shown behind the loot.
	local map = content.map
	if map and map.overlay then
		Nav.originalShowOverlay = map.ShowOverlay
		map.ShowOverlay = function(self, flag)
			if flag and self:IsShown() then self.overlay:Show() else self.overlay:Hide() end
		end
		map.overlay:Hide()
	end

	-- the page title becomes the big title above the list
	local title = content.title
	title:ClearAllPoints()
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", G.TITLE_X, -G.TITLE_Y)
	title:SetSize(G.TITLE_W, 28)
	title:SetJustifyH("LEFT")

	for i = 1, #GUI.ItemFrame.frame.ItemButtons do
		SkinItemButton(GUI.ItemFrame.frame.ItemButtons[i], built.list)
	end
	WrapItemFrameRefresh()

	HookWidget(frame.moduleSelect)
	HookWidget(frame.subCatSelect)
	HookInstanceChoice(frame.subCatSelect)
	HookWidget(frame.boss)
	HookWidget(frame.difficulty)
	HookWidget(frame.extra)

	Nav.active = true
	Nav.dirty = true
	Nav:RefreshStyle()
	Nav:SkinContent()
	GUI.RefreshVersionUpdate()
end

local function CaptureBottomBar(content)
	local saved = {}
	for i = 1, #BOTTOM_BUTTONS do
		local b = content[BOTTOM_BUTTONS[i]]
		if b then
			saved[BOTTOM_BUTTONS[i]] = { points = SavePoints(b), width = b:GetWidth(), height = b:GetHeight() }
		end
	end
	return saved
end

local function Capture(frame)
	local content = frame.contentFrame
	return {
		width = frame:GetWidth(),
		height = frame:GetHeight(),
		contentPoints = SavePoints(content),
		gameVersionPoints = SavePoints(frame.gameVersionButton),
		gameVersionSize = { frame.gameVersionButton:GetWidth(), frame.gameVersionButton:GetHeight() },
		newVersion = frame.titleFrame.newVersion,
		titlePoints = SavePoints(content.title),
		titleSize = { content.title:GetWidth(), content.title:GetHeight() },
		titleJustify = content.title:GetJustifyH(),
		bottom = CaptureBottomBar(content),
	}
end

function Nav:Apply(frame)
	-- remember the legacy layout first, so Revert can restore it whatever happens below
	local captured, orig = pcall(Capture, frame)
	if not captured then
		Fail(orig)
		return false
	end
	Nav.orig = orig
	local built = {}
	local ok, buildErr = pcall(Build, frame, built)
	if not ok then
		-- hide whatever was created before the error
		Nav.parts = built
		Nav:Revert()
		Fail(buildErr)
		return false
	end
	local swapped, err = pcall(Swap, frame, built)
	if not swapped then
		-- Swap may have stopped half way; put everything back
		Nav.parts = built
		Nav:Revert()
		Fail(err)
		return false
	end
	pcall(RefreshIcons) -- the window has its final scale now
	return true
end

-- Puts the legacy window back. Used when Nav fails; the legacy widgets still hold all state.
function Nav:Revert()
	local frame = GUI.frame
	local parts, orig = self.parts, self.orig
	self.active = false
	if parts then
		for _, key in ipairs({ "window", "mainPanel", "medal", "rail", "tree", "header", "controls", "driver" }) do
			local part = parts[key]
			local target = part and (part.panel or part)
			if target and target.Hide then target:Hide() end
		end
		if parts.list and parts.list.scroll then
			parts.list.scroll:Hide()
			parts.list.bar:Hide()
			parts.list.pager:Hide()
		end
	end
	if not frame then return end
	local itemFrame = GUI.ItemFrame
	if self.originalRefresh and itemFrame then
		itemFrame.Refresh = self.originalRefresh
		if itemFrame.frame then itemFrame.frame.Refresh = self.originalRefresh end
		self.originalRefresh = nil
	end
	if itemFrame and itemFrame.frame and itemFrame.frame.ItemButtons then
		local buttons = itemFrame.frame.ItemButtons
		for i = 1, #buttons do
			UnskinItemButton(buttons[i])
		end
		-- the legacy two column layout (see ItemFrame:Create)
		for i = 1, #buttons do
			buttons[i]:ClearAllPoints()
			if i == 1 then
				buttons[i]:SetPoint("TOPLEFT", itemFrame.frame, "TOPLEFT", 5, 0)
			elseif i == 16 then
				buttons[i]:SetPoint("TOPRIGHT", itemFrame.frame, "TOPRIGHT", 0, 0)
			else
				buttons[i]:SetPoint("TOPLEFT", buttons[i - 1], "BOTTOMLEFT", 0, -2)
			end
		end
	end
	local content = frame.contentFrame
	ShowBottomBar(content)
	if orig and orig.bottom then
		for name, o in pairs(orig.bottom) do
			local b = content[name]
			if b then
				b:SetSize(o.width, o.height)
				RestorePoints(b, o.points)
			end
		end
	end
	if self.originalShowOverlay and content.map then
		content.map.ShowOverlay = self.originalShowOverlay
		self.originalShowOverlay = nil
	end
	if orig then
		frame:SetSize(orig.width, orig.height)
		RestorePoints(content, orig.contentPoints)
		RestorePoints(frame.gameVersionButton, orig.gameVersionPoints)
		frame.gameVersionButton:SetSize(orig.gameVersionSize[1], orig.gameVersionSize[2])
		frame.titleFrame.newVersion = orig.newVersion
		RestorePoints(content.title, orig.titlePoints)
		content.title:SetSize(orig.titleSize[1], orig.titleSize[2])
		content.title:SetJustifyH(orig.titleJustify or "CENTER")
	end
	frame:SetBackdrop(AtlasLoot.BOX_BACKDROP)
	frame.titleFrame:Show()
	frame.CloseButton:Show()
	ShowLegacyInfo(frame.titleFrame.infoButton)
	frame.moduleSelect.frame:Show()
	frame.subCatSelect.frame:Show()
	frame.difficulty.frame:Show()
	frame.boss.frame:Show()
	frame.extra.frame:Show()
	if frame.gameVersionButton.Box then
		for i = 1, #frame.gameVersionButton.Box do
			frame.gameVersionButton.Box[i]:Show()
		end
	end
	-- the legacy window caches the last colour it drew; make it draw them again
	content.topBG.curColor, content.downBG.curColor = nil, nil
	GUI.RefreshStyle()
	GUI.RefreshVersionUpdate()
	if itemFrame and itemFrame.frame and itemFrame.frame:IsShown() then
		pcall(itemFrame.Refresh, itemFrame, true)
	end
end

-- ----------------------------------------------------------------------------
-- Choosing the style
-- ----------------------------------------------------------------------------
function Nav.GetStyle()
	local db = DB()
	return db and db.style or "nav"
end

function Nav.SetStyle(style)
	if style ~= "nav" and style ~= "legacy" then return false end
	local db = DB()
	if not db then return false end
	Nav.sessionLook = Nav.sessionLook or Nav.GetLook() -- the look this session started with, before the first change
	if (db.style or "nav") == style then return true end
	db.style = style
	if _G.StaticPopup_Show then
		_G.StaticPopup_Show("ATLASLOOT_RELOAD_STYLE")
	end
	return true
end

-- The theme: the look of Atlas Nav (see NavTheme.lua). The choice is stored at once and applies when the interface is
-- loaded the next time, like the style.
function Nav.GetTheme()
	return Theme.GetKey()
end

-- The look: a theme key, or "legacy" (Theme.LEGACY) for the classic window. It is the style and the theme together: the
-- classic style is the look "legacy", the Atlas Nav style the look of its theme.
function Nav.GetLook()
	if Nav.GetStyle() == "legacy" then return Theme.LEGACY end
	return Theme.GetKey()
end

local function LookName(key)
	if key == Theme.LEGACY then return AL["Classic window"] end
	local def = Theme.themes[key]
	return def and def.name or tostring(key)
end

-- Picks a look. Everything drawn so far keeps the look it has until the interface is reloaded, so the player is asked
-- once, when the choice is not the look this session started with.
function Nav.SetLook(key)
	if key == Theme.LEGACY then return Nav.SetStyle("legacy") end
	if not Theme.themes[key] then return false end
	local db = DB()
	if not db then return false end
	Nav.sessionLook = Nav.sessionLook or Nav.GetLook()
	db.style = "nav"
	if not Theme.SetKey(key) then return false end
	if Nav.sessionLook ~= key and _G.StaticPopup_Show then
		_G.StaticPopup_Show("ATLASLOOT_RELOAD_THEME")
	end
	return true
end

-- How the dungeons are listed in the tree of Atlas Nav: "name" (the default) or "level". Raids keep their order.
function Nav.GetDungeonSort()
	local db = DB()
	local nav = db and db.nav
	return nav and nav.dungeonSort == "level" and "level" or "name"
end

function Nav.SetDungeonSort(key)
	if key ~= "name" and key ~= "level" then return false end
	local db = DB()
	if not db then return false end
	db.nav = db.nav or {}
	db.nav.dungeonSort = key
	if Nav.active then Nav.dirty = true end -- the tree is built again at the next frame
	return true
end

-- The height of the loot rows in the Forever Bronze layout: "compact" (the default, one line) or "normal" (two lines).
-- It applies when the interface is loaded, like the theme, because the rows are measured when the first window is
-- built. Only a theme with that layout has the choice (RowSizeApplies).
function Nav.GetRowSize()
	local db = DB()
	local nav = db and db.nav
	return nav and nav.rowSize == "normal" and "normal" or "compact"
end

function Nav.RowSizeApplies()
	if Nav.GetStyle() ~= "nav" then return false end
	local def = Theme.themes[Theme.GetKey()]
	return def ~= nil and def.layout == "foreverbronze"
end

function Nav.SetRowSize(key)
	if key ~= "compact" and key ~= "normal" then return false end
	local db = DB()
	if not db then return false end
	db.nav = db.nav or {}
	if Nav.GetRowSize() == key then return true end
	db.nav.rowSize = key
	if Nav.active and _G.StaticPopup_Show then _G.StaticPopup_Show("ATLASLOOT_RELOAD_THEME") end
	return true
end

function Nav.SetTheme(key)
	if not Theme.themes[key] then return false end
	return Nav.SetLook(key)
end

function Nav.Init()
	_G.StaticPopupDialogs["ATLASLOOT_RELOAD_THEME"] = {
		text = AL["The AtlasLoot look changes after the interface is reloaded."],
		button1 = _G.RELOADUI or "Reload UI",
		button2 = _G.CANCEL or "Cancel",
		OnAccept = function() _G.ReloadUI() end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}
	AtlasLoot.SlashCommands:Add("theme", function(arg)
		arg = arg and slower(arg) or ""
		if Theme.themes[arg] or arg == Theme.LEGACY then
			if not Nav.SetLook(arg) then return end
			AtlasLoot:Print(sformat(AL["Theme: %s."], LookName(arg)))
		else
			local keys = {}
			for i = 1, #Theme.order do keys[#keys + 1] = Theme.order[i] end
			keys[#keys + 1] = Theme.LEGACY
			AtlasLoot:Print(sformat(AL["Theme: %s. Use /al theme <%s>."], LookName(Nav.GetLook()), table.concat(keys, "|")))
		end
	end, AL["/al theme <name> - Switch the look of the AtlasLoot windows."])
	_G.StaticPopupDialogs["ATLASLOOT_RELOAD_STYLE"] = {
		text = AL["The AtlasLoot window style changes after the interface is reloaded."],
		button1 = _G.RELOADUI or "Reload UI",
		button2 = _G.CANCEL or "Cancel",
		OnAccept = function() _G.ReloadUI() end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}
	AtlasLoot.SlashCommands:Add("style", function(arg)
		arg = arg and slower(arg) or ""
		if arg ~= "nav" and arg ~= "legacy" then
			AtlasLoot:Print(sformat(AL["Window style: %s. Use /al style nav or /al style legacy."], Nav.GetStyle()))
		elseif Nav.GetStyle() == arg then
			AtlasLoot:Print(sformat(AL["Window style: %s. Use /al style nav or /al style legacy."], arg))
		else
			Nav.SetStyle(arg)
		end
	end, AL["/al style <nav|legacy> - Switch between the Atlas Nav and the classic window."])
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
	Solid = Solid, Label = Label, Icon = Icon, Panel = Panel, Box = Box, Accent = Accent,
	ShowTip = ShowTip, HideTip = HideTip, Plain = Plain, OpenDropdown = OpenDropdown, MaskTexture = MaskTexture,
	SetFont = SetFont, SetIcon = SetIcon, RefreshIcons = RefreshIcons, CreateInfoButton = CreateInfoButton, HideLegacyInfo = HideLegacyInfo, ShowLegacyInfo = ShowLegacyInfo,
}

AtlasLoot:AddInitFunc(Nav.Init)
