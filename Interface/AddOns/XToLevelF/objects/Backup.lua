

local Backup = {}
XToLevel.Backup = Backup

Backup.MAX_COPIES = 5
Backup.MAX_BACKUP_BYTES = 4 * 1024 * 1024   
Backup.MAX_TOTAL_BYTES = 40 * 1024 * 1024  

Backup.FILE_PREFIX = "XToLevelF-backup-"
Backup.FILE_SUFFIX = ".lua"

Backup.DIR = "interface\\AddOns\\XToLevelF\\backups\\"

Backup._warned = false
Backup.lastError = nil
Backup.lastWriteTime = nil

local ESCAPES = {
    ["\\"] = "\\\\",
    ['"'] = '\\"',
    ["\n"] = "\\n",
    ["\r"] = "\\r",
    ["\t"] = "\\t",
}

local function quoteString(s)
    return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
        return ESCAPES[c] or string.format("\\%03d", c:byte())
    end) .. '"'
end

local function serialiseValue(v, indent, depth)
    depth = depth or 1
    local t = type(v)
    if t == "nil" then
        return "nil"
    elseif t == "boolean" then
        return tostring(v)
    elseif t == "number" then
        
        
        if v ~= v or v == math.huge or v == -math.huge then return "nil" end
        if v == math.floor(v) and math.abs(v) < 2 ^ 53 then
            return string.format("%d", v)
        end
        return (string.format("%.14g", v))
    elseif t == "string" then
        return quoteString(v)
    elseif t ~= "table" then
        
        
        return "nil"
    end

    
    
    if depth > 64 then return "{}" end

    local keys = {}
    for k in pairs(v) do
        local kt = type(k)
        if kt == "string" or kt == "number" then keys[#keys + 1] = k end
    end
    if #keys == 0 then return "{}" end

    
    
    table.sort(keys, function(a, b)
        local ta, tb = type(a), type(b)
        if ta ~= tb then return ta < tb end
        if ta == "number" then return a < b end
        return a < b
    end)

    local parts = {}
    for i = 1, #keys do
        local k = keys[i]
        local keyStr
        if type(k) == "string" then
            keyStr = "[" .. quoteString(k) .. "]"
        else
            keyStr = "[" .. string.format("%d", k) .. "]"
        end
        parts[#parts + 1] = indent .. "\t" .. keyStr .. " = "
            .. serialiseValue(v[k], indent .. "\t", depth + 1)
    end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

function Backup:Serialise(db)
    if type(db) ~= "table" then return nil, "db is not a table" end
    return "XToLevelFDB = " .. serialiseValue(db, "", 1) .. "\n"
end

function Backup:Deserialise(payload)
    if type(payload) ~= "string" then return nil, "payload is not a string" end
    local env = {}
    local loader = loadstring or load
    local chunk = loader and loader(payload, "@backup", "t", env)
    if not chunk then return nil, "backup does not parse" end
    local ok, err = pcall(chunk)
    if not ok then return nil, "backup errored: " .. tostring(err) end
    return env.XToLevelFDB
end

function Backup:GetIndex()
    local prof = XToLevel.db and XToLevel.db.profile
    if type(prof) ~= "table" then return {} end
    if type(prof.backupIndex) ~= "table" then prof.backupIndex = {} end
    return prof.backupIndex
end

function Backup:Remove(name)
    if type(name) ~= "string" or name == "" then return false end
    local ok = pcall(function() os.remove(self.DIR .. name) end)
    return ok
end

function Backup:Prune(index)
    index = index or self:GetIndex()

    
    while #index > self.MAX_COPIES do
        self:Remove(table.remove(index))   
    end

    
    
    
    local bytes = 0
    local sizes = {}
    for i, name in ipairs(index) do
        local f = io.open(self.DIR .. name, "rb")
        if f then
            local s = f:read("*a")
            if f.close then f:close() end
            sizes[i] = s and #s or 0
            bytes = bytes + sizes[i]
        else
            
            
            sizes[i] = nil
        end
    end
    while bytes > self.MAX_TOTAL_BYTES and #index > 1 do
        local name = table.remove(index)
        bytes = bytes - (sizes[#index + 1] or 0)
        self:Remove(name)
    end
    return #index
end

function Backup:Write()
    local raw = _G["XToLevelFDB"]
    if type(raw) ~= "table" then
        self.lastError = "XToLevelFDB is not a table"
        return false, self.lastError
    end

    local okS, payload = pcall(function() return self:Serialise(raw) end)
    if not okS or type(payload) ~= "string" then
        self.lastError = "serialise failed: " .. tostring(payload)
        return false, self.lastError
    end

    
    if #payload > self.MAX_BACKUP_BYTES then
        self.lastError = string.format("backup too large (%d bytes, cap %d)",
            #payload, self.MAX_BACKUP_BYTES)
        return false, self.lastError
    end

    
    local now = (type(os) == "table" and os.time) and os.time() or 0
    local stamp = string.format("%011d", tonumber(now) or 0)
    local name = self.FILE_PREFIX .. stamp .. self.FILE_SUFFIX
    local path = self.DIR .. name

    local f, oerr = io.open(path, "wb")
    if not f then
        self.lastError = "cannot open " .. path .. ": " .. tostring(oerr)
        return false, self.lastError
    end
    local okW, werr = pcall(function()
        f:write(payload)
        if f.close then f:close() end
    end)
    if not okW then
        pcall(function() if f.close then f:close() end end)
        self.lastError = "write failed: " .. tostring(werr)
        return false, self.lastError
    end

    self.lastWriteTime = now
    self.lastError = nil

    local index = self:GetIndex()
    table.insert(index, 1, name)   
    self:Prune(index)

    return true
end

function Backup:SessionWasClean()
    if type(_G.iserror) == "function" then
        local ok, err = pcall(_G.iserror)
        if ok and err and err ~= 0 then return false end
    end
    return true
end

function Backup:OnPlayerLogout()
    local prof = XToLevel.db and XToLevel.db.profile
    if type(prof) == "table" and prof.backupEnabled == false then return false end
    if not self:SessionWasClean() then return false end

    local ok, res = pcall(function() return self:Write() end)
    if ok and res == true then
        self._warned = false
        return true
    end

    if not ok then self.lastError = tostring(res) end
    if not self._warned then
        self._warned = true
        if XToLevel.Messages and XToLevel.Messages.Print then
            local msg = (L and L["Backup Write Failed"]) or "Backup could not be written: %s"
            msg = msg:gsub("%%s", tostring(self.lastError or "unknown"))
            XToLevel.Messages:Print("|cFFaaaaaaXToLevelF - |r|cFFFFD100" .. msg .. "|r")
        end
    end
    return false
end

return Backup