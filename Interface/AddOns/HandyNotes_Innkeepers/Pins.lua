local ADDON_NAME, ns = ...

local HandyNotes = _G.HandyNotes
if not HandyNotes then return end

local PLUGIN = ns.PLUGIN

-- Part of the ring the sharp art fills: the ring's own dark middle.
local ART_SIZE = ns.ART_SIZE or 0.6
local GLOW_SIZE = 1.7
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local GLOW = "Artifacts-PerkRing-WhiteGlow"

-- HandyNotes shares its pins between all plugins, so every plugin keeps its textures under its own keys.
local ART_KEY, GLOW_KEY, AURA_KEY = PLUGIN .. "Art", PLUGIN .. "Glow", PLUGIN .. "Aura"

-- Our textures don't go on the pin itself but on a frame of ours on it, at the pin's own frame level, and while the pin
-- is ours HandyNotes' texture moves there too: everything a pin shows then draws together, in the same layers as on the
-- pin. Textures on the pin itself would make it look like an addon's minimap button to minimap button collectors:
-- Leatrix Plus' "Enhance minimap" hides every named minimap button with three or more for the rest of the session, and
-- since HandyNotes shares its pins between plugins, the icons it puts on such a pin later stay hidden too.
local DECO_KEY = PLUGIN .. "Deco"

local function Deco(frame)
	local deco = frame[DECO_KEY]
	if not deco then
		deco = CreateFrame("Frame", nil, frame)
		deco:SetAllPoints()
		frame[DECO_KEY] = deco
	end
	-- WoW moves a frame's children along when its level changes; set every time, ours stays at the pin's level anyway.
	deco:SetFrameLevel(frame:GetFrameLevel())
	local texture = frame.texture
	if texture and texture:GetParent() ~= deco then texture:SetParent(deco) end
	return deco
end

local function ArtTexture(frame)
	local deco = Deco(frame)
	local art = frame[ART_KEY]
	if not art then
		art = deco:CreateTexture(nil, "OVERLAY", nil, 7)
		art:SetSnapToPixelGrid(false)
		art:SetTexelSnappingBias(0)
		local mask = deco:CreateMaskTexture()
		mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(art)
		art:AddMaskTexture(mask)
		frame[ART_KEY] = art
	end
	return art
end

local function GlowTexture(frame, key)
	local deco = Deco(frame)
	local glow = frame[key]
	if not glow then
		glow = deco:CreateTexture(nil, "BACKGROUND")
		glow:SetAtlas(GLOW)
		glow:SetBlendMode("ADD")
		frame[key] = glow
	end
	return glow
end

-- A soft glow that stays on, for pins that should stand out (ns.Aura returns its colour).
local function ShowAura(frame, node, size)
	local r, g, b = ns.Aura(node)
	if not r then
		if frame[AURA_KEY] then frame[AURA_KEY]:Hide() end
		return
	end
	local aura = GlowTexture(frame, AURA_KEY)
	aura:ClearAllPoints()
	aura:SetPoint("CENTER", frame, "CENTER")
	aura:SetSize(size * GLOW_SIZE, size * GLOW_SIZE)
	aura:SetVertexColor(r, g, b)
	aura:SetAlpha(0.9)
	aura:Show()
end

-- Puts the sharp art in the middle of a pin that shows a ring icon. `settings` are the ones the pin is shown with
-- (the setup's previews pass their answers; the map uses the saved settings). With the ring switched off
-- (ns.RoundArt), the round art fills the whole pin instead, and the square copy HandyNotes draws underneath is made
-- see-through. HandyNotes sets that texture's colour again whenever it hands the pin to a plugin.
function ns.Decorate(frame, node, size, settings)
	if not (frame and frame.CreateTexture and frame.CreateMaskTexture) then return false end
	size = size or frame:GetWidth()
	if not size or size <= 0 then return false end
	local round = ns.RoundArt and ns.RoundArt(node, settings)
	local artSize = round and size or size * ART_SIZE
	local art = ArtTexture(frame)
	art:ClearAllPoints()
	art:SetPoint("CENTER", frame, "CENTER")
	art:SetSize(artSize, artSize)
	ns.SetArt(art, node, settings)
	art:Show()
	if round and frame.texture then frame.texture:SetVertexColor(1, 1, 1, 0) end
	ShowAura(frame, node, size)
	return true
end

function ns.Undecorate(frame)
	if frame[ART_KEY] then frame[ART_KEY]:Hide() end
	if frame[GLOW_KEY] then frame[GLOW_KEY]:Hide() end
	if frame[AURA_KEY] then frame[AURA_KEY]:Hide() end
	-- The pin went to another plugin: HandyNotes' texture goes back on it.
	local texture, deco = frame.texture, frame[DECO_KEY]
	if texture and deco and texture:GetParent() == deco then texture:SetParent(frame) end
end

-- A soft glow in the pin's colour while the mouse is over it.
function ns.Highlight(frame, node, on)
	if not (frame and frame.CreateTexture) then return end
	if not on or not node then
		if frame[GLOW_KEY] then frame[GLOW_KEY]:Hide() end
		return
	end
	local glow = GlowTexture(frame, GLOW_KEY)
	local size = (frame:GetWidth() or 0) * GLOW_SIZE
	glow:ClearAllPoints()
	glow:SetPoint("CENTER", frame, "CENTER")
	glow:SetSize(size, size)
	glow:SetVertexColor(ns.RingColor(node))
	glow:SetAlpha(0.8)
	glow:Show()
end

---------------------------------------------------------
-- Pins hidden for a moment, fading back in
--
-- A left-click hides a stack of pins for a few seconds (Core.lua). Each of them then fades back in where it stands,
-- slowly at first so what's under them stays easy to see, which also shows the click worked. The fading icons are
-- copies of the pins (ns.PinIcon is what HandyNotes draws, ns.Decorate adds the rest), kept in place on the minimap and
-- the world map by HereBeDragons (HandyNotes loads it). They take no mouse, and make way for the real pins when those
-- come back.

local HBDPins = LibStub("HereBeDragons-Pins-2.0", true)
local GHOST_REF = "HandyNotes_" .. PLUGIN .. "Hidden"
local ghostPools = { [true] = {}, [false] = {} } -- minimap copies, world map copies

-- Puts an icon on a texture the way HandyNotes does (HandyNotes.lua, UpdateMinimapPlugin).
local function SetIcon(texture, icon)
	if type(icon) == "table" then
		if icon.tCoordLeft then
			texture:SetTexCoord(icon.tCoordLeft, icon.tCoordRight, icon.tCoordTop, icon.tCoordBottom)
		else
			texture:SetTexCoord(0, 1, 0, 1)
		end
		if icon.r then
			texture:SetVertexColor(icon.r, icon.g, icon.b, icon.a)
		else
			texture:SetVertexColor(1, 1, 1, 1)
		end
		texture:SetTexture(icon.icon)
	else
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetVertexColor(1, 1, 1, 1)
		texture:SetTexture(icon)
	end
end

local function FadeIn(ghost)
	local done = 1 - (ghost.endTime - GetTime()) / ghost.duration
	done = done < 0 and 0 or done > 1 and 1 or done
	ghost:SetAlpha(ghost.alpha * done * done)
end

-- `entry` is one from ns.PinStack. Every use puts the icon and decoration on again: a pooled copy may still show another
-- node, or the see-through colour ns.Decorate gives the texture without the ring.
function ns.ShowGhost(entry, onMinimap, duration)
	if not HBDPins then return nil end
	local ghost = table.remove(ghostPools[onMinimap])
	if not ghost then
		ghost = CreateFrame("Frame")
		ghost:EnableMouse(false)
		ghost.texture = ghost:CreateTexture(nil, "OVERLAY")
		ghost.texture:SetAllPoints()
		ghost.texture:SetSnapToPixelGrid(false)
		ghost.texture:SetTexelSnappingBias(0)
		ghost:SetScript("OnUpdate", FadeIn)
		ghost.onMinimap = onMinimap
		-- HereBeDragons shows the copies it places, like HandyNotes' own pins.
		ghost:Hide()
	end
	ghost:SetSize(entry.size, entry.size)
	SetIcon(ghost.texture, ns.PinIcon(entry.node))
	ns.Decorate(ghost, entry.node, entry.size)
	ghost.alpha, ghost.endTime, ghost.duration = entry.alpha, GetTime() + duration, duration
	FadeIn(ghost)
	local x, y = HandyNotes:getXY(entry.coord)
	if onMinimap then
		HBDPins:AddMinimapIconMap(GHOST_REF, ghost, entry.uiMapID, x, y, true)
		ghost:SetFrameStrata(Minimap:GetFrameStrata())
		ghost:SetFrameLevel(Minimap:GetFrameLevel() + 5)
	else
		-- Where HandyNotes shows the pin: its own map, and its continent with "Show on continent maps".
		local showOn = ns.db.profile.continent and HBD_PINS_WORLDMAP_SHOW_CONTINENT or 0
		HBDPins:AddWorldMapIconMap(GHOST_REF, ghost, entry.uiMapID, x, y, showOn)
	end
	return ghost
end

function ns.RemoveGhost(ghost)
	if ghost.onMinimap then
		HBDPins:RemoveMinimapIcon(GHOST_REF, ghost)
	else
		HBDPins:RemoveWorldMapIcon(GHOST_REF, ghost)
	end
	ghost:Hide()
	table.insert(ghostPools[ghost.onMinimap], ghost)
end

---------------------------------------------------------
-- Styling HandyNotes' pins
--
-- HandyNotes draws one texture per pin and shares its pins between all plugins, so after every redraw our
-- pins get the sharp art and pins that went to another plugin lose it again. If HandyNotes ever changes
-- how it does this, our pins simply keep showing the plain ring icon (without the ring: the square art).

local worldPins, minimapPins = {}, {}

local function NodeOf(pin)
	return pin.pluginName == PLUGIN and pin.uiMapID and pin.coord and ns.FindNode(pin.uiMapID, pin.coord)
end

local function Style(pin, styled)
	local node = NodeOf(pin)
	if node and ns.Decorate(pin, node) then
		styled[pin] = true
	elseif styled[pin] then
		ns.Undecorate(pin)
		styled[pin] = nil
	end
end

local function ReleaseOthers(styled)
	for pin in pairs(styled) do
		if pin.pluginName ~= PLUGIN then
			ns.Undecorate(pin)
			styled[pin] = nil
		end
	end
end

local function OnWorldMapPlugin(provider, pluginName)
	ReleaseOthers(worldPins)
	if pluginName ~= PLUGIN then return end
	local map = provider.GetMap and provider:GetMap()
	if not (map and map.EnumeratePinsByTemplate) then return end
	for pin in map:EnumeratePinsByTemplate("HandyNotesWorldMapPinTemplate") do
		Style(pin, worldPins)
	end
end

-- HandyNotes doesn't pass clicks on minimap pins on to plugins, so our minimap pins hand them to ns:OnClick the way
-- HandyNotes does on the world map. HandyNotes takes this off again when it gives the pin to another plugin.
local function OnMinimapClick(pin, button, down)
	ns.OnClick(pin, button, down, pin.uiMapID, pin.coord)
end

-- The clicked pin's node and every node of ours whose pin overlaps it on the map it was clicked on, each with where its
-- pin stands and how big and see-through it is (for ns.ShowGhost). The pins under the top one can look just like it,
-- so a click clears the whole stack. World map pins have a scale of their own while the map is zoomed, so pins are
-- compared where they are on screen.
local function StackEntry(pin, node, uiMapID, coord)
	return { node = node, uiMapID = uiMapID, coord = coord, size = pin:GetWidth(), alpha = pin:GetAlpha() }
end

function ns.PinStack(pin, node, uiMapID, coord)
	local stack = { StackEntry(pin, node, uiMapID, coord) }
	local x, y = pin:GetCenter()
	if not x then return stack end
	local scale = pin:GetEffectiveScale()
	x, y = x * scale, y * scale
	local size = pin:GetWidth() * scale

	local function Add(other)
		if other == pin or not other:IsVisible() then return end
		local otherNode = NodeOf(other)
		local ox, oy = other:GetCenter()
		if not (otherNode and ox) then return end
		local otherScale = other:GetEffectiveScale()
		local reach = (size + other:GetWidth() * otherScale) / 2
		if (ox * otherScale - x) ^ 2 + (oy * otherScale - y) ^ 2 < reach * reach then
			stack[#stack + 1] = StackEntry(other, otherNode, other.uiMapID, other.coord)
		end
	end

	if pin:GetParent() == Minimap then
		local i = 1
		local other = _G.HandyNotesPin1
		while other do
			Add(other)
			i = i + 1
			other = _G["HandyNotesPin" .. i]
		end
	else
		local map = HandyNotes.WorldMapDataProvider and HandyNotes.WorldMapDataProvider:GetMap()
		if map and map.EnumeratePinsByTemplate then
			for other in map:EnumeratePinsByTemplate("HandyNotesWorldMapPinTemplate") do
				Add(other)
			end
		end
	end
	return stack
end

local function OnMinimapPlugin(_, pluginName)
	ReleaseOthers(minimapPins)
	if pluginName ~= PLUGIN then return end
	local i = 1
	local pin = _G.HandyNotesPin1
	while pin do
		if pin.pluginName == PLUGIN then
			Style(pin, minimapPins)
			pin:SetScript("OnClick", OnMinimapClick)
		end
		i = i + 1
		pin = _G["HandyNotesPin" .. i]
	end
end

local provider = HandyNotes.WorldMapDataProvider
if type(provider) == "table" and type(provider.RefreshPlugin) == "function" then
	hooksecurefunc(provider, "RefreshPlugin", OnWorldMapPlugin)
end
if type(HandyNotes.UpdateMinimapPlugin) == "function" then
	hooksecurefunc(HandyNotes, "UpdateMinimapPlugin", OnMinimapPlugin)
	ns.minimapClicks = true
end
