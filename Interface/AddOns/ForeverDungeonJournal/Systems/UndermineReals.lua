
























































local FDJ = _G.ForeverDungeonJournal_NS
if not FDJ then return end

local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local GLOW = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\TickGlow"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
local REAL_ITEM = 226404
local REAL_CURRENCY = 3469
local REAL_CAP = 165
local REAL_ICON = "Interface\\Icons\\INV_Misc_Coin_16"




local NAMES = {
    enUS = "Tarnished Undermine Real",
    deDE = "Angelaufener Real aus Undermine",
    frFR = "Réal de Terremine terni",
    esES = "Real deslustrado de Minahonda",
    itIT = "Tarnished Undermine Real",
    ptBR = "Real da Inframina Desgastado",
    ruRU = "Потускневший реал Нижней шахты",
    koKR = "빛바랜 언더마인화",
    zhCN = "褐色的安德麦雷亚尔",
    zhTW = "黯淡的幽坑城真币",
}

do
    local strings = {
        enUS = { REALS_ONLY_MINE = "Only for me", REALS_DROPS = "Drops once a day from bosses from high level dungeons, starting from BRD.", REALS_REDEEM = "Redeem in Booty Bay",
            REALS_ICON_TIP = "All the rewards you can get with them.",
            OPT_SHOW_REALS = "Show Tarnished Undermine Real",
            OPT_SHOW_REALS_TIP = "Shows the Tarnished Undermine Real icon on the journal's home page. Untick it to hide the icon; you can also right-click the icon and pick Hide." },
        deDE = { REALS_ONLY_MINE = "Nur für mich", REALS_DROPS = "Fällt einmal am Tag bei Bossen in hochstufigen Dungeons, ab BRD.", REALS_REDEEM = "In der Beutebucht einlösen",
            REALS_ICON_TIP = "Alle Belohnungen, die du dafür bekommen kannst.",
            OPT_SHOW_REALS = "Angelaufener Real aus Undermine anzeigen",
            OPT_SHOW_REALS_TIP = "Zeigt das Symbol „Angelaufener Real aus Undermine“ auf der Startseite des Journals. Entferne den Haken, um es auszublenden; geht auch per Rechtsklick auf das Symbol → Ausblenden." },
        frFR = { REALS_ONLY_MINE = "Seulement pour moi", REALS_DROPS = "Tombe une fois par jour sur les boss des donjons de haut niveau, à partir de BRD.", REALS_REDEEM = "À échanger à Baie-du-Butin",
            REALS_ICON_TIP = "Toutes les récompenses que vous pouvez obtenir avec.",
            OPT_SHOW_REALS = "Afficher Réal de Terremine terni",
            OPT_SHOW_REALS_TIP = "Affiche l'icône Réal de Terremine terni sur la page d'accueil du journal. Décochez-la pour masquer l'icône ; clic droit sur l'icône → Masquer fonctionne aussi." },
        esES = { REALS_ONLY_MINE = "Solo para mí", REALS_DROPS = "Cae una vez al día de los jefes de mazmorras de nivel alto, a partir de BRD.", REALS_REDEEM = "Canjéalos en Bahía del Botín",
            REALS_ICON_TIP = "Todas las recompensas que puedes conseguir con ellos.",
            OPT_SHOW_REALS = "Mostrar Real deslustrado de Minahonda",
            OPT_SHOW_REALS_TIP = "Muestra el icono de Real deslustrado de Minahonda en la página de inicio del diario. Desmárcala para ocultar el icono; también puedes hacer clic derecho en el icono y elegir Ocultar." },
        itIT = { REALS_ONLY_MINE = "Solo per me", REALS_DROPS = "Si ottiene una volta al giorno dai boss dei dungeon di alto livello, a partire da BRD.", REALS_REDEEM = "Riscattali a Baia del Bottino",
            REALS_ICON_TIP = "Tutte le ricompense che puoi ottenere con essi.",
            OPT_SHOW_REALS = "Mostra Tarnished Undermine Real",
            OPT_SHOW_REALS_TIP = "Mostra l'icona Tarnished Undermine Real nella pagina iniziale del diario. Togli la spunta per nasconderla; puoi anche fare clic destro sull'icona e scegliere Nascondi." },
        ptBR = { REALS_ONLY_MINE = "Só para mim", REALS_DROPS = "Cai uma vez por dia de chefes de masmorras de nível alto, a partir de BRD.", REALS_REDEEM = "Troque em Angra do Butim",
            REALS_ICON_TIP = "Todas as recompensas que você pode obter com eles.",
            OPT_SHOW_REALS = "Mostrar Real da Inframina Desgastado",
            OPT_SHOW_REALS_TIP = "Mostra o ícone de Real da Inframina Desgastado na página inicial do diário. Desmarque para ocultar o ícone; você também pode clicar com o botão direito no ícone e escolher Ocultar." },
        ruRU = { REALS_ONLY_MINE = "Только для меня", REALS_DROPS = "Выпадает раз в день с боссов подземелий высокого уровня, начиная с BRD.", REALS_REDEEM = "Обменять в Пиратской Бухте",
            REALS_ICON_TIP = "Все награды, которые можно за них получить.",
            OPT_SHOW_REALS = "Показывать «Потускневший реал Нижней шахты»",
            OPT_SHOW_REALS_TIP = "Показывает значок «Потускневший реал Нижней шахты» на главной странице журнала. Снимите галочку, чтобы скрыть значок; также можно щёлкнуть по значку правой кнопкой и выбрать «Скрыть»." },
        koKR = { REALS_ONLY_MINE = "나를 위한 것만", REALS_DROPS = "BRD부터 고레벨 던전의 우두머리에게서 하루에 한 번 획득합니다.", REALS_REDEEM = "무법항에서 교환",
            REALS_ICON_TIP = "이것으로 얻을 수 있는 모든 보상입니다.",
            OPT_SHOW_REALS = "빛바랜 언더마인화 표시",
            OPT_SHOW_REALS_TIP = "도감 첫 페이지에 빛바랜 언더마인화 아이콘을 표시합니다. 체크를 해제하면 아이콘이 숨겨지며, 아이콘을 우클릭하고 숨기기를 선택해도 됩니다." },
        zhCN = { REALS_ONLY_MINE = "仅限自己", REALS_DROPS = "从BRD开始，高等级地下城的首领每天掉落一次。", REALS_REDEEM = "在藏宝海湾兑换",
            REALS_ICON_TIP = "可以用它们换取的所有奖励。",
            OPT_SHOW_REALS = "显示褐色的安德麦雷亚尔",
            OPT_SHOW_REALS_TIP = "在日志首页显示褐色的安德麦雷亚尔图标。取消勾选即可隐藏图标；也可以右键点击图标并选择隐藏。" },
        zhTW = { REALS_ONLY_MINE = "僅限自己", REALS_DROPS = "從BRD開始，高等級地城的首領每天掉落一次。", REALS_REDEEM = "在藏寶海灣兌換",
            REALS_ICON_TIP = "可以用它們換取的所有獎勵。",
            OPT_SHOW_REALS = "顯示黯淡的幽坑城真币",
            OPT_SHOW_REALS_TIP = "在日誌首頁顯示黯淡的幽坑城真币圖示。取消勾選即可隱藏圖示；也可以右鍵點擊圖示並選擇隱藏。" },
    }
    strings.esMX = strings.esES
    for locale, entries in pairs(strings) do
        local t = FDJ.Locales and FDJ.Locales[locale]
        if t then
            for key, value in pairs(entries) do
                if t[key] == nil then t[key] = value end
            end
        end
    end
end

local function L(key, ...)
    if FDJ.L then return FDJ.L(key, ...) end
    return key
end
local function ClientText()
    return not FDJ.CanUseClientLocalizedText or FDJ.CanUseClientLocalizedText()
end
local function Num(v, default)
    v = tonumber(v)
    if not v or v <= 0 then return default end
    return v
end



function FDJ.UndermineRealName()
    if ClientText() then
        local name
        if C_Item and C_Item.GetItemNameByID then
            local ok, v = pcall(C_Item.GetItemNameByID, REAL_ITEM)
            if ok and type(v) == "string" and v ~= "" then name = v end
        end
        if not name and type(GetItemInfo) == "function" then
            local ok, v = pcall(GetItemInfo, REAL_ITEM)
            if ok and type(v) == "string" and v ~= "" then name = v end
        end
        if name then return name end
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, REAL_ITEM) end
    end
    local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "enUS"
    if lang == "esMX" then lang = "esES" end
    return NAMES[lang] or NAMES.enUS
end



local function RealIcon()
    local icon
    if C_Item and C_Item.GetItemIconByID then
        local ok, v = pcall(C_Item.GetItemIconByID, REAL_ITEM)
        if ok and v then icon = v end
    end
    if not icon and type(GetItemIcon) == "function" then
        local ok, v = pcall(GetItemIcon, REAL_ITEM)
        if ok and v then icon = v end
    end
    return icon or REAL_ICON
end

local function Journal() return _G.ForeverDungeonJournalFrame end



local REWARDS = {
    { 272151, 5 },
    { 272393, 100 },
    { 272394, 100 },

    { 272395, 100 },
    { 272398, 100 },
    { 272401, 100 },
    { 272396, 100 },
    { 272402, 100 },
    { 272397, 100 },
    { 272399, 100 },
    { 272410, 100 },
    { 272405, 100 },
    { 272403, 100 },
    { 272404, 100 },
    { 272406, 75 },
    { 272407, 75 },
    { 272408, 75 },
    { 272409, 75 },
    { 272411, 75 },
    { 272413, 75 },
    { 272414, 75 },
    { 272415, 75 },
    { 272427, 50 },
    { 272428, 50 },
    { 272429, 50 },
    { 272430, 50 },
    { 272431, 50 },
    { 272432, 50 },
    { 272433, 50 },
    { 272434, 50 },
    { 272435, 50 },
    { 272436, 50 },
    { 272437, 125 },
    { 272438, 125 },
    { 272439, 125 },
    { 272440, 125 },
}

local REWARD_NAMES = {
    [272151] = "Damaged Undermine Supply Crate", [272393] = "Magician's Cord", [272394] = "Penitent's Cinch",
    [272406] = "Channeler's Ring", [272407] = "Blessed Band of Light", [272408] = "Cutthroat's Signet",
    [272409] = "Ring of Awareness", [272411] = "Arcanoweave Cloak", [272413] = "Drape of Recovery",
    [272414] = "Howler's Furs", [272415] = "Stalwart Cloak", [272427] = "Howling Idol", [272428] = "Enraged Idol",
    [272429] = "Idol of Synthesis", [272430] = "Swarming Idol", [272431] = "Tidal Totem",
    [272432] = "Totem of the Maelstrom", [272433] = "Burning Totem", [272434] = "Sentinel's Libram",
    [272435] = "Libram of Law", [272436] = "Libram of Economy", [272437] = "Adaptive Combat Assistant",
    [272438] = "Weakness Analyzer", [272439] = "Serenity Field", [272440] = "Defender's Grip Stabilizer",
    [272395] = "Assassin's Waistguard", [272398] = "Caretaker's Cord", [272401] = "Elunite Cord",
    [272396] = "Shifter's Belt", [272402] = "Prophet's Waistcord", [272397] = "Ranger's Belt",
    [272399] = "Stormseeker's Girdle", [272410] = "Windseeker's Belt", [272405] = "Redeemer's Waistcord",
    [272403] = "Valiant's Waistguard", [272404] = "Vindicator's Belt",
}



local FOR_CLASSES = {
    [272393] = { PRIEST = true, MAGE = true, WARLOCK = true },
    [272394] = { PRIEST = true },
    [272395] = { ROGUE = true },
    [272398] = { DRUID = true },
    [272401] = { DRUID = true },
    [272396] = { DRUID = true },
    [272402] = { SHAMAN = true },
    [272397] = { HUNTER = true },
    [272399] = { SHAMAN = true },
    [272410] = { SHAMAN = true },
    [272405] = { PALADIN = true },
    [272403] = { WARRIOR = true },
    [272404] = { PALADIN = true },
    [272427] = { DRUID = true }, [272428] = { DRUID = true }, [272429] = { DRUID = true }, [272430] = { DRUID = true },
    [272431] = { SHAMAN = true }, [272432] = { SHAMAN = true }, [272433] = { SHAMAN = true },
    [272434] = { PALADIN = true }, [272435] = { PALADIN = true }, [272436] = { PALADIN = true },
}
local function OnlyMine()
    return not (ForeverDungeonJournalDB and ForeverDungeonJournalDB.realsShowAll)
end
local function ForMe(id)
    local need = FOR_CLASSES[id]
    if not need then return true end
    if type(UnitClass) ~= "function" then return true end
    local _, class = UnitClass("player")
    if type(class) ~= "string" then return true end
    return need[class] == true
end
local ROW_H, ROW_GAP, COL_GAP = 52, 6, 10


FDJ.UNDERMINE_REAL_VENDOR = { mapID = 1434, x = 0.285, y = 0.758, label = "Pix Xizzix — Booty Bay", targetName = "Pix Xizzix", display = 121329, npc = 227853 }
local ROW_H_C, ROW_GAP_C = 28, 3

local function Compact()
    return ForeverDungeonJournalDB and ForeverDungeonJournalDB.realsCompact == true or false
end


local function QualityRGB(q)
    q = tonumber(q)
    if not q then return 1, 1, 1 end
    if C_Item and type(C_Item.GetItemQualityColor) == "function" then
        local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
        if ok and type(r) == "number" then return r, g, b end
    end
    if type(GetItemQualityColor) == "function" then
        local ok, r, g, b = pcall(GetItemQualityColor, q)
        if ok and type(r) == "number" then return r, g, b end
    end
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
    local rgb = FDJ.QUALITY_RGB and FDJ.QUALITY_RGB[q]
    if rgb then return rgb[1], rgb[2], rgb[3] end
    return 1, 1, 1
end

local function ItemData(id)
    local name, link, quality
    if type(GetItemInfo) == "function" then
        local ok, n, l, q = pcall(GetItemInfo, id)
        if ok then name, link, quality = n, l, q end
    end
    if not name and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    if quality == nil and C_Item and C_Item.GetItemQualityByID then
        local ok, q = pcall(C_Item.GetItemQualityByID, id)
        if ok then quality = q end
    end
    return name, link, quality
end


local function TypeLine(id)
    local itemType, subType, equipLoc
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, _, t, st, loc = pcall(C_Item.GetItemInfoInstant, id)
        if ok then itemType, subType, equipLoc = t, st, loc end
    elseif type(GetItemInfoInstant) == "function" then
        local ok, _, t, st, loc = pcall(GetItemInfoInstant, id)
        if ok then itemType, subType, equipLoc = t, st, loc end
    end
    local slot = type(equipLoc) == "string" and equipLoc ~= "" and _G[equipLoc] or nil
    local misc = _G.MISCELLANEOUS or "Miscellaneous"
    if slot and slot ~= "" then
        if type(subType) == "string" and subType ~= "" and subType ~= misc and subType ~= slot then
            return slot .. ", " .. subType
        end
        return slot
    end
    if type(subType) == "string" and subType ~= "" and subType ~= misc then return subType end
    return type(itemType) == "string" and itemType or ""
end

local function RealCount()
    local function Plain(v)
        if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
        return tonumber(v)
    end
    local have, cap
    if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
        local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, REAL_CURRENCY)
        if ok and type(info) == "table" then have, cap = Plain(info.quantity), Plain(info.maxQuantity) end
    end
    if have == nil and type(GetCurrencyInfo) == "function" then
        local ok, _, amount, _, _, _, total = pcall(GetCurrencyInfo, REAL_CURRENCY)
        if ok then have, cap = Plain(amount), Plain(total) end
    end
    if have == nil then return nil end
    if not cap or cap <= 0 then cap = REAL_CAP end
    return have, cap
end
local function Theme()
    return (FDJ.THEMES and FDJ.THEMES["Hall of Thanes"]) or {}
end
local function ItemIconOf(id)
    if C_Item and C_Item.GetItemIconByID then
        local ok, v = pcall(C_Item.GetItemIconByID, id)
        if ok and v then return v end
    end
    if type(GetItemIcon) == "function" then
        local ok, v = pcall(GetItemIcon, id)
        if ok and v then return v end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end


local panel



local function HideList(f)
    for _, part in ipairs({ f.homeScroll, f.homeEmptyText, f.homeShowAllButton, f.hideDungeonsButton }) do
        if part then part:Hide() end
    end
    if FDJ.HideHomeTop then pcall(FDJ.HideHomeTop, f) end
end

local function MakeRewardRow(parent)
    local row = CreateFrame("Button", nil, parent, "BackdropTemplate")
    row:SetHeight(ROW_H)
    row:RegisterForClicks("LeftButtonUp")
    row:SetBackdrop({ bgFile = WHITE, edgeFile = EDGE, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(38, 38)
    row.icon:SetPoint("LEFT", 10, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.coin = row:CreateTexture(nil, "ARTWORK")
    row.coin:SetSize(16, 16)
    row.coin:SetPoint("RIGHT", -10, 0)
    row.coin:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.cost = row:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontNormal")
    row.cost:SetPoint("RIGHT", row.coin, "LEFT", -4, 0)
    row.cost:SetJustifyH("RIGHT")
    row.cost:SetTextColor(1.00, 0.82, 0.27)
    row.name = row:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontNormal")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 10, -4)
    row.name:SetPoint("RIGHT", row.cost, "LEFT", -8, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.slot = row:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlightSmall")
    row.slot:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -5)
    row.slot:SetPoint("RIGHT", row.cost, "LEFT", -8, 0)
    row.slot:SetJustifyH("LEFT")
    row.slot:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
        local c = Theme().rowSelected or { 0.36, 0.22, 0.08, 0.95 }
        self:SetBackdropColor(c[1], c[2], c[3], 1)
        if not GameTooltip or not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.itemID)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        local c = Theme().lootRow or { 0.17, 0.11, 0.06, 0.94 }
        self:SetBackdropColor(c[1], c[2], c[3], c[4] or 0.94)
        if GameTooltip then GameTooltip:Hide() end
    end)

    row:SetScript("OnClick", function(self)
        if not self.itemID then return end
        if IsModifiedClick and IsModifiedClick() and HandleModifiedItemClick then
            local _, link = ItemData(self.itemID)
            if link then HandleModifiedItemClick(link) end
        end
    end)
    return row
end

local function Layout()
    if not panel then return end
    panel.icon:SetTexture(RealIcon())
    panel.title:SetText(FDJ.UndermineRealName())

    local have, cap = RealCount()
    panel.count:SetText(have and (tostring(have) .. " / " .. tostring(cap)) or "")
    panel.count:SetShown(have ~= nil)
    local theme = Theme()
    local back, border = theme.lootRow or { 0.17, 0.11, 0.06, 0.94 }, theme.border or { 0.52, 0.36, 0.16, 1 }

    panel.info:SetText(L("REALS_DROPS"))

    panel.mine.label:SetText(L("REALS_ONLY_MINE"))
    panel.mine:SetChecked(OnlyMine())
    local mineW = 22 + 2 + math.ceil(Num(panel.mine.label:GetStringWidth(), 70))
    panel.mine:SetHitRectInsets(0, -(mineW - 22), 0, 0)
    panel.mine:ClearAllPoints()
    panel.mine:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8 - (mineW - 22), -30)
    panel.info:SetWidth(math.max(200, Num(panel:GetWidth(), 860) - 16 - mineW - 16))
    panel.vendorText:SetText(L("REALS_REDEEM"))
    local vendor = FDJ.UNDERMINE_REAL_VENDOR
    if FDJ.DrawMobPortrait then
        pcall(FDJ.DrawMobPortrait, panel.vendor.tex, vendor.display)
    else
        panel.vendor.tex:SetTexture("Interface\\CharacterFrame\\TempPortrait")
    end
    local top = 36 + math.ceil(Num(panel.info:GetStringHeight(), 14)) + 8
    panel.vendor:ClearAllPoints()
    panel.vendor:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -top)
    top = top + 32 + 10
    panel.scroll:ClearAllPoints()
    panel.scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -top)
    panel.scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -22, 2)
    local compact = Compact()
    panel.compact.text:SetText(L(compact and "LOOT_DETAILED" or "LOOT_COMPACT"))
    panel.compact:SetWidth(math.max(104, math.ceil(Num(panel.compact.text:GetStringWidth(), 80) + 20)))
    local rowH, rowGap = compact and ROW_H_C or ROW_H, compact and ROW_GAP_C or ROW_GAP
    local width = math.max(300, math.floor((Num(panel.scroll:GetWidth(), 760)) - 4))
    panel.content:SetWidth(width)
    local cols = width >= 640 and 2 or 1
    local rowW = math.floor((width - (cols - 1) * COL_GAP) / cols)
    local english = (GetLocale and GetLocale() or "enUS") == "enUS"
    local coin = RealIcon()

    local shown = {}
    for _, entry in ipairs(REWARDS) do
        if not OnlyMine() or ForMe(entry[1]) then shown[#shown + 1] = entry end
    end
    for i, entry in ipairs(shown) do
        local id, cost = entry[1], entry[2]
        local row = panel.rows[i] or MakeRewardRow(panel.content)
        panel.rows[i] = row
        row.itemID = id
        local name, _, quality = ItemData(id)
        row:SetHeight(rowH)
        row.icon:SetSize(compact and 22 or 38, compact and 22 or 38)
        row.icon:ClearAllPoints()
        row.icon:SetPoint("LEFT", compact and 5 or 10, 0)
        row.name:ClearAllPoints()
        if compact then
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
        else
            row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 10, -4)
        end
        row.name:SetPoint("RIGHT", row.cost, "LEFT", -8, 0)
        row.name:SetFontObject(compact and "ForeverDJ_GameFontNormalSmall" or "ForeverDJ_GameFontNormal")
        row.cost:SetFontObject(compact and "ForeverDJ_GameFontNormalSmall" or "ForeverDJ_GameFontNormal")
        row.coin:SetSize(compact and 14 or 16, compact and 14 or 16)
        row.slot:SetShown(not compact)
        row.icon:SetTexture(ItemIconOf(id))
        row.name:SetText(name or (english and REWARD_NAMES[id]) or "")
        row.name:SetTextColor(QualityRGB(quality))
        row.cost:SetTextColor(1.00, 0.82, 0.27)
        row.slot:SetText(TypeLine(id))
        row.slot:SetTextColor(0.82, 0.74, 0.60)
        row.cost:SetText(tostring(cost))
        row.coin:SetTexture(coin)
        row:SetBackdropColor(back[1], back[2], back[3], back[4] or 0.94)
        row:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
        local col = (i - 1) % cols
        local line = math.floor((i - 1) / cols)
        row:SetWidth(rowW)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", panel.content, "TOPLEFT", col * (rowW + COL_GAP), -(line * (rowH + rowGap)))
        row:Show()
    end
    for i = #shown + 1, #panel.rows do panel.rows[i]:Hide() end
    local lines = math.ceil(#shown / cols)
    local height = lines * (rowH + rowGap)
    panel.content:SetHeight(math.max(1, height))
    local bar = rawget(panel.scroll, "ScrollBar") or _G["ForeverDungeonJournalRealsScrollScrollBar"]
    if type(bar) == "table" and bar.SetShown then bar:SetShown(height > Num(panel.scroll:GetHeight(), 0) + 1) end
end

local function Build(f)
    if panel then return panel end
    local home = f.homePanel
    panel = CreateFrame("Frame", "ForeverDungeonJournalRealsPanel", home)
    panel:SetPoint("TOPLEFT", home, "TOPLEFT", 14, -62)
    panel:SetPoint("BOTTOMRIGHT", home, "BOTTOMRIGHT", -14, 12)
    panel:SetFrameLevel((tonumber(home:GetFrameLevel()) or 1) + 6)
    panel:EnableMouse(true)
    panel.icon = panel:CreateTexture(nil, "ARTWORK")
    panel.icon:SetSize(26, 26)
    panel.icon:SetPoint("TOPLEFT", 6, -2)
    panel.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    panel.title = panel:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontNormalLarge")
    panel.title:SetPoint("LEFT", panel.icon, "RIGHT", 8, 0)
    panel.count = panel:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlightLarge")
    panel.count:SetPoint("LEFT", panel.title, "RIGHT", 12, 0)
    panel.title:SetTextColor(1.00, 0.82, 0.27)

    panel.compact = CreateFrame("Button", nil, panel, "BackdropTemplate")
    panel.compact:SetSize(104, 20)
    panel.compact:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -4)
    panel.compact:SetBackdrop({ bgFile = WHITE, edgeFile = EDGE, edgeSize = 9, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    panel.compact:SetBackdropColor(0.12, 0.10, 0.08, 0.95)
    panel.compact:SetBackdropBorderColor(0.52, 0.33, 0.11, 1)
    panel.compact.text = panel.compact:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontNormalSmall")
    panel.compact.text:SetPoint("CENTER")
    panel.compact:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    panel.compact:SetScript("OnClick", function()
        ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
        ForeverDungeonJournalDB.realsCompact = not Compact() or nil
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
            pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end
        if panel.scroll.SetVerticalScroll then panel.scroll:SetVerticalScroll(0) end
        Layout()
    end)

    panel.mine = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    if FDJ.OwnFonts then FDJ.OwnFonts(panel.mine) end
    panel.mine:SetSize(22, 22)
    panel.mine.label = panel.mine:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlightSmall")
    panel.mine.label:SetPoint("LEFT", panel.mine, "RIGHT", 2, 1)
    panel.mine.label:SetJustifyH("LEFT")
    panel.mine:SetScript("OnClick", function(self)
        ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
        ForeverDungeonJournalDB.realsShowAll = (not self:GetChecked()) or nil
        if panel.scroll.SetVerticalScroll then panel.scroll:SetVerticalScroll(0) end
        Layout()
    end)

    panel.info = panel:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlight")
    panel.info:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -36)
    panel.info:SetJustifyH("LEFT")
    panel.info:SetWordWrap(true)
    do
        local t = Theme().text or { 0.93, 0.84, 0.66 }
        panel.info:SetTextColor(t[1], t[2], t[3])
    end
    local b = CreateFrame("Button", nil, panel)
    b:SetSize(32, 32)
    b.disc = b:CreateTexture(nil, "BACKGROUND")
    b.disc:SetTexture(MASK)
    b.disc:SetPoint("CENTER")
    b.disc:SetSize(36, 36)
    b.disc:SetVertexColor(0.62, 0.46, 0.16, 1)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetTexture(MASK)
    b.hl:SetBlendMode("ADD")
    b.hl:SetAlpha(0.25)
    b.hl:SetAllPoints()
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(FDJ.UNDERMINE_REAL_VENDOR.targetName, 1.00, 0.82, 0.10)
        GameTooltip:AddLine(L("SHOW_LOCATION"), 1, 1, 1)
        GameTooltip:AddLine(L("ITEM_CLICK_MAP"), 0.35, 1.00, 0.35, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function()
        local loc = FDJ.UNDERMINE_REAL_VENDOR
        if loc and FDJ.MapMarkers and FDJ.MapMarkers.ShowRecordedLocationOnMap then
            FDJ.MapMarkers.ShowRecordedLocationOnMap(loc, loc.label)
        end
    end)
    panel.vendor = b
    panel.vendorText = panel:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontNormal")
    panel.vendorText:SetPoint("LEFT", b, "RIGHT", 10, 0)
    panel.vendorText:SetTextColor(1.00, 0.82, 0.27)

    panel.scroll = CreateFrame("ScrollFrame", "ForeverDungeonJournalRealsScroll", panel, "UIPanelScrollFrameTemplate")
    panel.scroll:SetPoint("TOPLEFT", 4, -36)
    panel.scroll:SetPoint("BOTTOMRIGHT", -22, 2)
    panel.content = CreateFrame("Frame", nil, panel.scroll)
    panel.content:SetSize(700, 1)
    panel.scroll:SetScrollChild(panel.content)
    panel.rows = {}
    panel:SetScript("OnSizeChanged", function(self)
        if self:IsShown() then Layout() end
    end)
    panel:SetScript("OnShow", function()
        HideList(f)
        if FDJ.PaintHomeTabs then pcall(FDJ.PaintHomeTabs) end
    end)

    panel:SetScript("OnHide", function()
        if f.homeScroll then f.homeScroll:Show() end
        if f.hideDungeonsButton then f.hideDungeonsButton:Show() end
        if FDJ.ShowHomeTop then pcall(FDJ.ShowHomeTop, f) end
        if home:IsShown() and FDJ.RefreshHomeCards then pcall(FDJ.RefreshHomeCards) end
        if FDJ.PaintHomeTabs then pcall(FDJ.PaintHomeTabs) end
    end)

    home:HookScript("OnHide", function() panel:Hide() end)

    local pending
    panel:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    panel:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    panel:SetScript("OnEvent", function(self)
        if pending or not self:IsVisible() then return end
        pending = true
        local function redraw()
            pending = nil
            if self:IsVisible() then Layout() end
        end
        if C_Timer and C_Timer.After then C_Timer.After(0.3, redraw) else redraw() end
    end)
    panel:Hide()
    return panel
end

function FDJ.IsRealsPageShown()
    local f = Journal()
    return panel ~= nil and panel:IsShown() and f ~= nil and f.currentView == "home"
end

function FDJ.HideRealsPage()
    if panel and panel:IsShown() then panel:Hide() end
end

local function ClickBack(f)
    if f and f.currentView ~= "home" and f.backButton then
        local back = f.backButton:GetScript("OnClick")
        if back then pcall(back, f.backButton) end
    end
end

function FDJ.OpenRealsPage()
    local f = Journal()
    if FDJ.ToggleJournal and not (f and f:IsShown()) then pcall(FDJ.ToggleJournal) end
    f = Journal()
    if not (f and f.homePanel) then return end
    ClickBack(f)
    Build(f)
    local tier = _G.ForeverDungeonJournalTierPanel
    if tier and tier:IsShown() then tier:Hide() end
    if FDJ.HidePvPPage then FDJ.HidePvPPage() end
    panel:Show()
    HideList(f)
    Layout()
    if FDJ.PaintHomeTabs then pcall(FDJ.PaintHomeTabs) end
end


local activeBefore = FDJ.ActiveHomeTab
FDJ.ActiveHomeTab = function(...)
    if FDJ.IsRealsPageShown() then return "reals" end
    if activeBefore then return activeBefore(...) end
    return "dungeons"
end

local tierBefore = FDJ.OpenTierPage
if tierBefore then
    FDJ.OpenTierPage = function(...)
        FDJ.HideRealsPage()
        return tierBefore(...)
    end
end
local dungeonsBefore = FDJ.ShowDungeonsTab
if dungeonsBefore then
    FDJ.ShowDungeonsTab = function(...)
        FDJ.HideRealsPage()
        return dungeonsBefore(...)
    end
end



local function Acquired()
    local char = ForeverDungeonJournalCharacterDB
    if type(char) == "table" and char.realsSeen then return true end
    local have = RealCount()
    local found = have ~= nil and have > 0
    if not found and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
        local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, REAL_CURRENCY)
        if ok and type(info) == "table" then
            local seen = info.discovered
            if not (type(issecretvalue) == "function" and issecretvalue(seen)) and seen == true then found = true end
        end
    end
    if found then
        ForeverDungeonJournalCharacterDB = ForeverDungeonJournalCharacterDB or {}
        ForeverDungeonJournalCharacterDB.realsSeen = true
    end
    return found
end



function FDJ.IsRealsIconHidden()
    local choice = ForeverDungeonJournalDB and ForeverDungeonJournalDB.hideReals
    if choice == true then return true end
    if choice == false then return false end
    return not Acquired()
end

local placed
local Place
local function Replace()
    if placed then pcall(Place, placed[1], placed[2], placed[3]) end
end

function FDJ.SetRealsIconHidden(hidden)
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    ForeverDungeonJournalDB.hideReals = hidden and true or false
    if hidden and FDJ.IsRealsPageShown() and FDJ.ShowDungeonsTab then FDJ.ShowDungeonsTab() end
    Replace()
    if FDJ.RefreshSettingsChecks then pcall(FDJ.RefreshSettingsChecks) end
end


local menu
local function ShowHideMenu(anchor)
    if not menu then
        menu = CreateFrame("Frame", "ForeverDungeonJournalRealsMenu", UIParent, "BackdropTemplate")
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:EnableMouse(true)
        menu:SetBackdrop({ bgFile = WHITE, edgeFile = EDGE, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        menu:SetBackdropColor(0.055, 0.05, 0.043, 0.98)
        menu:SetBackdropBorderColor(0.57, 0.43, 0.20, 1)
        local item = CreateFrame("Button", nil, menu)
        item:SetPoint("TOPLEFT", 5, -5)
        item:SetPoint("RIGHT", -5, 0)
        item:SetHeight(20)
        item:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        item.text = item:CreateFontString(nil, "OVERLAY", "ForeverDJ_GameFontHighlight")
        item.text:SetPoint("LEFT", 6, 0)
        item:SetScript("OnClick", function()
            menu:Hide()
            FDJ.SetRealsIconHidden(true)
            if FDJ.OpenSettingsAt then FDJ.OpenSettingsAt("OPT_SHOW_REALS") end
        end)
        menu.hide = item
        menu:SetScript("OnUpdate", function(self, elapsed)
            if self:IsMouseOver() or (self.fdjAnchor and self.fdjAnchor:IsMouseOver()) then
                self.fdjAway = 0
            else
                self.fdjAway = (self.fdjAway or 0) + elapsed
                if self.fdjAway > 0.6 then self:Hide() end
            end
        end)
    end
    menu.hide.text:SetText(L("TIER_HIDE"))
    menu:SetSize(math.max(110, Num(menu.hide.text:GetStringWidth(), 60) + 24), 30)
    menu.fdjAnchor = anchor
    menu.fdjAway = 0
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 4, -2)
    menu:Show()
    if GameTooltip then GameTooltip:Hide() end
end

local function Masked(owner, tex)
    if owner.CreateMaskTexture and tex.AddMaskTexture then
        local mask = owner:CreateMaskTexture()
        mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(tex)
        tex:AddMaskTexture(mask)
    end
end

local function BuildButton(frame)
    local home = frame.homePanel
    local b = CreateFrame("Button", nil, home)
    frame.realsButton = b
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetSize(36, 36)
    b:SetFrameLevel((tonumber(home:GetFrameLevel()) or 1) + 5)

    b.halo = b:CreateTexture(nil, "BACKGROUND", nil, -1)
    b.halo:SetTexture(GLOW)
    b.halo:SetBlendMode("ADD")
    b.halo:SetVertexColor(1, 0.82, 0.35)
    b.halo:SetAlpha(0.75)
    b.halo:SetPoint("CENTER")

    b.icon = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.icon:SetPoint("CENTER")
    b.icon:SetTexture(RealIcon())
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    Masked(b, b.icon)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetTexture(MASK)
    b.hl:SetBlendMode("ADD")
    b.hl:SetAlpha(0.25)
    b.hl:SetPoint("CENTER")
    b:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        self.icon:ClearAllPoints()
        self.icon:SetPoint("CENTER", 1, -1)
    end)
    b:SetScript("OnMouseUp", function(self)
        self.icon:ClearAllPoints()
        self.icon:SetPoint("CENTER")
    end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then ShowHideMenu(self) return end
        if GameTooltip then GameTooltip:Hide() end
        if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.IG_ABILITY_PAGE_TURN) or 836) end
        if FDJ.ActiveHomeTab() ~= "reals" then FDJ.OpenRealsPage() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(FDJ.UndermineRealName(), 1, 0.82, 0)
        GameTooltip:AddLine(L("REALS_ICON_TIP"), 1, 1, 1, true)
        GameTooltip:AddLine(L("TIER_HIDE_TIP"), 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end




Place = function(frame, raid, size)
    if not frame or not frame.homePanel or not raid then return end
    placed = { frame, raid, size }
    local b = frame.realsButton or BuildButton(frame)
    size = size or 40
    local inner = math.floor(size * 0.9 + 0.5)
    b:SetSize(inner, inner)
    b.icon:SetSize(inner, inner)
    b.hl:SetSize(inner, inner)
    local glow = math.floor(inner * 1.92 + 0.5)
    b.halo:SetSize(glow, glow)
    local anchor = raid
    for _, other in ipairs({ frame.tierButton or false, frame.onyxiaButton or false, frame.sleepingBagButton or false }) do
        if other and other:IsShown() then anchor = other break end
    end
    b:ClearAllPoints()
    b:SetPoint("LEFT", anchor, "RIGHT", size >= 40 and 12 or (size >= 30 and 10 or 8), 0)
    b:SetShown(not FDJ.IsRealsIconHidden())

    for _, other in ipairs({ frame.tierButton or false, frame.onyxiaButton or false, frame.sleepingBagButton or false }) do
        if other and not other.fdjRealsHooked then
            other.fdjRealsHooked = true
            other:HookScript("OnShow", Replace)
            other:HookScript("OnHide", Replace)
        end
    end
end




do
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_ENTERING_WORLD")
    watch:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    watch:SetScript("OnEvent", function(self, event, currencyType)
        if event == "CURRENCY_DISPLAY_UPDATE" and type(currencyType) == "number"
            and not (type(issecretvalue) == "function" and issecretvalue(currencyType))
            and currencyType ~= REAL_CURRENCY then
            return
        end
        local char = ForeverDungeonJournalCharacterDB
        if type(char) == "table" and char.realsSeen then
            self:UnregisterAllEvents()
            Replace()
            return
        end
        if Acquired() then
            self:UnregisterAllEvents()
            Replace()
        end
    end)
end





local PlaceBefore = FDJ.PlaceSleepingBagButton
FDJ.PlaceSleepingBagButton = function(frame, raid, size, ...)
    if PlaceBefore then pcall(PlaceBefore, frame, raid, size, ...) end
    pcall(Place, frame, raid, size)
    if FDJ.PaintHomeTabs then pcall(FDJ.PaintHomeTabs) end
end
