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


local Nav = GUI.Nav -- made in GUI\NavKit.lua, which is loaded before this file and holds what the window is built from

local Theme = GUI.NavTheme -- GUI\NavTheme.lua, loaded before this file
local Chrome = GUI.NavChrome -- GUI\NavChrome.lua, loaded before this file: the game's own window frames

-- Why the window frame is "custom" although "blizzard" was wanted (BuildWindow). Which one it is lives in Nav.chrome.
local CHROME_REASON

-- the foundation (GUI\NavKit.lua): sizes, colours, layouts and the building blocks
local Core = GUI.NavCore
local Accent, ApplyLayout, BOSS_H, Box, C, CAT_H, CHROME_RAISE, CHROME_TOP = Core.Accent, Core.ApplyLayout, Core.BOSS_H, Core.Box, Core.C, Core.CAT_H, Core.CHROME_RAISE, Core.CHROME_TOP
local CircleMask, ClassFilterSize, CloseButton, CONTROLS_H, CreateClassFilterButton, CreateInfoButton, DB, G = Core.CircleMask, Core.ClassFilterSize, Core.CloseButton, Core.CONTROLS_H, Core.CreateClassFilterButton, Core.CreateInfoButton, Core.DB, Core.G
local HEADER_H, HideLegacyInfo, HideTip, HIT_H, Icon, iconRegistry, INST_H, InstanceName = Core.HEADER_H, Core.HideLegacyInfo, Core.HideTip, Core.HIT_H, Core.Icon, Core.iconRegistry, Core.INST_H, Core.InstanceName
local Label, LAYOUT, LAYOUTS, MaskTexture, MODULE_ICON, NoShow, OnStyle, Panel = Core.Label, Core.LAYOUT, Core.LAYOUTS, Core.MaskTexture, Core.MODULE_ICON, Core.NoShow, Core.OnStyle, Core.Panel
local Plain, RAIL_W, RefreshIcons, RestorePoints, SavePoints, ScrollBar, SelAlpha, SelButton = Core.Plain, Core.RAIL_W, Core.RefreshIcons, Core.RestorePoints, Core.SavePoints, Core.ScrollBar, Core.SelAlpha, Core.SelButton
local SelectedId, SetFont, SetIcon, SetVerticalGradient, ShapeMask, ShowLegacyInfo, ShowTip, Solid = Core.SelectedId, Core.SetFont, Core.SetIcon, Core.SetVerticalGradient, Core.ShapeMask, Core.ShowLegacyInfo, Core.ShowTip, Core.Solid
local TAB_ART, TabShape, TH, WindowBox = Core.TAB_ART, Core.TabShape, Core.TH, Core.WindowBox

-- ----------------------------------------------------------------------------
-- Rail: one button per module, plus favourites and settings at the bottom
-- ----------------------------------------------------------------------------
local function Noop() end
-- stands in for the parts of a drawn tab (the hover, the selection and the glow) that a tab of the game has no use for
local NOOP_PIECE = { SetColor = Noop, Show = Noop, Hide = Noop, SetSelected = Noop }
local gameTabsFailed = false -- the game's tab template could not be used: every tab is drawn here (see BuildWindow)

-- A tab of the game's own kind (CHROME "blizzard"): the template does the border, the hover and the checked look. It gets
-- the same parts a drawn tab has (picture, slot, ...) so that the code around it works with either; the picture is the
-- template's icon, the slot checks the tab. Its size is the template's own, and the rail goes by that from then on.
local function CreateGameTab(rail)
	local tab, err = Chrome.SideTab(rail)
	if not tab then return nil, err end
	local w, h = tab:GetWidth(), tab:GetHeight()
	if w and w > 0 and h and h > 0 then G.TAB_W, G.TAB = w, h end
	tab.game = true
	tab.picture = tab.Icon
	tab.picture:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875) -- the crop the game gives a square icon file
	tab.picture:Hide()
	-- the open module is the checked tab; a click must not change that by itself (the template may toggle the check on the
	-- release of the mouse button, so it is put back after that, and favourites and settings stay unchecked)
	tab.navChecked = false
	tab.slot = { Show = Noop, Hide = Noop, SetSelected = function(_, selected)
		tab.navChecked = selected and true or false
		tab:SetChecked(tab.navChecked)
	end }
	pcall(tab.HookScript, tab, "OnMouseUp", function(self) self:SetChecked(self.navChecked) end)
	tab.glow, tab.hl, tab.sel = NOOP_PIECE, NOOP_PIECE, NOOP_PIECE
	tab.icon = Icon(tab, "dot", 20, C.muted) -- the line icon of the drawn tab is never shown here
	tab.icon:Hide()
	tab:SetChecked(false)
	return tab
end

-- What a click on a rail button does. A drawn tab is a button; the game's tab is a frame that takes a handler for the
-- release of the mouse button.
local function SetRailClick(b, func)
	if b.game then
		b:SetCustomOnMouseUpHandler(function(_, button, upInside)
			if button == "LeftButton" and upInside then func(b) end
		end)
	else
		b:SetScript("OnClick", func)
	end
end

-- The tooltip of a rail button. The game's tab shows its own tooltip, from tooltipText, so it has no card of ours.
local function SetRailTip(b, title, text)
	b.tipTitle, b.tipText = title, text
	if b.game then b.tooltipText = title end
end

local function CreateRailButton(rail, iconName)
	if Nav.chrome == "blizzard" and not gameTabsFailed then
		local tab = CreateGameTab(rail)
		if tab then return tab end
		gameTabsFailed = true -- all the tabs of the rail are one kind
	end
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
	if b.game and not path then path = "Interface\\Icons\\INV_Misc_QuestionMark" end -- a module of ours the theme has no icon for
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
			local dim = b.game and 1 or 0.9 -- the game's tab is not dimmed
			b.picture:SetVertexColor(dim, dim, dim, 1)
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

-- A "NEW" marker on the Favourites button of the rail until the player has opened the new Favourites window once (Forever
-- only). Every player sees it, also those who already have favourites. Whether it is shown is Core/NewMarkers.lua's
-- "favourites"; the flag is global, so it is shown once per account.
-- Opens the Favourites window; the button of the rail and the banner at it both do this.
local function OpenFavourites()
	local favourites = AtlasLoot.Addons:GetAddon("Favourites")
	if favourites and favourites.GUI then
		favourites.GUI:Toggle()
		AtlasLoot.NewMarkers:Mark("favourites")
	end
end

-- The banner that points at the Favourites button: a box in the accent colour with two lines of text, and an arrow that
-- moves a little towards the button. It stands to the right of the button (outside the window when the tabs are on the
-- right edge, over the tree when the rail is on the left), is clickable (opens the window) and has a small cross that
-- dismisses it without opening it. Both call NewMarkers:Mark; the banner goes away through NewMarkers:OnChange (below).
local BANNER_W, BANNER_H, BANNER_ARROW, BANNER_GAP = 196, 44, 18, 2
local function AddNewBadge(button, titleText, subText, onOpen, onDismiss)
	local badge = CreateFrame("Frame", nil, button)
	badge:SetSize(BANNER_W + BANNER_ARROW + 6, BANNER_H)
	badge:SetFrameLevel(button:GetFrameLevel() + 40)
	badge:SetPoint("LEFT", button, "RIGHT", BANNER_GAP, 0)

	local body = CreateFrame("Button", nil, badge)
	body:SetSize(BANNER_W, BANNER_H)
	body:SetPoint("RIGHT", badge, "RIGHT", 0, 0)
	local back = Panel(body, { r = 9 })
	local title = Label(body, 13, C.ink, "LEFT", "semibold")
	title:SetPoint("TOPLEFT", body, "TOPLEFT", 11, -8)
	title:SetWidth(BANNER_W - 34)
	title:SetText(titleText)
	local sub = Label(body, 11, C.ink, "LEFT", "medium")
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
	sub:SetWidth(BANNER_W - 22)
	sub:SetText(subText)
	body:SetScript("OnClick", onOpen)

	local close = CreateFrame("Button", nil, body)
	close:SetSize(16, 16)
	close:SetPoint("TOPRIGHT", body, "TOPRIGHT", -4, -4)
	local cross = Icon(close, "close", 10, C.ink)
	cross:SetPoint("CENTER", close, "CENTER", 0, 0)
	close:SetScript("OnClick", onDismiss)

	local arrow = badge:CreateTexture(nil, "ARTWORK")
	arrow:SetSize(BANNER_ARROW, BANNER_ARROW)
	SetIcon(arrow, "chevron_right", true) -- the chevron points right; mirrored it points left, at the button
	OnStyle(function()
		local r, g, b = Accent()
		back:SetColor(r, g, b, 1)
		arrow:SetVertexColor(r, g, b, 1)
		local ink = C.ink
		title:SetTextColor(ink[1], ink[2], ink[3], 1)
		sub:SetTextColor(ink[1], ink[2], ink[3], 0.85)
	end)

	-- the arrow moves 0 to 5 pixels towards the button, about once a second; it only runs while the banner is shown
	local elapsed = 0
	local function PlaceArrow(shift)
		arrow:ClearAllPoints()
		arrow:SetPoint("LEFT", badge, "LEFT", shift, 0)
	end
	PlaceArrow(0)
	badge:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + (dt or 0)
		PlaceArrow(2.5 + 2.5 * math.sin(elapsed * 6))
	end)
	badge:Hide()
	return badge
end

local function RefreshFavouritesBadge(rail)
	local fav = rail and rail.favourites
	if not fav or not fav.newBadge then return end
	local isNew = AtlasLoot.NewMarkers:IsNew("favourites")
	fav.newBadge:SetShown(isNew)
	SetRailTip(fav, AL["Favourites"], isNew and AL["New: outfits, previews on your character and transmog browsing."] or nil)
end

function Nav:RefreshFavouritesBadge()
	RefreshFavouritesBadge(self.rail)
end

-- The same marker on the Upgrades tab of the rail until the player has opened that tab once (every client that has the
-- module). The flag is global too (AtlasLootDB global, upgradesBannerSeen), so it is shown once per account. The tab's
-- button is one of the module buttons, which RefreshRail hands out by position, so the banner is made for the button
-- that shows the Upgrades tab and hidden again when that button shows another module.
local UPGRADES_SUFFIX = "Upgrades"

local function RefreshUpgradesBadge(rail)
	if not rail then return end
	for i = 1, #rail.moduleButtons do
		local b = rail.moduleButtons[i]
		if b.newBadge then
			local isNew = b.isUpgrades and AtlasLoot.NewMarkers:IsNew("upgradesTab")
			b.newBadge:SetShown(isNew and true or false)
			if b.isUpgrades then
				SetRailTip(b, b.tipTitle, isNew and AL["New: find the items that are an upgrade for you, per equipment slot and in every dungeon."] or b.moduleTip)
			end
		end
	end
end

function Nav:RefreshUpgradesBadge()
	RefreshUpgradesBadge(self.rail)
end

-- Whoever marks a banner (a click, a dismissal, the Favourites window opening) only calls NewMarkers:Mark; the rail draws it
-- away from here.
AtlasLoot.NewMarkers:OnChange(function(id)
	if id == "favourites" then
		Nav:RefreshFavouritesBadge()
	elseif id == "upgradesTab" then
		Nav:RefreshUpgradesBadge()
	end
end)

-- bottom of the rail: favourites and settings
local function AddUtilityButtons(rail)
	rail.settings = CreateRailButton(rail, "gear")
	rail.settings:SetPoint("BOTTOM", rail, "BOTTOM", 0, G.TAB_BOTTOM)
	StyleRailButton(rail.settings, "settings")
	SetRailSelected(rail.settings, false)
	SetRailTip(rail.settings, AL["Settings"])
	SetRailClick(rail.settings, function()
		AtlasLoot.SlashCommands:Run("options")
	end)

	rail.favourites = CreateRailButton(rail, "star")
	rail.favourites:SetPoint("BOTTOM", rail.settings, "TOP", 0, G.TAB_GAP)
	StyleRailButton(rail.favourites, "favourites")
	SetRailSelected(rail.favourites, false)
	SetRailTip(rail.favourites, AL["Favourites"])
	if AtlasLoot.IS_FOREVER then
		rail.favourites.newBadge = AddNewBadge(rail.favourites, AL["NEW"]..": "..AL["Outfits and previews"],
			AL["Try items on your character."], OpenFavourites, function() AtlasLoot.NewMarkers:Mark("favourites") end)
		RefreshFavouritesBadge(rail)
	end
	SetRailClick(rail.favourites, OpenFavourites)
end

-- layout "foreverbronze": the module tabs stand on the right edge, outside the frame
local function BuildTabs(frame)
	local rail = CreateFrame("Frame", nil, frame)
	rail.moduleButtons = {}
	gameTabsFailed = false
	AddUtilityButtons(rail) -- this decides whether the tabs are the game's or drawn here (CreateRailButton)
	if rail.settings.game then
		-- the game's tabs start where its own tab strips do: at the right edge of the frame, below the title bar, as wide as
		-- a tab is
		rail:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -CHROME_TOP)
		rail:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 14)
		rail:SetWidth(G.TAB_W)
	else
		-- the tabs are connected to the outer edge of the frame: their flat side is where the rings of the window frame end
		-- (the rail is 64 wide and a tab 52, so a tab starts 6 pixels into it)
		local ringsWidth = 0
		for _, ring in ipairs(TH.frame or {}) do ringsWidth = ringsWidth + ring[1] end
		rail:SetPoint("TOPLEFT", frame, "TOPRIGHT", ringsWidth - 6, -66)
		rail:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", ringsWidth - 6, 14)
		rail:SetWidth(64)
	end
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
			SetRailClick(b, function(self)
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
		SetRailTip(b, Plain(e.name), e.tt_text)
		b.moduleTip = e.tt_text
		b.isUpgrades = suffix == UPGRADES_SUFFIX
		if b.isUpgrades and not b.newBadge then
			b.newBadge = AddNewBadge(b, AL["NEW"]..": "..AL["Upgrades"], AL["Find your next upgrade."],
				function() if b.id then Nav.pendingModule, Nav.pendingTime = b.id, _G.GetTime(); GUI.frame.moduleSelect:SetSelected(b.id, true) end; AtlasLoot.NewMarkers:Mark("upgradesTab") end,
				function() AtlasLoot.NewMarkers:Mark("upgradesTab") end)
		end
		b:ClearAllPoints()
		-- the open tab of the right edge layout is lifted out of the frame
		b:SetPoint("TOP", rail, "TOP", e.id == selected and -G.TAB_LIFT or 0, -(G.TAB_TOP + (i - 1) * (G.TAB + G.TAB_GAP)))
		b:Show()
		SetRailSelected(b, e.id == selected)
		if e.id == selected then selectedKey = suffix end
		if b.isUpgrades and e.id == selected then
			AtlasLoot.NewMarkers:Mark("upgradesTab") -- the tab is open: the marker has done its work
		end
	end
	for i = #entries + 1, #rail.moduleButtons do
		rail.moduleButtons[i]:Hide()
		rail.moduleButtons[i].isUpgrades = false
	end
	RefreshUpgradesBadge(rail)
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
	if row.newTag then row.newTag:Hide() end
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
	-- the "NEW" at the right end of the "Upgrades for you" row (see the extra list in Tree:Rebuild)
	row.newTag = Label(row, 10, C.newTag, "RIGHT", "semibold")
	row.newTag:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.newTag:Hide()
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
					row.text:SetText(InstanceName(e.name))
					if e.newKey and selected then AtlasLoot.NewMarkers:Mark(e.newKey) end -- the open page is seen, only this one
					if e.newKey and AtlasLoot.NewMarkers:IsNew(e.newKey) then
						-- a page that a release added: "NEW" at the right end until that page has been opened once; asked again at
						-- every rebuild, so the marker is gone from the row as soon as the page has been opened
						row.newTag:SetText(AL["NEW"])
						row.newTag:SetTextColor(C.newTag[1], C.newTag[2], C.newTag[3], C.newTag[4] or 1)
						row.newTag:Show()
						row.text:SetPoint("RIGHT", row, "RIGHT", -(row.newTag:GetStringWidth() + 16), 0)
					end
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
								if ee.upgradesEntry then
									-- "NEW" until the entry has been opened once, on any page (Forever only); the open one is seen
									if ee.id == selExtra then AtlasLoot.NewMarkers:Mark("upgradesEntry") end
									if AtlasLoot.NewMarkers:IsNew("upgradesEntry") then
										erow.newTag:SetText(AL["NEW"])
										erow.newTag:SetTextColor(C.newTag[1], C.newTag[2], C.newTag[3], C.newTag[4] or 1)
										erow.newTag:Show()
										erow.text:SetPoint("RIGHT", erow, "RIGHT", -(erow.newTag:GetStringWidth() + 16), 0)
									end
								end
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
		-- the game's inner panel (CHROME "blizzard"), or the rounded box; it lies above the window frame and below what it holds
		if not (Nav.chrome == "blizzard" and Chrome.Inset(panel, frame:GetFrameLevel())) then
			Box(panel, { r = 4, fill = C.panel, edge = C.edge })
		end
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
	local window = Nav.chromeWindow
	if window then head:SetFrameLevel(frame:GetFrameLevel() + CHROME_RAISE) end -- before its children are made: they follow it
	if not window then
		local edge = Solid(head, "BORDER", C.line)
		edge:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
		edge:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
		edge:SetHeight(1)
	end

	head.crumb = Label(head, 12, C.muted)
	if G.CRUMB_TITLE then
		-- a title: larger, in the title colour, centred
		SetFont(head.crumb, 14)
		head.crumb:SetTextColor(C.title[1], C.title[2], C.title[3], 1)
		head.crumb:SetJustifyH("CENTER")
	end
	head.crumb:SetPoint("LEFT", head, "LEFT", G.CRUMB_LEFT, 0)
	head.crumb:SetPoint("RIGHT", head, "RIGHT", G.CRUMB_RIGHT, 0)

	if window then
		-- the title is the window frame's own: the crumb keeps the text (RefreshHeader) and the frame shows it
		head.crumb:Hide()
		function head.titleSink(text) window:SetTitle(text) end
	end

	-- close: the window frame of the game has its own button, in the corner
	head.close = CloseButton(head, function() GUI.frame:Hide() end, { height = G.CLOSE_H, x = G.CLOSE_X, placeholder = window and window.close ~= nil })

	-- The legacy game version logo is moved to the left of the close button when the legacy window is swapped out
	-- (see Swap), with the info button left of it: 8 + 52 + 6 + 22 pixels, so the version text sits just left of them.
	head.info = CreateInfoButton(head)
	head.info:Hide()
	-- the class filter switch sits left of the game version logo (see Swap); in the drawn window the version text
	-- moves left to make room for it, with the game's frame the logo hangs below the title bar and nothing is in the way
	head.classFilter = CreateClassFilterButton(head)
	head.classFilter:Hide()
	head.version = Label(head, 10, C.dim, "RIGHT")
	head.version:SetPoint("RIGHT", head, "RIGHT", G.VERSION_X - (window and 0 or ClassFilterSize() + 4), 0)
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
		if self.header.titleSink then self.header.titleSink(module and Plain(module) or "") end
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
	ctl:SetSize(G.WIDTH - G.MAIN_X - 1, CONTROLS_H)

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
	-- the class filter has no button here: it is a setting (Options > AtlasLoot), kept as the player chose it, and
	-- the loot rows (the classic buttons in the list) are dimmed by ItemFrame.UpdateFilter as in the classic window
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
	self.viewH = G.HEIGHT - (G.LIST_Y - self.lift) - 12 - self.footer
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
	local list = setmetatable({ maxScroll = 0, lift = 0, footer = 0, viewH = G.HEIGHT - (G.LIST_Y - G.LIFT) - 12, parent = parent }, { __index = List })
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
	local items = 0 -- the rows that are items (the subtitle); count also counts the other rows, for the stripes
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
			-- Only an entry that is an item counts for the subtitle: the header rows (a reputation, a group name), the text rows
			-- (a placeholder, "No upgrades found", "Searching...") and the links to another page are shown as rows too, but are not.
			local info = b.__atlaslootinfo
			local kind = info and info.type and info.type[1]
			if not (kind == "Dummy" or kind == "Faction" or kind == "Link") then items = items + 1 end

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
	local text = items == 1 and AL["1 item"] or sformat("%d %s", items, AL["items"])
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
	local inset = Nav.chrome == "blizzard" and Chrome.Inset(rect, frame:GetFrameLevel())
	if inset then
		-- the game's inner panel; the title bar is the window frame's own, and the header strip is a darker band over the top
		-- of the panel (the line under it is drawn by the strip's controls, BuildStrip)
		local band = inset:CreateTexture(nil, "ARTWORK")
		band:SetColorTexture(0, 0, 0, 0.3)
		band:SetPoint("TOPLEFT", inset, "TOPLEFT", 1, -1)
		band:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -1, -1)
		band:SetHeight(G.HEAD_H)
		local panel = {}
		function panel:Show() inset:Show() end
		function panel:Hide() inset:Hide() end
		return panel
	end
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
	medal:SetPoint("TOPLEFT", frame, "TOPLEFT", -20, 20)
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
	-- the game's window frame has its own portrait
	if Nav.chrome == "blizzard" then return end
	built.medal = BuildMedallion(frame)
	Nav.medal = built.medal
end
-- the medallion shows the icon of the open module
LAYOUTS.foreverbronze.AfterRail = function(nav, module)
	local icons = TH.railIcons
	local path = icons and module and icons[module]
	if Nav.chrome == "blizzard" then
		nav.chromeWindow:SetPortrait(path or "Interface\\Icons\\INV_Misc_QuestionMark")
		return
	end
	local medal = nav.medal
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

-- The game's own frames (CHROME "blizzard") or the ones drawn here? The player's choice (db.nav.chrome, /al chrome) comes
-- first; without one a theme that asks for them gets them on Forever, where the templates are known to exist. Only the
-- layout "foreverbronze" has them.
local function ChromeChoice()
	local db = DB()
	local nav = db and db.nav
	local choice = nav and nav.chrome
	if choice == "blizzard" or choice == "custom" then return choice end
	return nil
end

local function ChromeWanted()
	if TH.layout ~= "foreverbronze" or not Chrome then return false end -- TH also fixes the theme of the session
	local choice = ChromeChoice()
	if choice then return choice == "blizzard" end
	return TH.chrome == "blizzard" and AtlasLoot.IS_FOREVER == true
end

-- The window of the main window, behind everything: the game's own frame, or the rounded box with the rings of the
-- theme's frame. It decides CHROME for the parts that follow; a client that has no such frame (or whose frame fails) gets
-- the box, so the look is drawn whatever the client has.
local function BuildWindow(frame)
	Nav.chrome, CHROME_REASON, Nav.chromeWindow = "custom", nil, nil
	if ChromeWanted() then
		local window, err = Chrome.Window(frame)
		if window then
			Nav.chrome = "blizzard"
			Nav.chromeWindow = window
		else
			CHROME_REASON = err or "the game's window frame could not be made"
		end
	elseif TH.layout == "foreverbronze" and ChromeChoice() == "custom" then
		CHROME_REASON = "chosen"
	end
	if Chrome then Chrome.state = { kind = Nav.chrome, reason = CHROME_REASON } end
	if Nav.chrome == "blizzard" then return Nav.chromeWindow end
	return WindowBox(frame)
end

-- Phase 1: create every new frame and texture. Nothing of the legacy window is changed, so an error here changes nothing.
local function Build(frame, built)
	-- the window: the game's own frame, or the rounded box with its fill and one pixel border, behind everything
	built.window = BuildWindow(frame) -- this also fixes the theme, and so the layout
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

	frame:SetSize(G.WIDTH, G.HEIGHT)
	frame:SetBackdrop(nil) -- the rounded window box above replaces the legacy backdrop

	-- the legacy game version logo and info button move into the header
	local gv = frame.gameVersionButton
	gv:ClearAllPoints()
	gv:SetPoint("RIGHT", built.header.close, "LEFT", -8, 0)
	gv:SetSize(52, 26)
	if Nav.chrome == "blizzard" then
		-- the logo keeps its size and hangs under the window frame's close button, in the strip below the title bar
		gv:ClearAllPoints()
		gv:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -29)
		-- the logo is a picture of the window itself, which the window frame of the game covers; it is drawn by its button
		Nav.gvLevel = gv:GetFrameLevel()
		gv:SetFrameLevel(frame:GetFrameLevel() + CHROME_RAISE + 1)
		local logo = frame.gameVersionLogo
		if logo then
			logo:SetParent(gv)
			Nav.logoMoved = true
		end
	end
	-- the info button is replaced by a new one (the legacy one is only hidden, see Revert)
	HideLegacyInfo(frame.titleFrame.infoButton)
	built.header.info:ClearAllPoints()
	if Nav.chrome == "blizzard" then
		built.header.info:SetPoint("RIGHT", built.header.close, "LEFT", -6, 0) -- in the title bar, left of the corner
	else
		built.header.info:SetPoint("RIGHT", gv, "LEFT", -6, 0)
	end
	built.header.info:Show()
	-- the class filter switch: left of the game version logo with the game's frame (the info button is in the title bar
	-- there), left of the info button in the drawn window
	local filterButton = built.header.classFilter
	if filterButton then
		filterButton:ClearAllPoints()
		if Nav.chrome == "blizzard" then
			filterButton:SetPoint("RIGHT", gv, "LEFT", -6, 0)
		else
			filterButton:SetPoint("RIGHT", built.header.info, "LEFT", -4, 0)
		end
		filterButton:Show()
	end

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
	Nav:RefreshClassFilter()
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
		if self.logoMoved then
			frame.gameVersionLogo:SetParent(frame)
			frame.gameVersionButton:SetFrameLevel(self.gvLevel)
			self.logoMoved = nil
		end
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

-- The game's own window frames (GUI\NavChrome.lua) in the layout of the game's own panels. GetChrome says what the window
-- that is built uses, "blizzard" or "custom" (drawn here), and why it is "custom" when the player or the theme wanted
-- "blizzard" ("chosen" is the player's own choice, anything else is what the client answered). GetChromeChoice is the
-- player's choice, nil while the theme decides. Like the theme, a change applies when the interface is loaded.
function Nav.GetChrome()
	return Nav.chrome, CHROME_REASON
end

function Nav.GetChromeChoice()
	return ChromeChoice()
end

function Nav.SetChrome(key)
	if key ~= "blizzard" and key ~= "custom" and key ~= "default" then return false end
	local db = DB()
	if not db then return false end
	db.nav = db.nav or {}
	local before = db.nav.chrome
	db.nav.chrome = key ~= "default" and key or nil
	if before ~= db.nav.chrome and Nav.active and _G.StaticPopup_Show then _G.StaticPopup_Show("ATLASLOOT_RELOAD_THEME") end
	return true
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
	AtlasLoot.SlashCommands:Add("chrome", function(arg)
		arg = arg and slower(arg) or ""
		if arg == "probe" then
			if Chrome then Chrome.Probe(function(line) AtlasLoot:Print(line) end) end
			return
		end
		if arg == "debug" then
			if Chrome then Chrome.Debug(function(line) AtlasLoot:Print(line) end, GUI.frame, Nav.chromeWindow) end
			return
		end
		if arg == "blizzard" or arg == "custom" or arg == "default" then
			Nav.SetChrome(arg)
		end
		local kind, reason = Nav.GetChrome()
		AtlasLoot:Print(sformat(AL["Window frames: %s (choice: %s)%s. Use /al chrome <blizzard|custom|default|probe|debug>."],
			kind, Nav.GetChromeChoice() or "default", reason and (" - "..reason) or ""))
	end, AL["/al chrome <blizzard|custom|default|probe|debug> - Use the game's own window frames or the drawn ones in the Forever Bronze look."])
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

AtlasLoot:AddInitFunc(Nav.Init)
