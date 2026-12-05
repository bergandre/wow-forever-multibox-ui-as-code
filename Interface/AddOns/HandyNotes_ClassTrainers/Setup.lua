local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local CLASSES, KINDS = ns.CLASSES, ns.KINDS
local format, ipairs, pairs, floor, min, max = string.format, ipairs, pairs, math.floor, math.min, math.max

local S = {
	TITLE = "Class Trainers Setup",
	SUBTITLE = "First-time setup",
	STEP = "Step %d of %d",
	BACK = "Back",
	NEXT = "Next",
	FINISH = "Finish",
	SKIP = "Skip setup",

	ICONS_TITLE = "How should the trainers look?",
	ICONS_TEXT = "Pick a size and an opacity for the trainer icons. The preview shows them on your map.",
	SIZE = "Icon size",
	OPACITY = "Icon opacity",

	MINIMAP_TITLE = "Show trainers on the minimap?",
	MINIMAP_TEXT = "Trainers close to you show up on your minimap while you travel.",
	MINIMAP_YES = "Yes, show them on the minimap",
	MINIMAP_NO = "No, only on the world map",

	CONTINENT_TITLE = "Show trainers on the continent maps?",
	CONTINENT_TEXT = "Trainers can also show on the Kalimdor and Eastern Kingdoms maps. Those maps get busy, so this works best with \"Only my class\".",
	CONTINENT_YES = "Yes, show them on the continent maps",
	CONTINENT_NO = "No, only on zone and city maps",

	MYCLASS_TITLE = "Only show trainers for your class?",
	MYCLASS_TEXT = "Each of your characters then only sees the trainers for its own class.",
	MYCLASS_YES = "Yes, only %s trainers",
	MYCLASS_NO = "No, let me pick the classes",

	CLASSES_TITLE = "Which classes do you want to see?",
	CLASSES_TEXT = "Trainers for the classes you tick show up on your maps.",
	ALL = "All",
	NONE = "None",
	CLASSES_EMPTY = "Pick at least one class.",

	SPECIAL_TITLE = "Show the special trainers?",
	SPECIAL_TEXT = "These trainers teach something other than class spells and show up together with their class. Untick them all to hide them.",

	DONE_TITLE = "You're all set!",
	DONE_TEXT = "Here's what you picked. Change it any time with /classtrainers, or in HandyNotes under Plugins, Class Trainers.",
	SUMMARY_ICONS = "Icons: %d%% size, %d%% opacity",
	SUMMARY_MINIMAP = "Minimap: %s",
	SUMMARY_CONTINENT = "Continent maps: %s",
	SUMMARY_CLASSES = "Classes: %s",
	SUMMARY_ONLY = "only your class (%s)",
	SUMMARY_ALL = "all classes",
	SUMMARY_SPECIAL = "Special trainers: %s",
	YES = "Yes",
	NO = "No",
	NOTHING = "none",

	DONE_CHAT = "You're all set. Type /classtrainers to change your settings.",
	SKIPPED_CHAT = "Setup skipped. Type /classtrainers setup to run it any time.",
	CLOSED_CHAT = "Setup closed, nothing was changed.",
}

local WIDTH, HEIGHT = 560, 500
local PAD = 18
local PAGE_WIDTH = WIDTH - 10 - 2 * PAD
local SETTINGS = { "icon_scale", "icon_alpha", "minimap", "continent", "myClassOnly", "otherFaction", "pet", "demon", "portal" }
-- The windowed world map shows a city at about this size, so pins look as big next to the map as they do in game.
local CITY_ZOOM, MINIMAP_ZOOM = 0.75, 1.6

local frame, pages, current, answers

local function Round(value)
	return floor(value * 20 + 0.5) / 20
end

local function Click()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end

---------------------------------------------------------
-- Pins drawn by the setup screen, styled like the map pins

local function CreatePin(parent)
	local pin = CreateFrame("Frame", nil, parent)
	pin.texture = pin:CreateTexture(nil, "OVERLAY")
	pin.texture:SetAllPoints()
	return pin
end

-- The previews always show the pins with their ring, whatever the "ring" setting is.
local WITH_RING = { ring = true }

local function ShowPin(pin, node, size, alpha)
	pin:SetSize(size, size)
	pin:SetAlpha(alpha or 1)
	ns.SetIcon(pin.texture, ns.RingIcon(node.class))
	ns.Decorate(pin, node, size, WITH_RING)
	pin:Show()
end

local function HandyNotesSetting(key)
	local profile = HandyNotes.db and HandyNotes.db.profile
	return profile and profile[key] or 1
end

---------------------------------------------------------
-- Map previews: real map art with the trainers on it, laid out the way the world map lays out its tiles

local function CreatePreview(parent, width, height, round)
	local holder = CreateFrame("Frame", nil, parent, not round and "InsetFrameTemplate" or nil)
	holder:SetSize(width, height)
	-- Round previews copy Forever's minimap: a 198 wide map inside the 253 wide minimap ring.
	local pad = round and floor(width * (1 - 198 / 253) / 2 + 0.5) or 3
	holder.viewW, holder.viewH, holder.round = width - 2 * pad, height - 2 * pad, round

	local view = CreateFrame("Frame", nil, holder)
	view:SetPoint("TOPLEFT", pad, -pad)
	view:SetPoint("BOTTOMRIGHT", -pad, pad)
	view:SetClipsChildren(true)
	holder.view = view

	holder.background = view:CreateTexture(nil, "BACKGROUND")
	holder.background:SetAllPoints()
	holder.background:SetColorTexture(0.12, 0.1, 0.07, 1)

	holder.canvas = CreateFrame("Frame", nil, view)
	holder.pinLayer = CreateFrame("Frame", nil, holder.canvas)
	holder.pinLayer:SetAllPoints()
	holder.tiles, holder.pins = {}, {}

	local overlay = CreateFrame("Frame", nil, holder)
	overlay:SetAllPoints(holder)
	overlay:SetFrameLevel(view:GetFrameLevel() + 10)
	holder.overlay = overlay

	if round then
		local mask = view:CreateMaskTexture()
		mask:SetAtlas("ui-hud-minimap-frame-generic-mask")
		mask:SetAllPoints(view)
		holder.mask = mask
		holder.background:AddMaskTexture(mask)
		local border = overlay:CreateTexture(nil, "OVERLAY")
		border:SetAtlas("UI-HUD-Minimap-Frame")
		border:SetAllPoints(holder)
		holder.border = border
	else
		holder.label = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		holder.label:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", 8, 6)
		holder.label:SetShadowOffset(1, -1)
	end
	return holder
end

-- Shows `uiMapID` at `zoom`, centred on x, y (0-1). Returns the size of the map at that zoom.
local function ShowMapArt(holder, uiMapID, x, y, zoom)
	local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(uiMapID)
	local layer = layers and layers[1]
	local files = layer and C_Map.GetMapArtLayerTextures(uiMapID, 1)
	local canvas = holder.canvas
	if not (layer and files and #files > 0) then
		for _, tile in ipairs(holder.tiles) do tile:Hide() end
		canvas:SetSize(holder.viewW, holder.viewH)
		canvas:ClearAllPoints()
		canvas:SetPoint("TOPLEFT")
		return holder.viewW, holder.viewH, 0, 0
	end

	local width, height = layer.layerWidth * zoom, layer.layerHeight * zoom
	local left = min(0, max(holder.viewW - width, holder.viewW / 2 - x * width))
	local top = min(0, max(holder.viewH - height, holder.viewH / 2 - y * height))
	canvas:SetSize(width, height)
	canvas:ClearAllPoints()
	canvas:SetPoint("TOPLEFT", holder.view, "TOPLEFT", left, -top)

	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	local rows = math.ceil(layer.layerHeight / layer.tileHeight)
	local tileW, tileH = layer.tileWidth * zoom, layer.tileHeight * zoom
	local count = 0
	for row = 1, rows do
		for col = 1, cols do
			count = count + 1
			local tile = holder.tiles[count]
			if not tile then
				tile = canvas:CreateTexture(nil, "BACKGROUND", nil, 1)
				if holder.mask then tile:AddMaskTexture(holder.mask) end
				holder.tiles[count] = tile
			end
			tile:SetTexture(files[(row - 1) * cols + col], nil, nil, "TRILINEAR")
			tile:SetSize(tileW, tileH)
			tile:ClearAllPoints()
			tile:SetPoint("TOPLEFT", canvas, "TOPLEFT", (col - 1) * tileW, -(row - 1) * tileH)
			tile:Show()
		end
	end
	for i = count + 1, #holder.tiles do holder.tiles[i]:Hide() end
	return width, height, left, top
end

-- spots: { { x = 0-1, y = 0-1, node = node }, ... } on the map shown.
local function ShowPins(holder, spots, size, alpha, mapW, mapH, left, top)
	local n = 0
	local radius = holder.round and holder.viewW / 2 - size or nil
	for _, spot in ipairs(spots) do
		local px, py = spot.x * mapW, spot.y * mapH
		local vx, vy = px + left, py + top
		local inside
		if radius then
			local dx, dy = vx - holder.viewW / 2, vy - holder.viewH / 2
			inside = dx * dx + dy * dy <= radius * radius
		else
			inside = vx > -size and vy > -size and vx < holder.viewW + size and vy < holder.viewH + size
		end
		if inside then
			n = n + 1
			local pin = holder.pins[n]
			if not pin then
				pin = CreatePin(holder.pinLayer)
				holder.pins[n] = pin
			end
			pin:ClearAllPoints()
			pin:SetPoint("CENTER", holder.canvas, "TOPLEFT", px, -py)
			ShowPin(pin, spot.node, size, alpha)
		end
	end
	for i = n + 1, #holder.pins do holder.pins[i]:Hide() end
	return n
end

local CAPITALS = { A = { 1453, 1455, 1457 }, H = { 1454, 1456, 1458 } }
local NEUTRAL_START = 2521 -- Zephras Isle, where the Skyborne start before they pick a side

local function SortedCoords(nodes)
	local coords = {}
	for coord in pairs(nodes) do coords[#coords + 1] = coord end
	table.sort(coords)
	return coords
end

-- The capital (or Zephras Isle) where the player's own class trainers are, centred on them.
local function HomeSpot()
	local class, side = ns.PlayerClass(), ns.PlayerSide()
	local maps = CAPITALS[side] or { NEUTRAL_START }
	local fallback
	for _, mapID in ipairs(maps) do
		local nodes = ns.points[mapID]
		if nodes then
			local sx, sy, n, ax, ay, an = 0, 0, 0, 0, 0, 0
			for coord, node in pairs(nodes) do
				local x, y = HandyNotes:getXY(coord)
				ax, ay, an = ax + x, ay + y, an + 1
				if node.class == class and not node.kind and (node.side == "N" or node.side == side or not side) then
					sx, sy, n = sx + x, sy + y, n + 1
				end
			end
			if n > 0 then return mapID, sx / n, sy / n end
			if not fallback and an > 0 then fallback = { mapID, ax / an, ay / an } end
		end
	end
	if fallback then return fallback[1], fallback[2], fallback[3] end
	return maps[1], 0.5, 0.5
end

local function CitySpots(mapID, settings)
	local spots = {}
	local nodes = ns.points[mapID] or {}
	for _, coord in ipairs(SortedCoords(nodes)) do
		local node = nodes[coord]
		if ns.IsVisible(node, settings) then
			local x, y = HandyNotes:getXY(coord)
			spots[#spots + 1] = { x = x, y = y, node = node }
		end
	end
	return spots
end

local function MapName(mapID)
	local info = C_Map.GetMapInfo(mapID)
	return info and info.name or ""
end

local function ShowCity(holder, settings, zoom, minimap)
	local mapID, x, y = HomeSpot()
	local mapW, mapH, left, top = ShowMapArt(holder, mapID, x, y, zoom)
	local size, alpha
	if minimap then
		size = 12 * HandyNotesSetting("icon_scale_minimap") * settings.icon_scale
		alpha = HandyNotesSetting("icon_alpha_minimap") * settings.icon_alpha
	else
		size = 12 * HandyNotesSetting("icon_scale") * settings.icon_scale
		alpha = HandyNotesSetting("icon_alpha") * settings.icon_alpha
	end
	local spots = (not minimap or settings.minimap) and CitySpots(mapID, settings) or {}
	local shown = ShowPins(holder, spots, size, min(alpha, 1), mapW, mapH, left, top)
	if holder.label then holder.label:SetText(MapName(mapID)) end
	return shown
end

-- Every trainer on a continent, moved from its zone map onto the continent map (worked out once per continent).
local continentCache = {}

local function ContinentTrainers(continentMapID)
	local cached = continentCache[continentMapID]
	if cached then return cached end
	cached = {}
	continentCache[continentMapID] = cached
	if not (CreateVector2D and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos) then return cached end
	local mapIDs = {}
	for mapID in pairs(ns.points) do mapIDs[#mapIDs + 1] = mapID end
	table.sort(mapIDs)
	for _, mapID in ipairs(mapIDs) do
		local nodes = ns.points[mapID]
		for _, coord in ipairs(SortedCoords(nodes)) do
			local x, y = HandyNotes:getXY(coord)
			local continentID, world = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
			if continentID and world then
				local onMap, pos = C_Map.GetMapPosFromWorldPos(continentID, world, continentMapID)
				if onMap == continentMapID and pos then
					local cx, cy = pos:GetXY()
					if cx > 0 and cx < 1 and cy > 0 and cy < 1 then
						cached[#cached + 1] = { x = cx, y = cy, node = nodes[coord] }
					end
				end
			end
		end
	end
	return cached
end

local function ContinentSpots(continentMapID, settings)
	local spots = {}
	for _, spot in ipairs(ContinentTrainers(continentMapID)) do
		if ns.IsVisible(spot.node, settings) then spots[#spots + 1] = spot end
	end
	return spots
end

local function ContinentOf(mapID)
	local info = C_Map.GetMapInfo(mapID)
	for _ = 1, 8 do
		if not info then return nil end
		if info.mapType == Enum.UIMapType.Continent then return info.mapID end
		info = info.parentMapID and info.parentMapID ~= 0 and C_Map.GetMapInfo(info.parentMapID)
	end
end

local function ShowContinent(holder, settings)
	local home, hx, hy = HomeSpot()
	local continent = ContinentOf(home)
	if not continent then
		return ShowCity(holder, settings, CITY_ZOOM)
	end
	local cx, cy = 0.5, 0.5
	if CreateVector2D and C_Map.GetWorldPosFromMapPos then
		local continentID, world = C_Map.GetWorldPosFromMapPos(home, CreateVector2D(hx, hy))
		local onMap, pos = continentID and C_Map.GetMapPosFromWorldPos(continentID, world, continent)
		if onMap == continent and pos then cx, cy = pos:GetXY() end
	end
	local mapW, mapH, left, top = ShowMapArt(holder, continent, cx, cy, 1.0)
	local spots = settings.continent and ContinentSpots(continent, settings) or {}
	local size = 12 * HandyNotesSetting("icon_scale") * settings.icon_scale
	local alpha = min(HandyNotesSetting("icon_alpha") * settings.icon_alpha, 1)
	holder.label:SetText(MapName(continent))
	return ShowPins(holder, spots, size, alpha, mapW, mapH, left, top)
end

---------------------------------------------------------
-- Controls

local function NewText(parent, font, text)
	local fs = parent:CreateFontString(nil, "ARTWORK", font)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	if text then fs:SetText(text) end
	return fs
end

local function NewPage(key, title, text)
	local page = CreateFrame("Frame", nil, frame.Inset)
	page:SetPoint("TOPLEFT", PAD, -PAD)
	page:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	page:Hide()
	page.key = key
	page.Title = NewText(page, "GameFontNormalLarge", title)
	page.Title:SetPoint("TOPLEFT")
	page.Title:SetWidth(PAGE_WIDTH)
	page.Text = NewText(page, "GameFontHighlight", text)
	page.Text:SetPoint("TOPLEFT", page.Title, "BOTTOMLEFT", 0, -8)
	page.Text:SetWidth(PAGE_WIDTH)
	page.Text:SetSpacing(2)
	pages[#pages + 1] = page
	return page
end

local Update

-- Two radio buttons answering a yes/no question about `key`.
local function NewQuestion(page, key, yesText, noText, y)
	local radios = {}
	for i, value in ipairs({ true, false }) do
		local radio = CreateFrame("CheckButton", nil, page, "UIRadioButtonTemplate")
		radio:SetPoint("TOPLEFT", page, "TOPLEFT", 4, y - (i - 1) * 26)
		radio.text:SetFontObject("GameFontHighlight")
		radio.text:SetText(value and yesText or noText)
		radio:SetHitRectInsets(0, -300, -4, -4)
		radio.value = value
		radio:SetScript("OnClick", function()
			Click()
			answers[key] = value
			Update()
		end)
		radios[i] = radio
	end
	page.radios, page.questionKey = radios, key
	return radios
end

local function RefreshQuestion(page)
	for _, radio in ipairs(page.radios) do
		radio:SetChecked(answers[page.questionKey] == radio.value)
	end
end

local function NewCheck(parent, onClick)
	local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	check:SetSize(28, 28)
	check:SetScript("OnClick", function(self)
		Click()
		onClick(self:GetChecked() and true or false)
		Update()
	end)
	return check
end

local function NewSlider(page, label, y, minValue, maxValue, steps, onChange)
	local text = NewText(page, "GameFontNormal", label)
	text:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y)
	local slider = CreateFrame("Frame", nil, page, "MinimalSliderWithSteppersTemplate")
	slider:SetSize(300, 40)
	slider:SetPoint("LEFT", text, "LEFT", 130, 0)
	slider.minValue, slider.maxValue, slider.steps = minValue, maxValue, steps
	slider.formatters = {
		[MinimalSliderWithSteppersMixin.Label.Right] = function(value) return format("%d%%", value * 100 + 0.5) end,
	}
	slider.onChange = onChange
	slider.label = text
	return slider
end

local function SetSlider(slider, value)
	slider.updating = true
	slider:Init(value, slider.minValue, slider.maxValue, slider.steps, slider.formatters)
	slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, newValue)
		if not slider.updating then slider.onChange(newValue) end
	end, slider)
	slider.updating = nil
end

---------------------------------------------------------
-- Pages

local function BuildIconsPage()
	local page = NewPage("icons", S.ICONS_TITLE, S.ICONS_TEXT)
	page.preview = CreatePreview(page, PAGE_WIDTH, 214)
	page.preview:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -64)
	page.size = NewSlider(page, S.SIZE, -300, 0.5, 3, 25, function(value)
		answers.icon_scale = Round(value)
		Update()
	end)
	page.opacity = NewSlider(page, S.OPACITY, -340, 0.1, 1, 18, function(value)
		answers.icon_alpha = Round(value)
		Update()
	end)
	function page:OnShow()
		SetSlider(self.size, answers.icon_scale)
		SetSlider(self.opacity, answers.icon_alpha)
	end
	function page:Refresh()
		ShowCity(self.preview, answers, CITY_ZOOM)
	end
end

local function BuildMinimapPage()
	local page = NewPage("minimap", S.MINIMAP_TITLE, S.MINIMAP_TEXT)
	NewQuestion(page, "minimap", S.MINIMAP_YES, S.MINIMAP_NO, -66)
	page.preview = CreatePreview(page, 236, 236, true)
	page.preview:SetPoint("TOP", page, "TOP", 0, -124)
	function page:Refresh()
		RefreshQuestion(self)
		ShowCity(self.preview, answers, MINIMAP_ZOOM, true)
	end
end

local function BuildContinentPage()
	local page = NewPage("continent", S.CONTINENT_TITLE, S.CONTINENT_TEXT)
	NewQuestion(page, "continent", S.CONTINENT_YES, S.CONTINENT_NO, -82)
	page.preview = CreatePreview(page, PAGE_WIDTH, 210)
	page.preview:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -144)
	function page:Refresh()
		RefreshQuestion(self)
		ShowContinent(self.preview, answers)
	end
end

local function BuildMyClassPage()
	local page = NewPage("myclass", S.MYCLASS_TITLE, S.MYCLASS_TEXT)
	NewQuestion(page, "myClassOnly", S.MYCLASS_YES, S.MYCLASS_NO, -66)
	page.preview = CreatePreview(page, PAGE_WIDTH, 230)
	page.preview:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -126)
	function page:Refresh()
		self.radios[1].text:SetFormattedText(S.MYCLASS_YES, ns.ColoredClassName(ns.PlayerClass() or "WARRIOR"))
		RefreshQuestion(self)
		ShowCity(self.preview, answers, CITY_ZOOM)
	end
end

local function BuildClassesPage()
	local page = NewPage("classes", S.CLASSES_TITLE, S.CLASSES_TEXT)
	page.checks = {}
	for i, class in ipairs(CLASSES) do
		local col, row = (i - 1) % 3, floor((i - 1) / 3)
		local check = NewCheck(page, function(checked) answers.classes[class] = checked end)
		check:SetPoint("TOPLEFT", page, "TOPLEFT", col * 172, -56 - row * 40)
		local pin = CreatePin(page)
		pin:SetPoint("LEFT", check, "RIGHT", 2, 0)
		ShowPin(pin, { class = class }, 30)
		check.Text:ClearAllPoints()
		check.Text:SetPoint("LEFT", pin, "RIGHT", 6, 0)
		check.Text:SetFontObject("GameFontHighlight")
		check.Text:SetText(ns.ColoredClassName(class))
		check:SetHitRectInsets(0, -120, 0, 0)
		check.class = class
		page.checks[i] = check
	end
	page.all = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	page.all:SetSize(90, 22)
	page.all:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -180)
	page.all:SetText(S.ALL)
	page.all:SetScript("OnClick", function()
		Click()
		for _, class in ipairs(CLASSES) do answers.classes[class] = true end
		Update()
	end)
	page.none = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	page.none:SetSize(90, 22)
	page.none:SetPoint("LEFT", page.all, "RIGHT", 8, 0)
	page.none:SetText(S.NONE)
	page.none:SetScript("OnClick", function()
		Click()
		for _, class in ipairs(CLASSES) do answers.classes[class] = false end
		Update()
	end)
	page.warning = NewText(page, "GameFontRed", S.CLASSES_EMPTY)
	page.warning:SetPoint("LEFT", page.none, "RIGHT", 14, 0)
	page.preview = CreatePreview(page, PAGE_WIDTH, 152)
	page.preview:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -214)
	function page:Skip()
		return answers.myClassOnly
	end
	function page:Valid()
		for _, class in ipairs(CLASSES) do
			if answers.classes[class] then return true end
		end
		return false
	end
	function page:Refresh()
		for _, check in ipairs(self.checks) do
			check:SetChecked(answers.classes[check.class] and true or false)
		end
		self.warning:SetShown(not self:Valid())
		ShowCity(self.preview, answers, CITY_ZOOM)
	end
end

local function BuildSpecialPage()
	local page = NewPage("special", S.SPECIAL_TITLE, S.SPECIAL_TEXT)
	page.checks, page.pins = {}, {}
	for i, kind in ipairs(KINDS) do
		local check = NewCheck(page, function(checked) answers[kind] = checked end)
		check:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -72 - (i - 1) * 46)
		local pin = CreatePin(page)
		pin:SetPoint("LEFT", check, "RIGHT", 2, 0)
		page.pins[kind] = pin
		ShowPin(pin, { class = ns.KIND_CLASS[kind], kind = kind, side = ns.PlayerSide() or "A" }, 36)
		check.Text:ClearAllPoints()
		check.Text:SetPoint("BOTTOMLEFT", pin, "RIGHT", 8, 1)
		check.Text:SetFontObject("GameFontHighlight")
		check.Text:SetText(ns.KIND_NAME[kind])
		local note = NewText(page, "GameFontDisableSmall", ns.KIND_NOTE[kind])
		note:SetPoint("TOPLEFT", pin, "RIGHT", 8, -3)
		check:SetHitRectInsets(0, -260, -4, -4)
		check.kind = kind
		page.checks[i] = check
	end
	page.preview = CreatePreview(page, PAGE_WIDTH, 152)
	page.preview:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -214)
	function page:Refresh()
		for _, check in ipairs(self.checks) do
			check:SetChecked(answers[check.kind] and true or false)
			-- Portal trainers show the portal to your own capital.
			ShowPin(self.pins[check.kind], { class = ns.KIND_CLASS[check.kind], kind = check.kind, side = ns.PlayerSide() or "A" }, 36)
		end
		ShowCity(self.preview, answers, CITY_ZOOM)
	end
end

local function Summary()
	local function yesNo(value) return value and S.YES or S.NO end
	local classes
	if answers.myClassOnly then
		classes = format(S.SUMMARY_ONLY, ns.ColoredClassName(ns.PlayerClass() or "WARRIOR"))
	else
		local picked, all = {}, true
		for _, class in ipairs(CLASSES) do
			if answers.classes[class] then picked[#picked + 1] = ns.ColoredClassName(class) else all = false end
		end
		classes = all and S.SUMMARY_ALL or table.concat(picked, ", ")
	end
	local special = {}
	for _, kind in ipairs(KINDS) do
		if answers[kind] then special[#special + 1] = ns.KIND_NAME[kind] end
	end
	return {
		format(S.SUMMARY_ICONS, answers.icon_scale * 100 + 0.5, answers.icon_alpha * 100 + 0.5),
		format(S.SUMMARY_MINIMAP, yesNo(answers.minimap)),
		format(S.SUMMARY_CONTINENT, yesNo(answers.continent)),
		format(S.SUMMARY_CLASSES, classes),
		format(S.SUMMARY_SPECIAL, #special > 0 and table.concat(special, ", ") or S.NOTHING),
	}
end

local function BuildDonePage()
	local page = NewPage("done", S.DONE_TITLE, S.DONE_TEXT)
	page.lines = {}
	for i = 1, 5 do
		local line = NewText(page, "GameFontHighlight")
		line:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -70 - (i - 1) * 20)
		line:SetWidth(PAGE_WIDTH - 10)
		line:SetWordWrap(false)
		page.lines[i] = line
	end
	page.preview = CreatePreview(page, PAGE_WIDTH, 186)
	page.preview:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -178)
	function page:Refresh()
		for i, text in ipairs(Summary()) do
			self.lines[i]:SetText("|cffffd100-|r " .. text)
		end
		ShowCity(self.preview, answers, CITY_ZOOM)
	end
end

---------------------------------------------------------
-- Wizard

local function Sequence()
	local sequence = {}
	for _, page in ipairs(pages) do
		if not (page.Skip and page:Skip()) then sequence[#sequence + 1] = page end
	end
	return sequence
end

local function Position(sequence, page)
	for i, p in ipairs(sequence) do
		if p == page then return i end
	end
	return 1
end

function Update()
	if not (frame and current) then return end
	current:Refresh()
	local sequence = Sequence()
	local i = Position(sequence, current)
	frame.Step:SetFormattedText(S.STEP, i, #sequence)
	frame.Back:SetEnabled(i > 1)
	frame.Next:SetText(i == #sequence and S.FINISH or S.NEXT)
	frame.Next:SetEnabled(not current.Valid or current:Valid())
end

local function ShowPage(page)
	current = page
	for _, p in ipairs(pages) do p:SetShown(p == page) end
	if page.OnShow then page:OnShow() end
	Update()
end

local function Apply()
	local profile = ns.db.profile
	for _, key in ipairs(SETTINGS) do profile[key] = answers[key] end
	if not answers.myClassOnly then
		for _, class in ipairs(CLASSES) do profile.classes[class] = answers.classes[class] and true or false end
	end
	ns.db.global.setupDone = true
	frame.finished = true
	frame:Hide()
	ns:Refresh()
	ns.NotifyOptions()
	ns.Print(S.DONE_CHAT)
end

local function Step(delta)
	local sequence = Sequence()
	local i = Position(sequence, current)
	if delta > 0 and i == #sequence then
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		Apply()
		return
	end
	local page = sequence[i + delta]
	if page then
		Click()
		ShowPage(page)
	end
end

local function OnHide(self)
	if self.restarting then return end
	PlaySound(SOUNDKIT.IG_MAINMENU_CLOSE)
	if self.finished then return end
	if ns.db then ns.db.global.setupDone = true end
	ns.Print(self.firstRun and S.SKIPPED_CHAT or S.CLOSED_CHAT)
end

local function NewButton(text, onClick)
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetSize(116, 22)
	button:SetText(text)
	button:SetScript("OnClick", onClick)
	return button
end

local function CreateSetupFrame()
	frame = CreateFrame("Frame", "HandyNotesClassTrainersSetup", UIParent, "ButtonFrameTemplate")
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
	-- The same layer as the HandyNotes options window, where "Run setup again" is, so the setup can open on top of it.
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetScript("OnHide", OnHide)
	frame:SetTitle(S.TITLE)
	tinsert(UISpecialFrames, frame:GetName())

	frame.Subtitle = NewText(frame, "GameFontHighlightSmall", S.SUBTITLE)
	frame.Subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", 66, -38)
	frame.Step = NewText(frame, "GameFontNormalSmall")
	frame.Step:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -38)
	frame.Step:SetJustifyH("RIGHT")

	frame.Next = NewButton(S.NEXT, function() Step(1) end)
	frame.Next:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 4)
	frame.Back = NewButton(S.BACK, function() Step(-1) end)
	frame.Back:SetPoint("RIGHT", frame.Next, "LEFT", -4, 0)
	frame.Skip = NewButton(S.SKIP, function() frame:Hide() end)
	frame.Skip:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 4, 4)

	pages = {}
	BuildIconsPage()
	BuildMinimapPage()
	BuildContinentPage()
	BuildMyClassPage()
	BuildClassesPage()
	BuildSpecialPage()
	BuildDonePage()
end

local function CopySettings(profile)
	local copy = { classes = {} }
	for _, key in ipairs(SETTINGS) do copy[key] = profile[key] end
	for _, class in ipairs(CLASSES) do copy.classes[class] = profile.classes[class] and true or false end
	return copy
end

function ns.OpenSetup(firstRun)
	if not ns.db then return end
	answers = CopySettings(ns.db.profile)
	if not frame then CreateSetupFrame() end
	if frame:IsShown() then
		frame.restarting = true
		frame:Hide()
		frame.restarting = nil
	end
	frame.finished = false
	frame.firstRun = firstRun and true or false
	frame.Skip:SetText(firstRun and S.SKIP or CANCEL or "Cancel")
	frame:SetPortraitToClassIcon(ns.PlayerClass() or "WARRIOR")
	frame:Show()
	frame:Raise()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPEN)
	ShowPage(Sequence()[1])
end

function ns.GetSetupFrame()
	return frame
end

---------------------------------------------------------
-- First login

local watcher = CreateFrame("Frame")

local function OpenWhenReady()
	if not ns.db or ns.db.global.setupDone or (frame and frame:IsShown()) then return end
	if InCombatLockdown() then
		watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	ns.OpenSetup(true)
end

watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(self, event)
	self:UnregisterEvent(event)
	if event == "PLAYER_ENTERING_WORLD" then
		C_Timer.After(3, OpenWhenReady)
	else
		OpenWhenReady()
	end
end)
