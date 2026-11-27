-- TitanVertical: the plugins on Titan's Top bar are stacked in a column with
-- the Top bar's art, vertically centered on the left screen edge.
-- Titan lays buttons out horizontally in Titan_G.bars.ShowPlugins, which ends
-- with Titan_G.bars.Justify; a hook on Justify re-anchors the Top bar's buttons
-- after every layout pass. Titan internals: may break on a Titan update.
-- The Top bar stays "shown" for Titan (so it still pushes buffs/minimap down,
-- clear of Waybar) but is made invisible and click-through.

local BAR = "Bar" -- Titan's internal name for the Top bar
local GAP = 2     -- vertical space between buttons
local PAD = 6     -- space between the art's border and the buttons
local X = 0       -- distance from the left screen edge
-- TitanPanelBackgroundTop0 is 256x32 texels: rows 4-18 = dark stone body,
-- 19-21 black, 22-24 gold line, 25-31 shadow fading out
local TEX_W, TEX_H = 256, 32
local BODY_TOP, BODY_BOT = 4, 19  -- body slice, tiled at native scale (stretching smears it)
local EDGE_TOP = 22               -- edge slice = gold line + shadow, used as the border

local column = CreateFrame("Frame", "TitanVerticalColumn", UIParent)
column:SetFrameStrata("BACKGROUND")
column:SetSize(1, 1)
column:SetPoint("LEFT", UIParent, "LEFT", X, 0)

local tiles = {} -- body textures, stacked top to bottom
local edges = {
	right = column:CreateTexture(nil, "BACKGROUND"),
	top = column:CreateTexture(nil, "BACKGROUND"),
	bottom = column:CreateTexture(nil, "BACKGROUND"),
}

local buttons = {} -- Top bar buttons from the last layout, top to bottom
local pending = false
local style = {}   -- the Top bar's look: { file, alpha } or { color }
local k = 0.75     -- UI units per texel, from the Top bar's height (set in Layout)

-- Read the Top bar's look (skin or plain color) from Titan's settings
local function ReadStyle(frame_str)
	local vars = TitanBarDataVars and TitanBarDataVars[frame_str]
	if not vars then return end
	if vars.texure == Titan_G.COLOR and vars.color then
		style = { color = vars.color }
	elseif vars.skin then
		style = { file = vars.skin.path .. "TitanPanelBackgroundTop0", alpha = vars.skin.alpha or 1 }
	end
end

local function Paint(tex)
	if style.color then
		tex:SetColorTexture(style.color.r, style.color.g, style.color.b, style.color.alpha)
	else
		-- REPEAT horizontally so texcoords past 1 tile the stone pattern
		tex:SetTexture(style.file, "REPEAT", "CLAMP")
		tex:SetAlpha(style.alpha or 1)
	end
	tex:Show()
end

local function PaintArt(width, height)
	-- body: horizontal strips of the stone slice, each at native scale
	local th = (BODY_BOT - BODY_TOP) * k
	local n = math.ceil(height / th)
	for i = 1, math.max(n, #tiles) do
		local t = tiles[i]
		if i > n then
			t:Hide()
		else
			if not t then
				t = column:CreateTexture(nil, "BACKGROUND", nil, -1)
				tiles[i] = t
			end
			local h = math.min(th, height - (i - 1) * th)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", column, "TOPLEFT", 0, -(i - 1) * th)
			t:SetSize(width, h)
			Paint(t)
			t:SetTexCoord(0, width / (TEX_W * k), BODY_TOP / TEX_H, (BODY_TOP + h / k) / TEX_H)
		end
	end

	-- border: gold line + shadow; a plain color bar has none
	if style.color then
		for _, e in pairs(edges) do e:Hide() end
		return
	end
	local thick = (TEX_H - EDGE_TOP) * k
	local gold = 2.5 * k -- top/bottom borders run on to meet the right border's gold line
	local u = (width + gold) / (TEX_W * k)
	local v0 = EDGE_TOP / TEX_H

	local b = edges.bottom
	Paint(b)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", column, "BOTTOMLEFT")
	b:SetSize(width + gold, thick)
	b:SetTexCoord(0, u, v0, 1)

	local t = edges.top
	Paint(t)
	t:ClearAllPoints()
	t:SetPoint("BOTTOMLEFT", column, "TOPLEFT")
	t:SetSize(width + gold, thick)
	t:SetTexCoord(0, u, 1, v0) -- top and bottom swapped: flipped, shadow points up

	-- right: the edge slice rotated 90 degrees. 8-arg SetTexCoord gives the texel for
	-- each corner (UL, LL, UR, LR): along the border = u, across it = v
	local r = edges.right
	Paint(r)
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", column, "TOPRIGHT")
	r:SetSize(thick, height)
	local ur = height / (TEX_W * k)
	r:SetTexCoord(0, v0, ur, v0, 0, 1, ur, 1)
end

-- Size the art to the buttons; button widths follow their text, so this runs often
local function Resize()
	if #buttons == 0 then
		column:Hide()
		return
	end
	local colScale = column:GetEffectiveScale()
	local width, height = 0, 0
	for _, button in ipairs(buttons) do
		-- buttons carry Titan's scale: convert their size to the column's units
		local s = button:GetEffectiveScale() / colScale
		width = math.max(width, button:GetWidth() * s)
		height = height + (button:GetHeight() + GAP) * s
	end
	width, height = width + 2 * PAD, height - GAP + 2 * PAD
	-- the button width can lag behind its text (Titan only resizes past a tolerance, and
	-- the location text changes often): also cover the text's real right edge
	local left = column:GetLeft()
	for _, button in ipairs(buttons) do
		local text = _G[button:GetName() .. Titan_G.bars.TEXT_STR]
		if left and text and text:IsShown() and text:GetLeft() then
			local right = (text:GetLeft() + text:GetStringWidth()) * text:GetEffectiveScale() / colScale
			width = math.max(width, right - left + PAD)
		end
	end
	column:SetSize(width, height)
	PaintArt(width, height)
	column:Show()
end

local function Layout()
	if not TitanPanelSettings or not TitanPanelSettings.Buttons then return end
	-- Titan skips layout in combat too (taint, Titan issue 856): redo it after combat
	if InCombatLockdown() then
		pending = true
		return
	end
	pending = false

	local frame_str = Titan_G.vars.GetFrameName(BAR)
	local bar = _G[frame_str]
	if bar then
		bar:SetAlpha(0)
		bar:EnableMouse(false)
		-- keep the art at the Top bar's scale: its 32 texel tile spans the bar's height
		k = bar:GetHeight() * bar:GetEffectiveScale() / column:GetEffectiveScale() / TEX_H
	end
	ReadStyle(frame_str)

	wipe(buttons)
	local prev
	for _, id in ipairs(TitanPanelSettings.Buttons) do
		local button = TitanUtils_GetButton(id)
		if button and button:IsShown() and Titan_G.plugins.GetWhichBar(id) == BAR then
			button:ClearAllPoints()
			if prev then
				button:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -GAP)
			else
				local s = column:GetEffectiveScale() / button:GetEffectiveScale()
				button:SetPoint("TOPLEFT", column, "TOPLEFT", PAD * s, -PAD * s)
			end
			buttons[#buttons + 1] = button
			prev = button
		end
	end
	Resize()
end

hooksecurefunc(Titan_G.bars, "Justify", Layout)
C_Timer.NewTicker(1, Resize)

column:RegisterEvent("PLAYER_REGEN_ENABLED")
column:SetScript("OnEvent", function()
	if pending then Layout() end
end)
