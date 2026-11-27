-- PawnJunk: sell green weapons/armor that Pawn rates as neither an upgrade nor a best item (soulbound
-- always; BoE only when TSM says the AH isn't worth it), and outgrown plain food (only restores
-- health/mana; buff food is kept).
-- Blue and better is never touched. Auto-sells at vendors by default; "/pawnjunk auto" toggles list-only mode.
local ADDON = ...
local MAX_PER_VISIT = 12 -- the buyback tab holds 12 items, so every sale stays undoable
local QUALITY = 2 -- green
local WEAPON, ARMOR = 2, 4 -- item class IDs
local ONE_HAND = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true,
	INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }
-- Pawn returns nothing for these without scoring them, which would look like "not an upgrade"
local UNSCORED = { INVTYPE_TRINKET = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_BAG = true,
	INVTYPE_QUIVER = true, INVTYPE_AMMO = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true }

local Container = C_Container
local function say(msg) print("|cff33ff99PawnJunk|r: " .. msg) end

-- Pawn must be able to score at all: initialized and a visible scale.
local function PawnReady()
	if not (PawnIsReady and PawnIsReady()) then return false, "Pawn is not initialized yet" end -- the flag itself is local to Pawn.lua
	for name in pairs(PawnCommon and PawnCommon.Scales or {}) do
		if PawnIsScaleVisible(name) then return true end
	end
	return false, "no visible Pawn scale"
end

-- Pawn returns nothing (looks like "not an upgrade") when an item in the compared slot isn't
-- cached yet - same per-slot check as Pawn. Shirts/tabards never have data, so only these slots.
local function SlotsLoaded(equipLoc)
	local s1, s2 = PawnGetSlotsForItemType(equipLoc)
	for _, slot in ipairs({ s1, s2, INVSLOT_MAINHAND }) do
		local link = GetInventoryItemLink("player", slot)
		if link and not PawnGetItemData(link) then return false end
	end
	return true
end

-- BoE gear goes to the AH unless it isn't worth it: same rule as tsm-mail-mats.py's vendor ops
-- (vendor >= 80% of market, or region sale rate < 30%; no AH data = market 0). 2c = sell, 1c = keep:
-- 0 would read as an invalid price.
local AH_NOT_WORTH = "ifgte(vendorsell, 0.8 * first(dbmarket, dbregionmarketavg, 0c), 2c, "
	.. "iflt(first(dbregionsalerate, 1), 0.3, 2c, 1c))"
local function AhNotWorth(itemID)
	if not (TSM_API and TSM_API.GetCustomPriceValue) then return false end -- no TSM: keep BoE
	local ok, value = pcall(TSM_API.GetCustomPriceValue, AH_NOT_WORTH, "i:" .. itemID)
	return ok and value == 2
end

local function IsJunk(info)
	if not PawnReady() then return false end
	if not info or info.quality ~= QUALITY or info.hasNoValue then return false end
	local link = info.hyperlink
	local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(link)
	if classID ~= WEAPON and classID ~= ARMOR then return false end
	if not equipLoc or equipLoc == "" or UNSCORED[equipLoc] or not PawnGetSlotsForItemType(equipLoc) then return false end
	local minLevel = select(5, C_Item.GetItemInfo(link))
	if not minLevel or minLevel > UnitLevel("player") then return false end
	-- Pawn skips 1H/shields while a 2H is equipped and the reverse: unscored, so keep them
	local main = GetInventoryItemLink("player", INVSLOT_MAINHAND)
	local mainLoc = main and select(4, C_Item.GetItemInfoInstant(main))
	if mainLoc == "INVTYPE_2HWEAPON" and ONE_HAND[equipLoc] then return false end
	if mainLoc and mainLoc ~= "INVTYPE_2HWEAPON" and equipLoc == "INVTYPE_2HWEAPON" then return false end
	if not SlotsLoaded(equipLoc) then return false end
	local item = PawnGetItemData(link)
	if not item then return false end
	local upgrade, ilvlUp, best, secondBest = PawnIsItemAnUpgrade(item)
	if upgrade or ilvlUp or best or secondBest then return false end
	return info.isBound or AhNotWorth(info.itemID)
end

-- Plain food: food/drink whose only effect is restoring health/mana. Anything else in the "Use:"
-- text (Well Fed, XP, stats...) is buff food and kept. Sold only when outgrown.
local CONSUMABLE, FOOD_DRINK = 0, 5 -- Enum.ItemClass.Consumable, Enum.ItemConsumableSubclass.Fooddrink
local FOOD_GAP = 10 -- sell plain food whose required level is this far below yours

local scanTip
local function TooltipLines(bag, slot)
	local lines = {}
	if C_TooltipInfo and C_TooltipInfo.GetBagItem then
		local data = C_TooltipInfo.GetBagItem(bag, slot)
		for _, l in ipairs(data and data.lines or {}) do lines[#lines + 1] = l.leftText or "" end
		return lines
	end
	scanTip = scanTip or CreateFrame("GameTooltip", "PawnJunkScanTip", nil, "GameTooltipTemplate")
	scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
	scanTip:SetBagItem(bag, slot)
	for i = 1, scanTip:NumLines() do lines[#lines + 1] = _G["PawnJunkScanTipTextLeft" .. i]:GetText() or "" end
	return lines
end

local function InKeptTsmGroup(itemID)
	local path = TSM_API and TSM_API.GetGroupPathByItem and TSM_API.GetGroupPathByItem("i:" .. itemID)
	return path and (path:find("^Prof Mats") or path:find("^Keep")) and true or false
end

local function IsPlainFood(info, bag, slot)
	if not info or info.hasNoValue or (info.quality or 0) > 1 then return false end
	local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(info.itemID)
	if classID ~= CONSUMABLE or subClassID ~= FOOD_DRINK then return false end
	local name = info.hyperlink and info.hyperlink:match("%[(.-)%]") or ""
	if name:find("^Raw ") or InKeptTsmGroup(info.itemID) then return false end -- cooking mats
	local minLevel = select(5, C_Item.GetItemInfo(info.hyperlink)) or 0
	if minLevel > UnitLevel("player") - FOOD_GAP then return false end
	local use
	for _, text in ipairs(TooltipLines(bag, slot)) do
		if text:find("Crafting Reagent") then return false end
		if text:find("^Use:") then
			if use then return false end -- two effects: not plain
			use = text
		end
	end
	if not use then return false end
	local rest = use:gsub("^Use:%s*", "")
		:gsub("Restores [%d%.,]+ health and [%d%.,]+ mana over [%d%.,]+ sec%.%s*", "")
		:gsub("Restores [%d%.,]+ %a+ over [%d%.,]+ sec%.%s*", "")
		:gsub("Must remain seated while %a+%.%s*", "")
	return strtrim(rest) == ""
end

local function FindJunk()
	local found = {}
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, Container.GetContainerNumSlots(bag) do
			local info = Container.GetContainerItemInfo(bag, slot)
			if info and not info.isLocked and (IsJunk(info) or IsPlainFood(info, bag, slot)) then
				found[#found + 1] = { bag = bag, slot = slot, link = info.hyperlink }
			end
		end
	end
	return found
end

local merchantOpen = false

local function List()
	local ok, why = PawnReady()
	if not ok then say(why .. " - gear skipped, food only") end
	local junk = FindJunk()
	if #junk == 0 then say("nothing to sell") return end
	for _, j in ipairs(junk) do say("junk: " .. j.link) end
	say(#junk .. " item(s); /pawnjunk sell at a vendor sells up to " .. MAX_PER_VISIT)
end

local function Sell()
	if not merchantOpen then say("open a vendor first") return end
	local junk = FindJunk()
	for i = 1, math.min(#junk, MAX_PER_VISIT) do
		local j = junk[i]
		C_Timer.After(0.2 * i, function() -- spaced out so the server keeps up
			local info = merchantOpen and Container.GetContainerItemInfo(j.bag, j.slot)
			if info and info.hyperlink == j.link then
				Container.UseContainerItem(j.bag, j.slot)
				say("sold " .. j.link)
			end
		end)
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" and arg == ADDON then
		PawnJunkDB = PawnJunkDB or { auto = true }
	elseif event == "MERCHANT_SHOW" then
		merchantOpen = true
		if PawnJunkDB.auto then Sell() else List() end
	elseif event == "MERCHANT_CLOSED" then
		merchantOpen = false
	end
end)

SLASH_PAWNJUNK1 = "/pawnjunk"
SlashCmdList.PAWNJUNK = function(msg)
	msg = strtrim(msg or ""):lower()
	if msg == "sell" then Sell()
	elseif msg == "auto" then
		PawnJunkDB.auto = not PawnJunkDB.auto
		say("auto-sell at vendors " .. (PawnJunkDB.auto and "ON" or "OFF (list only)"))
	else
		List()
		say("commands: /pawnjunk (list), /pawnjunk sell, /pawnjunk auto (toggle, now "
			.. (PawnJunkDB.auto and "ON" or "OFF") .. ")")
	end
end
