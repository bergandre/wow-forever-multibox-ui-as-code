local ALName, ALPrivate = ...

local _G = _G
local AtlasLoot = _G.AtlasLoot
local Compat = AtlasLoot.Compat
local Tooltip = {}
AtlasLoot.Tooltip = Tooltip
local AL = AtlasLoot.Locales

-- lua
local pairs = _G.pairs
local type = _G.type

-- WoW
local UnitGUID = _G.UnitGUID

local STANDART_TOOLTIP = "AtlasLootTooltip"
local COLOR = "|cFF00ccff%s|r"
local GOLD, SILVER, COPPER = "|T"..ALPrivate.COIN_TEXTURE.GOLD.texture..":0|t "..COLOR, "|T"..ALPrivate.COIN_TEXTURE.SILVER.texture..":0|t "..COLOR, "|T"..ALPrivate.COIN_TEXTURE.COPPER.texture..":0|t "..COLOR

local AtlasLootTooltip = CreateFrame("GameTooltip", "AtlasLootTooltip", UIParent, "GameTooltipTemplate")
AtlasLootTooltip:Hide()
AtlasLootTooltip.shoppingTooltips = {ShoppingTooltip1, ShoppingTooltip2}

local TooltipList = {
	"GameTooltip",
	"AtlasLootTooltip",
}


function Tooltip.GetTooltip()
	return AtlasLoot.db.Tooltip.useGameTooltip and _G["GameTooltip"] or ( _G[AtlasLoot.db.Tooltip.tooltip or STANDART_TOOLTIP] or AtlasLootTooltip )
end

-- tooltip:GetItem() as the hooks use it: returns name, link. Not every tooltip
-- has the method on the newer clients (ShoppingTooltip1 on Forever has none), so
-- the item is read from the tooltip's data then, as "item:<id>". Returns nothing
-- when there is no item or the game hides it (secret value).
-- The loot window knows which item a row shows: it tells the tooltip before it
-- sets the item (Tooltip:SetItemOverride), and GetItem answers with it while the
-- tooltip is still owned by that row. A recipe tooltip names the item it makes
-- as well, which the game's own data can mix up with the recipe.
function Tooltip:SetItemOverride(tooltip, owner, itemID)
	if tooltip then
		tooltip.__alItemOwner = owner
		tooltip.__alItemID = itemID
	end
end

-- For /al sources trace: what the tooltip says about its item, in a line of text
function Tooltip.Describe(tooltip)
	local parts = {}
	if tooltip.GetItem then
		local ok, name, link = pcall(tooltip.GetItem, tooltip)
		parts[#parts + 1] = "GetItem "..tostring(ok and link or name)
	end
	if tooltip.GetPrimaryTooltipData then
		local ok, data = pcall(tooltip.GetPrimaryTooltipData, tooltip)
		if ok and type(data) == "table" then
			parts[#parts + 1] = "primary type "..tostring(data.type).." id "..tostring(data.id).." link "..tostring(data.hyperlink)
		else
			parts[#parts + 1] = "primary "..tostring(ok and data or "error")
		end
	end
	parts[#parts + 1] = "override "..tostring(tooltip.__alItemID)
	return table.concat(parts, "; ")
end

function Tooltip.GetItem(tooltip)
	local overrideOwner = tooltip.__alItemOwner
	if overrideOwner and tooltip.__alItemID and tooltip.GetOwner and tooltip:GetOwner() == overrideOwner then
		return nil, "item:"..tooltip.__alItemID
	end
	-- A tooltip with the item script (Classic, TBC, Wrath) is read as before. On the
	-- modern tooltip system GetItem() gives the last item link of the tooltip, and a
	-- recipe tooltip ends with the item it makes (Plans: Protector's Gloves gave
	-- Protector's Gloves), so the item the tooltip was opened for is read from its
	-- primary data.
	if not (tooltip.HasScript and tooltip:HasScript("OnTooltipSetItem")) and tooltip.GetPrimaryTooltipData then
		local ok, data = pcall(tooltip.GetPrimaryTooltipData, tooltip)
		if ok and type(data) == "table" then
			local itemType = _G.Enum and _G.Enum.TooltipDataType and _G.Enum.TooltipDataType.Item
			if itemType and data.type ~= itemType then return end -- a spell, a unit ...
			local link, id = data.hyperlink, data.id
			if link and not Compat.issecretvalue(link) then
				return nil, link
			elseif id and not Compat.issecretvalue(id) then
				return nil, "item:"..id
			end
		end
	end
	if tooltip.GetItem then
		local name, link = tooltip:GetItem()
		-- SetItemByID can leave GetItem empty on the newer clients: read the data then
		if link then return name, link end
	end
	local getData = tooltip.GetPrimaryTooltipData or tooltip.GetTooltipData
	local ok, data = false, nil
	if getData then ok, data = pcall(getData, tooltip) end
	if not ok or type(data) ~= "table" then return end
	local link, id = data.hyperlink, data.id
	if link and not Compat.issecretvalue(link) then
		return nil, link
	elseif id and not Compat.issecretvalue(id) then
		return nil, "item:"..id
	end
end

function Tooltip:AddTooltipSource(src)
	TooltipList[#TooltipList+1] = src
end

-- Hook
local HookInitDone = false
local HookTooltipList = {
    "AtlasLootTooltip",
    "GameTooltip",
    "ItemRefTooltip",
    "ShoppingTooltip1",
    "ShoppingTooltip2"
}
local HookedTooltipRegister = {}
local FunctionRegister = {}

-- Newer clients (World of Warcraft: Forever has the modern tooltip system) have
-- no "OnTooltipSetItem" script on their tooltips any more; the game hands an
-- item to TooltipDataProcessor post calls instead. For a tooltip without the
-- script the functions registered for "OnTooltipSetItem" are run from such a
-- post call, with the tooltip as the only argument, as the script would.
-- A tooltip that still has the script is never in the table, so a function is
-- never run twice for one item.
--
-- The post call is not trusted alone: the loot window's own tooltip
-- (AtlasLootTooltip) did not get the lines from it, so Tooltip:RunItemHooks lets
-- the code that fills a tooltip run the functions itself. Whichever comes first
-- runs them; the explicit call finds the post call's mark and skips. The post
-- call itself never skips, so a tooltip that the game rebuilds gets its lines
-- again. The mark is also removed when the tooltip is cleared
-- ("OnTooltipCleared"); a tooltip without that script is not marked and so runs
-- them each time.
local PostCallTooltips = {}
local PostCallRegistered = false
local DONE_MARK = "__atlaslootItemHooksDone"

-- /al sources trace: says in the chat each time the item functions are run
Tooltip.trace = false
local function Trace(...)
	if Tooltip.trace then AtlasLoot:Print("trace: "..strjoin(" ", tostringall(...))) end
end

local function RunItemHooks(tooltip)
	local funcs = FunctionRegister["OnTooltipSetItem"]
	if not funcs then return end
	for func, state in pairs(funcs) do
		if state then
			local ok, err = pcall(func, tooltip)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
end

-- The game's post call runs the functions every time it fills the tooltip, also
-- when it fills it again (an item whose data arrives later rebuilds the tooltip
-- and drops the lines the functions added). It marks the tooltip, so that the
-- explicit call below, made right after the code that set the item, does not add
-- the lines a second time.
local function OnItemPostCall(tooltip)
	local mode = PostCallTooltips[tooltip]
	Trace("post call", tooltip.GetName and tooltip:GetName() or "?", "registered", mode)
	if mode then
		if mode == "mark" then tooltip[DONE_MARK] = true end
		RunItemHooks(tooltip)
	end
end

-- For the code that fills a tooltip with an item: runs the "OnTooltipSetItem"
-- functions if the game's post call did not. Safe to call after every
-- SetHyperlink/SetItemByID; call Tooltip:ResetItemHooks before setting the item.
function Tooltip:RunItemHooks(tooltip)
	Trace("explicit call", tooltip and tooltip.GetName and tooltip:GetName() or "?", "registered", tooltip and PostCallTooltips[tooltip], "mark", tooltip and tooltip[DONE_MARK])
	if tooltip and PostCallTooltips[tooltip] then
		if tooltip[DONE_MARK] then
			tooltip[DONE_MARK] = nil
			return
		end
		RunItemHooks(tooltip)
	end
end

-- forget that the post call ran for this tooltip (a new item is about to be set)
function Tooltip:ResetItemHooks(tooltip)
	if tooltip then tooltip[DONE_MARK] = nil end
end

-- For /al sources: how the item hooks reach a tooltip. Returns "script" when the
-- tooltip has the OnTooltipSetItem script, otherwise whether it is in the post
-- call table (false, true or "mark") and whether the post call is registered.
function Tooltip:GetItemHookState(tooltip)
	if not tooltip then return end
	if tooltip.HasScript and tooltip:HasScript("OnTooltipSetItem") then return "script" end
	return PostCallTooltips[tooltip] or false, PostCallRegistered
end

local function RegisterItemPostCall()
	if PostCallRegistered then return end
	local processor = _G.TooltipDataProcessor
	local itemType = _G.Enum and _G.Enum.TooltipDataType and _G.Enum.TooltipDataType.Item
	if not processor or not processor.AddTooltipPostCall or not itemType then return end
	processor.AddTooltipPostCall(itemType, OnItemPostCall)
	PostCallRegistered = true
end

local function AddPostCallTooltip(tooltip)
	if PostCallTooltips[tooltip] then return end
	local mode = true
	if tooltip.HookScript and tooltip:HasScript("OnTooltipCleared")
		and pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", function(self) self[DONE_MARK] = nil end) then
		mode = "mark"
	end
	PostCallTooltips[tooltip] = mode
end

local function RefreshHooks()
	for i = 1, #HookTooltipList do
		local tt = HookTooltipList[i]
		if not HookedTooltipRegister[tt] then
			HookedTooltipRegister[tt] = {}
		end
		local register = HookedTooltipRegister[tt]
		if FunctionRegister["OnTooltipSetItem"] then
			local hookTT = type(tt) == "string" and _G[tt] or tt
			if type(hookTT) == "table" and hookTT.HasScript and not hookTT:HasScript("OnTooltipSetItem") then
				RegisterItemPostCall()
				if PostCallRegistered then
					AddPostCallTooltip(hookTT)
				end
			end
		end
		for script, scriptFunc in pairs(FunctionRegister) do
			if not register[script] then
				register[script] = {}
			end
			for func, state in pairs(scriptFunc) do
				if state and not register[script][func] then
					local hookTT = type(tt) == "string" and _G[tt] or tt
					if hookTT.HookScript and (not hookTT.HasScript or hookTT:HasScript(script)) then
						if pcall(hookTT.HookScript, hookTT, script, func) then
							register[script][func] = true
						end
					end
				end
			end
		end
	end
end

-- tt = "GameTooltip" or { "tt1", "tt2", myLocalTT }
function Tooltip:AddTooltipSource(tt, notRefresh)
	if not tt then return end
	if type(tt) == "table" then
		for i = 1, #tt do
			self:AddTooltipSource(tt[i], true)
		end
		if not notRefresh then
			RefreshHooks()
		end
	else
		local count = #HookTooltipList
		for i = 1, #HookTooltipList do
			if HookTooltipList[i] == tt then return end
		end
		HookTooltipList[count + 1] = tt
		if not notRefresh then
			RefreshHooks()
		end
	end
end

function Tooltip:AddHookFunction(script, func)
	if type(func) ~= "function" or not script then return end
	if not FunctionRegister[script] then
		FunctionRegister[script] = {}
	end
	if not FunctionRegister[script][func] then
		FunctionRegister[script][func] = true
		if HookInitDone then
			RefreshHooks()
		end
	end
end

local function HookInit()
	RefreshHooks()
	HookInitDone = true
end
AtlasLoot:AddInitFunc(HookInit)

-- #############################
-- Item ToolTip adds
-- #############################
local WHITE_TEXT = "|cffffffff%s|r"
local TooltipCache = AtlasLoot.Caches:New("Tooltip.itemID") -- item link -> item id

local function OnTooltipSetItem_Hook(self)
    if self:IsForbidden() or not AtlasLoot.db.showTooltipInfoGlobal then return end
    local _, item = Tooltip.GetItem(self)
    if not item then return end
	if not TooltipCache[item] then
        TooltipCache[item] = tonumber(strmatch(item, "item:(%d+)"))
    end

    item = TooltipCache[item]

    if item then
		if AtlasLoot.db.showCompanionLearnedInfo and AtlasLoot.Data.Companion.IsCompanion(item) then
			self:AddDoubleLine(AtlasLoot.Data.Companion.GetTypeName(item), AtlasLoot.Data.Companion.GetCollectedString(item))
		end
		if AtlasLoot.db.showIDsInTT then
			self:AddDoubleLine(AL["ItemID:"], format(WHITE_TEXT, item))
		end
		if AtlasLoot.db.showItemLvlInTT then
			local itemName, itemLink, itemQuality, itemLevel = Compat.GetItemInfo(item)
			if itemLevel and itemLevel > 0 then
				self:AddDoubleLine(AL["Item level:"], format(WHITE_TEXT, itemLevel))
			end
		end
    end
end
Tooltip:AddHookFunction("OnTooltipSetItem", OnTooltipSetItem_Hook)

-- #############################
-- Own things
-- #############################
local PLAYER_GUID_REGISTER = {
}

local function AddText(self)
	if self:IsForbidden() then return end
	local name, target = self:GetUnit()
	if not target then return end
	local guid = UnitGUID(target)
	if guid and not Compat.issecretvalue(guid) and PLAYER_GUID_REGISTER[guid] then
		self:AddLine(PLAYER_GUID_REGISTER[guid])
	end
end
Tooltip:AddHookFunction("OnTooltipSetUnit", AddText)