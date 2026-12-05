


local FDJ = _G.ForeverDungeonJournal_NS
if not FDJ then return end

local MIN, MAX, STEP, DEFAULT = 0, 1, 0.1, 0.9
local LABEL = {
    enUS = "Boss icons", deDE = "Boss-Symbole", frFR = "Icônes des boss", esES = "Iconos de jefes",
    itIT = "Icone dei boss", ptBR = "Ícones de chefes", ruRU = "Значки боссов", koKR = "우두머리 아이콘",
    zhCN = "首领图标", zhTW = "首領圖示",
}










local HIDE_TIP = {
    enUS = "Right-click to hide button", deDE = "Rechtsklick, um die Schaltfläche auszublenden",
    frFR = "Clic droit pour masquer le bouton", esES = "Clic derecho para ocultar el botón",
    itIT = "Clic destro per nascondere il pulsante", ptBR = "Clique com o botão direito para ocultar o botão",
    ruRU = "Правый клик — скрыть кнопку", koKR = "우클릭하여 버튼 숨기기",
    zhCN = "右键点击隐藏按钮", zhTW = "右鍵點擊隱藏按鈕",
}
HIDE_TIP.esMX = HIDE_TIP.esES
local OPTION_OF = { boss = "OPT_HIDE_MAP_BOSS_BUTTON", quests = "OPT_HIDE_MAP_QUESTS_BUTTON" }
local DB_KEY = { boss = "mapHideBossButton", quests = "mapHideQuestsButton" }

function FDJ.IsMapButtonHidden(which)
    local key = DB_KEY[which]
    return key ~= nil and ForeverDungeonJournalDB ~= nil and ForeverDungeonJournalDB[key] == true
end

local function RedrawMap()
    local frame = _G.ForeverDungeonJournalFrame
    local dungeon = FDJ.GetSelectedDungeon and FDJ.GetSelectedDungeon()
    local data = dungeon and FDJ.DUNGEON_MAPS and FDJ.DUNGEON_MAPS[dungeon]
    if data and frame and FDJ.RenderCustomDungeonMap then
        pcall(FDJ.RenderCustomDungeonMap, data, frame.dungeonMapFloor)
    end
end

function FDJ.SetMapButtonHidden(which, on)
    local key = DB_KEY[which]
    if not key then return end
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    ForeverDungeonJournalDB[key] = on and true or nil
    RedrawMap()
end


local function LabelHint(box, label, which, onLeftClick)
    local h = box.fdjHint
    if not h then
        h = CreateFrame("Button", nil, box)
        box.fdjHint = h
        h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        h:SetScript("OnEnter", function(self)
            local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "enUS"
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(HIDE_TIP[lang] or HIDE_TIP.enUS, 1, 1, 1)
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        h:SetScript("OnClick", function(self, button)
            if button == "RightButton" then
                GameTooltip:Hide()
                if FDJ.OpenSettingsAt then FDJ.OpenSettingsAt(OPTION_OF[self.fdjWhich]) end
            elseif self.fdjLeft then
                self.fdjLeft()
            end
        end)
    end
    h.fdjWhich, h.fdjLeft = which, onLeftClick
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", label, "TOPLEFT", 0, 2)
    h:SetPoint("BOTTOMRIGHT", label, "BOTTOMRIGHT", 2, -2)
    h:SetFrameLevel(box:GetFrameLevel() + 5)
    h:Show()
end

function FDJ.MapBossScale()
    local v = ForeverDungeonJournalDB and tonumber(ForeverDungeonJournalDB.mapBossScale)
    if not v then return DEFAULT end
    return math.max(MIN, math.min(MAX, v))
end

local function SetScale(v)
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    v = math.floor(math.max(MIN, math.min(MAX, v)) * 10 + 0.5) / 10

    ForeverDungeonJournalDB.mapBossScale = v
    local frame = _G.ForeverDungeonJournalFrame
    local dungeon = FDJ.GetSelectedDungeon and FDJ.GetSelectedDungeon()
    local data = dungeon and FDJ.DUNGEON_MAPS and FDJ.DUNGEON_MAPS[dungeon]
    if data and frame and FDJ.RenderCustomDungeonMap then
        pcall(FDJ.RenderCustomDungeonMap, data, frame.dungeonMapFloor)
    end
end

local function MakeButton(parent, text)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    FDJ.OwnFonts(b)
    b:SetSize(24, 22)
    b:SetText(text)
    return b
end


function FDJ.UpdateMapBossSizer(panel, holder, floorButtons)
    local c = panel.fdjBossSizer
    if not c then
        c = CreateFrame("Frame", nil, panel, "BackdropTemplate")
        panel.fdjBossSizer = c
        c:SetSize(92, 46)
        c:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        c:SetBackdropColor(0, 0, 0, 0.75)
        c:SetBackdropBorderColor(0.45, 0.38, 0.25, 1)

        c.label = c:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlightSmall")
        c.label:SetPoint("TOP", 0, -6)
        c.value = c:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontNormalSmall")
        c.value:SetWidth(36)
        c.value:SetPoint("BOTTOM", 0, 9)
        c.minus = MakeButton(c, "-")
        c.minus:SetSize(22, 20)
        c.minus:SetPoint("RIGHT", c.value, "LEFT", 0, 0)
        c.plus = MakeButton(c, "+")
        c.plus:SetSize(22, 20)
        c.plus:SetPoint("LEFT", c.value, "RIGHT", 0, 0)
        c.minus:SetScript("OnClick", function() SetScale(FDJ.MapBossScale() - STEP) end)
        c.plus:SetScript("OnClick", function() SetScale(FDJ.MapBossScale() + STEP) end)
    end
    local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "enUS"
    c.label:SetText(LABEL[lang] or LABEL.enUS)
    c.value:SetText(math.floor(FDJ.MapBossScale() * 100 + 0.5) .. "%")
    c:SetWidth(math.max(92, (c.label:GetStringWidth() or 60) + 14))
    if FDJ.MapBossScale() <= 0 then c.minus:Disable() else c.minus:Enable() end
    if FDJ.MapBossScale() >= MAX then c.plus:Disable() else c.plus:Enable() end

    c:ClearAllPoints()
    c:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 8, 8)
    c:SetFrameLevel(holder:GetFrameLevel() + 30)
    LabelHint(c, c.label, "boss")
    local bossHidden = FDJ.IsMapButtonHidden("boss")
    c:SetShown(not bossHidden)
    if FDJ.UpdateMapQuestToggle then pcall(FDJ.UpdateMapQuestToggle, panel, holder, (not bossHidden) and c or nil) end
end







local HIDE_LABEL = {
    enUS = "Hide quests", deDE = "Quests ausblenden", frFR = "Masquer les quêtes", esES = "Ocultar misiones",
    itIT = "Nascondi missioni", ptBR = "Ocultar missões", ruRU = "Скрыть задания", koKR = "퀘스트 숨기기",
    zhCN = "隐藏任务", zhTW = "隱藏任務",
}






local shownAnyway = {}
local function AllDone(name)
    return name ~= nil and FDJ.MapQuestsAllDoneInside ~= nil and FDJ.MapQuestsAllDoneInside(name) == true
end
local function Selected()
    return FDJ.GetSelectedDungeon and (FDJ.GetSelectedDungeon()) or nil
end
function FDJ.MapQuestsHidden(dungeonName)
    if ForeverDungeonJournalDB ~= nil and ForeverDungeonJournalDB.mapHideQuests == true then return true end
    local name = dungeonName or Selected()
    return name ~= nil and not shownAnyway[name] and AllDone(name)
end

local function Redraw()
    local frame = _G.ForeverDungeonJournalFrame
    local dungeon = FDJ.GetSelectedDungeon and FDJ.GetSelectedDungeon()
    local data = dungeon and FDJ.DUNGEON_MAPS and FDJ.DUNGEON_MAPS[dungeon]
    if data and frame and FDJ.RenderCustomDungeonMap then
        pcall(FDJ.RenderCustomDungeonMap, data, frame.dungeonMapFloor)
    end
end

function FDJ.SetMapQuestsHidden(on)
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    local name = Selected()
    if name and AllDone(name) then


        shownAnyway[name] = (not on) and true or nil
        if not on then ForeverDungeonJournalDB.mapHideQuests = nil end
    else
        ForeverDungeonJournalDB.mapHideQuests = on and true or nil
    end
    Redraw()
end

function FDJ.UpdateMapQuestToggle(panel, holder, sizer)
    local q = panel.fdjQuestToggle
    if not q then
        q = CreateFrame("Frame", nil, panel, "BackdropTemplate")
        panel.fdjQuestToggle = q
        q:SetHeight(28)
        q:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        q:SetBackdropColor(0, 0, 0, 0.75)
        q:SetBackdropBorderColor(0.45, 0.38, 0.25, 1)
        q.check = CreateFrame("CheckButton", nil, q, "UICheckButtonTemplate")
        FDJ.OwnFonts(q.check)
        q.check:SetSize(22, 22)
        q.check:SetPoint("LEFT", 4, 0)
        q.label = q:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlightSmall")
        q.label:SetPoint("LEFT", q.check, "RIGHT", 0, 1)
        q.label:SetJustifyH("LEFT")
        q.check:SetScript("OnClick", function(self)
            FDJ.SetMapQuestsHidden(self:GetChecked() and true or false)
        end)
    end
    local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "enUS"
    q.label:SetText(HIDE_LABEL[lang] or HIDE_LABEL.enUS)
    q.check:SetChecked(FDJ.MapQuestsHidden())
    local w = math.max(sizer and sizer:GetWidth() or 92, 4 + 22 + (q.label:GetStringWidth() or 60) + 10)
    q:SetWidth(w)
    if sizer and sizer.GetWidth and sizer:GetWidth() < w then sizer:SetWidth(w) end
    q:ClearAllPoints()
    if sizer then
        q:SetPoint("BOTTOMLEFT", sizer, "TOPLEFT", 0, 4)
    else

        q:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 8, 8)
    end
    q:SetFrameLevel(holder:GetFrameLevel() + 30)


    LabelHint(q, q.label, "quests", function() q.check:Click() end)
    q:SetShown(not FDJ.IsMapButtonHidden("quests"))
end

