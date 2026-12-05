-- ----------------------------------------------------------------------------
-- Atlas Nav: the game's own window frames
--
-- The layout "foreverbronze" of Nav.lua is the layout of the game's own panels (title bar with a round portrait, tabs on
-- the right edge, two panels). A theme that sets `chrome = "blizzard"` (NavTheme.lua) gets those parts from the client
-- itself instead of having them drawn by Nav.lua: the frame templates of Blizzard's shared UI. They are XML templates
-- (SharedUIPanelTemplates.xml), made from Lua with CreateFrame(type, name, parent, template), so the addon ships no XML
-- and no picture for them:
--
--   PortraitFrameTemplateNoCloseButton   the window: the bevelled border (a nine slice), the background, the title bar
--                                         with the title text and the round portrait. :SetTitle(text),
--                                         :SetPortraitToAsset(texture). The close button is Nav.lua's own (the game's
--                                         UIPanelCloseButton over a button of ours), which is known to show
--   InsetFrameTemplate                   the inner panel: dark marble with a nine slice border (the tree, the main panel)
--   LargeSideTabButtonTemplate           the module tabs on the right edge (:SetChecked, .Icon, :SetFillToInterior,
--                                         :SetCustomOnMouseUpHandler), the ones of the Group Finder
--
-- These names and calls are what the Group Finder window of the Forever client uses (and LFGForever, an addon, which
-- confirmed them against that client). Every builder here returns nil when its template is missing or fails, and
-- Nav.lua then draws that part itself, so a client without a template (or a changed one) still gets a working window.
-- /al chrome probe lists what the client has (Chrome.Probe).
-- ----------------------------------------------------------------------------
local ALName, ALPrivate = ...
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local GUI = AtlasLoot.GUI

-- lua
local type, pcall, pairs, ipairs, tostring, select = type, pcall, pairs, ipairs, tostring, select
local mmax, floor = math.max, math.floor

-- WoW
local CreateFrame = CreateFrame

local Chrome = {}
GUI.NavChrome = Chrome

-- The window template without a close button, like the Group Finder window of the game and LFGForever make it: the close
-- button is a frame of the host (not of the window frame) that is made after the window frame, in the corner.
local WINDOW = "PortraitFrameTemplateNoCloseButton"
local CLOSE_BUTTONS = { "UIPanelCloseButtonNoScripts", "UIPanelCloseButton" }
local INSET = "InsetFrameTemplate"
local SIDE_TAB = "LargeSideTabButtonTemplate"

-- A frame made from a template, or nil and the reason: CreateFrame raises an error for a template the client does not have.
local function Make(kind, parent, template)
	local ok, frame = pcall(CreateFrame, kind, nil, parent, template)
	if ok and type(frame) == "table" then return frame end
	return nil, tostring(frame)
end
Chrome.Make = Make

-- Calls a method the template may or may not have; false when it is missing or raised an error.
local function Call(object, method, ...)
	local func = object and object[method]
	if type(func) ~= "function" then return false end
	return (pcall(func, object, ...))
end

-- The window: a frame over the whole of `host`, behind everything else of the host, with the game's border, background,
-- title bar and portrait, and the game's close button on the top right corner (the click hides `host`). Returns an object
-- with .frame, .close (nil when the close button could not be made), :SetTitle(text), :SetPortrait(texture), :Show() and
-- :Hide(); or nil and the reason.
function Chrome.Window(host)
	local frame, err = Make("Frame", host, WINDOW)
	if not frame then return nil, err end
	local level = host:GetFrameLevel()
	local window = { frame = frame }
	local ok, problem = pcall(function()
		-- Under every child of the host (they are one level above the host) and under the host's own pictures: the host
		-- draws nothing in this look. A frame is not given a level below 0.
		frame:SetAllPoints(host)
		frame:SetFrameLevel(mmax(level - 1, 0))
		-- the frame must not take the mouse from the host (it moves the window)
		Call(frame, "EnableMouse", false)
		-- the close button, as LFGForever makes it: on the host, made after the window frame, on the top right corner, at the
		-- level a new frame of the host has; a plain click hides the host (UIPanelCloseButton would hide it as a UI panel)
		for _, template in ipairs(CLOSE_BUTTONS) do
			local close = Make("Button", host, template)
			if close then
				close:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
				close:SetScript("OnClick", function() host:Hide() end)
				window.close = close
				break
			end
		end
	end)
	if not ok then
		frame:Hide()
		if window.close then window.close:Hide() end
		return nil, tostring(problem)
	end

	function window:SetTitle(text)
		text = text or ""
		if Call(frame, "SetTitle", text) then return end
		local title = frame.TitleContainer and frame.TitleContainer.TitleText or frame.TitleText
		if title and title.SetText then title:SetText(text) end
	end

	-- the round portrait in the top left corner shows `texture` (a file path or an id), cropped and masked by the game
	function window:SetPortrait(texture)
		if Call(frame, "SetPortraitToAsset", texture) then return end
		local portrait = frame.PortraitContainer and frame.PortraitContainer.portrait or frame.portrait
		if portrait and portrait.SetTexture then portrait:SetTexture(texture) end
	end

	function window:Show()
		frame:Show()
		if self.close then self.close:Show() end
	end

	function window:Hide()
		frame:Hide()
		if self.close then self.close:Hide() end
	end

	return window
end

-- An inner panel filling `anchor` (a frame), as a child of it. `level` is the frame level of the panel: above the window
-- frame, below what the panel holds. Returns the panel, or nil and the reason.
function Chrome.Inset(anchor, level)
	local inset, err = Make("Frame", anchor, INSET)
	if not inset then return nil, err end
	local ok, problem = pcall(function()
		inset:SetAllPoints(anchor)
		inset:SetFrameLevel(mmax(level or anchor:GetFrameLevel(), 0))
		Call(inset, "EnableMouse", false)
	end)
	if not ok then
		inset:Hide()
		return nil, tostring(problem)
	end
	return inset
end

-- A tab for the right edge of the window, as a child of `parent`: .Icon is its picture. Returns the tab, or nil and the
-- reason (a client whose tab has no icon, or no way to check it, is not used).
function Chrome.SideTab(parent)
	local tab, err = Make("Frame", parent, SIDE_TAB)
	if not tab then return nil, err end
	local reason
	if not tab.Icon then
		reason = "the tab has no Icon"
	elseif type(tab.SetChecked) ~= "function" or type(tab.SetCustomOnMouseUpHandler) ~= "function" then
		reason = "the tab cannot be checked or clicked"
	else
		local ok, problem = pcall(function()
			Call(tab, "SetFillToInterior", true)
			tab.Icon:SetSize(30, 30)
		end)
		if not ok then reason = tostring(problem) end
	end
	if reason then
		tab:Hide()
		return nil, reason
	end
	return tab
end

-- ----------------------------------------------------------------------------
-- What the client has: /al chrome probe
-- ----------------------------------------------------------------------------
-- The templates the chrome uses and a few that could replace or extend them. A probe frame is made once and kept (a frame
-- cannot be freed), hidden.
local PROBES = {
	{ WINDOW, "Frame" }, { "PortraitFrameTemplate", "Frame" }, { "ButtonFrameTemplate", "Frame" },
	{ "ButtonFrameTemplateNoPortrait", "Frame" }, { "DefaultPanelTemplate", "Frame" }, { "DefaultPanelFlatTemplate", "Frame" },
	{ "BasicFrameTemplate", "Frame" }, { "BasicFrameTemplateWithInset", "Frame" },
	{ INSET, "Frame" }, { SIDE_TAB, "Frame" }, { "SideTabButtonTemplate", "Frame" },
	{ "UIPanelCloseButtonNoScripts", "Button" }, { "UIPanelCloseButton", "Button" }, { "PanelTabButtonTemplate", "Button" },
	{ "PanelDragBarTemplate", "Button" }, { "TabSystemTemplate", "Frame" },
}
-- the parts a window or tab template is expected to hold
local PARTS = { "NineSlice", "Bg", "TitleContainer", "PortraitContainer", "Inset", "CloseButton", "Icon", "TopTileStreaks" }
local METHODS = { "SetTitle", "SetPortraitToAsset", "SetPortraitAtlasRaw", "GetPortrait", "SetChecked", "SetFillToInterior", "SetCustomOnMouseUpHandler" }

local probed = {}

function Chrome.Probe(out)
	out("Window frames of the client (Chrome.Probe):")
	for _, entry in ipairs(PROBES) do
		local name, kind = entry[1], entry[2]
		local frame = probed[name]
		local err
		if frame == nil then
			frame, err = Make(kind, _G.UIParent, name)
			probed[name] = frame or false
			if frame then frame:Hide() end
		end
		if frame then
			local parts, methods = {}, {}
			for _, part in ipairs(PARTS) do if frame[part] then parts[#parts + 1] = part end end
			for _, method in ipairs(METHODS) do if type(frame[method]) == "function" then methods[#methods + 1] = method end end
			out(("  %s: yes, %s x %s, parts: %s, methods: %s"):format(name, tostring(floor((frame:GetWidth() or 0) + 0.5)), tostring(floor((frame:GetHeight() or 0) + 0.5)),
				#parts > 0 and table.concat(parts, " ") or "-", #methods > 0 and table.concat(methods, " ") or "-"))
		else
			out(("  %s: no%s"):format(name, err and (" (" .. err:sub(1, 80) .. ")") or ""))
		end
	end
	local layouts = _G.NineSliceLayouts
	local names = {}
	if type(layouts) == "table" then
		for key in pairs(layouts) do names[#names + 1] = tostring(key) end
		table.sort(names)
	end
	out(("  NineSliceUtil: %s, NineSliceLayouts: %s"):format(_G.NineSliceUtil and "yes" or "no",
		#names > 0 and (#names .. " layouts: " .. table.concat(names, " ")) or "no"))
	out(("  Chrome in use: %s"):format(Chrome.state and (Chrome.state.kind .. (Chrome.state.reason and (" (" .. Chrome.state.reason .. ")") or "")) or "not built yet"))
end

-- ----------------------------------------------------------------------------
-- Where the frames are: /al chrome debug
-- ----------------------------------------------------------------------------
-- Lists the frames of the window that lie over three spots of its title bar (the corner and where the info button and the
-- game logo are), with their level and strata, and what the close button and the window frame report. For finding what covers a button.
local function Safe(object, method, ...)
	local func = object and object[method]
	if type(func) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(func, object, ...)
	if ok then return a, b, c, d end
	return nil
end

local function Key(parent, child)
	if type(parent) ~= "table" then return "?" end
	for key, value in pairs(parent) do
		if value == child and type(key) == "string" then return key end
	end
	return Safe(child, "GetName") or "-"
end

local function Describe(frame)
	local width, height = Safe(frame, "GetWidth"), Safe(frame, "GetHeight")
	return ("level %s strata %s %s alpha %s size %sx%s"):format(tostring(Safe(frame, "GetFrameLevel")), tostring(Safe(frame, "GetFrameStrata")),
		Safe(frame, "IsShown") and "shown" or "hidden", tostring(Safe(frame, "GetAlpha")),
		tostring(width and floor(width + 0.5)), tostring(height and floor(height + 0.5)))
end

function Chrome.Debug(out, host, window)
	if not host then out("The window is not built.") return end
	out("Window frame debug (Chrome.Debug):")
	out("  host: " .. Describe(host))
	if window then
		out("  window frame: " .. Describe(window.frame))
		out("  close button: " .. (window.close and (Describe(window.close) .. ", visible " .. tostring(Safe(window.close, "IsVisible"))) or "none"))
	end
	local right, top = Safe(host, "GetRight"), Safe(host, "GetTop")
	if not right or not top then out("  (the window has no position yet)") return end
	local lines = 0
	local x, y
	local function Walk(parent, path, depth)
		local children = { Safe(parent, "GetChildren") }
		for _, child in ipairs(children) do
			local left, bottom, r, t = Safe(child, "GetLeft"), Safe(child, "GetBottom"), Safe(child, "GetRight"), Safe(child, "GetTop")
			local name = path .. "/" .. Key(parent, child)
			if left and bottom and r and t and left <= x and x <= r and bottom <= y and y <= t and Safe(child, "IsShown") then
				lines = lines + 1
				if lines <= 40 then out(("  over the corner: %s - %s"):format(name, Describe(child))) end
			end
			if depth < 3 then Walk(child, name, depth + 1) end
		end
	end
	-- three spots in the title bar: the corner (the close button), and where the info button and the game logo are
	for _, from in ipairs({ 14, 80, 150 }) do
		x, y, lines = right - from, top - 10, 0
		out(("  at %d pixels from the right edge, 10 from the top:"):format(from))
		Walk(host, "host", 1)
		out(("  %d frames over this spot"):format(lines))
	end
end
