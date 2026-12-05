

local _, addonTable = ...
local ns = addonTable or (XToLevel and XToLevel._ns) or {}

local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end
})

XToLevel = XToLevel or {}
XToLevel.DeathMarks = {}

local DM = XToLevel.DeathMarks

local VISIBILITY_FLAG = { [1] = 0, [2] = 1, [3] = 2, [4] = 3 }
local VISIBILITY_NONE = 1
local VISIBILITY_DEFAULT = 2

function DM:GetVisibility()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local v = cfg and cfg.visibility
    if type(v) ~= "number" or v < 1 or v > 4 then
        return VISIBILITY_DEFAULT
    end
    return v
end

function DM:IsPlayerAtMaxLevel()
    local P = XToLevel.Player
    if not P or not P.GetMaxLevel then return false end

    local level = P.level
    
    
    
    if type(level) ~= "number" or level <= 0 then
        if UnitLevel then
            local ok, v = pcall(UnitLevel, "player")
            if ok and not (issecretvalue and issecretvalue(v)) then level = v end
        end
    end
    if type(level) ~= "number" or level <= 0 then return false end

    local ok, maxLevel = pcall(P.GetMaxLevel, P)
    if not ok or type(maxLevel) ~= "number" or maxLevel <= 0 then return false end

    return level >= maxLevel
end

function DM:IsSuppressedByMaxLevel()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg or cfg.hideOnMaxLevel ~= true then return false end
    return self:IsPlayerAtMaxLevel()
end

function DM:IsFeatureEnabled()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if cfg and cfg.enabled == false then return false end
    if self:IsSuppressedByMaxLevel() then return false end
    return true
end

function DM:ShouldRecordDeaths()
    if self:IsSuppressedByMaxLevel() then return false end
    return true
end

local hbdp = LibStub and LibStub("HereBeDragons-Pins-2.0", true)

DM.SOUNDS = {
    [1] = { nameKey = "DM Sound Raid Warning", id = 8959, kit = "RAID_WARNING" },
    [2] = { nameKey = "DM Sound Murloc Aggro", id = 416, kit = "MURLOC_AGGRO" },
    [3] = { nameKey = "DM Sound Alarm Bell", id = 11771, kit = "ALARM_CLOCK_WARNING_3" },
    [4] = { nameKey = "DM Sound Ready Check", id = 8960, kit = "READY_CHECK" },
}

local deathMarkTooltip = nil
local RemoveWorldMapPins = nil
local RemoveMinimapPins = nil

local spatialIndex = {}         
local zoneNameToMapID = {}      
local activeCooldowns = {}      
local activeInRange = {}        
local tickerHandle = nil        
local discoveredZonesCache = nil 
local menuFrame = nil           
if CreateFrame then
    menuFrame = CreateFrame("Frame", "XToLevel_DeathSpotMenu", UIParent, "UIDropDownMenuTemplate")
end

function DM:GetMapIDForZone(zoneName)
    if not zoneName or zoneName == "" or zoneName == "Unknown" then return nil end
    local cached = zoneNameToMapID[zoneName]
    if cached ~= nil then return cached or nil end

    if C_Map and C_Map.GetMapInfo then
        local curMap = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        if curMap then
            local info = C_Map.GetMapInfo(curMap)
            if info and info.name and info.name == zoneName then
                zoneNameToMapID[zoneName] = curMap
                return curMap
            end
        end
        
        for id = 1, 2500 do
            local info = C_Map.GetMapInfo(id)
            if info and info.name and info.name == zoneName then
                if info.mapType == 3 or not zoneNameToMapID[zoneName] then
                    zoneNameToMapID[zoneName] = id
                    if info.mapType == 3 then break end
                end
            end
        end
    end
    if zoneNameToMapID[zoneName] == nil then
        zoneNameToMapID[zoneName] = false
    end
    return zoneNameToMapID[zoneName] or nil
end

function DM:GetMapWorldSize(mapID)
    self.worldSizeCache = self.worldSizeCache or {}
    local cached = mapID and self.worldSizeCache[mapID]
    if cached then return cached[1], cached[2] end

    local w, h = nil, nil
    
    
    
    
    if mapID and XToLevel.Lib and XToLevel.Lib.CAPS and XToLevel.Lib.CAPS.mapWorldSize then
        local mw, mh = C_Map.GetMapWorldSize(mapID)
        if mw and mh and mw > 0 and mh > 0 then
            w, h = mw, mh
            self.worldSizeCache[mapID] = { w, h }
        end
    elseif mapID and C_Map and C_Map.GetMapWorldSize then
        local ok, mw, mh = pcall(C_Map.GetMapWorldSize, mapID)
        if ok and type(mw) == "number" and type(mh) == "number" and mw > 0 and mh > 0 then
            w, h = mw, mh
            self.worldSizeCache[mapID] = { w, h }
        end
    end

    if not w or not h then
        
        
        return 2000, 1333
    end

    return w, h
end

function DM:ComputeDistanceYardsSquared(mapID, x1, y1, x2, y2)
    local nx1 = (x1 > 1) and (x1 / 100) or x1
    local ny1 = (y1 > 1) and (y1 / 100) or y1
    local nx2 = (x2 > 1) and (x2 / 100) or x2
    local ny2 = (y2 > 1) and (y2 / 100) or y2

    local w, h = self:GetMapWorldSize(mapID)

    local dx = (nx2 - nx1) * w
    local dy = (ny2 - ny1) * h
    return dx * dx + dy * dy
end

function DM:ComputeDistanceYards(mapID, x1, y1, x2, y2)
    return math.sqrt(self:ComputeDistanceYardsSquared(mapID, x1, y1, x2, y2))
end

function DM:IsDefaultExcludedLocation(mapID)
    
    local isInstance, instanceType = false, "none"
    if IsInInstance then
        isInstance, instanceType = IsInInstance()
    end
    if isInstance and instanceType and instanceType ~= "none" then
        return true, instanceType
    end

    if C_Map and C_Map.GetMapInfo and mapID then
        local info = C_Map.GetMapInfo(mapID)
        if info then
            
            if info.mapType == 4 or info.mapType == 5 then
                return true, "instance"
            end
        end
    end

    return false
end

function DM:IsZoneExcluded(mapID, zoneName)
    if self:IsDefaultExcludedLocation(mapID) then
        return true, "Default: Instance / Battleground"
    end

    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local exZones = cfg and cfg.excludedZones
    if not exZones then return false end

    if mapID and exZones[mapID] then return true, exZones[mapID] end
    if zoneName and exZones[zoneName] then return true, exZones[zoneName] end
    return false
end

function DM:SetZoneExcluded(mapID, zoneName, excluded)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg then return end
    if type(cfg.excludedZones) ~= "table" then cfg.excludedZones = {} end

    if not zoneName and mapID and C_Map and C_Map.GetMapInfo then
        local info = C_Map.GetMapInfo(mapID)
        if info then zoneName = info.name end
    end
    zoneName = zoneName or ("Zone " .. tostring(mapID))

    if excluded then
        cfg.excludedZones[mapID] = zoneName
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF3333[XToLevelF]|r |cFFFF9933Excluded %s from Death Marks.|r", zoneName))
        end
    else
        cfg.excludedZones[mapID] = nil
        if zoneName then cfg.excludedZones[zoneName] = nil end
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF3333[XToLevelF]|r |cFF00FF00Re-included %s in Death Marks.|r", zoneName))
        end
    end
    self:InvalidateCache()
end

function DM:GetDiscoveredZonesList()
    if discoveredZonesCache then return discoveredZonesCache end
    discoveredZonesCache = {}
    if C_Map and C_Map.GetMapInfo then
        for id = 1, 2500 do
            local info = C_Map.GetMapInfo(id)
            
            if info and info.mapType == 3 and info.name and info.name ~= "" then
                discoveredZonesCache[id] = info.name
            end
        end
    end
    return discoveredZonesCache
end

function DM:GetExcludedZonesDisplayList()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local exZones = cfg and cfg.excludedZones or {}
    local res = {}
    for id, name in pairs(exZones) do
        res[id] = tostring(name)
    end
    return res
end

function DM:GetSpotKey(mapID, x, y)
    return string.format("%d_%.1f_%.1f", tonumber(mapID) or 0, tonumber(x) or 0, tonumber(y) or 0)
end

function DM:IsSpotIgnored(mapID, x, y)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local ignored = cfg and cfg.ignoredDeathSpots
    if not ignored or not mapID or not x or not y then return false end

    local key = self:GetSpotKey(mapID, x, y)
    if ignored[key] then return true, key, ignored[key] end

    for spotKey, sp in pairs(ignored) do
        if sp.mapID == mapID then
            local radius = sp.radius or 30
            if self:ComputeDistanceYardsSquared(mapID, x, y, sp.x, sp.y) <= (radius * radius) then
                return true, spotKey, sp
            end
        end
    end
    return false
end

function DM:IgnoreSpot(mapID, x, y, zoneName, radius)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg then return end
    if type(cfg.ignoredDeathSpots) ~= "table" then cfg.ignoredDeathSpots = {} end

    local key = self:GetSpotKey(mapID, x, y)
    cfg.ignoredDeathSpots[key] = {
        mapID = mapID,
        x = x,
        y = y,
        radius = radius or 30,
        zone = zoneName or "Unknown",
        timestamp = time(),
    }
    self:InvalidateCache()
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF3333[XToLevelF]|r |cFFFFD100Ignored proximity alerts for Death Spot in %s (30 yd range).|r", zoneName or "this area"))
    end
end

function DM:UnignoreSpot(mapID, x, y)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg or not cfg.ignoredDeathSpots then return end

    local key = self:GetSpotKey(mapID, x, y)
    if cfg.ignoredDeathSpots[key] then
        cfg.ignoredDeathSpots[key] = nil
        self:InvalidateCache()
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Unignored proximity alerts for Death Spot.|r")
        end
        return true
    end

    for k, sp in pairs(cfg.ignoredDeathSpots) do
        local radius = sp.radius or 30
        if sp.mapID == mapID and self:ComputeDistanceYardsSquared(mapID, x, y, sp.x, sp.y) <= (radius * radius) then
            cfg.ignoredDeathSpots[k] = nil
            self:InvalidateCache()
            if DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Unignored proximity alerts for Death Spot.|r")
            end
            return true
        end
    end
    return false
end

function DM:ClearIgnoredSpots()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if cfg then
        cfg.ignoredDeathSpots = {}
        self:InvalidateCache()
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Cleared all ignored death spots.|r")
        end
        self:RefreshMap()
    end
end

function DM:IsLocationBanned(mapID, x, y)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local banned = cfg and cfg.bannedDeathSpots
    if not banned or not mapID or not x or not y then return false end

    local key = self:GetSpotKey(mapID, x, y)
    if banned[key] then return true, key, banned[key] end

    for spotKey, sp in pairs(banned) do
        if sp.mapID == mapID then
            local dist = self:ComputeDistanceYards(mapID, x, y, sp.x, sp.y)
            if dist <= (sp.radius or 30) then
                return true, spotKey, sp
            end
        end
    end
    return false
end

function DM:BanSpot(mapID, x, y, zoneName, radius)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg then return end
    if type(cfg.bannedDeathSpots) ~= "table" then cfg.bannedDeathSpots = {} end

    local key = self:GetSpotKey(mapID, x, y)
    cfg.bannedDeathSpots[key] = {
        mapID = mapID,
        x = x,
        y = y,
        radius = radius or 30,
        zone = zoneName or "Unknown",
        timestamp = time(),
    }
    self:InvalidateCache()
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF3333[XToLevelF]|r |cFFFF5555Banned Death Spot in %s (30 yd range). Future deaths will not create Death Marks.|r", zoneName or "this area"))
    end
end

function DM:UnbanSpot(mapID, x, y)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg or not cfg.bannedDeathSpots then return end

    local key = self:GetSpotKey(mapID, x, y)
    if cfg.bannedDeathSpots[key] then
        cfg.bannedDeathSpots[key] = nil
        self:InvalidateCache()
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Unbanned Death Spot. Future deaths will create Death Marks.|r")
        end
        return true
    end

    for k, sp in pairs(cfg.bannedDeathSpots) do
        if sp.mapID == mapID and self:ComputeDistanceYards(mapID, x, y, sp.x, sp.y) <= (sp.radius or 30) then
            cfg.bannedDeathSpots[k] = nil
            self:InvalidateCache()
            if DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Unbanned Death Spot.|r")
            end
            return true
        end
    end
    return false
end

function DM:ClearBannedSpots()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if cfg then
        cfg.bannedDeathSpots = {}
        self:InvalidateCache()
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Cleared all banned death spots.|r")
        end
        self:RefreshMap()
    end
end

function DM:IsSpotRemoved(mapID, x, y)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local removed = cfg and cfg.removedDeathSpots
    if not removed or not mapID or not x or not y then return false end

    local key = self:GetSpotKey(mapID, x, y)
    if removed[key] then return true, key, removed[key] end

    for spotKey, sp in pairs(removed) do
        if sp.mapID == mapID then
            local radius = sp.radius or 35
            if self:ComputeDistanceYardsSquared(mapID, x, y, sp.x, sp.y) <= (radius * radius) then
                return true, spotKey, sp
            end
        end
    end
    return false
end

function DM:RemoveSpot(mapID, x, y, zoneName, radius)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg then return end
    if type(cfg.removedDeathSpots) ~= "table" then cfg.removedDeathSpots = {} end

    local key = self:GetSpotKey(mapID, x, y)
    cfg.removedDeathSpots[key] = {
        mapID = mapID,
        x = x,
        y = y,
        radius = radius or 35,
        zone = zoneName or "Unknown",
        timestamp = time(),
    }
    self:InvalidateCache()
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cFFFF3333[XToLevelF]|r |cFFFF5555Removed Death Mark in %s.|r", zoneName or "this area"))
    end
end

function DM:RestoreSpot(mapID, x, y)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg or not cfg.removedDeathSpots then return end

    local key = self:GetSpotKey(mapID, x, y)
    if cfg.removedDeathSpots[key] then
        cfg.removedDeathSpots[key] = nil
        self:InvalidateCache()
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Restored Death Mark.|r")
        end
        return true
    end

    for k, sp in pairs(cfg.removedDeathSpots) do
        local radius = sp.radius or 35
        if sp.mapID == mapID and self:ComputeDistanceYardsSquared(mapID, x, y, sp.x, sp.y) <= (radius * radius) then
            cfg.removedDeathSpots[k] = nil
            self:InvalidateCache()
            if DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Restored Death Mark.|r")
            end
            return true
        end
    end
    return false
end

local function DeathCoords(d)
    if type(d) ~= "table" then return nil, nil end
    local c = d.coords
    if type(c) == "table" then
        return tonumber(c.x), tonumber(c.y)
    end
    if type(c) == "string" then
        local sx, sy = c:match("([%d%.]+)%s*,%s*([%d%.]+)")
        return tonumber(sx), tonumber(sy)
    end
    return nil, nil
end

local function UnmarkRemovedDeaths(predicate)
    local function unmarkDeaths(deaths)
        if type(deaths) ~= "table" then return end
        for _, d in ipairs(deaths) do
            if d.removedByDeathMark then
                local keep = true
                if predicate then
                    local x, y = DeathCoords(d)
                    keep = predicate(d.mapID, x, y) and true or false
                end
                if keep then
                    d.removedByDeathMark = nil
                end
            end
        end
    end

    local svChar1 = XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char
    local svChar2 = _G["XToLevelFDB"] and _G["XToLevelFDB"].char
    for _, sv in ipairs({ svChar1, svChar2 }) do
        if type(sv) == "table" then
            for _, cEntry in pairs(sv) do
                if cEntry and cEntry.data then
                    if cEntry.data.levelData then unmarkDeaths(cEntry.data.levelData.deaths) end
                    if cEntry.data.levelHistory then
                        for _, lData in pairs(cEntry.data.levelHistory) do
                            unmarkDeaths(lData.deaths)
                        end
                    end
                end
            end
        end
    end
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
        local cData = XToLevel.db.char.data
        if cData.levelData then unmarkDeaths(cData.levelData.deaths) end
        if cData.levelHistory then
            for _, lData in pairs(cData.levelHistory) do
                unmarkDeaths(lData.deaths)
            end
        end
    end
end

function DM:ClearRemovedSpots()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if cfg then
        cfg.removedDeathSpots = {}
    end

    
    UnmarkRemovedDeaths(nil)

    self:InvalidateCache()
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF3333[XToLevelF]|r |cFF00FF00Cleared all removed Death Marks (all marks restored).|r")
    end
    self:RefreshMap()
end

local MANAGED_KINDS = {
    { kind = "banned", field = "bannedDeathSpots" },
    { kind = "ignored", field = "ignoredDeathSpots" },
    { kind = "removed", field = "removedDeathSpots" },
}

function DM:GetManagedSpots()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    local result = {}
    if not cfg then return result end

    for _, entry in ipairs(MANAGED_KINDS) do
        local list = cfg[entry.field]
        if type(list) == "table" then
            for key, sp in pairs(list) do
                if type(sp) == "table" then
                    result[#result + 1] = {
                        kind = entry.kind,
                        key = key,
                        mapID = sp.mapID,
                        x = tonumber(sp.x) or 0,
                        y = tonumber(sp.y) or 0,
                        zone = sp.zone or "Unknown",
                        radius = sp.radius,
                        timestamp = sp.timestamp or 0,
                    }
                end
            end
        end
    end

    
    
    local KIND_RANK = { banned = 1, ignored = 2, removed = 3 }
    table.sort(result, function(a, b)
        if a.zone ~= b.zone then return a.zone < b.zone end
        if a.x ~= b.x then return a.x < b.x end
        if a.y ~= b.y then return a.y < b.y end
        return (KIND_RANK[a.kind] or 9) < (KIND_RANK[b.kind] or 9)
    end)

    return result
end

function DM:ClearSpotByKey(kind, key)
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg or not kind or key == nil then return false end

    local field
    for _, entry in ipairs(MANAGED_KINDS) do
        if entry.kind == kind then
            field = entry.field
            break
        end
    end
    if not field then return false end

    local list = cfg[field]
    if type(list) ~= "table" or list[key] == nil then return false end

    local sp = list[key]
    local zoneName = (type(sp) == "table" and sp.zone) or nil
    local mapID = (type(sp) == "table" and sp.mapID) or nil
    local sx = (type(sp) == "table" and tonumber(sp.x)) or nil
    local sy = (type(sp) == "table" and tonumber(sp.y)) or nil
    local radius = (type(sp) == "table" and sp.radius) or nil

    list[key] = nil

    
    
    
    
    if kind == "removed" then
        UnmarkRemovedDeaths(function(dMapID, dx, dy)
            if not mapID or dMapID ~= mapID then return false end
            if not dx or not dy or not sx or not sy then return false end
            return self:ComputeDistanceYards(mapID, dx, dy, sx, sy) <= (radius or 35)
        end)
    end

    self:InvalidateCache()
    self:RefreshMap()

    local MSG = {
        banned = "|cFFFF3333[XToLevelF]|r |cFF00FF00Unbanned Death Spot in %s.|r",
        ignored = "|cFFFF3333[XToLevelF]|r |cFF00FF00Unignored proximity alerts for Death Spot in %s.|r",
        removed = "|cFFFF3333[XToLevelF]|r |cFF00FF00Restored Death Mark in %s.|r",
    }
    if DEFAULT_CHAT_FRAME and MSG[kind] then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(MSG[kind], zoneName or "this area"))
    end

    return true
end

local manageFrame = nil      
local manageRowPool = {}     

local MANAGER_ROW_H = 18     
local MANAGER_SECTION_H = 132

local MANAGER_SECTIONS = {
    { kind = "banned",  titleKey = "DM Manager Banned",  clearKey = "DM Manager Clear All Banned",    clearFn = "ClearBannedSpots",  actionKey = "DM Manager Unban" },
    { kind = "ignored", titleKey = "DM Manager Ignored", clearKey = "DM Manager Clear All Ignored",   clearFn = "ClearIgnoredSpots", actionKey = "DM Manager Unignore" },
    { kind = "removed", titleKey = "DM Manager Removed", clearKey = "DM Manager Restore All Removed", clearFn = "ClearRemovedSpots",  actionKey = "DM Manager Restore" },
}

function DM:RefreshManageFrame()
    if not manageFrame then return end
    self:RebuildManageRows()
end

local function BuildManageFrame()
    if manageFrame then
        return manageFrame
    end
    if not CreateFrame or not UIParent then
        return nil
    end

    local f = CreateFrame("Frame", "XToLevelDeathSpotManager", UIParent, "BackdropTemplate")
    _G["XToLevelDeathSpotManager"] = f
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 5, right = 5, top = 5, bottom = 5 },
        })
        if f.SetBackdropColor then
            f:SetBackdropColor(0, 0, 0, 0.95)
        end
    end
    local solidBg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    solidBg:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -5)
    solidBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 5)
    if solidBg.SetColorTexture then
        solidBg:SetColorTexture(0, 0, 0, 0.95)
    end

    f:SetSize(560, 520)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    if f.SetToplevel then f:SetToplevel(true) end
    f:EnableMouse(true)
    f:SetMovable(true)
    if f.EnableDrag then f:EnableDrag(true) end
    if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end
    f:SetScript("OnDragStart", function(self) if self.StartMoving then self:StartMoving() end end)
    f:SetScript("OnDragStop", function(self) if self.StopMovingOrSizing then self:StopMovingOrSizing() end end)
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end

    if f.EnableEscape then f:EnableEscape(true) end
    if f.SetScript then
        pcall(f.SetScript, f, "OnEscapePressed", function() DM:HideManageMarksDialog() end)
    end
    local origGetScript = f.GetScript
    function f:GetScript(script)
        if script == "OnEscapePressed" then
            local s
            if origGetScript then
                local ok, res = pcall(origGetScript, self, script)
                if ok and res then s = res end
            end
            return s or function() DM:HideManageMarksDialog() end
        end
        if origGetScript then
            return origGetScript(self, script)
        end
    end

    if UISpecialFrames then
        local found = false
        for _, name in ipairs(UISpecialFrames) do
            if name == "XToLevelDeathSpotManager" then found = true break end
        end
        if not found then
            table.insert(UISpecialFrames, "XToLevelDeathSpotManager")
        end
    end
    f:Hide()

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    if title.SetFont then
        pcall(title.SetFont, title, "Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
    end
    title:SetPoint("TOP", f, "TOP", 0, -16)
    title:SetText(L["DM Manager Title"])

    if CreateFrame then
        local close = CreateFrame("Button", "XToLevelDeathSpotManagerClose", f, "UIPanelCloseButton")
        close:SetSize(32, 32)
        close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
        close:SetFrameLevel(f:GetFrameLevel() + 10)
        close:SetScript("OnClick", function() DM:HideManageMarksDialog() end)
        f.closeButton = close
        close:Show()
    end

    f.sections = {}
    local yTop = -46
    for idx, sec in ipairs(MANAGER_SECTIONS) do
        local y = yTop - ((idx - 1) * MANAGER_SECTION_H)

        local header = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        header:SetPoint("TOPLEFT", f, "TOPLEFT", 30, y)
        header:SetText(L[sec.titleKey])
        header._baseText = L[sec.titleKey]

        local clearBtn = CreateFrame("Button", "XToLevelDeathSpotManagerClearBtn" .. idx, f, "UIPanelButtonTemplate")
        clearBtn:SetSize(140, 22)
        clearBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, y + 4)
        clearBtn:SetFrameLevel(f:GetFrameLevel() + 5)
        clearBtn:SetText(L[sec.clearKey])
        clearBtn:SetScript("OnClick", function()
            local fn = DM[sec.clearFn]
            if fn then fn(DM) end
            DM:RefreshManageFrame()
        end)

        local scroll = CreateFrame("ScrollFrame", "XToLevelDeathSpotManagerScroll" .. idx, f, "UIPanelScrollFrameTemplate")
        scroll:SetSize(500, MANAGER_SECTION_H - 26)
        scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 30, y - 20)

        local holder = CreateFrame("Frame", nil, scroll)
        holder:SetSize(470, 1)
        scroll:SetScrollChild(holder)

        f.sections[idx] = { header = header, clearBtn = clearBtn, scroll = scroll, holder = holder, rows = {}, rowCount = 0 }
    end

    local closeBtn = CreateFrame("Button", "XToLevelDeathSpotManagerBottomClose", f, "UIPanelButtonTemplate")
    closeBtn:SetSize(100, 24)
    closeBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 20)
    closeBtn:SetFrameLevel(f:GetFrameLevel() + 10)
    closeBtn:SetText(L["DM Manager Close"])
    closeBtn:SetScript("OnClick", function() DM:HideManageMarksDialog() end)
    closeBtn:Show()
    f.bottomCloseButton = closeBtn

    local resetBtn = CreateFrame("Button", "XToLevelDeathSpotManagerResetBtn", f, "UIPanelButtonTemplate")
    resetBtn:SetSize(120, 24)
    resetBtn:SetPoint("RIGHT", closeBtn, "LEFT", -12, 0)
    resetBtn:SetFrameLevel(f:GetFrameLevel() + 10)
    resetBtn:SetText(L["DM Manager Reset All"])
    resetBtn:Show()
    f.resetButton = resetBtn
    resetBtn:SetScript("OnClick", function()
        
        
        if StaticPopupDialogs and StaticPopup_Show then
            StaticPopupDialogs["XTOLEVEL_DM_RESET_ALL"] = {
                text = L["DM Manager Reset Confirm"],
                button1 = YES,
                button2 = NO,
                OnAccept = function()
                    DM:ClearBannedSpots()
                    DM:ClearIgnoredSpots()
                    DM:ClearRemovedSpots()
                    DM:RefreshManageFrame()
                end,
                OnCancel = function() end,
            }
            StaticPopup_Show("XTOLEVEL_DM_RESET_ALL")
        else
            DM:ClearBannedSpots()
            DM:ClearIgnoredSpots()
            DM:ClearRemovedSpots()
            DM:RefreshManageFrame()
        end
    end)

    manageFrame = f
    return f
end

local manageRowCounter = 0

local function AcquireManageRow(parent)
    local row = table.remove(manageRowPool)
    if row then
        row:SetParent(parent)
        return row
    end

    row = CreateFrame("Button", nil, parent)
    row:SetSize(470, MANAGER_ROW_H)

    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.label:SetPoint("LEFT", 2, 0)
    row.label:SetJustifyH("LEFT")

    row.date = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.date:SetPoint("RIGHT", -76, 0)

    manageRowCounter = manageRowCounter + 1
    row.action = CreateFrame("Button", "XToLevelDeathSpotManagerRowAction" .. manageRowCounter, row, "UIPanelButtonTemplate")
    row.action:SetSize(70, 16)
    row.action:SetPoint("RIGHT", 0, 0)
    row.action:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    return row
end

function DM:RebuildManageRows()
    local f = manageFrame
    if not f then return end

    local spots = self:GetManagedSpots()

    
    local byKind = { banned = {}, ignored = {}, removed = {} }
    for _, s in ipairs(spots) do
        local list = byKind[s.kind]
        if list then
            list[#list + 1] = s
        end
    end

    for idx, sec in ipairs(f.sections) do
        local list = byKind[MANAGER_SECTIONS[idx].kind] or {}
        local holder = sec.holder
        holder:SetSize(1, math.max(#list, 1) * MANAGER_ROW_H)

        
        for i = sec.rowCount, 1, -1 do
            local row = sec.rows[i]
            if row then
                row:Hide()
                manageRowPool[#manageRowPool + 1] = row
            end
            sec.rows[i] = nil
        end
        sec.rowCount = #list

        if #list == 0 then
            local emptyRow = AcquireManageRow(holder)
            emptyRow:ClearAllPoints()
            emptyRow:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
            emptyRow.label:SetText("|cFF888888" .. L["DM Manager Empty"] .. "|r")
            emptyRow.date:SetText("")
            emptyRow.action:Hide()
            emptyRow:Show()
            sec.rows[1] = emptyRow
            sec.rowCount = 1
        else
            for i, s in ipairs(list) do
                local row = AcquireManageRow(holder)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(i - 1) * MANAGER_ROW_H)
                row:Show()

                row.label:SetText(string.format(L["DM Manager Row"], s.zone or "Unknown", s.x or 0, s.y or 0))

                
                if s.timestamp and s.timestamp > 0 and date then
                    row.date:SetText(string.format("[%s]", date("%Y-%m-%d", s.timestamp)))
                else
                    row.date:SetText("")
                end

                row.action:SetText(L[MANAGER_SECTIONS[idx].actionKey])
                
                
                row.action:SetScript("OnClick", function()
                    self:ClearSpotByKey(MANAGER_SECTIONS[idx].kind, s.key)
                    self:RefreshManageFrame()
                end)
                row.action:Show()

                sec.rows[i] = row
            end
        end

        if sec.header and sec.header._baseText then
            sec.header:SetText(string.format("%s (%d)", sec.header._baseText, #list))
        end
    end
end

function DM:ShowManageMarksDialog()
    local f = BuildManageFrame()
    if not f then
        return
    end
    self:RebuildManageRows()
    f:Show()
    if f.Raise then
        f:Raise()
    end
end

function DM:HideManageMarksDialog()
    if manageFrame then
        manageFrame:Hide()
    end
end

function DM:ToggleManageMarksDialog()
    if manageFrame and manageFrame:IsShown() then
        self:HideManageMarksDialog()
    else
        self:ShowManageMarksDialog()
    end
end

function DM:RemoveDeathMark(cl)
    if not cl then return end
    local mapID = cl.mapID or (WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID())
    if not mapID or not cl.x or not cl.y then return end

    
    if deathMarkTooltip then
        deathMarkTooltip:Hide()
    end

    
    if cl.deaths then
        for _, d in ipairs(cl.deaths) do
            if d.rawDeath then
                d.rawDeath.removedByDeathMark = true
            end
        end
    end

    local zoneName = (cl.latestDeath and cl.latestDeath.zone) or (cl.deaths and cl.deaths[1] and cl.deaths[1].zone)
    self:RemoveSpot(mapID, cl.x, cl.y, zoneName, 35)
    self:RefreshMap()
end

function DM:CloneDeathRecord(death, charKey, charName, charClass, realm, charLevel, isActive)
    local mapID = death.mapID or self:GetMapIDForZone(death.zone)
    if not death.mapID and mapID then
        death.mapID = mapID
    end

    local x, y = 0, 0
    if type(death.coords) == "table" then
        x = death.coords.x or 0
        y = death.coords.y or 0
    elseif type(death.coords) == "string" then
        local sx, sy = death.coords:match("([%d%.]+)%s*,%s*([%d%.]+)")
        x = tonumber(sx) or 0
        y = tonumber(sy) or 0
    end

    return {
        rawDeath = death,
        charKey = charKey,
        charName = charName,
        charClass = charClass,
        realm = realm,
        charLevel = charLevel,
        isActive = isActive,
        killerName = death.killerName or "Unknown Threat",
        killerLevel = death.killerLevel,
        isElite = death.isElite,
        killerType = death.killerType or "NPC",
        cause = death.cause or "Fatal Damage",
        zone = death.zone or "Unknown Area",
        subzone = death.subzone or death.zone or "Unknown Area",
        coords = { x = x, y = y },
        mapID = mapID,
        t = death.t or death.timeIntoLevel or 0,
        timestamp = death.timestamp or 0,
        
        
        
        
        ghostWalkDuration = death.ghostWalkDuration or 0,
        deathToReleaseDuration = death.deathToReleaseDuration or 0,
        totalDeathDuration = death.totalDeathDuration or 0,
        wasReleased = death.wasReleased or false,
        durationUnavailable = death.durationUnavailable or false,
    }
end

function DM:InvalidateCache()
    self.cachedRecords = nil
    self.cachedClusters = nil
    spatialIndex = {}
    if RemoveWorldMapPins then RemoveWorldMapPins() end
    if RemoveMinimapPins then RemoveMinimapPins() end
end

function DM:BuildSpatialIndex(records)
    spatialIndex = {}
    for _, r in ipairs(records) do
        local mID = r.mapID
        if mID and not self:IsZoneExcluded(mID, r.zone) then
            if not spatialIndex[mID] then
                spatialIndex[mID] = {}
            end
            table.insert(spatialIndex[mID], r)
        end
    end
end

function DM:GetCurrentCharacterKey()
    if XToLevel.Visualizer and XToLevel.Visualizer.GetCurrentCharacterKey then
        return XToLevel.Visualizer:GetCurrentCharacterKey()
    end
    if XToLevel.db and XToLevel.db.keys and XToLevel.db.keys.char then
        local k = XToLevel.db.keys.char
        if k and not k:find("^Unknown") then return k end
    end
    local name = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player")) or (UnitName and UnitName("player")) or "Unknown"
    local realm = (GetRealmName and GetRealmName()) or ""
    if realm ~= "" then
        return name .. " - " .. realm
    end
    return name
end

function DM:GetAllDeathRecords(forceRefresh)
    if self.cachedRecords and not forceRefresh then
        return self.cachedRecords
    end

    local records = {}
    local svChar1 = XToLevel.db and XToLevel.db.sv and XToLevel.db.sv.char
    local svChar2 = _G["XToLevelFDB"] and _G["XToLevelFDB"].char
    local currentCharKey = self:GetCurrentCharacterKey()
    local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks)
    local showAll = not (cfg and cfg.showAllCharacters == false)

    local charKeysMap = {}
    if type(svChar1) == "table" then
        for k, _ in pairs(svChar1) do charKeysMap[k] = true end
    end
    if type(svChar2) == "table" then
        for k, _ in pairs(svChar2) do charKeysMap[k] = true end
    end
    if currentCharKey then
        charKeysMap[currentCharKey] = true
    end

    for charKey, _ in pairs(charKeysMap) do
        local isCurrent = (charKey == currentCharKey)
        if showAll or isCurrent then
            local entry = (svChar2 and svChar2[charKey]) or (svChar1 and svChar1[charKey])
            local info = entry and entry.info or {}
            local charName = info.name
            if not charName or charName == "" then
                charName = charKey:match("^(.-)%s*%-%s*(.-)$") or charKey
            end
            if isCurrent then
                local fullName = (XToLevel.Lib and XToLevel.Lib.GetUnitFullName and XToLevel.Lib:GetUnitFullName("player"))
                if fullName then charName = fullName end
            end
            local charClass = info.class or "WARRIOR"
            local realm = info.realm or GetRealmName() or ""

            
            local activeLD = (isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelData) or (entry and entry.data and entry.data.levelData)
            if activeLD and type(activeLD.deaths) == "table" then
                local currLvl = (isCurrent and UnitLevel("player")) or info.level or 1
                for _, d in ipairs(activeLD.deaths) do
                    if d.coords and (d.coords.x or (type(d.coords) == "string" and d.coords ~= "")) then
                        local mID = d.mapID or self:GetMapIDForZone(d.zone)
                        local isEx = d.excludedFromDeathMarks or d.removedByDeathMark or d.isBanned or d.isInstanceDeath or self:IsZoneExcluded(mID, d.zone)
                        if not isEx and mID and d.coords.x and d.coords.y then
                            if self:IsLocationBanned(mID, d.coords.x, d.coords.y) or self:IsSpotRemoved(mID, d.coords.x, d.coords.y) then
                                isEx = true
                            end
                        end
                        if not isEx then
                            local rec = self:CloneDeathRecord(d, charKey, charName, charClass, realm, currLvl, true)
                            table.insert(records, rec)
                        end
                    end
                end
            end

            
            local histories = {}
            if entry and entry.data and entry.data.levelHistory then
                for lvl, lData in pairs(entry.data.levelHistory) do
                    histories[lvl] = lData
                end
            end
            if isCurrent and XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.levelHistory then
                for lvl, lData in pairs(XToLevel.db.char.data.levelHistory) do
                    histories[lvl] = lData
                end
            end

            for lvl, lData in pairs(histories) do
                if type(lData) == "table" and type(lData.deaths) == "table" then
                    for _, d in ipairs(lData.deaths) do
                        if d.coords and (d.coords.x or (type(d.coords) == "string" and d.coords ~= "")) then
                            local mID = d.mapID or self:GetMapIDForZone(d.zone)
                            local isEx = d.excludedFromDeathMarks or d.removedByDeathMark or d.isBanned or d.isInstanceDeath or self:IsZoneExcluded(mID, d.zone)
                            if not isEx and mID and d.coords.x and d.coords.y then
                                if self:IsLocationBanned(mID, d.coords.x, d.coords.y) or self:IsSpotRemoved(mID, d.coords.x, d.coords.y) then
                                    isEx = true
                                end
                            end
                            if not isEx then
                                local rec = self:CloneDeathRecord(d, charKey, charName, charClass, realm, lvl, false)
                                table.insert(records, rec)
                            end
                        end
                    end
                end
            end
        end
    end

    self.cachedRecords = records
    self:BuildSpatialIndex(records)
    return records
end

function DM:GetClusteredPointsForMap(mapID)
    if self:IsZoneExcluded(mapID) then return {} end

    self:GetAllDeathRecords(false)
    self.cachedClusters = self.cachedClusters or {}
    local cached = self.cachedClusters[mapID]
    if cached ~= nil then return cached end

    local points = spatialIndex[mapID] or {}
    if #points == 0 then
        self.cachedClusters[mapID] = {}
        return self.cachedClusters[mapID]
    end

    local clusters = {}
    local threshold = 1.5 
    local thresholdSq = threshold * threshold

    for _, death in ipairs(points) do
        local dx = death.coords.x
        local dy = death.coords.y
        local matched = false

        for _, cl in ipairs(clusters) do
            local dxSq = cl.x - dx
            local dySq = cl.y - dy
            if (dxSq * dxSq + dySq * dySq) <= thresholdSq then
                table.insert(cl.deaths, death)
                if (death.timestamp or 0) > (cl.latestTimestamp or 0) then
                    cl.latestTimestamp = death.timestamp
                    cl.latestDeath = death
                end
                matched = true
                break
            end
        end

        if not matched then
            table.insert(clusters, {
                x = dx,
                y = dy,
                mapID = mapID,
                deaths = { death },
                latestDeath = death,
                latestTimestamp = death.timestamp or 0,
            })
        end
    end

    for _, cl in ipairs(clusters) do
        table.sort(cl.deaths, function(a, b)
            return (a.timestamp or 0) > (b.timestamp or 0)
        end)
    end

    self.cachedClusters[mapID] = clusters
    return clusters
end

local function DeathMarkDropdownGenerator(owner, rootDescription)
    local cl = (owner and (owner.cluster or (owner.pin and owner.pin.cluster))) or DM.dropdown_cluster
    if not cl then return end

    local mapID = cl.mapID or (WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID())
    local isIgnored = DM:IsSpotIgnored(mapID, cl.x, cl.y)
    local isBanned = DM:IsLocationBanned(mapID, cl.x, cl.y)
    local count = (cl.deaths and #cl.deaths) or 1
    local latestDeath = cl.latestDeath or (cl.deaths and cl.deaths[1])
    local zoneName = (latestDeath and latestDeath.zone) or L["DM This Area"]
    local isZoneEx = DM:IsZoneExcluded(mapID, zoneName)

    rootDescription:CreateTitle(string.format(L["DM Death Spot"], zoneName))
    rootDescription:CreateTitle(string.format(L["DM Incidents Recorded"], count))

    rootDescription:CreateButton(
        "|cFFFF5555" .. L["DM Remove Death Mark"] .. "|r",
        function()
            DM:RemoveDeathMark(cl)
        end
    )

    rootDescription:CreateButton(
        isIgnored and L["DM Unignore Spot"] or L["DM Ignore Spot"],
        function()
            if isIgnored then
                DM:UnignoreSpot(mapID, cl.x, cl.y)
            else
                DM:IgnoreSpot(mapID, cl.x, cl.y, zoneName)
            end
            DM:RefreshMap()
        end
    )

    rootDescription:CreateButton(
        isBanned and L["DM Unban Spot"] or L["DM Ban Spot"],
        function()
            if isBanned then
                DM:UnbanSpot(mapID, cl.x, cl.y)
            else
                DM:BanSpot(mapID, cl.x, cl.y, zoneName)
            end
            DM:RefreshMap()
        end
    )

    rootDescription:CreateButton(
        isZoneEx and string.format(L["DM Reinclude Zone"] .. " %s", zoneName) or string.format(L["DM Exclude Entire Zone"] .. " (%s)", zoneName),
        function()
            DM:SetZoneExcluded(mapID, zoneName, not isZoneEx)
            DM:RefreshMap()
        end
    )
end

function DM:ShowPinContextMenu(pin)
    local cl = pin and (pin.cluster or (pin.pin and pin.pin.cluster))
    if not cl then return end

    
    local now = (GetTime and GetTime()) or 0
    if pin._lastMenuTime and (now - pin._lastMenuTime) < 0.25 then
        return
    end
    pin._lastMenuTime = now
    if pin.pin then pin.pin._lastMenuTime = now end
    if pin.button then pin.button._lastMenuTime = now end

    self.dropdown_cluster = cl
    self.dropdown_pin = pin

    
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(pin, DeathMarkDropdownGenerator)
        return
    end

    
    local mapID = cl.mapID or (WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID())
    local isIgnored = self:IsSpotIgnored(mapID, cl.x, cl.y)
    local isBanned = self:IsLocationBanned(mapID, cl.x, cl.y)
    local count = #cl.deaths
    local zoneName = (cl.latestDeath and cl.latestDeath.zone) or "this area"
    local isZoneEx = self:IsZoneExcluded(mapID, zoneName)

    local menu = {
        {
            text = string.format("|cFFFF3333Death Spot (%s)|r", zoneName),
            isTitle = true,
            notCheckable = true,
        },
        {
            text = string.format(L["DM Incidents Recorded"], count),
            isTitle = true,
            notCheckable = true,
        },
        {
            text = "|cFFFF5555" .. L["DM Remove Death Mark"] .. "|r",
            notCheckable = true,
            func = function()
                DM:RemoveDeathMark(cl)
            end,
        },
        {
            text = isIgnored and ("|cFF00FF00" .. L["DM Unignore Spot"] .. "|r") or ("|cFFFFD100" .. L["DM Ignore Spot"] .. "|r"),
            notCheckable = true,
            func = function()
                if isIgnored then
                    DM:UnignoreSpot(mapID, cl.x, cl.y)
                else
                    DM:IgnoreSpot(mapID, cl.x, cl.y, zoneName)
                end
                DM:RefreshMap()
            end,
        },
        {
            text = isBanned and ("|cFF00FF00" .. L["DM Unban Spot"] .. "|r") or ("|cFFFF5555" .. L["DM Ban Spot"] .. "|r"),
            notCheckable = true,
            func = function()
                if isBanned then
                    DM:UnbanSpot(mapID, cl.x, cl.y)
                else
                    DM:BanSpot(mapID, cl.x, cl.y, zoneName)
                end
                DM:RefreshMap()
            end,
        },
        {
            text = isZoneEx and string.format("|cFF00FF00" .. L["DM Reinclude Zone"] .. " %s|r", zoneName) or string.format("|cFFFF9933" .. L["DM Exclude Zone"] .. " (%s)|r", zoneName),
            notCheckable = true,
            func = function()
                DM:SetZoneExcluded(mapID, zoneName, not isZoneEx)
                DM:RefreshMap()
            end,
        },
        {
            text = L["Close"],
            notCheckable = true,
        },
    }

    if not menuFrame and CreateFrame then
        menuFrame = CreateFrame("Frame", "XToLevel_DeathSpotMenu", UIParent, "UIDropDownMenuTemplate")
    end

    if EasyMenu and menuFrame then
        EasyMenu(menu, menuFrame, "cursor", 0, 0, "MENU", 2)
    elseif UIDropDownMenu_Initialize and menuFrame then
        ToggleDropDownMenu(1, nil, menuFrame, pin, 0, 0)
        UIDropDownMenu_Initialize(menuFrame, function(frame, level)
            for _, item in ipairs(menu) do
                UIDropDownMenu_AddButton(item, level)
            end
        end, "MENU")
    end
end

if CreateFrame and not deathMarkTooltip then
    deathMarkTooltip = CreateFrame("GameTooltip", "XToLevelDeathMarkTooltip", UIParent, "GameTooltipTemplate")
end

local function OnPinEnter(self)
    local cl = self and self.cluster
    if not cl or not cl.deaths or #cl.deaths == 0 or not deathMarkTooltip then
        return
    end

    
    
    
    if UIParent and UIParent.IsVisible and UIParent:IsVisible() then
        deathMarkTooltip:SetParent(UIParent)
    else
        deathMarkTooltip:SetParent(self)
    end

    deathMarkTooltip:SetOwner(self, "ANCHOR_RIGHT")
    deathMarkTooltip:ClearLines()

    deathMarkTooltip:AddLine("|cFFFF3333" .. L["DM Incident Record"] .. "|r")
    if #cl.deaths > 1 then
        deathMarkTooltip:AddLine(
            string.format("|cFFFF9933" .. string.format(L["DM Deaths At Location"], #cl.deaths) .. "|r"),
            1, 0.8, 0.2
        )
    end

    local mapID = cl.mapID
    if DM:IsSpotIgnored(mapID, cl.x, cl.y) then
        deathMarkTooltip:AddLine("|cFFFFD100" .. L["DM Proximity Ignored"] .. "|r")
    end
    if DM:IsLocationBanned(mapID, cl.x, cl.y) then
        deathMarkTooltip:AddLine("|cFFFF5555" .. L["DM Banned"] .. "|r")
    end

    deathMarkTooltip:AddLine(" ")

    local maxToShow = 5
    local shown = math.min(#cl.deaths, maxToShow)

    for i = 1, shown do
        local d = cl.deaths[i]
        local timeStr = (d.timestamp and d.timestamp > 0)
            and date("%Y-%m-%d %H:%M", d.timestamp)
            or L["DM Recorded Run"]

        local charStr = string.format(
            "|cFFFFD100%s|r (Lvl %s %s)",
            d.charName or L["DM Unknown Hero"],
            tostring(d.charLevel or L["DM Unknown Level"]),
            d.charClass or ""
        )

        deathMarkTooltip:AddDoubleLine(
            charStr,
            "|cFF888888" .. timeStr .. "|r"
        )

        local killerStr = L["DM Unknown Threat"]
        if d.killerName and d.killerName ~= "" then
            local klvl = (d.killerLevel and tonumber(d.killerLevel) and tonumber(d.killerLevel) > 0)
                and string.format(L["DM Lvl Tag"], d.killerLevel)
                or ""
            local eliteTag = d.isElite and L["DM Elite Tag"] or ""
            killerStr = string.format(
                "|cFFFF5555%s|r%s%s",
                d.killerName,
                klvl,
                eliteTag
            )
        elseif d.cause and d.cause ~= "" then
            killerStr = string.format("|cFFFF8833%s|r", d.cause)
        end

        deathMarkTooltip:AddLine("  " .. L["DM Killed By"] .. " " .. killerStr)

        local coords = d.coords or {}
        deathMarkTooltip:AddLine(string.format(
            L["DM Location Line"],
            d.subzone or d.zone or L["DM Unknown Area"],
            tonumber(coords.x) or 0,
            tonumber(coords.y) or 0
        ))

        local ghostT = tonumber(d.ghostWalkDuration) or 0
        if ghostT > 0 then
            local timeFormat = XToLevel.Lib and XToLevel.Lib.TimeFormat
            local formatted = timeFormat and XToLevel.Lib:TimeFormat(ghostT) or tostring(ghostT)
            deathMarkTooltip:AddLine(
                string.format(L["DM Ghost Walk Line"], formatted)
            )
        elseif d.durationUnavailable then
            
            
            deathMarkTooltip:AddLine(
                string.format(L["DM Ghost Walk Line"], L["DM Ghost Walk Unknown"])
            )
        end

        if i < shown then
            deathMarkTooltip:AddLine(" ")
        end
    end

    if #cl.deaths > maxToShow then
        deathMarkTooltip:AddLine(
            "|cFF888888" .. string.format(L["DM Older Deaths"], #cl.deaths - maxToShow) .. "|r"
        )
    end

    deathMarkTooltip:AddLine(" ")
    deathMarkTooltip:AddLine(
        "|cFF00FF00" .. L["DM Manage Spot Hint"],
        0.6, 0.9, 0.6
    )
    deathMarkTooltip:Show()
end

local function OnPinLeave()
    if deathMarkTooltip then
        deathMarkTooltip:Hide()
    end
end

local worldMapOverlay = nil
local worldMapPinPool = {}
local activeWorldMapPins = {}
local minimapPinPool = {}
local activeMinimapPins = {}

local function EnsureWorldMapOverlay()
    if worldMapOverlay then
        return worldMapOverlay
    end

    if not WorldMapFrame or not WorldMapFrame.BorderFrame then
        return nil
    end

    worldMapOverlay = CreateFrame("Frame", "XToLevelDeathMarkMapOverlay", WorldMapFrame.BorderFrame)
    worldMapOverlay:SetFrameStrata("HIGH")
    worldMapOverlay:SetFrameLevel(9000)
    worldMapOverlay:SetAllPoints(true)

    return worldMapOverlay
end

local function ConfigureWorldMapPin(pin)
    if pin._deathMarkConfigured then
        return
    end

    pin._deathMarkConfigured = true
    pin:RegisterForClicks("RightButtonUp")
    pin:EnableMouse(true)

    
    
    
    
    

    local tex = pin:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    tex:SetBlendMode("BLEND")
    pin.icon = tex

    
    
    
    
    local countFs = pin:CreateFontString(nil, "OVERLAY")
    countFs:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    countFs:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", 3, -2)
    countFs:SetJustifyH("RIGHT")
    countFs:Hide()
    pin.count = countFs

    pin:SetScript("OnEnter", OnPinEnter)
    pin:SetScript("OnLeave", OnPinLeave)
    pin:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" then
            return
        end

        
        
        
        DM:ShowPinContextMenu(self)
    end)
end

local function AcquireWorldMapPin()
    local pin = table.remove(worldMapPinPool)
    if pin then
        return pin
    end

    local overlay = EnsureWorldMapOverlay()
    if not overlay then
        return nil
    end

    pin = CreateFrame("Button", nil, overlay)
    pin:SetSize(16, 16)
    pin:SetFrameStrata("HIGH")
    pin:SetFrameLevel(9001)
    ConfigureWorldMapPin(pin)

    return pin
end

local function RecycleWorldMapPin(pin)
    if not pin then
        return
    end

    if hbdp and pin._hbdRegistered then
        pcall(hbdp.RemoveWorldMapIcon, hbdp, DM, pin)
        pin._hbdRegistered = nil
    end

    pin.cluster = nil
    pin.point = nil

    
    
    if pin.count then
        pin.count:SetText("")
        pin.count:Hide()
    end

    pin:Hide()
    table.insert(worldMapPinPool, pin)
end

RemoveWorldMapPins = function()
    for i = #activeWorldMapPins, 1, -1 do
        RecycleWorldMapPin(activeWorldMapPins[i])
        activeWorldMapPins[i] = nil
    end
end

local function UpdateWorldMapPinVisual(pin, cl, cfg, mapID)
    local deathCount = #(cl.deaths or {})
    local isMulti = deathCount > 1
    local baseSize = (cfg and cfg.dotSize) or 14
    local alpha = (cfg and cfg.dotAlpha) or 0.85

    
    
    pin:SetSize(baseSize, baseSize)
    pin.cluster = cl
    pin.point = cl

    local isBanned = DM:IsLocationBanned(mapID, cl.x, cl.y)
    local isIgnored = DM:IsSpotIgnored(mapID, cl.x, cl.y)

    
    
    
    
    if isBanned then
        pin.icon:SetVertexColor(0.85, 0.25, 0.85, alpha)
    elseif isIgnored then
        pin.icon:SetVertexColor(0.85, 0.65, 0.20, alpha)
    elseif isMulti then
        pin.icon:SetVertexColor(1.0, 0.15, 0.15, alpha)
    else
        pin.icon:SetVertexColor(0.92, 0.25, 0.25, alpha)
    end

    
    
    if pin.count then
        if deathCount > 1 then
            pin.count:SetText(tostring(deathCount))
            pin.count:Show()
        else
            pin.count:Hide()
        end
    end

    pin.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
end

local function DrawWorldMapPins()
    RemoveWorldMapPins()

    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    
    
    
    if not DM:IsFeatureEnabled() then
        return
    end

    
    
    
    local visibility = DM:GetVisibility()
    if visibility == VISIBILITY_NONE then
        return
    end
    local showFlag = VISIBILITY_FLAG[visibility] or VISIBILITY_FLAG[VISIBILITY_DEFAULT]

    
    
    
    
    DM:GetAllDeathRecords(false)

    if not hbdp then
        if LibStub then
            hbdp = LibStub("HereBeDragons-Pins-2.0", true)
        end
    end

    if not hbdp then
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage(
                "|cFFFF3333[XToLevelF]|r Death Marks require HereBeDragons-Pins-2.0 (TomTom provides it on WoW Forever)."
            )
        end
        return
    end

    local overlay = EnsureWorldMapOverlay()
    if not overlay then
        return
    end

    for mapID in pairs(spatialIndex) do
        if not DM:IsZoneExcluded(mapID) then
            local clusters = DM:GetClusteredPointsForMap(mapID)
            for _, cl in ipairs(clusters) do
                local pin = AcquireWorldMapPin()
                if pin then
                    UpdateWorldMapPinVisual(pin, cl, cfg, mapID)

                    
                    
                    
                    local nx = (cl.x > 1) and (cl.x / 100) or cl.x
                    local ny = (cl.y > 1) and (cl.y / 100) or cl.y

                    hbdp:AddWorldMapIconMap(DM, pin, mapID, nx, ny, showFlag)
                    pin._hbdRegistered = true
                    pin:Show()

                    activeWorldMapPins[#activeWorldMapPins + 1] = pin
                end
            end
        end
    end
end

local function ConfigureMinimapPin(pin)
    if pin._deathMarkConfigured then
        return
    end

    pin._deathMarkConfigured = true
    pin:RegisterForClicks("RightButtonUp")
    pin:EnableMouse(true)

    local tex = pin:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    tex:SetBlendMode("BLEND")
    pin.icon = tex

    local countFs = pin:CreateFontString(nil, "OVERLAY")
    countFs:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    countFs:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", 2, -1)
    countFs:SetJustifyH("RIGHT")
    countFs:Hide()
    pin.count = countFs

    pin:SetScript("OnEnter", OnPinEnter)
    pin:SetScript("OnLeave", OnPinLeave)
    pin:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" then
            return
        end
        DM:ShowPinContextMenu(self)
    end)
end

local function AcquireMinimapPin()
    local pin = table.remove(minimapPinPool)
    if pin then
        return pin
    end

    pin = CreateFrame("Button", nil, Minimap or UIParent)
    pin:SetSize(14, 14)
    pin:SetFrameStrata("MEDIUM")
    pin:SetFrameLevel(20)
    ConfigureMinimapPin(pin)

    return pin
end

local function RecycleMinimapPin(pin)
    if not pin then
        return
    end

    if hbdp and pin._hbdRegistered then
        pcall(hbdp.RemoveMinimapIcon, hbdp, DM, pin)
        pin._hbdRegistered = nil
    end

    pin.cluster = nil
    pin.point = nil

    if pin.count then
        pin.count:SetText("")
        pin.count:Hide()
    end

    pin:Hide()
    table.insert(minimapPinPool, pin)
end

RemoveMinimapPins = function()
    for i = #activeMinimapPins, 1, -1 do
        RecycleMinimapPin(activeMinimapPins[i])
        activeMinimapPins[i] = nil
    end
end

local function DrawMinimapPins()
    if RemoveMinimapPins then
        RemoveMinimapPins()
    end

    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not DM:IsFeatureEnabled() then
        return
    end

    if not cfg or cfg.showMinimapPins ~= true then
        return
    end

    local visibility = DM:GetVisibility()
    if visibility == VISIBILITY_NONE then
        return
    end

    DM:GetAllDeathRecords(false)

    if not hbdp and LibStub then
        hbdp = LibStub("HereBeDragons-Pins-2.0", true)
    end

    if not hbdp then
        return
    end

    for mapID in pairs(spatialIndex) do
        if not DM:IsZoneExcluded(mapID) then
            local clusters = DM:GetClusteredPointsForMap(mapID)
            for _, cl in ipairs(clusters) do
                local pin = AcquireMinimapPin()
                if pin then
                    UpdateWorldMapPinVisual(pin, cl, cfg, mapID)

                    local nx = (cl.x > 1) and (cl.x / 100) or cl.x
                    local ny = (cl.y > 1) and (cl.y / 100) or cl.y

                    hbdp:AddMinimapIconMap(DM, pin, mapID, nx, ny, true, false)
                    pin._hbdRegistered = true
                    pin:Show()

                    activeMinimapPins[#activeMinimapPins + 1] = pin
                end
            end
        end
    end
end

function DM:RefreshMinimapPins()
    DrawMinimapPins()
end

function DM:AttachMapProvider()
    
    
    
    EnsureWorldMapOverlay()

    if not hbdp and LibStub then
        hbdp = LibStub("HereBeDragons-Pins-2.0", true)
    end

    self:RefreshMap()
end

function DM:RefreshMap()
    
    
    if WorldMapFrame and WorldMapFrame.IsShown and WorldMapFrame:IsShown() then
        DrawWorldMapPins()
    end
    DrawMinimapPins()
end

function DM:PlayAlertSound()
    local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks)
    local sIdx = (cfg and cfg.soundChoice) or 1
    local entry = self.SOUNDS[sIdx] or self.SOUNDS[1]
    if entry then
        local soundID = (SOUNDKIT and entry.kit and SOUNDKIT[entry.kit]) or entry.id
        pcall(PlaySound, soundID, "Master")
    end
end

function DM:TriggerProximityWarning(nearbyClusters, nearestDist)
    local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks)
    if not cfg then return end

    local totalDeaths = 0
    local latestDeath = nil
    for _, cl in ipairs(nearbyClusters) do
        totalDeaths = totalDeaths + #cl.deaths
        if not latestDeath or (cl.latestTimestamp or 0) > (latestDeath.timestamp or 0) then
            latestDeath = cl.latestDeath
        end
    end
    if not latestDeath then return end

    local charStr = string.format("%s (Lvl %s)", latestDeath.charName or "Hero", tostring(latestDeath.charLevel or "?"))
    local killerStr = latestDeath.killerName or latestDeath.cause or "Threat"

    
    if cfg.alertChat ~= false and DEFAULT_CHAT_FRAME then
        local msg
        if totalDeaths > 1 then
            msg = string.format("|cFFFF3333[XToLevel Danger]|r |cFFFFD100Danger Area!|r %d Death Marks nearby (nearest %.0f yds). Latest: %s killed by |cFFFF5555%s|r!", totalDeaths, nearestDist, charStr, killerStr)
        else
            msg = string.format("|cFFFF3333[XToLevel Danger]|r |cFFFFD100Approaching Death Mark|r (%.0f yds): %s was killed here by |cFFFF5555%s|r!", nearestDist, charStr, killerStr)
        end
        DEFAULT_CHAT_FRAME:AddMessage(msg)
    end

    
    if cfg.alertScreen ~= false then
        local bannerText
        if totalDeaths > 1 then
            bannerText = string.format("[!] DANGER: %d Death Marks Nearby (%.0f yds)! Latest: %s killed by %s", totalDeaths, nearestDist, charStr, killerStr)
        else
            bannerText = string.format("[!] DANGER: Death Spot Nearby (%.0f yds)! %s killed by %s", nearestDist, charStr, killerStr)
        end

        if RaidNotice_AddMessage and RaidWarningFrame then
            RaidNotice_AddMessage(RaidWarningFrame, bannerText, ChatTypeInfo["RAID_WARNING"] or { r = 1, g = 0.2, b = 0.2 })
        elseif UIErrorsFrame and UIErrorsFrame.AddMessage then
            UIErrorsFrame:AddMessage(bannerText, 1.0, 0.2, 0.2, 1.0)
        end
    end

    
    if cfg.alertSound ~= false then
        self:PlayAlertSound()
    end
end

function DM:CheckProximity()
    local pTime = XToLevel.ProfileStart and XToLevel:ProfileStart()
    local cfg = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks)
    if not cfg or cfg.proximityAlert == false then
        if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
        return
    end
    
    
    
    
    
    if not self:IsFeatureEnabled() then
        if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
        return
    end
    if UnitIsDeadOrGhost("player") then
        if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
        return
    end

    local x, y, mapID = XToLevel.Lib:GetPlayerCoordinates()
    if not x or not y or not mapID then
        if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
        return
    end

    if self:IsZoneExcluded(mapID) then
        if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
        return
    end

    local clusters = self:GetClusteredPointsForMap(mapID)
    if not clusters or #clusters == 0 then
        if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
        return
    end

    local maxRadius = cfg.proximityRadius or 40
    local maxRadiusSq = maxRadius * maxRadius
    local now = time()
    local inRangeThisTick = {}
    local triggeredClusters = {}
    local nearestDistance = 999999

    for _, cl in ipairs(clusters) do
        
        if not self:IsSpotIgnored(mapID, cl.x, cl.y) and not self:IsSpotRemoved(mapID, cl.x, cl.y) then
            local spotKey = self:GetSpotKey(mapID, cl.x, cl.y)
            local distSq = self:ComputeDistanceYardsSquared(mapID, x, y, cl.x, cl.y)

            if distSq <= maxRadiusSq then
                local dist = math.sqrt(distSq)
                inRangeThisTick[spotKey] = true
                if dist < nearestDistance then
                    nearestDistance = dist
                end

                
                local cdExpires = activeCooldowns[spotKey] or 0
                if now >= cdExpires and not activeInRange[spotKey] then
                    table.insert(triggeredClusters, cl)
                end
            end
        end
    end

    
    for spotKey, wasInRange in pairs(activeInRange) do
        if wasInRange and not inRangeThisTick[spotKey] then
            
            activeCooldowns[spotKey] = now + 60
        end
    end
    activeInRange = inRangeThisTick

    
    if #triggeredClusters > 0 then
        self:TriggerProximityWarning(triggeredClusters, nearestDistance)
    end
    if pTime then XToLevel:ProfileStop("DeathMarks:CheckProximity", pTime) end
end

function DM:OnDeathRecorded(death)
    if not death or death.excludedFromDeathMarks then return end
    self:InvalidateCache()
    self:RefreshMap()
end

function DM:IsProximityEngineRelevant()
    local cfg = XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.deathMarks
    if not cfg or cfg.proximityAlert == false then return false end
    if not self:IsFeatureEnabled() then return false end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return false end
    return true
end

function DM:StartProximityEngine()
    if tickerHandle then return end
    tickerHandle = true
    if XToLevel.RegisterPollConsumer then
        XToLevel:RegisterPollConsumer("deathMarksProximity", function() DM:CheckProximity() end,
            function() return DM:IsProximityEngineRelevant() end)
    elseif C_Timer and C_Timer.NewTicker then
        tickerHandle = C_Timer.NewTicker(1.5, function() DM:CheckProximity() end)
    end
end

function DM:StopProximityEngine()
    if XToLevel.UnregisterPollConsumer then
        XToLevel:UnregisterPollConsumer("deathMarksProximity")
    elseif tickerHandle and tickerHandle.Cancel then
        tickerHandle:Cancel()
    end
    tickerHandle = nil
end

function DM:Initialize()
    self:AttachMapProvider()
    self:StartProximityEngine()

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:RegisterEvent("ZONE_CHANGED")
    ev:RegisterEvent("ZONE_CHANGED_INDOORS")
    ev:SetScript("OnEvent", function(self, event)
        DM:AttachMapProvider()
        DM:InvalidateCache()
        DM:RefreshMap()
        DM:CheckProximity()
        
        
        
        DM:RefreshManageFrame()
    end)

    
    
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function()
            DM:RefreshMap()
        end)
    end
end

if WorldMapFrame and XToLevel.db then
    DM:AttachMapProvider()
    DM:StartProximityEngine()
end
