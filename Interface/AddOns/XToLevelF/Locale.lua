local addonName, addonTable = ...
local ns = addonTable or {}

XToLevel = XToLevel or {}
XToLevelF = XToLevel
XToLevel._ns = ns
if _G then _G.XToLevelF = XToLevel end

local defaultSupported = { 
	enUS = true,
	frFR = true,
	deDE = true,
	esES = true,
	esMX = true,
	ruRU = true,
	koKR = true,
	zhCN = true,
	zhTW = true,
	ptBR = true,
	dkDK = true,
}

ns.LOCALE_SUPPORTED = defaultSupported
XToLevel.LOCALE_SUPPORTED = defaultSupported
if _G and _G.LOCALE_SUPPORTED == nil then
	_G.LOCALE_SUPPORTED = defaultSupported
end

ns.LOCALE = ns.LOCALE or {}
XToLevel.LOCALE = ns.LOCALE
if _G and _G.LOCALE == nil then
	_G.LOCALE = ns.LOCALE
end

ns.L = ns.L or {}
XToLevel.L = ns.L

local function RefreshSupportedLocales()
    local locTable = (ns and ns.LOCALE) or (XToLevel and XToLevel.LOCALE) or _G.LOCALE
    local currentSupported = (ns and ns.LOCALE_SUPPORTED) or (XToLevel and XToLevel.LOCALE_SUPPORTED) or _G.LOCALE_SUPPORTED or defaultSupported
    if type(locTable) ~= "table" then return currentSupported end

    local derived = {}
    for name in pairs(locTable) do
        if type(name) == "string" and type(locTable[name]) == "table" then
            derived[name] = true
        end
    end

    
    if next(derived) == nil then
        return currentSupported
    end

    if ns then ns.LOCALE_SUPPORTED = derived end
    if XToLevel then XToLevel.LOCALE_SUPPORTED = derived end
    if _G then _G.LOCALE_SUPPORTED = derived end
    return derived
end

ns.RefreshSupportedLocales = RefreshSupportedLocales
XToLevel.RefreshSupportedLocales = RefreshSupportedLocales
if _G and _G.RefreshSupportedLocales == nil then
    _G.RefreshSupportedLocales = RefreshSupportedLocales
end