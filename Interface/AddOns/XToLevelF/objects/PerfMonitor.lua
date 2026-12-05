

XToLevel.PerfMonitor = {
    enabled = false,
    stats = {},
    window = nil,
    profilerWindow = nil,
}

function XToLevel:ProfileStart()
    if not XToLevel.PerfMonitor or not XToLevel.PerfMonitor.enabled then
        return nil
    end
    return (debugprofilestop and debugprofilestop()) or nil
end

function XToLevel:ProfileStop(tag, startTime)
    if not startTime or not XToLevel.PerfMonitor or not XToLevel.PerfMonitor.enabled then
        return
    end
    return XToLevel.PerfMonitor:ProfileStop(tag, startTime)
end

function XToLevel.PerfMonitor:ProfileStart()
    if not self.enabled then
        return nil
    end
    return (debugprofilestop and debugprofilestop()) or nil
end

function XToLevel.PerfMonitor:ProfileStop(tag, startTime)
    if not startTime or not self.enabled then
        return nil
    end
    local now = (debugprofilestop and debugprofilestop()) or 0
    local elapsed = now - startTime
    if elapsed < 0 then
        elapsed = 0
    end

    local entry = self.stats[tag]
    if not entry then
        entry = {
            tag = tag,
            count = 0,
            total = 0,
            min = elapsed,
            max = elapsed,
            b3 = 0,
            b5 = 0,
            b10 = 0,
            b20 = 0,
            b50 = 0,
        }
        self.stats[tag] = entry
    end

    entry.count = entry.count + 1
    entry.total = entry.total + elapsed
    if elapsed < entry.min then
        entry.min = elapsed
    end
    if elapsed > entry.max then
        entry.max = elapsed
    end

    
    if elapsed >= 50.0 then
        entry.b50 = entry.b50 + 1
    elseif elapsed >= 20.0 then
        entry.b20 = entry.b20 + 1
    elseif elapsed >= 10.0 then
        entry.b10 = entry.b10 + 1
    elseif elapsed >= 5.0 then
        entry.b5 = entry.b5 + 1
    elseif elapsed >= 3.0 then
        entry.b3 = entry.b3 + 1
    end

    return elapsed
end

function XToLevel.PerfMonitor:SetEnabled(state)
    self.enabled = (state == true)
end

function XToLevel.PerfMonitor:ResetStats()
    self.stats = {}
end

function XToLevel.PerfMonitor:GetSortedStats(sortBy)
    sortBy = sortBy or "total"
    local list = {}
    for _, entry in pairs(self.stats) do
        local avg = entry.count > 0 and (entry.total / entry.count) or 0
        table.insert(list, {
            tag = entry.tag,
            count = entry.count,
            total = entry.total,
            avg = avg,
            min = entry.min,
            max = entry.max,
            b3 = entry.b3 or 0,
            b5 = entry.b5 or 0,
            b10 = entry.b10 or 0,
            b20 = entry.b20 or 0,
            b50 = entry.b50 or 0,
        })
    end

    table.sort(list, function(a, b)
        if sortBy == "avg" then
            return a.avg > b.avg
        elseif sortBy == "count" then
            return a.count > b.count
        elseif sortBy == "max" then
            return a.max > b.max
        else
            return a.total > b.total
        end
    end)

    return list
end

function XToLevel.PerfMonitor:PrintMessage(msg)
    if XToLevel.Messages and XToLevel.Messages.Print then
        XToLevel.Messages:Print(msg)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(msg)
    else
        print(msg)
    end
end

function XToLevel.PerfMonitor:DumpStats(sortBy)
    local sorted = self:GetSortedStats(sortBy)
    if #sorted == 0 then
        self:PrintMessage((L and L["No profiling data collected."]) or "No profiling data collected.")
        return
    end

    local header = (L and L["=== XToLevelF Performance Stats ==="]) or "=== XToLevelF Performance Stats ==="
    self:PrintMessage(header)
    for _, item in ipairs(sorted) do
        local line = string.format("  [%s] x%d | total: %.3f ms | avg: %.4f ms | min: %.4f ms | max: %.4f ms",
            item.tag, item.count, item.total, item.avg, item.min, item.max)
        self:PrintMessage(line)
    end
end

function XToLevel.PerfMonitor:PrintStatus()
    local statusText = self.enabled and ((L and L["Perf Enabled"]) or "ENABLED") or ((L and L["Perf Disabled"]) or "DISABLED")
    local fmtStatus = (L and L["Performance Monitor is %s."]) or "Performance Monitor is %s."
    self:PrintMessage(string.format(fmtStatus, statusText))

    local tagCount = 0
    local callCount = 0
    local totalMs = 0
    for _, entry in pairs(self.stats) do
        tagCount = tagCount + 1
        callCount = callCount + entry.count
        totalMs = totalMs + entry.total
    end

    local fmtData = (L and L["Profiling data: %d tags, %d calls, %.3f ms total."]) or "Profiling data: %d tags, %d calls, %.3f ms total."
    self:PrintMessage(string.format(fmtData, tagCount, callCount, totalMs))
    self:PrintMessage((L and L["Perf: /xtlf perf [on|off|reset|dump|status]"]) or "Perf: /xtlf perf [on|off|reset|dump|status]")
end

function XToLevel.PerfMonitor:CreateWindow()
    if self.window then return self.window end
    if not CreateFrame or not UIParent then return nil end

    local f = CreateFrame("Frame", "XToLevelProfilerUI", UIParent, "BackdropTemplate")
    if UISpecialFrames then
        local found = false
        for _, n in ipairs(UISpecialFrames) do
            if n == "XToLevelProfilerUI" then found = true break end
        end
        if not found then table.insert(UISpecialFrames, "XToLevelProfilerUI") end
    end
    f:SetSize(780, 500)
    if f.SetMinResize then
        f:SetMinResize(650, 200)
    end
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")

    f:SetMovable(true)
    f:SetResizable(true)
    f:EnableMouse(true)
    if f.RegisterForDrag then
        f:RegisterForDrag("LeftButton")
    end
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)

    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 8, right = 8, top = 8, bottom = 8 }
        })
    end

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -16)
    f.title:SetText((L and L["Profiler Window Title"]) or "XToLevelF Profiler Histogram")

    
    local resizeGrip = CreateFrame("Button", nil, f)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
    if resizeGrip.SetNormalTexture then
        resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
        resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
        resizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    end
    resizeGrip:SetScript("OnMouseDown", function()
        local point = f:GetPoint()
        if point ~= "TOPLEFT" and UIParent then
            local left = f:GetLeft()
            local top = f:GetTop()
            if left and top then
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            end
        end
        if f.StartSizing then
            f:StartSizing("BOTTOMRIGHT")
        end
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        if f.StopMovingOrSizing then
            f:StopMovingOrSizing()
        end
    end)

    
    local cols = {
        { name = (L and L["Profiler Header Function"]) or "Function", align = "LEFT",  x = 5,   w = 210 },
        { name = (L and L["Profiler Header Calls"]) or "Calls",       align = "RIGHT", x = 220, w = 50 },
        { name = (L and L["Profiler Header Total"]) or "Total",       align = "RIGHT", x = 275, w = 65 },
        { name = (L and L["Profiler Header Avg"]) or "Avg",           align = "RIGHT", x = 345, w = 55 },
        { name = (L and L["Profiler Header Max"]) or "Max",           align = "RIGHT", x = 405, w = 55 },
        { name = ">3",                                                align = "RIGHT", x = 465, w = 40 },
        { name = ">5",                                                align = "RIGHT", x = 510, w = 40 },
        { name = ">10",                                               align = "RIGHT", x = 555, w = 40 },
        { name = ">20",                                               align = "RIGHT", x = 600, w = 40 },
        { name = ">50",                                               align = "RIGHT", x = 645, w = 40 },
    }
    f.cols = cols

    
    f.headers = {}
    for i, c in ipairs(cols) do
        local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        hdr:SetPoint("TOPLEFT", 16 + c.x, -45)
        hdr:SetWidth(c.w)
        hdr:SetJustifyH(c.align)
        hdr:SetText(c.name)
        f.headers[i] = hdr
    end

    
    local sep = f:CreateTexture(nil, "OVERLAY")
    sep:SetPoint("TOPLEFT", 16, -62)
    sep:SetPoint("TOPRIGHT", -36, -62)
    sep:SetHeight(1)
    if sep.SetColorTexture then
        sep:SetColorTexture(0.5, 0.5, 0.5, 0.5)
    end
    f.sep = sep

    
    f.gridScroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    f.gridScroll:SetPoint("TOPLEFT", 16, -68)
    f.gridScroll:SetPoint("BOTTOMRIGHT", -36, 50)
    f.gridScroll:Show()

    f.gridContent = CreateFrame("Frame", nil, f.gridScroll)
    f.gridContent:SetSize(700, 100)
    f.gridScroll:SetScrollChild(f.gridContent)

    f.columns = {}
    for i, c in ipairs(cols) do
        local txt = f.gridContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        txt:SetPoint("TOPLEFT", c.x, 0)
        txt:SetWidth(c.w)
        txt:SetJustifyH(c.align)
        txt:SetJustifyV("TOP")
        f.columns[i] = txt
    end

    
    f.textScroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    f.textScroll:SetPoint("TOPLEFT", 16, -45)
    f.textScroll:SetPoint("BOTTOMRIGHT", -36, 50)
    f.textScroll:Hide()

    f.edit = CreateFrame("EditBox", nil, f.textScroll)
    f.edit:SetMultiLine(true)
    if _G.ChatFontNormal then
        f.edit:SetFontObject(ChatFontNormal)
    end
    f.edit:SetWidth(700)
    f.edit:SetAutoFocus(false)
    f.edit:SetScript("OnEscapePressed", function(eb) eb:ClearFocus() end)
    f.textScroll:SetScrollChild(f.edit)

    
    f.btnClose = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.btnClose:SetSize(80, 22)
    f.btnClose:SetPoint("BOTTOMRIGHT", -20, 16)
    f.btnClose:SetText((L and L["Profiler Btn Close"]) or "Close")
    f.btnClose:SetScript("OnClick", function() f:Hide() end)

    f.btnCopy = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.btnCopy:SetSize(100, 22)
    f.btnCopy:SetPoint("RIGHT", f.btnClose, "LEFT", -8, 0)
    f.btnCopy:SetText((L and L["Profiler Btn Copy Data"]) or "Copy Data")
    f.btnCopy:SetScript("OnClick", function(btn)
        if f.textScroll:IsShown() then
            f.textScroll:Hide()
            f.gridScroll:Show()
            for _, hdr in ipairs(f.headers) do hdr:Show() end
            f.sep:Show()
            btn:SetText((L and L["Profiler Btn Copy Data"]) or "Copy Data")
        else
            f.gridScroll:Hide()
            for _, hdr in ipairs(f.headers) do hdr:Hide() end
            f.sep:Hide()
            f.textScroll:Show()
            btn:SetText((L and L["Profiler Btn Back To Grid"]) or "Back to Grid")
            if f.edit.HighlightText then f.edit:HighlightText() end
            if f.edit.SetFocus then f.edit:SetFocus() end
        end
    end)

    f.btnClear = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.btnClear:SetSize(90, 22)
    f.btnClear:SetPoint("RIGHT", f.btnCopy, "LEFT", -8, 0)
    f.btnClear:SetText((L and L["Profiler Btn Clear Data"]) or "Clear Data")
    f.btnClear:SetScript("OnClick", function()
        XToLevel.PerfMonitor:ResetStats()
        XToLevel.PerfMonitor:UpdateProfilerWindow()
    end)

    f.btnRefresh = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.btnRefresh:SetSize(80, 22)
    f.btnRefresh:SetPoint("RIGHT", f.btnClear, "LEFT", -8, 0)
    f.btnRefresh:SetText((L and L["Profiler Btn Refresh"]) or "Refresh")
    f.btnRefresh:SetScript("OnClick", function()
        XToLevel.PerfMonitor:UpdateProfilerWindow()
    end)

    
    f.enableCb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    f.enableCb:SetPoint("BOTTOMLEFT", 16, 14)
    f.enableCb.text = f.enableCb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.enableCb.text:SetPoint("LEFT", f.enableCb, "RIGHT", 4, 0)
    f.enableCb.text:SetText((L and L["Profiler Profiling Active"]) or "Profiling Active")
    f.enableCb:SetChecked(self.enabled)
    f.enableCb:SetScript("OnClick", function(cb)
        local isChecked = cb:GetChecked()
        XToLevel.PerfMonitor:SetEnabled(isChecked)
        XToLevel.PerfMonitor:UpdateProfilerWindow()
    end)

    f.autoRefreshCb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    f.autoRefreshCb:SetPoint("LEFT", f.enableCb.text, "RIGHT", 14, 0)
    f.autoRefreshCb.text = f.autoRefreshCb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.autoRefreshCb.text:SetPoint("LEFT", f.autoRefreshCb, "RIGHT", 4, 0)
    f.autoRefreshCb.text:SetText((L and L["Profiler Auto Refresh"]) or "Auto-Refresh (2s)")
    f.autoRefreshCb:SetChecked(false)

    f.onlySpikesCb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    f.onlySpikesCb:SetPoint("LEFT", f.autoRefreshCb.text, "RIGHT", 14, 0)
    f.onlySpikesCb.text = f.onlySpikesCb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.onlySpikesCb.text:SetPoint("LEFT", f.onlySpikesCb, "RIGHT", 4, 0)
    f.onlySpikesCb.text:SetText((L and L["Profiler Show Only Spikes"]) or "Show only >3 ms")
    f.onlySpikesCb:SetChecked(false)
    f.onlySpikesCb:SetScript("OnClick", function()
        XToLevel.PerfMonitor:UpdateProfilerWindow()
    end)

    
    f.timerAccumulator = 0
    f:SetScript("OnUpdate", function(frame, elapsed)
        if frame.autoRefreshCb and frame.autoRefreshCb:GetChecked() then
            frame.timerAccumulator = (frame.timerAccumulator or 0) + elapsed
            if frame.timerAccumulator >= 2.0 then
                frame.timerAccumulator = 0
                XToLevel.PerfMonitor:UpdateProfilerWindow()
            end
        else
            frame.timerAccumulator = 0
        end
    end)

    self.window = f
    self.profilerWindow = f
    return f
end

function XToLevel.PerfMonitor:UpdateProfilerWindow()
    if not self.window then return end
    local f = self.window

    local showOnlySpikes = f.onlySpikesCb and f.onlySpikesCb:GetChecked()
    if f.enableCb then
        f.enableCb:SetChecked(self.enabled)
    end

    local lines = {}
    table.insert(lines, "Function                       | Calls  | Total ms | Avg ms  | Max ms  || >3   | >5   | >10  | >20  | >50 ")
    table.insert(lines, "-------------------------------|--------|----------|---------|---------||------|------|------|------|------")

    local colTexts = { "", "", "", "", "", "", "", "", "", "" }
    local rowCount = 0
    local hasData = false

    local sortedKeys = {}
    for k in pairs(self.stats or {}) do table.insert(sortedKeys, k) end
    table.sort(sortedKeys)

    for _, funcName in ipairs(sortedKeys) do
        local s = self.stats[funcName]
        local calls = s.count or 0
        local total = s.total or 0
        local maxTime = s.max or 0
        local b3  = s.b3 or 0
        local b5  = s.b5 or 0
        local b10 = s.b10 or 0
        local b20 = s.b20 or 0
        local b50 = s.b50 or 0

        if not showOnlySpikes or (showOnlySpikes and maxTime >= 3.0) then
            hasData = true
            rowCount = rowCount + 1

            local avg = (calls > 0) and (total / calls) or 0
            local shortName = funcName
            if #shortName > 30 then shortName = shortName:sub(1, 27) .. "..." end

            local rawLine = string.format("%-30s | %6d | %8.2f | %7.2f | %7.2f || %4d | %4d | %4d | %4d | %4d",
                shortName, calls, total, avg, maxTime, b3, b5, b10, b20, b50)
            table.insert(lines, rawLine)

            local maxColor = (maxTime >= 10.0) and "ffff0000" or ((maxTime >= 5.0) and "ffff7f00" or "ff00ff00")
            local function fmtBucket(val, colorHex)
                if val == 0 then return string.format("|cff666666%d|r", val) end
                return string.format("|c%s%d|r", colorHex, val)
            end

            colTexts[1]  = colTexts[1]  .. "|cff00ccff" .. shortName .. "|r\n"
            colTexts[2]  = colTexts[2]  .. tostring(calls) .. "\n"
            colTexts[3]  = colTexts[3]  .. string.format("%.2f", total) .. "\n"
            colTexts[4]  = colTexts[4]  .. string.format("%.2f", avg) .. "\n"
            colTexts[5]  = colTexts[5]  .. string.format("|c%s%.2f|r\n", maxColor, maxTime)
            colTexts[6]  = colTexts[6]  .. fmtBucket(b3, "ffffff00") .. "\n"
            colTexts[7]  = colTexts[7]  .. fmtBucket(b5, "ffff7f00") .. "\n"
            colTexts[8]  = colTexts[8]  .. fmtBucket(b10, "ffff4400") .. "\n"
            colTexts[9]  = colTexts[9]  .. fmtBucket(b20, "ffff0000") .. "\n"
            colTexts[10] = colTexts[10] .. fmtBucket(b50, "ffff00ff") .. "\n"
        end
    end

    if not hasData then
        local msg = showOnlySpikes
            and ((L and L["Profiler No Spikes"]) or "No functions exceeded 3ms execution time.")
            or ((L and L["Profiler No Data Recorded"]) or "No profiling data recorded yet. Use /xtlf perf on or enable the checkbox.")
        table.insert(lines, msg)
        colTexts[1] = msg
    end

    if f.edit and f.edit.SetText then
        f.edit:SetText(table.concat(lines, "\n"))
    end

    for i = 1, 10 do
        if f.columns[i] and f.columns[i].SetText then
            f.columns[i]:SetText(colTexts[i])
        end
    end

    if f.gridContent and f.gridContent.SetHeight then
        f.gridContent:SetHeight(math.max(10, rowCount * 14))
    end
end

function XToLevel.PerfMonitor:ShowWindow()
    if not self.window then
        self:CreateWindow()
    end
    if self.window then
        self:UpdateProfilerWindow()
        self.window:Show()
    end
end

function XToLevel.PerfMonitor:HideWindow()
    if self.window then
        self.window:Hide()
    end
end

function XToLevel.PerfMonitor:ToggleWindow()
    if self.window and self.window:IsShown() then
        self:HideWindow()
    else
        self:ShowWindow()
    end
end

function XToLevel.PerfMonitor:HandleSlashCommand(subcmd)
    subcmd = (type(subcmd) == "string" and subcmd:match("^%s*(.-)%s*$"):lower()) or ""
    if subcmd == "" or subcmd == "show" or subcmd == "window" or subcmd == "report" or subcmd == "ui" then
        self:ShowWindow()
    elseif subcmd == "hide" or subcmd == "close" then
        self:HideWindow()
    elseif subcmd == "toggle" then
        self:ToggleWindow()
    elseif subcmd == "on" or subcmd == "start" then
        self:SetEnabled(true)
        self:PrintMessage((L and L["Performance monitoring enabled."]) or "Performance monitoring enabled.")
        if self.window and self.window:IsShown() then
            self:UpdateProfilerWindow()
        end
    elseif subcmd == "off" or subcmd == "stop" then
        self:SetEnabled(false)
        self:PrintMessage((L and L["Performance monitoring disabled."]) or "Performance monitoring disabled.")
        if self.window and self.window:IsShown() then
            self:UpdateProfilerWindow()
        end
    elseif subcmd == "reset" or subcmd == "clear" then
        self:ResetStats()
        self:PrintMessage((L and L["Performance monitoring data reset."]) or "Performance monitoring data reset.")
        if self.window and self.window:IsShown() then
            self:UpdateProfilerWindow()
        end
    elseif subcmd == "dump" then
        self:DumpStats()
    else
        self:PrintStatus()
    end
end
