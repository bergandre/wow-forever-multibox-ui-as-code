
LOCALE_CLIENT = GetLocale()

LOCALE_SUPPORTED = { 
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
};

LOCALE_DISPLAY = { 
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
};

LOCALE = { }

L = { }

function RefreshSupportedLocales()
    if type(LOCALE) ~= "table" then return LOCALE_SUPPORTED end

    local derived, derivedDisplay = {}, {}
    for name in pairs(LOCALE) do
        if type(name) == "string" and type(LOCALE[name]) == "table" then
            derived[name] = true
            derivedDisplay[name] = true
        end
    end

    
    if next(derived) == nil then
        return LOCALE_SUPPORTED
    end

    LOCALE_SUPPORTED = derived
    LOCALE_DISPLAY = derivedDisplay
    return LOCALE_SUPPORTED
end