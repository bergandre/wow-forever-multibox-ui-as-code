-- ----------------------------------------------------------------------------
-- The favourites window of World of Warcraft: Forever.
--
-- On Forever the favourites are not shown by the classic window of Favourites_GUI.lua but by this one: a window made of
-- the game's own frame templates, like the Forever look of the main window (GUI/NavChrome.lua: the window frame with its
-- title bar and portrait, the inner panels, the tabs on the right edge; each part is drawn here when the client has no
-- such template). Two panels:
--
--   left   the Outfits (the favourites lists: click one to wear it), and the model with the equipment slots around it.
--   right  the items, five by three previews on a page (every item is shown worn by the character), with a search field,
--          a pager and, per tab, the controls that belong to it.
--
-- and two tabs on the right edge:
--
--   Favourites  what the classic window showed: the items of the outfit (all of them, or those of the slot that was
--               clicked), the item ID field.
--   Transmog    click a slot and the list shows every item there is for that slot (the loot tables of the loot modules, see
--               Favourites_Catalog.lua), searchable and filtered with the Filter button (only what the class can wear,
--               which is on by default, and the types of armor and weapons). A click on an item
--               tries it on the model; Alt + Left Click adds it to the favourites. Nothing is saved by a try-on.
--
-- The window works on the same data as the classic one (Favourites.lua) and takes its place by replacing the functions of
-- Favourites.GUI that the rest of the addon calls (Toggle, ItemListUpdate, OnProfileChanged, OnStatusChanged,
-- OnItemNoteChange). The classic window is not made at all while this one works; when this one cannot be made (or the
-- player chose the classic main window, /al style legacy) Toggle falls back to the classic window.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
if not AtlasLoot.IS_FOREVER then return end
local Compat = AtlasLoot.Compat
local AL = AtlasLoot.Locales
local Nav = AtlasLoot.GUI and AtlasLoot.GUI.Nav
local Kit = Nav and Nav.Kit
local Chrome = AtlasLoot.GUI and AtlasLoot.GUI.NavChrome
local Favourites = AtlasLoot.Addons:GetAddon("Favourites")
if not Kit or not Favourites or not Favourites.GUI or not Favourites.GUI.SlotInfo or not Favourites.Catalog then return end
local GUI = Favourites.GUI
local Catalog = Favourites.Catalog
local SlotInfo = GUI.SlotInfo
local ItemButtonType = AtlasLoot.Button:GetType("Item")

local type, pairs, ipairs, pcall, tostring, tonumber, select = type, pairs, ipairs, pcall, tostring, tonumber, select
local floor, mmax, mmin, ceil, pi = math.floor, math.max, math.min, math.ceil, math.pi
local format, tinsert, tsort = string.format, table.insert, table.sort
local CreateFrame = CreateFrame

local C, Box, Panel, Label, Icon, Solid = Kit.C, Kit.Box, Kit.Panel, Kit.Label, Kit.Icon, Kit.Solid

local Forever = {}
GUI.Forever = Forever

-- ----------------------------------------------------------------------------
-- Sizes
-- ----------------------------------------------------------------------------
local WIN_W, WIN_H = 1200, 640
-- The window is drawn larger than its layout numbers; on a small screen it shrinks until it fits.
local WINDOW_SCALE = 1.3
local TOP, SIDE, GAP = 60, 8, 8 -- the panels start below the title bar, 8 pixels from the sides and the bottom
local LEFT_W = 580
local RIGHT_W = WIN_W - SIDE - LEFT_W - GAP - SIDE
local PANEL_H = WIN_H - TOP - SIDE
local PAD = 12
local BTN_H = 32
local SLOT, SLOT_GAP = 46, 8
local STRIP_H, FOOT_H = 54, 44

-- the outfits: a column on the left of the left panel
local OUT_W = 206
local OUT_HEAD_Y = PAD
local OUT_NEW_Y = PAD + 30 -- New outfit at the top, the lists, then Show worn gear and Save outfit at the bottom
local OUT_ROWS_Y = OUT_NEW_Y + BTN_H + 8
local OUT_ROW_H, OUT_ROW_STEP = 46, 52
local OUT_SAVE_Y = PANEL_H - PAD - BTN_H
local OUT_WORN_Y = OUT_SAVE_Y - 6 - BTN_H
local OUT_ROWS = floor((OUT_WORN_Y - 8 - OUT_ROWS_Y) / OUT_ROW_STEP)

-- the equipment: the slots and the model, right of the outfits
local EQ_X = PAD + OUT_W + 12
local MODEL_W = LEFT_W - EQ_X - PAD - 2 * (SLOT + SLOT_GAP)
local COLUMN_H = PANEL_H - 2 * PAD - 12 - SLOT

-- the items: previews, a page at a time
local TILE_W, TILE_H = 94, 118
local COLS, ROWS = 5, 3
local COL_GAP, ROW_GAP = 10, 30
local PER_PAGE = COLS * ROWS
local GRID_W = COLS * TILE_W + (COLS - 1) * COL_GAP
local GRID_H = ROWS * TILE_H + (ROWS - 1) * ROW_GAP
local GRID_X = floor((RIGHT_W - GRID_W) / 2)
local GRID_Y = STRIP_H + floor((PANEL_H - STRIP_H - FOOT_H - GRID_H) / 2)

-- what the item list shows: the favourites of the outfit, or every item there is
local MODE_FAVOURITES, MODE_ALL = "favourites", "all"
local WINDOW_ICON = "Interface\\Icons\\INV_ValentinesCard01" -- the icon of the Favourites tab of the main window
local OUTFIT_ICON = "Interface\\Icons\\INV_Shirt_White_01"
local ITEM_ICON_CROP = { 0.08, 0.92, 0.08, 0.92 }
local SLOT_NAME = {
	[1] = "HEADSLOT", [2] = "NECKSLOT", [3] = "SHOULDERSLOT", [4] = "SHIRTSLOT", [5] = "CHESTSLOT", [6] = "WAISTSLOT",
	[7] = "LEGSSLOT", [8] = "FEETSLOT", [9] = "WRISTSLOT", [10] = "HANDSSLOT", [11] = "FINGER0SLOT", [12] = "FINGER1SLOT",
	[13] = "TRINKET0SLOT", [14] = "TRINKET1SLOT", [15] = "BACKSLOT", [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT",
	[18] = "RANGEDSLOT", [19] = "TABARDSLOT",
}
-- the slots whose items do not change how the character looks
local NO_APPEARANCE = { [2] = true, [11] = true, [12] = true, [13] = true, [14] = true }
-- How close the camera of a preview is to the character, per slot: 1 is the face, 0 the whole body (SetPortraitZoom). A
-- guess that wants a look in a client; the cloak is seen from behind.
local PREVIEW_ZOOM = {
	[1] = 1, [3] = 0.8, [4] = 0.55, [5] = 0.55, [19] = 0.55, [15] = 0.55, [9] = 0.45, [10] = 0.45, [6] = 0.35,
}
local PREVIEW_FROM_BEHIND = { [15] = true }
-- How close the camera of the big model starts (SetPortraitZoom, 0 is the whole body). A guess that wants a look in a client.
local MODEL_ZOOM = 0.3
-- The camera of a closer view aims at the face, which puts the character lower in the frame. This lifts the model again
-- (SetPosition, the third value is up in yards). A guess that wants a look in a client: the feet were cut off without it.
local MODEL_LIFT = 0.12
-- The turn of the character in a preview (SetRotation, radians): 0 faces the camera. The game's default turn of
-- 0.61 showed the face from the side in the tiles. A guess that wants a look in a client.
local PREVIEW_ROTATION = 0
-- The turn of the big model: 0 faces the camera. The game's default turn (0.61) left the character looking to the right.
local MODEL_ROTATION = 0
local PENDING_POLL = 0.5 -- seconds between two looks at the names the game has not told yet
local PENDING_GIVE_UP = 30 -- seconds until the names that do not come are given up

local function SlotName(slotID)
	local name = SLOT_NAME[slotID]
	return name and _G[name] or tostring(slotID)
end

-- ----------------------------------------------------------------------------
-- State
-- ----------------------------------------------------------------------------
local S = {
	mode = MODE_FAVOURITES,
	slot = nil, -- the selected slot id
	items = {}, -- what is shown in each slot: [slotID] = itemID
	view = { ids = {}, pending = 0, reason = nil },
	page = 0, -- the page of the items (0 is the first)
	outfitScroll = 0, -- outfits scrolled
	text = "",
	slots = {}, -- slot buttons by slot id
	tiles = {}, -- the item buttons of the grid
	outfitRows = {}, -- the buttons of the outfits list
}
Forever.state = S -- for tools/check.py transmog

local function Db()
	return Favourites.db and Favourites.db.GUI
end

local function ClassOnly()
	local db = Db()
	if not db or db.foreverClassOnly == nil then return true end
	return db.foreverClassOnly and true or false
end

local function PlayerClass()
	local _, class = _G.UnitClass("player")
	return class
end

-- ----------------------------------------------------------------------------
-- Small widgets
-- ----------------------------------------------------------------------------
local function MakeButton(parent, text, width, onClick, height)
	local b = Kit.Field(parent, width, height or 28, 4)
	b.text = Label(b, 12, C.text, "CENTER")
	b.text:SetAllPoints(b)
	b.text:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

-- A text field. Returns the holder frame; .edit is the edit box.
local function MakeEdit(parent, width, placeholder, onChange)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(width, 28)
	holder.box = Box(holder, { r = 4, fill = C.field, edge = C.edge })
	local edit = CreateFrame("EditBox", nil, holder)
	edit:SetPoint("TOPLEFT", holder, "TOPLEFT", 10, -1)
	edit:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -10, 1)
	edit:SetAutoFocus(false)
	Kit.SetFont(edit, 12)
	edit:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	edit:SetMaxLetters(60)
	holder.edit = edit
	holder.hint = Label(holder, 12, C.muted)
	holder.hint:SetPoint("LEFT", holder, "LEFT", 10, 0)
	holder.hint:SetPoint("RIGHT", holder, "RIGHT", -10, 0)
	holder.hint:SetText(placeholder or "")
	local function ShowHint()
		if edit:GetText() == "" and not edit:HasFocus() then holder.hint:Show() else holder.hint:Hide() end
	end
	edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	edit:SetScript("OnEditFocusGained", function() holder.box:SetEdge(C.title[1], C.title[2], C.title[3], 1); ShowHint() end)
	edit:SetScript("OnEditFocusLost", function() holder.box:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1); ShowHint() end)
	edit:SetScript("OnTextChanged", function(self, userInput)
		ShowHint()
		if onChange then onChange(self, userInput) end
	end)
	holder.ShowHint = ShowHint
	return holder
end

-- ----------------------------------------------------------------------------
-- The filter of the item list (All items). The Filter button in the strip opens a panel with the filters; more can be
-- added to it along the way. So far: "Only my class" and the item types of armor and weapons (Cloth, Plate, Bows,
-- Swords, ...). Choosing none of the types of a group does not filter that group; choosing some keeps only those (the
-- armor and the weapon types do not affect each other: armor types never remove a weapon). The choices are kept in the
-- favourites settings: foreverClassOnly (true when not set) and foreverTypes = { [item class] = { [subclass] = true } }.
-- ----------------------------------------------------------------------------
-- { item class, heading, { { subclass, name for a client that gives none } } }: what can be chosen, in this order
local FILTER_GROUPS = {
	{ class = 4, title = "Armor", types = {
		{ 1, "Cloth" }, { 2, "Leather" }, { 3, "Mail" }, { 4, "Plate" }, { 6, "Shields" },
	} },
	{ class = 2, title = "Weapons", types = {
		{ 0, "One-Handed Axes" }, { 1, "Two-Handed Axes" }, { 4, "One-Handed Maces" }, { 5, "Two-Handed Maces" },
		{ 7, "One-Handed Swords" }, { 8, "Two-Handed Swords" }, { 15, "Daggers" }, { 13, "Fist Weapons" },
		{ 6, "Polearms" }, { 10, "Staves" }, { 2, "Bows" }, { 3, "Guns" }, { 18, "Crossbows" }, { 16, "Thrown" },
		{ 19, "Wands" },
	} },
}
local FILTER_W, FILTER_PAD = 302, 12
local CHIP_W, CHIP_H, CHIP_GAP = 136, 26, 6

-- the chosen item types: { [item class] = { [subclass] = true } }
local function FilterTypes()
	local db = Db()
	if not db then
		S.filterTypes = S.filterTypes or {}
		return S.filterTypes
	end
	if type(db.foreverTypes) ~= "table" then db.foreverTypes = {} end
	return db.foreverTypes
end

local function TypeOn(class, sub)
	local set = FilterTypes()[class]
	return set ~= nil and set[sub] == true
end

local function ToggleType(class, sub)
	local types = FilterTypes()
	if TypeOn(class, sub) then
		types[class][sub] = nil
	else
		types[class] = types[class] or {}
		types[class][sub] = true
	end
end

-- how many filters are on: the class and every chosen item type
local function FilterCount()
	local n = ClassOnly() and 1 or 0
	for _, set in pairs(FilterTypes()) do
		for _, on in pairs(set) do
			if on then n = n + 1 end
		end
	end
	return n
end

-- the name of an item type in the language of the game
local function TypeName(class, sub, fallback)
	local get = Compat.GetItemSubClassInfo
	if get then
		local ok, name = pcall(get, class, sub)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	return AL[fallback]
end

-- ----------------------------------------------------------------------------
-- Slots
-- ----------------------------------------------------------------------------
local function ItemQuality(itemID)
	return itemID and Compat.GetItemQualityByID and Compat.GetItemQualityByID(itemID) or nil
end

local function ItemPicture(itemID)
	local _, _, _, _, icon = Compat.GetItemInfoInstant(itemID)
	return icon or (Compat.GetItemIconByID and Compat.GetItemIconByID(itemID))
end

local function QualityColor(quality)
	local color = quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
	if color then return color.r, color.g, color.b end
	return C.slotEdge[1], C.slotEdge[2], C.slotEdge[3]
end

local function SetEdgeByQuality(box, quality)
	local r, g, b = QualityColor(quality)
	box:SetEdge(r, g, b, 1)
end

local function Dress(slotID, itemID)
	local model = Forever.model
	if not model then return end
	if itemID then
		if model.TryOn then pcall(model.TryOn, model, "item:" .. itemID) end
	elseif model.UndressSlot then
		pcall(model.UndressSlot, model, slotID)
	end
end

-- shows `itemID` (or nothing) in the slot button
local function ShowInSlot(slot, itemID, noModel)
	slot.ItemID = itemID
	if itemID then
		slot.icon:SetTexture(ItemPicture(itemID))
		slot.icon:SetTexCoord(ITEM_ICON_CROP[1], ITEM_ICON_CROP[2], ITEM_ICON_CROP[3], ITEM_ICON_CROP[4])
		slot.icon:SetDesaturated(false)
		slot.icon:SetVertexColor(1, 1, 1, 1)
		SetEdgeByQuality(slot.box, ItemQuality(itemID))
		local owned = Favourites:IsItemEquippedOrObsolete(itemID)
		slot.owned:SetShown(owned and true or false)
	else
		slot.icon:SetTexture(SlotInfo.EMPTY[slot.slotID] or SlotInfo.EMPTY_DUMMY)
		slot.icon:SetTexCoord(ITEM_ICON_CROP[1], ITEM_ICON_CROP[2], ITEM_ICON_CROP[3], ITEM_ICON_CROP[4])
		slot.icon:SetDesaturated(true)
		slot.icon:SetVertexColor(C.muted[1] * 1.15, C.muted[2] * 1.15, C.muted[3] * 1.15, 1)
		slot.box:SetEdge(C.slotEdge[1], C.slotEdge[2], C.slotEdge[3], 1)
		slot.owned:Hide()
	end
	if not noModel then Dress(slot.slotID, itemID) end
end

local function SlotDimmed(slot)
	return S.mode == MODE_ALL and NO_APPEARANCE[slot.slotID]
end

function Forever:RefreshSlotLooks()
	for slotID, slot in pairs(S.slots) do
		slot.ring:SetColor(C.title[1], C.title[2], C.title[3], slotID == S.slot and 1 or 0)
		if slotID == S.slot then slot.ring:Show() else slot.ring:Hide() end
		slot:SetAlpha(SlotDimmed(slot) and 0.45 or 1)
	end
end

local function SlotOnEnter(self)
	if self.ItemID then
		ItemButtonType.OnEnter(self)
	else
		Kit.ShowTip(self, SlotName(self.slotID), nil, { left = false })
	end
end

local function SlotOnLeave(self)
	if self.ItemID then ItemButtonType.OnLeave(self) end
	Kit.HideTip()
end

-- the look in the slots differs from what the outfit holds (trying on an item does not save anything)
local function MarkUnsaved()
	S.unsaved = true
	if Forever.RefreshSave then Forever:RefreshSave() end
end

local function ClearSlot(slot)
	MarkUnsaved()
	S.items[slot.slotID] = nil
	ShowInSlot(slot, nil)
end

local function SlotOnClick(self, button)
	if IsModifierKeyDown() then
		if self.ItemID then
			if button == "LeftButton" then
				ItemButtonType.OnMouseAction(self, button)
			elseif button == "RightButton" then
				GUI:OnItemNoteChange(self.ItemID)
			end
		end
		return
	end
	if button == "LeftButton" then
		Forever:SelectSlot(self.slotID)
	elseif button == "RightButton" then
		ClearSlot(self)
	end
end

local function CreateSlot(parent, slotID, x, y)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(SLOT, SLOT)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	b:RegisterForClicks("AnyUp")
	b.slotID = slotID
	b.equipLoc = SlotInfo.ITYPE[slotID]
	b.__atlaslootinfo = {}
	b.ring = Panel(b, { r = 5, inset = -2, sub = -3 })
	b.ring:Hide()
	b.box = Box(b, { r = 4, fill = C.slot, edge = C.slotEdge })
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
	b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
	b.owned = b:CreateTexture(nil, "OVERLAY")
	b.owned:SetSize(16, 16)
	b.owned:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
	b.owned:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
	b.owned:Hide()
	b.hover = b:CreateTexture(nil, "HIGHLIGHT")
	b.hover:SetAllPoints(b.icon)
	b.hover:SetColorTexture(1, 1, 1, 0.12)
	b:SetScript("OnEnter", SlotOnEnter)
	b:SetScript("OnLeave", SlotOnLeave)
	b:SetScript("OnClick", SlotOnClick)
	ShowInSlot(b, nil, true)
	S.slots[slotID] = b
	return b
end

-- ----------------------------------------------------------------------------
-- What the favourites put in the slots (the logic of the classic window: the main item of a slot, else the first item
-- of the list that fits it that no other slot took)
-- ----------------------------------------------------------------------------
local SLOT_ORDER = {}
local function SlotOrder()
	if #SLOT_ORDER == 0 then
		for _, key in ipairs({ "left", "right", "bottom" }) do
			for _, slotID in ipairs(SlotInfo.ROWS[key]) do SLOT_ORDER[#SLOT_ORDER + 1] = slotID end
		end
	end
	return SLOT_ORDER
end

-- { ALL = { id }, ByLoc = { [loc] = { id } }, LocOf = { [id] = loc } } of the active list
local function ReadList()
	local list = Favourites:GetActiveList()
	local data = { ALL = {}, ByLoc = {}, LocOf = {} }
	if not list then return data end
	for itemID in pairs(list) do
		if type(itemID) == "number" then
			local _, _, _, loc = Compat.GetItemInfoInstant(itemID)
			if loc then
				data.ByLoc[loc] = data.ByLoc[loc] or {}
				data.ByLoc[loc][#data.ByLoc[loc] + 1] = itemID
				data.ALL[#data.ALL + 1] = itemID
				data.LocOf[itemID] = loc
			end
		end
	end
	tsort(data.ALL)
	for _, ids in pairs(data.ByLoc) do tsort(ids) end
	return data
end

-- `keep` reads the list again and leaves what is tried on in the slots
function Forever:DeriveSlotItems(keep)
	local data = ReadList()
	self.list = data
	local main = Favourites:GetMainListItems()
	local used = {}
	local items = {}
	for _, slotID in ipairs(SlotOrder()) do
		local slot = S.slots[slotID]
		local locs = slot and slot.equipLoc
		if locs then
			local set = false
			if main and main[slotID] then
				set = true
				if main[slotID] ~= true then
					items[slotID] = main[slotID]
					used[main[slotID]] = true
				end
			end
			for i = 1, #locs do
				local ids = data.ByLoc[locs[i]]
				if ids then
					if not set then
						for n = 1, #ids do
							if not used[ids[n]] then
								items[slotID] = ids[n]
								used[ids[n]] = true
								set = true
								break
							end
						end
					end
				end
			end
		end
	end
	if not keep then
		S.items = items
		S.unsaved = false
		if self.RefreshSave then self:RefreshSave() end
	end
end

function Forever:RefreshSlots()
	local model = self.model
	if model and model.Undress then pcall(model.Undress, model) end
	for slotID, slot in pairs(S.slots) do
		ShowInSlot(slot, S.items[slotID])
	end
	self:RefreshSlotLooks()
end

-- what the character wears now, shown in the slots (nothing is saved)
function Forever:ShowWorn()
	S.items = {}
	for slotID in pairs(S.slots) do
		local itemID = _G.GetInventoryItemID("player", slotID)
		if itemID then S.items[slotID] = itemID end
	end
	self:RefreshSlots()
	self:RefreshTiles()
	S.unsaved = true
	self:RefreshSave()
end

-- Keeps the look in the slots as the outfit: every item goes into the list of the outfit and becomes the main item of its
-- slot, a slot without an item (that shows an appearance) is kept empty.
function Forever:SaveOutfit()
	local list = Favourites:GetActiveList()
	if not list then return end
	local items = {}
	for slotID in pairs(S.slots) do items[slotID] = S.items[slotID] or false end
	S.saving = true -- adding an item must not make the slots anew from the list while the look is kept
	for _, itemID in pairs(items) do
		if itemID then Favourites:AddItemID(itemID) end
	end
	S.saving = false
	for slotID, itemID in pairs(items) do
		if itemID then
			if list[itemID] then Favourites:SetAsMainItem(slotID, itemID) end
		elseif not NO_APPEARANCE[slotID] then
			Favourites:SetMainItemEmpty(slotID)
		end
	end
	self:DeriveSlotItems()
	self:RefreshSlots()
	self:RefreshList()
	self:RefreshTiles()
	AtlasLoot:Print(format(AL["Outfit saved: %s"], Favourites:GetActiveListName()))
end

-- the Save button is lit while the look differs from the outfit
function Forever:RefreshSave()
	local button = self.saveButton
	if not button then return end
	local c = S.unsaved and C.title or C.text
	button.text:SetTextColor(c[1], c[2], c[3], 1)
	button.box:SetEdge(c[1], c[2], c[3], 1)
end

-- ----------------------------------------------------------------------------
-- The item list: previews of the items on the character, a page at a time
-- ----------------------------------------------------------------------------
local function ItemOwned(itemID)
	return Compat.GetItemCount and (Compat.GetItemCount(itemID, true) or 0) > 0
end

local function IsFavourite(itemID)
	return Favourites:IsFavouriteItemID(itemID, true) and true or false
end

local function TileOnEnter(self)
	self.hover:Show()
	if self.ItemID then ItemButtonType.OnEnter(self) end
end

local function TileOnLeave(self)
	self.hover:Hide()
	ItemButtonType.OnLeave(self)
end

local function ToggleFavourite(itemID)
	if IsFavourite(itemID) then
		Favourites:RemoveItemID(itemID)
	else
		Favourites:AddItemID(itemID)
	end
end

local function TileOnClick(self, button)
	local itemID = self.ItemID
	if not itemID then return end
	if IsAltKeyDown() then
		if button == "LeftButton" then
			ToggleFavourite(itemID)
		elseif button == "RightButton" and IsFavourite(itemID) then
			GUI:OnItemNoteChange(itemID)
		end
		return
	end
	if IsModifierKeyDown() then
		if button == "LeftButton" or button == "RightButton" then ItemButtonType.OnMouseAction(self, button) end
		return
	end
	if button ~= "LeftButton" then return end
	local slot = S.slot and S.slots[S.slot]
	if not slot then return end
	-- the item goes in the selected slot (the slot of an item that fits two, like rings, is the one that was selected)
	MarkUnsaved()
	S.items[slot.slotID] = itemID
	ShowInSlot(slot, itemID)
	Forever:RefreshTiles()
end

-- the slot an item is worn in, to frame its preview (the selected slot, else the first slot that takes its item type)
local locSlot
local function PreviewSlotOf(itemID)
	if S.slot then return S.slot end
	if not locSlot then
		locSlot = {}
		for _, slotID in ipairs(SlotOrder()) do
			local locs = SlotInfo.ITYPE[slotID]
			for i = 1, #(locs or {}) do
				if not locSlot[locs[i]] then locSlot[locs[i]] = slotID end
			end
		end
	end
	local _, _, _, loc = Compat.GetItemInfoInstant(itemID)
	return locSlot[loc]
end

-- the character of a tile wears only the item
local function DressTile(tile, itemID, force)
	local model = tile.model
	if not model then return end
	if tile.dressedItem == itemID and not force then return end
	tile.dressedItem = itemID
	local slotID = PreviewSlotOf(itemID)
	-- the character looks straight into the camera; the big model keeps the game's three-quarter turn
	local rotation = PREVIEW_ROTATION
	if PREVIEW_FROM_BEHIND[slotID] then rotation = rotation + pi end
	pcall(model.SetPortraitZoom, model, PREVIEW_ZOOM[slotID] or 0)
	pcall(model.SetRotation, model, rotation)
	if model.Undress then pcall(model.Undress, model) end
	if model.TryOn then pcall(model.TryOn, model, "item:" .. itemID) end
end

local function CreateTile(index)
	local b = CreateFrame("Button", nil, Forever.grid)
	b:SetSize(TILE_W, TILE_H)
	local col, row = (index - 1) % COLS, floor((index - 1) / COLS)
	b:SetPoint("TOPLEFT", Forever.grid, "TOPLEFT", col * (TILE_W + COL_GAP), -row * (TILE_H + ROW_GAP))
	b:RegisterForClicks("AnyUp")
	b.__atlaslootinfo = {}
	b.ring = Panel(b, { r = 5, inset = -2, sub = -3 })
	b.ring:SetColor(C.title[1], C.title[2], C.title[3], 1)
	b.ring:Hide()
	b.box = Box(b, { r = 3, fill = C.slot, edge = C.slotEdge })

	-- the character, wearing the item. A client that cannot make the model shows the icon of the item instead.
	local ok, model = pcall(CreateFrame, "DressUpModel", nil, b)
	if ok and type(model) == "table" then
		model:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
		model:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
		model:EnableMouse(false)
		pcall(model.SetUnit, model, "player")
		-- a model that is loaded after the item was put on starts again
		model:SetScript("OnModelLoaded", function()
			if b.ItemID and not b.dressedAfterLoad then
				b.dressedAfterLoad = true
				DressTile(b, b.ItemID, true)
			end
		end)
		b.model = model
	end

	-- everything that is drawn over the model is on a frame above it
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints(b)
	over:SetFrameLevel(b:GetFrameLevel() + 5)
	over:EnableMouse(false)
	b.over = over
	b.icon = over:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(44, 44)
	b.icon:SetPoint("CENTER", over, "CENTER", 0, 4)
	b.icon:SetTexCoord(ITEM_ICON_CROP[1], ITEM_ICON_CROP[2], ITEM_ICON_CROP[3], ITEM_ICON_CROP[4])
	b.small = over:CreateTexture(nil, "ARTWORK")
	b.small:SetSize(22, 22)
	b.small:SetPoint("TOPLEFT", over, "TOPLEFT", 4, -4)
	b.small:SetTexCoord(ITEM_ICON_CROP[1], ITEM_ICON_CROP[2], ITEM_ICON_CROP[3], ITEM_ICON_CROP[4])
	b.qual = Solid(over, "OVERLAY", C.slotEdge)
	b.qual:SetPoint("BOTTOMLEFT", over, "BOTTOMLEFT", 1, 1)
	b.qual:SetPoint("BOTTOMRIGHT", over, "BOTTOMRIGHT", -1, 1)
	b.qual:SetHeight(3)
	b.owned = over:CreateTexture(nil, "OVERLAY")
	b.owned:SetSize(16, 16)
	b.owned:SetPoint("BOTTOMLEFT", over, "BOTTOMLEFT", 3, 6)
	b.owned:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
	b.owned:Hide()
	b.star = over:CreateTexture(nil, "OVERLAY")
	b.star:SetSize(14, 14)
	b.star:SetPoint("TOPRIGHT", over, "TOPRIGHT", -3, -3)
	b.star:SetTexture("Interface\\COMMON\\FavoritesIcon")
	b.star:Hide()
	b.hover = over:CreateTexture(nil, "OVERLAY", nil, 2) -- shown by the mouse over (a frame has no highlight layer)
	b.hover:SetAllPoints(over)
	b.hover:SetColorTexture(1, 1, 1, 0.1)
	b.hover:Hide()
	b:SetScript("OnEnter", TileOnEnter)
	b:SetScript("OnLeave", TileOnLeave)
	b:SetScript("OnClick", TileOnClick)
	return b
end

local function ShowInTile(tile, itemID, force)
	local changed = tile.ItemID ~= itemID
	tile.ItemID = itemID
	if not itemID then
		tile.dressedItem = nil
		tile:Hide()
		return
	end
	if changed then tile.dressedAfterLoad = false end
	local picture = ItemPicture(itemID)
	local r, g, b = QualityColor(ItemQuality(itemID))
	tile.qual:SetColorTexture(r, g, b, 1)
	tile.icon:SetTexture(picture)
	tile.small:SetTexture(picture)
	tile.icon:SetShown(not tile.model)
	tile.small:SetShown(tile.model and true or false)
	tile.star:SetShown(IsFavourite(itemID))
	tile.owned:SetShown(ItemOwned(itemID) and true or false)
	local selected = S.slot and S.items[S.slot] == itemID
	if selected then tile.ring:Show() else tile.ring:Hide() end
	DressTile(tile, itemID, force)
	tile:Show()
end

local function PageCount()
	return mmax(1, ceil(#S.view.ids / PER_PAGE))
end

-- the pager in the footer
function Forever:RefreshPager()
	local foot = self.footer
	local pages = PageCount()
	S.page = mmax(0, mmin(S.page, pages - 1))
	local show = pages > 1
	foot.prev:SetShown(show)
	foot.next:SetShown(show)
	foot.pageText:SetShown(show)
	if show then
		foot.pageText:SetText(format(AL["Page %d / %d"], S.page + 1, pages))
		foot.prev:SetAlpha(S.page > 0 and 1 or 0.4)
		foot.next:SetAlpha(S.page < pages - 1 and 1 or 0.4)
	end
end

function Forever:SetPage(page)
	local pages = PageCount()
	page = mmax(0, mmin(page, pages - 1))
	if page == S.page then return end
	S.page = page
	self:RefreshTiles()
end

-- puts the items of the page in the tiles; `force` dresses the characters again (item data that came in later)
function Forever:RefreshTiles(force)
	local ids = S.view.ids
	S.page = mmax(0, mmin(S.page, PageCount() - 1))
	local first = S.page * PER_PAGE
	for i = 1, PER_PAGE do
		local tile = S.tiles[i]
		if not tile then
			tile = CreateTile(i)
			S.tiles[i] = tile
		end
		ShowInTile(tile, ids[first + i], force)
	end
	self:RefreshPager()
end

function Forever:SetMessage(text)
	if text and text ~= "" then
		self.message:SetText(text)
		self.message:Show()
	else
		self.message:Hide()
	end
end

-- ----------------------------------------------------------------------------
-- Making the list: the items of the Favourites tab, or what the catalog says for the Transmog tab
-- ----------------------------------------------------------------------------
local function ViewFavourites()
	local data = Forever.list or ReadList()
	local slot = S.slot and S.slots[S.slot]
	if not slot then return data.ALL, nil end
	local out = {}
	for i = 1, #data.ALL do
		local id = data.ALL[i]
		if slot.equipLoc[data.LocOf[id]] then out[#out + 1] = id end
	end
	return out, #out == 0 and AL["No favourite items for this slot."] or nil
end

-- the catalog is collected the first time a slot is shown on the Transmog tab
local function ViewTransmog()
	local slot = S.slot and S.slots[S.slot]
	if not slot then
		return {}, AL["Pick a slot"] .. "\n" .. AL["Click an equipment slot on the left to see every item that fits it."]
	end
	if NO_APPEARANCE[slot.slotID] then
		return {}, format(AL["%s have no appearance."], SlotName(slot.slotID))
	end
	Catalog:Start()
	local state, progress, skipped, problem = Catalog:GetState()
	if state == "failed" then
		return {}, AL["The items could not be collected."] .. (problem and ("\n" .. tostring(problem)) or "")
	elseif state ~= "ready" then
		return {}, format(AL["Collecting items... %d%%"], floor(progress * 100)), true
	end
	local options = { class = ClassOnly() and PlayerClass() or nil, text = S.text, types = FilterTypes() }
	local list, pending = Catalog:Query(slot.equipLoc, options)
	local ids = {}
	for i = 1, #list do ids[i] = list[i].id end
	local reason
	if #ids == 0 then
		if pending > 0 then
			reason = AL["Looking up item names..."]
		elseif S.text ~= "" then
			reason = format(AL["No items match \"%s\"."], S.text)
		elseif FilterCount() > 0 then
			reason = AL["No items match the filter. Change it with the Filter button."]
		else
			reason = AL["There are no items for this slot."]
		end
	end
	local total = Catalog:Count(slot.equipLoc)
	if next(skipped) then
		local names = {}
		for module in pairs(skipped) do names[#names + 1] = (tostring(module):gsub("^AtlasLootContinued_", "")) end
		tsort(names)
		Forever.incomplete = AL["Some loot modules did not load, the list may be incomplete:"] .. " " .. table.concat(names, ", ")
	else
		Forever.incomplete = nil
	end
	return ids, reason, false, pending, total
end

-- builds the list again; `keepPage` keeps the place in it
function Forever:BuildView(keepPage)
	local ids, reason, loading, pending, total
	if S.mode == MODE_ALL then
		ids, reason, loading, pending, total = ViewTransmog()
	else
		ids, reason = ViewFavourites()
		Forever.incomplete = nil
	end
	S.view = { ids = ids, pending = pending or 0, loading = loading, total = total or #ids }
	if not keepPage then S.page = 0 end
	if S.view.pending > 0 then
		S.pendingSince = S.pendingSince or _G.GetTime()
	else
		S.pendingSince = nil
	end
	self:SetMessage(reason)
	self:RefreshTiles()
	self:RefreshFooter()
	self:RefreshStripTitle()
	self:RefreshSlotLooks()
end

-- ----------------------------------------------------------------------------
-- Strip, footer, outfits, tabs
-- ----------------------------------------------------------------------------
function Forever:RefreshFooter()
	local f = self.footer
	if S.mode == MODE_ALL then
		local slot = S.slot and S.slots[S.slot]
		if slot and not NO_APPEARANCE[slot.slotID] then
			local n = #S.view.ids
			if S.view.loading then
				f.info:SetText(SlotName(slot.slotID))
			elseif n == (S.view.total or n) or FilterCount() == 0 then
				f.info:SetText(format(AL["%s · %d items"], SlotName(slot.slotID), n))
			else
				f.info:SetText(format(AL["%s · %d of %d items"], SlotName(slot.slotID), n, S.view.total))
			end
		else
			f.info:SetText("")
		end
		f.hint:SetText(Forever.incomplete or AL["Alt-click: favourite"])
	else
		f.info:SetText("")
		f.hint:SetText("")
	end
	self:RefreshPager()
end

-- the heading of the strip on the Favourites tab: the outfit, and the slot that narrows it down
function Forever:RefreshStripTitle()
	local title = self.strip and self.strip.title
	if not title then return end
	local slot = S.slot and S.slots[S.slot]
	local name = self.outfitName or ""
	if slot then name = name .. " · " .. SlotName(slot.slotID) end
	title:SetText(name)
end

local function UpdateItemFrame()
	if AtlasLoot.Options then AtlasLoot.Options:NotifyChange() end
	AtlasLoot.Addons:UpdateStatus(Favourites:GetName())
	if AtlasLoot.GUI.frame and AtlasLoot.GUI.frame:IsShown() then AtlasLoot.GUI.ItemFrame:Refresh(true) end
end

-- { { key, text, global } } the lists of the profile, then the global ones: everything the player has favourited. The
-- two base lists are part of the data of every client (they come back with the defaults and are what the addon falls back
-- to), so removing one empties it and marks it `__hidden`: this window does not show it any more.
local function ListEntries()
	local entries = {}
	for _, isGlobal in ipairs({ false, true }) do
		local lists = isGlobal and Favourites:GetGlobaleLists(true) or Favourites:GetProfileLists(true)
		for _, list in ipairs(lists) do
			local data = Favourites:GetListByID(list.id, isGlobal)
			if not (data and data.__hidden) then -- a base list the player removed is not shown
				entries[#entries + 1] = { key = list.id, text = Kit.Plain(tostring(list.nameIcon or list.id)), global = isGlobal }
			end
		end
	end
	return entries
end

local function IsBaseList(id)
	return id == Favourites.BASE_NAME_P or id == Favourites.BASE_NAME_G
end

local function CountItems(list)
	local n = 0
	for key in pairs(list or {}) do
		if type(key) == "number" then n = n + 1 end
	end
	return n
end

function Forever:RefreshOutfits()
	local db = Favourites:GetDb()
	local currentGlobal = db.activeList[2] == true
	local current = db.activeList[1]
	local entries = ListEntries()
	self.entries = entries
	S.outfitScroll = mmax(0, mmin(S.outfitScroll, #entries - OUT_ROWS))
	self.outfitName = nil
	for _, entry in ipairs(entries) do
		if entry.key == current and entry.global == currentGlobal then self.outfitName = entry.text end
	end
	for i = 1, OUT_ROWS do
		local row = S.outfitRows[i]
		local entry = entries[S.outfitScroll + i]
		if row then
			if entry then
				local list = Favourites:GetListByID(entry.key, entry.global)
				row.key, row.global = entry.key, entry.global
				row.name:SetText(entry.text)
				local count = format(AL["%d items"], CountItems(list))
				row.sub:SetText(entry.global and (count .. " · " .. AL["Global"]) or count)
				row.picture:SetTexture(list and list.__icon or OUTFIT_ICON)
				if entry.key == current and entry.global == currentGlobal then
					row.box:SetEdge(C.title[1], C.title[2], C.title[3], 1)
					row.name:SetTextColor(C.title[1], C.title[2], C.title[3], 1)
				else
					row.box:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
					row.name:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
				end
				row:Show()
			else
				row.key, row.global = nil, nil
				row:Hide()
			end
		end
	end
end

function Forever:RefreshList()
	if not self.outfitArea then return end
	self:RefreshOutfits()
	self:RefreshStripTitle()
end

-- the slots show the items of the active list (after another outfit was chosen)
function Forever:LoadOutfit()
	S.loadOutfit = false
	self:DeriveSlotItems()
	self:RefreshSlots()
	self:RefreshList()
	self:BuildView()
end

function Forever:SelectOutfit(id, isGlobal)
	local db = Favourites:GetDb()
	isGlobal = isGlobal == true
	if not id or (db.activeList[1] == id and (db.activeList[2] == true) == isGlobal) then return end
	db.activeList[1] = id
	db.activeList[2] = isGlobal
	S.loadOutfit = true
	UpdateItemFrame()
	if S.loadOutfit then self:LoadOutfit() end -- the update did not come back to this window
end

function Forever:NewOutfit()
	local number = 1
	for _, entry in ipairs(ListEntries()) do
		if not entry.global then number = number + 1 end
	end
	local id = Favourites:AddNewList(false)
	if not id then return end
	local list = Favourites:GetListByID(id, false)
	if list then list.__name = format(AL["Outfit %d"], number) end
	self:SelectOutfit(id, false)
end

-- ---- the menu of an outfit (a right click on it): rename, duplicate, remove
local function TargetList()
	local t = Forever.menuTarget
	return t, t and Favourites:GetListByID(t.key, t.global)
end

function Forever:RenameOutfit(name)
	local _, list = TargetList()
	name = name and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if not list or name == "" then return end
	list.__name = name
	UpdateItemFrame()
end

function Forever:DuplicateOutfit()
	local target, list = TargetList()
	if not list then return end
	local id = Favourites:AddNewList(target.global)
	local copy = id and Favourites:GetListByID(id, target.global)
	if not copy then return end
	for key, value in pairs(list) do
		if type(value) == "table" then
			local t = {}
			for k, v in pairs(value) do t[k] = v end
			copy[key] = t
		else
			copy[key] = value
		end
	end
	copy.__name = format(AL["Copy of %s"], Kit.Plain(tostring(list.__name or target.key)))
	self:SelectOutfit(id, target.global)
end

-- the active outfit is one that is shown: the first one, or a new one when none is left. True when it changed.
function Forever:EnsureVisibleActive()
	local active = Favourites:GetDb().activeList
	local current = Favourites:GetListByID(active[1], active[2] == true)
	if current and not current.__hidden then return false end
	local first = ListEntries()[1]
	if first then
		active[1], active[2] = first.key, first.global
		return true
	end
	local id = Favourites:AddNewList(false)
	local list = id and Favourites:GetListByID(id, false)
	if not list then return false end
	list.__name = format(AL["Outfit %d"], 1)
	active[1], active[2] = id, false
	return true
end

-- asks first
function Forever:RemoveOutfit()
	local target = self.menuTarget
	if not target then return end
	_G.StaticPopup_Show("ATLASLOOT_FAVOURITES_REMOVE_OUTFIT", target.text or tostring(target.key))
end

function Forever:DoRemoveOutfit()
	local target = self.menuTarget
	if not target then return end
	if IsBaseList(target.key) then
		self:SelectOutfit(target.key, target.global) -- the list that is emptied is the active one
		Favourites:ClearList()
		local list = Favourites:GetListByID(target.key, target.global)
		if not list then return end
		list.__hidden = true
	elseif not Favourites:RemoveList(target.key, target.global) then
		return
	end
	self:EnsureVisibleActive()
	S.loadOutfit = true
	UpdateItemFrame()
	if S.loadOutfit then self:LoadOutfit() end
end

function Forever:OpenOutfitMenu(row)
	if not row.key then return end
	self.menuTarget = { key = row.key, global = row.global == true, text = row.name:GetText() }
	local entries = {
		{ key = "rename", text = AL["Rename"] },
		{ key = "duplicate", text = AL["Duplicate"] },
		{ key = "remove", text = AL["Remove"] },
	}
	self.menu = Kit.OpenDropdown(row, entries, nil, function(choice)
		if choice == "rename" then
			local popup = _G.StaticPopup_Show("ATLASLOOT_FAVOURITES_RENAME_OUTFIT", self.menuTarget.text)
			if popup and popup.EditBox then popup.EditBox:SetText(self.menuTarget.text or "") end
		elseif choice == "duplicate" then
			self:DuplicateOutfit()
		elseif choice == "remove" then
			self:RemoveOutfit()
		end
	end)
end

-- ----------------------------------------------------------------------------
-- The filter panel: opens below the Filter button, closes with a click anywhere else
-- ----------------------------------------------------------------------------
function Forever:RefreshFilterButton()
	local button = self.strip and self.strip.filter
	if not button then return end
	local n = FilterCount()
	button.text:SetText(n > 0 and format("%s (%d)", AL["Filter"], n) or AL["Filter"])
	local c = n > 0 and C.title or C.text
	button.text:SetTextColor(c[1], c[2], c[3], 1)
	local e = n > 0 and C.title or C.edge
	button.box:SetEdge(e[1], e[2], e[3], 1)
end

-- the filters changed: the button, the chips and the list show it
function Forever:FilterChanged()
	self:RefreshFilterButton()
	self:RefreshFilterPanel()
	self:BuildView()
end

function Forever:RefreshFilterPanel()
	local p = self.filter
	if not p then return end
	p.class:SetOn(ClassOnly())
	for _, group in ipairs(p.groups) do
		for _, chip in ipairs(group.chips) do
			local on = TypeOn(chip.class, chip.sub)
			local c = on and C.title or C.text
			chip.text:SetTextColor(c[1], c[2], c[3], 1)
			local e = on and C.title or C.edge
			chip.box:SetEdge(e[1], e[2], e[3], 1)
		end
	end
end

-- places what there is: an item type nobody has an item of is left out (once the items are collected)
function Forever:LayoutFilter()
	local p = self.filter
	local ready = Catalog.state == "ready"
	local y = FILTER_PAD + 28 + 10 -- "Only my class" is the first row
	for _, group in ipairs(p.groups) do
		local shown = 0
		for _, chip in ipairs(group.chips) do
			if ready and Catalog:CountKind(chip.class, chip.sub) == 0 and not TypeOn(chip.class, chip.sub) then
				chip:Hide()
			else
				chip:ClearAllPoints()
				chip:SetPoint("TOPLEFT", p, "TOPLEFT", FILTER_PAD + (shown % 2) * (CHIP_W + CHIP_GAP),
					-(y + 22 + floor(shown / 2) * (CHIP_H + CHIP_GAP)))
				chip:Show()
				shown = shown + 1
			end
		end
		group.header:SetShown(shown > 0)
		if shown > 0 then
			group.header:ClearAllPoints()
			group.header:SetPoint("TOPLEFT", p, "TOPLEFT", FILTER_PAD, -y)
			y = y + 22 + ceil(shown / 2) * (CHIP_H + CHIP_GAP) + 6
		end
	end
	p.clear:ClearAllPoints()
	p.clear:SetPoint("TOPLEFT", p, "TOPLEFT", FILTER_PAD, -y)
	p:SetHeight(y + 28 + FILTER_PAD)
	self:RefreshFilterPanel()
end

local function BuildFilter()
	local host = Forever.frame
	local catcher = CreateFrame("Button", nil, host)
	catcher:SetFrameStrata("FULLSCREEN_DIALOG")
	catcher:SetAllPoints(_G.UIParent)
	catcher:Hide()
	local p = CreateFrame("Frame", nil, host)
	p:SetFrameStrata("FULLSCREEN_DIALOG")
	p:SetFrameLevel(catcher:GetFrameLevel() + 5)
	p:SetSize(FILTER_W, 100)
	p:EnableMouse(true)
	Box(p, { r = 8, fill = C.tip, edge = C.edge })
	catcher:SetScript("OnClick", function() p:Hide() end)
	p:SetScript("OnShow", function() catcher:Show() end)
	p:SetScript("OnHide", function() catcher:Hide() end)
	p:Hide()

	p.classLabel = Label(p, 12, C.text)
	p.classLabel:SetPoint("TOPLEFT", p, "TOPLEFT", FILTER_PAD, -(FILTER_PAD + 7))
	p.classLabel:SetText(AL["Only my class"])
	p.class = Kit.Switch(p, true)
	p.class:SetPoint("TOPRIGHT", p, "TOPRIGHT", -FILTER_PAD, -(FILTER_PAD + 4))
	p.class:SetScript("OnClick", function()
		local on = not ClassOnly()
		local db = Db()
		if db then db.foreverClassOnly = on end
		Forever:FilterChanged()
	end)

	p.groups = {}
	for g, group in ipairs(FILTER_GROUPS) do
		local entry = { header = Label(p, 11, C.muted), chips = {} }
		entry.header:SetText(AL[group.title])
		for _, kind in ipairs(group.types) do
			local chip = MakeButton(p, TypeName(group.class, kind[1], kind[2]), CHIP_W, function(self)
				ToggleType(self.class, self.sub)
				Forever:FilterChanged()
			end, CHIP_H)
			chip.class, chip.sub = group.class, kind[1]
			entry.chips[#entry.chips + 1] = chip
		end
		p.groups[g] = entry
	end
	p.clear = MakeButton(p, AL["Clear"], FILTER_W - 2 * FILTER_PAD, function()
		local types = FilterTypes()
		for class in pairs(types) do types[class] = nil end
		Forever:FilterChanged()
	end, 28)
	Forever.filter = p
end

function Forever:ToggleFilter()
	if not self.filter then BuildFilter() end
	local p = self.filter
	if p:IsShown() then
		p:Hide()
		return
	end
	self:LayoutFilter()
	p:ClearAllPoints()
	p:SetPoint("TOPRIGHT", self.strip.filter, "BOTTOMRIGHT", 0, -4)
	p:Show()
end

-- the two ways to look at the items, and what the strip and the footer show for each
function Forever:RefreshMode()
	if self.window then
		self.window:SetTitle(AL["Favourites"])
		self.window:SetPortrait(WINDOW_ICON)
	elseif self.title then
		self.title:SetText(AL["Favourites"])
	end
	local all = S.mode == MODE_ALL
	local strip, foot = self.strip, self.footer
	for mode, button in pairs(strip.modes) do
		local c = mode == S.mode and C.title or C.text
		button.text:SetTextColor(c[1], c[2], c[3], 1)
		button.box:SetEdge(mode == S.mode and C.title[1] or C.edge[1], mode == S.mode and C.title[2] or C.edge[2], mode == S.mode and C.title[3] or C.edge[3], 1)
	end
	strip.search:SetShown(all)
	strip.filter:SetShown(all)
	if not all and self.filter then self.filter:Hide() end
	strip.title:SetShown(not all)
	foot.showAll:SetShown(not all)
	foot.addLabel:SetShown(not all)
	foot.add:SetShown(not all)
	foot.info:SetShown(all)
	foot.hint:SetShown(all)
	self:RefreshFilterButton()
end

function Forever:SelectMode(mode)
	if S.mode == mode then return end
	S.mode = mode
	local db = Db()
	if db then db.foreverMode = mode end
	self:RefreshMode()
	self:BuildView()
end

function Forever:SelectSlot(slotID)
	S.slot = slotID
	self:BuildView()
end

-- ----------------------------------------------------------------------------
-- Building the window
-- ----------------------------------------------------------------------------
-- The game's own frames or the drawn ones: the player's choice (/al chrome) first, else what the theme asks for, as the main
-- window does (Nav.lua, ChromeWanted).
local function UseChrome()
	if not Chrome then return false end
	local choice = Nav.GetChromeChoice and Nav.GetChromeChoice()
	if choice then return choice == "blizzard" end
	local TH = Kit.TH
	return TH.layout == "foreverbronze" and TH.chrome == "blizzard"
end

-- an inner panel of the window: the game's own inset, or a drawn box. Returns the frame that holds the contents.
local function MakePanel(host, chrome, x, w)
	local holder = CreateFrame("Frame", nil, host)
	holder:SetPoint("TOPLEFT", host, "TOPLEFT", x, -TOP)
	holder:SetSize(w, PANEL_H)
	local inset = chrome and Chrome.Inset(holder, host:GetFrameLevel())
	if not inset then Box(holder, { r = 4, fill = C.panel, edge = C.edge }) end
	return holder
end

local function OutfitRowOnClick(self, button)
	if not self.key then return end
	if button == "RightButton" then
		Forever:OpenOutfitMenu(self)
	else
		Forever:SelectOutfit(self.key, self.global)
	end
end

local function CreateOutfitRow(parent, index)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(OUT_W, OUT_ROW_H)
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(index - 1) * OUT_ROW_STEP)
	b.box = Box(b, { r = 4, fill = C.field, edge = C.edge })
	b.picture = b:CreateTexture(nil, "ARTWORK")
	b.picture:SetSize(34, 34)
	b.picture:SetPoint("LEFT", b, "LEFT", 6, 0)
	b.picture:SetTexCoord(ITEM_ICON_CROP[1], ITEM_ICON_CROP[2], ITEM_ICON_CROP[3], ITEM_ICON_CROP[4])
	b.name = Label(b, 13, C.text)
	b.name:SetPoint("TOPLEFT", b, "TOPLEFT", 48, -8)
	b.name:SetPoint("RIGHT", b, "RIGHT", -8, 0)
	b.sub = Label(b, 11, C.muted)
	b.sub:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 48, 8)
	b.sub:SetPoint("RIGHT", b, "RIGHT", -8, 0)
	b:RegisterForClicks("AnyUp")
	b:SetScript("OnEnter", function(self)
		self.box:SetFill(C.fieldHover[1], C.fieldHover[2], C.fieldHover[3], 1)
		Kit.ShowTip(self, self.name:GetText(), AL["Right-click: rename, duplicate or remove"], { left = false })
	end)
	b:SetScript("OnLeave", function(self)
		self.box:SetFill(C.field[1], C.field[2], C.field[3], 1)
		Kit.HideTip()
	end)
	b:SetScript("OnClick", OutfitRowOnClick)
	b:Hide()
	return b
end

-- the outfits: the heading, new outfit, the lists, what the character wears now, save
local function BuildOutfits(left)
	local head = Label(left, 12, C.muted)
	head:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -OUT_HEAD_Y)
	head:SetText(AL["Outfits"])
	local line = Solid(left, "BORDER", C.line)
	line:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -(OUT_HEAD_Y + 20))
	line:SetSize(OUT_W, 1)

	local worn = MakeButton(left, AL["Show worn gear"], OUT_W, function() Forever:ShowWorn() end, BTN_H)
	worn:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -OUT_WORN_Y)
	Forever.worn = worn

	local area = CreateFrame("Frame", nil, left)
	area:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -OUT_ROWS_Y)
	area:SetSize(OUT_W, OUT_ROWS * OUT_ROW_STEP - (OUT_ROW_STEP - OUT_ROW_H))
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, delta)
		S.outfitScroll = mmax(0, S.outfitScroll - delta)
		Forever:RefreshOutfits()
	end)
	for i = 1, OUT_ROWS do S.outfitRows[i] = CreateOutfitRow(area, i) end
	Forever.outfitArea = area

	local new = MakeButton(left, AL["New outfit"], OUT_W, function() Forever:NewOutfit() end, BTN_H)
	new:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -OUT_NEW_Y)
	Forever.newOutfit = new
	Forever.saveButton = MakeButton(left, AL["Save outfit"], OUT_W, function() Forever:SaveOutfit() end, BTN_H)
	Forever.saveButton:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -OUT_SAVE_Y)
	Forever:RefreshSave()
end

local function BuildEquipment(left)
	local rows = SlotInfo.ROWS
	local step = (COLUMN_H - SLOT) / mmax(#rows.left - 1, 1)
	local rightX = EQ_X + SLOT + SLOT_GAP + MODEL_W + SLOT_GAP
	for i, slotID in ipairs(rows.left) do CreateSlot(left, slotID, EQ_X, PAD + floor((i - 1) * step)) end
	for i, slotID in ipairs(rows.right) do CreateSlot(left, slotID, rightX, PAD + floor((i - 1) * step)) end
	local bottomW = #rows.bottom * SLOT + (#rows.bottom - 1) * SLOT_GAP
	local centre = EQ_X + SLOT + SLOT_GAP + floor(MODEL_W / 2)
	for i, slotID in ipairs(rows.bottom) do
		CreateSlot(left, slotID, centre - floor(bottomW / 2) + (i - 1) * (SLOT + SLOT_GAP), PAD + COLUMN_H + 12)
	end

	-- the model between the two columns of slots
	local frame = CreateFrame("Frame", nil, left)
	frame:SetPoint("TOPLEFT", left, "TOPLEFT", EQ_X + SLOT + SLOT_GAP, -PAD)
	frame:SetSize(MODEL_W, COLUMN_H)
	local back = Box(frame, { r = 4, fill = C.field, edge = C.edge })
	local ok, model = pcall(CreateFrame, "DressUpModel", nil, frame, "ModelWithControlsTemplate")
	if not ok or type(model) ~= "table" then
		ok, model = pcall(CreateFrame, "DressUpModel", nil, frame)
	end
	if ok and type(model) == "table" then
		model:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
		model:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
		local rotation = MODEL_ROTATION
		model.defaultRotation = rotation
		pcall(model.SetRotation, model, rotation)
		pcall(model.SetUnit, model, "player")
		model.minZoom, model.maxZoom = 0, 1.0
		model.curRotation, model.zoomLevel, model.zoomLevelNew = rotation, MODEL_ZOOM, MODEL_ZOOM
		pcall(model.SetPortraitZoom, model, MODEL_ZOOM)
		if _G.Model_Reset then model.Reset = _G.Model_Reset end
		Forever.model = model
		-- the game works out where the character stands from the size of the frame when the model is set; a change of
		-- size (the scale of the window) leaves it off centre until the camera is set up again
		model:SetScript("OnSizeChanged", function() S.modelReset = true end)
	end
	return back
end

local function BuildStrip(right)
	local strip = CreateFrame("Frame", nil, right)
	strip:SetPoint("TOPLEFT", right, "TOPLEFT", 1, -1)
	strip:SetPoint("TOPRIGHT", right, "TOPRIGHT", -1, -1)
	strip:SetHeight(STRIP_H)
	local line = Solid(strip, "BORDER", C.line)
	line:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
	line:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	line:SetHeight(1)
	Forever.strip = strip

	-- the two ways to look at the items
	strip.modes = {}
	local previous
	for _, mode in ipairs({ MODE_FAVOURITES, MODE_ALL }) do
		local button = MakeButton(strip, mode == MODE_ALL and AL["All items"] or AL["Favourites"], 104, function() Forever:SelectMode(mode) end, 30)
		if previous then button:SetPoint("LEFT", previous, "RIGHT", 6, 0) else button:SetPoint("LEFT", strip, "LEFT", PAD, 0) end
		strip.modes[mode] = button
		previous = button
	end

	-- all items: the search field and the filter button
	strip.filter = MakeButton(strip, AL["Filter"], 96, function() Forever:ToggleFilter() end, 30)
	strip.filter:SetPoint("RIGHT", strip, "RIGHT", -PAD, 0)
	strip.search = MakeEdit(strip, 100, AL["Search"] .. "...", function(edit, userInput)
		if not userInput then return end
		S.text = edit:GetText() or ""
		S.rebuildAt = _G.GetTime() + 0.25
	end)
	strip.search:SetPoint("LEFT", previous, "RIGHT", 14, 0)
	strip.search:SetPoint("RIGHT", strip.filter, "LEFT", -14, 0)

	-- favourites: the outfit that is shown
	strip.title = Label(strip, 14, C.title)
	strip.title:SetPoint("LEFT", previous, "RIGHT", 16, 0)
	strip.title:SetPoint("RIGHT", strip, "RIGHT", -PAD, 0)
end

local function BuildFooter(right)
	local foot = CreateFrame("Frame", nil, right)
	foot:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 1, 1)
	foot:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -1, 1)
	foot:SetHeight(FOOT_H)
	local line = Solid(foot, "BORDER", C.line)
	line:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
	line:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
	line:SetHeight(1)
	Forever.footer = foot

	-- the pager, in the middle
	foot.pageText = Label(foot, 12, C.text, "CENTER")
	foot.pageText:SetPoint("CENTER", foot, "CENTER", 0, 0)
	foot.pageText:SetWidth(90)
	foot.prev = MakeButton(foot, "<", 26, function() Forever:SetPage(S.page - 1) end, 26)
	foot.prev:SetPoint("RIGHT", foot.pageText, "LEFT", -6, 0)
	foot.next = MakeButton(foot, ">", 26, function() Forever:SetPage(S.page + 1) end, 26)
	foot.next:SetPoint("LEFT", foot.pageText, "RIGHT", 6, 0)

	-- all items: what is shown, and how to use it
	foot.info = Label(foot, 13, C.text)
	foot.info:SetPoint("LEFT", foot, "LEFT", PAD + 2, 0)
	foot.info:SetPoint("RIGHT", foot.prev, "LEFT", -12, 0)
	foot.hint = Label(foot, 11, C.muted, "RIGHT")
	foot.hint:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
	foot.hint:SetPoint("LEFT", foot.next, "RIGHT", 12, 0)

	-- favourites: all slots again, add an item by its ID
	foot.showAll = MakeButton(foot, AL["All slots"], 110, function() Forever:SelectSlot(nil) end)
	foot.showAll:SetPoint("LEFT", foot, "LEFT", PAD, 0)
	foot.add = MakeEdit(foot, 90, "", function() end)
	foot.add:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
	foot.add.edit:SetNumeric(true)
	foot.add.edit:SetMaxLetters(6)
	foot.add.edit:SetScript("OnEnterPressed", function(self)
		Favourites:AddItemID(self:GetNumber())
		self:SetText("")
		self:ClearFocus()
	end)
	foot.addLabel = Label(foot, 12, C.muted, "RIGHT")
	foot.addLabel:SetPoint("RIGHT", foot.add, "LEFT", -8, 0)
	foot.addLabel:SetText(AL["Add ItemID"])
end

local function BuildGrid(right)
	local grid = CreateFrame("Frame", nil, right)
	grid:SetPoint("TOPLEFT", right, "TOPLEFT", GRID_X, -GRID_Y)
	grid:SetSize(GRID_W, GRID_H)
	grid:EnableMouseWheel(true)
	grid:SetScript("OnMouseWheel", function(_, delta)
		Forever:SetPage(S.page - delta)
	end)
	Forever.grid = grid
	Forever.message = Label(grid, 13, C.muted, "CENTER")
	Forever.message:SetPoint("CENTER", grid, "CENTER", 0, 0)
	Forever.message:SetWidth(GRID_W - 60)
	if Forever.message.SetWordWrap then Forever.message:SetWordWrap(true) end
	Forever.message:Hide()
end

local function StaticNotePopup()
	_G.StaticPopupDialogs["ATLASLOOT_FAVOURITES_REMOVE_OUTFIT"] = {
		text = AL["Remove the outfit %s?"],
		button1 = AL["Remove"],
		button2 = AL["Cancel"],
		whileDead = true,
		hideOnEscape = true,
		OnAccept = function() Forever:DoRemoveOutfit() end,
	}
	_G.StaticPopupDialogs["ATLASLOOT_FAVOURITES_RENAME_OUTFIT"] = {
		text = AL["Enter a new name for %s"],
		button1 = AL["Save"],
		button2 = AL["Cancel"],
		whileDead = true,
		hideOnEscape = true,
		maxLetters = 40,
		hasEditBox = true,
		OnAccept = function(self) Forever:RenameOutfit(self.EditBox:GetText()) end,
	}
	if _G.StaticPopupDialogs["ATLASLOOT_FAVOURITE_NOTE_POPUP"] then return end
	_G.StaticPopupDialogs["ATLASLOOT_FAVOURITE_NOTE_POPUP"] = {
		text = AL["Enter a note for %s"],
		button1 = AL["Save"],
		button2 = AL["Cancel"],
		whileDead = true,
		hideOnEscape = true,
		maxLetters = 100,
		hasEditBox = true,
		OnAccept = function(self)
			if GUI.popupNoteId then
				Favourites:SetItemNote(GUI.popupNoteId, self.EditBox:GetText())
				GUI.popupNoteId = nil
			end
		end,
	}
end

-- the size of the window: its own enlargement, the scale of the favourites settings, and never more than the screen holds
function Forever:ApplyScale()
	local host = self.frame
	if not host then return end
	local db = Db()
	local scale = WINDOW_SCALE * ((db and tonumber(db.scale)) or 1)
	local parent = _G.UIParent
	local width, height = parent:GetWidth(), parent:GetHeight()
	if width and width > 0 then scale = math.min(scale, width * 0.95 / WIN_W) end
	if height and height > 0 then scale = math.min(scale, height * 0.95 / WIN_H) end
	host:SetScale(math.max(scale, 0.5))
end

-- sets the camera of the big model up again, so the character stands in the middle of its frame
function Forever:ResetModel()
	local model = self.model
	if not model then return end
	local rotation = model.defaultRotation or 0
	pcall(model.SetUnit, model, "player")
	pcall(model.SetRotation, model, rotation)
	model.curRotation, model.zoomLevel, model.zoomLevelNew = rotation, MODEL_ZOOM, MODEL_ZOOM
	pcall(model.SetPortraitZoom, model, MODEL_ZOOM)
	if model.SetPosition then pcall(model.SetPosition, model, 0, 0, MODEL_LIFT) end
	if model.RefreshCamera then pcall(model.RefreshCamera, model) end
	self:RefreshSlots() -- the new camera starts with an undressed character
end

-- every piece, or an error: nothing is shown until it has all been made
local function Build()
	local name = "AtlasLoot_GUI-FavouritesForeverFrame"
	local host = CreateFrame("Frame", name, _G.UIParent)
	host:SetSize(WIN_W, WIN_H)
	host:SetPoint("CENTER")
	host:SetMovable(true)
	host:EnableMouse(true)
	host:RegisterForDrag("LeftButton")
	host:SetScript("OnDragStart", host.StartMoving)
	host:SetScript("OnDragStop", host.StopMovingOrSizing)
	host:SetToplevel(true)
	host:SetClampedToScreen(true)
	Forever.frame = host

	local chrome = UseChrome()
	if chrome then
		local window = Chrome.Window(host)
		if window then
			Forever.window = window
		else
			chrome = false
		end
	end
	if not chrome then
		Forever.box = Kit.WindowBox(host)
		local head = Kit.WindowHeader(host, { height = 40, title = AL["Favourites"], drag = true })
		Forever.title = head.title
	end
	Forever.chrome = chrome

	local left = MakePanel(host, chrome, SIDE, LEFT_W)
	local right = MakePanel(host, chrome, SIDE + LEFT_W + GAP, RIGHT_W)
	BuildEquipment(left)
	BuildOutfits(left)
	BuildStrip(right)
	BuildFooter(right)
	BuildGrid(right)
	StaticNotePopup()

	host:SetScript("OnShow", function() Forever:OnShow() end)
	host:SetScript("OnUpdate", function(_, elapsed) Forever:OnUpdate(elapsed) end)
	host:SetScript("OnEvent", function(_, event) if event == "GET_ITEM_INFO_RECEIVED" then S.infoDirty = true end end)
	host:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	_G.tinsert(_G.UISpecialFrames, name)
	host:Hide()
end

-- ----------------------------------------------------------------------------
-- Running
-- ----------------------------------------------------------------------------
function Forever:OnShow()
	self:ApplyScale()
	AtlasLoot.NewMarkers:Mark("favourites") -- the NEW marker on the Favourites button is done with
	S.modelReset = true
	if self.filter then self.filter:Hide() end
	local db = Db()
	S.loadOutfit = false
	if self:EnsureVisibleActive() then UpdateItemFrame() end -- the classic window may have left a removed base list active
	S.loadOutfit = false
	self:DeriveSlotItems()
	-- the way the player left it; the first time the outfit that holds favourites shows them, an empty one shows every item
	local mode = db and (db.foreverMode or db.foreverTab)
	if mode == "transmog" then mode = MODE_ALL end
	if mode ~= MODE_ALL and mode ~= MODE_FAVOURITES then
		mode = #self.list.ALL > 0 and MODE_FAVOURITES or MODE_ALL
	end
	S.mode = mode
	self:RefreshMode()
	self:RefreshList()
	self:RefreshSlots()
	self:BuildView()
end

function Forever:OnUpdate(elapsed)
	local now = _G.GetTime()
	if S.modelReset then
		S.modelReset = false
		self:ResetModel()
	end
	if S.mode == MODE_ALL and S.slot and Catalog.state ~= "ready" and Catalog.state ~= "failed" and Catalog.state ~= "idle" then
		Catalog:Step(4)
		if Catalog.state == "ready" or Catalog.state == "failed" or now - (S.lastProgress or 0) > 0.1 then
			S.lastProgress = now
			self:BuildView(true)
		end
		return
	end
	if S.rebuildAt and now >= S.rebuildAt then
		S.rebuildAt = nil
		self:BuildView()
	end
	if S.infoDirty and now - (S.lastInfo or 0) > 0.3 then
		S.infoDirty = false
		S.lastInfo = now
		self:RefreshTiles(true)
		if S.view.pending > 0 and S.pendingSince and now - S.pendingSince < PENDING_GIVE_UP then
			self:BuildView(true)
		end
	elseif S.view.pending > 0 and S.pendingSince and now - S.pendingSince < PENDING_GIVE_UP and now - (S.lastPoll or 0) > PENDING_POLL then
		S.lastPoll = now
		self:BuildView(true)
	end
end

-- ----------------------------------------------------------------------------
-- Taking the place of the classic window
-- ----------------------------------------------------------------------------
local originals = {
	Toggle = GUI.Toggle,
	ItemListUpdate = GUI.ItemListUpdate,
	OnProfileChanged = GUI.OnProfileChanged,
	OnStatusChanged = GUI.OnStatusChanged,
	OnItemNoteChange = GUI.OnItemNoteChange,
}

local function Active()
	return Forever.frame and not Forever.failed and Nav.GetStyle and Nav.GetStyle() == "nav"
end

local function Wanted()
	return not Forever.failed and Nav.GetStyle and Nav.GetStyle() == "nav"
end

local function Shown()
	return Active() and Forever.frame:IsShown()
end

function GUI:Toggle()
	if not Wanted() then return originals.Toggle(self) end
	if not Forever.frame then
		local ok, err = pcall(Build)
		if not ok then
			Forever.failed = true
			if Forever.frame then Forever.frame:Hide() end
			AtlasLoot:Print("The Forever favourites window could not be shown, the classic one is used instead: " .. tostring(err))
			return originals.Toggle(self)
		end
	end
	if Forever.frame:IsShown() then Forever.frame:Hide() else Forever.frame:Show() end
end

-- a change of what is favourite: the list and the counts are made again, what is tried on stays
local function Changed(self)
	if not Shown() then return originals.ItemListUpdate(self) end
	if S.saving then return end
	if S.loadOutfit then
		Forever:LoadOutfit()
		return
	end
	Forever:DeriveSlotItems(true)
	Forever:RefreshList()
	if S.mode == MODE_FAVOURITES then
		Forever:BuildView(true)
	else
		Forever:RefreshTiles()
		Forever:RefreshSlotLooks()
	end
end

function GUI:ItemListUpdate()
	if Active() then
		if Shown() then Changed(self) end
		return
	end
	return originals.ItemListUpdate(self)
end

function GUI:OnProfileChanged()
	if Active() then
		if Shown() then Forever:OnShow() end
		return
	end
	return originals.OnProfileChanged(self)
end

function GUI:OnStatusChanged()
	if Active() then
		if Shown() then Changed(self) end
		return
	end
	return originals.OnStatusChanged(self)
end

function GUI:OnItemNoteChange(itemId, note)
	if not Active() then return originals.OnItemNoteChange(self, itemId, note) end
	self.popupNoteId = itemId
	local _, itemLink = Compat.GetItemInfo(itemId)
	local itemNote = Favourites:GetItemNote(itemId)
	local popup = _G.StaticPopup_Show("ATLASLOOT_FAVOURITE_NOTE_POPUP", itemLink)
	if popup then popup.EditBox:SetText(itemNote or "") end
end
