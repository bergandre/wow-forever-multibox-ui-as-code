-- ----------------------------------------------------------------------------
-- The theme choice: a small window that asks the player which look the AtlasLoot windows should have (see NavTheme.lua).
--
-- It opens once, a few seconds after the first login with a version that has themes (the flag is AtlasLootDB global
-- themeChoiceShown, set as soon as the window opens, so it is not shown again whatever the player does), and any time
-- with /al themes. It offers every theme and the classic window (NavTheme.lua, Theme.Looks). A click on a look stores
-- it with Nav.SetLook, which asks for a reload of the interface when the look is not the one this session started
-- with, and closes the window. Closing it with the X keeps the current look.
--
-- The window is drawn in the Atlas Nav look in use. The pictures of the looks are texture files, so they show the looks
-- that are not in use as well.
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local GUI = AtlasLoot.GUI
local Nav = GUI.Nav
local Theme = GUI.NavTheme
local AL = AtlasLoot.Locales
local Kit = Nav and Nav.Kit
if not Kit or not Theme then return end

-- lua
local pairs, ipairs, pcall, tostring, type = pairs, ipairs, pcall, tostring, type
local mmax, mmin = math.max, math.min

local CreateFrame = CreateFrame
local C, Solid, Label, Icon, Panel, Box, Accent = Kit.C, Kit.Solid, Kit.Label, Kit.Icon, Kit.Panel, Kit.Box, Kit.Accent

local Choice = {}
Nav.ThemeChoice = Choice

local NAME = "AtlasLoot_ThemeChoice-Frame"
local WIN_W, WIN_H, HEAD_H = 776, 392, 44
local PAD, GAP = 24, 16
local CARD_H, PREVIEW_H = 264, 136

local function GlobalDB()
	return AtlasLoot.dbGlobal
end

-- The picture of a look: Images/Nav/preview_<key>.tga, the main window in that look (drawn from the design mock-ups by
-- tools/images/make_nav_previews.py). It fills the top 167 of the 256 rows of its file.
local PREVIEW_ART = Kit.ICON_PATH.."preview_"

local function ShowPicture(preview, key)
	if not preview.picture then
		local edge = Solid(preview, "BACKGROUND", C.edge)
		edge:SetPoint("TOPLEFT", preview, "TOPLEFT", -1, 1)
		edge:SetPoint("BOTTOMRIGHT", preview, "BOTTOMRIGHT", 1, -1)
		preview.picture = preview:CreateTexture(nil, "ARTWORK")
		preview.picture:SetAllPoints(preview)
		preview.picture:SetTexCoord(0, 1, 0, 167 / 256)
	end
	preview.picture:SetTexture(PREVIEW_ART..key)
end

-- ----------------------------------------------------------------------------
-- The window
-- ----------------------------------------------------------------------------
local function CreateCard(parent)
	local card = CreateFrame("Button", nil, parent)
	card.box = Box(card, { r = 8, fill = C.field, edge = C.edge })
	card.hover = Panel(card, { r = 8, sub = 1 })
	card.hover:SetColor(C.hover[1], C.hover[2], C.hover[3], C.hover[4])
	card.hover:Hide()
	card.preview = CreateFrame("Frame", nil, card)
	card.preview:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -12)
	card.name = Label(card, 13, C.text)
	card.name:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -(12 + PREVIEW_H + 12))
	card.inUse = Label(card, 10, C.muted, "RIGHT")
	card.inUse:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -(12 + PREVIEW_H + 14))
	card.desc = card:CreateFontString(nil, "OVERLAY")
	Kit.SetFont(card.desc, 11, "regular")
	card.desc:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	card.desc:SetJustifyH("LEFT")
	card.desc:SetJustifyV("TOP")
	if card.desc.SetWordWrap then card.desc:SetWordWrap(true) end
	card.desc:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -(12 + PREVIEW_H + 34))
	card.use = CreateFrame("Frame", nil, card)
	card.use:SetHeight(26)
	card.use:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 12)
	card.use:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -12, 12)
	card.use.box = Box(card.use, { r = 8, fill = C.field, edge = C.edge })
	card.use.text = Label(card.use, 12, C.text, "CENTER")
	card.use.text:SetAllPoints(card.use)
	card.use.text:SetText(AL["Use this look"])
	card:SetScript("OnEnter", function(self)
		self.hover:Show()
		local r, g, b, text = Kit.SelButton()
		self.use.box:SetFill(r, g, b, 1)
		self.use.box:SetEdge(Accent())
		self.use.text:SetTextColor(text[1], text[2], text[3], 1)
	end)
	card:SetScript("OnLeave", function(self)
		self.hover:Hide()
		self.use.box:SetFill(C.field[1], C.field[2], C.field[3], 1)
		self.use.box:SetEdge(C.edge[1], C.edge[2], C.edge[3], 1)
		self.use.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
	end)
	card:SetScript("OnClick", function(self) Choice:Choose(self.key) end)
	return card
end

function Choice:Create()
	if self.frame then return self.frame end
	local f = CreateFrame("Frame", NAME, _G.UIParent)
	f:SetSize(WIN_W, WIN_H)
	f:SetPoint("CENTER", 0, 30)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetToplevel(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	self.frame = f
	self.window = Kit.WindowBox(f)
	if _G.UISpecialFrames then table.insert(_G.UISpecialFrames, NAME) end

	-- header: title and close, also the place to drag the window by
	Kit.WindowHeader(f, { height = HEAD_H, title = AL["Choose a look for AtlasLoot"], drag = true })

	local intro = Label(f, 12, C.muted)
	intro:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(HEAD_H + 14))
	intro:SetSize(WIN_W - PAD * 2, 16)
	intro:SetText(AL["The Atlas Nav themes only differ in colours, font and frames. The classic window is the original one."])

	local hint = Label(f, 11, C.dim)
	hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, 14)
	hint:SetSize(WIN_W - PAD * 2, 14)
	hint:SetText(AL["You can change this later in the AtlasLoot settings, or with /al theme. A new look applies after a reload."])

	self.cards = {}
	return f
end

-- Opens the window. Returns false when it cannot be drawn.
function Choice:Show()
	local ok, err = pcall(function()
		local f = self:Create()
		Theme.Active(C) -- fixes the look of this window before it is drawn
		local list = Theme.Looks()
		local count = #list
		local width = mmin(232, (WIN_W - PAD * 2 - (count - 1) * GAP) / mmax(count, 1))
		local used = Nav.GetLook()
		for i = 1, count do
			local card = self.cards[i]
			if not card then
				card = CreateCard(f)
				self.cards[i] = card
			end
			local def = list[i].legacy and list[i] or Theme.themes[list[i].key]
			card.key = def.key
			card:SetSize(width, CARD_H)
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + (i - 1) * (width + GAP), -(HEAD_H + 44))
			card.preview:SetSize(width - 24, PREVIEW_H)
			ShowPicture(card.preview, def.key)
			card.name:SetText(def.name or def.key)
			card.inUse:SetText(def.key == used and AL["In use"] or "")
			card.desc:SetText(def.description or "")
			card.desc:SetSize(width - 24, 40)
			card:Show()
		end
		for i = count + 1, #self.cards do self.cards[i]:Hide() end
		local db = GlobalDB()
		if db then db.themeChoiceShown = true end
		f:Show()
	end)
	if not ok then
		AtlasLoot:Print("The theme choice could not be shown: "..tostring(err))
		return false
	end
	return true
end

function Choice:Choose(key)
	if self.frame then self.frame:Hide() end
	Nav.SetLook(key)
end

-- ----------------------------------------------------------------------------
-- Once, after the first login with themes
-- ----------------------------------------------------------------------------
local RETRY_SECONDS, MAX_RETRIES = 15, 8

-- A hint for the players who did not get the choice window: the Forever client now starts with the Forever Bronze look,
-- and a player who had the choice window before that (or never opened it) does not know the classic window is one
-- click away. It is shown once (AtlasLootDB global legacyHintShown) on the Forever client when the look in use is not
-- the classic window. The first login with themes shows the choice window, which offers the classic window itself, so
-- the hint is not shown after it.
local HINT = "ATLASLOOT_LOOK_HINT"

local function ShowHint()
	if not _G.StaticPopupDialogs or not _G.StaticPopup_Show then return end
	_G.StaticPopupDialogs[HINT] = {
		text = AL["AtlasLoot has a new look. If you prefer the original window, you can go back to the classic window at any time. You can also pick another look in the AtlasLoot options: type /al options."],
		button1 = AL["Use the classic window"],
		button2 = AL["Keep this look"],
		OnAccept = function() Nav.SetLook(Theme.LEGACY) end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}
	_G.StaticPopup_Show(HINT)
end

local function ShowOnce(attempt)
	local db = GlobalDB()
	if not db then return end
	local choice = not db.themeChoiceShown
	local hint = not choice and not db.legacyHintShown and AtlasLoot.IS_FOREVER and Nav.GetLook() ~= Theme.LEGACY
	if not choice and not hint then return end
	if choice and #Theme.List() < 2 then return end
	if _G.InCombatLockdown and _G.InCombatLockdown() then
		if attempt < MAX_RETRIES then _G.C_Timer.After(RETRY_SECONDS, function() ShowOnce(attempt + 1) end) end
		return
	end
	db.legacyHintShown = true
	if choice then Choice:Show() else ShowHint() end
end

Choice.ShowOnce = ShowOnce

local eventFrame = CreateFrame("Frame")
Choice.eventFrame = eventFrame
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(self, event)
	self:UnregisterEvent(event)
	-- after the "What's new" window (3 seconds), so that this one is on top of it and the loading screen has settled
	_G.C_Timer.After(4, function() ShowOnce(1) end)
end)

AtlasLoot.SlashCommands:Add("themes", function(arg)
	if arg == "reset" then
		-- as if it had never been shown: it opens again at the next login or /reload
		local db = GlobalDB()
		if db then db.themeChoiceShown = nil end
		AtlasLoot:Print(AL["The theme choice is shown again at the next login or /reload."])
	else
		Choice:Show()
	end
end, AL["/al themes - Choose the look of the AtlasLoot windows. /al themes reset shows it again at the next login."])
