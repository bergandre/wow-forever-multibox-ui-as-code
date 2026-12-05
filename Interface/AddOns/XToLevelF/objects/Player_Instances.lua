local addonName, ns = ...
ns = ns or (XToLevel and XToLevel._ns) or {}
local console = ns.console or (XToLevel and XToLevel.console) or { log = function() end }
local P = XToLevel.Player

function P:CreateBgDataArray()
    return {
        inProgress = false,
        level = nil,
        name = nil,
        totalXP = 0,
        objTotal = 0,
        objCount = 0,
        killCount = 0,
        killTotal = 0,
        objMinorTotal = 0,
        objMinorCount = 0,
    }
end

function P:CreateDungeonDataArray()
    return {
        inProgress = false,
        level = nil,
        name = nil,
        totalXP = 0,
        killCount = 0,
        killTotal = 0,
        rested = 0,
    }
end

function P:BattlegroundStart(bgName)
    if not (XToLevel.db and XToLevel.db.char and XToLevel.db.char.data) then return false end
    if not XToLevel.db.char.data.bgList then XToLevel.db.char.data.bgList = {} end
    if not bgName or bgName == false or bgName == "" then
        bgName = (XToLevel.Lib and XToLevel.Lib.GetCurrentBattlegroundName and XToLevel.Lib:GetCurrentBattlegroundName())
            or (GetRealZoneText and GetRealZoneText())
            or "Battleground"
    end
    local bgList = XToLevel.db.char.data.bgList
    if #bgList > 0 and bgList[1].inProgress == true then
        console:log("Attempted to start a BG while another one is in progress.")
        return false
    else
        table.insert(bgList, 1, self:CreateBgDataArray())
        if #bgList > self.bgListLength then
            table.remove(bgList)
        end
        bgList[1].inProgress = true
        bgList[1].name = bgName
        bgList[1].level = self.level
        console:log("BG Started! (" .. tostring(bgName) .. ")")
        return true
    end
end

function P:BattlegroundEnd()
    local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
    if bgList and #bgList > 0 and bgList[1].inProgress == true then
        bgList[1].inProgress = false
        local bgName = bgList[1].name
        if not bgName or bgName == false or bgName == "" then
            bgName = (XToLevel.Lib and XToLevel.Lib.GetCurrentBattlegroundName and XToLevel.Lib:GetCurrentBattlegroundName())
                or (GetRealZoneText and GetRealZoneText())
                or "Battleground"
            bgList[1].name = bgName
        end
        console:log("BG Ended! (" .. tostring(bgName) .. ")")

        self.bgAverage = nil
        self.bgObjAverage = nil

        local totalXP = bgList[1].totalXP or 0
        if totalXP == 0 then
            table.remove(bgList, 1)
            console:log("BG ended without any honor gain. Disregarding it.")
            return false
        else
            self:RecordLevelXP(totalXP, "battleground")
            self:RecordEvent("Battleground", bgName, totalXP)
            return true
        end
    else
        console:log("Attempted to end a BG before one was started.")
        return false
    end
end

function P:IsBattlegroundInProgress()
    local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
    if bgList and #bgList > 0 then
        return bgList[1].inProgress
    end
    return false
end

function P:AddBattlegroundObjective(xpGained)
    local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
    if bgList and bgList[1] and bgList[1].inProgress then
        if xpGained > XToLevel.Lib:GetBGObjectiveMinXP() then
            self.bgObjAverage = nil
            bgList[1].totalXP = bgList[1].totalXP + xpGained
            bgList[1].objTotal = bgList[1].objTotal + xpGained
            bgList[1].objCount = bgList[1].objCount + 1
            return true
        else
            return self:AddBattlegroundKill(xpGained, "Unknown")
        end
    else
        console:log("Attempt to add a BG objective without starting a BG.")
        return false
    end
end

function P:AddBattlegroundKill(xpGained, name)
    local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
    if bgList and bgList[1] and bgList[1].inProgress then
        bgList[1].totalXP = bgList[1].totalXP + xpGained
        bgList[1].killCount = bgList[1].killCount + 1
        bgList[1].killTotal = bgList[1].killTotal + xpGained
    else
        console:log("Attempt to add a BG kill without starting a BG.")
    end
end

function P:HasBattlegroundData()
    local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
    return (bgList and #bgList > 0) or false
end

function P:GetAverageBGXP()
    if self.bgAverage == nil then
        local bgList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.bgList
        if bgList and (#bgList > 0) then
            local total = 0
            local maxUsed = #bgList
            if maxUsed > XToLevel.db.profile.averageDisplay.playerBGListLength then
                maxUsed = XToLevel.db.profile.averageDisplay.playerBGListLength
            end
            local usedCounter = 0
            for index, value in ipairs(bgList) do
                if usedCounter >= maxUsed then break end
                if value.level == nil then
                    bgList[index].level = self.level
                    value.level = self.level
                end
                if (self.level or 1) - value.level < 5 then
                    total = total + value.totalXP
                    usedCounter = usedCounter + 1
                end
            end
            if usedCounter > 0 then
                self.bgAverage = (total / usedCounter)
            else
                self.bgAverage = XToLevel.Lib:MobXP() * 50
            end
        else
            self.bgAverage = XToLevel.Lib:MobXP() * 50
        end
    end
    return self.bgAverage
end

function P:GetAverageBGsRemaining()
    local bgAverage = self:GetAverageBGXP()
    if bgAverage and bgAverage > 0 then
        local xpRemaining = (self.maxXP or 0) - (self.currentXP or 0)
        return ceil(xpRemaining / bgAverage)
    end
    return nil
end

function P:GetAverageBGObjectiveXP()
    if self.bgObjAverage == nil then
        local bgList = XToLevel.db.char.data.bgList
        if bgList and (#bgList > 0) then
            local total = 0
            local count = 0
            local maxcount = XToLevel.db.profile.averageDisplay.playerBGOListLength
            for index, value in ipairs(bgList) do
                if count >= maxcount then break end
                if value.level == nil then
                    bgList[index].level = self.level
                    value.level = self.level
                end
                if (value.objTotal > 0) and (value.objCount > 0) and ((self.level or 1) - value.level < 5) then
                    total = total + (value.objTotal / value.objCount)
                    count = count + 1
                end
            end
            if count == 0 then
                self.bgObjAverage = self:GetAverageQuestXP()
            else
                self.bgObjAverage = (total / count)
            end
        else
            self.bgObjAverage = self:GetAverageQuestXP()
        end
    end
    return self.bgObjAverage
end

function P:GetAverageBGObjectivesRemaining()
    local objAverage = self:GetAverageBGObjectiveXP()
    if objAverage and objAverage > 0 then
        local xpRemaining = (self.maxXP or 0) - (self.currentXP or 0)
        return ceil(xpRemaining / objAverage)
    end
    return nil
end

function P:GetBattlegroundsListed()
    for k in pairs(self.bgList) do
        self.bgList[k] = nil
    end
    local bgList = XToLevel.db.char.data.bgList
    if bgList and (#bgList > 0) then
        local count = 0
        for index, value in ipairs(bgList) do
            if value.level == nil then
                value.level = self.level
                bgList[index].level = self.level
            end
            if (self.level or 1) - value.level < 5 and value.totalXP > 0 and not value.inProgress then
                self.bgList[value.name] = (self.bgList[value.name] or 0) + 1
                count = count + 1
            end
        end
        if count > 0 then
            return self.bgList
        end
    end
    return nil
end

function P:GetBattlegroundAverage(name)
    local bgList = XToLevel.db.char.data.bgList
    if bgList and (#bgList > 0) then
        local total = 0
        local count = 0
        local maxcount = XToLevel.db.profile.averageDisplay.playerBGListLength
        for index, value in ipairs(bgList) do
            if count >= maxcount then break end
            if value.level == nil then
                bgList[index].level = self.level
                value.level = self.level
            end
            if value.name == name and not value.inProgress and ((self.level or 1) - value.level < 5) then
                total = total + value.totalXP
                count = count + 1
            end
        end
        if count > 0 then
            return XToLevel.Lib:round(total / count, 0)
        end
    end
    return 0
end

function P:GetLatestBattlegroundDetails()
    local bgList = XToLevel.db.char.data.bgList
    if bgList and #bgList > 0 then
        local bgIndex = nil
        for index, value in ipairs(bgList) do
            local entryLevel = value.level or self.level or 1
            if (XToLevel.Player.level or 1) - entryLevel < 5 then
                bgIndex = index
                break
            end
        end
        if not bgIndex then return nil end

        local entry = bgList[bgIndex]
        self.latestBgData.totalXP = entry.totalXP or 0
        self.latestBgData.objCount = entry.objCount or 0
        self.latestBgData.killCount = entry.killCount or 0
        self.latestBgData.xpPerObj = 0
        self.latestBgData.xpPerKill = 0
        self.latestBgData.otherXP = (entry.totalXP or 0) - ((entry.objTotal or 0) + (entry.killTotal or 0))

        if self.latestBgData.objCount > 0 then
            self.latestBgData.xpPerObj = XToLevel.Lib:round((entry.objTotal or 0) / self.latestBgData.objCount, 0)
        end
        if self.latestBgData.killCount > 0 then
            self.latestBgData.xpPerKill = XToLevel.Lib:round((entry.killTotal or 0) / self.latestBgData.killCount, 0)
        end

        return self.latestBgData
    end
    return nil
end

function P:ClearBattlegrounds(initialValue)
    XToLevel.db.char.data.bgList = {}
    self.bgAverage = nil
    self.bgObjAverage = nil
    if initialValue ~= nil and tonumber(initialValue) > 0 then
        local entry = self:CreateBgDataArray()
        entry.name = "Initial"
        entry.level = self.level
        entry.totalXP = tonumber(initialValue)
        table.insert(XToLevel.db.char.data.bgList, entry)
    end
end

function P:SetBattleAverageLength(newValue)
    XToLevel.db.profile.averageDisplay.playerBGListLength = newValue
    self.bgAverage = nil
    XToLevel.Average:Update()
    XToLevel.LDB:Update()
end

function P:SetObjectiveAverageLength(newValue)
    XToLevel.db.profile.averageDisplay.playerBGOListLength = newValue
    self.bgObjAverage = nil
    XToLevel.Average:Update()
    XToLevel.LDB:Update()
end

function P:DungeonStart()
    if self.isActive and not self:IsDungeonInProgress() then
        local dungeonName = GetRealZoneText and GetRealZoneText()
        local dList = XToLevel.db.char.data.dungeonList
        table.insert(dList, 1, self:CreateDungeonDataArray())
        if #dList > self.dungeonListLength then
            table.remove(dList)
        end

        dList[1].inProgress = true
        dList[1].name = dungeonName or false
        dList[1].level = self.level
        console:log("Dungeon Started! (" .. tostring(dList[1].name) .. ")")
        return true
    else
        console:log("Attempt to start a dungeon failed. Player either not active or already in a dungeon.")
        return false
    end
end

function P:DungeonEnd()
    local dList = XToLevel.db.char.data.dungeonList
    if dList and dList[1] and dList[1].inProgress == true then
        dList[1].inProgress = false
        self:UpdateDungeonName()
        console:log("Dungeon Ended! (" .. tostring(dList[1].name) .. ")")

        self.dungeonAverage = nil

        if dList[1].totalXP == 0 then
            table.remove(dList, 1)
            console:log("Dungeon ended without any XP gain. Disregarding it.")
            return false
        else
            console:log("Dungeon ended successfully")
            return true
        end
    else
        console:log("Attempted to end a Dungeon before one was started.")
        return false
    end
end

function P:IsDungeonInProgress()
    local dList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.dungeonList
    if dList and #dList > 0 then
        return dList[1].inProgress
    end
    return false
end

function P:UpdateDungeonName()
    local inInstance, instType = false, nil
    if IsInInstance then inInstance, instType = IsInInstance() end
    if self:IsDungeonInProgress() and inInstance and instType == "party" then
        local zoneName = GetRealZoneText and GetRealZoneText()
        if XToLevel.db.char.data.dungeonList[1].name ~= zoneName then
            XToLevel.db.char.data.dungeonList[1].name = zoneName
            console:log("Dungeon name updated (" .. tostring(zoneName) .. ")")
            return true
        end
    end
    return false
end

function P:AddDungeonKill(xpGained, name, rested)
    if self:IsDungeonInProgress() then
        
        
        local ld = self:GetLevelData()
        if ld then
            local totalKillXP = xpGained + ((type(rested) == "number" and rested > 0) and rested or 0)
            ld.dungeonsXP = (ld.dungeonsXP or 0) + totalKillXP
        end
        local d1 = XToLevel.db.char.data.dungeonList[1]
        d1.totalXP = d1.totalXP + xpGained
        d1.killCount = d1.killCount + 1
        d1.killTotal = d1.killTotal + xpGained
        if type(rested) == "number" and rested > 0 then
            d1.rested = d1.rested + rested
        end
        self:UpdateDungeonName()
        return true
    else
        console:log("Attempt to add a Dungeon kill without starting a Dungeon.")
        return false
    end
end

function P:HasDungeonData()
    local dList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.dungeonList
    return (dList and #dList > 0) or false
end

function P:GetAverageDungeonXP()
    if self.dungeonAverage == nil then
        local dList = XToLevel.db and XToLevel.db.char and XToLevel.db.char.data and XToLevel.db.char.data.dungeonList
        if dList and (#dList > 0) and not ((#dList == 1) and dList[1].inProgress) then
            local total = 0
            local maxUsed = #dList
            if maxUsed > XToLevel.db.profile.averageDisplay.playerDungeonListLength then
                maxUsed = XToLevel.db.profile.averageDisplay.playerDungeonListLength
            end
            local usedCounter = 0
            for index, value in ipairs(dList) do
                if usedCounter >= maxUsed then break end
                if value.level == nil then
                    dList[index].level = self.level
                    value.level = self.level
                end
                if (self.level or 1) - value.level < 5 then
                    total = total + value.totalXP
                    usedCounter = usedCounter + 1
                end
            end
            if usedCounter > 0 then
                self.dungeonAverage = (total / usedCounter)
            else
                self.dungeonAverage = XToLevel.Lib:MobXP() * 100
            end
        else
            self.dungeonAverage = XToLevel.Lib:MobXP() * 100
        end
    end
    return self.dungeonAverage
end

function P:GetAverageDungeonsRemaining()
    local dungeonAverage = self:GetAverageDungeonXP()
    if dungeonAverage and dungeonAverage > 0 then
        return self:GetKillsRequired(dungeonAverage)
    end
    return nil
end

function P:GetDungeonsListed()
    for index in pairs(self.dungeonList) do
        self.dungeonList[index] = nil
    end
    local dList = XToLevel.db.char.data.dungeonList
    if dList and #dList > 0 then
        local count = 0
        for index, value in ipairs(dList) do
            if value.level == nil then
                dList[index].level = self.level
                value.level = self.level
            end
            if (self.level or 1) - value.level < 5 and value.totalXP > 0 and not value.inProgress then
                self.dungeonList[value.name] = (self.dungeonList[value.name] or 0) + 1
                count = count + 1
            end
        end
        if count > 0 then
            return self.dungeonList
        end
    end
    return nil
end

function P:GetDungeonAverage(name)
    local dList = XToLevel.db.char.data.dungeonList
    if dList and (#dList > 0) then
        local total = 0
        local count = 0
        local maxcount = XToLevel.db.profile.averageDisplay.playerDungeonListLength
        for index, value in ipairs(dList) do
            if count >= maxcount then break end
            if value.level == nil then
                dList[index].level = self.level
                value.level = self.level
            end
            if value.name == name and not value.inProgress and ((self.level or 1) - value.level < 5) then
                total = total + value.totalXP
                count = count + 1
            end
        end
        if count > 0 then
            return XToLevel.Lib:round(total / count, 0)
        end
    end
    return 0
end

function P:GetLatestDungeonDetails()
    local dList = XToLevel.db.char.data.dungeonList
    if dList and #dList > 0 then
        local d1 = dList[1]
        self.latestDungeonData.totalXP = d1.totalXP
        self.latestDungeonData.killCount = d1.killCount
        self.latestDungeonData.xpPerKill = 0
        self.latestDungeonData.rested = d1.rested
        self.latestDungeonData.otherXP = d1.totalXP - d1.killTotal
        if self.latestDungeonData.killCount > 0 then
            self.latestDungeonData.xpPerKill = XToLevel.Lib:round(d1.killTotal / self.latestDungeonData.killCount, 0)
        end
        return self.latestDungeonData
    end
    return nil
end

function P:ClearDungeonList()
    XToLevel.db.char.data.dungeonList = {}
    self.dungeonAverage = nil

    local inInstance, instType = false, nil
    if IsInInstance then inInstance, instType = IsInInstance() end
    if inInstance and instType == "party" then
        self:DungeonStart()
    end
end

function P:ClearPetBattles()
    if XToLevel.db and XToLevel.db.char and XToLevel.db.char.data then
        XToLevel.db.char.data.petBattleList = {}
    end
end

function P:SetDungeonAverageLength(newValue)
    XToLevel.db.profile.averageDisplay.playerDungeonListLength = newValue
    self.dungeonAverage = nil
    XToLevel.Average:Update()
    XToLevel.LDB:Update()
end
