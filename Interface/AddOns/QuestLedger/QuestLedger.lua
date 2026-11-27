-- QuestLedger: writes what offline tools can't see (completed quests, quest log, bag quest items)
-- into QuestLedgerDB. SavedVariables are written on logout and /reload, so the snapshot is
-- refreshed right before that and after every quest turn-in.
local QUEST_CLASS = 12 -- Enum.ItemClass.Questitem
local Container = C_Container

local function CompletedQuests()
	if C_QuestLog.GetAllCompletedQuestIDs then
		local ids = C_QuestLog.GetAllCompletedQuestIDs()
		table.sort(ids)
		return ids
	end
	local ids = {}
	for id in pairs(GetQuestsCompleted and GetQuestsCompleted() or {}) do ids[#ids + 1] = id end
	table.sort(ids)
	return ids
end

local function QuestLog()
	local log = {}
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID and info.questID > 0 then
			log[info.questID] = info.title or true
		end
	end
	return log
end

-- every bag item that is quest-class, flagged as a quest item, or starts a quest
local function BagQuestItems()
	local items = {}
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, Container.GetContainerNumSlots(bag) do
			local info = Container.GetContainerItemInfo(bag, slot)
			if info then
				local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(info.itemID)
				local q = Container.GetContainerItemQuestInfo and Container.GetContainerItemQuestInfo(bag, slot) or {}
				if classID == QUEST_CLASS or q.isQuestItem or q.questID then
					local e = items[info.itemID] or { count = 0 }
					e.count = e.count + (info.stackCount or 1)
					e.name = info.hyperlink and info.hyperlink:match("%[(.-)%]") or e.name
					e.class = classID
					e.startsQuest = q.questID or e.startsQuest
					e.questActive = q.isActive or e.questActive
					items[info.itemID] = e
				end
			end
		end
	end
	return items
end

-- action bar contents (slot -> "spell:<name>" / "item:<name>" / "macro:<name>") so offline tools can check
-- what is bound; slots 73-120 are the stance pages (Battle 73-84, Defensive 85-96, Berserker 97-108)
local function ActionBars()
	local bars = {}
	for slot = 1, 180 do
		local kind, id = GetActionInfo(slot)
		if kind then
			local name
			if kind == "spell" then
				local info = C_Spell.GetSpellInfo(id)
				name = info and info.name
			elseif kind == "item" then
				name = C_Item.GetItemInfo(id)
			elseif kind == "macro" then
				name = GetActionText(slot) or GetMacroInfo(id)
			end
			bars[slot] = kind .. ":" .. tostring(name or id)
		end
	end
	return bars
end

local function Snapshot()
	local completed = CompletedQuests()
	-- On a real logout (not /reload) Forever already returns no completed quests and empty bags:
	-- that data is torn down, so keep the last good snapshot instead of saving empty tables.
	if #completed == 0 and QuestLedgerDB and QuestLedgerDB.completed and #QuestLedgerDB.completed > 0 then
		return
	end
	QuestLedgerDB = {
		time = time(),
		level = UnitLevel("player"),
		completed = completed,
		log = QuestLog(),
		bagQuestItems = BagQuestItems(),
		actionBars = ActionBars(),
	}
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("QUEST_TURNED_IN")
frame:SetScript("OnEvent", function(_, event)
	if event == "QUEST_TURNED_IN" then
		C_Timer.After(1, Snapshot) -- the completed flag is set a moment after the event
	else
		Snapshot()
	end
end)

SLASH_QUESTLEDGER1 = "/questledger"
SlashCmdList.QUESTLEDGER = function()
	Snapshot()
	local n = 0
	for _ in pairs(QuestLedgerDB.bagQuestItems) do n = n + 1 end
	print(("|cff33ff99QuestLedger|r: %d completed quests, %d bag quest items saved on next logout or /reload")
		:format(#QuestLedgerDB.completed, n))
end
