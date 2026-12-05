-- ----------------------------------------------------------------------------
-- "What's new" window: shows the changelog entries a player has not seen yet, once, after an update.
--
-- The entries are data (Data\Changelog-<client>.lua, loaded only by the TOC of that client) and are added with
-- AtlasLoot.Changelog:Add({ id, date, title, summary, sections = { { name, bosses = { { name, items } } } } }).
-- An entry id only ever goes up. The highest id the player has seen is kept in AtlasLootDB (global.Changelog.lastSeen),
-- so an entry is shown once, however many builds come in between. A client without entries never shows anything.
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local AL = AtlasLoot.Locales
local Compat = ALPrivate.Compat

-- lua
local assert, type, ipairs, tinsert = assert, type, ipairs, table.insert
local tsort = table.sort

-- wow
local CreateFrame = CreateFrame

local Changelog = {}
AtlasLoot.Changelog = Changelog

local MAX_ENTRIES_AFTER_UPDATE = 5 -- a player who skipped many updates still gets a window of a sane length
local MAX_ENTRIES_ON_REQUEST = 3
local QUESTION_MARK_ICON = 134400
local CONTENT_WIDTH = 548

local entries = {} -- sorted by id, lowest first

-- ----------------------------------------------------------------------------
-- Data
-- ----------------------------------------------------------------------------
function Changelog:Add(entry)
	assert(type(entry) == "table" and type(entry.id) == "number", "a changelog entry needs a numeric 'id'")
	assert(type(entry.sections) == "table", "a changelog entry needs 'sections'")
	for i = 1, #entries do
		assert(entries[i].id ~= entry.id, "changelog id "..entry.id.." is used twice")
	end
	entries[#entries + 1] = entry
	tsort(entries, function(a, b) return a.id < b.id end)
end

--- The date ("2026-11-28") of the newest entry, or nil without entries: Core/NewMarkers.lua tells a first install by it.
function Changelog:GetLatestDate()
	local latest = entries[#entries]
	return latest and latest.date or nil
end

function Changelog:GetLatestID()
	local latest = entries[#entries]
	return latest and latest.id or 0
end

-- ----------------------------------------------------------------------------
-- Window
-- ----------------------------------------------------------------------------
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BORDER_BACKDROP = { edgeFile = WHITE, edgeSize = 1 }
local PANEL_BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }
-- Artwork drawn by tools/images/make_changelog_art.py, one texel per pixel, so it is cropped to the size it is used at.
local ART = "Interface\\AddOns\\AtlasLootContinued\\Images\\"
local ART_BACKGROUND = ART.."ChangelogBackground" -- 1024x512
local ART_HEADER = ART.."ChangelogHeader"         -- 1024x32
local ART_SECTION = ART.."ChangelogSection"       -- 1024x32, the band is the top 22 rows
local ART_DIVIDER = ART.."ChangelogDivider"       -- 1024x16, the rule is in the middle
local WINDOW_WIDTH, WINDOW_HEIGHT = 620, 500
local TITLE_BAR_HEIGHT, SECTION_HEIGHT = 32, 22
local TAN = { 0.8, 0.7, 0.52 }

local frame
local rows = {}
local content

local function GetDB()
	return AtlasLoot.dbGlobal and AtlasLoot.dbGlobal.Changelog
end

local function ApplyItem(row)
	local id = row.itemID
	local _, link = Compat.GetItemInfo(id)
	row.link = link
	row.icon:SetTexture(Compat.GetItemIconByID(id) or QUESTION_MARK_ICON)
	row.text:SetText(link or row.fallbackName or ("item:"..id))
end

local function ItemRow_OnEnter(self)
	if not self.itemID then return end
	self.hover:Show()
	_G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	_G.GameTooltip:SetHyperlink(self.link or ("item:"..self.itemID))
	_G.GameTooltip:Show()
end

local function ItemRow_OnLeave(self)
	self.hover:Hide()
	_G.GameTooltip:Hide()
end

local function ItemRow_OnClick(self)
	-- shift-click links the item in chat, ctrl-click previews it, like everywhere else in the game
	if self.link and _G.HandleModifiedItemClick then
		_G.HandleModifiedItemClick(self.link)
	end
end

local function GetRow(index)
	local row = rows[index]
	if not row then
		row = CreateFrame("Button", nil, content)
		row.bg = row:CreateTexture(nil, "BACKGROUND") -- section band, with its gold tab
		row.bg:SetTexture(ART_SECTION)
		row.bg:SetTexCoord(0, CONTENT_WIDTH / 1024, 0, SECTION_HEIGHT / 32)
		row.bg:SetAllPoints(row)
		row.hover = row:CreateTexture(nil, "BORDER")
		row.hover:SetAllPoints(row)
		row.hover:SetTexture(WHITE)
		row.hover:SetVertexColor(1, 1, 1, 0.09)
		row.line = row:CreateTexture(nil, "BORDER") -- rule under an entry title; half of it hangs below the row
		row.line:SetTexture(ART_DIVIDER)
		row.line:SetTexCoord(0, CONTENT_WIDTH / 1024, 0, 1)
		row.line:SetWidth(CONTENT_WIDTH)
		row.line:SetHeight(16)
		row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, -8)
		row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.text:SetJustifyH("LEFT")
		row.text:SetJustifyV("MIDDLE")
		row.right = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		row.right:SetJustifyH("RIGHT")
		row.right:SetPoint("RIGHT", row, "RIGHT", -8, 0)
		row.iconBorder = row:CreateTexture(nil, "ARTWORK")
		row.iconBorder:SetTexture(WHITE)
		row.iconBorder:SetVertexColor(0, 0, 0, 1)
		row.iconBorder:SetWidth(18)
		row.iconBorder:SetHeight(18)
		row.icon = row:CreateTexture(nil, "OVERLAY")
		row.icon:SetWidth(16)
		row.icon:SetHeight(16)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.icon:SetPoint("CENTER", row.iconBorder, "CENTER", 0, 0)
		row:SetScript("OnEnter", ItemRow_OnEnter)
		row:SetScript("OnLeave", ItemRow_OnLeave)
		row:SetScript("OnClick", ItemRow_OnClick)
		rows[index] = row
	end
	return row
end

local function SetShown(region, shown)
	if shown then region:Show() else region:Hide() end
end

-- Adds one line below the previous ones and returns it.
-- opts: height (fixed row height), band (the section band behind the text), line (the rule under the row), right (small grey text on the right), color = { r, g, b } (text color)
local function AddRow(state, font, text, indent, gapBefore, opts)
	opts = opts or {}
	state.count = state.count + 1
	local row = GetRow(state.count)
	row.itemID, row.link, row.fallbackName = nil, nil, nil
	row:EnableMouse(false)
	row.hover:Hide()
	row.iconBorder:Hide()
	row.icon:Hide()
	SetShown(row.line, opts.line)
	SetShown(row.bg, opts.band)
	row.right:SetText(opts.right or "")

	row.text:SetFontObject(font)
	if opts.color then row.text:SetTextColor(opts.color[1], opts.color[2], opts.color[3]) end
	row.text:ClearAllPoints()
	row.text:SetPoint("TOPLEFT", row, "TOPLEFT", indent, 0)
	row.text:SetWidth(CONTENT_WIDTH - indent - (opts.right and 90 or 4))
	row.text:SetText(text)

	local height = opts.height
	if height then
		row.text:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", indent, 0)
	else
		height = row.text:GetStringHeight()
		if height < 12 then height = 12 end
		height = height + 2
	end

	state.y = state.y + (gapBefore or 0)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -state.y)
	row:SetWidth(CONTENT_WIDTH)
	row:SetHeight(height)
	row:Show()
	state.y = state.y + height
	return row
end

local function AddItemRow(state, item, indent)
	local id, fallbackName
	if type(item) == "table" then
		id, fallbackName = item[1], item[2]
	else
		id = item
	end
	local row = AddRow(state, "GameFontHighlight", "", indent + 26, 0, { height = 22 })
	row.itemID, row.fallbackName = id, fallbackName
	row.iconBorder:ClearAllPoints()
	row.iconBorder:SetPoint("LEFT", row, "LEFT", indent, 0)
	row.iconBorder:Show()
	row.icon:Show()
	row:EnableMouse(true)
	ApplyItem(row)
end

local function CountItems(section)
	local count = 0
	for _, boss in ipairs(section.bosses or {}) do
		count = count + #(boss.items or {})
	end
	return count
end

local function Render(list)
	local state = { count = 0, y = 4 }
	for e = 1, #list do
		local entry = list[e]
		AddRow(state, "GameFontNormalLarge", entry.title or "", 4, e > 1 and 22 or 0, {
			height = 26, line = true, right = entry.date, color = { 1, 1, 1 },
		})
		if entry.summary then
			AddRow(state, "GameFontHighlight", entry.summary, 4, 8, { color = { 0.78, 0.78, 0.78 } })
		end
		for s = 1, #entry.sections do
			local section = entry.sections[s]
			local items = CountItems(section)
			AddRow(state, "GameFontNormal", section.name or "", 10, 12, {
				height = SECTION_HEIGHT, band = true,
				right = items == 1 and AL["1 item"] or (items.." "..AL["items"]),
			})
			local bosses = section.bosses or {}
			for b = 1, #bosses do
				local boss = bosses[b]
				AddRow(state, "GameFontHighlight", boss.name or "", 18, 6, { height = 18, color = { 0.9, 0.9, 0.9 } })
				local bossItems = boss.items or {}
				for i = 1, #bossItems do
					AddItemRow(state, bossItems[i], 28)
				end
			end
		end
	end
	for i = state.count + 1, #rows do
		rows[i]:Hide()
		rows[i].itemID = nil
	end
	content:SetWidth(CONTENT_WIDTH)
	content:SetHeight(state.y + 8)
end

local function RefreshItemRows()
	for i = 1, #rows do
		local row = rows[i]
		if row:IsShown() and row.itemID then
			ApplyItem(row)
		end
	end
end

-- A dark bar along the top or bottom edge of the window.
local function CreateBar(parent, edge, height)
	local bar = parent:CreateTexture(nil, "BACKGROUND")
	bar:SetTexture(WHITE)
	bar:SetVertexColor(0.03, 0.1, 0.14, 0.96)
	bar:SetHeight(height)
	local offset = edge == "TOP" and -1 or 1
	bar:SetPoint(edge.."LEFT", parent, edge.."LEFT", 1, offset)
	bar:SetPoint(edge.."RIGHT", parent, edge.."RIGHT", -1, offset)
	return bar
end

local function CreateWindow()
	local name = "AtlasLootChangelogFrame"
	frame = CreateFrame("Frame", name, _G.UIParent, _G.BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetWidth(WINDOW_WIDTH)
	frame:SetHeight(WINDOW_HEIGHT)
	frame:SetPoint("CENTER", 0, 40)
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetBackdrop(BORDER_BACKDROP)
	frame:SetBackdropBorderColor(TAN[1], TAN[2], TAN[3], 0.75)
	frame:Hide()

	-- the ground of the window: dark teal with a faint infinity mark, cropped to the window
	frame.ground = frame:CreateTexture(nil, "BACKGROUND")
	frame.ground:SetTexture(ART_BACKGROUND)
	frame.ground:SetTexCoord(0, (WINDOW_WIDTH - 2) / 1024, 0, (WINDOW_HEIGHT - 2) / 512)
	frame.ground:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	frame.ground:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
	tinsert(_G.UISpecialFrames, name) -- Escape closes it

	-- title bar: the Forever badge sits at its left end
	frame.titleBar = frame:CreateTexture(nil, "BORDER")
	frame.titleBar:SetTexture(ART_HEADER)
	frame.titleBar:SetTexCoord(0, (WINDOW_WIDTH - 2) / 1024, 0, 1)
	frame.titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	frame.titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
	frame.titleBar:SetHeight(TITLE_BAR_HEIGHT)
	frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	frame.title:SetPoint("LEFT", frame.titleBar, "LEFT", 46, 0)
	frame.title:SetText(AL["What's new in AtlasLoot Continued"])

	-- footer
	frame.footerBar = CreateBar(frame, "BOTTOM", 44)
	frame.footerLine = frame:CreateTexture(nil, "BORDER")
	frame.footerLine:SetTexture(WHITE)
	frame.footerLine:SetVertexColor(TAN[1], TAN[2], TAN[3], 0.35)
	frame.footerLine:SetHeight(1)
	frame.footerLine:SetPoint("BOTTOMLEFT", frame.footerBar, "TOPLEFT", 0, 0)
	frame.footerLine:SetPoint("BOTTOMRIGHT", frame.footerBar, "TOPRIGHT", 0, 0)

	frame.autoShow = CreateFrame("CheckButton", name.."AutoShow", frame, "UICheckButtonTemplate")
	frame.autoShow:SetPoint("LEFT", frame.footerBar, "LEFT", 10, 0)
	frame.autoShow.label = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	frame.autoShow.label:SetPoint("LEFT", frame.autoShow, "RIGHT", 2, 1)
	frame.autoShow.label:SetText(AL["Show this window after an update"])
	frame.autoShow:SetScript("OnClick", function(self)
		local db = GetDB()
		if db then db.autoShow = self:GetChecked() and true or false end
	end)

	frame.okButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.okButton:SetWidth(100)
	frame.okButton:SetHeight(24)
	frame.okButton:SetPoint("RIGHT", frame.footerBar, "RIGHT", -12, 0)
	frame.okButton:SetText(AL["Close"])
	frame.okButton:SetScript("OnClick", function() frame:Hide() end)

	-- content: a darker panel with the scroll frame inside it
	frame.panel = CreateFrame("Frame", nil, frame, _G.BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame.panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -(TITLE_BAR_HEIGHT + 10))
	frame.panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 54)
	frame.panel:SetBackdrop(PANEL_BACKDROP)
	frame.panel:SetBackdropColor(0, 0, 0, 0.38)
	frame.panel:SetBackdropBorderColor(TAN[1], TAN[2], TAN[3], 0.2)

	frame.scroll = CreateFrame("ScrollFrame", name.."Scroll", frame.panel, "UIPanelScrollFrameTemplate")
	frame.scroll:SetPoint("TOPLEFT", frame.panel, "TOPLEFT", 8, -8)
	frame.scroll:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", -30, 8)
	content = CreateFrame("Frame", nil, frame.scroll)
	content:SetWidth(CONTENT_WIDTH)
	content:SetHeight(1)
	frame.scroll:SetScrollChild(content)

	frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	frame:SetScript("OnEvent", function(_, event)
		if event == "GET_ITEM_INFO_RECEIVED" and frame:IsShown() then
			RefreshItemRows()
		end
	end)
end

-- Shows the entries newer than 'sinceID' (all of them when nil), newest first, at most 'maxEntries'.
function Changelog:Show(sinceID, maxEntries)
	if #entries == 0 then
		AtlasLoot:Print(AL["There is no changelog for this version yet."])
		return
	end

	local list = {}
	for i = #entries, 1, -1 do
		if (not sinceID or entries[i].id > sinceID) and #list < (maxEntries or MAX_ENTRIES_ON_REQUEST) then
			list[#list + 1] = entries[i]
		end
	end
	if #list == 0 then list[1] = entries[#entries] end

	-- The Atlas Nav style (GUI/NavChangelog.lua) lists every update on the left and opens on the first of 'list'.
	-- If it cannot be drawn it says so and this classic window is used.
	local nav = AtlasLoot.GUI and AtlasLoot.GUI.Nav
	if nav and nav.ChangelogWindow and nav.GetStyle() == "nav" then
		local all = {}
		for i = #entries, 1, -1 do all[#all + 1] = entries[i] end
		local db = GetDB()
		local shown = nav.ChangelogWindow:Show(list, all, {
			autoShow = not db or db.autoShow ~= false,
			setAutoShow = function(value)
				local current = GetDB()
				if current then current.autoShow = value and true or false end
			end,
		})
		if shown then return end
	end

	if not frame then CreateWindow() end
	Render(list)
	local db = GetDB()
	frame.autoShow:SetChecked(not db or db.autoShow ~= false)
	frame.scroll:SetVerticalScroll(0)
	frame:Show()
end

-- ----------------------------------------------------------------------------
-- Once per update
-- ----------------------------------------------------------------------------
local function CheckForNewEntries()
	local db = GetDB()
	local latest = Changelog:GetLatestID()
	if not db or latest == 0 then return end

	local seen = db.lastSeen
	if seen == nil then
		-- No record yet. A first install has nothing to catch up on; a player who updates from a version without this
		-- window has played with the addon before (AtlasLoot.previousAddonRevision is the revision of the last session).
		if not AtlasLoot.previousAddonRevision then
			db.lastSeen = latest
			return
		end
		seen = 0
	end
	if seen >= latest then return end

	db.lastSeen = latest -- shown once: it counts as seen as soon as the window opens
	if db.autoShow == false then return end
	Changelog:Show(seen, MAX_ENTRIES_AFTER_UPDATE)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(self, event)
	self:UnregisterEvent(event)
	_G.C_Timer.After(3, CheckForNewEntries) -- let the loading screen and the other addons' popups settle first
end)

-- ----------------------------------------------------------------------------
-- /al changelog [reset]
-- ----------------------------------------------------------------------------
AtlasLoot.SlashCommands:Add("changelog", function(arg)
	if arg == "reset" then
		local db = GetDB()
		if db then db.lastSeen = nil end
		AtlasLoot:Print(AL["The changelog is shown again at the next login or /reload."])
	else
		Changelog:Show(nil, MAX_ENTRIES_ON_REQUEST)
	end
end, AL["/al changelog - Show what's new in this version."])
