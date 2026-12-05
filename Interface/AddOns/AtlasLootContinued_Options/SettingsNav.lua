-- ----------------------------------------------------------------------------
-- The settings window in the Atlas Nav style.
--
-- The options themselves are unchanged: they are the AceConfig option tables in Main.lua, Windows.lua, Addons.lua
-- and so on, registered with AceConfig as "AtlasLoot". This file draws them in its own window (a section list on
-- the left, rows with the label on the left and the control on the right) instead of through AceConfigDialog. It
-- understands the parts of AceConfig the AtlasLoot options use: groups (tree, tab and select child groups, inline
-- groups), toggle, select, range, color, execute, input, header and description, the get/set/handler lookup up the
-- tree, and name, desc, values, hidden, disabled and confirm as values or functions.
--
-- AtlasLoot.db.GUI.style decides which window opens: "nav" uses this one, "legacy" the AceConfigDialog window. If
-- drawing fails, the AceConfigDialog window opens instead.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local LibStub = _G.LibStub
local AtlasLoot = _G.AtlasLoot
local Options = AtlasLoot.Options
local AL = AtlasLoot.Locales
local Kit = AtlasLoot.GUI and AtlasLoot.GUI.Nav and AtlasLoot.GUI.Nav.Kit
if not Kit then return end

-- lua
local type, pairs, ipairs, tostring, tonumber, pcall, error, select, unpack = type, pairs, ipairs, tostring, tonumber, pcall, error, select, unpack
local tinsert, tremove, tsort, tconcat = table.insert, table.remove, table.sort, table.concat
local mmax, mmin, floor = math.max, math.min, math.floor
local sformat, slower, supper = string.format, string.lower, string.upper

local CreateFrame = CreateFrame
local C, Solid, Label, Icon, Panel, Box, Accent = Kit.C, Kit.Solid, Kit.Label, Kit.Icon, Kit.Panel, Kit.Box, Kit.Accent
local WindowBox, SkinClose, SelAlpha = Kit.WindowBox, Kit.SkinClose, Kit.SelAlpha
local WHITE, ICON_PATH = Kit.WHITE, Kit.ICON_PATH

local APP = "AtlasLoot"
local UI_NAME = "AtlasLootNav-1.0" -- AceConfigRegistry wants a name with a version number
local SN = {}
Options.Nav = SN

local WIN_W, WIN_H = 880, 600
local NAV_W, HEAD_H = 220, 44
local MAIN_X = NAV_W
local GUTTER = 12 -- the 6 pixel scroll bar plus 6 pixels of space between it and the rows
local ROW_W = WIN_W - NAV_W - 56 - GUTTER -- the content width: window - section list - margins - gutter
local ROW_MIN_H = 42
local TEXT_W = 340 -- the width of a row's label and description

-- ----------------------------------------------------------------------------
-- AceConfig lookups
-- ----------------------------------------------------------------------------
local INHERITED = { set = true, get = true, func = true, confirm = true, validate = true, disabled = true, hidden = true }
local LITERAL_STRING = { name = true, desc = true, confirmText = true, icon = true, usage = true, width = true, image = true, fontSize = true }
local ALL_LITERAL = { type = true, descStyle = true }

local function SubOption(group, key)
	return group.args and group.args[key]
end

local function MakeInfo(options, path, option, handler)
	local info = {
		options = options, appName = APP, [0] = APP, arg = option.arg, handler = handler,
		option = option, type = option.type, uiType = "dialog", uiName = UI_NAME,
	}
	for i = 1, #path do info[i] = path[i] end
	return info
end

-- the value of an option's member, called when it is a function (or a method name of the handler), like AceConfigDialog
local function Member(name, option, options, path, ...)
	local member
	if INHERITED[name] then
		local group = options
		member = group[name]
		for i = 1, #path do
			group = SubOption(group, path[i])
			if group[name] ~= nil then member = group[name] end
		end
	else
		member = option[name]
	end
	if not ALL_LITERAL[name] and (type(member) == "function" or (not LITERAL_STRING[name] and type(member) == "string")) then
		local group, handler = options, options.handler
		for i = 1, #path do
			group = SubOption(group, path[i])
			handler = group.handler or handler
		end
		local info = MakeInfo(options, path, option, handler)
		if type(member) == "function" then
			return member(info, ...)
		elseif handler and handler[member] then
			return handler[member](handler, info, ...)
		end
		error(sformat("Method %s doesn't exist in handler for type %s", member, name))
	end
	return member
end

local function Hidden(option, options, path)
	return option.guiHidden or option.dialogHidden or Member("hidden", option, options, path)
end

-- a group's children as { key, option } sorted like AceConfigDialog does: by order, then by name
local function SortedChildren(group, options, path, wantGroups)
	local list = {}
	for key, option in pairs(group.args or {}) do
		if type(option) == "table" then
			path[#path + 1] = key
			local isGroup = option.type == "group"
			local inline = isGroup and (option.inline or option.dialogInline or option.guiInline)
			local show = not Hidden(option, options, path)
			if show and wantGroups ~= nil then
				show = (isGroup and not inline) == wantGroups
			end
			if show then
				local order = Member("order", option, options, path)
				local name = Member("name", option, options, path)
				list[#list + 1] = { key = key, option = option, order = tonumber(order) or 100, name = slower(tostring(name or key)) }
			end
			path[#path] = nil
		end
	end
	tsort(list, function(a, b)
		if a.order ~= b.order then
			-- a negative order sorts after everything else, like in AceConfigDialog
			if a.order < 0 and b.order >= 0 then return false end
			if a.order >= 0 and b.order < 0 then return true end
			return a.order < b.order
		end
		if a.name ~= b.name then return a.name < b.name end
		return tostring(a.key) < tostring(b.key)
	end)
	return list
end

local function Copy(path)
	local t = {}
	for i = 1, #path do t[i] = path[i] end
	return t
end

local function PathKey(path)
	return tconcat(path, "\001")
end

-- ----------------------------------------------------------------------------
-- Small pieces
-- ----------------------------------------------------------------------------
local Button, Field = Kit.Button, Kit.Field

-- entries: { { key =, text = }, ... }. The popup list is the one of the kit, below the owner with the right edges aligned;
-- it is kept in SN.dropdown so that closing the window can close it.
function SN:OpenDropdown(owner, entries, current, onPick)
	self.dropdown = Kit.OpenDropdown(owner, entries, current, onPick, { right = true })
end

-- ----------------------------------------------------------------------------
-- Colour picker (the client's own), for the API of any client
-- ----------------------------------------------------------------------------
local function ShowColorPicker(r, g, b, a, hasAlpha, onChange)
	local picker = _G.ColorPickerFrame
	if not picker then return end
	local function Current()
		local nr, ng, nb = picker:GetColorRGB()
		local na = 1
		if hasAlpha then
			if picker.GetColorAlpha then
				na = picker:GetColorAlpha()
			elseif _G.OpacitySliderFrame then
				na = 1 - _G.OpacitySliderFrame:GetValue()
			end
		end
		return nr, ng, nb, na
	end
	if picker.SetupColorPickerAndShow then
		picker:SetupColorPickerAndShow({
			r = r, g = g, b = b, opacity = hasAlpha and a or nil, hasOpacity = hasAlpha,
			swatchFunc = function() onChange(Current()) end,
			opacityFunc = function() onChange(Current()) end,
			cancelFunc = function() onChange(r, g, b, a) end,
		})
		return
	end
	picker:Hide()
	picker:SetFrameStrata("FULLSCREEN_DIALOG")
	picker:SetClampedToScreen(true)
	picker.func = function() onChange(Current()) end
	picker.hasOpacity = hasAlpha
	picker.opacityFunc = function() onChange(Current()) end
	if hasAlpha then picker.opacity = 1 - (a or 0) end
	picker:SetColorRGB(r, g, b)
	picker.cancelFunc = function() onChange(r, g, b, a) end
	picker:Show()
end

-- ----------------------------------------------------------------------------
-- Scroll bar: a thumb in the gutter right of a scroll frame, which can be dragged
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- Rows
-- ----------------------------------------------------------------------------
local CREATE = {}

-- the label, the description below it and the line under the row, shared by most row kinds
local function BaseRow(self, withButtonBehaviour)
	local row = CreateFrame(withButtonBehaviour and "Button" or "Frame", nil, self.child)
	row:SetWidth(ROW_W)
	row.line = Solid(row, "BORDER", C.line)
	row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.line:SetHeight(1)
	row.label = Label(row, 13, C.text)
	row.label:SetSize(TEXT_W, 16)
	row.desc = row:CreateFontString(nil, "OVERLAY")
	Kit.SetFont(row.desc, 11, "regular")
	row.desc:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	row.desc:SetJustifyH("LEFT")
	row.desc:SetJustifyV("TOP")
	if row.desc.SetWordWrap then row.desc:SetWordWrap(true) end
	row.desc:SetWidth(TEXT_W)
	return row
end

-- fills in label and description, returns the row height
local function Texts(row, label, desc, disabled)
	row.label:ClearAllPoints()
	row.desc:ClearAllPoints()
	row.label:SetText(label or "")
	local c = disabled and C.dim or C.text
	row.label:SetTextColor(c[1], c[2], c[3], 1)
	if desc and desc ~= "" then
		row.desc:SetText(desc)
		row.desc:Show()
		local h = row.desc:GetStringHeight()
		row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -10)
		row.desc:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -29)
		return mmax(ROW_MIN_H, 29 + h + 10)
	end
	row.desc:SetText("")
	row.desc:Hide()
	row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
	return ROW_MIN_H
end

CREATE.toggle = function(self)
	local row = BaseRow(self, true)
	row.switch = Kit.Switch(row)
	row.switch:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row:SetScript("OnClick", function(self)
		if self.disabled then return end
		self.onChange(not self.value)
	end)
	return row
end

local function SetToggle(row, value, disabled)
	row.value, row.disabled = value and true or false, disabled
	row.switch:SetOn(row.value, disabled)
	row:SetAlpha(disabled and 0.6 or 1)
end

CREATE.select = function(self)
	local row = BaseRow(self)
	row.field = Field(row, 190, 28)
	row.field:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.fieldText = Label(row.field, 12, C.text)
	row.fieldText:SetPoint("LEFT", row.field, "LEFT", 12, 0)
	row.fieldText:SetPoint("RIGHT", row.field, "RIGHT", -28, 0)
	row.chev = Icon(row.field, "chevron_down", 12, C.muted)
	row.chev:SetPoint("RIGHT", row.field, "RIGHT", -10, 0)
	row.field:SetScript("OnClick", function(f)
		local r = f:GetParent()
		if r.disabled then return end
		SN:OpenDropdown(f, r.entries, r.value, r.onChange)
	end)
	return row
end

CREATE.range = function(self)
	local row = BaseRow(self)
	row.valueText = Label(row, 12, C.muted, "RIGHT")
	row.valueText:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.valueText:SetWidth(54)
	local s = CreateFrame("Slider", nil, row)
	s:SetSize(170, 18)
	s:SetPoint("RIGHT", row.valueText, "LEFT", -12, 0)
	s:SetOrientation("HORIZONTAL")
	s:SetThumbTexture(WHITE)
	s:GetThumbTexture():SetSize(14, 14)
	s:GetThumbTexture():SetAlpha(0)
	local track = Solid(s, "BACKGROUND", C.edge)
	track:SetPoint("LEFT", s, "LEFT", 0, 0)
	track:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	track:SetHeight(4)
	row.fill = Solid(s, "ARTWORK", C.edge)
	row.fill:SetPoint("LEFT", s, "LEFT", 0, 0)
	row.fill:SetHeight(4)
	row.knob = Panel(s, { r = 7, anchor = s:GetThumbTexture(), layer = "OVERLAY" })
	row.knob:SetColor(1, 1, 1, 1)
	row.slider = s
	s:SetScript("OnValueChanged", function(f, value)
		local r = f:GetParent()
		if r.updating then return end
		local step = r.step
		if step and step > 0 then value = floor(value / step + 0.5) * step end
		value = mmax(r.min, mmin(r.max, value))
		r:ShowValue(value)
		if r.onChange then r.onChange(value) end
	end)
	function row:ShowValue(value)
		local r, g, b = Accent()
		local span = self.max - self.min
		local fraction = span > 0 and (value - self.min) / span or 0
		self.fill:SetColorTexture(r, g, b, 1)
		self.fill:SetWidth(mmax(1, 170 * fraction))
		if self.isPercent then
			self.valueText:SetText(sformat("%d%%", floor(value * 100 + 0.5)))
		else
			self.valueText:SetText(sformat(self.step and self.step < 1 and "%.2f" or "%d", value))
		end
	end
	return row
end

CREATE.color = function(self)
	local row = BaseRow(self)
	row.swatchBtn = Field(row, 44, 24)
	row.swatchBtn:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.swatch = Panel(row.swatchBtn, { r = 6, inset = 4, sub = 2 })
	row.swatchBtn:SetScript("OnClick", function(f)
		local r = f:GetParent()
		if r.disabled then return end
		ShowColorPicker(r.r, r.g, r.b, r.a, r.hasAlpha, r.onChange)
	end)
	return row
end

CREATE.execute = function(self)
	local row = BaseRow(self)
	row.button = Field(row, 120, 30)
	row.button:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.buttonText = Label(row.button, 12, C.text, "CENTER")
	row.buttonText:SetAllPoints(row.button)
	row.button:SetScript("OnClick", function(f)
		local r = f:GetParent()
		if not r.disabled then r.onClick() end
	end)
	return row
end

CREATE.input = function(self)
	local row = BaseRow(self)
	row.edit = CreateFrame("EditBox", nil, row)
	row.edit:SetSize(190, 28)
	row.edit:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	Kit.SetFont(row.edit, 12)
	row.edit:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	row.edit:SetTextInsets(10, 10, 0, 0)
	row.edit:SetAutoFocus(false)
	Box(row.edit, { r = 8, fill = C.field, edge = C.edge })
	row.edit:SetScript("OnEnterPressed", function(e)
		e:ClearFocus()
		local r = e:GetParent()
		if not r.disabled then r.onChange(e:GetText()) end
	end)
	row.edit:SetScript("OnEscapePressed", function(e)
		local r = e:GetParent()
		e:SetText(r.value or "")
		e:ClearFocus()
	end)
	return row
end

CREATE.header = function(self)
	local row = CreateFrame("Frame", nil, self.child)
	row:SetWidth(ROW_W)
	row.text = Label(row, 10, C.dim)
	row.text:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 6)
	return row
end

CREATE.text = function(self)
	local row = CreateFrame("Frame", nil, self.child)
	row:SetWidth(ROW_W)
	row.text = row:CreateFontString(nil, "OVERLAY")
	Kit.SetFont(row.text, 12, "regular")
	row.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	row.text:SetJustifyH("LEFT")
	row.text:SetJustifyV("TOP")
	if row.text.SetWordWrap then row.text:SetWordWrap(true) end
	row.text:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -8)
	row.text:SetWidth(ROW_W)
	return row
end

-- child groups of a "tab" group: a row of buttons
CREATE.tabs = function(self)
	local row = CreateFrame("Frame", nil, self.child)
	row:SetWidth(ROW_W)
	row.buttons = {}
	return row
end

-- child groups of a "select" group: a dropdown
CREATE.groupselect = function(self)
	local row = CreateFrame("Frame", nil, self.child)
	row:SetWidth(ROW_W)
	row.field = Field(row, 260, 30)
	row.field:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -8)
	row.fieldText = Label(row.field, 12, C.text)
	row.fieldText:SetPoint("LEFT", row.field, "LEFT", 12, 0)
	row.fieldText:SetPoint("RIGHT", row.field, "RIGHT", -28, 0)
	row.chev = Icon(row.field, "chevron_down", 12, C.muted)
	row.chev:SetPoint("RIGHT", row.field, "RIGHT", -10, 0)
	row.field:SetScript("OnClick", function(f)
		local r = f:GetParent()
		SN:OpenDropdown(f, r.entries, r.value, r.onChange)
	end)
	return row
end

-- ----------------------------------------------------------------------------
-- The window
-- ----------------------------------------------------------------------------
function SN:Acquire(kind)
	local pool = self.pool[kind]
	local row = pool and tremove(pool)
	if not row then
		row = CREATE[kind](self)
		row.kind = kind
	end
	self.used[#self.used + 1] = row
	row:Show()
	return row
end

function SN:ReleaseRows()
	for i = 1, #self.used do
		local row = self.used[i]
		row:Hide()
		self.pool[row.kind] = self.pool[row.kind] or {}
		tinsert(self.pool[row.kind], row)
		self.used[i] = nil
	end
end

function SN:Create()
	if self.frame then return self.frame end
	local f = CreateFrame("Frame", "AtlasLoot_Settings-Frame", _G.UIParent)
	f:SetSize(WIN_W, WIN_H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetToplevel(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	self.frame = f
	self.pool, self.used, self.navRows, self.sel = {}, {}, {}, {}
	WindowBox(f)
	tinsert(_G.UISpecialFrames, "AtlasLoot_Settings-Frame")

	-- header: title and close, also the place to drag the window by
	Kit.WindowHeader(f, {
		height = HEAD_H, title = AL["AtlasLoot Settings"], drag = true,
		onMoved = function()
			local db = AtlasLoot.db and AtlasLoot.db.OptionsFrame
			if db then
				local a, _, c, d, e = f:GetPoint()
				db.point = { a, nil, c, d, e }
			end
		end,
	})

	-- section list
	local nav = CreateFrame("Frame", nil, f)
	nav:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -HEAD_H)
	nav:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	nav:SetWidth(NAV_W - 1)
	Box(nav, { r = 9, fill = C.panel, corners = { bl = true } })
	local navEdge = Solid(nav, "BORDER", C.line)
	navEdge:SetPoint("TOPRIGHT", nav, "TOPRIGHT", 0, 0)
	navEdge:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	navEdge:SetWidth(1)
	self.nav = nav
	self.navScroll = CreateFrame("ScrollFrame", nil, nav)
	self.navScroll:SetPoint("TOPLEFT", nav, "TOPLEFT", 8, -12)
	self.navScroll:SetSize(NAV_W - 18, WIN_H - HEAD_H - 24)
	self.navChild = CreateFrame("Frame", nil, self.navScroll)
	self.navChild:SetSize(NAV_W - 18, 1)
	self.navScroll:SetScrollChild(self.navChild)
	self.navScroll:EnableMouseWheel(true)
	self.navScroll:SetScript("OnMouseWheel", function(s, delta)
		local range = mmax(0, (self.navHeight or 0) - (WIN_H - HEAD_H - 24))
		s:SetVerticalScroll(mmin(mmax(s:GetVerticalScroll() - delta * 52, 0), range))
		self.navBar:Update()
	end)
	self.navBar = Kit.ScrollBar(nav, self.navScroll, function()
		return mmax(0, (self.navHeight or 0) - (WIN_H - HEAD_H - 24))
	end)

	-- the page: title, then the rows in a scroll frame
	self.pageTitle = Label(f, 22, C.title)
	self.pageTitle:SetPoint("TOPLEFT", f, "TOPLEFT", MAIN_X + 28, -(HEAD_H + 18))
	self.pageTitle:SetSize(WIN_W - NAV_W - 56, 28)
	self.scroll = CreateFrame("ScrollFrame", nil, f)
	self.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", MAIN_X + 28, -(HEAD_H + 60))
	self.scroll:SetSize(ROW_W + GUTTER, WIN_H - HEAD_H - 60 - 16)
	self.child = CreateFrame("Frame", nil, self.scroll)
	self.child:SetSize(ROW_W, 1)
	self.scroll:SetScrollChild(self.child)
	self.scroll:EnableMouseWheel(true)
	self.scroll:SetScript("OnMouseWheel", function(s, delta)
		local range = mmax(0, (self.contentHeight or 0) - (WIN_H - HEAD_H - 60 - 16))
		s:SetVerticalScroll(mmin(mmax(s:GetVerticalScroll() - delta * 60, 0), range))
		self.bar:Update()
	end)
	self.bar = Kit.ScrollBar(f, self.scroll, function()
		return mmax(0, (self.contentHeight or 0) - (WIN_H - HEAD_H - 60 - 16))
	end)
	f:SetScript("OnHide", function()
		if self.dropdown then self.dropdown:Hide() end
	end)

	-- the options changed somewhere else: draw again
	local registry = LibStub("AceConfigRegistry-3.0")
	registry.RegisterCallback(self, "ConfigTableChange", "OnConfigChanged")
	return f
end

function SN:OnConfigChanged(event, appName)
	if appName == APP and self.frame and self.frame:IsShown() then self.dirty = true end
end

-- ----------------------------------------------------------------------------
-- Section list
-- ----------------------------------------------------------------------------
local function NavRow(self, index)
	local row = self.navRows[index]
	if row then return row end
	row = Button(self.navChild, NAV_W - 26, 26)
	row.hover = Panel(row, { r = 6, sub = 0 })
	row.hover:SetColor(1, 1, 1, 0.05)
	row.hover:Hide()
	row.sel = Panel(row, { r = 6, sub = 1 })
	row.sel:Hide()
	row.guide = Solid(row, "BORDER", C.line)
	row.guide:SetPoint("TOPLEFT", row, "TOPLEFT", 15, 0)
	row.guide:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 15, 0)
	row.guide:SetWidth(1)
	row.text = Label(row, 12, C.muted)
	row:SetScript("OnEnter", function(r) r.hover:Show() end)
	row:SetScript("OnLeave", function(r) r.hover:Hide() end)
	row:SetScript("OnClick", function(r) SN:SelectPath(r.path) end)
	self.navRows[index] = row
	return row
end

function SN:BuildNav(options)
	local index, y = 0, 0
	local r, g, b = Accent()
	local function Add(key, option, path, level)
		index = index + 1
		local row = NavRow(self, index)
		row.path = Copy(path)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", self.navChild, "TOPLEFT", 0, -y)
		row:Show()
		row.text:ClearAllPoints()
		row.text:SetPoint("LEFT", row, "LEFT", level == 1 and 12 or 28, 0)
		row.text:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.text:SetText(Kit.Plain(tostring(Member("name", option, options, path) or key)))
		if level > 1 then row.guide:Show() else row.guide:Hide() end
		local selected = PathKey(path) == PathKey(self.path)
		if selected then
			row.sel:SetColor(r, g, b, SelAlpha(level == 1 and 0.16 or 0.18))
			row.sel:Show()
			row.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		else
			row.sel:Hide()
			row.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
		end
		y = y + 28
	end
	local function Walk(group, path, level)
		for _, child in ipairs(SortedChildren(group, options, path, true)) do
			path[#path + 1] = child.key
			Add(child.key, child.option, path, level)
			-- groups below a "tab" or "select" group are shown inside its page, not in the list
			local childGroups = child.option.childGroups
			if childGroups ~= "tab" and childGroups ~= "select" and level < 2 then Walk(child.option, path, level + 1) end
			path[#path] = nil
		end
	end
	Walk(options, {}, 1)
	for i = index + 1, #self.navRows do self.navRows[i]:Hide() end
	self.navHeight = y
	self.navChild:SetHeight(mmax(y, 1))
	self.navBar:Update()
end

-- the option at a path, or nil
local function OptionAt(options, path)
	local option = options
	for i = 1, #path do
		option = SubOption(option, path[i])
		if not option then return nil end
	end
	return option
end

function SN:SelectPath(path)
	self.path = Copy(path)
	self.scroll:SetVerticalScroll(0)
	self.dirty = true
end

-- ----------------------------------------------------------------------------
-- Page
-- ----------------------------------------------------------------------------
local function Disabled(option, options, path)
	return Member("disabled", option, options, path) and true or false
end

-- asks first when the option wants it, then runs `action`
local function Confirmed(option, options, path, action)
	local confirm = Member("confirm", option, options, path)
	if confirm then
		local text = type(confirm) == "string" and confirm or Member("confirmText", option, options, path) or AL["Are you sure?"]
		SN.confirmAction = action
		_G.StaticPopup_Show("ATLASLOOT_SETTINGS_CONFIRM", text)
	else
		action()
	end
end

function SN:AddRow(row, y, height)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", self.child, "TOPLEFT", 0, -y)
	row:SetHeight(height)
	return y + height
end

-- draws one option as a row; returns the new y
function SN:DrawOption(key, option, options, path, y)
	path = Copy(path) -- the callbacks below run later, when the caller has taken its key off the path again
	local name = Member("name", option, options, path)
	local desc = Member("desc", option, options, path)
	local disabled = Disabled(option, options, path)
	local kind = option.type
	local function Changed() self.dirty = true end

	if kind == "toggle" then
		local row = self:Acquire("toggle")
		local h = Texts(row, name, desc, disabled)
		SetToggle(row, Member("get", option, options, path), disabled)
		row.onChange = function(value)
			Confirmed(option, options, path, function()
				Member("set", option, options, path, value)
				Changed()
			end)
		end
		return self:AddRow(row, y, h)
	elseif kind == "select" then
		local row = self:Acquire("select")
		local h = Texts(row, name, desc, disabled)
		local values = Member("values", option, options, path) or {}
		local keys = {}
		for k in pairs(values) do keys[#keys + 1] = k end
		local sorting = Member("sorting", option, options, path)
		if type(sorting) == "table" then
			keys = sorting
		else
			tsort(keys, function(a, b) return slower(tostring(values[a])) < slower(tostring(values[b])) end)
		end
		local entries = {}
		for i = 1, #keys do entries[i] = { key = keys[i], text = Kit.Plain(tostring(values[keys[i]])) } end
		local current = Member("get", option, options, path)
		row.entries, row.value, row.disabled = entries, current, disabled
		row.fieldText:SetText(current ~= nil and values[current] and Kit.Plain(tostring(values[current])) or "")
		row.onChange = function(value)
			Member("set", option, options, path, value)
			Changed()
		end
		row:SetAlpha(disabled and 0.6 or 1)
		return self:AddRow(row, y, h)
	elseif kind == "range" then
		local row = self:Acquire("range")
		local h = Texts(row, name, desc, disabled)
		local min, max = tonumber(Member("min", option, options, path)) or 0, tonumber(Member("max", option, options, path)) or 100
		local step = tonumber(Member("step", option, options, path)) or (option.bigStep and tonumber(option.bigStep)) or 0
		local value = tonumber(Member("get", option, options, path)) or min
		row.min, row.max, row.step, row.isPercent, row.disabled = min, max, step, option.isPercent, disabled
		row.updating = true
		row.slider:SetMinMaxValues(min, max)
		if step > 0 then row.slider:SetValueStep(step) end
		if row.slider.SetObeyStepOnDrag then row.slider:SetObeyStepOnDrag(true) end
		row.slider:SetValue(value)
		row.updating = false
		row:ShowValue(value)
		row.slider:EnableMouse(not disabled)
		row.onChange = function(v) Member("set", option, options, path, v) end
		row:SetAlpha(disabled and 0.6 or 1)
		return self:AddRow(row, y, h)
	elseif kind == "color" then
		local row = self:Acquire("color")
		local h = Texts(row, name, desc, disabled)
		local hasAlpha = Member("hasAlpha", option, options, path) and true or false
		local r, g, b, a = Member("get", option, options, path)
		r, g, b, a = r or 0, g or 0, b or 0, a or 1
		row.r, row.g, row.b, row.a, row.hasAlpha, row.disabled = r, g, b, a, hasAlpha, disabled
		row.swatch:SetColor(r, g, b, 1)
		row.onChange = function(nr, ng, nb, na)
			Member("set", option, options, path, nr, ng, nb, hasAlpha and na or 1)
			row.r, row.g, row.b, row.a = nr, ng, nb, na
			row.swatch:SetColor(nr, ng, nb, 1)
		end
		row:SetAlpha(disabled and 0.6 or 1)
		return self:AddRow(row, y, h)
	elseif kind == "execute" then
		local row = self:Acquire("execute")
		local h = Texts(row, nil, desc, disabled)
		row.label:Hide()
		row.buttonText:SetText(Kit.Plain(tostring(name or "")))
		row.button:SetWidth(mmax(110, row.buttonText:GetStringWidth() + 36))
		row.button:ClearAllPoints()
		if desc and desc ~= "" then
			row.desc:ClearAllPoints()
			row.desc:SetPoint("LEFT", row.button, "RIGHT", 16, 0)
			row.desc:SetWidth(TEXT_W - 100)
			h = mmax(46, row.desc:GetStringHeight() + 20)
		end
		row.button:SetPoint("LEFT", row, "LEFT", 0, 0)
		row.disabled = disabled
		row.onClick = function()
			Confirmed(option, options, path, function()
				Member("func", option, options, path)
				Changed()
			end)
		end
		row:SetAlpha(disabled and 0.6 or 1)
		return self:AddRow(row, y, h)
	elseif kind == "input" then
		local row = self:Acquire("input")
		local h = Texts(row, name, desc, disabled)
		local value = Member("get", option, options, path)
		row.value, row.disabled = value and tostring(value) or "", disabled
		row.edit:SetText(row.value)
		row.onChange = function(text)
			Member("set", option, options, path, text)
			Changed()
		end
		row:SetAlpha(disabled and 0.6 or 1)
		return self:AddRow(row, y, h)
	elseif kind == "header" then
		local row = self:Acquire("header")
		local text = Kit.Plain(tostring(name or ""))
		row.text:SetText(supper(text))
		return self:AddRow(row, y, text ~= "" and 34 or 12)
	elseif kind == "description" then
		local row = self:Acquire("text")
		row.text:SetText(Kit.Plain(tostring(name or "")))
		return self:AddRow(row, y, row.text:GetStringHeight() + 16)
	end
	-- anything else (multiselect, keybinding, ...) is not used by the AtlasLoot options
	local row = self:Acquire("text")
	row.text:SetText(sformat(AL["%s: this kind of option is not shown in this window."], tostring(name or key)))
	return self:AddRow(row, y, row.text:GetStringHeight() + 16)
end

-- the options of a group (and, for "tab" and "select" groups, the selected child group below them)
function SN:DrawGroup(group, options, path, y, level)
	for _, child in ipairs(SortedChildren(group, options, path)) do
		path[#path + 1] = child.key
		local option = child.option
		if option.type == "group" then
			-- inline groups are a titled section; the others are in the section list or in the tabs below
			if option.inline or option.dialogInline or option.guiInline then
				local name = Member("name", option, options, path)
				local header = self:Acquire("header")
				local text = Kit.Plain(tostring(name or ""))
				header.text:SetText(supper(text))
				y = self:AddRow(header, y, 34)
				y = self:DrawGroup(option, options, path, y, level + 1)
			end
		else
			y = self:DrawOption(child.key, option, options, path, y)
		end
		path[#path] = nil
	end

	local childGroups = group.childGroups
	if childGroups == "tab" or childGroups == "select" then
		local children = SortedChildren(group, options, path, true)
		if #children > 0 then
			local key = PathKey(path)
			local selected = self.sel[key]
			local found
			for i = 1, #children do if children[i].key == selected then found = true end end
			if not found then
				-- a group can say which child opens first (group.arg.defaultChild; Options > Upgrades: the profile the player uses)
				local default = type(group.arg) == "table" and group.arg.defaultChild
				if type(default) == "function" then default = default() end
				selected = children[1].key
				for i = 1, #children do
					if children[i].key == default then selected = default end
				end
			end
			self.sel[key] = selected
			local function Choose(value)
				self.sel[key] = value
				self.dirty = true
				-- a group can act on the choice (Options > Upgrades: the tab is the profile in use)
				if type(group.arg) == "table" and type(group.arg.onSelectChild) == "function" then group.arg.onSelectChild(value) end
			end
			local names = {}
			for i = 1, #children do
				path[#path + 1] = children[i].key
				names[i] = Kit.Plain(tostring(Member("name", children[i].option, options, path) or children[i].key))
				path[#path] = nil
			end
			if childGroups == "tab" then
				local row = self:Acquire("tabs")
				local x = 0
				for i = 1, #children do
					local b = row.buttons[i]
					if not b then
						b = Button(row, 80, 26)
						b.box = Box(b, { r = 13, fill = C.field, edge = C.edge })
						b.text = Label(b, 12, C.muted, "CENTER")
						b.text:SetAllPoints(b)
						b:SetScript("OnClick", function(btn) btn.pick(btn.key) end)
						row.buttons[i] = b
					end
					b.key, b.pick = children[i].key, Choose
					b.text:SetText(names[i])
					local w = mmax(50, b.text:GetStringWidth() + 26)
					b:SetWidth(w)
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", row, "TOPLEFT", x, -10)
					b:Show()
					local r, g, bl, text = Kit.SelButton()
					if children[i].key == selected then
						local ar, ag, ab = Accent()
						b.box:SetFill(r, g, bl, 1)
						b.box:SetEdge(ar, ag, ab, 1)
						b.text:SetTextColor(text[1], text[2], text[3], 1)
					else
						b.box:SetFill(C.field[1], C.field[2], C.field[3], 1)
						b.box:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
						b.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
					end
					x = x + w + 6
				end
				for i = #children + 1, #row.buttons do row.buttons[i]:Hide() end
				y = self:AddRow(row, y, 46)
			else
				local row = self:Acquire("groupselect")
				local entries = {}
				for i = 1, #children do entries[i] = { key = children[i].key, text = names[i] } end
				row.entries, row.value, row.onChange = entries, selected, Choose
				for i = 1, #children do if children[i].key == selected then row.fieldText:SetText(names[i]) end end
				y = self:AddRow(row, y, 48)
			end
			path[#path + 1] = selected
			local child = SubOption(group, selected)
			if child then y = self:DrawGroup(child, options, path, y, level + 1) end
			path[#path] = nil
		end
	end
	return y
end

function SN:Render()
	local registry = LibStub("AceConfigRegistry-3.0")
	local getter = registry:GetOptionsTable(APP)
	if not getter then return end
	local options = getter("dialog", UI_NAME)
	if not self.path or not OptionAt(options, self.path) then
		local first = SortedChildren(options, options, {}, true)[1]
		self.path = first and { first.key } or {}
	end
	self:BuildNav(options)

	local scroll = self.scroll:GetVerticalScroll()
	self:ReleaseRows()
	local page = OptionAt(options, self.path)
	if page then
		self.pageTitle:SetText(Kit.Plain(tostring(Member("name", page, options, self.path) or "")))
		local y = self:DrawGroup(page, options, Copy(self.path), 0, 1)
		self.contentHeight = y
		self.child:SetHeight(mmax(y, 1))
	end
	local range = mmax(0, (self.contentHeight or 0) - (WIN_H - HEAD_H - 60 - 16))
	self.scroll:SetVerticalScroll(mmin(scroll, range))
	self.bar:Update()
end

-- redraws on the next frame, however many changes came in
function SN:OnUpdate()
	if self.dirty then
		self.dirty = false
		local ok, err = pcall(self.Render, self)
		if not ok then
			AtlasLoot:Print("The Atlas Nav settings window failed, the classic one is opened instead: "..tostring(err))
			self.frame:Hide()
			self.failed = true
			Options.ShowClassic()
		end
	end
end

-- ----------------------------------------------------------------------------
-- Opening
-- ----------------------------------------------------------------------------
function SN:IsEnabled()
	local nav = AtlasLoot.GUI and AtlasLoot.GUI.Nav
	return nav and nav.GetStyle() == "nav" and not self.failed
end

-- path: the keys of the section to show, e.g. { "addons", "favourite" }
function SN:Show(path)
	local f = self:Create()
	local ok, err = pcall(function()
		if path then self.path = Copy(path) end
		self.dirty = false
		f:SetScript("OnUpdate", function() SN:OnUpdate() end)
		self:Render()
		Kit.RefreshIcons()
		local db = AtlasLoot.db and AtlasLoot.db.OptionsFrame
		if db and db.point and db.point[1] then
			f:ClearAllPoints()
			f:SetPoint(db.point[1], _G.UIParent, db.point[3] or db.point[1], db.point[4] or 0, db.point[5] or 0)
		end
		f:Show()
	end)
	if not ok then
		AtlasLoot:Print("The Atlas Nav settings window failed, the classic one is opened instead: "..tostring(err))
		f:Hide()
		self.failed = true
		return false
	end
	return true
end

function SN:Hide()
	if self.frame then self.frame:Hide() end
end

_G.StaticPopupDialogs["ATLASLOOT_SETTINGS_CONFIRM"] = {
	text = "%s",
	button1 = _G.YES or "Yes",
	button2 = _G.NO or "No",
	OnAccept = function()
		local action = SN.confirmAction
		SN.confirmAction = nil
		if action then action() end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
