

local _, addonTable = ...
local ns = addonTable or (XToLevel and XToLevel._ns) or {}

local HEADER = "!XTL1!"
local FORMAT_VERSION = 1

XToLevel.ImportExport = XToLevel.ImportExport or {}
local IE = XToLevel.ImportExport

local function GetL()
    return (ns and ns.L) or (XToLevel and XToLevel.L) or (_G and _G.L) or {}
end

local function DeepCopyTable(orig)
    if type(orig) ~= "table" then return orig end
    local copy = {}
    for k, v in pairs(orig) do
        if type(v) == "table" then
            copy[k] = DeepCopyTable(v)
        else
            copy[k] = v
        end
    end
    return copy
end

function IE:ParseLevelRange(str)
    local L = GetL()
    if not str or type(str) ~= "string" or string.match(str, "^%s*$") then
        return nil, L["Export Err Specify Levels"] or "Please specify level numbers between 1 and 100 (e.g. 1-20 or 5, 10)."
    end
    local levels = {}
    local count = 0
    for rawPart in string.gmatch(str, "[^,]+") do
        local part = string.gsub(rawPart, "^%s*(.-)%s*$", "%1")
        if part ~= "" then
            if string.match(part, "^%-") then
                return nil, (L["Export Err Negative Level"] and string.format(L["Export Err Negative Level"], part))
                    or string.format("Invalid negative level '%s'. Levels must be positive integers between 1 and 100.", part)
            end
            local startLvl, endLvl = string.match(part, "^(%d+)%s*-%s*(%d+)$")
            if startLvl and endLvl then
                startLvl = tonumber(startLvl)
                endLvl = tonumber(endLvl)
                if startLvl < 1 or startLvl > 100 or endLvl < 1 or endLvl > 100 then
                    return nil, (L["Export Err Range Bounds"] and string.format(L["Export Err Range Bounds"], part))
                        or string.format("Level range '%s' out of bounds. Levels must be between 1 and 100.", part)
                end
                if startLvl > endLvl then startLvl, endLvl = endLvl, startLvl end
                for l = startLvl, endLvl do
                    levels[l] = true
                    count = count + 1
                end
            else
                local singleStr = string.match(part, "^(%d+)$")
                if singleStr then
                    local single = tonumber(singleStr)
                    if single < 1 or single > 100 then
                        return nil, (L["Export Err Level Bounds"] and string.format(L["Export Err Level Bounds"], part))
                            or string.format("Level '%s' out of bounds. Levels must be between 1 and 100.", part)
                    end
                    levels[single] = true
                    count = count + 1
                else
                    return nil, (L["Export Err Invalid Range"] and string.format(L["Export Err Invalid Range"], part))
                        or string.format("Invalid level or range '%s'. Please enter numbers between 1 and 100 (e.g. 1-20 or 5, 10).", part)
                end
            end
        end
    end
    if count == 0 then
        return nil, L["Export Err No Valid Levels"] or "No valid levels specified (e.g. 1-20 or 5, 10)."
    end
    return levels, count
end

local function NormalizeLevelSelection(selectedLevels)
    local L = GetL()
    if not selectedLevels then return nil, L["Export Err No Levels Specified"] or "No levels specified" end
    if type(selectedLevels) == "string" then
        return IE:ParseLevelRange(selectedLevels)
    elseif type(selectedLevels) == "table" then
        local set = {}
        local count = 0
        for k, v in pairs(selectedLevels) do
            if type(k) == "number" and type(v) == "boolean" and v then
                if k >= 1 and k <= 100 then
                    set[k] = true
                    count = count + 1
                end
            elseif type(v) == "number" then
                if v >= 1 and v <= 100 then
                    set[v] = true
                    count = count + 1
                end
            end
        end
        if count == 0 then
            return nil, L["Export Err No Valid Selection"] or "No valid levels specified in selection"
        end
        return set, count
    end
    return nil, L["Export Err Invalid Spec"] or "Invalid level specification"
end

function IE:Serialize(payload)
    if not payload or type(payload) ~= "table" then
        return nil, "Invalid payload"
    end

    local AceSerializer = LibStub and LibStub("AceSerializer-3.0", true)
    local LibDeflate = LibStub and LibStub("LibDeflate", true)
    if not (AceSerializer and LibDeflate) then
        return nil, "Required serialization libraries missing"
    end

    local ok, serialized = pcall(AceSerializer.Serialize, AceSerializer, payload)
    if not ok or not serialized then
        return nil, "Serialization step failed"
    end

    local compressed = LibDeflate:CompressDeflate(serialized, { level = 8 })
    if not compressed then
        return nil, "Deflate compression step failed"
    end

    local encoded = LibDeflate:EncodeForPrint(compressed)
    if not encoded then
        return nil, "Base64 encoding step failed"
    end

    return encoded
end

function IE:Deserialize(str)
    local L = GetL()
    if type(str) ~= "string" or str == "" then
        return nil, L["Import Err Input Empty"] or "Empty or invalid input"
    end

    
    local trimmed = string.match(str, "^%s*(.-)%s*$")
    if not trimmed or trimmed == "" then return nil, L["Import Err Input Empty"] or "Empty input string" end

    local body = string.match(trimmed, "^!XTL1!(.+)$")
    if not body then
        return nil, L["Import Err Missing Header"] or "Invalid format or missing header"
    end

    
    body = string.gsub(body, "%s+", "")
    if body == "" then
        return nil, L["Import Err Decode Base64"] or "Base64 decode failed"
    end

    local AceSerializer = LibStub and LibStub("AceSerializer-3.0", true)
    local LibDeflate = LibStub and LibStub("LibDeflate", true)
    if not (AceSerializer and LibDeflate) then
        return nil, "Required deserialization libraries missing"
    end

    local bytes = LibDeflate:DecodeForPrint(body)
    if not bytes then
        return nil, L["Import Err Decode Base64"] or "Base64 decode failed"
    end

    local uncompressed = LibDeflate:DecompressDeflate(bytes)
    if not uncompressed then
        return nil, L["Import Err Decompress"] or "Decompression failed"
    end

    local ok, payload = AceSerializer:Deserialize(uncompressed)
    if not ok or type(payload) ~= "table" then
        return nil, L["Import Err Deserialize"] or "Deserialization step failed"
    end

    return payload
end

local function BuildExportLevels(levelHistory, levelFilter)
    if type(levelHistory) ~= "table" then return {}, 0 end
    local exported = {}
    local count = 0

    for lvl, rec in pairs(levelHistory) do
        if type(lvl) == "number" and type(rec) == "table" then
            if (levelFilter == nil) or (levelFilter and levelFilter[lvl]) then
                local recCopy = DeepCopyTable(rec)

                
                
                if rec.isCompressed and rec.dataCompressed and XToLevel.Lib and XToLevel.Lib.DecompressLevelPayload then
                    local events, snapshots = XToLevel.Lib:DecompressLevelPayload(rec.dataCompressed)
                    recCopy.events = events or {}
                    recCopy.snapshots = snapshots or {}
                    recCopy.isCompressed = false
                    recCopy.dataCompressed = nil
                elseif recCopy.events and type(recCopy.events) == "table" and XToLevel.Lib and XToLevel.Lib.ResolveString then
                    
                    for _, ev in ipairs(recCopy.events) do
                        if type(ev) == "table" then
                            if ev.nameId and not ev.name then
                                ev.name = XToLevel.Lib:ResolveString(ev.nameId)
                            end
                            if ev.typeId and not ev.type then
                                ev.type = XToLevel.Lib:ResolveString(ev.typeId)
                            end
                        end
                    end
                end

                recCopy.source = rec.source or "XToLevelF"
                exported[lvl] = recCopy
                count = count + 1
            end
        end
    end

    return exported, count
end

function IE:BuildExportPayload(scope, targetCharKey, selectedLevels)
    scope = scope or "ALL"
    local sv = _G["XToLevelFDB"]
    local svChar = (sv and sv.char) or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or {}

    local currentKey = XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char
    local characters = {}
    local totalChars = 0
    local totalLevels = 0

    local levelFilter = nil
    if scope == "LEVELS" then
        local filter, err = NormalizeLevelSelection(selectedLevels)
        if not filter then
            local L = GetL()
            return nil, err or L["Export Err Specify Levels"] or "Please specify valid levels to export (e.g. 1-20 or 5, 10)"
        end
        levelFilter = filter
    end

    local function ProcessCharacter(cKey, cEntry)
        if type(cEntry) ~= "table" then return end

        
        local lh = (cEntry.data and cEntry.data.levelHistory) or {}
        if currentKey and cKey == currentKey and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
            local liveLH = XToLevel.db.char.data.levelHistory
            local combined = {}
            for l, r in pairs(lh) do combined[l] = r end
            for l, r in pairs(liveLH) do combined[l] = r end
            lh = combined
        end

        local exportedLevels, lCount = BuildExportLevels(lh, levelFilter)
        if lCount > 0 or scope ~= "LEVELS" then
            local charExport = {
                info = DeepCopyTable(cEntry.info or {}),
                data = {
                    levelHistory = exportedLevels,
                },
            }

            
            if scope ~= "LEVELS" and type(cEntry.data) == "table" then
                if cEntry.data.killList then charExport.data.killList = DeepCopyTable(cEntry.data.killList) end
                if cEntry.data.questList then charExport.data.questList = DeepCopyTable(cEntry.data.questList) end
                if cEntry.data.bgList then charExport.data.bgList = DeepCopyTable(cEntry.data.bgList) end
                if cEntry.data.dungeonList then charExport.data.dungeonList = DeepCopyTable(cEntry.data.dungeonList) end
                if cEntry.data.total then charExport.data.total = DeepCopyTable(cEntry.data.total) end
            end

            characters[cKey] = charExport
            totalChars = totalChars + 1
            totalLevels = totalLevels + lCount
        end
    end

    if scope == "ALL" then
        for cKey, cEntry in pairs(svChar) do
            ProcessCharacter(cKey, cEntry)
        end
    else
        targetCharKey = targetCharKey or currentKey
        if targetCharKey and svChar[targetCharKey] then
            ProcessCharacter(targetCharKey, svChar[targetCharKey])
        elseif targetCharKey and targetCharKey == currentKey and XToLevel.db and XToLevel.db.char then
            
            ProcessCharacter(targetCharKey, XToLevel.db.char)
        end
    end

    if totalChars == 0 or totalLevels == 0 then
        local L = GetL()
        if scope == "LEVELS" then
            return nil, L["Export Err No Matching Levels"] or "No recorded level history matches the specified levels"
        end
        return nil, L["Export Empty"] or "No data to export for the selected scope"
    end

    local payload = {
        meta = {
            v = FORMAT_VERSION,
            addon = "XToLevelF",
            schema = (XToLevel.Config and XToLevel.Config.SCHEMA_VERSION) or 6,
            ts = (time and time()) or 0,
            scope = scope,
            charCount = totalChars,
            levelCount = totalLevels,
        },
        characters = characters,
    }

    return payload
end

local function FormatClockTime(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    if seconds < 0 then seconds = 0 end
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = math.floor(seconds % 60)
    return string.format("%02d:%02d:%02d", h, m, s)
end

function IE:GetCharacterLevelHistory(targetCharKey)
    local sv = _G["XToLevelFDB"]
    local svChar = (sv and sv.char) or (XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char) or {}
    local currentKey = XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char
    targetCharKey = targetCharKey or currentKey
    local cEntry = (targetCharKey and svChar[targetCharKey]) or (targetCharKey and targetCharKey == currentKey and XToLevel.db and XToLevel.db.char)
    if not cEntry then return {}, targetCharKey end

    local lh = (cEntry.data and cEntry.data.levelHistory) or {}
    if currentKey and targetCharKey == currentKey and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
        local liveLH = XToLevel.db.char.data.levelHistory
        local combined = {}
        for l, r in pairs(lh) do combined[l] = r end
        for l, r in pairs(liveLH) do combined[l] = r end
        lh = combined
    end
    return lh, targetCharKey, cEntry.info
end

function IE:ExportCSV(targetCharKey, selectedLevels)
    local lh, charKey = self:GetCharacterLevelHistory(targetCharKey)
    local levelFilter = nil
    if selectedLevels and (type(selectedLevels) == "table" or (type(selectedLevels) == "string" and not selectedLevels:match("^%s*$"))) then
        local filter, err = NormalizeLevelSelection(selectedLevels)
        if not filter then
            return nil, err
        end
        levelFilter = filter
    end

    local sorted = {}
    for lvl, rec in pairs(lh) do
        if type(lvl) == "number" and type(rec) == "table" then
            if not levelFilter or levelFilter[lvl] then
                table.insert(sorted, lvl)
            end
        end
    end
    table.sort(sorted)

    if #sorted == 0 then
        local L = GetL()
        return nil, L["Export Err No Matching Levels"] or "No recorded level history matches the specified levels"
    end

    local lines = {}
    table.insert(lines, "Level,Duration,CumulativeTime,TotalXP,Kills,Quests,Deaths,Zone")

    local runningCum = 0
    for _, lvl in ipairs(sorted) do
        local rec = lh[lvl]
        local dur = tonumber(rec.activeTime) or tonumber(rec.totalTime) or tonumber(rec.duration) or 0
        runningCum = runningCum + dur
        local cum = tonumber(rec.cumulativeTime) or tonumber(rec.cumulativeRuntime) or runningCum
        local xp = tonumber(rec.totalXP) or tonumber(rec.xp) or 0
        local kills = tonumber(rec.kills) or tonumber(rec.totalKills) or (type(rec.killList) == "table" and #rec.killList) or 0
        local quests = tonumber(rec.totalQuests) or tonumber(rec.quests) or (type(rec.questList) == "table" and #rec.questList) or 0
        local deaths = (type(rec.deaths) == "table" and #rec.deaths) or tonumber(rec.deaths) or 0
        local zone = tostring(rec.primaryZone or "Unknown"):gsub('"', '""')

        table.insert(lines, string.format('%d,%s,%s,%d,%d,%d,%d,"%s"', lvl, FormatClockTime(dur), FormatClockTime(cum), xp, kills, quests, deaths, zone))
    end

    return table.concat(lines, "\n")
end

function IE:ExportMarkdown(targetCharKey, selectedLevels)
    local lh, charKey = self:GetCharacterLevelHistory(targetCharKey)
    local levelFilter = nil
    if selectedLevels and (type(selectedLevels) == "table" or (type(selectedLevels) == "string" and not selectedLevels:match("^%s*$"))) then
        local filter, err = NormalizeLevelSelection(selectedLevels)
        if not filter then
            return nil, err
        end
        levelFilter = filter
    end

    local sorted = {}
    for lvl, rec in pairs(lh) do
        if type(lvl) == "number" and type(rec) == "table" then
            if not levelFilter or levelFilter[lvl] then
                table.insert(sorted, lvl)
            end
        end
    end
    table.sort(sorted)

    if #sorted == 0 then
        local L = GetL()
        return nil, L["Export Err No Matching Levels"] or "No recorded level history matches the specified levels"
    end

    local lines = {}
    table.insert(lines, "| Level | Time | Cumulative | XP | Kills | Quests | Deaths | Zone |")
    table.insert(lines, "| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |")

    local runningCum = 0
    for _, lvl in ipairs(sorted) do
        local rec = lh[lvl]
        local dur = tonumber(rec.activeTime) or tonumber(rec.totalTime) or tonumber(rec.duration) or 0
        runningCum = runningCum + dur
        local cum = tonumber(rec.cumulativeTime) or tonumber(rec.cumulativeRuntime) or runningCum
        local xp = tonumber(rec.totalXP) or tonumber(rec.xp) or 0
        local xpFormatted = (XToLevel.Lib and XToLevel.Lib.NumberFormat and XToLevel.Lib:NumberFormat(xp)) or tostring(xp)
        local kills = tonumber(rec.kills) or tonumber(rec.totalKills) or (type(rec.killList) == "table" and #rec.killList) or 0
        local quests = tonumber(rec.totalQuests) or tonumber(rec.quests) or (type(rec.questList) == "table" and #rec.questList) or 0
        local deaths = (type(rec.deaths) == "table" and #rec.deaths) or tonumber(rec.deaths) or 0
        local zone = tostring(rec.primaryZone or "Unknown"):gsub("|", "/")

        table.insert(lines, string.format("| %d | %s | %s | %s | %d | %d | %d | %s |", lvl, FormatClockTime(dur), FormatClockTime(cum), xpFormatted, kills, quests, deaths, zone))
    end

    return table.concat(lines, "\n")
end

function IE:ExportString(scope, targetCharKey, selectedLevels)
    if scope == "CSV" then
        return self:ExportCSV(targetCharKey, selectedLevels)
    elseif scope == "MARKDOWN" then
        return self:ExportMarkdown(targetCharKey, selectedLevels)
    elseif scope == "GHOST" then
        if not XToLevel.GhostRace or not XToLevel.GhostRace.ExportGhostString then
            return nil, "Ghost Race module not loaded"
        end
        local levelSpec = selectedLevels
        if type(levelSpec) == "string" and levelSpec:match("^%s*$") then
            levelSpec = nil
        end
        return XToLevel.GhostRace:ExportGhostString(targetCharKey, levelSpec)
    end

    local payload, err = self:BuildExportPayload(scope, targetCharKey, selectedLevels)
    if not payload then return nil, err end

    local serialized, serr = self:Serialize(payload)
    if not serialized then return nil, serr end

    return HEADER .. serialized
end

local function IsFiniteNumber(val)
    return type(val) == "number" and val == val and val ~= math.huge and val ~= -math.huge
end

function IE:ValidateImportPayload(parsed)
    local L = GetL()
    if type(parsed) ~= "table" then
        return false, L["Import Err Not Table"] or "Payload is not a table"
    end

    local meta = parsed.meta
    if type(meta) ~= "table" then
        return false, L["Import Err Corrupted Meta"] or "Payload metadata is missing or corrupted"
    end

    if meta.addon ~= "XToLevelF" then
        return false, L["Import Err Wrong Addon"] or "Data is not from XToLevel Forever"
    end

    if meta.v ~= FORMAT_VERSION then
        return false, (L["Import Err Format Version"] and string.format(L["Import Err Format Version"], tostring(meta.v)))
            or string.format("Unsupported format version %s", tostring(meta.v))
    end

    local currentSchema = (XToLevel.Config and XToLevel.Config.SCHEMA_VERSION) or 6
    if meta.schema ~= nil then
        if not IsFiniteNumber(meta.schema) or meta.schema % 1 ~= 0 or meta.schema < 1 then
            return false, L["Import Err Corrupted Meta"] or "Payload metadata is missing or corrupted"
        end
        if meta.schema > currentSchema then
            return false, (L["Import Version"] and string.format(L["Import Version"], meta.schema, currentSchema))
                or string.format("Cannot import: format schema %d is newer than addon schema %d", meta.schema, currentSchema)
        end
    end

    local chars = parsed.characters
    if type(chars) ~= "table" then
        return false, L["Import Err No Chars"] or "No character entries found in payload"
    end

    for cKey, cEntry in pairs(chars) do
        if type(cEntry) ~= "table" then
            return false, (L["Import Err Invalid Char"] and string.format(L["Import Err Invalid Char"], tostring(cKey)))
                or string.format("Invalid character record for %s", tostring(cKey))
        end

        if cEntry.data ~= nil and type(cEntry.data) ~= "table" then
            return false, (L["Import Err Invalid Char"] and string.format(L["Import Err Invalid Char"], tostring(cKey)))
                or string.format("Invalid character record for %s", tostring(cKey))
        end

        local lh = cEntry.data and cEntry.data.levelHistory
        if lh ~= nil then
            if type(lh) ~= "table" then
                return false, (L["Import Err Invalid LH"] and string.format(L["Import Err Invalid LH"], tostring(cKey)))
                    or string.format("Invalid level history for %s", tostring(cKey))
            end
            for lvl, lRec in pairs(lh) do
                if not IsFiniteNumber(lvl) or lvl % 1 ~= 0 or lvl < 1 or lvl > 100 then
                    return false, (L["Import Err Invalid Level Index"] and string.format(L["Import Err Invalid Level Index"], tostring(lvl), tostring(cKey)))
                        or string.format("Invalid level index %s for %s", tostring(lvl), tostring(cKey))
                end
                if type(lRec) ~= "table" then
                    return false, (L["Import Err Invalid Level Record"] and string.format(L["Import Err Invalid Level Record"], lvl, tostring(cKey)))
                        or string.format("Invalid record at level %d for %s", lvl, tostring(cKey))
                end
                if lRec.activeTime ~= nil and (not IsFiniteNumber(lRec.activeTime) or lRec.activeTime < 0) then
                    return false, (L["Import Err Invalid Playtime"] and string.format(L["Import Err Invalid Playtime"], lvl, tostring(cKey)))
                        or string.format("Invalid active playtime at level %d for %s", lvl, tostring(cKey))
                end
                if lRec.totalTime ~= nil and (not IsFiniteNumber(lRec.totalTime) or lRec.totalTime < 0) then
                    return false, (L["Import Err Invalid Playtime"] and string.format(L["Import Err Invalid Playtime"], lvl, tostring(cKey)))
                        or string.format("Invalid total playtime at level %d for %s", lvl, tostring(cKey))
                end
                if lRec.xp ~= nil and (not IsFiniteNumber(lRec.xp) or lRec.xp < 0) then
                    return false, (L["Import Err Invalid Level Record"] and string.format(L["Import Err Invalid Level Record"], lvl, tostring(cKey)))
                        or string.format("Invalid record at level %d for %s", lvl, tostring(cKey))
                end
            end
        end
    end

    return true
end

function IE:ApplyImport(parsed, mode)
    mode = mode or "MERGE"
    local valid, err = self:ValidateImportPayload(parsed)
    if not valid then
        return nil, err
    end

    local sv = _G["XToLevelFDB"]
    if not sv then
        local L = GetL()
        return nil, L["Import Err DB Not Loaded"] or "Database not loaded"
    end
    sv.char = sv.char or {}
    local svChar = sv.char

    local currentKey = XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char

    local summary = {
        charsAdded = 0,
        charsMerged = 0,
        charsOverwritten = 0,
        levelsAdded = 0,
        levelsUpdated = 0,
        conflicts = {},
    }

    local function MaybeRecompressLevel(lRec)
        if XToLevel.compressdata and XToLevel.Lib and XToLevel.Lib.CompressLevelPayload then
            if not lRec.isCompressed and (lRec.events or lRec.snapshots) then
                local comp = XToLevel.Lib:CompressLevelPayload(lRec.events, lRec.snapshots)
                if comp then
                    lRec.isCompressed = true
                    lRec.dataCompressed = comp
                    lRec.events = nil
                    lRec.snapshots = nil
                end
            end
        end
    end

    for impKey, impEntry in pairs(parsed.characters) do
        
        local targetKey = impKey
        if XToLevel.Config and XToLevel.Config.ResolveStableCharKey then
            local charName = (impEntry.info and impEntry.info.name)
            targetKey = XToLevel.Config:ResolveStableCharKey(svChar, charName) or impKey
        end

        local localChar = svChar[targetKey]

        if not localChar then
            local newEntry = DeepCopyTable(impEntry)
            if newEntry.data and newEntry.data.levelHistory then
                for _, lRec in pairs(newEntry.data.levelHistory) do
                    lRec.source = lRec.source or "XToLevelF"
                    MaybeRecompressLevel(lRec)
                    summary.levelsAdded = summary.levelsAdded + 1
                end
            end
            svChar[targetKey] = newEntry
            summary.charsAdded = summary.charsAdded + 1
        elseif mode == "OVERRIDE" then
            
            if impEntry.info then
                localChar.info = localChar.info or {}
                for k, v in pairs(impEntry.info) do
                    localChar.info[k] = DeepCopyTable(v)
                end
            end

            localChar.data = localChar.data or {}
            if impEntry.data then
                if impEntry.data.levelHistory then
                    local newLH = {}
                    for lvl, lRec in pairs(impEntry.data.levelHistory) do
                        local copied = DeepCopyTable(lRec)
                        copied.source = copied.source or "XToLevelF"
                        MaybeRecompressLevel(copied)
                        newLH[lvl] = copied
                        summary.levelsAdded = summary.levelsAdded + 1
                    end
                    localChar.data.levelHistory = newLH
                end

                local secondaryKeys = { "killList", "questList", "bgList", "dungeonList", "total" }
                for _, sKey in ipairs(secondaryKeys) do
                    if impEntry.data[sKey] ~= nil then
                        localChar.data[sKey] = DeepCopyTable(impEntry.data[sKey])
                    end
                end
            end

            summary.charsOverwritten = summary.charsOverwritten + 1
        else
            
            localChar.data = localChar.data or {}
            localChar.data.levelHistory = localChar.data.levelHistory or {}
            local targetLH = localChar.data.levelHistory
            local impLH = (impEntry.data and impEntry.data.levelHistory) or {}
            local didMergeAny = false

            for lvl, impRec in pairs(impLH) do
                local locRec = targetLH[lvl]
                if not locRec then
                    local adopted = DeepCopyTable(impRec)
                    adopted.source = adopted.source or "XToLevelF"
                    MaybeRecompressLevel(adopted)
                    targetLH[lvl] = adopted
                    summary.levelsAdded = summary.levelsAdded + 1
                    didMergeAny = true
                else
                    local locEst = (locRec.estimated == true)
                    local impEst = (impRec.estimated == true)

                    if locEst and not impEst then
                        
                        local adopted = DeepCopyTable(impRec)
                        MaybeRecompressLevel(adopted)
                        targetLH[lvl] = adopted
                        summary.levelsUpdated = summary.levelsUpdated + 1
                        didMergeAny = true
                    elseif not locEst and impEst then
                        
                    elseif not locEst and not impEst then
                        
                        local locT = locRec.activeTime or locRec.totalTime or 0
                        local impT = impRec.activeTime or impRec.totalTime or 0
                        if math.abs(locT - impT) > 1 then
                            local charName = (impEntry.info and impEntry.info.name) or targetKey
                            table.insert(summary.conflicts, {
                                char = charName,
                                level = lvl,
                                localTime = locT,
                                importedTime = impT,
                            })
                        end
                    else
                        
                    end
                end
            end

            if didMergeAny then
                summary.charsMerged = summary.charsMerged + 1
            end
        end

        
        if currentKey and targetKey == currentKey and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
            XToLevel.db.char.data.levelHistory = svChar[targetKey].data.levelHistory
            if localChar and impEntry.data then
                local secondaryKeys = { "killList", "questList", "bgList", "dungeonList", "total" }
                for _, sKey in ipairs(secondaryKeys) do
                    if impEntry.data[sKey] ~= nil then
                        XToLevel.db.char.data[sKey] = localChar.data[sKey]
                    end
                end
            end
        end
    end

    
    if XToLevel.Visualizer then
        XToLevel.Visualizer.sidebarLevelCache = nil
        if XToLevel.Visualizer.BuildRows then XToLevel.Visualizer:BuildRows() end
        if XToLevel.Visualizer.frame and XToLevel.Visualizer.frame:IsShown() then
            if XToLevel.Visualizer.Render then XToLevel.Visualizer:Render() end
            if XToLevel.Visualizer.RefreshCharDropdown then XToLevel.Visualizer:RefreshCharDropdown() end
        end
    end
    if XToLevel.DeathMarks and XToLevel.DeathMarks.InvalidateCache then
        XToLevel.DeathMarks:InvalidateCache()
        if XToLevel.DeathMarks.RefreshMap then XToLevel.DeathMarks:RefreshMap() end
    end
    if XToLevel.Average and XToLevel.Average.Update then
        XToLevel.Average:Update()
    end
    if XToLevel.LDB and XToLevel.LDB.Update then
        XToLevel.LDB:Update()
    end

    return summary
end

function IE:ApplyImportString(str, mode)
    if type(str) == "string" and string.match(str, "^%s*!XTLF_GHOST:") then
        if XToLevel.GhostRace and XToLevel.GhostRace.ImportGhostString then
            local ok, runIdOrErr = XToLevel.GhostRace:ImportGhostString(str)
            if ok then
                local runDesc = XToLevel.db and XToLevel.db.global and XToLevel.db.global.ghostRuns and XToLevel.db.global.ghostRuns[runIdOrErr]
                local lCount = 0
                if runDesc and runDesc.levelHistory then
                    for _ in pairs(runDesc.levelHistory) do lCount = lCount + 1 end
                end
                return {
                    isGhost = true,
                    runId = runIdOrErr,
                    runName = runDesc and runDesc.name or runIdOrErr,
                    levelRange = (runDesc and runDesc.levelRange) or (runDesc and runDesc.minLevel and runDesc.maxLevel and ((runDesc.minLevel == runDesc.maxLevel) and tostring(runDesc.minLevel) or (runDesc.minLevel .. "-" .. runDesc.maxLevel))) or "",
                    charsAdded = 1,
                    levelsAdded = lCount,
                    levelsUpdated = 0,
                    charsMerged = 0,
                    charsOverwritten = 0,
                    conflicts = {},
                }
            else
                return nil, runIdOrErr
            end
        else
            return nil, "Ghost Race module not loaded"
        end
    end

    local parsed, err = self:Deserialize(str)
    if not parsed then
        return nil, err
    end
    return self:ApplyImport(parsed, mode)
end

local MAP_NAMES = {
    [1411] = "Durotar", [1412] = "Mulgore", [1413] = "The Barrens", [1414] = "Kalimdor",
    [1415] = "Eastern Kingdoms", [1416] = "Alterac Mountains", [1417] = "Arathi Highlands",
    [1418] = "Badlands", [1419] = "Blasted Lands", [1420] = "Tirisfal Glades",
    [1421] = "Silverpine Forest", [1422] = "Western Plaguelands", [1423] = "Eastern Plaguelands",
    [1424] = "Hillsbrad Foothills", [1425] = "The Hinterlands", [1426] = "Dun Morogh",
    [1427] = "Searing Gorge", [1428] = "Burning Steppes", [1429] = "Elwynn Forest",
    [1430] = "Loch Modan", [1431] = "Redridge Mountains", [1432] = "Swamp of Sorrows",
    [1433] = "Westfall", [1434] = "Wetlands", [1435] = "Duskwood", [1436] = "Deadwind Pass",
    [1437] = "Stranglethorn Vale", [1438] = "Teldrassil", [1439] = "Darkshore",
    [1440] = "Ashenvale", [1441] = "Thousand Needles", [1442] = "Stonetalon Mountains",
    [1443] = "Desolace", [1444] = "Feralas", [1445] = "Dustwallow Marsh",
    [1446] = "Tanaris", [1447] = "Azshara", [1448] = "Felwood", [1449] = "Un'Goro Crater",
    [1450] = "Moonglade", [1451] = "Silithus", [1452] = "Winterspring",
    [1453] = "Stormwind City", [1454] = "Orgrimmar", [1455] = "Ironforge",
    [1456] = "Thunder Bluff", [1457] = "Darnassus", [1458] = "Undercity",
}

local function ResolveMapIDToZoneName(mapID)
    if not mapID then return nil end
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        if ok and info and info.name and info.name ~= "" then
            return info.name
        end
    end
    return MAP_NAMES[mapID]
end

local function BuildSnapshotsFromEvents(events, actTime, totalXP, startT, endT)
    local snapshots = {}
    local maxPlausible = math.max(10000, totalXP * 15)
    local avgPace = math.floor((totalXP / math.max(1, actTime)) * 3600)
    avgPace = math.min(avgPace, maxPlausible)
    startT = startT or (time() - actTime)
    endT = endT or (startT + actTime)

    table.insert(snapshots, { t = 0, xph = 0, realTime = startT })

    local runningXP = 0
    local hasXpPoints = false

    if events and #events > 0 then
        local eventXPTotal = 0
        for _, ev in ipairs(events) do
            if ev.xp and ev.xp > 0 then
                eventXPTotal = eventXPTotal + ev.xp
            end
        end

        if eventXPTotal > 0 then
            local lastT = 0
            for _, ev in ipairs(events) do
                if ev.xp and ev.xp > 0 and ev.t and ev.t > lastT then
                    runningXP = runningXP + ev.xp
                    local tPoint = math.min(actTime, ev.t)
                    local currentPace = math.floor((runningXP / math.max(1, tPoint)) * 3600)
                    currentPace = math.min(currentPace, maxPlausible)
                    table.insert(snapshots, {
                        t = tPoint,
                        xph = currentPace,
                        realTime = ev.timestamp or (startT + tPoint),
                    })
                    lastT = tPoint
                    hasXpPoints = true
                end
            end
        end
    end

    if not hasXpPoints or #snapshots < 3 then
        local intervals = { 0.25, 0.50, 0.75 }
        for _, frac in ipairs(intervals) do
            local tMilestone = math.floor(actTime * frac)
            if tMilestone > 0 and tMilestone < actTime then
                local estXp = math.floor(totalXP * frac)
                local estPace = math.floor((estXp / tMilestone) * 3600)
                estPace = math.min(estPace, maxPlausible)
                table.insert(snapshots, {
                    t = tMilestone,
                    xph = estPace,
                    realTime = startT + tMilestone,
                })
            end
        end
    end

    table.insert(snapshots, {
        t = actTime,
        xph = avgPace,
        realTime = endT,
    })

    table.sort(snapshots, function(a, b) return a.t < b.t end)
    local cleanSnapshots = {}
    local lastT = -1
    for _, pt in ipairs(snapshots) do
        if pt.t > lastT then
            table.insert(cleanSnapshots, pt)
            lastT = pt.t
        end
    end

    return cleanSnapshots
end

local function NormalizeDonorLevelRecord(rec, donorName)
    rec.source = donorName
    rec.estimated = false
    rec.activeTime = (type(rec.activeTime) == "number" and rec.activeTime > 0) and rec.activeTime or 1
    rec.cumulativeTime = (type(rec.cumulativeTime) == "number" and rec.cumulativeTime > 0) and rec.cumulativeTime or rec.activeTime
    rec.totalXP = (type(rec.totalXP) == "number" and rec.totalXP > 0) and rec.totalXP or 1
    rec.killsXP = rec.killsXP or 0
    rec.questsXP = rec.questsXP or 0
    local earned = (rec.killsXP or 0) + (rec.questsXP or 0) + (rec.dungeonsXP or 0) + (rec.tradeskillXP or 0)
    local totalOrEarned = (earned > 0) and earned or rec.totalXP
    rec.soloTime = rec.soloTime or rec.activeTime
    rec.partyTime = rec.partyTime or 0
    rec.soloXP = rec.soloXP or ((rec.partyTime == 0) and totalOrEarned or 0)
    rec.partyXP = rec.partyXP or ((rec.partyTime > 0) and totalOrEarned or 0)
    rec.groupTime = rec.groupTime or { [1] = rec.soloTime, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    rec.groupXP = rec.groupXP or { [1] = rec.soloXP, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    rec.wasInPartyMax = rec.wasInPartyMax or 0
    rec.dungeonsXP = rec.dungeonsXP or 0
    rec.tradeskillXP = rec.tradeskillXP or 0
    rec.explorationXP = rec.explorationXP or 0
    rec.restedXPConsumed = rec.restedXPConsumed or 0
    rec.goldAtDing = rec.goldAtDing or 0
    rec.netGoldEarned = rec.netGoldEarned or 0
    rec.totalQuests = rec.totalQuests or 0
    rec.deaths = rec.deaths or {}
    rec.corpseWalkTime = rec.corpseWalkTime or 0
    rec.combatTime = rec.combatTime or 0
    rec.movementTime = rec.movementTime or 0
    rec.oocMovementTime = rec.oocMovementTime or 0
    rec.idleTime = rec.idleTime or 0
    rec.unknownTime = rec.unknownTime or 0
    rec.maxBurstXP = rec.maxBurstXP or 0
    rec.weaponUpgrades = rec.weaponUpgrades or {}
    rec.zones = rec.zones or {}
    rec.events = rec.events or {}
    rec.snapshots = rec.snapshots or {}
    rec.isCompressed = false
    rec.bestSplit = rec.activeTime
    rec.splitDelta = 0
    rec.isGoldSplit = false
    return rec
end

function IE:ConvertJourneyTrackerLevels(jtDB)
    if type(jtDB) ~= "table" then return {} end
    local dings = jtDB.dings or {}
    local lvlStats = jtDB.levels or {}
    local converted = {}

    local totalJtQuests = jtDB.quests and (jtDB.quests.completed or jtDB.quests.accepted) or 0
    local totalJtQuestXP = jtDB.xp and jtDB.xp.quest or 0
    local avgQuestXP = (totalJtQuests > 0 and totalJtQuestXP > 0) and (totalJtQuestXP / totalJtQuests) or 0

    for l = 1, 100 do
        local ding = dings[l + 1]
        local s = lvlStats[l]
        if ding or (s and s.played and s.played > 0) then
            local prevDing = dings[l]
            local actTime = (s and s.played and s.played > 0 and s.played)
                or (ding and prevDing and ding.played and prevDing.played and (ding.played - prevDing.played))
                or (ding and ding.played)
                or 1
            local cumTime = (ding and ding.played)
                or ((prevDing and prevDing.played or 0) + actTime)

            local deathsList = {}
            local deathCount = (s and s.deaths) or (ding and ding.deaths) or 0
            if type(deathCount) == "number" and deathCount > 0 then
                for _ = 1, deathCount do
                    table.insert(deathsList, {
                        zone = ding and ding.zone,
                        subzone = ding and ding.subzone,
                        coords = (ding and ding.x and ding.y) and { x = ding.x, y = ding.y } or nil,
                        timeIntoLevel = 0,
                    })
                end
            end

            local isGrouped = ding and ding.grouped
            local soloT = isGrouped and 0 or actTime
            local partyT = isGrouped and actTime or 0
            local reqXP = (s and s.xp and s.xp > 0 and s.xp)
                or (XToLevelF and XToLevelF.XP_TABLE and XToLevelF.XP_TABLE[l])
                or 1

            local qCount = (s and s.quests) or (ding and ding.quests) or 0
            local kCount = (s and s.kills) or (ding and ding.kills) or 0

            local killsXP, questsXP
            if qCount == 0 then
                questsXP = 0
                killsXP = reqXP
            elseif kCount == 0 and qCount > 0 then
                questsXP = reqXP
                killsXP = 0
            else
                local estQuestXP = 0
                if avgQuestXP > 0 then
                    estQuestXP = math.floor(qCount * avgQuestXP)
                else
                    estQuestXP = math.floor(reqXP * 0.4)
                end
                estQuestXP = math.min(math.floor(reqXP * 0.85), math.max(math.floor(reqXP * 0.15), estQuestXP))
                questsXP = estQuestXP
                killsXP = math.max(0, reqXP - questsXP)
            end

            local totalEarned = killsXP + questsXP
            local soloXP = isGrouped and 0 or totalEarned
            local partyXP = isGrouped and totalEarned or 0

            local startT = prevDing and prevDing.t or (ding and ding.t and (ding.t - actTime)) or nil
            local endT = ding and ding.t or nil

            local zones = {}
            if ding and ding.zone then
                zones[ding.zone] = { time = actTime, xp = totalEarned, deaths = deathCount }
            end

            local lvlEvents = {}
            if ding and ding.zone then
                table.insert(lvlEvents, {
                    t = 0,
                    type = "Discovery",
                    name = ding.zone,
                    xp = 0,
                    timestamp = startT,
                    playerLevel = l,
                })
            end
            if qCount > 0 then
                local xpPerQ = math.floor(questsXP / qCount)
                for qIdx = 1, qCount do
                    local tQ = math.floor(actTime * (qIdx / (qCount + 1)))
                    table.insert(lvlEvents, {
                        t = tQ,
                        type = "Quest",
                        name = string.format("Quest (%s)", ding and ding.zone or ("Level " .. l)),
                        xp = xpPerQ,
                        timestamp = startT and (startT + tQ),
                        playerLevel = l,
                    })
                end
            end
            if kCount > 0 then
                table.insert(lvlEvents, {
                    t = math.floor(actTime * 0.85),
                    type = "Kill",
                    name = string.format("%d Creatures Defeated", kCount),
                    xp = killsXP,
                    timestamp = startT and (startT + math.floor(actTime * 0.85)),
                    playerLevel = l,
                })
            end

            local snapshots = BuildSnapshotsFromEvents(lvlEvents, actTime, totalEarned, startT, endT)

            local rec = {
                activeTime = actTime,
                cumulativeTime = cumTime,
                startTime = startT,
                endTime = endT,
                totalXP = reqXP,
                killsXP = killsXP,
                questsXP = questsXP,
                totalQuests = qCount,
                primaryZone = ding and ding.zone or nil,
                zones = zones,
                deaths = deathsList,
                goldAtDing = ding and ding.gold or 0,
                wasInPartyMax = isGrouped and 5 or 0,
                soloTime = soloT,
                partyTime = partyT,
                soloXP = soloXP,
                partyXP = partyXP,
                events = lvlEvents,
                snapshots = snapshots,
            }
            converted[l] = NormalizeDonorLevelRecord(rec, "JourneyTracker")
        end
    end
    return converted
end

function IE:ConvertAutoBiographerLevels(abLevels, abEvents, abCatalogs)
    if type(abLevels) ~= "table" then return {} end
    local evs = (type(abEvents) == "table") and abEvents or {}
    local cats = (type(abCatalogs) == "table") and abCatalogs or _G["AUTOBIOGRAPHER_CATALOGS_CHAR"] or {}
    local unitCat = cats.UnitCatalog or {}
    local itemCat = cats.ItemCatalog or {}

    local dingTimes = {}
    local dingEvents = {}

    for _, ev in ipairs(evs) do
        if type(ev) == "table" and (ev.Type == 2 or ev.SubType == 6) and ev.LevelNum and ev.Timestamp then
            dingTimes[ev.LevelNum] = ev.Timestamp
            dingEvents[ev.LevelNum] = ev
        end
    end

    local sanitize = function(str)
        if not str then return str end
        return (XToLevel and XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(str)) or str
    end

    local converted = {}
    for l = 1, 100 do
        local cur = abLevels[l]
        local nxt = abLevels[l + 1]
        if cur and (cur.TimePlayedThisLevel or (nxt and nxt.TotalTimePlayedAtDing)) then
            local actTime = cur.TimePlayedThisLevel
                or (nxt and nxt.TotalTimePlayedAtDing and (nxt.TotalTimePlayedAtDing - (cur.TotalTimePlayedAtDing or 0)))
                or 1
            local cumTime = (nxt and nxt.TotalTimePlayedAtDing)
                or ((cur.TotalTimePlayedAtDing or 0) + actTime)

            local startT = dingTimes[l] or (dingTimes[l + 1] and (dingTimes[l + 1] - actTime)) or nil
            local endT = dingTimes[l + 1] or nil
            if l == 1 and not startT and endT then
                startT = endT - actTime
            end

            local killsXP = (cur.ExperienceStatistics and cur.ExperienceStatistics[1]) or 0
            local questsXP = (cur.ExperienceStatistics and cur.ExperienceStatistics[5]) or 0
            local totalEarned = killsXP + questsXP

            local totalQuests = 0
            if cur.QuestStatisticsByQuest and type(cur.QuestStatisticsByQuest) == "table" then
                for _ in pairs(cur.QuestStatisticsByQuest) do
                    totalQuests = totalQuests + 1
                end
            end

            local reqXP = (XToLevelF and XToLevelF.XP_TABLE and XToLevelF.XP_TABLE[l])
                or (totalEarned > 0 and totalEarned)
                or 1
            local soloXP = (totalEarned > 0) and totalEarned or reqXP

            local zones = {}
            local primZone = nil
            local maxZoneT = 0
            local totalZoneTime = 0
            if cur.TimeStatisticsByArea and type(cur.TimeStatisticsByArea) == "table" then
                for areaKey, areaData in pairs(cur.TimeStatisticsByArea) do
                    local zName = tostring(areaKey):match("^([^-]+)") or tostring(areaKey)
                    if zName ~= "nil" and zName ~= "Unknown" and zName ~= "" then
                        local zt = (type(areaData) == "table" and (areaData[4] or areaData[3] or areaData[1])) or 0
                        if type(zt) == "number" and zt > 0 then
                            zones[zName] = zones[zName] or { time = 0, xp = 0, deaths = 0 }
                            zones[zName].time = zones[zName].time + zt
                            totalZoneTime = totalZoneTime + zt
                            if zones[zName].time > maxZoneT then
                                maxZoneT = zones[zName].time
                                primZone = zName
                            end
                        end
                    end
                end
            end

            if totalZoneTime > 0 then
                for _, zData in pairs(zones) do
                    zData.xp = math.floor(soloXP * (zData.time / totalZoneTime))
                end
            elseif primZone then
                zones[primZone] = { time = actTime, xp = soloXP, deaths = 0 }
            end

            local earnedMoney = (cur.MoneyStatistics and cur.MoneyStatistics.TotalMoneyGained) or 0
            local lostMoney = (cur.MoneyStatistics and cur.MoneyStatistics.TotalMoneyLost) or 0

            local deathsList = {}
            if cur.DeathStatistics and type(cur.DeathStatistics) == "table" then
                for dType, dCount in pairs(cur.DeathStatistics) do
                    if type(dCount) == "number" and dCount > 0 then
                        for _ = 1, dCount do
                            table.insert(deathsList, {
                                zone = primZone,
                                timeIntoLevel = 0,
                            })
                        end
                    end
                end
            end

            local lvlEvents = {}
            if startT and endT and #evs > 0 then
                for _, ev in ipairs(evs) do
                    if type(ev) == "table" and ev.Timestamp and ev.Timestamp >= startT and ev.Timestamp <= endT then
                        local tInto = math.max(0, math.min(actTime, ev.Timestamp - startT))
                        if ev.Type == 12 then
                            table.insert(lvlEvents, {
                                t = tInto,
                                type = "Quest",
                                name = sanitize(ev.QuestTitle or ("Quest " .. tostring(ev.QuestId or ""))),
                                xp = ev.XpGained or 0,
                                timestamp = ev.Timestamp,
                                playerLevel = l,
                            })
                        elseif ev.Type == 7 and ev.SubType == 2 then
                            local uName = (unitCat[ev.CatalogUnitId] and unitCat[ev.CatalogUnitId].Name)
                                or ev.UnitName
                                or "Creature"
                            table.insert(lvlEvents, {
                                t = tInto,
                                type = "Kill",
                                name = sanitize(uName),
                                xp = 0,
                                timestamp = ev.Timestamp,
                                playerLevel = l,
                            })
                        elseif ev.Type == 6 and ev.SubType == 22 then
                            local rawItem = ev.CatalogItemId or ev.ItemName
                            local itName = (itemCat[ev.CatalogItemId] and itemCat[ev.CatalogItemId].Name)
                                or ev.ItemName
                            if itName and XToLevel and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
                                local resLink = XToLevel.Lib:ResolveItemLink(itName)
                                if resLink then itName = resLink end
                            end
                            if not itName and rawItem and XToLevel and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
                                local resLink = XToLevel.Lib:ResolveItemLink(rawItem)
                                if resLink then itName = resLink end
                            end
                            itName = itName or "Equipment"
                            table.insert(lvlEvents, {
                                t = tInto,
                                type = "Equip",
                                name = sanitize(itName),
                                xp = 0,
                                timestamp = ev.Timestamp,
                                playerLevel = l,
                            })
                        elseif ev.Type == 8 and (ev.SubType == 11 or ev.SubType == 12) then
                            local locName = ev.SubZoneName or ev.ZoneName or "Unknown"
                            if locName ~= "nil" and locName ~= "" then
                                table.insert(lvlEvents, {
                                    t = tInto,
                                    type = "Discovery",
                                    name = sanitize(locName),
                                    xp = 0,
                                    timestamp = ev.Timestamp,
                                    playerLevel = l,
                                })
                            end
                        end
                    end
                end
                table.sort(lvlEvents, function(a, b) return a.t < b.t end)
            end

            if totalQuests == 0 and #lvlEvents > 0 then
                for _, ev in ipairs(lvlEvents) do
                    if ev.type == "Quest" then
                        totalQuests = totalQuests + 1
                    end
                end
            end

            local snapshots = BuildSnapshotsFromEvents(lvlEvents, actTime, soloXP, startT, endT)

            local rec = {
                activeTime = actTime,
                cumulativeTime = cumTime,
                startTime = startT,
                endTime = endT,
                totalXP = reqXP,
                killsXP = killsXP,
                questsXP = questsXP,
                totalQuests = totalQuests,
                primaryZone = primZone,
                zones = zones,
                deaths = deathsList,
                netGoldEarned = earnedMoney - lostMoney,
                soloTime = actTime,
                partyTime = 0,
                soloXP = soloXP,
                partyXP = 0,
                events = lvlEvents,
                snapshots = snapshots,
            }
            converted[l] = NormalizeDonorLevelRecord(rec, "AutoBiographer")
        end
    end
    return converted
end

function IE:ConvertRoadToSixtyLevels(rtsDB)
    if type(rtsDB) ~= "table" then return {} end
    local lvls = rtsDB.levels or {}
    local rtsEvents = rtsDB.events or {}

    local globalZoneName = ResolveMapIDToZoneName(rtsDB.lastZone)

    local sanitize = function(str)
        if not str then return str end
        return (XToLevel and XToLevel.Lib and XToLevel.Lib.SanitizeText and XToLevel.Lib:SanitizeText(str)) or str
    end

    local converted = {}
    for l = 1, 100 do
        local cur = lvls[l + 1]
        local prev = lvls[l]
        if cur and cur.played then
            local prevPlayed = (prev and prev.played) or 0
            local actTime = math.max(1, cur.played - prevPlayed)
            local startT = prev and prev.t or (cur.t and (cur.t - actTime)) or 0
            local endT = cur.t or (startT + actTime)

            local lvlEvents = {}
            local eventQuestXP = 0
            local eventQuestCount = 0
            local detectedZone = nil

            for _, ev in ipairs(rtsEvents) do
                local et = ev[1]
                local etype = ev[2]
                if et and et >= startT and et <= endT then
                    local tInto = math.max(0, math.min(actTime, et - startT))
                    if etype == "qd" then
                        local qXP = ev[7] or 0
                        local qTitle = ev[9] or ("Quest " .. tostring(ev[6] or ""))
                        eventQuestXP = eventQuestXP + qXP
                        eventQuestCount = eventQuestCount + 1
                        table.insert(lvlEvents, {
                            t = tInto,
                            type = "Quest",
                            name = sanitize(qTitle),
                            xp = qXP,
                            timestamp = et,
                            playerLevel = l,
                        })
                    elseif etype == "qa" then
                        table.insert(lvlEvents, {
                            t = tInto,
                            type = "Quest Accepted",
                            name = sanitize("Quest " .. tostring(ev[6] or "")),
                            xp = 0,
                            timestamp = et,
                            playerLevel = l,
                        })
                    elseif etype == "eq" then
                        local rawItem = ev[8] or ev[7]
                        local iname = nil
                        if rawItem and XToLevel and XToLevel.Lib and XToLevel.Lib.ResolveItemLink then
                            local resLink = XToLevel.Lib:ResolveItemLink(rawItem)
                            if resLink then iname = resLink end
                        end
                        if not iname then
                            iname = ev[8] or ("Item " .. tostring(ev[7] or ""))
                        end
                        table.insert(lvlEvents, {
                            t = tInto,
                            type = "Equip",
                            name = sanitize(iname),
                            xp = 0,
                            timestamp = et,
                            playerLevel = l,
                        })
                    elseif etype == "craft" then
                        table.insert(lvlEvents, {
                            t = tInto,
                            type = "Tradeskill",
                            name = sanitize(ev[6] or "Crafting"),
                            xp = 0,
                            timestamp = et,
                            playerLevel = l,
                        })
                    elseif etype == "zone" then
                        local zName = ResolveMapIDToZoneName(ev[6])
                        if zName then
                            detectedZone = zName
                            table.insert(lvlEvents, {
                                t = tInto,
                                type = "Discovery",
                                name = sanitize(zName),
                                xp = 0,
                                timestamp = et,
                                playerLevel = l,
                            })
                        end
                    end
                end
            end
            table.sort(lvlEvents, function(a, b) return a.t < b.t end)

            local killXP = math.max(0, (cur.killXP or 0) - ((prev and prev.killXP) or 0))
            local baseQuestXP = math.max(0, (cur.questXP or 0) - ((prev and prev.questXP) or 0))
            local questXP = (eventQuestCount > 0 and eventQuestXP > baseQuestXP) and eventQuestXP or baseQuestXP
            local baseQuestCount = math.max(0, (cur.quests or 0) - ((prev and prev.quests) or 0))
            local questCount = (eventQuestCount > 0 and eventQuestCount > baseQuestCount) and eventQuestCount or baseQuestCount
            local deathCount = math.max(0, (cur.deaths or 0) - ((prev and prev.deaths) or 0))

            local totalEarned = killXP + questXP
            local reqXP = (XToLevelF and XToLevelF.XP_TABLE and XToLevelF.XP_TABLE[l])
                or (totalEarned > 0 and totalEarned)
                or 1
            local soloXP = (totalEarned > 0) and totalEarned or reqXP

            local zoneName = detectedZone or globalZoneName or "Unknown"
            local zones = {}
            if zoneName then
                zones[zoneName] = { time = actTime, xp = soloXP, deaths = deathCount }
            end

            local deathsList = {}
            if deathCount > 0 then
                for _ = 1, deathCount do
                    table.insert(deathsList, { zone = zoneName, timeIntoLevel = 0 })
                end
            end

            local snapshots = BuildSnapshotsFromEvents(lvlEvents, actTime, soloXP, startT, endT)

            local rec = {
                activeTime = actTime,
                cumulativeTime = cur.played,
                startTime = startT,
                endTime = endT,
                totalXP = reqXP,
                killsXP = killXP,
                questsXP = questXP,
                totalQuests = questCount,
                primaryZone = zoneName,
                zones = zones,
                deaths = deathsList,
                goldAtDing = cur.money or 0,
                netGoldEarned = math.max(0, (cur.money or 0) - ((prev and prev.money) or 0)),
                soloTime = actTime,
                partyTime = 0,
                soloXP = soloXP,
                partyXP = 0,
                events = lvlEvents,
                snapshots = snapshots,
            }
            converted[l] = NormalizeDonorLevelRecord(rec, "RoadToSixty")
        end
    end
    return converted
end

function IE:IsDonorEnabled(donorKey)
    if not donorKey then return false end
    if XToLevel and XToLevel.IsDonorEnabled then
        return XToLevel:IsDonorEnabled(donorKey)
    end
    local gen = XToLevel and XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.general
    if gen and gen.donorIntegrations and type(gen.donorIntegrations) == "table" then
        return gen.donorIntegrations[donorKey] == true
    end
    return false
end

local function GetCharacterLevelHistory(targetCharKey)
    local sv = _G["XToLevelFDB"] or (XToLevel and XToLevel.db and XToLevel.db.sv)
    local svChar = sv and sv.char
    local charKey = targetCharKey
    if not charKey or charKey == "" then
        charKey = (XToLevel and XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)
            or (XToLevel and XToLevel.Config and XToLevel.Config.ResolveStableCharKey and XToLevel.Config:ResolveStableCharKey(svChar, UnitName and UnitName("player")))
            or (UnitName and UnitName("player") and (UnitName("player") .. " - " .. (GetRealmName and GetRealmName() or "")))
            or "Unknown"
    end
    local cEntry = (svChar and svChar[charKey]) or (XToLevel and XToLevel.db and XToLevel.db.char)
    local lh = (cEntry and cEntry.data and cEntry.data.levelHistory)
        or (XToLevel and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory)
    return lh or {}
end

local function IsDonorLevelMissing(lh, lvl)
    local rec = lh[lvl]
    if not rec then return true end
    if rec.estimated then return true end
    local hasTime = (rec.activeTime and rec.activeTime > 0) or (rec.cumulativeTime and rec.cumulativeTime > 0)
    local hasXP = (rec.totalXP and rec.totalXP > 0)
    if not hasTime and not hasXP then return true end
    return false
end

function IE:DetectAvailableDonors(onlyEnabled, targetCharKey)
    local donors = {}
    local charLH = GetCharacterLevelHistory(targetCharKey)

    
    local abLevels = _G["AUTOBIOGRAPHER_LEVELS_CHAR"]
    if type(abLevels) == "table" then
        local count = 0
        local missingCount = 0
        local missingLevels = {}
        for l = 1, 100 do
            local cur = abLevels[l]
            local nxt = abLevels[l + 1]
            if cur and (cur.TimePlayedThisLevel or (nxt and nxt.TotalTimePlayedAtDing)) then
                count = count + 1
                if IsDonorLevelMissing(charLH, l) then
                    missingCount = missingCount + 1
                    table.insert(missingLevels, l)
                end
            end
        end
        if count > 0 then
            local isEnabled = self:IsDonorEnabled("AutoBiographer")
            if not onlyEnabled or isEnabled then
                table.insert(donors, {
                    key = "AutoBiographer",
                    name = "AutoBiographer",
                    count = count,
                    missingCount = missingCount,
                    missingLevels = missingLevels,
                    enabled = isEnabled,
                    score = (count * 10) + 10,
                })
            end
        end
    end

    
    local jtDB = _G["JourneyTrackerDB"]
    if type(jtDB) == "table" then
        local count = 0
        local missingCount = 0
        local missingLevels = {}
        local dings = jtDB.dings or {}
        local lvls = jtDB.levels or {}
        for l = 1, 100 do
            if dings[l + 1] or (lvls[l] and lvls[l].played and lvls[l].played > 0) then
                count = count + 1
                if IsDonorLevelMissing(charLH, l) then
                    missingCount = missingCount + 1
                    table.insert(missingLevels, l)
                end
            end
        end
        if count > 0 then
            local isEnabled = self:IsDonorEnabled("JourneyTracker")
            if not onlyEnabled or isEnabled then
                table.insert(donors, {
                    key = "JourneyTracker",
                    name = "JourneyTracker",
                    count = count,
                    missingCount = missingCount,
                    missingLevels = missingLevels,
                    enabled = isEnabled,
                    score = (count * 10) + 8,
                })
            end
        end
    end

    
    local rtsDB = _G["RoadToSixtyCharDB"]
    if type(rtsDB) == "table" then
        local count = 0
        local missingCount = 0
        local missingLevels = {}
        local lvls = rtsDB.levels or {}
        for l = 1, 100 do
            if lvls[l + 1] and lvls[l + 1].played then
                count = count + 1
                if IsDonorLevelMissing(charLH, l) then
                    missingCount = missingCount + 1
                    table.insert(missingLevels, l)
                end
            end
        end
        if count > 0 then
            local isEnabled = self:IsDonorEnabled("RoadToSixty")
            if not onlyEnabled or isEnabled then
                table.insert(donors, {
                    key = "RoadToSixty",
                    name = "RoadToSixty",
                    count = count,
                    missingCount = missingCount,
                    missingLevels = missingLevels,
                    enabled = isEnabled,
                    score = (count * 10) + 5,
                })
            end
        end
    end

    table.sort(donors, function(a, b)
        local aMiss = (a.missingCount and a.missingCount > 0) and 1 or 0
        local bMiss = (b.missingCount and b.missingCount > 0) and 1 or 0
        if aMiss ~= bMiss then return aMiss > bMiss end
        if a.score ~= b.score then return a.score > b.score end
        return a.count > b.count
    end)

    return donors
end

function IE:ApplyDonorImport(donorKey, targetCharKey)
    local donors = self:DetectAvailableDonors(false, targetCharKey)
    local selected = nil
    if donorKey and donorKey ~= "" then
        local dKeyLower = donorKey:lower()
        for _, d in ipairs(donors) do
            if d.key:lower() == dKeyLower then
                selected = d
                break
            end
        end
    else
        selected = donors[1]
    end

    if not selected then
        local L = GetL()
        return nil, L["Donor Import No Data"] or "No third-party leveling data detected."
    end

    local converted = nil
    if selected.key == "AutoBiographer" then
        converted = self:ConvertAutoBiographerLevels(_G["AUTOBIOGRAPHER_LEVELS_CHAR"], _G["AUTOBIOGRAPHER_EVENTS_CHAR"], _G["AUTOBIOGRAPHER_CATALOGS_CHAR"])
    elseif selected.key == "JourneyTracker" then
        converted = self:ConvertJourneyTrackerLevels(_G["JourneyTrackerDB"])
    elseif selected.key == "RoadToSixty" then
        converted = self:ConvertRoadToSixtyLevels(_G["RoadToSixtyCharDB"])
    end

    if not converted or not next(converted) then
        local L = GetL()
        return nil, L["Donor Import No Data"] or "No third-party leveling data detected."
    end

    local sv = _G["XToLevelFDB"] or (XToLevel.db and XToLevel.db.sv)
    if not sv then
        local L = GetL()
        return nil, L["Import Err DB Not Loaded"] or "Database not loaded"
    end
    sv.char = sv.char or {}
    local svChar = sv.char

    local charKey = targetCharKey
    if not charKey or charKey == "" then
        charKey = (XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char)
            or (XToLevel.Config and XToLevel.Config.ResolveStableCharKey and XToLevel.Config:ResolveStableCharKey(svChar, UnitName("player")))
            or (UnitName("player") and (UnitName("player") .. " - " .. (GetRealmName() or "")))
            or "Unknown"
    end

    local cEntry = svChar[charKey]
    if not cEntry then
        cEntry = {
            info = {
                name = UnitName("player") or "Unknown",
                realm = GetRealmName() or "",
                class = (select and select(2, UnitClass("player"))) or "WARRIOR",
                race = (select and select(2, UnitRace("player"))) or "",
                level = (UnitLevel and UnitLevel("player")) or 1,
            },
            data = { levelHistory = {} },
        }
        svChar[charKey] = cEntry
    end
    cEntry.data = cEntry.data or {}
    cEntry.data.levelHistory = cEntry.data.levelHistory or {}
    local targetLH = cEntry.data.levelHistory

    local liveLH = nil
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
        XToLevel.db.char.data.levelHistory = XToLevel.db.char.data.levelHistory or {}
        liveLH = XToLevel.db.char.data.levelHistory
    end

    local added = 0
    for lvl, rec in pairs(converted) do
        local locRec = targetLH[lvl] or (liveLH and liveLH[lvl])
        if not locRec or locRec.estimated then
            local adopted = DeepCopyTable(rec)
            targetLH[lvl] = adopted
            if liveLH then liveLH[lvl] = adopted end
            added = added + 1
        end
    end

    if added > 0 then
        if cEntry.data then
            cEntry.data.donorImportCompleted = true
            cEntry.data.donorImportDeclined = false
        end
        if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
            XToLevel.db.char.data.donorImportCompleted = true
            XToLevel.db.char.data.donorImportDeclined = false
        end
    end

    if XToLevel.Config and XToLevel.Config.Verify then
        XToLevel.Config:Verify("runtime")
    end

    if XToLevel.Visualizer and XToLevel.Visualizer.MarkDetailsDirty then
        XToLevel.Visualizer:MarkDetailsDirty()
    end

    return { count = added, donor = selected.name }
end

local function SkinDialogBackdrop(f)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        f:SetBackdropColor(0.06, 0.06, 0.08, 0.98)
    end
end

function IE:CreateExportDialog()
    if self.exportDialog then return self.exportDialog end

    local L = GetL()
    local f = CreateFrame("Frame", "XToLevel_ExportDialog", UIParent, BackdropTemplateMixin and "BackdropTemplate")
    if UISpecialFrames then
        local found = false
        for _, n in ipairs(UISpecialFrames) do
            if n == "XToLevel_ExportDialog" then found = true break end
        end
        if not found then table.insert(UISpecialFrames, "XToLevel_ExportDialog") end
    end
    f:SetSize(580, 480)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    SkinDialogBackdrop(f)
    f:Hide()

    
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText(L["Export Title"] or "XToLevelF Export")
    f.title = title

    
    local btnTabImport = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    btnTabImport:SetSize(72, 22)
    btnTabImport:SetPoint("TOPRIGHT", -18, -12)
    btnTabImport:SetText(L["Import Tab"] or "Import")
    f.btnTabImport = btnTabImport

    local btnTabExport = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    btnTabExport:SetSize(72, 22)
    btnTabExport:SetPoint("RIGHT", btnTabImport, "LEFT", -4, 0)
    btnTabExport:SetText("|cFFFFD100" .. (L["Export Tab"] or "Export") .. "|r")
    f.btnTabExport = btnTabExport

    
    local btnClose = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    btnClose:SetSize(90, 24)
    btnClose:SetPoint("BOTTOMRIGHT", -18, 14)
    btnClose:SetText(L["Export Close"] or "Close")
    btnClose:SetScript("OnClick", function() f:Hide() end)
    f.btnClose = btnClose

    
    
    
    local exportPanel = CreateFrame("Frame", nil, f)
    exportPanel:SetAllPoints(f)
    f.exportPanel = exportPanel

    
    local scopeLabel = exportPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    scopeLabel:SetPoint("TOPLEFT", 18, -44)
    scopeLabel:SetText(L["Export Scope Label"] or "Scope:")

    f.selectedScope = "ALL"

    local function UpdateScopeButtons()
        local prefixAll = (f.selectedScope == "ALL") and "|cFFFFD100[x] " or "[ ] "
        local suffixAll = (f.selectedScope == "ALL") and "|r" or ""
        f.btnScopeAll:SetText(prefixAll .. (L["Export Scope All"] or "All") .. suffixAll)

        local prefixChar = (f.selectedScope == "CHAR") and "|cFFFFD100[x] " or "[ ] "
        local suffixChar = (f.selectedScope == "CHAR") and "|r" or ""
        f.btnScopeChar:SetText(prefixChar .. (L["Export Scope Char"] or "Character") .. suffixChar)

        local prefixLevels = (f.selectedScope == "LEVELS") and "|cFFFFD100[x] " or "[ ] "
        local suffixLevels = (f.selectedScope == "LEVELS") and "|r" or ""
        f.btnScopeLevels:SetText(prefixLevels .. (L["Export Scope Levels"] or "Levels") .. suffixLevels)

        if f.btnScopeGhost then
            local prefixGhost = (f.selectedScope == "GHOST") and "|cFFFFD100[x] " or "[ ] "
            local suffixGhost = (f.selectedScope == "GHOST") and "|r" or ""
            f.btnScopeGhost:SetText(prefixGhost .. (L["Export Scope Ghost"] or "Ghost Run") .. suffixGhost)
        end

        if f.btnScopeCSV then
            local prefixCSV = (f.selectedScope == "CSV") and "|cFFFFD100[x] " or "[ ] "
            local suffixCSV = (f.selectedScope == "CSV") and "|r" or ""
            f.btnScopeCSV:SetText(prefixCSV .. (L["Export Scope CSV"] or "CSV") .. suffixCSV)
        end

        if f.btnScopeMarkdown then
            local prefixMD = (f.selectedScope == "MARKDOWN") and "|cFFFFD100[x] " or "[ ] "
            local suffixMD = (f.selectedScope == "MARKDOWN") and "|r" or ""
            f.btnScopeMarkdown:SetText(prefixMD .. (L["Export Scope Markdown"] or "Markdown") .. suffixMD)
        end

        if f.selectedScope == "LEVELS" or f.selectedScope == "GHOST" or f.selectedScope == "CSV" or f.selectedScope == "MARKDOWN" then
            f.levelsInput:Show()
            f.levelsLabel:Show()
        else
            f.levelsInput:Hide()
            f.levelsLabel:Hide()
        end
    end

    local btnScopeAll = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnScopeAll:SetSize(56, 20)
    btnScopeAll:SetPoint("LEFT", scopeLabel, "RIGHT", 6, 0)
    btnScopeAll:SetScript("OnClick", function()
        f.selectedScope = "ALL"
        UpdateScopeButtons()
        f:Generate()
    end)
    f.btnScopeAll = btnScopeAll

    local btnScopeChar = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnScopeChar:SetSize(76, 20)
    btnScopeChar:SetPoint("LEFT", btnScopeAll, "RIGHT", 4, 0)
    btnScopeChar:SetScript("OnClick", function()
        f.selectedScope = "CHAR"
        UpdateScopeButtons()
        f:Generate()
    end)
    f.btnScopeChar = btnScopeChar

    local btnScopeLevels = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnScopeLevels:SetSize(66, 20)
    btnScopeLevels:SetPoint("LEFT", btnScopeChar, "RIGHT", 4, 0)
    btnScopeLevels:SetScript("OnClick", function()
        f.selectedScope = "LEVELS"
        UpdateScopeButtons()
        f:Generate()
    end)
    f.btnScopeLevels = btnScopeLevels

    local btnScopeGhost = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnScopeGhost:SetSize(80, 20)
    btnScopeGhost:SetPoint("LEFT", btnScopeLevels, "RIGHT", 4, 0)
    btnScopeGhost:SetScript("OnClick", function()
        f.selectedScope = "GHOST"
        UpdateScopeButtons()
        f:Generate()
    end)
    f.btnScopeGhost = btnScopeGhost

    local btnScopeCSV = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnScopeCSV:SetSize(56, 20)
    btnScopeCSV:SetPoint("LEFT", btnScopeGhost, "RIGHT", 4, 0)
    btnScopeCSV:SetScript("OnClick", function()
        f.selectedScope = "CSV"
        UpdateScopeButtons()
        f:Generate()
    end)
    f.btnScopeCSV = btnScopeCSV

    local btnScopeMarkdown = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnScopeMarkdown:SetSize(82, 20)
    btnScopeMarkdown:SetPoint("LEFT", btnScopeCSV, "RIGHT", 4, 0)
    btnScopeMarkdown:SetScript("OnClick", function()
        f.selectedScope = "MARKDOWN"
        UpdateScopeButtons()
        f:Generate()
    end)
    f.btnScopeMarkdown = btnScopeMarkdown

    
    local levelsLabel = exportPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    levelsLabel:SetPoint("TOPLEFT", 18, -72)
    levelsLabel:SetText(L["Export Levels Label"] or "Levels:")
    f.levelsLabel = levelsLabel

    local levelsInput = CreateFrame("EditBox", nil, exportPanel, "InputBoxTemplate")
    levelsInput:SetSize(140, 20)
    levelsInput:SetPoint("LEFT", levelsLabel, "RIGHT", 10, 0)
    levelsInput:SetAutoFocus(false)
    levelsInput:SetScript("OnEnterPressed", function(eb)
        eb:ClearFocus()
        f:Generate()
    end)
    f.levelsInput = levelsInput

    
    local statusText = exportPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("TOPLEFT", 18, -100)
    statusText:SetText("")
    f.statusText = statusText

    
    local scroll = CreateFrame("ScrollFrame", "XToLevel_ExportScroll", exportPanel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -122)
    scroll:SetPoint("BOTTOMRIGHT", -36, 46)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(510)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEscapePressed", function(eb) eb:ClearFocus() end)
    edit:SetScript("OnEditFocusGained", function(eb) eb:HighlightText() end)
    if edit.HookScript then
        edit:HookScript("OnMouseDown", function(eb) eb:SetFocus() end)
    else
        edit:SetScript("OnMouseDown", function(eb) eb:SetFocus() end)
    end
    scroll:SetScrollChild(edit)
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)
    f.edit = edit
    f.exportEdit = edit

    
    local btnGenerate = CreateFrame("Button", nil, exportPanel, "UIPanelButtonTemplate")
    btnGenerate:SetSize(100, 24)
    btnGenerate:SetPoint("BOTTOMLEFT", 18, 14)
    btnGenerate:SetText(L["Export Generate"] or "Generate")
    btnGenerate:SetScript("OnClick", function() f:Generate() end)
    f.btnGenerate = btnGenerate

    function f:Generate()
        local str, err = IE:ExportString(f.selectedScope, f.targetCharKey, f.levelsInput:GetText())
        if str then
            f.edit:SetText(str)
            local readyMsg
            if f.selectedScope == "GHOST" then
                readyMsg = L["Export Ghost Ready Hint"] or "Ghost Run ready. Click text and press Ctrl+C to copy."
            elseif f.selectedScope == "CSV" then
                readyMsg = L["Export CSV Ready Hint"] or "CSV split table ready. Click text and press Ctrl+C to copy."
            elseif f.selectedScope == "MARKDOWN" then
                readyMsg = L["Export Markdown Ready Hint"] or "Markdown split table ready. Click text and press Ctrl+C to copy."
            else
                readyMsg = L["Export Ready Hint"] or "Ready. Click text and press Ctrl+C to copy."
            end
            f.statusText:SetText(string.format("|cFF00FF00%s|r", readyMsg))
            f.edit:HighlightText()
        else
            f.edit:SetText("")
            local failFmt = L["Export Failed"] or "Export failed: %s"
            f.statusText:SetText(string.format("|cFFFF5555" .. failFmt .. "|r", err or ""))
        end
    end

    
    
    
    local importPanel = CreateFrame("Frame", nil, f)
    importPanel:SetAllPoints(f)
    f.importPanel = importPanel

    
    local hint = importPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 18, -44)
    hint:SetPoint("RIGHT", -18, 0)
    hint:SetJustifyH("LEFT")
    hint:SetText(L["Import Paste Hint"] or "Paste export string below, then choose Merge or Override:")

    
    local pasteBox = CreateFrame("Frame", "XToLevel_ImportPasteBox", importPanel, BackdropTemplateMixin and "BackdropTemplate")
    pasteBox:SetPoint("TOPLEFT", 18, -66)
    pasteBox:SetPoint("BOTTOMRIGHT", -18, 86)
    SkinDialogBackdrop(pasteBox)
    pasteBox:EnableMouse(true)
    f.importPasteBox = pasteBox

    
    local impScroll = CreateFrame("ScrollFrame", "XToLevel_ImportScroll", pasteBox, "UIPanelScrollFrameTemplate")
    impScroll:SetPoint("TOPLEFT", 10, -10)
    impScroll:SetPoint("BOTTOMRIGHT", -30, 10)
    impScroll:EnableMouse(true)
    f.importScroll = impScroll

    
    local placeholder = impScroll:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    placeholder:SetPoint("TOPLEFT", 2, -2)
    placeholder:SetPoint("RIGHT", -6, 0)
    placeholder:SetJustifyH("LEFT")
    placeholder:SetText(L["Import Placeholder"] or "Click anywhere in this box and press Ctrl+V to paste export string...")
    f.importPlaceholder = placeholder

    
    local impEdit = CreateFrame("EditBox", "XToLevel_ImportEdit", impScroll)
    impEdit:SetWidth(504)
    impEdit:SetMultiLine(true)
    impEdit:SetFontObject(ChatFontNormal)
    impEdit:SetAutoFocus(false)
    impEdit:SetScript("OnEscapePressed", function(eb) eb:ClearFocus() end)
    impEdit:SetScript("OnEditFocusGained", function(eb) eb:HighlightText() end)
    if impEdit.HookScript then
        impEdit:HookScript("OnMouseDown", function(eb) eb:SetFocus() end)
    else
        impEdit:SetScript("OnMouseDown", function(eb) eb:SetFocus() end)
    end
    impScroll:SetScrollChild(impEdit)
    f.importEdit = impEdit

    
    pasteBox:SetScript("OnMouseDown", function()
        impEdit:SetFocus()
    end)
    impScroll:SetScript("OnMouseDown", function()
        impEdit:SetFocus()
    end)

    
    local function HandleMouseWheel(delta)
        if impScroll.GetVerticalScroll and impScroll.GetVerticalScrollRange and impScroll.SetVerticalScroll then
            local cur = impScroll:GetVerticalScroll() or 0
            local max = impScroll:GetVerticalScrollRange() or 0
            local step = 20
            if delta > 0 then
                impScroll:SetVerticalScroll(math.max(0, cur - step))
            else
                impScroll:SetVerticalScroll(math.min(max, cur + step))
            end
        end
    end

    if impScroll.EnableMouseWheel then
        impScroll:EnableMouseWheel(true)
        impScroll:SetScript("OnMouseWheel", function(_, delta)
            HandleMouseWheel(delta)
        end)
    end
    if impEdit.EnableMouseWheel then
        impEdit:EnableMouseWheel(true)
        impEdit:SetScript("OnMouseWheel", function(_, delta)
            HandleMouseWheel(delta)
        end)
    end

    
    impEdit:SetScript("OnCursorChanged", function(eb, _, y, _, cursorHeight)
        if y and cursorHeight and impScroll.GetVerticalScroll and impScroll.GetHeight and impScroll.SetVerticalScroll then
            y = -y
            local offset = impScroll:GetVerticalScroll()
            if y < offset then
                impScroll:SetVerticalScroll(y)
            else
                y = y + (cursorHeight or 14) - impScroll:GetHeight()
                if y > offset then
                    impScroll:SetVerticalScroll(y)
                end
            end
        end
    end)

    
    impEdit:SetScript("OnTextChanged", function(eb)
        local text = eb:GetText() or ""

        if text == "" then
            eb.rawText = nil
            if f.importPlaceholder then f.importPlaceholder:Show() end
            f.importStatusText:SetText("")
            f.importConflictText:SetText("")
            if f.btnMerge then f.btnMerge:SetText(L["Import Merge"] or "Merge") end
            if f.btnOverride then f.btnOverride:Show() end
            return
        end

        if f.importPlaceholder then f.importPlaceholder:Hide() end

        
        eb.rawText = text

        local trimmed = string.match(text, "^%s*(.-)%s*$") or text
        local rawLen = #trimmed

        if string.sub(trimmed, 1, 6) == "!XTL1!" then
            local readyFmt = L["Import Payload Ready"] or "Payload detected (%d characters). Ready to Merge or Override."
            f.importStatusText:SetText(string.format("|cFF00FF00" .. readyFmt .. "|r", rawLen))
            if f.btnMerge then f.btnMerge:SetText(L["Import Merge"] or "Merge") end
            if f.btnOverride then f.btnOverride:Show() end
        elseif string.match(trimmed, "^!XTLF_GHOST:") then
            local readyFmt = L["Import Ghost Payload Ready"] or "Ghost Run payload detected (%d characters). Ready to Import."
            f.importStatusText:SetText(string.format("|cFF00FF00" .. readyFmt .. "|r", rawLen))
            if f.btnMerge then f.btnMerge:SetText(L["Import Ghost Button"] or "Import Ghost") end
            if f.btnOverride then f.btnOverride:Hide() end
        else
            local warnFmt = L["Import Warning Header"] or "Pasted %d characters. Warning: missing !XTL1! header."
            f.importStatusText:SetText(string.format("|cFFFFD100" .. warnFmt .. "|r", rawLen))
            if f.btnMerge then f.btnMerge:SetText(L["Import Merge"] or "Merge") end
            if f.btnOverride then f.btnOverride:Show() end
        end
    end)

    
    local impStatusText = importPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    impStatusText:SetPoint("TOPLEFT", pasteBox, "BOTTOMLEFT", 0, -8)
    impStatusText:SetPoint("RIGHT", -18, 0)
    impStatusText:SetJustifyH("LEFT")
    impStatusText:SetText("")
    f.importStatusText = impStatusText

    
    local conflictText = importPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    conflictText:SetPoint("TOPLEFT", impStatusText, "BOTTOMLEFT", 0, -4)
    conflictText:SetPoint("RIGHT", -18, 0)
    conflictText:SetJustifyH("LEFT")
    conflictText:SetText("")
    f.importConflictText = conflictText

    local function RunImport(mode)
        local raw = (f.importEdit and f.importEdit.rawText)
        if not raw or raw == "" then
            raw = (f.importEdit and f.importEdit:GetText()) or ""
        end
        f.importStatusText:SetText(L["Import Validating"] or "Validating and importing...")
        f.importConflictText:SetText("")

        local res, err = IE:ApplyImportString(raw, mode)
        if not res then
            local failFmt = L["Import Failed"] or "Import failed: %s"
            f.importStatusText:SetText(string.format("|cFFFF5555" .. failFmt .. "|r", err or ""))
            return
        end

        if res.isGhost then
            local succFmt = L["Import Ghost Success"] or "Ghost Run '%s' (Levels %s) imported successfully."
            f.importStatusText:SetText(string.format("|cFF00FF00" .. succFmt .. "|r", res.runName or res.runId, tostring(res.levelRange or "")))
            f.importConflictText:SetText(L["Import Ghost Active Added"] or "Added to active ghost targets.")
            if XToLevel.GhostRace and XToLevel.GhostRace.RebuildActiveCurves then
                XToLevel.GhostRace:RebuildActiveCurves(true)
            end
            if XToLevel.Average and XToLevel.Average.Update then
                XToLevel.Average:Update()
            end
            return
        end

        local totalLevels = (res.levelsAdded or 0) + (res.levelsUpdated or 0)
        local totalChars = (res.charsAdded or 0) + (res.charsMerged or 0) + (res.charsOverwritten or 0)
        local succFmt = L["Import Success Details"] or "Import successful: %d characters, %d levels processed."
        f.importStatusText:SetText(string.format("|cFF00FF00" .. succFmt .. "|r", totalChars, totalLevels))

        if res.conflicts and #res.conflicts > 0 then
            local cf = res.conflicts[1]
            local conflictFmt = L["Import Conflict Details"] or "Conflict: %s Level %d local time %ds vs imported %ds (skipped)."
            local cMsg = string.format("|cFFFFD100" .. conflictFmt .. "|r", cf.char, cf.level, cf.localTime, cf.importedTime)
            if #res.conflicts > 1 then
                local moreFmt = L["Import More Conflicts"] or "(+%d more conflicts)"
                cMsg = cMsg .. " " .. string.format(moreFmt, #res.conflicts - 1)
            end
            f.importConflictText:SetText(cMsg)
        end
    end

    local btnMerge = CreateFrame("Button", nil, importPanel, "UIPanelButtonTemplate")
    btnMerge:SetSize(110, 24)
    btnMerge:SetPoint("BOTTOMLEFT", 18, 14)
    btnMerge:SetText(L["Import Merge"] or "Merge")
    btnMerge:SetScript("OnClick", function() RunImport("MERGE") end)
    f.btnMerge = btnMerge

    local btnOverride = CreateFrame("Button", nil, importPanel, "UIPanelButtonTemplate")
    btnOverride:SetSize(110, 24)
    btnOverride:SetPoint("LEFT", btnMerge, "RIGHT", 10, 0)
    btnOverride:SetText("|cFFFF5555" .. (L["Import Override"] or "Override") .. "|r")
    btnOverride:SetScript("OnClick", function()
        RunImport("OVERRIDE")
    end)
    f.btnOverride = btnOverride

    local btnClear = CreateFrame("Button", nil, importPanel, "UIPanelButtonTemplate")
    btnClear:SetSize(80, 24)
    btnClear:SetPoint("LEFT", btnOverride, "RIGHT", 10, 0)
    btnClear:SetText(L["Import Clear"] or "Clear")
    btnClear:SetScript("OnClick", function()
        if f.importEdit then
            f.importEdit.rawText = nil
            f.importEdit:SetText("")
            f.importEdit:SetFocus()
        end
        if f.importScroll and f.importScroll.SetVerticalScroll then
            f.importScroll:SetVerticalScroll(0)
        end
        if f.importPlaceholder then f.importPlaceholder:Show() end
        if f.importStatusText then f.importStatusText:SetText("") end
        if f.importConflictText then f.importConflictText:SetText("") end
        if f.btnMerge then f.btnMerge:SetText(L["Import Merge"] or "Merge") end
        if f.btnOverride then f.btnOverride:Show() end
    end)
    f.btnClear = btnClear

    local btnDonor = CreateFrame("Button", nil, importPanel, "UIPanelButtonTemplate")
    btnDonor:SetSize(140, 24)
    btnDonor:SetPoint("RIGHT", f.btnClose, "LEFT", -8, 0)
    btnDonor:SetText(L["Donor Import Scan Button"] or "Import From Addons")
    btnDonor:SetScript("OnClick", function()
        local donors = IE:DetectAvailableDonors()
        if not donors or #donors == 0 then
            if f.importStatusText then
                f.importStatusText:SetText(L["Donor Import No Data"] or "No third-party data found.")
            end
            return
        end
        local best = donors[1]
        local res, err = IE:ApplyDonorImport(best.key)
        if res then
            if f.importStatusText then
                local succFmt = L["Donor Import Success Chat"] or "Successfully imported %d levels from %s."
                f.importStatusText:SetText(string.format(succFmt, res.count, res.donor))
            end
            if f.importEdit then f.importEdit:SetText("") end
            if f.importConflictText then f.importConflictText:SetText("") end
        else
            if f.importStatusText then
                f.importStatusText:SetText(err or "Failed")
            end
        end
    end)
    f.btnDonor = btnDonor

    
    
    
    function f:SetTab(tab)
        local L = GetL()
        f.activeTab = tab or "EXPORT"
        if f.activeTab == "EXPORT" then
            f.title:SetText(L["Export Title"] or "XToLevelF Export")
            f.btnTabExport:SetText("|cFFFFD100" .. (L["Export Tab"] or "Export") .. "|r")
            f.btnTabImport:SetText(L["Import Tab"] or "Import")
            f.exportPanel:Show()
            f.importPanel:Hide()
        else
            f.title:SetText(L["Import Title"] or "XToLevelF Import")
            f.btnTabExport:SetText(L["Export Tab"] or "Export")
            f.btnTabImport:SetText("|cFFFFD100" .. (L["Import Tab"] or "Import") .. "|r")
            f.exportPanel:Hide()
            f.importPanel:Show()
            if f.importEdit then
                f.importEdit:SetFocus()
            end
        end
    end

    btnTabExport:SetScript("OnClick", function() f:SetTab("EXPORT") end)
    btnTabImport:SetScript("OnClick", function() f:SetTab("IMPORT") end)

    f:SetTab("EXPORT")

    f.UpdateScopeButtons = UpdateScopeButtons
    self.exportDialog = f
    self.importDialog = f
    return f
end

function IE:CreateImportDialog()
    return self:CreateExportDialog()
end

function IE:OpenExportDialog(scope, targetCharKey, selectedLevels)
    local f = self:CreateExportDialog()
    f:SetTab("EXPORT")
    f.selectedScope = scope or "ALL"
    f.targetCharKey = targetCharKey
    if type(selectedLevels) == "string" then
        f.levelsInput:SetText(selectedLevels)
    elseif type(selectedLevels) == "table" then
        local lvls = {}
        for l, on in pairs(selectedLevels) do
            if on then table.insert(lvls, l) end
        end
        table.sort(lvls)
        f.levelsInput:SetText(table.concat(lvls, ", "))
    else
        f.levelsInput:SetText("")
    end

    f:UpdateScopeButtons()
    f:Generate()
    f:Show()
end

function IE:OpenImportDialog()
    local f = self:CreateExportDialog()
    f:SetTab("IMPORT")
    if f.importEdit then
        f.importEdit.rawText = nil
        f.importEdit:SetText("")
        f.importEdit:SetFocus()
    end
    if f.importScroll and f.importScroll.SetVerticalScroll then
        f.importScroll:SetVerticalScroll(0)
    end
    if f.importPlaceholder then f.importPlaceholder:Show() end
    if f.importStatusText then f.importStatusText:SetText("") end
    if f.importConflictText then f.importConflictText:SetText("") end
    if f.btnMerge then f.btnMerge:SetText(L["Import Merge"] or "Merge") end
    if f.btnOverride then f.btnOverride:Show() end
    f:Show()
end
