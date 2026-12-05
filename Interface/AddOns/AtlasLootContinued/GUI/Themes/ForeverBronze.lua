-- ----------------------------------------------------------------------------
-- Theme "Forever Bronze": the look of the game's own panels in World of Warcraft: Forever. A bevelled bronze frame,
-- brown panels, gold titles, framed game icons for the modules and the loot, the client's own close button, the client's font.
--
-- It is made for the layout "foreverbronze" of Nav.lua (see NavTheme.lua): a title bar with a round medallion, the
-- module tabs on the right edge outside the frame, the tree and the main area as two panels, a header strip with the
-- page title and the difficulty drop-down. The icons are the game's own
-- (Interface\Icons\<name>), so the addon ships no picture for them. If a client has no file of that name the tab shows
-- the game's missing texture; change the name here, nothing else has to move.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local Theme = AtlasLoot.GUI.NavTheme
local AL = AtlasLoot.Locales
if not Theme then return end

local ICONS = "Interface\\Icons\\"
local BLACK = { 0, 0, 0, 1 }

Theme.Register("foreverbronze", {
	name = AL["Forever Bronze"],
	description = AL["A bronze frame, brown panels and gold titles, like the game's own panels. Uses the game's font and icons."],

	layout = "foreverbronze",
	-- the window frame, the two panels, the title bar with its portrait, the close button and the tabs are the game's own
	-- (GUI\NavChrome.lua); the frame rings and the colours below are for the parts drawn by Nav.lua when that is not possible
	chrome = "blizzard",
	font = "game",
	accentLocked = true,
	accent = { r = 0.94, g = 0.765, b = 0.235 },
	maxRadius = 3,

	-- from the window outwards: black, three bronze bands, black
	frame = {
		{ 1, BLACK },
		{ 2, { 0.43, 0.36, 0.27, 1 } },
		{ 2, { 0.29, 0.23, 0.17, 1 } },
		{ 2, { 0.165, 0.125, 0.094, 1 } },
		{ 1, BLACK },
	},

	rail = "slot",
	railIcons = {
		DungeonsAndRaids = ICONS.."INV_Misc_Head_Dragon_Black",
		Collections = ICONS.."Ability_Mount_RidingHorse",
		Crafting = ICONS.."Trade_BlackSmithing",
		Factions = ICONS.."INV_Banner_02",
		PvP = ICONS.."Ability_DualWield",
		BiS = ICONS.."INV_Crown_01",
		Upgrades = ICONS.."Spell_ChargePositive",
		favourites = ICONS.."INV_ValentinesCard01",
		settings = ICONS.."Trade_Engineering",
	},
	expander = "plusminus",
	plates = true,
	stripes = true,
	itemIcons = "slot",
	closeButton = "game",
	selScale = 1.9,
	selOutline = true,
	selBar = false,
	pressedSelect = true,

	colors = {
		bg        = { 0.090, 0.067, 0.047, 1 },
		rail      = { 0.059, 0.043, 0.027, 1 },
		panel     = { 0.110, 0.086, 0.059, 1 },
		line      = { 0.227, 0.176, 0.125, 1 },
		field     = { 0.051, 0.035, 0.024, 1 },
		guide     = { 0.227, 0.176, 0.125, 1 },
		edge      = { 0.365, 0.290, 0.204, 1 },
		text      = { 0.937, 0.890, 0.765, 1 },
		muted     = { 0.725, 0.659, 0.522, 1 },
		dim       = { 0.553, 0.494, 0.384, 1 },
		ink       = { 0.100, 0.070, 0.016, 1 },
		title     = { 0.940, 0.765, 0.235, 1 },
		inst      = { 0.940, 0.765, 0.235, 1 },
		instOpen  = { 1.000, 0.840, 0.300, 1 },
		plate     = { 0.286, 0.220, 0.137, 1 },
		plateEdge = { 0.494, 0.400, 0.275, 1 },
		slot      = { 0.140, 0.100, 0.067, 1 },
		slotEdge  = { 0.490, 0.400, 0.280, 1 },
		stripe    = { 1.000, 0.920, 0.750, 0.04 },
		titlebar  = { 0.120, 0.090, 0.063, 1 },
		hover     = { 1.000, 0.820, 0.200, 0.12 },
		fieldHover = { 0.170, 0.120, 0.075, 1 },
		tip       = { 0.075, 0.055, 0.039, 1 },
		closeFill = { 0.560, 0.165, 0.110, 1 },
		closeEdge = { 0.900, 0.750, 0.420, 1 },
		closeText = { 1.000, 0.910, 0.660, 1 },
		btnDown   = { 0.090, 0.063, 0.040, 1 },
		selTop    = { 0.463, 0.333, 0.122, 1 },
		selBottom = { 0.290, 0.200, 0.075, 1 },
	},
})
