-- ----------------------------------------------------------------------------
-- The favourites window in the Atlas Nav style.
--
-- Like the main window, this is a layer on top of the classic favourites window (Favourites_GUI.lua), not a copy:
-- the classic window keeps its equipment slots, model, item list and all of their logic, and this file restyles and
-- re-spaces it when AtlasLoot.db.GUI.style is "nav": a larger rounded dark window with room around everything, a
-- card for the equipment slots and one for the item list, the list dropdown, the global lists switch, the buttons
-- and the item ID field in the Atlas Nav look, and rounded slots with a quality coloured edge. The classic widgets
-- they replace stay in place, out of sight, and still hold the state. If restyling fails, the classic look is put
-- back.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local Nav = AtlasLoot.GUI and AtlasLoot.GUI.Nav
local Kit = Nav and Nav.Kit
local Favourites = AtlasLoot.Addons:GetAddon("Favourites")
if not Kit or not Favourites or not Favourites.GUI then return end
local GUI = Favourites.GUI
local AL = AtlasLoot.Locales

local type, ipairs, pairs, pcall, tostring, tonumber, select = type, ipairs, pairs, pcall, tostring, tonumber, select
local floor, mmax = math.floor, math.max
local CreateFrame = CreateFrame
local C, Solid, Label, Icon, Panel, Box, Accent = Kit.C, Kit.Solid, Kit.Label, Kit.Icon, Kit.Panel, Kit.Box, Kit.Accent
local WHITE = Kit.WHITE
local WindowBox, SkinClose = Kit.WindowBox, Kit.SkinClose

local FN = {}
GUI.NavStyle = FN

-- layout
local WIN_W, WIN_H = 700, 470
local HEADER_H = 40
local PAD = 14 -- around the cards, and inside them
local LEFT_W = 290 -- the equipment card
local GAP = 12 -- between the two cards
local STRIP_H = 44 -- the strips above and below the item list
local FIELD_H = 30
local ITEM_SIZE = 35 -- the classic item button size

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

-- ----------------------------------------------------------------------------
-- Pieces
-- ----------------------------------------------------------------------------
local function Field(parent, w, h)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	b.box = Box(b, { r = 8, fill = C.field, edge = C.edge })
	b:SetScript("OnEnter", function(self) self.box:SetFill(C.fieldHover[1], C.fieldHover[2], C.fieldHover[3], 1) end)
	b:SetScript("OnLeave", function(self) self.box:SetFill(C.field[1], C.field[2], C.field[3], 1) end)
	return b
end

local BUTTON_PARTS = { "Left", "Middle", "Right", "LeftSeparator", "RightSeparator", "Center" }
local STATE_TEXTURES = { "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }

local function HideButtonArt(btn)
	local name = btn.GetName and btn:GetName()
	for i = 1, #BUTTON_PARTS do
		local region = btn[BUTTON_PARTS[i]] or (name and _G[name..BUTTON_PARTS[i]])
		if region and region.SetAlpha then region:SetAlpha(0) end
	end
end

local function SetStateTextureAlpha(btn, alpha)
	for i = 1, #STATE_TEXTURES do
		local getter = btn[STATE_TEXTURES[i]]
		local texture = getter and getter(btn)
		if texture then texture:SetAlpha(alpha) end
	end
end

-- a classic text button as a rounded flat button
local function SkinButton(btn)
	HideButtonArt(btn)
	btn:SetNormalTexture("")
	btn:SetPushedTexture("")
	btn:SetDisabledTexture("")
	btn:SetHighlightTexture("")
	SetStateTextureAlpha(btn, 0)
	btn:SetHeight(28)
	local box = Box(btn, { r = 8, fill = C.field, edge = C.edge })
	btn:HookScript("OnEnter", function() box:SetFill(C.fieldHover[1], C.fieldHover[2], C.fieldHover[3], 1) end)
	btn:HookScript("OnLeave", function() box:SetFill(C.field[1], C.field[2], C.field[3], 1) end)
	local fs = btn.GetFontString and btn:GetFontString()
	if fs then
		Kit.SetFont(fs, 12)
		fs:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	end
	return box
end

-- An equipment slot or an item of the grid: a rounded square with a rounded icon, whose edge is the item's quality
-- colour (the classic quality frame is a square picture), and a rounded hover.
local function SkinSlot(b)
	if b.__navSlot or not b.icon then return end
	b.__navSlot = true
	b:SetHighlightTexture("")
	b.navBox = Box(b, { r = 8, fill = C.field, edge = C.edge })
	b.navHover = Panel(b, { r = 8, sub = 1 })
	b.navHover:SetColor(1, 1, 1, 0.10)
	b.navHover:Hide()
	b:HookScript("OnEnter", function(self) self.navHover:Show() end)
	b:HookScript("OnLeave", function(self) self.navHover:Hide() end)
	b.icon:ClearAllPoints()
	b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -4)
	b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 4)
	-- the icons (and the empty slot pictures) have a dark frame baked into their edge; crop it away
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.navMask = Kit.MaskTexture(b, b.icon)
	-- the number of favourites for the slot: small, and not shown at all when it is 0
	if b.count then
		Kit.SetFont(b.count, 10, "semibold", "OUTLINE")
		b.count:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		local setText = b.count.SetText
		b.count.SetText = function(self, value, ...)
			setText(self, value, ...)
			if (tonumber(value) or 1) == 0 then self:Hide() else self:Show() end
		end
		if (tonumber(b.count:GetText()) or 1) == 0 then b.count:Hide() end
	end
	if b.overlay then
		b.overlay.SetQualityBorder = function(_, quality)
			local color = quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
			if color then
				b.navBox:SetEdge(color.r, color.g, color.b, 1)
			else
				b.navBox:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
			end
		end
		b.overlay.Show = function() end
		b.overlay:Hide()
	end
	-- An empty slot shows the game's grey-brown silhouette; it is tinted to the blue grey of the window. An item keeps
	-- its own colours.
	local function Tint(self)
		if self.ItemID then
			self.icon:SetDesaturated(false)
			self.icon:SetVertexColor(1, 1, 1, 1)
		else
			self.navBox:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
			self.icon:SetDesaturated(true)
			self.icon:SetVertexColor(C.muted[1] * 1.15, C.muted[2] * 1.15, C.muted[3] * 1.15, 1)
		end
	end
	local setSlotItem = b.SetSlotItem
	if type(setSlotItem) == "function" then
		b.SetSlotItem = function(self, ...)
			setSlotItem(self, ...)
			Tint(self)
		end
	end
	Tint(b)
end

-- The buttons that appear over the model when the mouse is on it (zoom, move, rotate, reset): rounded flat buttons
-- with line icons. The strip behind them is hidden and not replaced: it can be wider than the buttons, and then its
-- outline would show around whatever lies behind it.
local MODEL_BUTTONS = {
	{ "zoomInButton", "plus" }, { "zoomOutButton", "minus" }, { "panButton", "pan" },
	{ "rotateLeftButton", "rotate", true }, { "rotateRightButton", "rotate" }, { "rotateResetButton", "reset" },
}

local function NoOp() end

-- Hides the pictures and texts a frame draws itself, for good: the zoom and reset buttons set their icon visible
-- again whenever they are enabled or disabled, so the regions also lose the functions that would show them.
local function HideRegions(frame)
	for i = 1, select("#", frame:GetRegions()) do
		local region = select(i, frame:GetRegions())
		if region and region.SetAlpha then
			region:SetAlpha(0)
			if region.Hide then region:Hide() end
			region.SetAlpha = NoOp
			region.Show = NoOp
			region.SetShown = NoOp
		end
	end
end

local function SkinModelControls(model, parts)
	local control = model and model.controlFrame
	if not control or control.__navControl then return end
	control.__navControl = true
	HideRegions(control) -- the classic strip behind the buttons
	if control.bg and control.bg.SetAlpha then control.bg:SetAlpha(0) end
	for _, entry in ipairs(MODEL_BUTTONS) do
		local btn = control[entry[1]]
		if btn then
			HideRegions(btn)
			SetStateTextureAlpha(btn, 0)
			-- anything the button holds in frames of its own
			for i = 1, select("#", btn:GetChildren()) do
				local child = select(i, btn:GetChildren())
				if child and child.SetAlpha then
					child:SetAlpha(0)
					if child.EnableMouse then child:EnableMouse(false) end
					HideRegions(child)
				end
			end
			-- drawn on a high layer, so it covers whatever art the button keeps drawing itself (some of them restore
			-- their own icon when the mouse moves)
			local box = Box(btn, { r = 6, fill = C.field, edge = C.edge, layer = "OVERLAY", sub = 4 })
			local icon = btn:CreateTexture(nil, "OVERLAY", nil, 7)
			Kit.SetIcon(icon, entry[2], entry[3]) -- entry[3]: turning the other way
			icon:SetSize(14, 14)
			icon:SetVertexColor(C.text[1], C.text[2], C.text[3], 1)
			icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
			btn:HookScript("OnEnter", function() box:SetFill(C.fieldHover[1], C.fieldHover[2], C.fieldHover[3], 1) end)
			btn:HookScript("OnLeave", function() box:SetFill(C.field[1], C.field[2], C.field[3], 1) end)
			parts[#parts + 1] = box
			parts[#parts + 1] = icon
		end
	end
end

-- ----------------------------------------------------------------------------
-- Refreshing what replaced classic widgets
-- ----------------------------------------------------------------------------
local function ListEntries(content)
	local entries = {}
	local data = content.listSelect.data
	if data then
		for c = 1, #data do
			local cat = data[c]
			for i = 1, #cat do
				entries[#entries + 1] = { key = cat[i].id, text = Kit.Plain(tostring(cat[i].name or cat[i].id)) }
			end
		end
	end
	return entries
end

function FN:RefreshList()
	local content = self.frame.content
	local current = Favourites:GetDb().activeList[1]
	local text = ""
	local entries = ListEntries(content)
	for i = 1, #entries do
		if entries[i].key == current then text = entries[i].text end
	end
	self.listText:SetText(text ~= "" and text or Kit.Plain(AL["Active list"]))
end

function FN:RefreshGlobal()
	self.switch:SetOn(Favourites:GetDb().activeList[2])
end

function FN:SkinSlots()
	local content = self.frame.content
	for _, slot in pairs(content.slotFrame.slots or {}) do SkinSlot(slot) end
	for _, button in ipairs(content.scrollFrame.itemButtons or {}) do SkinSlot(button) end
end

-- ----------------------------------------------------------------------------
-- Applying and reverting
-- ----------------------------------------------------------------------------
local function Hook(widget, name, after)
	local original = widget[name]
	if type(original) ~= "function" then return end
	widget[name] = function(...)
		local a, b = original(...)
		after()
		return a, b
	end
end

-- the pieces whose position the classic window sets and this file changes
local MOVED = { "slotBg", "headerBg", "bottomBg", "itemListBg", "slotFrame", "scrollFrame" }
local BUTTONS = { "optionsButton", "chatLinkButton", "showAllItems", "editBox" }
local GRID_FIELDS = { "contentWidth", "maxItemsPerRow", "maxItemRows", "maxItems", "itemGapV", "itemGapH" }

function FN:Apply(frame)
	local content = frame.content
	local scroll = content.scrollFrame
	local o = {
		width = frame:GetWidth(), height = frame:GetHeight(),
		titlePoints = SavePoints(frame.titleFrame),
		contentPoints = SavePoints(content),
		updateStyle = GUI.UpdateStyle,
		itemListUpdate = GUI.ItemListUpdate,
		moved = {}, buttons = {}, grid = {},
	}
	for _, key in ipairs(MOVED) do o.moved[key] = SavePoints(content[key]) end
	for _, name in ipairs(BUTTONS) do
		local b = content[name]
		o.buttons[name] = { points = SavePoints(b), width = b:GetWidth(), height = b:GetHeight() }
	end
	for _, key in ipairs(GRID_FIELDS) do o.grid[key] = scroll[key] end
	self.orig, self.frame, self.parts = o, frame, {}
	local parts = self.parts

	-- window: rounded, dark, with its own header
	frame:SetSize(WIN_W, WIN_H)
	frame:SetBackdrop(nil)
	parts[#parts + 1] = WindowBox(frame)
	frame.titleFrame:Hide()
	frame.CloseButton:Hide()

	local head = Kit.WindowHeader(frame, { height = HEADER_H, title = AL["Favourites"] })
	parts[#parts + 1] = head
	local close = head.close
	-- the classic info button is replaced by one in the same style (the classic one is only hidden, see Revert)
	Kit.HideLegacyInfo(frame.infoButton)
	local info = Kit.CreateInfoButton(frame)
	info:SetPoint("RIGHT", close, "LEFT", -4, 0)
	parts[#parts + 1] = info

	-- room around everything: the content sits PAD pixels inside the window, the two cards have a gap between them
	content:ClearAllPoints()
	content:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(HEADER_H + PAD))
	content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)

	-- the equipment card
	local slotBg = content.slotBg
	slotBg:SetBackdrop(nil)
	slotBg:ClearAllPoints()
	slotBg:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
	slotBg:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 0, 0)
	slotBg:SetWidth(LEFT_W)
	parts[#parts + 1] = Box(slotBg, { r = 10, fill = C.panel, edge = C.edge })

	-- the item list card: one rounded card holding the top strip, the list and the bottom strip
	local card = CreateFrame("Frame", nil, content)
	card:SetFrameLevel(mmax(0, content:GetFrameLevel()))
	card:SetPoint("TOPLEFT", slotBg, "TOPRIGHT", GAP, 0)
	card:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
	parts[#parts + 1] = Box(card, { r = 10, fill = C.panel, edge = C.edge })
	parts[#parts + 1] = card
	local header, footer, list = content.headerBg, content.bottomBg, content.itemListBg
	for _, panel in ipairs({ header, footer, list }) do panel:SetBackdrop(nil) end
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, 0)
	header:SetHeight(STRIP_H)
	footer:ClearAllPoints()
	footer:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 0, 0)
	footer:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", 0, 0)
	footer:SetHeight(STRIP_H)
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
	list:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 0)
	for _, strip in ipairs({ { header, "BOTTOM" }, { footer, "TOP" } }) do
		local divider = Solid(strip[1], "BORDER", C.line)
		divider:SetPoint(strip[2] .. "LEFT", strip[1], strip[2] .. "LEFT", 1, 0)
		divider:SetPoint(strip[2] .. "RIGHT", strip[1], strip[2] .. "RIGHT", -1, 0)
		divider:SetHeight(1)
		parts[#parts + 1] = divider
	end

	-- the list: a field that opens a dropdown, in place of the classic dropdown
	content.listSelect.frame:Hide()
	local listField = Field(content, LEFT_W - 2 * PAD, FIELD_H)
	listField:SetPoint("TOPLEFT", slotBg, "TOPLEFT", PAD, -PAD)
	self.listText = Label(listField, 12, C.text)
	self.listText:SetPoint("LEFT", listField, "LEFT", 12, 0)
	self.listText:SetPoint("RIGHT", listField, "RIGHT", -28, 0)
	local chevron = Icon(listField, "chevron_down", 12, C.muted)
	chevron:SetPoint("RIGHT", listField, "RIGHT", -10, 0)
	listField:SetScript("OnClick", function(field)
		Kit.OpenDropdown(field, ListEntries(content), Favourites:GetDb().activeList[1], function(id)
			content.listSelect:SetSelected(id, true)
		end)
	end)
	parts[#parts + 1] = listField
	self.listField = listField
	Hook(content.listSelect, "SetData", function() FN:RefreshList() end)

	-- the equipment: the slots and the model fill the card below the list field
	local slotFrame = content.slotFrame
	slotFrame:ClearAllPoints()
	slotFrame:SetPoint("TOPLEFT", slotBg, "TOPLEFT", PAD, -(PAD + FIELD_H + PAD))
	slotFrame:SetPoint("BOTTOMRIGHT", slotBg, "BOTTOMRIGHT", -PAD, PAD)

	-- global lists: a label and a switch, in place of the classic check box
	content.isGlobal.frame:Hide()
	local glabel = Label(header, 12, C.muted)
	glabel:SetPoint("LEFT", header, "LEFT", PAD, 0)
	glabel:SetText(AL["Global lists"])
	local switch = Kit.Switch(header, true)
	switch:SetPoint("LEFT", glabel, "RIGHT", 10, 0)
	self.switch = switch
	switch:SetScript("OnClick", function()
		local on = not Favourites:GetDb().activeList[2]
		local check = content.isGlobal.frame
		check:SetChecked(on)
		local click = check:GetScript("OnClick")
		if click then click(check) end
		FN:RefreshGlobal()
	end)
	parts[#parts + 1] = glabel
	parts[#parts + 1] = switch
	Hook(content.isGlobal, "SetChecked", function() FN:RefreshGlobal() end)

	-- buttons: settings and chat link on the right of the top strip, show all on the left of the bottom one
	for _, name in ipairs({ "optionsButton", "chatLinkButton", "showAllItems" }) do
		parts[#parts + 1] = SkinButton(content[name])
	end
	content.chatLinkButton:ClearAllPoints()
	content.chatLinkButton:SetPoint("RIGHT", header, "RIGHT", -PAD, 0)
	content.optionsButton:ClearAllPoints()
	content.optionsButton:SetPoint("RIGHT", content.chatLinkButton, "LEFT", -8, 0)
	content.showAllItems:ClearAllPoints()
	content.showAllItems:SetPoint("LEFT", footer, "LEFT", PAD, 0)

	-- the item ID field
	local edit = content.editBox
	HideButtonArt(edit)
	edit:SetSize(90, 28)
	Kit.SetFont(edit, 12)
	edit:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	edit:SetTextInsets(10, 10, 0, 0)
	parts[#parts + 1] = Box(edit, { r = 8, fill = C.field, edge = C.edge })
	edit:ClearAllPoints()
	edit:SetPoint("RIGHT", footer, "RIGHT", -PAD, 0)
	Kit.SetFont(edit.text, 12)
	edit.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)

	-- The item grid: the classic window worked its rows and columns out from its own size, so they are worked out
	-- again for the new one (before any item button exists), with the room the cards leave. The classic scroll bar
	-- goes; the mouse wheel still scrolls the grid.
	local width = (WIN_W - 2 * PAD) - LEFT_W - GAP - 2 * PAD
	local height = (WIN_H - HEADER_H - 2 * PAD) - 2 * STRIP_H - 2 * PAD
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", list, "TOPLEFT", PAD, -PAD)
	scroll:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -PAD, PAD)
	scroll.contentWidth = width
	scroll.maxItemsPerRow = floor((width + 8) / (ITEM_SIZE + 8))
	scroll.maxItemRows = floor((height + 8) / (ITEM_SIZE + 8))
	scroll.maxItems = scroll.maxItemsPerRow * scroll.maxItemRows
	scroll.itemGapV = (width - scroll.maxItemsPerRow * ITEM_SIZE) / (scroll.maxItemsPerRow - 1)
	scroll.itemGapH = scroll.itemGapV -- the same space in both directions; the rows leave a little room at the bottom
	local scrollbar = scroll.scrollbar
	scrollbar:SetAlpha(0)
	scrollbar:EnableMouse(false)
	local barName = scrollbar.GetName and scrollbar:GetName()
	for _, key in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
		local arrow = scrollbar[key] or (barName and _G[barName..key])
		if arrow and arrow.EnableMouse then arrow:EnableMouse(false) end
	end
	if scroll.scrollbg then scroll.scrollbg:Hide() end

	-- the classic window's own style settings (colours of the old panels) do not apply; only the scale does
	GUI.UpdateStyle = function(self)
		local db = Favourites.db.GUI
		if self.frame and db then self.frame:SetScale(db.scale) end
	end
	GUI.ItemListUpdate = function(self, ...)
		local a, b = o.itemListUpdate(self, ...)
		FN:SkinSlots()
		return a, b
	end

	SkinModelControls(slotFrame.modelFrame, parts)
	FN:SkinSlots()
	FN:RefreshList()
	FN:RefreshGlobal()
	Kit.RefreshIcons()
end

-- Puts the classic look back (used when Apply fails half way).
function FN:Revert()
	local frame, o = self.frame, self.orig
	if not frame or not o then return end
	for _, part in ipairs(self.parts or {}) do
		if part.Hide then part:Hide() end
	end
	local content = frame.content
	frame:SetBackdrop(AtlasLoot.BOX_BACKDROP)
	frame:SetSize(o.width, o.height)
	RestorePoints(frame.titleFrame, o.titlePoints)
	frame.titleFrame:Show()
	frame.CloseButton:Show()
	Kit.ShowLegacyInfo(frame.infoButton)
	RestorePoints(content, o.contentPoints)
	for _, key in ipairs(MOVED) do RestorePoints(content[key], o.moved[key]) end
	for _, key in ipairs({ "slotBg", "headerBg", "bottomBg", "itemListBg" }) do
		content[key]:SetBackdrop(AtlasLoot.BOX_BACKDROP)
	end
	content.listSelect.frame:Show()
	content.isGlobal.frame:Show()
	for name, saved in pairs(o.buttons) do
		local b = content[name]
		b:SetSize(saved.width, saved.height)
		RestorePoints(b, saved.points)
	end
	for key, value in pairs(o.grid) do content.scrollFrame[key] = value end
	local scrollbar = content.scrollFrame.scrollbar
	scrollbar:SetAlpha(1)
	scrollbar:EnableMouse(true)
	if content.scrollFrame.scrollbg then content.scrollFrame.scrollbg:Show() end
	GUI.UpdateStyle = o.updateStyle
	GUI.ItemListUpdate = o.itemListUpdate
	self.applied = false
end

-- the window is made the first time it is opened; restyle it right after
local originalCreate = GUI.Create
function GUI:Create()
	local existed = self.frame ~= nil
	originalCreate(self)
	if existed or not self.frame or FN.applied or Nav.GetStyle() ~= "nav" then return end
	local ok, err = pcall(FN.Apply, FN, self.frame)
	if ok then
		FN.applied = true
	else
		pcall(FN.Revert, FN)
		AtlasLoot:Print("The Atlas Nav favourites window could not be shown, the classic one is used instead: "..tostring(err))
	end
end
