-- ----------------------------------------------------------------------------
-- The "What's new" window in the Atlas Nav style.
--
-- Core/Changelog.lua owns the entries and decides when to show them; when AtlasLoot.db.GUI.style is "nav" it hands
-- the entries to this window instead of drawing its own (Changelog:Show). The window lists the updates on the left
-- and shows the selected one on the right: its title and date, the summary, and for every instance the bosses with the
-- items that were added, as icons with a tooltip. If drawing fails, Changelog:Show falls back to its own window.
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local Nav = AtlasLoot.GUI and AtlasLoot.GUI.Nav
local Kit = Nav and Nav.Kit
if not Kit then return end
local Compat = ALPrivate.Compat
local AL = AtlasLoot.Locales

local type, ipairs, pcall, tostring, tonumber = type, ipairs, pcall, tostring, tonumber
local mmax, mmin = math.max, math.min
local CreateFrame = CreateFrame
local C, Solid, Label, Icon, Panel, Box, Accent = Kit.C, Kit.Solid, Kit.Label, Kit.Icon, Kit.Panel, Kit.Box, Kit.Accent
local WindowBox, SkinClose, SelAlpha = Kit.WindowBox, Kit.SkinClose, Kit.SelAlpha

local W = {}
Nav.ChangelogWindow = W

local WIN_W, WIN_H = 720, 560
local NAV_W, HEAD_H, FOOT_H = 190, 44, 52
local MARGIN = 24
local GUTTER = 12
local DETAIL_W = WIN_W - NAV_W - 2 * MARGIN - GUTTER
local VIEW_H = WIN_H - HEAD_H - FOOT_H - 2 * 16
local QUESTION_MARK_ICON = 134400
local ITEM_ROW_H, ITEM_ICON = 32, 22

local Button = Kit.Button

local function WrappedText(parent, size, c)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	Kit.SetFont(fs, size)
	fs:SetTextColor(c[1], c[2], c[3], 1)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	if fs.SetWordWrap then fs:SetWordWrap(true) end
	return fs
end

-- ----------------------------------------------------------------------------
-- Items
-- ----------------------------------------------------------------------------
local function ApplyItem(button)
	local id = button.itemID
	local _, link = Compat.GetItemInfo(id)
	button.link = link
	button.icon:SetTexture(Compat.GetItemIconByID(id) or QUESTION_MARK_ICON)
	button.text:SetText(link or button.fallbackName or ("item:"..id))
end

-- one item: its icon and its name, coloured by quality (the link), with the game's item tooltip
local function CreateItemButton(layer)
	local b = Button(layer, DETAIL_W - 32, ITEM_ROW_H)
	b.hover = Panel(b, { r = 7, sub = 0 })
	b.hover:SetColor(1, 1, 1, 0.07)
	b.hover:Hide()
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ITEM_ICON, ITEM_ICON)
	b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.mask = Kit.MaskTexture(b, b.icon)
	b.text = Label(b, 12, C.text)
	b.text:SetPoint("LEFT", b.icon, "RIGHT", 10, 0)
	b.text:SetPoint("RIGHT", b, "RIGHT", -8, 0)
	b:SetScript("OnEnter", function(self)
		self.hover:Show()
		_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		_G.GameTooltip:SetHyperlink(self.link or ("item:"..self.itemID))
		_G.GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self)
		self.hover:Hide()
		_G.GameTooltip:Hide()
	end)
	b:SetScript("OnClick", function(self)
		-- shift-click links the item in chat, ctrl-click previews it, like everywhere else in the game
		if self.link and _G.HandleModifiedItemClick then _G.HandleModifiedItemClick(self.link) end
	end)
	return b
end

-- ----------------------------------------------------------------------------
-- The window
-- ----------------------------------------------------------------------------
function W:Create()
	if self.frame then return self.frame end
	local name = "AtlasLootChangelogNavFrame"
	local f = CreateFrame("Frame", name, _G.UIParent)
	f:SetSize(WIN_W, WIN_H)
	f:SetPoint("CENTER", 0, 40)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:Hide()
	self.frame = f
	WindowBox(f)
	_G.tinsert(_G.UISpecialFrames, name)

	-- header
	Kit.WindowHeader(f, { height = HEAD_H, title = AL["What's new in AtlasLoot Continued"], drag = true })

	-- list of updates
	local nav = CreateFrame("Frame", nil, f)
	nav:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -HEAD_H)
	nav:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, FOOT_H)
	nav:SetWidth(NAV_W - 1)
	local navBg = Solid(nav, "BACKGROUND", C.panel)
	navBg:SetAllPoints(nav)
	local navEdge = Solid(nav, "BORDER", C.line)
	navEdge:SetPoint("TOPRIGHT", nav, "TOPRIGHT", 0, 0)
	navEdge:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	navEdge:SetWidth(1)
	local navLabel = Label(nav, 10, C.dim)
	navLabel:SetPoint("TOPLEFT", nav, "TOPLEFT", 18, -18)
	navLabel:SetText(string.upper(AL["Updates"]))
	self.nav, self.navRows = nav, {}
	-- the rows live in a scroll frame of their own: it clips them, so a long list never runs over the footer
	local navScroll = CreateFrame("ScrollFrame", nil, nav)
	navScroll:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, -40)
	navScroll:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", -1, 4)
	local navChild = CreateFrame("Frame", nil, navScroll)
	navChild:SetSize(NAV_W - 1, 1)
	navScroll:SetScrollChild(navChild)
	navScroll:EnableMouseWheel(true)
	navScroll:SetScript("OnMouseWheel", function(s, delta)
		local range = mmax(0, (self.navHeight or 0) - s:GetHeight())
		s:SetVerticalScroll(mmin(mmax(s:GetVerticalScroll() - delta * 58, 0), range))
	end)
	self.navScroll, self.navChild = navScroll, navChild

	-- the selected update: a scroll frame, with the cards below the text in a layer of their own
	self.scroll = CreateFrame("ScrollFrame", nil, f)
	self.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", NAV_W + MARGIN, -(HEAD_H + 16))
	self.scroll:SetSize(DETAIL_W + GUTTER, VIEW_H)
	self.child = CreateFrame("Frame", nil, self.scroll)
	self.child:SetSize(DETAIL_W, 1)
	self.scroll:SetScrollChild(self.child)
	self.layer = CreateFrame("Frame", nil, self.child)
	self.layer:SetAllPoints(self.child)
	self.layer:SetFrameLevel(self.child:GetFrameLevel() + 5)
	self.pools = { fs = {}, cards = {}, tags = {}, items = {} }
	self.used = { fs = 0, cards = 0, tags = 0, items = 0 }
	self.scroll:EnableMouseWheel(true)
	self.scroll:SetScript("OnMouseWheel", function(s, delta)
		local range = mmax(0, (self.contentHeight or 0) - VIEW_H)
		s:SetVerticalScroll(mmin(mmax(s:GetVerticalScroll() - delta * 60, 0), range))
		self:UpdateThumb()
	end)
	self.bar = Kit.ScrollBar(f, self.scroll, function() return mmax(0, (self.contentHeight or 0) - VIEW_H) end)

	-- footer
	local foot = CreateFrame("Frame", nil, f)
	foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	foot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	foot:SetHeight(FOOT_H - 1)
	local footLine = Solid(foot, "BORDER", C.line)
	footLine:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
	footLine:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
	footLine:SetHeight(1)
	local switch = Kit.Switch(foot, true)
	switch:SetPoint("LEFT", foot, "LEFT", 20, 0)
	self.switch = switch
	local switchLabel = Label(foot, 12, C.muted)
	switchLabel:SetPoint("LEFT", switch, "RIGHT", 10, 0)
	switchLabel:SetText(AL["Show this window after an update"])
	switch:SetScript("OnClick", function()
		self.autoShow = not self.autoShow
		if self.opts and self.opts.setAutoShow then self.opts.setAutoShow(self.autoShow) end
		self:RefreshSwitch()
	end)
	local ok = Button(foot, 100, 30)
	ok:SetPoint("RIGHT", foot, "RIGHT", -20, 0)
	ok.box = Box(ok, { r = 8, fill = { Accent() }, edge = { Accent() } })
	local okText = Label(ok, 12, C.ink, "CENTER")
	okText:SetAllPoints(ok)
	okText:SetText(AL["Close"])
	ok:SetScript("OnClick", function() f:Hide() end)

	f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	f:SetScript("OnEvent", function(_, event)
		if event == "GET_ITEM_INFO_RECEIVED" and f:IsShown() then
			for i = 1, self.used.items do
				local b = self.pools.items[i]
				if b:IsShown() then ApplyItem(b) end
			end
		end
	end)
	return f
end

function W:RefreshSwitch()
	self.switch:SetOn(self.autoShow)
end

function W:UpdateThumb()
	self.bar:Update()
end

-- ----------------------------------------------------------------------------
-- The list of updates
-- ----------------------------------------------------------------------------
function W:RefreshList()
	local r, g, b = Accent()
	for i = 1, #self.entries do
		local entry = self.entries[i]
		local row = self.navRows[i]
		if not row then
			row = Button(self.navChild, NAV_W - 20, 54)
			row.hover = Panel(row, { r = 8, sub = 0 })
			row.hover:SetColor(1, 1, 1, 0.05)
			row.hover:Hide()
			row.sel = Panel(row, { r = 8, sub = 1 })
			row.sel:Hide()
			row.date = Label(row, 10, C.dim)
			row.date:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -9)
			row.date:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -9)
			row.title = WrappedText(row, 12, C.muted)
			row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -24)
			row.title:SetSize(NAV_W - 20 - 22, 26)
			row:SetScript("OnEnter", function(self) self.hover:Show() end)
			row:SetScript("OnLeave", function(self) self.hover:Hide() end)
			row:SetScript("OnClick", function(self) W:Select(self.entry) end)
			self.navRows[i] = row
		end
		row.entry = entry
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", self.navChild, "TOPLEFT", 10, -(i - 1) * 58)
		row.date:SetText(tostring(entry.date or ""))
		row.title:SetText(tostring(entry.title or ""))
		if entry == self.selected then
			row.sel:SetColor(r, g, b, SelAlpha(0.16))
			row.sel:Show()
			row.title:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		else
			row.sel:Hide()
			row.title:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
		end
		row:Show()
	end
	for i = #self.entries + 1, #self.navRows do self.navRows[i]:Hide() end
	self.navHeight = #self.entries * 58
	self.navChild:SetHeight(mmax(1, self.navHeight))
end

-- ----------------------------------------------------------------------------
-- The selected update
-- ----------------------------------------------------------------------------
local function Next(self, kind, create)
	local used = self.used[kind] + 1
	self.used[kind] = used
	local object = self.pools[kind][used]
	if not object then
		object = create(self)
		self.pools[kind][used] = object
	end
	object:Show()
	return object
end

local function NextText(self, size, c)
	local fs = Next(self, "fs", function(w) return WrappedText(w.layer, 12, C.text) end)
	Kit.SetFont(fs, size)
	fs:SetTextColor(c[1], c[2], c[3], 1)
	fs:ClearAllPoints()
	fs:SetWidth(DETAIL_W)
	return fs
end

local function NextCard(self)
	return Next(self, "cards", function(w)
		local card = CreateFrame("Frame", nil, w.child)
		card.box = Box(card, { r = 10, fill = C.panel, edge = C.edge })
		return card
	end)
end

local function NextTag(self, text, accent)
	local tag = Next(self, "tags", function(w)
		local t = CreateFrame("Frame", nil, w.layer)
		t:SetHeight(22)
		t.box = Box(t, { r = 11, fill = C.field, edge = C.edge })
		t.text = Label(t, 11, C.muted, "CENTER")
		t.text:SetAllPoints(t)
		return t
	end)
	tag.text:SetText(text)
	tag:SetWidth(mmax(40, tag.text:GetStringWidth() + 20))
	local r, g, b = Accent()
	local c = accent == "accent" and { r, g, b } or nil
	if c then
		tag.box:SetFill(c[1] * 0.25, c[2] * 0.25, c[3] * 0.25, 1)
		tag.box:SetEdge(c[1] * 0.55, c[2] * 0.55, c[3] * 0.55, 1)
		tag.text:SetTextColor(c[1], c[2], c[3], 1)
	else
		tag.box:SetFill(C.field[1], C.field[2], C.field[3], 1)
		tag.box:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
		tag.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	end
	return tag
end

local function CountItems(section)
	local count = 0
	for _, boss in ipairs(section.bosses or {}) do count = count + #(boss.items or {}) end
	return count
end

function W:Render(entry)
	for kind, pool in pairs(self.pools) do
		for i = 1, #pool do pool[i]:Hide() end
		self.used[kind] = 0
	end
	local y = 0
	local isLatest = entry == self.entries[1]

	-- tags: latest, date
	local x = 0
	if isLatest then
		local tag = NextTag(self, AL["Latest"], "accent")
		tag:ClearAllPoints()
		tag:SetPoint("TOPLEFT", self.layer, "TOPLEFT", x, -y)
		x = x + tag:GetWidth() + 8
	end
	if entry.date then
		local tag = NextTag(self, tostring(entry.date))
		tag:ClearAllPoints()
		tag:SetPoint("TOPLEFT", self.layer, "TOPLEFT", x, -y)
	end
	y = y + 22 + 12

	local title = NextText(self, 20, C.text)
	title:SetPoint("TOPLEFT", self.layer, "TOPLEFT", 0, -y)
	title:SetText(tostring(entry.title or ""))
	y = y + title:GetStringHeight() + 10

	if entry.summary and entry.summary ~= "" then
		local summary = NextText(self, 13, C.muted)
		summary:SetPoint("TOPLEFT", self.layer, "TOPLEFT", 0, -y)
		summary:SetText(entry.summary)
		y = y + summary:GetStringHeight() + 16
	end

	for _, section in ipairs(entry.sections or {}) do
		local items = CountItems(section)
		local card = NextCard(self)
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", self.child, "TOPLEFT", 0, -y)
		card:SetWidth(DETAIL_W)
		local cy = 0
		local name = NextText(self, 13, C.text)
		name:SetPoint("TOPLEFT", self.layer, "TOPLEFT", 16, -(y + 14))
		name:SetWidth(DETAIL_W - 120)
		name:SetText(tostring(section.name or ""))
		local count = NextText(self, 11, C.dim)
		count:SetWidth(90)
		count:SetJustifyH("RIGHT")
		count:SetPoint("TOPRIGHT", self.layer, "TOPLEFT", DETAIL_W - 16, -(y + 16))
		count:SetText(items == 1 and AL["1 item"] or (items.." "..AL["items"]))
		cy = 40

		for _, boss in ipairs(section.bosses or {}) do
			local line = NextText(self, 11, C.muted)
			line:SetPoint("TOPLEFT", self.layer, "TOPLEFT", 16, -(y + cy + 4))
			line:SetWidth(DETAIL_W - 32)
			line:SetText(string.upper(tostring(boss.name or "")))
			cy = cy + 24
			for _, item in ipairs(boss.items or {}) do
				local button = Next(self, "items", function(w) return CreateItemButton(w.layer) end)
				if type(item) == "table" then
					button.itemID, button.fallbackName = item[1], item[2]
				else
					button.itemID, button.fallbackName = item, nil
				end
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", self.layer, "TOPLEFT", 16, -(y + cy))
				ApplyItem(button)
				cy = cy + ITEM_ROW_H + 2
			end
			cy = cy + 10
		end
		card:SetHeight(cy + 4)
		y = y + cy + 4 + 12
	end

	self.contentHeight = y + 8
	self.child:SetHeight(self.contentHeight)
	self.scroll:SetVerticalScroll(0)
	self:UpdateThumb()
end

function W:Select(entry)
	self.selected = entry
	self:RefreshList()
	self:Render(entry)
end

-- list: the entries to show first, newest first; all: every entry, newest first; opts: { autoShow = bool, setAutoShow = function }
-- Returns true when the window was shown, false when drawing failed (the classic window should be used then).
function W:Show(list, all, opts)
	local ok, err = pcall(function()
		local f = self:Create()
		self.opts, self.autoShow = opts, opts and opts.autoShow ~= false
		self.entries = all
		self.selected = list[1] or all[1]
		self:RefreshList()
		self:RefreshSwitch()
		self:Render(self.selected)
		Kit.RefreshIcons()
		f:Show()
	end)
	if not ok then
		AtlasLoot:Print("The Atlas Nav changelog window failed, the classic one is used instead: "..tostring(err))
		if self.frame then self.frame:Hide() end
		return false
	end
	return true
end
