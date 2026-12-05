local addonName, ns = ...
ns = ns or {}

XToLevel = XToLevel or {}
XToLevelF = XToLevel
XToLevel._ns = ns
if _G then _G.XToLevelF = XToLevel end

local Compat = {}
ns.Compat = Compat
XToLevel.Compat = Compat

ns.console = ns.console or {
    log = function(_, message)
        if XToLevel and XToLevel.Messages and XToLevel.Messages.Debug then
            XToLevel.Messages:Debug(message)
        end
    end,
}
XToLevel.console = ns.console

function Compat.Wipe(t)
    if type(t) ~= "table" then return t end
    if _G.wipe then
        return _G.wipe(t)
    elseif table.wipe then
        return table.wipe(t)
    end
    for k in pairs(t) do
        t[k] = nil
    end
    return t
end

function Compat.IsSecret(value)
    if value == nil then
        return false
    end
    if canaccessvalue then
        local ok, accessible = pcall(canaccessvalue, value)
        if ok then
            return not accessible
        end
    end
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, value)
        if ok and secret then
            return true
        end
    end
    if issecrettable and type(value) == "table" then
        local ok, secretTable = pcall(issecrettable, value)
        if ok and secretTable then
            return true
        end
    end
    return false
end

function Compat.IsValidPositiveNumber(val)
    if val == nil or type(val) ~= "number" then return false end
    if Compat.IsSecret(val) then return false end
    if val ~= val or val == math.huge or val == -math.huge then return false end
    return val > 0
end

function Compat.SafeBool(func, ...)
    if type(func) ~= "function" then return false end
    local ok, res = pcall(func, ...)
    if ok and not Compat.IsSecret(res) and (res == true or res == 1) then
        return true
    end
    return false
end

function Compat.SafeString(func, ...)
    if type(func) ~= "function" then return nil end
    local ok, res = pcall(func, ...)
    if ok and not Compat.IsSecret(res) and type(res) == "string" and res ~= "" then
        return res
    end
    return nil
end

function Compat.SafeNumber(func, ...)
    if type(func) ~= "function" then return nil end
    local ok, res = pcall(func, ...)
    if ok and not Compat.IsSecret(res) and type(res) == "number" and res == res then
        return res
    end
    return nil
end

function Compat.GetAddOnMetadata(name, field)
    local fn = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    if type(fn) ~= "function" then return nil end
    local ok, res = pcall(fn, name or addonName or "XToLevelF", field)
    if ok and not Compat.IsSecret(res) then
        return res
    end
    return nil
end

function Compat.GetItemCount(item)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if type(fn) ~= "function" then return 0 end
    local ok, count = pcall(fn, item)
    if ok and not Compat.IsSecret(count) and type(count) == "number" then
        return count
    end
    return 0
end

function Compat.GetItemCooldown(itemID)
    local fn = (C_Container and C_Container.GetItemCooldown)
        or (C_Item and C_Item.GetItemCooldown)
        or GetItemCooldown
    if type(fn) ~= "function" then return 0, 0, 0 end
    local ok, start, dur, enable = pcall(fn, itemID)
    if ok and not Compat.IsSecret(start) and not Compat.IsSecret(dur) then
        return start or 0, dur or 0, enable or 0
    end
    return 0, 0, 0
end

function Compat.GetItemInfo(item)
    local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if type(fn) ~= "function" then return nil end
    return fn(item)
end

function Compat.GetItemQualityByID(itemID)
    if not itemID or Compat.IsSecret(itemID) then return nil end
    if C_Item and C_Item.GetItemQualityByID then
        local ok, q = pcall(C_Item.GetItemQualityByID, itemID)
        if ok and not Compat.IsSecret(q) then return q end
    end
    local _, _, q = Compat.GetItemInfo(itemID)
    if not Compat.IsSecret(q) then return q end
    return nil
end

function Compat.GetSpellName(spellID)
    if not spellID or Compat.IsSecret(spellID) then return nil end
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok and not Compat.IsSecret(name) then return name end
    elseif GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and not Compat.IsSecret(name) then return name end
    end
    return nil
end

function Compat.OpenSettingsCategory(categoryID, fallbackFrame)
    if Settings and Settings.OpenToCategory then
        local id = categoryID or (fallbackFrame and (fallbackFrame.categoryID or fallbackFrame.ID or fallbackFrame.name)) or fallbackFrame
        local ok = pcall(Settings.OpenToCategory, id)
        if ok then return true end
    end
    if InterfaceOptionsFrame_OpenToCategory and fallbackFrame then
        local ok = pcall(InterfaceOptionsFrame_OpenToCategory, fallbackFrame)
        if ok then return true end
    end
    return false
end
