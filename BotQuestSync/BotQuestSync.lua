local L = BotQuestSync_L or {}

local QuestProgressCache = {}
local BotFullQuestLists = {}
local LastQueryTime = {}
local LastShareTime = {}
local EnTitleToQuestIDs = {} -- [enLower] = { id1, id2, ... }
local RuQuestIDToEnTitle = {}
local QuestIDToLocalTitle = {}

local ExpectOutWhisper = {}
local ExpectInReply = {}
local ExpectFullScanFrom = {}
local SuppressOutgoingUntil = 0
local SuppressAllBotWhispersUntil = 0
local SuppressShareMsgUntil = 0

local DefaultSettings = {
    autoQueryOnHover = true,
    autoShareOnHover = true,
    autoScanOnQuestLog = true,
    hideMatchedBlock = false,
    hideMissingInTooltip = false,
    queryCooldown = 8,
    hoverDelay = 0.2,
    maxMismatchedRows = 10,
    trackerScale = 1.0
}

local function GetSetting(key)
    if BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings[key] ~= nil then
        return BotQuestSyncDB.settings[key]
    end
    return DefaultSettings[key]
end

local function AddEnToIDMapping(enLower, qID)
    if not enLower or not qID then return end
    EnTitleToQuestIDs[enLower] = EnTitleToQuestIDs[enLower] or {}
    for _, existingID in ipairs(EnTitleToQuestIDs[enLower]) do
        if existingID == qID then
            RuQuestIDToEnTitle[qID] = enLower
            return
        end
    end
    table.insert(EnTitleToQuestIDs[enLower], qID)
    RuQuestIDToEnTitle[qID] = enLower
end

local DictInitialized = false
local function EnsureQuestDictionary()
    if DictInitialized then return end
    DictInitialized = true

    -- 1. Загружаем прямую таблицу [ID] = 'English Title' из новой базы
    if type(BotQuestSync_IDToEn) == "table" then
        for qID, enTitle in pairs(BotQuestSync_IDToEn) do
            if type(qID) == "number" and type(enTitle) == "string" then
                local cleanEn = enTitle:lower():match("^%s*(.-)%s*$")
                RuQuestIDToEnTitle[qID] = cleanEn
            end
        end
    end

    -- 2. Загружаем таблицу массивов ['english title'] = { id1, id2, ... }
    if type(BotQuestSync_EnToID) == "table" then
        for enLower, idList in pairs(BotQuestSync_EnToID) do
            if type(enLower) == "string" then
                local cleanEn = enLower:lower():match("^%s*(.-)%s*$")
                if type(idList) == "table" then
                    for _, qID in ipairs(idList) do
                        if type(qID) == "number" then
                            AddEnToIDMapping(cleanEn, qID)
                        end
                    end
                elseif type(idList) == "number" then
                    AddEnToIDMapping(cleanEn, idList)
                end
            end
        end
    end

    -- 3. Подмешиваем самообучаемый кэш аккаунта BotQuestSyncDB
    if BotQuestSyncDB and type(BotQuestSyncDB.idToEn) == "table" then
        for qID, enLower in pairs(BotQuestSyncDB.idToEn) do
            if type(qID) == "number" and type(enLower) == "string" then
                AddEnToIDMapping(enLower:lower(), qID)
            end
        end
    end
end

local function GetLocalTitleByQuestID(questID, fallbackEn)
    if not questID or questID == 99999 then return fallbackEn end
    if QuestIDToLocalTitle[questID] then return QuestIDToLocalTitle[questID] end

    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local title = C_QuestLog.GetTitleForQuestID(questID)
        if title and title ~= "" then
            QuestIDToLocalTitle[questID] = title
            return title
        end
    end
    return fallbackEn
end

local function IsOwnerInObjectiveTracker(tooltip)
    local owner = tooltip:GetOwner()
    while owner do
        if owner == ObjectiveTrackerFrame then
            return true
        end
        owner = owner:GetParent()
    end
    return false
end

local function StripColors(text)
    if not text then return "" end
    return text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
end

local function CleanName(name)
    if not name then return "" end
    local clean = StripColors(name):match("^%s*(.-)%s*$")
    local noRealm = clean:match("^([^-]+)") or clean
    return noRealm:match("^([^%s]+)") or noRealm
end

local function GetGroupBots()
    local bots = {}
    local myShort = CleanName(UnitName("player"))
    local num = GetNumGroupMembers()
    if num > 0 then
        local prefix = IsInRaid() and "raid" or "party"
        for i = 1, num do
            local unit = (prefix == "party" and i == num) and "player" or (prefix .. i)
            local fullName = UnitName(unit)
            if fullName and fullName ~= "" and fullName ~= "Unknown" then
                local short = CleanName(fullName)
                if short ~= myShort then
                    table.insert(bots, { short = short, full = fullName })
                end
            end
        end
    end
    return bots
end

local function IsPlayerQuestDone(questID, legacyCompleteFlag, logIndex)
    if legacyCompleteFlag == 1 or legacyCompleteFlag == true then return true end
    if C_QuestLog then
        if C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) then return true end
        if C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(questID) then return true end
    end
    if logIndex and SelectQuestLogEntry and GetQuestLogTitle then
        local prevSel = GetQuestLogSelection and GetQuestLogSelection()
        SelectQuestLogEntry(logIndex)
        local _, _, _, _, _, isComp = GetQuestLogTitle(logIndex)
        if prevSel and prevSel > 0 then SelectQuestLogEntry(prevSel) end
        if isComp == 1 then return true end
    end
    return false
end

local function GetMyQuestList()
    local list = {}
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        for i = 1, C_QuestLog.GetNumQuestLogEntries() do
            local info = C_QuestLog.GetInfo(i)
            if info and not info.isHeader and info.questID and info.questID > 0 then
                table.insert(list, {
                    index = i,
                    title = info.title,
                    questID = info.questID,
                    isComplete = IsPlayerQuestDone(info.questID, info.isComplete, i)
                })
            end
        end
    elseif GetNumQuestLogEntries then
        for i = 1, GetNumQuestLogEntries() do
            local title, _, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(i)
            if not isHeader and questID and questID > 0 then
                table.insert(list, {
                    index = i,
                    title = title,
                    questID = questID,
                    isComplete = IsPlayerQuestDone(questID, isComplete, i)
                })
            end
        end
    end
    return list
end

local function SafeGetQuestLink(questID, fallbackTitle)
    if not questID or questID == 99999 then return nil end
    if GetQuestLink then
        local ok, link = pcall(GetQuestLink, questID)
        if ok and link then return link end
    end
    if C_QuestLog and C_QuestLog.GetQuestLink then
        local ok, link = pcall(C_QuestLog.GetQuestLink, questID)
        if ok and link then return link end
    end
    local title = GetLocalTitleByQuestID(questID, fallbackTitle) or fallbackTitle or "Quest"
    return "|cffffff00|Hquest:" .. questID .. ":0|h[" .. title .. "]|h|r"
end













local ActiveBatchUntil = 0
local ActiveBatchQuestID = nil
local MismatchedList = {}
local UnshareableQuests = {}
local LastTriedShareQuestID = nil

local DONE_KEYWORDS = {
    "выполнено", "можно сдавать", "можно сдать",
    "complete", "completed", "ready for turn-in",
    "abgeschlossen", "fertig",
    "ukończono", "gotowe",
    "terminé", "terminée", "achevée",
    "completada", "completado",
    "completata", "completato"
}

local function IsDoneKeyword(str)
    if not str then return false end
    local lower = str:lower()
    for _, kw in ipairs(DONE_KEYWORDS) do
        if lower:find(kw, 1, true) then
            return true
        end
    end
    return false
end

local function ParseProgressNumbers(rawText)
    local text = rawText:match("^%s*(.-)%s*$")
    local hasDoneWord = IsDoneKeyword(text)

    local cur, req = text:match("(%d+)%s*/%s*(%d+)")
    if cur and req then
        local cNum, rNum = tonumber(cur), tonumber(req)
        local lineDone = hasDoneWord or (cNum >= rNum and rNum > 0)
        return text, lineDone, hasDoneWord, cur, req
    end

    if hasDoneWord then
        return L.FALLBACK_TURN_IN or "Ready for turn-in", true, true, nil, nil
    end

    return text, false, false, nil, nil
end

local function QuerySingleQuestFast(questID, questLink)
    if not GetSetting("autoQueryOnHover") then return end
    local bots = GetGroupBots()
    if #bots == 0 or not questID or not questLink then return end

    local now = GetTime()
    local cooldown = GetSetting("queryCooldown")
    if now < ActiveBatchUntil and ActiveBatchQuestID ~= questID then return end
    if LastQueryTime[questID] and (now - LastQueryTime[questID] < cooldown) then return end

    LastQueryTime[questID] = now
    ActiveBatchQuestID = questID
    ActiveBatchUntil = now + 1.2

    local cmd = "q " .. questLink
    SuppressOutgoingUntil = now + (#bots * 0.15) + 4.0
    SuppressAllBotWhispersUntil = math.max(SuppressAllBotWhispersUntil, now + 6.0)

    for idx, b in ipairs(bots) do
        ExpectInReply[b.short] = { questID = questID, expire = now + 10 }
        C_Timer.After((idx - 1) * 0.15, function()
            if not IsInGroup() or ActiveBatchQuestID ~= questID then return end
            ExpectOutWhisper[cmd] = (ExpectOutWhisper[cmd] or 0) + 1
            ExpectInReply[b.short] = { questID = questID, expire = GetTime() + 10 }
            SuppressOutgoingUntil = GetTime() + 4.0
            SuppressAllBotWhispersUntil = math.max(SuppressAllBotWhispersUntil, GetTime() + 6.0)
            SendChatMessage(cmd, "WHISPER", nil, b.full)
        end)
    end
end

local function RequestAllBotQuests()
    EnsureQuestDictionary()
    local bots = GetGroupBots()
    if #bots == 0 then return end
    local now = GetTime()

    wipe(BotFullQuestLists)
    for _, b in ipairs(bots) do
        BotFullQuestLists[b.short] = {}
        ExpectFullScanFrom[b.short] = now + 20
    end

    SuppressAllBotWhispersUntil = now + 18

    for idx, b in ipairs(bots) do
        C_Timer.After((idx - 1) * 0.5, function()
            if not IsInGroup() then return end
            ExpectOutWhisper["quests"] = (ExpectOutWhisper["quests"] or 0) + 1
            SuppressOutgoingUntil = GetTime() + 4.0
            SuppressAllBotWhispersUntil = math.max(SuppressAllBotWhispersUntil, GetTime() + 16)
            SendChatMessage("quests", "WHISPER", nil, b.short)
        end)
    end
end

local function TryAutoShareQuest(questID, logIndex)
    if not GetSetting("autoShareOnHover") then return end
    if not questID or not logIndex or UnshareableQuests[questID] then return end

    local bots = GetGroupBots()
    if #bots == 0 then return end
    local now = GetTime()
    local cooldown = math.max(15, GetSetting("queryCooldown"))
    if LastShareTime[questID] and (now - LastShareTime[questID] < cooldown) then return end

    local cache = QuestProgressCache[questID]
    if not cache then return end

    local someoneMissing = false
    for _, b in ipairs(bots) do
        if cache[b.short] and cache[b.short].missing then
            someoneMissing = true
            break
        end
    end
    if not someoneMissing then return end

    LastTriedShareQuestID = questID

    if C_QuestLog and C_QuestLog.SetSelectedQuest then
        local prev = C_QuestLog.GetSelectedQuest()
        C_QuestLog.SetSelectedQuest(questID)
        if C_QuestLog.IsPushableQuest(questID) then
            LastShareTime[questID] = now
            SuppressShareMsgUntil = now + 4
            QuestLogPushQuest()
        else
            UnshareableQuests[questID] = true
        end
        if prev and prev > 0 then C_QuestLog.SetSelectedQuest(prev) end
    elseif GetQuestLogSelection then
        local prevSelection = GetQuestLogSelection()
        SelectQuestLogEntry(logIndex)
        if GetQuestLogPushable() then
            LastShareTime[questID] = now
            SuppressShareMsgUntil = now + 4
            QuestLogPushQuest()
        else
            UnshareableQuests[questID] = true
        end
        if prevSelection and prevSelection > 0 then SelectQuestLogEntry(prevSelection) end
    end
end

-- Подбирает лучший questID из списка кандидатов: сначала проверяет журнал игрока, иначе берёт первый валидный
local function ResolveBestQuestID(enLower, myQuestsByID)
    local idList = EnTitleToQuestIDs[enLower]
    if not idList or #idList == 0 then return nil end

    for _, candidateID in ipairs(idList) do
        if myQuestsByID[candidateID] then
            return candidateID
        end
    end
    return idList[1]
end

local function RebuildMismatches()
    EnsureQuestDictionary()
    wipe(MismatchedList)

    local bots = GetGroupBots()
    local totalBots = #bots
    if totalBots == 0 then
        if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
        return
    end

    local anyBotResponded = false
    for _, b in ipairs(bots) do
        if BotFullQuestLists[b.short] and next(BotFullQuestLists[b.short]) ~= nil then
            anyBotResponded = true
            break
        end
    end
    if not anyBotResponded then
        if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
        return
    end

    local myName = CleanName(UnitName("player"))
    local myQuests = GetMyQuestList()
    local totalGroupSize = totalBots + 1

    local myQuestsByID = {}
    for _, q in ipairs(myQuests) do
        myQuestsByID[q.questID] = q
    end

    local questMap = {}
    local matchedPlayerIDs = {}

    for _, b in ipairs(bots) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower, data in pairs(bList) do
                local qID = ResolveBestQuestID(enLower, myQuestsByID)
                local uniqueKey = qID and ("id:" .. qID) or ("en:" .. enLower)

                if not questMap[uniqueKey] then
                    local localTitle = GetLocalTitleByQuestID(qID, data.title)
                    local link = SafeGetQuestLink(qID, localTitle)
                    questMap[uniqueKey] = {
                        displayTitle = localTitle,
                        link = link,
                        questID = qID or 99999,
                        memberStates = {},
                        isKnownID = (qID ~= nil)
                    }
                end

                if qID and myQuestsByID[qID] then
                    local myQ = myQuestsByID[qID]
                    matchedPlayerIDs[qID] = true
                    questMap[uniqueKey].displayTitle = myQ.title
                    questMap[uniqueKey].link = SafeGetQuestLink(qID, myQ.title)
                    questMap[uniqueKey].memberStates[myName] = myQ.isComplete and "done" or "progress"
                end

                local progCache = qID and QuestProgressCache[qID] and QuestProgressCache[qID][b.short]
                local isBotDone = (data.status == "done") or (progCache and progCache.isQuestDone)
                questMap[uniqueKey].memberStates[b.short] = isBotDone and "done" or "progress"
            end
        end
    end

    -- Добавляем ВСЕ известные квесты активного игрока (включая все варианты ID для "Оковы" и т.д.)
    for qID, myQ in pairs(myQuestsByID) do
        if not matchedPlayerIDs[qID] then
            local uniqueKey = "id:" .. qID
            if not questMap[uniqueKey] then
                questMap[uniqueKey] = {
                    displayTitle = myQ.title,
                    link = SafeGetQuestLink(qID, myQ.title),
                    questID = qID,
                    memberStates = { [myName] = myQ.isComplete and "done" or "progress" },
                    isKnownID = true
                }
            end
        end
    end

    for _, info in pairs(questMap) do
        local totalHolders = 0
        for _ in pairs(info.memberStates) do
            totalHolders = totalHolders + 1
        end
        if totalHolders > 0 and totalHolders < totalGroupSize then
            if info.isKnownID or totalHolders < totalBots then
                table.insert(MismatchedList, info)
            end
        end
    end

    table.sort(MismatchedList, function(a, b) return a.displayTitle < b.displayTitle end)
    if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
end















local ALSO_PREFIXES = { "также", "also", "auch", "również", "aussi", "también", "tambien", "anche" }

local function StripAlsoSuffix(plainMsg)
    local result = plainMsg
    local extracted = nil
    for _, pref in ipairs(ALSO_PREFIXES) do
        local found = result:match("%(" .. pref .. "%s+([^%)]+)%)")
        if found then
            extracted = found
            result = result:gsub("%s*%(" .. pref .. "%s+[^%)]+%)", "")
            break
        end
    end
    return result, extracted
end

local function ExtractTargetBots(cleanSender, plainMsg)
    local targets = { cleanSender }
    local _, alsoStr = StripAlsoSuffix(plainMsg)
    if alsoStr then
        for name in alsoStr:gmatch("[^,]+") do
            local trimmed = CleanName(name)
            if trimmed ~= "" and trimmed ~= cleanSender then
                table.insert(targets, trimmed)
            end
        end
    end
    return targets
end

local HideBotReplyUntil = {}

local DataCollectorFrame = CreateFrame("Frame")
DataCollectorFrame:RegisterEvent("CHAT_MSG_WHISPER")
DataCollectorFrame:SetScript("OnEvent", function(_, _, msg, sender)
    local cleanSender = CleanName(sender)
    local myShort = CleanName(UnitName("player"))
    if cleanSender == "" or cleanSender == myShort then return end

    local plain = StripColors(msg)
    local targets = ExtractTargetBots(cleanSender, plain)
    local body = StripAlsoSuffix(plain)

    -- 1. Одиночный ответ на "q [Квест]"
    local enTitle, progText = body:match("^%[([^%]]+)%]:%s*(.+)$")
    if enTitle and progText then
        local exp = ExpectInReply[cleanSender]
        local key = enTitle:lower()
        local qID = (exp and exp.questID) or (EnTitleToQuestIDs[key] and EnTitleToQuestIDs[key][1])

        if qID then
            AddEnToIDMapping(key, qID)
            if BotQuestSyncDB then
                BotQuestSyncDB.idToEn = BotQuestSyncDB.idToEn or {}
                BotQuestSyncDB.idToEn[qID] = key
            end
            local formattedText, isDone, isQuestDone, cur, req = ParseProgressNumbers(progText)
            QuestProgressCache[qID] = QuestProgressCache[qID] or {}
            for _, botName in ipairs(targets) do
                QuestProgressCache[qID][botName] = {
                    text = formattedText,
                    isDone = isDone,
                    isQuestDone = isQuestDone,
                    cur = cur,
                    req = req,
                    missing = false
                }
                ExpectInReply[botName] = nil
                HideBotReplyUntil[botName] = GetTime() + 1.5
            end
            HideBotReplyUntil[cleanSender] = GetTime() + 1.5
            RebuildMismatches()
        end
        return
    end

    -- 2. Ответ об отсутствии задания на любом языке
    local exp = ExpectInReply[cleanSender]
    if exp and GetTime() <= exp.expire and not body:find("%[") then
        local qID = exp.questID
        QuestProgressCache[qID] = QuestProgressCache[qID] or {}
        for _, botName in ipairs(targets) do
            QuestProgressCache[qID][botName] = {
                text = L.FALLBACK_NOT_ON_QUEST or "Not on quest",
                isDone = false,
                isQuestDone = false,
                missing = true
            }
            ExpectInReply[botName] = nil
            HideBotReplyUntil[botName] = GetTime() + 1.5
        end
        HideBotReplyUntil[cleanSender] = GetTime() + 1.5
    end
end)

local function WhisperInFilter(self, event, msg, sender)
    local cleanSender = CleanName(sender)
    local myShort = CleanName(UnitName("player"))
    if cleanSender == "" or cleanSender == myShort then return false end

    -- Никогда не блокируем ответы на макросы с предметами, заклинаниями и талантами
    if msg:find("|Hitem:") or msg:find("|Hspell:") or msg:find("|Htalent:") or msg:find("|Henchant:") then
        return false
    end

    local now = GetTime()
    local plain = StripColors(msg)

    -- 1. Фильтруем ответы на полное сканирование ("quests")
    local fullExp = ExpectFullScanFrom[cleanSender]
    if fullExp and now <= fullExp then
        if plain:find("%[[^%]]+%]") and not plain:match("^%[[^%]]+%]:") then
            return true
        end
    end

    -- 2. Фильтруем ответы на одиночный запрос ("q [Quest]"), включая 1.5 сек после разбора
    local exp = ExpectInReply[cleanSender]
    local hideUntil = HideBotReplyUntil[cleanSender]
    if (exp and now <= exp.expire) or (hideUntil and now <= hideUntil) then
        if plain:match("^%[[^%]]+%]:") or not plain:find("%[") then
            return true
        end
    end

    return false
end

local function WhisperOutFilter(self, event, msg)
    if GetTime() <= SuppressOutgoingUntil and (msg == "quests" or msg:match("^q |c%x+|Hquest:")) then
        return true
    end
    if ExpectOutWhisper[msg] and ExpectOutWhisper[msg] > 0 then
        ExpectOutWhisper[msg] = ExpectOutWhisper[msg] - 1
        return true
    end
    return false
end

local ShareErrorPatterns = {}
local function BuildSystemErrorPatterns()
    for gName, val in pairs(_G) do
        if type(gName) == "string" and (gName:find("^ERR_QUEST_PUSH_") or gName:find("^ERR_QUEST_ALREADY_") or gName:find("^ERR_QUEST_FAILED_")) then
            if type(val) == "string" and val ~= "" then
                local cleanPat = val:gsub("%%[0-9%$]*[sd]", ""):match("^%s*(.-)%s*$")
                if #cleanPat >= 5 then
                    table.insert(ShareErrorPatterns, cleanPat)
                end
            end
        end
    end
end
BuildSystemErrorPatterns()

local function SystemSpamFilter(self, event, msg)
    if GetTime() <= SuppressShareMsgUntil then
        for _, pat in ipairs(ShareErrorPatterns) do
            if msg:find(pat, 1, true) then
                if LastTriedShareQuestID then
                    UnshareableQuests[LastTriedShareQuestID] = true
                end
                return true
            end
        end
    end
    return false
end

ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER", WhisperInFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER_INFORM", WhisperOutFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", SystemSpamFilter)
local function GetAuthenticPlayerObjective(tooltip, myShortName, botLookup)
    local numLines = tooltip:NumLines()
    local inMyBlock = false
    for i = 2, numLines do
        local lineObj = _G[tooltip:GetName() .. "TextLeft" .. i]
        local rawText = lineObj and lineObj:GetText()
        if rawText then
            local firstWord = CleanName(StripColors(rawText))
            if firstWord == myShortName then
                inMyBlock = true
            elseif botLookup[firstWord] then
                inMyBlock = false
            elseif inMyBlock then
                local r, g, b = lineObj:GetTextColor()
                return rawText, r, g, b
            end
        end
    end
    return nil, nil, nil, nil
end

local function GetLineMarkerTexture(tooltip, lineObj)
    local tName = tooltip:GetName()
    for idx = 1, 20 do
        local tex = _G[tName .. "Texture" .. idx]
        if tex and tex:IsShown() then
            local _, relTo = tex:GetPoint(1)
            if relTo == lineObj then return tex end
        end
    end
    for _, region in ipairs({ tooltip:GetRegions() }) do
        if region:GetObjectType() == "Texture" and region:IsShown() then
            local _, relTo = region:GetPoint(1)
            if relTo == lineObj then return region end
        end
    end
    return nil
end

local HoverStartTime = 0
local LastHoveredQuestID = nil

local CLIENT_NOT_ON_QUEST = QUEST_TOOLTIP_NOT_ON_QUEST or L.FALLBACK_NOT_ON_QUEST or "Not on quest"
local CLIENT_TURN_IN = QUEST_WATCH_QUEST_READY or L.FALLBACK_TURN_IN or "Ready for turn-in"

local function UpdateTooltipLines(tooltip)
    if not IsInGroup() or not tooltip:IsShown() then return end
    if not IsOwnerInObjectiveTracker(tooltip) then return end

    local numLines = tooltip:NumLines()
    if numLines < 2 then return end

    local titleObj = _G[tooltip:GetName() .. "TextLeft1"]
    local titleText = titleObj and StripColors(titleObj:GetText())
    if not titleText then return end

    local targetQuestID, targetQuestLink, targetLogIndex
    for _, q in ipairs(GetMyQuestList()) do
        if q.title and titleText:find(q.title, 1, true) then
            targetQuestID = q.questID
            targetQuestLink = SafeGetQuestLink(q.questID, q.title)
            targetLogIndex = q.index
            break
        end
    end
    if not targetQuestID then return end

    local now = GetTime()
    if LastHoveredQuestID ~= targetQuestID then
        LastHoveredQuestID = targetQuestID
        HoverStartTime = now
    end

    if (now - HoverStartTime) >= GetSetting("hoverDelay") then
        QuerySingleQuestFast(targetQuestID, targetQuestLink)
        TryAutoShareQuest(targetQuestID, targetLogIndex)
    end

    local cacheForQuest = QuestProgressCache[targetQuestID]
    if not cacheForQuest then return end

    local myShortName = CleanName(UnitName("player"))
    local botLookup = {}
    for _, b in ipairs(GetGroupBots()) do botLookup[b.short] = true end

    local playerTemplate, pR, pG, pB = GetAuthenticPlayerObjective(tooltip, myShortName, botLookup)
    local cleanLocalObjective = playerTemplate and StripColors(playerTemplate:gsub("|T.-|t", "")):match("^%s*(.-)%s*$")
    local hideMissing = GetSetting("hideMissingInTooltip")

    local currentMember = nil
    local memberHeaderLine = nil
    local changed = false

    for i = 2, numLines do
        local lineObj = _G[tooltip:GetName() .. "TextLeft" .. i]
        local text = lineObj and lineObj:GetText()
        if text then
            local plainText = StripColors(text)
            local firstWord = CleanName(plainText)
            if botLookup[firstWord] then
                currentMember = firstWord
                memberHeaderLine = lineObj
            elseif currentMember then
                local bData = cacheForQuest[currentMember]
                                                local isPlaceholder = plainText:find(CLIENT_NOT_ON_QUEST, 1, true)
                    or plainText:find("Не выполняет задание", 1, true)
                    or plainText:find("Not on quest", 1, true)
                    or (bData and not bData.isDone and (plainText:find(CLIENT_TURN_IN, 1, true) or plainText:find("Можно сдать", 1, true)))
                    or (bData and bData.isDone and (plainText:find("%d+%s*/%s*%d+") ~= nil))

                if isPlaceholder and bData then
                    if bData.missing then
                        if hideMissing then
                            lineObj:SetText("")
                            lineObj:Hide()
                            local markerTex = GetLineMarkerTexture(tooltip, lineObj)
                            if markerTex then markerTex:Hide() end
                            if memberHeaderLine then
                                memberHeaderLine:SetText("")
                                memberHeaderLine:Hide()
                            end
                            changed = true
                        end
                    else
                        if bData.isDone then
                            local targetCur = bData.cur
                            local targetReq = bData.req
                            -- Если сервер ответил просто "выполнено" без цифр, берём максимум (req) из цели игрока (например, 8 из 4/8 -> 8/8)
                            if (not targetCur or not targetReq) and cleanLocalObjective then
                                local _, pReq = cleanLocalObjective:match("(%d+)%s*/%s*(%d+)")
                                if pReq then
                                    targetCur = pReq
                                    targetReq = pReq
                                end
                            end

                            if cleanLocalObjective and targetCur and targetReq and cleanLocalObjective:find("%d+%s*/%s*%d+") then
                                local displayLine = cleanLocalObjective:gsub("%d+%s*/%s*%d+", targetCur .. "/" .. targetReq, 1)
                                lineObj:SetText(displayLine)
                                lineObj:SetTextColor(0.5, 0.5, 0.5)
                            elseif playerTemplate then
                                lineObj:SetText(playerTemplate)
                                if pR and pG and pB then lineObj:SetTextColor(pR, pG, pB) end
                            else
                                lineObj:SetText("|cff19ff19" .. (L.FALLBACK_TURN_IN or "Ready for turn-in") .. "|r")
                            end

                            local markerTex = GetLineMarkerTexture(tooltip, lineObj)
                            if markerTex then
                                if markerTex.SetAtlas then markerTex:SetAtlas("Tracker-Check", true) end
                                if not markerTex:GetAtlas() then
                                    markerTex:SetTexture("Interface\\QuestFrame\\UI-QuestTracker-Tracker-Check")
                                end
                            end
                        else
                            local displayLine = bData.text
                            if cleanLocalObjective and bData.cur and bData.req and cleanLocalObjective:find("%d+%s*/%s*%d+") then
                                displayLine = cleanLocalObjective:gsub("%d+%s*/%s*%d+", bData.cur .. "/" .. bData.req, 1)
                            end
                            lineObj:SetText(displayLine)
                            lineObj:SetTextColor(0.85, 0.85, 0.85)
                        end
                        changed = true
                    end
                end
                currentMember = nil
                memberHeaderLine = nil
            end
        end
    end

    if changed then tooltip:Show() end
end

local tooltipTimer = 0
GameTooltip:HookScript("OnShow", UpdateTooltipLines)
GameTooltip:HookScript("OnHide", function() LastHoveredQuestID = nil end)
GameTooltip:HookScript("OnUpdate", function(self, elapsed)
    tooltipTimer = tooltipTimer + elapsed
    if tooltipTimer >= 0.1 then
        tooltipTimer = 0
        UpdateTooltipLines(self)
    end
end)













local ParentContainer = ObjectiveTrackerFrame.ContentsFrame or ObjectiveTrackerFrame
local SyncFrame = CreateFrame("Frame", "BotQuestSyncTracker", ParentContainer)
SyncFrame:SetWidth(235)
SyncFrame:SetHeight(30)

local HeaderBar = CreateFrame("Frame", nil, SyncFrame, "ObjectiveTrackerModuleHeaderTemplate")
HeaderBar:SetPoint("TOPLEFT", SyncFrame, "TOPLEFT", 0, 0)
HeaderBar:SetPoint("TOPRIGHT", SyncFrame, "TOPRIGHT", 0, 0)
HeaderBar:EnableMouse(false)

local HeaderText = HeaderBar.Text
if HeaderBar.MinimizeButton then
    HeaderBar.MinimizeButton:Hide()
    HeaderBar.MinimizeButton:EnableMouse(false)
end

if not HeaderText then
    HeaderBar:SetHeight(25)
    local bg = HeaderBar:CreateTexture(nil, "BACKGROUND")
    bg:SetAtlas("UI-QuestTracker-Header", true)
    if not bg:GetTexture() then bg:SetTexture("Interface\\QuestFrame\\UI-QuestTracker-Header") end
    bg:SetAllPoints()

    HeaderText = HeaderBar:CreateFontString(nil, "OVERLAY", "ObjectiveTrackerHeaderFont")
    if not HeaderText:GetFont() then HeaderText:SetFontObject("GameFontNormal") end
    HeaderText:SetPoint("LEFT", HeaderBar, "LEFT", 6, 0)
    HeaderText:SetTextColor(1.0, 0.82, 0.0)
end

HeaderText:SetText(L.HEADER_MISMATCHED or "Mismatched Quests")

local isCollapsed = false
local isScanning = false

local CollapseBtn = CreateFrame("Button", nil, SyncFrame)
CollapseBtn:SetSize(16, 16)
CollapseBtn:SetPoint("RIGHT", HeaderBar, "RIGHT", 0, 0)
CollapseBtn:SetFrameLevel(HeaderBar:GetFrameLevel() + 5)

local function ApplyAuthenticMinimizeSprite(collapsed)
    local srcBtn = QuestObjectiveTracker and QuestObjectiveTracker.Header and QuestObjectiveTracker.Header.MinimizeButton
    if srcBtn then
        CollapseBtn:SetSize(srcBtn:GetSize())
        CollapseBtn:ClearAllPoints()
        local p, _, rp, x, y = srcBtn:GetPoint(1)
        CollapseBtn:SetPoint(p or "RIGHT", HeaderBar, rp or "RIGHT", x or 0, y or 0)

        local normTex = srcBtn:GetNormalTexture()
        local pushTex = srcBtn:GetPushedTexture()
        local highTex = srcBtn:GetHighlightTexture()

        if normTex and normTex:GetAtlas() then
            CollapseBtn:SetNormalAtlas(collapsed and "UI-QuestTrackerButton-Secondary-Expand" or "UI-QuestTrackerButton-Secondary-Collapse")
            if not CollapseBtn:GetNormalTexture() or not CollapseBtn:GetNormalTexture():GetAtlas() then
                CollapseBtn:SetNormalAtlas(normTex:GetAtlas())
            end
        elseif normTex and normTex:GetTexture() then
            CollapseBtn:SetNormalTexture(normTex:GetTexture())
            CollapseBtn:GetNormalTexture():SetTexCoord(normTex:GetTexCoord())
        end

        if pushTex and pushTex:GetAtlas() then
            CollapseBtn:SetPushedAtlas(collapsed and "UI-QuestTrackerButton-Secondary-Expand-Pressed" or "UI-QuestTrackerButton-Secondary-Collapse-Pressed")
        end
        if highTex and highTex:GetAtlas() then
            CollapseBtn:SetHighlightAtlas(highTex:GetAtlas(), "ADD")
        end
        return
    end

    CollapseBtn:SetNormalAtlas(collapsed and "UI-QuestTrackerButton-Secondary-Expand" or "UI-QuestTrackerButton-Secondary-Collapse")
    CollapseBtn:SetPushedAtlas(collapsed and "UI-QuestTrackerButton-Secondary-Expand-Pressed" or "UI-QuestTrackerButton-Secondary-Collapse-Pressed")
    CollapseBtn:SetHighlightAtlas("UI-QuestTrackerButton-Yellow-Highlight", "ADD")
end

local RefreshBtn = CreateFrame("Button", nil, SyncFrame)
RefreshBtn:SetSize(16, 16)
RefreshBtn:SetPoint("RIGHT", CollapseBtn, "LEFT", -6, 0)
RefreshBtn:SetFrameLevel(HeaderBar:GetFrameLevel() + 5)
local refTex = RefreshBtn:CreateTexture(nil, "ARTWORK")
refTex:SetAllPoints()
refTex:SetTexture("Interface\\Buttons\\UI-RefreshButton")
RefreshBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")

local StatusText = SyncFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
StatusText:SetPoint("TOPLEFT", SyncFrame, "TOPLEFT", 12, -33)
StatusText:SetWidth(215)
StatusText:SetJustifyH("LEFT")
StatusText:SetTextColor(0.65, 0.65, 0.65)
StatusText:SetText(L.STATUS_CLICK_REFRESH or 'Click "Refresh" to sync quests')

local MoreText = SyncFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
MoreText:SetWidth(215)
MoreText:SetJustifyH("LEFT")
MoreText:Hide()

local function CountCollectedBotQuests()
    local total = 0
    for _, qList in pairs(BotFullQuestLists) do
        for _ in pairs(qList) do
            total = total + 1
        end
    end
    return total
end

local function PositionInsideObjectiveTracker()
    SyncFrame:SetScale(GetSetting("trackerScale") or 1.0)

    if ObjectiveTrackerFrame.isCollapsed or (ParentContainer ~= ObjectiveTrackerFrame and not ParentContainer:IsShown()) or not IsInGroup() then
        SyncFrame:Hide()
        return
    end

    -- Скрываем блок, если включена настройка "Скрывать блок, когда все задания совпадают"
    if GetSetting("hideMatchedBlock") and not isScanning and #MismatchedList == 0 and CountCollectedBotQuests() > 0 then
        SyncFrame:Hide()
        return
    end

    ApplyAuthenticMinimizeSprite(isCollapsed)

    local anchorFrame = nil
    local lowestBottom = nil

    if QuestObjectiveTracker and QuestObjectiveTracker:IsShown() and QuestObjectiveTracker:GetBottom() then
        anchorFrame = QuestObjectiveTracker
    else
        for _, child in ipairs({ ParentContainer:GetChildren() }) do
            if child ~= SyncFrame and child:IsShown() and child:GetBottom() and child:GetHeight() > 10 then
                if child:GetHeight() < (UIParent:GetHeight() * 0.75) then
                    local b = child:GetBottom()
                    if not lowestBottom or b < lowestBottom then
                        lowestBottom = b
                        anchorFrame = child
                    end
                end
            end
        end
    end

    SyncFrame:ClearAllPoints()
    if anchorFrame then
        SyncFrame:SetPoint("TOPLEFT", anchorFrame, "BOTTOMLEFT", 0, -10)
        SyncFrame:SetPoint("TOPRIGHT", anchorFrame, "BOTTOMRIGHT", 0, -10)
    else
        SyncFrame:SetPoint("TOPLEFT", ParentContainer, "TOPLEFT", 10, -60)
        SyncFrame:SetPoint("TOPRIGHT", ParentContainer, "TOPRIGHT", -10, -60)
    end
    SyncFrame:Show()
end

local Rows = {}
local function GetRow(index)
    if not Rows[index] then
        local btn = CreateFrame("Button", nil, SyncFrame)
        btn:SetWidth(220)
        btn.title = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        btn.title:SetPoint("TOPLEFT", btn, "TOPLEFT", 10, 0)
        btn.title:SetWidth(210)
        btn.title:SetJustifyH("LEFT")

        btn.owners = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        btn.owners:SetPoint("TOPLEFT", btn.title, "BOTTOMLEFT", 8, -2)
        btn.owners:SetWidth(205)
        btn.owners:SetJustifyH("LEFT")

        btn:SetScript("OnEnter", function(self)
            if self.questLink then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:SetHyperlink(self.questLink)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        btn:SetScript("OnClick", function(self)
            if not self.questLink then return end
            if IsShiftKeyDown() and self.questID and self.questID < 99999 then
                for _, q in ipairs(GetMyQuestList()) do
                    if q.questID == self.questID then
                        if C_QuestLog and C_QuestLog.SetSelectedQuest then
                            C_QuestLog.SetSelectedQuest(q.questID)
                            if C_QuestLog.IsPushableQuest(q.questID) then
                                SuppressShareMsgUntil = GetTime() + 4
                                QuestLogPushQuest()
                            end
                        elseif SelectQuestLogEntry then
                            SelectQuestLogEntry(q.index)
                            if GetQuestLogPushable() then
                                SuppressShareMsgUntil = GetTime() + 4
                                QuestLogPushQuest()
                            end
                        end
                        return
                    end
                end
            else
                ChatFrame_OpenChat(self.questLink)
            end
        end)
        Rows[index] = btn
    end
    return Rows[index]
end

function BotQuestSync_UpdateTrackerUI()
    PositionInsideObjectiveTracker()
    if not SyncFrame:IsShown() then return end

    for _, row in ipairs(Rows) do row:Hide() end
    MoreText:Hide()

    if isCollapsed then
        StatusText:Hide()
        SyncFrame:SetHeight(25)
        return
    end

    if #MismatchedList == 0 then
        StatusText:Show()
        if isScanning then
            StatusText:SetText(L.STATUS_SCANNING or "Scanning group...")
        elseif next(BotFullQuestLists) == nil then
            StatusText:SetText(L.STATUS_CLICK_REFRESH or 'Click "Refresh" to sync quests')
        elseif CountCollectedBotQuests() == 0 then
            StatusText:SetText(L.STATUS_NO_REPLY or "No reply from bots (click again)")
        else
            StatusText:SetText(L.STATUS_ALL_MATCH or "All group quests match")
        end
        SyncFrame:SetHeight(48)
        return
    end

    StatusText:Hide()
    local yOffset = -33
    local maxRows = GetSetting("maxMismatchedRows") or 10
    local totalItems = #MismatchedList
    local displayCount = math.min(totalItems, maxRows)

    local allMembers = { CleanName(UnitName("player")) }
    for _, b in ipairs(GetGroupBots()) do
        table.insert(allMembers, b.short)
    end

    for i = 1, displayCount do
        local qInfo = MismatchedList[i]
        local row = GetRow(i)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", SyncFrame, "TOPLEFT", 0, yOffset)
        row.questLink = qInfo.link
        row.questID = qInfo.questID
row.title:SetText("|cffffd100• [" .. qInfo.displayTitle .. "]|r")
local coloredNames = {}
for _, memberName in ipairs(allMembers) do
local state = qInfo.memberStates and qInfo.memberStates[memberName]
if state == "done" then
table.insert(coloredNames, "|cff33ff33" .. memberName .. "|r")
elseif state == "progress" then
table.insert(coloredNames, "|cffbfbfbf" .. memberName .. "|r")
else
table.insert(coloredNames, "|cffff4444" .. memberName .. "|r")
end
end
row.owners:SetText(table.concat(coloredNames, ", "))
local rowHeight = row.title:GetStringHeight() + row.owners:GetStringHeight() + 8
row:SetHeight(rowHeight)
row:Show()
yOffset = yOffset - rowHeight
end
if totalItems > displayCount then
local hiddenCount = totalItems - displayCount
MoreText:ClearAllPoints()
MoreText:SetPoint("TOPLEFT", SyncFrame, "TOPLEFT", 12, yOffset)
MoreText:SetText(string.format(L.MORE_QUESTS or "...and %d more quests", hiddenCount))
MoreText:Show()
yOffset = yOffset - (MoreText:GetStringHeight() + 6)
end
SyncFrame:SetHeight(math.abs(yOffset) + 5)
end
local function TriggerFullGroupScan()
if isScanning or not IsInGroup() then return end
isScanning = true
wipe(LastQueryTime)
wipe(LastShareTime)
BotQuestSync_UpdateTrackerUI()
RequestAllBotQuests()
C_Timer.After(6.5, function()
isScanning = false
RebuildMismatches()
end)
end
RefreshBtn:SetScript("OnClick", TriggerFullGroupScan)
CollapseBtn:SetScript("OnClick", function()
isCollapsed = not isCollapsed
ApplyAuthenticMinimizeSprite(isCollapsed)
BotQuestSync_UpdateTrackerUI()
end)
if ObjectiveTrackerFrame.Update then
hooksecurefunc(ObjectiveTrackerFrame, "Update", PositionInsideObjectiveTracker)
end
if QuestObjectiveTracker and QuestObjectiveTracker.Update then
hooksecurefunc(QuestObjectiveTracker, "Update", PositionInsideObjectiveTracker)
end
ObjectiveTrackerFrame:HookScript("OnSizeChanged", PositionInsideObjectiveTracker)
local DirectCollector = CreateFrame("Frame")
DirectCollector:RegisterEvent("ADDON_LOADED")
DirectCollector:RegisterEvent("CHAT_MSG_WHISPER")
DirectCollector:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == "BotQuestSync" then
        BotQuestSyncDB = BotQuestSyncDB or { idToEn = {}, settings = {} }
        EnsureQuestDictionary()
        return
    end
if event ~= "CHAT_MSG_WHISPER" then return end
local msg, sender = arg1, arg2
local cleanSender = CleanName(sender)
local myShort = CleanName(UnitName("player"))
if cleanSender == "" or cleanSender == myShort then return end
local plain = StripColors(msg)
if plain:match("^%[[^%]]+%]:") then return end
local targets = ExtractTargetBots(cleanSender, plain)
local body = StripAlsoSuffix(plain)
local foundAny = false
for qTitle in body:gmatch("%[([^%]]+)%]") do
foundAny = true
local key = qTitle:lower()
local esc = qTitle:gsub("([%(%)%.%%%+%-%?%[%]%^%$])", "%%%1")
local suffix = body:match("%[" .. esc .. "%]%s*%(([^%)]+)%)")
local isDone = IsDoneKeyword(suffix)
for _, botName in ipairs(targets) do
BotFullQuestLists[botName] = BotFullQuestLists[botName] or {}
BotFullQuestLists[botName][key] = {
title = qTitle,
status = isDone and "done" or "progress"
}
end
end
if foundAny then
RebuildMismatches()
end
end)
-- Панель настроек аддона в меню модификаций WoW
local OptionsPanel = CreateFrame("Frame", "BotQuestSyncOptionsPanel", UIParent)
OptionsPanel.name = "BotQuestSync"
local OptTitle = OptionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
OptTitle:SetPoint("TOPLEFT", 16, -16)
OptTitle:SetText(L.OPT_TITLE or "BotQuestSync")
local OptSub = OptionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
OptSub:SetPoint("TOPLEFT", OptTitle, "BOTTOMLEFT", 0, -8)
OptSub:SetText(L.OPT_SUBTITLE or "")
local function CreateCheckbox(name, label, key, yOffset, onToggle)
local cb = CreateFrame("CheckButton", name, OptionsPanel, "InterfaceOptionsCheckButtonTemplate")
cb:SetPoint("TOPLEFT", 16, yOffset)
_G[name .. "Text"]:SetText(label)
cb:SetScript("OnShow", function(self) self:SetChecked(GetSetting(key)) end)
cb:SetScript("OnClick", function(self)
BotQuestSyncDB = BotQuestSyncDB or {}
BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
BotQuestSyncDB.settings[key] = self:GetChecked() and true or false
if onToggle then onToggle() end
end)
return cb
end
CreateCheckbox("BotQuestSyncOptAutoQuery", L.OPT_AUTO_QUERY, "autoQueryOnHover", -54)
CreateCheckbox("BotQuestSyncOptAutoShare", L.OPT_AUTO_SHARE, "autoShareOnHover", -82)
CreateCheckbox("BotQuestSyncOptAutoScan", L.OPT_AUTO_SCAN, "autoScanOnQuestLog", -110)
CreateCheckbox("BotQuestSyncOptHideMatched", L.OPT_HIDE_MATCHED, "hideMatchedBlock", -138, BotQuestSync_UpdateTrackerUI)
CreateCheckbox("BotQuestSyncOptHideMissingTip", L.OPT_HIDE_MISSING_TIP, "hideMissingInTooltip", -166)
-- Ползунок кулдауна (5 - 60 сек)
local CooldownSlider = CreateFrame("Slider", "BotQuestSyncCooldownSlider", OptionsPanel, "OptionsSliderTemplate")
CooldownSlider:SetPoint("TOPLEFT", 20, -214)
CooldownSlider:SetWidth(280)
CooldownSlider:SetMinMaxValues(5, 60)
CooldownSlider:SetValueStep(1)
CooldownSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncCooldownSliderLow"]:SetText(string.format(L.SEC_LOW or "%d sec", 5))
_G["BotQuestSyncCooldownSliderHigh"]:SetText(string.format(L.SEC_HIGH or "%d sec", 60))
CooldownSlider:SetScript("OnShow", function(self)
local val = GetSetting("queryCooldown")
self:SetValue(val)
_G["BotQuestSyncCooldownSliderText"]:SetText(string.format(L.OPT_COOLDOWN, val))
end)
CooldownSlider:SetScript("OnValueChanged", function(self, value)
value = math.floor(value + 0.5)
BotQuestSyncDB = BotQuestSyncDB or {}
BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
BotQuestSyncDB.settings.queryCooldown = value
_G["BotQuestSyncCooldownSliderText"]:SetText(string.format(L.OPT_COOLDOWN, value))
end)
-- Ползунок задержки наведения (0.1 - 1.5 сек)
local DelaySlider = CreateFrame("Slider", "BotQuestSyncDelaySlider", OptionsPanel, "OptionsSliderTemplate")
DelaySlider:SetPoint("TOPLEFT", 20, -264)
DelaySlider:SetWidth(280)
DelaySlider:SetMinMaxValues(0.1, 1.5)
DelaySlider:SetValueStep(0.1)
DelaySlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncDelaySliderLow"]:SetText(string.format(L.SEC_DEC_LOW or "%.1f sec", 0.1))
_G["BotQuestSyncDelaySliderHigh"]:SetText(string.format(L.SEC_DEC_HIGH or "%.1f sec", 1.5))
DelaySlider:SetScript("OnShow", function(self)
local val = GetSetting("hoverDelay")
self:SetValue(val)
_G["BotQuestSyncDelaySliderText"]:SetText(string.format(L.OPT_DELAY, val))
end)
DelaySlider:SetScript("OnValueChanged", function(self, value)
value = math.floor(value * 10 + 0.5) / 10
BotQuestSyncDB = BotQuestSyncDB or {}
BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
BotQuestSyncDB.settings.hoverDelay = value
_G["BotQuestSyncDelaySliderText"]:SetText(string.format(L.OPT_DELAY, value))
end)
-- Ползунок максимального числа строк в списке (3 - 20)
local MaxRowsSlider = CreateFrame("Slider", "BotQuestSyncMaxRowsSlider", OptionsPanel, "OptionsSliderTemplate")
MaxRowsSlider:SetPoint("TOPLEFT", 20, -314)
MaxRowsSlider:SetWidth(280)
MaxRowsSlider:SetMinMaxValues(3, 20)
MaxRowsSlider:SetValueStep(1)
MaxRowsSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncMaxRowsSliderLow"]:SetText("3")
_G["BotQuestSyncMaxRowsSliderHigh"]:SetText("20")
MaxRowsSlider:SetScript("OnShow", function(self)
local val = GetSetting("maxMismatchedRows")
self:SetValue(val)
_G["BotQuestSyncMaxRowsSliderText"]:SetText(string.format(L.OPT_MAX_ROWS, val))
end)
MaxRowsSlider:SetScript("OnValueChanged", function(self, value)
value = math.floor(value + 0.5)
BotQuestSyncDB = BotQuestSyncDB or {}
BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
BotQuestSyncDB.settings.maxMismatchedRows = value
_G["BotQuestSyncMaxRowsSliderText"]:SetText(string.format(L.OPT_MAX_ROWS, value))
BotQuestSync_UpdateTrackerUI()
end)
-- Ползунок масштаба блока (0.80 - 1.30)
local ScaleSlider = CreateFrame("Slider", "BotQuestSyncScaleSlider", OptionsPanel, "OptionsSliderTemplate")
ScaleSlider:SetPoint("TOPLEFT", 20, -364)
ScaleSlider:SetWidth(280)
ScaleSlider:SetMinMaxValues(0.8, 1.3)
ScaleSlider:SetValueStep(0.05)
ScaleSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncScaleSliderLow"]:SetText("0.80")
_G["BotQuestSyncScaleSliderHigh"]:SetText("1.30")
ScaleSlider:SetScript("OnShow", function(self)
local val = GetSetting("trackerScale")
self:SetValue(val)
_G["BotQuestSyncScaleSliderText"]:SetText(string.format(L.OPT_SCALE, val))
end)
ScaleSlider:SetScript("OnValueChanged", function(self, value)
value = math.floor(value * 20 + 0.5) / 20
BotQuestSyncDB = BotQuestSyncDB or {}
BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
BotQuestSyncDB.settings.trackerScale = value
_G["BotQuestSyncScaleSliderText"]:SetText(string.format(L.OPT_SCALE, value))
BotQuestSync_UpdateTrackerUI()
end)
-- Кнопка сброса кэша
local ClearCacheBtn = CreateFrame("Button", "BotQuestSyncClearCacheBtn", OptionsPanel, "UIPanelButtonTemplate")
ClearCacheBtn:SetSize(220, 26)
ClearCacheBtn:SetPoint("TOPLEFT", 18, -412)
ClearCacheBtn:SetText(L.OPT_CLEAR_CACHE or "Clear Cache")
ClearCacheBtn:SetScript("OnClick", function()
wipe(QuestProgressCache)
    wipe(BotFullQuestLists)
    wipe(LastQueryTime)
    wipe(LastShareTime)
    wipe(UnshareableQuests)
    wipe(MismatchedList)
    BotQuestSync_UpdateTrackerUI()
print("|cff33ff99" .. (L.OPT_CACHE_CLEARED or "BotQuestSync: Cache cleared.") .. "|r")
end)
if Settings and Settings.RegisterCanvasLayoutCategory then
local category = Settings.RegisterCanvasLayoutCategory(OptionsPanel, OptionsPanel.name)
Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
InterfaceOptions_AddCategory(OptionsPanel)
end
-- Авто-обновление при входе в мир, смене состава группы и изменении журнала заданий
local LastAutoScanTime = 0
local QuestLogDebounceTimer = nil
local StartupFrame = CreateFrame("Frame")
StartupFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
StartupFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
StartupFrame:RegisterEvent("QUEST_LOG_UPDATE")
StartupFrame:SetScript("OnEvent", function(_, event)
if event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" then
C_Timer.After(1.5, BotQuestSync_UpdateTrackerUI)
elseif event == "QUEST_LOG_UPDATE" then
RebuildMismatches()
if GetSetting("autoScanOnQuestLog") and IsInGroup() and next(BotFullQuestLists) ~= nil then
if QuestLogDebounceTimer then
QuestLogDebounceTimer:Cancel()
end
QuestLogDebounceTimer = C_Timer.NewTimer(1.5, function()
local now = GetTime()
if (now - LastAutoScanTime) >= 12 then
LastAutoScanTime = now
TriggerFullGroupScan()
end
end)
end
end
end)