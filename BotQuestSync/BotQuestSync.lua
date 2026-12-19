local L = BotQuestSync_L or {}

-- ============================================================================
-- Универсальное авто-масштабирование шрифтов под ширину контейнеров и кнопок
-- ============================================================================
local BQS_MeasureFS = UIParent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
BQS_MeasureFS:Hide()

local function BQS_GetRealStringWidth(fs, text)
    local fo = fs.GetFontObject and fs:GetFontObject()
    if fo then
        BQS_MeasureFS:SetFontObject(fo)
    else
        local fp, fsz, ffl = fs:GetFont()
        if fp and fsz then BQS_MeasureFS:SetFont(fp, fsz, ffl or "") end
    end
    local s = text or fs:GetText() or ""
    BQS_MeasureFS:SetText(s)
    local w = BQS_MeasureFS:GetStringWidth() or 0
    -- Для CJK-глифов на не-CJK клиентах добавляем запас на реальную ширину иероглифов
    if s:find("[\228-\237]") then
        w = w * 1.24
    end
    return w
end

local function BQS_AutoFitFontString(fs, maxWidth, minSize)
    if not fs or not fs.SetTextScale or fs._bqsNoScale then return end
    local text = fs:GetText()
    if not text or text == "" then return end

    local _, baseSize = fs:GetFont()
    baseSize = (baseSize and baseSize > 0) and baseSize or 12
    local minScale = math.max(0.40, (minSize or 5.5) / baseSize)

    fs:SetTextScale(1.0)
    if not maxWidth or maxWidth <= 12 then return end

    local isWrapped = false
    if fs.CanWordWrap and fs:CanWordWrap() and (fs:GetHeight() or 0) > (baseSize * 1.8) then
        isWrapped = true
    end

    if not isWrapped then
        local strW = BQS_GetRealStringWidth(fs, text)
        if strW > maxWidth then
            local scale = math.max(minScale, (maxWidth / strW) * 0.93)
            fs:SetTextScale(scale)
        end
    else
        local maxH = fs._bqsMaxHeight or fs:GetHeight()
        if maxH and maxH > 0 then
            fs._bqsMaxHeight = maxH
            local strH = fs:GetStringHeight() or 0
            if strH > (maxH + 1) then
                local scale = math.max(minScale, math.sqrt(maxH / strH) * 0.96)
                fs:SetTextScale(scale)
            end
        end
    end
end

local function BQS_FitButton(btn, padding, minSize)
    if not btn then return end
    local fs = (btn.GetFontString and btn:GetFontString()) or btn.Text or btn.text
    if not fs then
        local bName = btn.GetName and btn:GetName()
        if bName and _G[bName .. "Text"] then fs = _G[bName .. "Text"] end
    end
    if not fs then return end
    local w = btn:GetWidth() or 0
    if w <= 0 then return end
    local pad = padding or (w <= 64 and 8 or 14)
    BQS_AutoFitFontString(fs, w - pad, minSize or 6.5)
end

local function BQS_FitDropDown(dd, minSize)
    if not dd then return end
    local dName = dd.GetName and dd:GetName()
    local fs = (dName and _G[dName .. "Text"]) or dd.Text
    if not fs then return end
    local w = dd:GetWidth() or 0
    if w <= 0 then return end
    BQS_AutoFitFontString(fs, w - 38, minSize or 7.5)
end

local function BQS_AutoFitContainer(root, depth)
    if not root or (depth or 0) > 6 then return end
    local d = (depth or 0) + 1

    if root.IsObjectType then
        if root:IsObjectType("Button") and not root:IsObjectType("CheckButton") then
            BQS_FitButton(root, 16, 7.5)
        elseif root:IsObjectType("CheckButton") then
            local cName = root.GetName and root:GetName()
            local fs = (cName and _G[cName .. "Text"]) or root.Text or root.text
            local parent = root:GetParent()
            if fs and parent and parent.GetRight and fs.GetLeft then
                local pRight = parent:GetRight()
                local fLeft = fs:GetLeft()
                if pRight and fLeft and (pRight - fLeft) > 30 then
                    BQS_AutoFitFontString(fs, pRight - fLeft - 24, 7.5)
                end
            end
        elseif type(root.GetName) == "function" and type(root:GetName()) == "string" and (root:GetName():find("Dropdown") or root:GetName():find("IconDD_")) then
            BQS_FitDropDown(root, 7.5)
        end
    end

    if root.GetRegions then
        local regions = { root:GetRegions() }
        for _, reg in ipairs(regions) do
            if reg and reg.IsObjectType and reg:IsObjectType("FontString") then
                local parent = root
                local skip = false
                if parent.IsObjectType and (parent:IsObjectType("Button") or parent:IsObjectType("CheckButton")) then
                    skip = true
                end
                if not skip then
                    local availW = 0
                    if parent and parent.GetRight and reg.GetLeft then
                        local pRight = parent:GetRight()
                        local rLeft = reg:GetLeft()
                        if pRight and rLeft and (pRight - rLeft) > 20 then
                            availW = pRight - rLeft - 16
                        end
                    end
                    if availW <= 0 then
                        availW = reg:GetWidth() or 0
                    end
                    if availW > 16 then
                        BQS_AutoFitFontString(reg, availW, 7.5)
                    end
                end
            end
        end
    end

    if root.GetChildren then
        local children = { root:GetChildren() }
        for _, child in ipairs(children) do
            BQS_AutoFitContainer(child, d)
        end
    end
end

-- Авто-подгонка пунктов выпадающих меню (UIDropDownMenu) при открытии списков нашего аддона
if hooksecurefunc and UIDropDownMenu_AddButton then
    hooksecurefunc("UIDropDownMenu_AddButton", function(info, level)
        local lvl = level or 1
        local initMenu = UIDROPDOWNMENU_INIT_MENU
        local menuName = initMenu and initMenu.GetName and initMenu:GetName() or ""
        if not menuName:find("^BotQuestSync") then return end
        local listFrame = _G["DropDownList" .. lvl]
        if not listFrame then return end
        local numBtns = listFrame.numButtons or 0
        local btn = _G["DropDownList" .. lvl .. "Button" .. numBtns]
        local normalText = btn and _G[btn:GetName() .. "NormalText"]
        if normalText then
            local maxW = (listFrame:GetWidth() or 180) - 36
            if maxW < 110 then maxW = 150 end
            BQS_AutoFitFontString(normalText, maxW, 7.5)
        end
    end)
end

local QuestProgressCache = {}
local BotFullQuestLists = {}
local PendingFullQuestLists = {}
local LastQueryTime = {}
local LastHoveredQuestID = nil
local LastShareTime = {}
local EnTitleToQuestIDs = {} -- [enLower] = { id1, id2, ... }
local RuQuestIDToEnTitle = {}
local QuestIDToLocalTitle = {}

local ExpectOutWhisper = {}
local AutoOutWhisperUntil = {}
local PendingOutWhisperCounts = {}
local ExpectInReply = {}
local ExpectFullScanFrom = {}
local HideBotReplyUntil = {}
local SuppressShareMsgUntil = 0
local isScanning = false
local PreloadQuestRewardItems

local WhisperQueueHigh = {}
local WhisperQueueLow = {}
local WhisperQueuePausedUntil = 0
local LastSentWhisperTask = nil
local LastWhisperSentTime = 0
local QUEUE_INTERVAL_HIGH = 0.25
local QUEUE_INTERVAL_LOW = 0.95

local CalibrationState = {
    active = false,
    stepIdx = 0,
    sentInStep = 0,
    lastGoodLow = 0.95,
    timer = nil,
    onProgress = nil,
}
local CALIBRATION_STEPS = { 0.50, 0.30, 0.18, 0.10, 0.05 }

local GetSetting

local function GetActiveQueueIntervals()
    local mode = GetSetting and GetSetting("queueSpeedMode") or "standard"
    if mode == "fast" then
        return 0.05, 0.12
    elseif mode == "adaptive" then
        local realm = GetRealmName() or "Default"
        local savedLow = BotQuestSyncDB and BotQuestSyncDB.adaptiveIntervals and BotQuestSyncDB.adaptiveIntervals[realm]
        local low = (type(savedLow) == "number" and savedLow >= 0.08) and savedLow or QUEUE_INTERVAL_LOW
        local high = math.max(0.06, math.min(0.25, low * 0.45))
        return high, low
    end
    return QUEUE_INTERVAL_HIGH, QUEUE_INTERVAL_LOW
end

local function GetWhisperCmdTag(cmd)
    if not cmd then return "other" end
    local trimmed = cmd:match("^%s*(.-)%s*$")
    if trimmed == "quests" then return "quests" end
    local prefix = trimmed:match("^(%a+)%s+")
    if prefix == "q" or prefix == "r" or prefix == "use" or prefix == "drop" or prefix == "share" then
        return prefix
    end
    return "other"
end

local function TrackOutgoingBotWhisper(botShort, cmd)
    if not botShort or not cmd then return end
    local now = GetTime()
    local tag = GetWhisperCmdTag(cmd)
    local key = botShort .. "\001" .. tag
    local prev = PendingOutWhisperCounts[key]
    local prevCount = (prev and prev.expire and now <= prev.expire and prev.count) or 0
    PendingOutWhisperCounts[key] = {
        count = prevCount + 1,
        expire = now + 30.0
    }
    AutoOutWhisperUntil[botShort] = now + 15.0
end

local function BotQuestSync_ClearLowWhisperQueue()
    wipe(WhisperQueueLow)
end

local function BQS_DebugLog(msg)
    if GetSetting and GetSetting("debugMode") then
        print("|cff00ccff[BQS Debug]|r " .. tostring(msg))
    end
end

local function BotQuestSync_PauseWhisperQueue(seconds, requeueLast)
    local now = GetTime()
    local waitSec = seconds or 10.5
    WhisperQueuePausedUntil = math.max(WhisperQueuePausedUntil, now + waitSec)
    if requeueLast and LastSentWhisperTask and not LastSentWhisperTask.requeued then
        local dup = false
        if LastSentWhisperTask.dedupKey then
            for _, item in ipairs(WhisperQueueHigh) do
                if item.dedupKey == LastSentWhisperTask.dedupKey then
                    dup = true
                    break
                end
            end
        end
        LastSentWhisperTask.requeued = true
        if not dup then
            table.insert(WhisperQueueHigh, 1, LastSentWhisperTask)
            BQS_DebugLog(string.format("Антиспам-пауза %.1f сек. Возврат в очередь: %s -> %s", waitSec, LastSentWhisperTask.botShort, LastSentWhisperTask.cmd))
        end
    else
        BQS_DebugLog(string.format("Антиспам-пауза очереди на %.1f сек", waitSec))
    end
end

local function FinishQueueCalibration(finalLow, hitMute)
    if CalibrationState.timer then
        CalibrationState.timer:Cancel()
        CalibrationState.timer = nil
    end
    CalibrationState.active = false
    CalibrationState.targetFull = nil
    local realm = GetRealmName() or "Default"
    if BotQuestSyncDB then
        BotQuestSyncDB.adaptiveIntervals = BotQuestSyncDB.adaptiveIntervals or {}
        BotQuestSyncDB.adaptiveIntervals[realm] = finalLow
    end
    if hitMute then
        BotQuestSync_PauseWhisperQueue(10.5, false)
    end
    BQS_DebugLog(string.format("Калибровка завершена: интервал %.2f сек (мут: %s)", finalLow, tostring(hitMute)))
    if CalibrationState.onProgress then
        CalibrationState.onProgress(false, finalLow)
    end
end

local GetGroupBots
local GetMyQuestList

function BotQuestSync_IsCalibratingQueue()
    return CalibrationState.active
end

function BotQuestSync_StartQueueCalibration(onProgress)
    if CalibrationState.active then return end
    local selfTarget = (GetUnitName and GetUnitName("player", true)) or UnitName("player")
    if not selfTarget or selfTarget == "" then return end

    CalibrationState.active = true
    CalibrationState.targetFull = selfTarget
    CalibrationState.stepIdx = 1
    CalibrationState.sentInStep = 0
    CalibrationState.lastGoodLow = nil
    CalibrationState.onProgress = onProgress
    if onProgress then onProgress(true, 0.95) end

    local function runCalibrationTick()
        if not CalibrationState.active then return end

        local stepInterval = CALIBRATION_STEPS[CalibrationState.stepIdx]
        if not stepInterval then
            FinishQueueCalibration(0.10, false)
            return
        end

        CalibrationState.sentInStep = CalibrationState.sentInStep + 1
        local testMsg = "[BQS_CALIBRATE_" .. CalibrationState.stepIdx .. "_" .. CalibrationState.sentInStep .. "]"
        ExpectOutWhisper[testMsg] = (ExpectOutWhisper[testMsg] or 0) + 1
        SendChatMessage(testMsg, "WHISPER", nil, CalibrationState.targetFull)

        if CalibrationState.sentInStep >= 11 then
            CalibrationState.lastGoodLow = stepInterval
            CalibrationState.stepIdx = CalibrationState.stepIdx + 1
            CalibrationState.sentInStep = 0
            local nextDelay = CALIBRATION_STEPS[CalibrationState.stepIdx]
            if not nextDelay then
                FinishQueueCalibration(math.max(0.10, stepInterval + 0.03), false)
                return
            end
            CalibrationState.timer = C_Timer.NewTimer(1.1, runCalibrationTick)
        else
            CalibrationState.timer = C_Timer.NewTimer(stepInterval, runCalibrationTick)
        end
    end

    runCalibrationTick()
end

local function BotQuestSync_EnqueueWhisper(opts)
    if not opts or not opts.botFull or not opts.botShort or not opts.cmd then return end
    if not IsInGroup() then return end

    local targetList = (opts.priority == "high") and WhisperQueueHigh or WhisperQueueLow
    local dedupKey = opts.botShort .. "\001" .. opts.cmd

    for _, existing in ipairs(WhisperQueueHigh) do
        if existing.dedupKey == dedupKey then return end
    end
    for _, existing in ipairs(WhisperQueueLow) do
        if existing.dedupKey == dedupKey then return end
    end

    opts.dedupKey = dedupKey
    opts.enqueuedAt = GetTime()
    table.insert(targetList, opts)
    BQS_DebugLog(string.format("В очередь [%s]: %s -> %s (high:%d, low:%d)", opts.priority or "low", opts.botShort, opts.cmd, #WhisperQueueHigh, #WhisperQueueLow))
end

local WhisperQueueDriver = CreateFrame("Frame")
local queueTickAcc = 0
WhisperQueueDriver:SetScript("OnUpdate", function(_, elapsed)
    queueTickAcc = queueTickAcc + elapsed
    if queueTickAcc < 0.05 then return end
    queueTickAcc = 0

    if CalibrationState.active then return end

    if not IsInGroup() then
        if #WhisperQueueHigh > 0 then wipe(WhisperQueueHigh) end
        if #WhisperQueueLow > 0 then wipe(WhisperQueueLow) end
        return
    end

    local now = GetTime()
    if now < WhisperQueuePausedUntil then return end

    local isHigh = (#WhisperQueueHigh > 0)
    local queue = isHigh and WhisperQueueHigh or WhisperQueueLow
    if #queue == 0 then return end

    local highInt, lowInt = GetActiveQueueIntervals()
    local minInterval = isHigh and highInt or lowInt
    if (now - LastWhisperSentTime) < minInterval then return end

    local task = table.remove(queue, 1)
    if not task then return end

    if task.validate and not task.validate() then
        BQS_DebugLog(string.format("Пропуск устаревшей задачи: %s -> %s", task.botShort, task.cmd))
        return
    end

    LastWhisperSentTime = now
    LastSentWhisperTask = task

    ExpectOutWhisper[task.cmd] = (ExpectOutWhisper[task.cmd] or 0) + 1
    TrackOutgoingBotWhisper(task.botShort, task.cmd)

    if task.onBeforeSend then
        task.onBeforeSend(now)
    end

    SendChatMessage(task.cmd, "WHISPER", nil, task.botFull)
end)

local DefaultSettings = {
    autoQueryOnHover = true,
    autoShareOnHover = false,
    autoScanOnQuestLog = true,
    autoScanOnLogin = false,
    hideMatchedBlock = false,
    hideMissingInTooltip = false,
    showWorldMapPins = true,
    showMinimapPins = true,
    showMapPinBadge = true,
    mapPinScale = 1.0,
    minimapPinScale = 1.0,
    mapPinMinDist = 0.01,
    minimapFadeDist = 15,
    rewardDefaultMode = "ask", -- "expensive" | "bot" | "ask"
    queryCooldown = 8,
    hoverDelay = 0.2,
    maxMismatchedRows = 10,
    trackerScale = 1.0,
    mismatchedFontSize = 12,
    superTrackMode = "separate", -- "separate" | "unified"
    separateFocusColor = "amber", -- "amber" | "red" | "silver"
    showBotLastNames = true,
    lastNameScopes = {
        all = true,
        tooltips = true,
        tracker = true,
        questLog = true,
        rewards = true,
        hiddenClass = true,
        menus = true,
    },
    fixBlizzardItemPress = true,
    queueSpeedMode = "standard", -- "standard" | "adaptive" | "fast"
    rewardsButtonBlinkMode = "glow", -- "glow" | "waves"
    debugMode = false,
    uiLocale = "auto",
    showClassQuests = true,
    hideOwnClassWithQuestie = true,
    classQuestMode = "auto",
    classQuestMask = 1503
}

function BotQuestSync_ApplyBlizzardItemPressFix()
    local container = QuestObjectiveTracker and QuestObjectiveTracker.ContentsFrame
    if not container then return end

    local enabled = true
    if BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.fixBlizzardItemPress ~= nil then
        enabled = BotQuestSyncDB.settings.fixBlizzardItemPress
    end

    for _, child in ipairs({ container:GetChildren() }) do
        local itemBtn = child.itemButton or child.ItemButton
        if itemBtn and itemBtn.GetPushedTexture then
            local pTex = itemBtn:GetPushedTexture()
            if pTex then
                if not itemBtn._bqsOrigPushed then
                    local pts = {}
                    local nPts = pTex.GetNumPoints and pTex:GetNumPoints() or 0
                    for pi = 1, nPts do
                        local p, rel, rp, x, y = pTex:GetPoint(pi)
                        pts[#pts + 1] = { p, rel, rp, x, y }
                    end
                    local ow, oh = pTex:GetSize()
                    itemBtn._bqsOrigPushed = {
                        atlas = pTex.GetAtlas and pTex:GetAtlas() or nil,
                        tex = pTex:GetTexture(),
                        w = ow or 0,
                        h = oh or 0,
                        points = pts,
                    }
                end
                if enabled then
                    if not itemBtn.bqsPressFixed then
                        pTex:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
                        pTex:ClearAllPoints()
                        pTex:SetAllPoints(itemBtn)
                        itemBtn.bqsPressFixed = true
                    end
                else
                    if itemBtn.bqsPressFixed then
                        local orig = itemBtn._bqsOrigPushed
                        if orig.atlas and pTex.SetAtlas then
                            pTex:SetAtlas(orig.atlas, false)
                        elseif orig.tex then
                            pTex:SetTexture(orig.tex)
                        end
                        pTex:ClearAllPoints()
                        for _, pt in ipairs(orig.points) do
                            pTex:SetPoint(pt[1], pt[2], pt[3], pt[4], pt[5])
                        end
                        if orig.w > 0 and orig.h > 0 then
                            pTex:SetSize(orig.w, orig.h)
                        end
                        itemBtn.bqsPressFixed = nil
                    end
                end
            end
        end
    end
end

local ICON_BASE = "Interface\\AddOns\\BotQuestSync\\Icons\\"

local BotQuestSync_IconCatalog = {
    slay          = { name = L.ICON_CAT_SLAY or "Slay",                         tex = ICON_BASE .. "slay.blp",                tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    slay_mono     = { name = (L.ICON_CAT_SLAY or "Slay") .. " (Mono)",          tex = ICON_BASE .. "slay_mono.tga",           tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    loot          = { name = L.ICON_CAT_LOOT or "Loot",                         tex = ICON_BASE .. "loot.blp",                tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    loot_mono     = { name = (L.ICON_CAT_LOOT or "Loot") .. " (Mono)",          tex = ICON_BASE .. "loot_mono.tga",           tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    object        = { name = L.ICON_CAT_OBJECT or "Object",                     tex = ICON_BASE .. "object.blp",              tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    object_mono   = { name = (L.ICON_CAT_OBJECT or "Object") .. " (Mono)",      tex = ICON_BASE .. "object_mono.tga",         tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    event         = { name = L.ICON_CAT_EVENT or "Event",                       tex = ICON_BASE .. "event.blp",               tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    talk          = { name = L.ICON_CAT_TALK or "Talk",                         tex = ICON_BASE .. "chatbubblegossipicon.blp",tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    interact      = { name = L.ICON_CAT_INTERACT or "Interact",                 tex = ICON_BASE .. "interact.blp",            tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    q_norm        = { name = L.ICON_CAT_TURNIN or "Turn-in (Normal)",           tex = ICON_BASE .. "complete.blp",            tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    q_rep         = { name = L.ICON_CAT_TURNIN_REP or "Turn-in (Repeatable)",   tex = ICON_BASE .. "repeatable_complete.blp", tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    q_event       = { name = L.ICON_CAT_TURNIN_EVENT or "Turn-in (Event)",      tex = ICON_BASE .. "eventquest_complete.blp", tc = {0, 1, 0, 1}, col = {1, 1, 1} },
    q_pvp         = { name = L.ICON_CAT_TURNIN_PVP or "Turn-in (PvP)",          tex = ICON_BASE .. "pvpquest_complete.blp",   tc = {0, 1, 0, 1}, col = {1, 1, 1} },
}

local DefaultMapIconOverrides = {
    slay = "slay",
    loot = "loot",
    object = "object",
    event = "event",
    talk = "talk",
    interact = "interact",
    turnin_norm = "q_norm",
    turnin_rep = "q_rep",
    turnin_event = "q_event",
    turnin_pvp = "q_pvp",
}

local function GetMapIconSpec(catKey)
    local chosenKey = DefaultMapIconOverrides[catKey] or "slay"
    if BotQuestSyncDB and BotQuestSyncDB.mapIcons and BotQuestSyncDB.mapIcons[catKey] then
        chosenKey = BotQuestSyncDB.mapIcons[catKey]
    end
    return BotQuestSync_IconCatalog[chosenKey] or BotQuestSync_IconCatalog.slay
end

GetSetting = function(key)
    if BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings[key] ~= nil then
        return BotQuestSyncDB.settings[key]
    end
    return DefaultSettings[key]
end

BQS_ClassQuests = {
    CLASSES = {
        { bit = 1,    file = "WARRIOR" },
        { bit = 2,    file = "PALADIN" },
        { bit = 4,    file = "HUNTER" },
        { bit = 8,    file = "ROGUE" },
        { bit = 16,   file = "PRIEST" },
        { bit = 64,   file = "SHAMAN" },
        { bit = 128,  file = "MAGE" },
        { bit = 256,  file = "WARLOCK" },
        { bit = 1024, file = "DRUID" },
    },
    CLASS_TO_BIT = {
        WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16,
        SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024
    },
    RACE_TO_BIT = {
        Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16,
        Tauren = 32, Gnome = 64, Troll = 128, Goblin = 256,
        BloodElf = 512, Draenei = 1024, Worgen = 2097152
    },
    ALL_MASK = 1503,
    SPEC = {
        tex = "Interface\\GossipFrame\\AvailableQuestIcon",
        tc = { 0.06, 1.0, 0, 1 },
        col = { 1, 1, 1 }
    }
}

function BQS_ClassQuests.IsQuestieLoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        return C_AddOns.IsAddOnLoaded("Questie") and true or false
    elseif IsAddOnLoaded then
        return IsAddOnLoaded("Questie") and true or false
    end
    return false
end

function BQS_ClassQuests.GetEffectiveClassMask()
    local mask = GetSetting("classQuestMask")
    if mask == nil then mask = BQS_ClassQuests.ALL_MASK end
    if GetSetting("hideOwnClassWithQuestie") and BQS_ClassQuests.IsQuestieLoaded() then
        local _, classFile = UnitClass("player")
        local ownBit = classFile and BQS_ClassQuests.CLASS_TO_BIT[classFile]
        if ownBit and bit.band(mask, ownBit) ~= 0 then
            mask = bit.bxor(mask, ownBit)
        end
    end
    return mask
end

local function SplitRaceMask64(raceMask)
    return raceMask % 4294967296, math.floor(raceMask / 4294967296)
end

local function GetUnitRaceBits64(raceFile, faction)
    if not raceFile or raceFile == "" then return 0, 0 end
    local low = BQS_ClassQuests.RACE_TO_BIT[raceFile] or 0
    if low > 0 then return low, 0 end
    if raceFile:lower():find("skyborn", 1, true) then
        if faction == "Alliance" then return 0, 1 end
        if faction == "Horde" then return 0, 2 end
    end
    return 0, 0
end

local function MatchesRaceMask64(qRace, rLow, rHigh)
    if not qRace or qRace <= 0 then return true end
    if (rLow or 0) <= 0 and (rHigh or 0) <= 0 then return true end
    local lowMask, highMask = SplitRaceMask64(qRace)
    return ((rLow or 0) > 0 and bit.band(lowMask, rLow) ~= 0)
        or ((rHigh or 0) > 0 and bit.band(highMask, rHigh) ~= 0)
end

function BQS_ClassQuests.GetAutoPartySpecs()
    local specs = {}
    local hideOwn = GetSetting("hideOwnClassWithQuestie") and BQS_ClassQuests.IsQuestieLoaded()
    if not hideOwn then
        local _, pClass = UnitClass("player")
        local _, pRace = UnitRace("player")
        local pFaction = UnitFactionGroup("player")
        local pLvl = UnitLevel("player") or 60
        local cBit = pClass and BQS_ClassQuests.CLASS_TO_BIT[pClass]
        local rBit, rHigh = GetUnitRaceBits64(pRace, pFaction)
        if cBit then specs[#specs + 1] = { cBit = cBit, rBit = rBit, rHigh = rHigh, lvl = pLvl } end
    end
    if IsInGroup() then
        for i = 1, 4 do
            local unit = "party" .. i
            if UnitExists(unit) then
                local _, bClass = UnitClass(unit)
                local _, bRace = UnitRace(unit)
                local bFaction = UnitFactionGroup(unit)
                local bLvl = UnitLevel(unit) or 60
                local cBit = bClass and BQS_ClassQuests.CLASS_TO_BIT[bClass]
                local rBit, rHigh = GetUnitRaceBits64(bRace, bFaction)
                if cBit then specs[#specs + 1] = { cBit = cBit, rBit = rBit, rHigh = rHigh, lvl = bLvl } end
            end
        end
    end
    return specs
end

function BQS_ClassQuests.IsFactionAllowed(raceMask)
    if not raceMask or raceMask <= 0 then return true end
    local faction = UnitFactionGroup("player")
    local allianceBits = 1 + 4 + 8 + 64 + 1024 + 2097152
    local hordeBits    = 2 + 16 + 32 + 128 + 512 + 256
    local lowMask, highMask = SplitRaceMask64(raceMask)
    if faction == "Alliance" then
        return bit.band(lowMask, allianceBits) ~= 0 or bit.band(highMask, 1) ~= 0
    elseif faction == "Horde" then
        return bit.band(lowMask, hordeBits) ~= 0 or bit.band(highMask, 2) ~= 0
    end
    return true
end

function BQS_ClassQuests.MatchesAutoPartySpecs(info, partySpecs)
    if not partySpecs or #partySpecs == 0 then return false end
    local qCls, qRace, qLvl = info.cls or 0, info.r or 0, info.lvl or 0
    for _, sp in ipairs(partySpecs) do
        if bit.band(qCls, sp.cBit) ~= 0 and qLvl <= (sp.lvl or 60) and MatchesRaceMask64(qRace, sp.rBit, sp.rHigh) then
            return true
        end
    end
    return false
end
function BQS_ClassQuests.FormatClassesLabel(clsMask)
    local parts = {}
    for _, cInfo in ipairs(BQS_ClassQuests.CLASSES) do
        if bit.band(clsMask or 0, cInfo.bit) ~= 0 then
            local locName = L["CLASS_" .. cInfo.file] or (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cInfo.file]) or cInfo.file
            local col = (RAID_CLASS_COLORS and RAID_CLASS_COLORS[cInfo.file]) or { r = 1, g = 0.82, b = 0 }
            parts[#parts + 1] = string.format("|cff%02x%02x%02x%s|r", col.r * 255, col.g * 255, col.b * 255, locName)
        end
    end
    return table.concat(parts, ", ")
end

function BQS_ClassQuests.IsQuestFlaggedDoneByPlayer(qID)
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        return C_QuestLog.IsQuestFlaggedCompleted(qID) and true or false
    elseif IsQuestFlaggedCompleted then
        return IsQuestFlaggedCompleted(qID) and true or false
    end
    return false
end

function BQS_ClassQuests.ScanPlayerCompletedClassQuests()
    if type(BotQuestSync_ClassDB) ~= "table" then return end
    local rawName = UnitName("player")
    local myName = rawName and (rawName:match("^([^%s-]+)") or rawName) or ""
    if myName == "" then return end
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.completedClassQuests = BotQuestSyncDB.completedClassQuests or {}
    BotQuestSyncDB.completedClassQuests[myName] = BotQuestSyncDB.completedClassQuests[myName] or {}
    local store = BotQuestSyncDB.completedClassQuests[myName]
    local forced = BotQuestSyncDB.forcedShowClassQuests
    for qID in pairs(BotQuestSync_ClassDB) do
        if not store[qID] and not (forced and forced[qID]) and BQS_ClassQuests.IsQuestFlaggedDoneByPlayer(qID) then
            store[qID] = true
        end
    end
end

function BQS_ClassQuests.RecordBotCompletedQuest(botShort, qID)
    if not botShort or botShort == "" or not qID then return end
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.completedClassQuests = BotQuestSyncDB.completedClassQuests or {}
    BotQuestSyncDB.completedClassQuests[botShort] = BotQuestSyncDB.completedClassQuests[botShort] or {}
    BotQuestSyncDB.completedClassQuests[botShort][qID] = true
    if BotQuestSyncDB.forcedShowClassQuests then
        BotQuestSyncDB.forcedShowClassQuests[qID] = nil
    end
end

function BQS_ClassQuests.MarkManualDone(qID)
    if not qID then return end
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.manualCompletedClassQuests = BotQuestSyncDB.manualCompletedClassQuests or {}

    local queue = { qID }
    local visited = { [qID] = true }
    local head = 1
    while head <= #queue do
        local curID = queue[head]
        head = head + 1
        BotQuestSyncDB.manualCompletedClassQuests[curID] = true
        if BotQuestSyncDB.forcedShowClassQuests then
            BotQuestSyncDB.forcedShowClassQuests[curID] = nil
        end
        local info = type(BotQuestSync_ClassDB) == "table" and BotQuestSync_ClassDB[curID]
        if info then
            if info.preS then
                for _, prevID in ipairs(info.preS) do
                    if not visited[prevID] then
                        visited[prevID] = true
                        queue[#queue + 1] = prevID
                    end
                end
            end
            if info.preG then
                for _, prevID in ipairs(info.preG) do
                    if not visited[prevID] then
                        visited[prevID] = true
                        queue[#queue + 1] = prevID
                    end
                end
            end
        end
    end

    if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
    if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
end

function BQS_ClassQuests.BackfillManualChains()
    if not BotQuestSyncDB or type(BotQuestSyncDB.manualCompletedClassQuests) ~= "table" or type(BotQuestSync_ClassDB) ~= "table" then
        return
    end
    local forced = BotQuestSyncDB.forcedShowClassQuests
    local queue = {}
    local visited = {}
    for qID in pairs(BotQuestSyncDB.manualCompletedClassQuests) do
        if not visited[qID] then
            visited[qID] = true
            queue[#queue + 1] = qID
        end
    end
    local head = 1
    while head <= #queue do
        local curID = queue[head]
        head = head + 1
        local info = BotQuestSync_ClassDB[curID]
        if info then
            if info.preS then
                for _, prevID in ipairs(info.preS) do
                    if not visited[prevID] then
                        visited[prevID] = true
                        BotQuestSyncDB.manualCompletedClassQuests[prevID] = true
                        if forced then forced[prevID] = nil end
                        queue[#queue + 1] = prevID
                    end
                end
            end
            if info.preG then
                for _, prevID in ipairs(info.preG) do
                    if not visited[prevID] then
                        visited[prevID] = true
                        BotQuestSyncDB.manualCompletedClassQuests[prevID] = true
                        if forced then forced[prevID] = nil end
                        queue[#queue + 1] = prevID
                    end
                end
            end
        end
    end
end

function BQS_ClassQuests.RestoreQuest(qID)
    if not qID or not BotQuestSyncDB then return end
    if BotQuestSyncDB.manualCompletedClassQuests then
        BotQuestSyncDB.manualCompletedClassQuests[qID] = nil
    end
    if BotQuestSyncDB.completedClassQuests then
        for _, qMap in pairs(BotQuestSyncDB.completedClassQuests) do
            if type(qMap) == "table" then qMap[qID] = nil end
        end
    end
    BotQuestSyncDB.forcedShowClassQuests = BotQuestSyncDB.forcedShowClassQuests or {}
    BotQuestSyncDB.forcedShowClassQuests[qID] = true
    if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
    if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
end

function BQS_ClassQuests.ResetManualDone()
    if BotQuestSyncDB then
        if BotQuestSyncDB.manualCompletedClassQuests then wipe(BotQuestSyncDB.manualCompletedClassQuests) end
        if BotQuestSyncDB.completedClassQuests then wipe(BotQuestSyncDB.completedClassQuests) end
        if BotQuestSyncDB.forcedShowClassQuests then wipe(BotQuestSyncDB.forcedShowClassQuests) end
    end
    if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
    if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
end

-- BQS_LN_PACK_TABLE_V1
BQS_ClassQuests.LN_SCOPE_DEFS = {
    { key = "tooltips",    label = "Тултипы (наши и официальные)" },
    { key = "tracker",     label = "Трекер несовпадающих заданий" },
    { key = "questLog",    label = "Журнал и окно деталей задания" },
    { key = "rewards",     label = "Окно выбора наград" },
    { key = "hiddenClass", label = "Окно скрытых классовых заданий" },
    { key = "menus",       label = "Контекстные меню и подтверждения" },
}

function BQS_ClassQuests.EnsureLastNameScopes()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    local legacy = BotQuestSyncDB.settings.showBotLastNames
    if legacy == nil then legacy = true end
    if type(BotQuestSyncDB.settings.lastNameScopes) ~= "table" then
        local on = legacy and true or false
        BotQuestSyncDB.settings.lastNameScopes = {
            all = on, tooltips = on, tracker = on, questLog = on,
            rewards = on, hiddenClass = on, menus = on,
        }
    end
    return BotQuestSyncDB.settings.lastNameScopes
end

function BQS_ShouldShowLastName(scope)
    local sc = BQS_ClassQuests.EnsureLastNameScopes()
    if sc.all then return true end
    return (scope and sc[scope]) and true or false
end

local function ExtractShortCharName(name)
    if not name or name == "" then return "" end
    local clean = tostring(name):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    if not clean or clean == "" then return "" end
    local noRealm = clean:match("^([^-]+)") or clean
    return noRealm:match("^([^%s]+)") or noRealm
end

function BQS_ClassQuests.ResolveFullCharName(rawName)
    local short = ExtractShortCharName(rawName)
    if short == "" then return "", nil end
    local candidate = tostring(rawName or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
    candidate = (candidate:match("^([^-]+)") or candidate):match("^%s*(.-)%s*$")
    if not candidate:find("%s") then
        local myFull = (GetUnitName and GetUnitName("player", false)) or UnitName("player")
        if ExtractShortCharName(myFull) == short then
            candidate = myFull
        elseif GetGroupBots then
            for _, b in ipairs(GetGroupBots()) do
                if b.short == short and b.full and b.full ~= "" then
                    candidate = b.full
                    break
                end
            end
        end
        if not candidate:find("%s") and BotQuestSyncDB and BotQuestSyncDB.botFullNames and BotQuestSyncDB.botFullNames[short] then
            candidate = BotQuestSyncDB.botFullNames[short]
        end
    end
    candidate = tostring(candidate or short):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
    candidate = (candidate:match("^([^-]+)") or candidate):match("^%s*(.-)%s*$")
    local first, rest = candidate:match("^([^%s]+)%s+(.+)$")
    return first or short, rest
end

function BQS_FormatCharName(rawName, scope)
    local first, rest = BQS_ClassQuests.ResolveFullCharName(rawName)
    if first == "" then return "" end
    if rest and rest ~= "" and BQS_ShouldShowLastName(scope) then
        return first .. " " .. rest
    end
    return first
end

function BQS_ClassQuests.RefreshAllLastNameViews()
    if BQS_TT then BQS_TT.lastSig = nil end
    if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
    if BotQuestSync_UpdateMapLog then BotQuestSync_UpdateMapLog() end
    if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
    if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
    if BQS_ClassQuests and BQS_ClassQuests.RefreshHiddenWindow then BQS_ClassQuests.RefreshHiddenWindow() end
end

function BotQuestSync_OpenLastNamesWindow()
    local f = BQS_ClassQuests.LastNamesWin
    if not f then
        f = CreateFrame("Frame", "BotQuestSyncLastNamesFrame", UIParent, "BasicFrameTemplateWithInset")
        f:SetSize(330, 265)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        table.insert(UISpecialFrames, "BotQuestSyncLastNamesFrame")
        if f.TitleText then f.TitleText:SetText("Отображение фамилий") end
        f.checks = {}
        local cbAll = CreateFrame("CheckButton", "BotQuestSyncLastNameCB_all", f, "InterfaceOptionsCheckButtonTemplate")
        cbAll:SetPoint("TOPLEFT", 18, -36)
        _G["BotQuestSyncLastNameCB_allText"]:SetText("Показывать фамилии везде")
        cbAll:SetScript("OnClick", function(self)
            local sc = BQS_ClassQuests.EnsureLastNameScopes()
            sc.all = self:GetChecked() and true or false
            BotQuestSyncDB.settings.showBotLastNames = sc.all
            f.sync()
            BQS_ClassQuests.RefreshAllLastNameViews()
        end)
        f.cbAll = cbAll
        for idx, def in ipairs(BQS_ClassQuests.LN_SCOPE_DEFS) do
            local nm = "BotQuestSyncLastNameCB_" .. def.key
            local cb = CreateFrame("CheckButton", nm, f, "InterfaceOptionsCheckButtonTemplate")
            cb:SetPoint("TOPLEFT", 32, -46 - idx * 28)
            _G[nm .. "Text"]:SetText(def.label)
            cb.scopeKey = def.key
            cb:SetScript("OnClick", function(self)
                local sc = BQS_ClassQuests.EnsureLastNameScopes()
                sc[self.scopeKey] = self:GetChecked() and true or false
                if not sc[self.scopeKey] then sc.all = false end
                BQS_ClassQuests.RefreshAllLastNameViews()
            end)
            f.checks[#f.checks + 1] = cb
        end
        f.sync = function()
            local sc = BQS_ClassQuests.EnsureLastNameScopes()
            f.cbAll:SetChecked(sc.all and true or false)
            for _, cb in ipairs(f.checks) do
                cb:SetChecked((sc.all or sc[cb.scopeKey]) and true or false)
                cb:SetEnabled(not sc.all)
                cb:SetAlpha(sc.all and 0.55 or 1.0)
            end
        end
        BQS_ClassQuests.LastNamesWin = f
    end
    f.sync()
    f:Show()
    f:Raise()
end

function BQS_ClassQuests.GetDisplayCharName(shortOrFull)
    if not shortOrFull or shortOrFull == "" then return "" end
    local cleanShort = ExtractShortCharName(shortOrFull)
    local myShort = ExtractShortCharName(UnitName("player"))
    if cleanShort ~= "" and cleanShort == myShort then
        local myFull = (GetUnitName and GetUnitName("player", false)) or UnitName("player")
        if myFull and myFull ~= "" then
            if BotQuestSyncDB then
                BotQuestSyncDB.botFullNames = BotQuestSyncDB.botFullNames or {}
                BotQuestSyncDB.botFullNames[myShort] = myFull
            end
            return myFull
        end
    end
    if GetGroupBots then
        for _, b in ipairs(GetGroupBots()) do
            if b.short == shortOrFull or b.short == cleanShort or b.full == shortOrFull then
                if BotQuestSyncDB then
                    BotQuestSyncDB.botFullNames = BotQuestSyncDB.botFullNames or {}
                    BotQuestSyncDB.botFullNames[b.short] = b.full
                end
                return b.full
            end
        end
    end
    if BotQuestSyncDB and BotQuestSyncDB.botFullNames then
        local saved = BotQuestSyncDB.botFullNames[shortOrFull] or BotQuestSyncDB.botFullNames[cleanShort]
        if saved and saved ~= "" then
            return saved
        end
    end
    return shortOrFull
end

function BQS_ClassQuests.GetActiveClassQuestsMap(myQuestsByID)
    local activeSet = {}
    local questOwner = {}
    if type(BotQuestSync_ClassDB) ~= "table" then return activeSet, questOwner end

    local myName = ExtractShortCharName(UnitName("player"))
    if myName ~= "" then
        BQS_ClassQuests.GetDisplayCharName(myName)
    end
    local myTitlesLower = {}
    if myQuestsByID then
        for qID in pairs(myQuestsByID) do
            if BotQuestSync_ClassDB[qID] then
                activeSet[qID] = true
                if myName ~= "" then questOwner[qID] = myName end
            end
        end
    end
    if GetMyQuestList then
        for _, mq in ipairs(GetMyQuestList()) do
            if mq.questID and BotQuestSync_ClassDB[mq.questID] then
                activeSet[mq.questID] = true
                if myName ~= "" then questOwner[mq.questID] = myName end
            end
            if mq.title and mq.title ~= "" then
                myTitlesLower[mq.title:lower()] = true
            end
        end
    end

    local botTitleOwners = {}
    for _, b in ipairs(GetGroupBots()) do
        BQS_ClassQuests.GetDisplayCharName(b.short)
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower in pairs(bList) do
                if enLower and enLower ~= "" then
                    botTitleOwners[enLower] = b.short
                end
            end
        end
    end
    for botShort, bList in pairs(BotFullQuestLists) do
        if type(bList) == "table" then
            for enLower in pairs(bList) do
                if enLower and enLower ~= "" and not botTitleOwners[enLower] then
                    botTitleOwners[enLower] = botShort
                end
            end
        end
    end

    for qID, info in pairs(BotQuestSync_ClassDB) do
        if not activeSet[qID] then
            local rawEn = info.en or RuQuestIDToEnTitle[qID] or (BotQuestSync_IDToEn and BotQuestSync_IDToEn[qID])
            local enLow = rawEn and rawEn:lower()
            local locTitle = BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(qID, rawEn)
            local locLow = locTitle and locTitle:lower()
            local owner = (enLow and botTitleOwners[enLow]) or (locLow and botTitleOwners[locLow])
            if owner then
                activeSet[qID] = true
                questOwner[qID] = owner
            elseif (enLow and myTitlesLower[enLow]) or (locLow and myTitlesLower[locLow]) then
                activeSet[qID] = true
                if myName ~= "" then questOwner[qID] = myName end
            end
        end
    end

    return activeSet, questOwner
end

function BQS_ClassQuests.GetHiddenQuestsList(filterOpts)
    local list = {}
    local seen = {}
    if not BotQuestSyncDB or type(BotQuestSync_ClassDB) ~= "table" then return list end

    local manualSet = type(BotQuestSyncDB.manualCompletedClassQuests) == "table" and BotQuestSyncDB.manualCompletedClassQuests or {}
    local activeSet, activeOwners = BQS_ClassQuests.GetActiveClassQuestsMap()

    for qID in pairs(activeSet) do
        local info = BotQuestSync_ClassDB[qID]
        if info and not seen[qID] then
            seen[qID] = true
            local dispName = BQS_FormatCharName(activeOwners[qID], "hiddenClass")
            local clsTxt = BQS_ClassQuests.FormatClassesLabel(info.cls)
            local ownerTxt = (dispName ~= "") and (" — " .. dispName) or ""
            list[#list + 1] = {
                qID = qID,
                title = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(qID, info.en)) or info.en or ("#" .. qID),
                classLabel = clsTxt .. ownerTxt,
                classSortKey = clsTxt,
                clsMask = info.cls or 0,
                lvl = info.lvl or 0,
                reason = L.CLASS_HIDDEN_REASON_ACTIVE or "In progress",
                isActive = true,
                isManual = manualSet[qID] and true or false
            }
        end
    end

    for qID in pairs(manualSet) do
        local info = BotQuestSync_ClassDB[qID]
        if info and not seen[qID] then
            seen[qID] = true
            local clsTxt = BQS_ClassQuests.FormatClassesLabel(info.cls)
            list[#list + 1] = {
                qID = qID,
                title = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(qID, info.en)) or info.en or ("#" .. qID),
                classLabel = clsTxt,
                classSortKey = clsTxt,
                clsMask = info.cls or 0,
                lvl = info.lvl or 0,
                reason = L.CLASS_HIDDEN_REASON_MANUAL or "Hidden manually",
                isActive = false,
                isManual = true
            }
        end
    end

    if type(BotQuestSyncDB.completedClassQuests) == "table" then
        for charName, qMap in pairs(BotQuestSyncDB.completedClassQuests) do
            if type(qMap) == "table" then
                for qID in pairs(qMap) do
                    local info = BotQuestSync_ClassDB[qID]
                    if info and not seen[qID] then
                        seen[qID] = true
                        local dispName = BQS_FormatCharName(charName, "hiddenClass")
                        local clsTxt = BQS_ClassQuests.FormatClassesLabel(info.cls)
                        local ownerTxt = (dispName ~= "") and (" — " .. dispName) or ""
                        list[#list + 1] = {
                            qID = qID,
                            title = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(qID, info.en)) or info.en or ("#" .. qID),
                            classLabel = clsTxt .. ownerTxt,
                            classSortKey = clsTxt,
                            clsMask = info.cls or 0,
                            lvl = info.lvl or 0,
                            reason = L.CLASS_HIDDEN_REASON_DONE or "Completed / chain",
                            isActive = false,
                            isManual = false
                        }
                    end
                end
            end
        end
    end

    if filterOpts then
        local filtered = {}
        local reqClassMask = filterOpts.classMask or filterOpts.classBit or 0
        local allowActive = (filterOpts.showActive ~= false)
        local allowManual = (filterOpts.showManual ~= false)
        local allowAuto   = (filterOpts.showAuto   ~= false)
        for _, item in ipairs(list) do
            local ok = true
            if item.isActive then
                if not allowActive then ok = false end
            elseif item.isManual then
                if not allowManual then ok = false end
            else
                if not allowAuto then ok = false end
            end
            if ok and reqClassMask > 0 and bit.band(item.clsMask or 0, reqClassMask) == 0 then
                ok = false
            end
            if ok then
                filtered[#filtered + 1] = item
            end
        end
        list = filtered
    end

    local sortMode = (filterOpts and filterOpts.sortMode) or "status_name"
    table.sort(list, function(a, b)
        if sortMode == "name_asc" then
            if (a.title or "") ~= (b.title or "") then return (a.title or "") < (b.title or "") end
            return (a.qID or 0) < (b.qID or 0)
        elseif sortMode == "lvl_asc" then
            if (a.lvl or 0) ~= (b.lvl or 0) then return (a.lvl or 0) < (b.lvl or 0) end
            return (a.title or "") < (b.title or "")
        elseif sortMode == "lvl_desc" then
            if (a.lvl or 0) ~= (b.lvl or 0) then return (a.lvl or 0) > (b.lvl or 0) end
            return (a.title or "") < (b.title or "")
        elseif sortMode == "class_asc" then
            if (a.classSortKey or "") ~= (b.classSortKey or "") then return (a.classSortKey or "") < (b.classSortKey or "") end
            if (a.lvl or 0) ~= (b.lvl or 0) then return (a.lvl or 0) < (b.lvl or 0) end
            return (a.title or "") < (b.title or "")
        else
            if (a.isActive and true or false) ~= (b.isActive and true or false) then
                return a.isActive and true or false
            end
            if (a.title or "") ~= (b.title or "") then return (a.title or "") < (b.title or "") end
            return (a.qID or 0) < (b.qID or 0)
        end
    end)

    return list
end

function BQS_ClassQuests.GetManualDoneCount()
    return #BQS_ClassQuests.GetHiddenQuestsList()
end

function BQS_ClassQuests.BuildFilterState(myQuestsByID)
    local activeSet, questOwner = BQS_ClassQuests.GetActiveClassQuestsMap(myQuestsByID)

    local forcedSet = (BotQuestSyncDB and type(BotQuestSyncDB.forcedShowClassQuests) == "table") and BotQuestSyncDB.forcedShowClassQuests or {}
    local completedSet = {}
    if BotQuestSyncDB and type(BotQuestSyncDB.manualCompletedClassQuests) == "table" then
        for qID in pairs(BotQuestSyncDB.manualCompletedClassQuests) do
            if not forcedSet[qID] then completedSet[qID] = true end
        end
    end
    if BotQuestSyncDB and type(BotQuestSyncDB.completedClassQuests) == "table" then
        for charName, qMap in pairs(BotQuestSyncDB.completedClassQuests) do
            if type(qMap) == "table" then
                for qID in pairs(qMap) do
                    if not forcedSet[qID] then
                        completedSet[qID] = true
                        questOwner[qID] = questOwner[qID] or charName
                    end
                end
            end
        end
    end

    if type(BotQuestSync_ClassDB) == "table" then
        local queue, visited = {}, {}
        for qID in pairs(activeSet) do
            if not visited[qID] then visited[qID] = true; queue[#queue + 1] = qID end
        end
        for qID in pairs(completedSet) do
            if not visited[qID] then visited[qID] = true; queue[#queue + 1] = qID end
        end
        local head = 1
        while head <= #queue do
            local curID = queue[head]
            head = head + 1
            local info = BotQuestSync_ClassDB[curID]
            local owner = questOwner[curID]
            if info then
                if info.preS then
                    for _, prevID in ipairs(info.preS) do
                        if not completedSet[prevID] and not forcedSet[prevID] then
                            completedSet[prevID] = true
                            questOwner[prevID] = owner
                            if owner then BQS_ClassQuests.RecordBotCompletedQuest(owner, prevID) end
                            queue[#queue + 1] = prevID
                        end
                    end
                end
                if info.preG then
                    for _, prevID in ipairs(info.preG) do
                        if not completedSet[prevID] and not forcedSet[prevID] then
                            completedSet[prevID] = true
                            questOwner[prevID] = owner
                            if owner then BQS_ClassQuests.RecordBotCompletedQuest(owner, prevID) end
                            queue[#queue + 1] = prevID
                        end
                    end
                end
            end
        end
    end
    return activeSet, completedSet
end

function BQS_ClassQuests.IsQuestAvailableToShow(qID, info, filterCtx, activeSet, completedSet)
    if not info or not info.s or next(info.s) == nil then return false end
    if filterCtx.mode == "auto" then
        if not BQS_ClassQuests.MatchesAutoPartySpecs(info, filterCtx.partySpecs) then return false end
    else
        if bit.band(info.cls or 0, filterCtx.effectiveMask) == 0 then return false end
        if not BQS_ClassQuests.IsFactionAllowed(info.r) then return false end
        if filterCtx.partySpecs and #filterCtx.partySpecs > 0 then
            local qCls = info.cls or 0
            local qRace = info.r or 0
            local qLvl = info.lvl or 0
            local anyMatch = false
            local hasClassMember = false
            for _, sp in ipairs(filterCtx.partySpecs) do
                if bit.band(qCls, sp.cBit) ~= 0 then
                    hasClassMember = true
                    if qLvl <= (sp.lvl or 60) and MatchesRaceMask64(qRace, sp.rBit, sp.rHigh) then
                        anyMatch = true
                        break
                    end
                end
            end
            if hasClassMember and not anyMatch then return false end
            if not hasClassMember and qLvl > (UnitLevel("player") or 60) then return false end
        elseif (info.lvl or 0) > (UnitLevel("player") or 60) then
            return false
        end
    end
    if activeSet[qID] or completedSet[qID] then return false end
    local forced = BotQuestSyncDB and BotQuestSyncDB.forcedShowClassQuests and BotQuestSyncDB.forcedShowClassQuests[qID]
    if not forced and BQS_ClassQuests.IsQuestFlaggedDoneByPlayer(qID) then return false end
    if forced then return true end

    if info.preS and #info.preS > 0 then
        local anyPrevDone = false
        for _, prevID in ipairs(info.preS) do
            if completedSet[prevID] or BQS_ClassQuests.IsQuestFlaggedDoneByPlayer(prevID) then
                anyPrevDone = true
                break
            end
        end
        if not anyPrevDone then return false end
    end
    if info.preG and #info.preG > 0 then
        for _, prevID in ipairs(info.preG) do
            if not completedSet[prevID] and not BQS_ClassQuests.IsQuestFlaggedDoneByPlayer(prevID) then
                return false
            end
        end
    end
    return true
end

BQS_ClassQuests.PollState = {
    active = false,
    tasks = {},
    index = 0,
    waitingBot = nil,
    waitingQID = nil,
    waitExpire = 0
}

function BQS_ClassQuests.MarkChainPreQuestsDone(botShort, qID)
    if not botShort or not qID or type(BotQuestSync_ClassDB) ~= "table" then return end
    local queue, visited, head = { qID }, { [qID] = true }, 1
    while head <= #queue do
        local curID = queue[head]
        head = head + 1
        local info = BotQuestSync_ClassDB[curID]
        if info then
            for _, field in ipairs({ "preS", "preG" }) do
                if info[field] then
                    for _, prevID in ipairs(info[field]) do
                        if not visited[prevID] then
                            visited[prevID] = true
                            BQS_ClassQuests.RecordBotCompletedQuest(botShort, prevID)
                            queue[#queue + 1] = prevID
                        end
                    end
                end
            end
        end
    end
end
function BQS_ClassQuests.OnBotConfirmedQuest(botShort, qID)
    if not botShort or not qID then return end
    if type(BotQuestSync_ClassDB) == "table" and BotQuestSync_ClassDB[qID] then
        local info = BotQuestSync_ClassDB[qID]
        local rawEn = info.en or RuQuestIDToEnTitle[qID] or (BotQuestSync_IDToEn and BotQuestSync_IDToEn[qID])
        if rawEn and rawEn ~= "" then
            BotFullQuestLists[botShort] = BotFullQuestLists[botShort] or {}
            BotFullQuestLists[botShort][rawEn:lower()] = { title = rawEn, status = "progress" }
        end
        BQS_ClassQuests.MarkChainPreQuestsDone(botShort, qID)
        if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
        if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
        if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
    end
    local st = BQS_ClassQuests.PollState
    if st.active and st.waitingBot == botShort and st.waitingQID == qID then
        st.waitingBot = nil
        st.waitingQID = nil
    end
end

function BQS_ClassQuests.StopPoll(silent)
    local st = BQS_ClassQuests.PollState
    local wasActive = st.active
    st.active = false
    wipe(st.tasks)
    st.index = 0
    st.waitingBot = nil
    st.waitingQID = nil
    st.waitExpire = 0
    if wasActive and not silent then
        print("|cff33ff99" .. (L.CLASS_POLL_DONE or "BotQuestSync: Class quest polling finished.") .. "|r")
    end
    if BQS_ClassQuests.RefreshPollButton then BQS_ClassQuests.RefreshPollButton() end
end

function BQS_ClassQuests.BuildPollTasks(silentChainSync)
    local tasks = {}
    if not IsInGroup() or type(BotQuestSync_ClassDB) ~= "table" then return tasks end
    for _, b in ipairs(GetGroupBots()) do
        local unit = b.unit
        local bFull = b.full
        local bShort = b.short
        if unit and UnitExists(unit) and bShort and bShort ~= "" then
            BQS_ClassQuests.GetDisplayCharName(bShort)
            local _, bClass = UnitClass(unit)
            local _, bRace = UnitRace(unit)
            local bLevel = UnitLevel(unit) or 60
            local cBit = bClass and BQS_ClassQuests.CLASS_TO_BIT[bClass]
            local rBit, rHigh = GetUnitRaceBits64(bRace, UnitFactionGroup(unit))

            if cBit then
                local doneMap = (BotQuestSyncDB and BotQuestSyncDB.completedClassQuests and BotQuestSyncDB.completedClassQuests[bShort]) or {}
                local manualMap = (BotQuestSyncDB and BotQuestSyncDB.manualCompletedClassQuests) or {}
                local activeList = BotFullQuestLists[bShort] or {}
                local botCandidates = {}

                for qID, cInfo in pairs(BotQuestSync_ClassDB) do
                    local reqLvl = cInfo.lvl or 0
                    local qRace = cInfo.r or 0
                    local raceOk = MatchesRaceMask64(qRace, rBit, rHigh)
                    local rawEn = cInfo.en or RuQuestIDToEnTitle[qID] or (BotQuestSync_IDToEn and BotQuestSync_IDToEn[qID])
                    local enKey = rawEn and rawEn:lower()
                    local alreadyActive = enKey and activeList[enKey]

                    if bit.band(cInfo.cls or 0, cBit) ~= 0 and raceOk and reqLvl <= bLevel and not doneMap[qID] and not manualMap[qID] and not alreadyActive then
                        botCandidates[#botCandidates + 1] = {
                            unit = unit,
                            botFull = bFull,
                            botShort = bShort,
                            qID = qID,
                            lvl = reqLvl,
                            title = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(qID, cInfo.en)) or cInfo.en or ("Quest #" .. qID)
                        }
                    elseif alreadyActive and not silentChainSync then
                        BQS_ClassQuests.MarkChainPreQuestsDone(bShort, qID)
                    end
                end

                table.sort(botCandidates, function(a, b)
                    if a.lvl ~= b.lvl then return a.lvl > b.lvl end
                    return a.qID > b.qID
                end)

                for _, t in ipairs(botCandidates) do
                    tasks[#tasks + 1] = t
                end
            end
        end
    end
    return tasks
end

function BQS_ClassQuests.GetQuestChainLines(qID)
    if not qID or type(BotQuestSync_ClassDB) ~= "table" or not BotQuestSync_ClassDB[qID] then return nil end
    if not BQS_ClassQuests._nextMap then
        local nm = {}
        for id, info in pairs(BotQuestSync_ClassDB) do
            if info.preS then
                for _, pID in ipairs(info.preS) do
                    nm[pID] = nm[pID] or {}
                    nm[pID][#nm[pID] + 1] = id
                end
            end
            if info.preG then
                for _, pID in ipairs(info.preG) do
                    nm[pID] = nm[pID] or {}
                    nm[pID][#nm[pID] + 1] = id
                end
            end
        end
        for _, list in pairs(nm) do
            table.sort(list, function(a, b)
                local la = (BotQuestSync_ClassDB[a] and BotQuestSync_ClassDB[a].lvl) or 0
                local lb = (BotQuestSync_ClassDB[b] and BotQuestSync_ClassDB[b].lvl) or 0
                if la ~= lb then return la < lb end
                return a < b
            end)
        end
        BQS_ClassQuests._nextMap = nm
    end

    local prevChain = {}
    local visited = { [qID] = true }
    local cur = qID
    for _ = 1, 10 do
        local info = BotQuestSync_ClassDB[cur]
        local pList = info and (info.preS or info.preG)
        local pID = pList and pList[1]
        if pID and not visited[pID] and BotQuestSync_ClassDB[pID] then
            visited[pID] = true
            table.insert(prevChain, 1, pID)
            cur = pID
        else
            break
        end
    end

    local nextChain = {}
    cur = qID
    for _ = 1, 10 do
        local nList = BQS_ClassQuests._nextMap[cur]
        local nID = nList and nList[1]
        if nID and not visited[nID] and BotQuestSync_ClassDB[nID] then
            visited[nID] = true
            nextChain[#nextChain + 1] = nID
            cur = nID
        else
            break
        end
    end

    if #prevChain == 0 and #nextChain == 0 then return nil end

    local lines = {}
    local step = 1
    for _, id in ipairs(prevChain) do
        local info = BotQuestSync_ClassDB[id]
        local t = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(id, info.en)) or info.en or ("#" .. id)
        lines[#lines + 1] = { text = string.format("  %d. %s", step, t), r = 0.65, g = 0.65, b = 0.65 }
        step = step + 1
    end
    do
        local info = BotQuestSync_ClassDB[qID]
        local t = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(qID, info.en)) or info.en or ("#" .. qID)
        lines[#lines + 1] = { text = string.format("-> %d. [%s]", step, t), r = 1.0, g = 0.82, b = 0.0 }
        step = step + 1
    end
    for _, id in ipairs(nextChain) do
        local info = BotQuestSync_ClassDB[id]
        local t = (BQS_ClassQuests.GetQuestTitle and BQS_ClassQuests.GetQuestTitle(id, info.en)) or info.en or ("#" .. id)
        lines[#lines + 1] = { text = string.format("  %d. %s", step, t), r = 0.85, g = 0.85, b = 0.85 }
        step = step + 1
    end
    return lines
end

function BQS_ClassQuests.GetPollEstimate(count)
    local _, lowInt = GetActiveQueueIntervals()
    local perItem = math.max((lowInt or 0.9) + 0.15, 1.05)
    return math.ceil((count or 0) * perItem)
end

function BQS_ClassQuests.StartPoll()
    if BQS_ClassQuests.PollState.active then
        BQS_ClassQuests.StopPoll(false)
        return
    end
    if not IsInGroup() or type(BotQuestSync_ClassDB) ~= "table" then
        print("|cffffcc00" .. (L.CLASS_POLL_NO_GROUP or "BotQuestSync: You must be in a group with bots to poll class quests.") .. "|r")
        return
    end

    local tasks = BQS_ClassQuests.BuildPollTasks(false)

    if #tasks == 0 then
        print("|cffffcc00" .. (L.CLASS_POLL_NOTHING or "BotQuestSync: No unverified class quests found for current party bots.") .. "|r")
        return
    end

    local st = BQS_ClassQuests.PollState
    st.active = true
    st.tasks = tasks
    st.index = 0
    st.waitingBot = nil
    st.waitingQID = nil
    st.waitExpire = 0
    print("|cff33ff99" .. string.format(L.CLASS_POLL_STARTED or "BotQuestSync: Polling %d class quest(s) for party bots...", #tasks) .. "|r")
    if BQS_ClassQuests.RefreshPollButton then BQS_ClassQuests.RefreshPollButton() end
end

local ClassPollDriver = CreateFrame("Frame")
local classPollAcc = 0
-- BQS_BETA_FIX_V1
ClassPollDriver:SetScript("OnUpdate", function(_, elapsed)
    local st = BQS_ClassQuests.PollState
    if not st.active then return end
    if not IsInGroup() then BQS_ClassQuests.StopPoll(true); return end
    classPollAcc = classPollAcc + elapsed
    if classPollAcc < 0.25 then return end
    classPollAcc = 0

    local now = GetTime()
    if st.waitingBot then
        local exp = ExpectInReply[st.waitingBot]
        if not exp or exp.questID ~= st.waitingQID or now > st.waitExpire then
            st.waitingBot = nil
            st.waitingQID = nil
        else
            return
        end
    end

    if (#WhisperQueueHigh > 0) or (#WhisperQueueLow > 0) then return end

    local doneAllMap = BotQuestSyncDB and BotQuestSyncDB.completedClassQuests
    while st.index < #st.tasks do
        st.index = st.index + 1
        local task = st.tasks[st.index]
        local botDone = doneAllMap and doneAllMap[task.botShort] and doneAllMap[task.botShort][task.qID]
        local unitOk = (task.unit and UnitExists(task.unit)) or UnitInParty(task.botShort)
        if not botDone and unitOk then
            local qLink = "|cffffff00|Hquest:" .. task.qID .. ":0|h[" .. task.title .. "]|h|r"
            ExpectInReply[task.botShort] = { questID = task.qID, expire = now + 8.0 }
            st.waitingBot = task.botShort
            st.waitingQID = task.qID
            st.waitExpire = now + 4.5
            if GetSetting("debugMode") then
                print(string.format("|cff66ccff[BQS Poll %d/%d]|r %s -> q [%s] (ID:%d, lvl:%d)", st.index, #st.tasks, task.botShort, task.title, task.qID, task.lvl))
            end
            BotQuestSync_EnqueueWhisper({
                priority = "low",
                botFull = task.botFull,
                botShort = task.botShort,
                cmd = "q " .. qLink
            })
            if BQS_ClassQuests.RefreshPollButton then BQS_ClassQuests.RefreshPollButton() end
            return
        elseif GetSetting("debugMode") then
            print(string.format("|cff888888[BQS Poll skip]|r %s ID:%d (done=%s, unitOk=%s)", task.botShort, task.qID, tostring(botDone), tostring(unitOk)))
        end
    end

    BQS_ClassQuests.StopPoll(false)
end)

local function GetBotRewardPref(questID, botShort)
    if BotQuestSyncDB and BotQuestSyncDB.rewardChoices and BotQuestSyncDB.rewardChoices[questID] then
        return BotQuestSyncDB.rewardChoices[questID][botShort]
    end
    return nil
end

local function SetBotRewardPref(questID, botShort, value)
    if not BotQuestSyncDB or not questID or not botShort then return end
    BotQuestSyncDB.rewardChoices = BotQuestSyncDB.rewardChoices or {}
    BotQuestSyncDB.rewardChoices[questID] = BotQuestSyncDB.rewardChoices[questID] or {}
    BotQuestSyncDB.rewardChoices[questID][botShort] = value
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

local CurrentClientLocale = GetLocale() or "enUS"

local function SaveLocaleTitle(questID, title)
    if not questID or questID == 99999 or not title or title == "" then return end
    QuestIDToLocalTitle[questID] = title
    if BotQuestSyncDB then
        BotQuestSyncDB.idToLocale = BotQuestSyncDB.idToLocale or {}
        BotQuestSyncDB.idToLocale[CurrentClientLocale] = BotQuestSyncDB.idToLocale[CurrentClientLocale] or {}
        BotQuestSyncDB.idToLocale[CurrentClientLocale][questID] = title
    end
end

local DictInitialized = false
local function EnsureQuestDictionary()
    if DictInitialized then return end
    DictInitialized = true

    if type(BotQuestSync_IDToEn) == "table" then
        for qID, enTitle in pairs(BotQuestSync_IDToEn) do
            if type(qID) == "number" and type(enTitle) == "string" then
                local cleanEn = enTitle:lower():match("^%s*(.-)%s*$")
                RuQuestIDToEnTitle[qID] = cleanEn
            end
        end
    end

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

    if BotQuestSyncDB then
        if type(BotQuestSyncDB.idToEn) == "table" then
            for qID, enLower in pairs(BotQuestSyncDB.idToEn) do
                if type(qID) == "number" and type(enLower) == "string" then
                    local staticEn = BotQuestSync_IDToEn and BotQuestSync_IDToEn[qID]
                    if staticEn and staticEn:lower() ~= enLower:lower() then
                        BotQuestSyncDB.idToEn[qID] = nil
                    else
                        AddEnToIDMapping(enLower:lower(), qID)
                    end
                end
            end
        end
        if type(BotQuestSyncDB.idToLocale) == "table" and type(BotQuestSyncDB.idToLocale[CurrentClientLocale]) == "table" then
            for qID, locTitle in pairs(BotQuestSyncDB.idToLocale[CurrentClientLocale]) do
                if type(qID) == "number" and type(locTitle) == "string" and locTitle ~= "" then
                    QuestIDToLocalTitle[qID] = locTitle
                end
            end
        end
    end
end

local PendingQuestDataLoads = {}

local function RequestQuestLocalizationFromServer(questID)
    if not questID or questID == 99999 or QuestIDToLocalTitle[questID] or PendingQuestDataLoads[questID] then
        return
    end
    PendingQuestDataLoads[questID] = true
    if C_Timer and C_Timer.After then
        C_Timer.After(30, function() PendingQuestDataLoads[questID] = nil end)
    end

    if C_QuestLog and C_QuestLog.RequestLoadQuestByID then
        C_QuestLog.RequestLoadQuestByID(questID)
    end
end

local function GetLocalTitleByQuestID(questID, fallbackEn)
    if not questID or questID == 99999 then return fallbackEn end
    if QuestIDToLocalTitle[questID] then return QuestIDToLocalTitle[questID] end

    if type(BotQuestSync_TextDB) == "table" and BotQuestSync_TextDB[questID] and BotQuestSync_TextDB[questID].t then
        local tMap = BotQuestSync_TextDB[questID].t
        local dbTitle = tMap[CurrentClientLocale]
        if dbTitle and dbTitle ~= "" then
            SaveLocaleTitle(questID, dbTitle)
            return dbTitle
        end
        if (not fallbackEn or fallbackEn == "") and tMap.enUS and tMap.enUS ~= "" then
            fallbackEn = tMap.enUS
        end
    end

    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local title = C_QuestLog.GetTitleForQuestID(questID)
        if title and title ~= "" then
            SaveLocaleTitle(questID, title)
            return title
        end
    end

    RequestQuestLocalizationFromServer(questID)
    return fallbackEn
end
if BQS_ClassQuests then BQS_ClassQuests.GetQuestTitle = GetLocalTitleByQuestID end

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
    return ExtractShortCharName(name)
end

function GetGroupBots()
    local bots = {}
    local myShort = CleanName(UnitName("player"))
    local num = GetNumGroupMembers()
    if num > 0 then
        local prefix = IsInRaid() and "raid" or "party"
        for i = 1, num do
            local unit = (prefix == "party" and i == num) and "player" or (prefix .. i)
            if UnitIsConnected(unit) and not UnitIsUnit(unit, "player") then
                local fullName = (GetUnitName and GetUnitName(unit, false)) or UnitName(unit)
                if fullName and fullName ~= "" and fullName ~= "Unknown" then
                    local short = CleanName(fullName)
                    if short ~= myShort then
                        local _, classFile = UnitClass(unit)
                        table.insert(bots, { short = short, full = fullName, unit = unit, classFile = classFile })
                    end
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

GetMyQuestList = function()
    local list = {}
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        for i = 1, C_QuestLog.GetNumQuestLogEntries() do
            local info = C_QuestLog.GetInfo(i)
            if info and not info.isHeader and info.questID and info.questID > 0 then
                if info.title and info.title ~= "" then
                    SaveLocaleTitle(info.questID, info.title)
                end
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
                if title and title ~= "" then
                    SaveLocaleTitle(questID, title)
                end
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

local function ShareQuestWithGroup(questID, logIndex)
    if not questID or questID == 99999 then return false end
    local targetLogIndex = logIndex
    if not targetLogIndex then
        for _, q in ipairs(GetMyQuestList()) do
            if q.questID == questID then
                targetLogIndex = q.index
                break
            end
        end
    end

    if C_QuestLog and C_QuestLog.SetSelectedQuest then
        local prev = C_QuestLog.GetSelectedQuest()
        C_QuestLog.SetSelectedQuest(questID)
        if C_QuestLog.IsPushableQuest(questID) then
            SuppressShareMsgUntil = GetTime() + 4
            QuestLogPushQuest()
            if prev and prev > 0 then C_QuestLog.SetSelectedQuest(prev) end
            return true
        end
        if prev and prev > 0 then C_QuestLog.SetSelectedQuest(prev) end
    elseif targetLogIndex and SelectQuestLogEntry then
        local prevSelection = GetQuestLogSelection()
        SelectQuestLogEntry(targetLogIndex)
        if GetQuestLogPushable() then
            SuppressShareMsgUntil = GetTime() + 4
            QuestLogPushQuest()
            if prevSelection and prevSelection > 0 then SelectQuestLogEntry(prevSelection) end
            return true
        end
        if prevSelection and prevSelection > 0 then SelectQuestLogEntry(prevSelection) end
    end
    return false
end


---------------------------------------БЛОК-2---------------------------------------

local MismatchedList = {}
local AllMismatchedQuests = {}
local HiddenMismatchedQuests = {} -- [uniqueKey] = stateSignature
local UnshareableQuests = {}
local LastTriedShareQuestID = nil

local DONE_KEYWORDS = {
    "complete", "completed", "ready to turn in", "ready to turn it in", "ready for turn-in",
    "выполнено", "можно сдавать", "можно сдать",
    "abgeschlossen", "bereit zum abgeben", "fertig",
    "terminée", "terminé", "prête à être rendue", "achevée",
    "completada", "completado", "lista para entregar",
    "concluída", "concluida", "pronta para entregar",
    "완료", "보고할 준비 됐어요", "완료 보고하면 돼요",
    "已完成", "可以交任务了", "可以交任務了",
    "ukończono", "gotowe",
    "completata", "completato"
}

local function BQS_LowerUTF8(str)
    if not str then return "" end
    local s = str:lower()
    s = s:gsub("\208([\144-\175])", function(b)
        local code = b:byte() + 32
        if code <= 191 then return "\208" .. string.char(code) end
        return "\209" .. string.char(code - 64)
    end)
    return (s:gsub("\208\129", "\209\145"))
end

local function IsDoneKeyword(str)
    if not str then return false end
    local lower = BQS_LowerUTF8(str)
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

    local steps = {}
    for cur, req in text:gmatch("(%d+)%s*/%s*(%d+)") do
        local cNum, rNum = tonumber(cur), tonumber(req)
        local stepDone = (cNum >= rNum and rNum > 0)
        table.insert(steps, {
            cur = cur,
            req = req,
            isDone = stepDone
        })
    end

    if #steps > 0 then
        local allStepsDone = true
        for _, st in ipairs(steps) do
            if not st.isDone then
                allStepsDone = false
                break
            end
        end
        return text, allStepsDone, allStepsDone, steps[1].cur, steps[1].req, steps
    end

    if hasDoneWord then
        return L.FALLBACK_TURN_IN or "Ready for turn-in", true, true, nil, nil, nil
    end

    return text, false, false, nil, nil, nil
end

local ResolveBestQuestID

local function IsDeliveryOnlyQuest(questID)
    if not questID or questID == 99999 then
        return false
    end

    if C_QuestLog and C_QuestLog.GetQuestObjectives then
        local objs = C_QuestLog.GetQuestObjectives(questID)
        if type(objs) == "table" and #objs > 0 then
            return false
        end
    end

    if GetNumQuestLogEntries and GetQuestLogTitle and GetNumQuestLeaderBoards then
        for i = 1, GetNumQuestLogEntries() do
            local _, _, _, isHeader, _, _, _, qID = GetQuestLogTitle(i)
            if not isHeader and qID == questID then
                local nObj = GetNumQuestLeaderBoards(i) or 0
                return nObj == 0
            end
        end
    end

    if type(BotQuestSync_MapDB) ~= "table" then
        return false
    end
    local entry = BotQuestSync_MapDB[questID]
    if not entry then return false end

    local hasObjectives = (entry.objs and next(entry.objs) ~= nil)

    return (not hasObjectives) and (entry.e and next(entry.e) ~= nil)
end

local function QuerySingleQuestFast(questID, questLink)
    if isScanning then return end
    if not GetSetting("autoQueryOnHover") then return end
    local bots = GetGroupBots()
    if #bots == 0 or not questID or not questLink or questID >= 99999 then return end

    local now = GetTime()
    local cooldown = GetSetting("queryCooldown")
    if LastQueryTime[questID] and (now - LastQueryTime[questID] < cooldown) then return end

    QuestProgressCache[questID] = QuestProgressCache[questID] or {}
    local qCache = QuestProgressCache[questID]

    local myQuestsByID = {}
    for _, q in ipairs(GetMyQuestList()) do myQuestsByID[q.questID] = true end
    local isDelivery = IsDeliveryOnlyQuest(questID)

    local botsToAsk = {}
    local cacheUpdatedLocally = false

    for _, b in ipairs(bots) do
        local cachedBot = qCache[b.short]
        local hasRealProgress = cachedBot and (
            cachedBot.missing
            or cachedBot.isQuestDone
            or (cachedBot.steps and #cachedBot.steps > 0)
            or (cachedBot.text and cachedBot.text ~= "")
        )
        if not hasRealProgress then
            local bList = BotFullQuestLists[b.short]
            if bList and next(bList) ~= nil then
                local matchedStatus = nil
                for enLower, data in pairs(bList) do
                    local resolved = ResolveBestQuestID(enLower, myQuestsByID, data.status == "done")
                    if resolved == questID then
                        if data.status ~= "done" then
                            matchedStatus = "progress"
                            break
                        end
                        matchedStatus = "done"
                    end
                end

                if not matchedStatus then
                    qCache[b.short] = {
                        text = L.FALLBACK_NOT_ON_QUEST or "Not on quest",
                        isDone = false,
                        isQuestDone = false,
                        missing = true
                    }
                    cacheUpdatedLocally = true
                elseif matchedStatus == "done" or isDelivery then
                    qCache[b.short] = {
                        text = (matchedStatus == "done") and (L.FALLBACK_TURN_IN or "Ready for turn-in") or (L.FALLBACK_IN_PROGRESS or "In progress"),
                        isDone = (matchedStatus == "done"),
                        isQuestDone = (matchedStatus == "done"),
                        missing = false
                    }
                    cacheUpdatedLocally = true
                else
                    table.insert(botsToAsk, b)
                end
            else
                table.insert(botsToAsk, b)
            end
        end
    end

    if cacheUpdatedLocally and BotQuestSync_UpdateTrackerUI then
        BotQuestSync_UpdateTrackerUI()
    end

    if #botsToAsk == 0 then
        return
    end

    LastQueryTime[questID] = now

    local cmd = "q " .. questLink

    for _, b in ipairs(botsToAsk) do
        local botShort = b.short
        local botFull = b.full
        ExpectInReply[botShort] = { questID = questID, expire = now + 30 }
        BotQuestSync_EnqueueWhisper({
            priority = "high",
            botShort = botShort,
            botFull = botFull,
            cmd = cmd,
            validate = function()
                if isScanning or not IsInGroup() then return false end
                if QuestProgressCache[questID] and QuestProgressCache[questID][botShort] then
                    return false
                end
                return true
            end,
            onBeforeSend = function(sendNow)
                ExpectInReply[botShort] = { questID = questID, expire = sendNow + 25 }
            end
        })
    end
end

local ScanSessionID = 0
local function RequestAllBotQuests()
    EnsureQuestDictionary()
    local bots = GetGroupBots()
    if #bots == 0 then return end
    local now = GetTime()

    BotQuestSync_ClearLowWhisperQueue()
    for i = #WhisperQueueHigh, 1, -1 do
        local item = WhisperQueueHigh[i]
        if item and item.cmd and (item.cmd == "quests" or item.cmd:match("^q%s+")) then
            table.remove(WhisperQueueHigh, i)
        end
    end

    ScanSessionID = ScanSessionID + 1
    local currentSession = ScanSessionID

    wipe(PendingFullQuestLists)
    for _, b in ipairs(bots) do
        PendingFullQuestLists[b.short] = {}
        ExpectFullScanFrom[b.short] = { expire = now + 25, session = currentSession }
    end

    for _, b in ipairs(bots) do
        local botShort = b.short
        local botFull = b.full
        BotQuestSync_EnqueueWhisper({
            priority = "high",
            botShort = botShort,
            botFull = botFull,
            cmd = "quests",
            validate = function()
                return IsInGroup() and ScanSessionID == currentSession
            end,
            onBeforeSend = function(sendNow)
                ExpectFullScanFrom[botShort] = { expire = sendNow + 15, session = currentSession }
            end
        })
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
    if ShareQuestWithGroup(questID, logIndex) then
        LastShareTime[questID] = now
    else
        UnshareableQuests[questID] = true
    end
end

local function GetQuestCandidateScore(qID, myQuestsByID, preferNoObjectives, currentAreaID)
    if myQuestsByID[qID] then
        return 1000
    end

    local score = 0
    local mapEntry = (type(BotQuestSync_MapDB) == "table") and BotQuestSync_MapDB[qID] or nil

    -- 1. Проверяем наличие/отсутствие целей по базе карты (мгновенно, без вызова API сервера)
    local hasObj = nil
    if mapEntry then
        if mapEntry.objs and next(mapEntry.objs) then
            hasObj = true
        elseif mapEntry.e and next(mapEntry.e) then
            hasObj = false
        end
    end

    if preferNoObjectives ~= nil and hasObj ~= nil then
        if (not hasObj) == preferNoObjectives then
            score = score + 80
        else
            score = score - 40
        end
    end

    -- 2. Приоритет квесту в текущей зоне игрока
    if currentAreaID and mapEntry then
        for _, tbl in pairs(mapEntry) do
            if type(tbl) == "table" and tbl[currentAreaID] then
                score = score + 120
                break
            end
        end
    end

    if QuestIDToLocalTitle[qID] then
        score = score + 10
    end

    return score
end

function ResolveBestQuestID(enLower, myQuestsByID, preferNoObjectives, currentAreaID)
    local idList = EnTitleToQuestIDs[enLower]
    if not idList or #idList == 0 then return nil end
    if #idList == 1 then
        RequestQuestLocalizationFromServer(idList[1])
        return idList[1]
    end

    local bestID = idList[1]
    local bestScore = -999999
    for _, cid in ipairs(idList) do
        local sc = GetQuestCandidateScore(cid, myQuestsByID, preferNoObjectives, currentAreaID)
        if sc > bestScore then
            bestScore = sc
            bestID = cid
        end
    end

    RequestQuestLocalizationFromServer(bestID)
    return bestID
end

local function RebuildMismatches()
    EnsureQuestDictionary()
    wipe(MismatchedList)
    wipe(AllMismatchedQuests)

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

    local myName = ExtractShortCharName(UnitName("player"))
    local myQuests = GetMyQuestList()
    local totalGroupSize = totalBots + 1

    local myQuestsByID = {}
    for _, q in ipairs(myQuests) do
        myQuestsByID[q.questID] = q
        PreloadQuestRewardItems(q.questID)
    end

    local questMap = {}
    local matchedPlayerIDs = {}

    local currentAreaID = nil
    if C_Map and C_Map.GetBestMapForUnit and BotQuestSync_ResolveAreaFromMap then
        currentAreaID = BotQuestSync_ResolveAreaFromMap(C_Map.GetBestMapForUnit("player"))
    end

    for _, b in ipairs(bots) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower, data in pairs(bList) do
                local preferNoObj = (data.status == "done")
                local qID = ResolveBestQuestID(enLower, myQuestsByID, preferNoObj, currentAreaID)
                local uniqueKey = qID and ("id:" .. qID) or ("en:" .. enLower)

                if not questMap[uniqueKey] then
                    local localTitle = GetLocalTitleByQuestID(qID, data.title)
                    local link = SafeGetQuestLink(qID, localTitle)
                    questMap[uniqueKey] = {
                        displayTitle = localTitle,
                        link = link,
                        questID = qID or 99999,
                        enLower = enLower,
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
                local isBotDone = (data.status == "done")
                if progCache and not progCache.missing then
                    if progCache.isQuestDone then
                        isBotDone = true
                    elseif progCache.steps and #progCache.steps > 0 then
                        isBotDone = false
                    end
                end
                questMap[uniqueKey].memberStates[b.short] = isBotDone and "done" or "progress"
            end
        end
    end

    for qID, myQ in pairs(myQuestsByID) do
        if not matchedPlayerIDs[qID] then
            local uniqueKey = "id:" .. qID
            if not questMap[uniqueKey] then
                questMap[uniqueKey] = {
                    displayTitle = myQ.title,
                    link = SafeGetQuestLink(qID, myQ.title),
                    questID = qID,
                    enLower = RuQuestIDToEnTitle[qID],
                    memberStates = { [myName] = myQ.isComplete and "done" or "progress" },
                    isKnownID = true
                }
            end
        end
    end

  for uniqueKey, info in pairs(questMap) do
      info.uniqueKey = uniqueKey
      local totalHolders = 0
      local allHoldersDone = true
      local sigParts = {}
      for memberName, st in pairs(info.memberStates) do
          totalHolders = totalHolders + 1
          if st ~= "done" then
              allHoldersDone = false
          end
          table.insert(sigParts, memberName .. ":" .. tostring(st))
      end

      if totalHolders > 0 and totalHolders < totalGroupSize then
          table.sort(sigParts)
          local stateSig = table.concat(sigParts, "|")
          info.stateSig = stateSig
          info.allHoldersDone = allHoldersDone

          local hiddenSig = HiddenMismatchedQuests[uniqueKey]
          if hiddenSig and hiddenSig == stateSig then
              info.isTracked = false
          else
              HiddenMismatchedQuests[uniqueKey] = nil
              info.isTracked = true
              table.insert(MismatchedList, info)
          end
          table.insert(AllMismatchedQuests, info)
      else
          HiddenMismatchedQuests[uniqueKey] = nil
      end
  end

    table.sort(AllMismatchedQuests, function(a, b) return a.displayTitle < b.displayTitle end)
    table.sort(MismatchedList, function(a, b) return a.displayTitle < b.displayTitle end)
    BotQuestSync_AllMismatchedQuests = AllMismatchedQuests

    if BotQuestSyncDB and type(BotQuestSyncDB.rewardChoices) == "table" and not isScanning then
        local activeHoldersByQID = {}
        for _, mInfo in ipairs(AllMismatchedQuests) do
            if mInfo.questID and mInfo.questID < 99999 and mInfo.memberStates then
                activeHoldersByQID[mInfo.questID] = mInfo.memberStates
            end
        end
        for _, b in ipairs(bots) do
            local bList = BotFullQuestLists[b.short]
            if bList then
                for enLower, data in pairs(bList) do
                    local qID = ResolveBestQuestID(enLower, myQuestsByID, data.status == "done", currentAreaID)
                    if qID and qID < 99999 then
                        activeHoldersByQID[qID] = activeHoldersByQID[qID] or {}
                        activeHoldersByQID[qID][b.short] = data.status
                    end
                end
            end
        end

        for qID, botPrefs in pairs(BotQuestSyncDB.rewardChoices) do
            if type(qID) == "number" and type(botPrefs) == "table" then
                local holders = activeHoldersByQID[qID]
                for _, b in ipairs(bots) do
                    if botPrefs[b.short] ~= nil and (not holders or not holders[b.short]) then
                        BQS_DebugLog(string.format("Удалена старая награда (квест #%d не активен у %s)", qID, b.short))
                        botPrefs[b.short] = nil
                    end
                end
                if next(botPrefs) == nil then
                    BotQuestSyncDB.rewardChoices[qID] = nil
                end
            end
        end
    end

    if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
end

---------------------------------------БЛОК-3---------------------------------------

local ALSO_PREFIXES = { "также", "also", "auch", "aussi", "también", "tambien", "também", "tambem", "również", "anche" }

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
    if not extracted then
        local koFound = result:match("%(([^%)]+)도 같아요%)")
        if koFound then
            extracted = koFound
            result = result:gsub("%s*%([^%)]+도 같아요%)", "")
        end
    end
    if not extracted then
        local zhFound = result:match("（([^）]+)也是）")
        if zhFound then
            extracted = zhFound
            result = result:gsub("%s*（[^）]+也是）", "")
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

local function IsInventoryOrForeignMessage(rawMsg, plainMsg)
    if rawMsg:find("|Hspell:") or rawMsg:find("|Htalent:") or rawMsg:find("|Henchant:") then
        return true
    end
    if plainMsg:match(":%s*%d+%s*%([^:%)]+:%s*%d+,%s*%d+[gsc]") or plainMsg:find("%]x%d+") then
        return true
    end
    return false
end

local function FindQuestIDByRewardItems(itemIDs)
    if type(BotQuestSync_QuestChoices) ~= "table" or #itemIDs < 2 then return nil end
    local offeredSet = {}
    for _, id in ipairs(itemIDs) do offeredSet[id] = true end

    local bestQID = nil
    local bestScore = 0
    for qID, choices in pairs(BotQuestSync_QuestChoices) do
        if #choices == #itemIDs then
            local matches = 0
            for _, cID in ipairs(choices) do
                if offeredSet[cID] then matches = matches + 1 end
            end
            if matches == #itemIDs and matches > bestScore then
                bestScore = matches
                bestQID = qID
            end
        end
    end
    return bestQID
end

local function ResolveRewardItemIDByName(itemName, questID)
    if not itemName or itemName == "" then return nil end
    local cleanName = itemName:match("^%s*(.-)%s*$")
    if cleanName == "" then return nil end
    local lowerName = BQS_LowerUTF8(cleanName)

    local questChoices = (questID and type(BotQuestSync_QuestChoices) == "table") and BotQuestSync_QuestChoices[questID] or nil
    local choiceSet = nil
    if questChoices then
        choiceSet = {}
        for _, cid in ipairs(questChoices) do
            choiceSet[cid] = true
        end
    end

    if type(BotQuestSync_RewardNameToID) == "table" then
        local dbVal = BotQuestSync_RewardNameToID[lowerName]
        if type(dbVal) == "number" then
            return dbVal
        elseif type(dbVal) == "table" then
            if choiceSet then
                for _, cid in ipairs(dbVal) do
                    if choiceSet[cid] then return cid end
                end
            end
            return dbVal[1]
        end
    end

    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if getInfo then
        local _, link = getInfo(cleanName)
        if link then
            local id = tonumber(link:match("|Hitem:(%d+)"))
            if id and id > 0 then return id end
        end
    end

    if questChoices and getInfo then
        for _, cid in ipairs(questChoices) do
            local iName = getInfo(cid)
            if iName and iName:lower() == lowerName then
                return cid
            end
        end
    end

    return nil
end

local function ExtractPlainRewardIDsFromBody(body, questID)
    local ids = {}
    local afterQuest = body:match("%[[^%]]+%]%s*:%s*(.+)$")
    if not afterQuest then return ids end

    for itemBracket in afterQuest:gmatch("%[([^%]]+)%]") do
        local itemID = ResolveRewardItemIDByName(itemBracket, questID)
        if itemID then
            table.insert(ids, itemID)
            if C_Item and C_Item.RequestLoadItemDataByID then
                C_Item.RequestLoadItemDataByID(itemID)
            end
        end
    end
    return ids
end

local function PickBestRewardLink(cleanSender, questID, offeredLinks, offeredIDs)
    local pref = questID and GetBotRewardPref(questID, cleanSender)
    local defaultMode = GetSetting("rewardDefaultMode")
    local effectiveMode = pref or defaultMode

    if effectiveMode == "ask" then
        return nil
    end

    if effectiveMode == "bot" then
        return nil
    end

    if type(pref) == "number" then
        for idx, id in ipairs(offeredIDs) do
            if id == pref then
                return offeredLinks[idx]
            end
        end
    end

    if effectiveMode == "expensive" then
        local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local bestLink = nil
        local bestPrice = -1
        for idx, id in ipairs(offeredIDs) do
            local sellPrice = 0
            if getInfo then
                local _, _, _, _, _, _, _, _, _, _, price = getInfo(id)
                sellPrice = price or 0
            end
            if sellPrice > bestPrice then
                bestPrice = sellPrice
                bestLink = offeredLinks[idx]
            end
        end
        return bestLink or offeredLinks[1]
    end

    return nil
end

local REWARD_PROMPT_PATTERNS = {
    "which reward", "rewards to choose", "whisper me \"r\"", "whisper \"r\"",
    "какую награду", "награды на выбор", "шепни мне \"r\"", "шепни \"r\"",
    "welche belohnung", "belohnungen zur auswahl", "flüstere mir \"r\"", "flüstere \"r\"",
    "quelle récompense", "récompenses au choix", "chuchote-moi \"r\"", "chuchote \"r\"",
    "qué recompensa", "recompensas a elegir", "recompensas para elegir", "susúrrame \"r\"", "susurra \"r\"",
    "qual recompensa", "recompensas para escolher", "sussurre-me \"r\"", "sussurre \"r\"",
    "어떤 보상을", "선택할 보상", "귓속말로 \"r\"",
    "我该选哪个奖励", "我該選哪個獎勵", "可选择的奖励", "可選擇的獎勵", "密语我\"r\"", "密語我\"r\"", "密我\"r\"",
    "jaką nagrodę", "quale ricompensa"
}

local function IsRewardPromptMessage(plainLower)
    for _, pat in ipairs(REWARD_PROMPT_PATTERNS) do
        if plainLower:find(pat, 1, true) then
            return true
        end
    end
    return false
end

local PendingRewardCommands = {}

local function TryFlushPendingRewardCommands(loadedItemID)
    for idx = #PendingRewardCommands, 1, -1 do
        local task = PendingRewardCommands[idx]
        if not IsInGroup() or (GetTime() - task.createdAt) > 15 then
            table.remove(PendingRewardCommands, idx)
        else
            local allReady = true
            local freshLinks = {}
            for _, id in ipairs(task.offeredIDs) do
                local _, link = C_Item.GetItemInfo(id)
                if not link then
                    allReady = false
                    C_Item.RequestLoadItemDataByID(id)
                else
                    table.insert(freshLinks, link)
                end
            end

            if allReady then
                table.remove(PendingRewardCommands, idx)
                local isOnline = false
                for _, b in ipairs(GetGroupBots()) do
                    if b.short == task.botShort then
                        isOnline = true
                        break
                    end
                end
                if isOnline then
                    local chosenLink = PickBestRewardLink(task.botShort, task.questID, freshLinks, task.offeredIDs)
                    if chosenLink and chosenLink ~= "" then
                        local cmd = "r " .. chosenLink
                        local botShort = task.botShort
                        BotQuestSync_EnqueueWhisper({
                            priority = "high",
                            botShort = botShort,
                            botFull = task.targetFull,
                            cmd = cmd,
                            onBeforeSend = function(sendNow)
                                HideBotReplyUntil[botShort] = sendNow + 3.0
                            end
                        })
                    end
                end
            end
        end
    end
end

local ItemRewardLoaderFrame = CreateFrame("Frame")
ItemRewardLoaderFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ItemRewardLoaderFrame:SetScript("OnEvent", function(_, _, itemID, success)
    if success and itemID and #PendingRewardCommands > 0 then
        TryFlushPendingRewardCommands(itemID)
    end
end)

local PreloadedRewardQuests = {}
PreloadQuestRewardItems = function(questID)
    if not questID or questID >= 99999 or PreloadedRewardQuests[questID] then return end
    if type(BotQuestSync_QuestChoices) ~= "table" or not BotQuestSync_QuestChoices[questID] then return end
    PreloadedRewardQuests[questID] = true

    if C_Item and C_Item.RequestLoadItemDataByID then
        for _, itemID in ipairs(BotQuestSync_QuestChoices[questID]) do
            C_Item.RequestLoadItemDataByID(itemID)
        end
    end
end

local function SendRewardCommandWhenItemReady(botShort, targetFull, questID, offeredIDs)
    if not IsInGroup() then return end

    for _, existing in ipairs(PendingRewardCommands) do
        if existing.botShort == botShort and existing.questID == questID then
            return
        end
    end

    table.insert(PendingRewardCommands, {
        botShort = botShort,
        targetFull = targetFull,
        questID = questID,
        offeredIDs = offeredIDs,
        createdAt = GetTime()
    })

    for _, id in ipairs(offeredIDs) do
        C_Item.RequestLoadItemDataByID(id)
    end
    TryFlushPendingRewardCommands(nil)
end

local function BotHasActiveQuestID(botShort, questID)
    if not botShort or not questID or questID >= 99999 then return false end
    local bList = BotFullQuestLists[botShort]
    if not bList or next(bList) == nil then
        return nil -- список квестов бота ещё не загружен
    end
    local myQuestsByID = {}
    for _, q in ipairs(GetMyQuestList()) do myQuestsByID[q.questID] = true end
    for enLower, data in pairs(bList) do
        local resolved = ResolveBestQuestID(enLower, myQuestsByID, data.status == "done")
        if resolved == questID then
            return true
        end
    end
    return false
end

function BotQuestSync_SendPreselectedRewardForBot(questID, botShort, delaySec)
    if not IsInGroup() or not questID or not botShort then return end
    if type(BotQuestSync_QuestChoices) ~= "table" or not BotQuestSync_QuestChoices[questID] then return end

    local hasQuest = BotHasActiveQuestID(botShort, questID)
    if hasQuest == false then
        if BotQuestSyncDB and BotQuestSyncDB.rewardChoices and BotQuestSyncDB.rewardChoices[questID] then
            BotQuestSyncDB.rewardChoices[questID][botShort] = nil
            if next(BotQuestSyncDB.rewardChoices[questID]) == nil then
                BotQuestSyncDB.rewardChoices[questID] = nil
            end
        end
        return
    end

    local pref = GetBotRewardPref(questID, botShort)
    local effMode = pref or GetSetting("rewardDefaultMode")
    if not effMode or effMode == "ask" then return end

    local targetFull = nil
    for _, b in ipairs(GetGroupBots()) do
        if b.short == botShort then
            targetFull = b.full
            break
        end
    end
    if not targetFull then return end

    local offeredIDs = BotQuestSync_QuestChoices[questID]
    if #offeredIDs < 2 then return end

    C_Timer.After(delaySec or 0.1, function()
        if not IsInGroup() then return end
        SendRewardCommandWhenItemReady(botShort, targetFull, questID, offeredIDs)
    end)
end

function BotQuestSync_SyncAllPreselectedRewards()
    if not IsInGroup() or not BotQuestSyncDB or type(BotQuestSyncDB.rewardChoices) ~= "table" then return end
    local bots = GetGroupBots()
    if #bots == 0 then return end

    for qID, botPrefs in pairs(BotQuestSyncDB.rewardChoices) do
        if type(qID) == "number" and type(botPrefs) == "table" then
            for _, b in ipairs(bots) do
                if botPrefs[b.short] ~= nil and botPrefs[b.short] ~= "ask" then
                    BotQuestSync_SendPreselectedRewardForBot(qID, b.short, 0.05)
                end
            end
            if next(botPrefs) == nil then
                BotQuestSyncDB.rewardChoices[qID] = nil
            end
        end
    end
end

local function ResolveQuestIDFromRewardBracket(rawTitle)
    if not rawTitle or rawTitle == "" then return nil end
    local key = rawTitle:lower():match("^%s*(.-)%s*$")
    if key == "" then return nil end

    local resolved = ResolveBestQuestID and ResolveBestQuestID(key, {})
    if resolved then
        return resolved
    end
    if EnTitleToQuestIDs[key] and EnTitleToQuestIDs[key][1] then
        return EnTitleToQuestIDs[key][1]
    end
    for qID, locTitle in pairs(QuestIDToLocalTitle) do
        if type(locTitle) == "string" and locTitle:lower() == key then
            return qID
        end
    end
    return nil
end

local function TryAutoSelectBotReward(cleanSender, fullSender, rawMsg)
    local plain = StripColors(rawMsg)
    local plainLower = BQS_LowerUTF8(plain)

    local hasItemLinks = rawMsg:find("|Hitem:", 1, true) ~= nil
    if not hasItemLinks and not IsRewardPromptMessage(plainLower) then
        return false
    end

    if IsInventoryOrForeignMessage(rawMsg, plain) then
        return false
    end

    local body = StripAlsoSuffix(plain):gsub("：", ":")
    local qTitleInMsg = body:match("%[([^%]]+)%]")
    local questID = ResolveQuestIDFromRewardBracket(qTitleInMsg)

    local targets = ExtractTargetBots(cleanSender, plain)
    local botFullByShort = { [cleanSender] = fullSender }
    for _, b in ipairs(GetGroupBots()) do
        botFullByShort[b.short] = b.full
    end

    local offeredIDs = {}
    if hasItemLinks then
        for fullMatch in rawMsg:gmatch("(|c%x+|Hitem:[^|]+|h%[[^%]]+%]|h|r)") do
            local itemID = tonumber(fullMatch:match("|Hitem:(%d+)"))
            if itemID then table.insert(offeredIDs, itemID) end
        end
        if #offeredIDs == 0 then
            for bareMatch in rawMsg:gmatch("(|Hitem:[^|]+|h%[[^%]]+%]|h)") do
                local itemID = tonumber(bareMatch:match("|Hitem:(%d+)"))
                if itemID then table.insert(offeredIDs, itemID) end
            end
        end
        if not questID and #offeredIDs >= 2 then
            questID = FindQuestIDByRewardItems(offeredIDs)
        end
    else
        offeredIDs = ExtractPlainRewardIDsFromBody(body, questID)
        if not questID and #offeredIDs >= 2 then
            questID = FindQuestIDByRewardItems(offeredIDs)
        end
        if #offeredIDs < 2 and questID and type(BotQuestSync_QuestChoices) == "table" and BotQuestSync_QuestChoices[questID] then
            offeredIDs = {}
            for _, id in ipairs(BotQuestSync_QuestChoices[questID]) do
                table.insert(offeredIDs, id)
                if C_Item and C_Item.RequestLoadItemDataByID then
                    C_Item.RequestLoadItemDataByID(id)
                end
            end
        end
    end

    if #offeredIDs < 2 then return false end

    local handledAny = false
    for idx, botShort in ipairs(targets) do
        local pref = questID and GetBotRewardPref(questID, botShort)
        local effMode = pref or GetSetting("rewardDefaultMode")
        if effMode and effMode ~= "ask" then
            handledAny = true
            local targetFull = botFullByShort[botShort] or botShort
            C_Timer.After(0.25 + (idx - 1) * 0.20, function()
                SendRewardCommandWhenItemReady(botShort, targetFull, questID, offeredIDs)
            end)
        end
    end

    return handledAny
end

local TriggerBackgroundScanDebounced

local REWARD_CONFIRM_PATTERNS = {
    "when i turn that quest in", "when i turn in this quest", "will take the reward",
    "когда сдам это задание, возьму награду",
    "wenn ich diese quest abgebe",
    "quand je rendrai cette quête",
    "cuando entregue esa misión", "cuando entregue esta misión",
    "quando entregar essa missão", "quando entregar esta missão",
    "퀘스트 완료할 때", "보상을 받을게요",
    "交任务时会选择", "交任務時會選擇",
    "gdy oddam to zadanie",
    "quando consegnerò questa missione"
}

local function IsRewardConfirmMessage(plainLower)
    for _, pat in ipairs(REWARD_CONFIRM_PATTERNS) do
        if plainLower:find(pat, 1, true) then
            return true
        end
    end
    return false
end

local BOT_QUEST_TURNIN_PATTERNS = {
    "turned in ", "quest turned in",
    "задание сдано", "сдал задание", "сдала задание",
    "abgegeben.", "quest abgegeben",
    "quête rendue",
    "misión entregada",
    "entreguei ",
    "퀘스트 완료:", "퀘스트를 완료했어요",
    "已交付任务", "已交付任務", "已交任务", "已交任務",
    "zadanie oddane",
    "missione consegnata"
}

local BOT_QUEST_ABANDON_PATTERNS = {
    "dropped ", "quest abandoned", "abandoned quest",
    "отказ от задания", "отказался от задания", "отказалась от задания", "отменил задание", "отменила задание",
    "abgebrochen.", "quest abgebrochen",
    "quête abandonnée",
    "he abandonado ", "abandoné ", "misión abandonada",
    "abandonei ",
    "퀘스트 포기:", "퀘스트를 포기했어요",
    "已放弃任务", "已放棄任務",
    "porzucono zadanie",
    "missione abbandonata"
}

local BOT_QUEST_ACCEPT_PATTERNS = {
    "accepted ", "quest accepted",
    "задание принято", "принял задание", "приняла задание",
    "angenommen.", "quest angenommen",
    "quête acceptée",
    "misión aceptada",
    "aceitei ",
    "퀘스트 수락:", "퀘스트를 수락했어요",
    "已接受任务", "已接受任務",
    "przyjęto zadanie",
    "missione accettata"
}

local EMPTY_QUEST_LOG_PATTERNS = {
    "my quest log is empty",
    "мой журнал заданий пуст",
    "mein questlog ist leer",
    "mon journal de quêtes est vide",
    "mi registro de misiones está vacío",
    "meu registro de missões está vazio",
    "퀘스트 목록이 비어 있어요",
    "我的任务日志是空的",
    "我的任務日誌是空的",
    "mój dziennik zadań jest pusty",
    "il mio registro delle missioni è vuoto",
    "нет заданий",
    "no quests"
}

local function IsEmptyQuestLogMessage(plainLower)
    if not plainLower then return false end
    for _, pat in ipairs(EMPTY_QUEST_LOG_PATTERNS) do
        if plainLower:find(pat, 1, true) then
            return true
        end
    end
    return false
end

local function MatchesAnyPattern(plainLower, patterns)
    for _, pat in ipairs(patterns) do
        if plainLower:find(pat, 1, true) then
            return true
        end
    end
    return false
end

local function CleanBracketQuestTitle(rawBracket)
    if not rawBracket then return "" end
    local s = rawBracket:gsub("^%[%d+[+%-]?%]%s*", ""):match("^%s*(.-)%s*$")
    return s
end

local function IncrementBotLootObjectiveProgress(botName, itemName, itemCount)
    if not botName or not itemName or itemName == "" then return end
    local lowerItem = BQS_LowerUTF8(itemName):match("^%s*(.-)%s*$")
    if lowerItem == "" then return end

    local changed = false
    for qID, qCache in pairs(QuestProgressCache) do
        local bData = qCache[botName]
        if bData and not bData.missing and not bData.isQuestDone then
            local matchedIdx = nil
            local curSteps = bData.steps

            if C_QuestLog and C_QuestLog.GetQuestObjectives then
                local objs = C_QuestLog.GetQuestObjectives(qID)
                if type(objs) == "table" then
                    for idx, o in ipairs(objs) do
                        if o.text and BQS_LowerUTF8(o.text):find(lowerItem, 1, true) then
                            matchedIdx = idx
                            break
                        end
                    end
                end
            end

            if not matchedIdx and bData.text and BQS_LowerUTF8(bData.text):find(lowerItem, 1, true) then
                local stepPos = 0
                for part in bData.text:gmatch("[^,]+") do
                    if part:find("%d+%s*/%s*%d+") then
                        stepPos = stepPos + 1
                        if BQS_LowerUTF8(part):find(lowerItem, 1, true) then
                            matchedIdx = stepPos
                            break
                        end
                    end
                end
            end

            if matchedIdx and curSteps and curSteps[matchedIdx] then
                local st = curSteps[matchedIdx]
                local prevCur = tonumber(st.cur) or 0
                local reqNum = tonumber(st.req) or 1
                local nextCur = math.min(reqNum, prevCur + (itemCount or 1))
                if nextCur > prevCur then
                    st.cur = tostring(nextCur)
                    st.isDone = (nextCur >= reqNum and reqNum > 0)
                    bData.cur = curSteps[1].cur
                    bData.req = curSteps[1].req
                    local allDone = true
                    for _, s in ipairs(curSteps) do
                        if not s.isDone then allDone = false break end
                    end
                    bData.isDone = allDone
                    if bData.text then
                        local idxCounter = 0
                        bData.text = bData.text:gsub("(%d+)(%s*/%s*%d+)", function(c, rest)
                            idxCounter = idxCounter + 1
                            if idxCounter == matchedIdx then
                                return tostring(nextCur) .. rest
                            end
                            return c .. rest
                        end)
                    end
                    BQS_DebugLog(string.format("Лут %s: [%s] -> квест #%d (%d/%d)", botName, itemName, qID, nextCur, reqNum))
                    LastQueryTime[qID] = nil
                    changed = true
                end
            end
        end
    end

    if changed then
        RebuildMismatches()
    end
end

local DataCollectorFrame = CreateFrame("Frame")
DataCollectorFrame:RegisterEvent("CHAT_MSG_WHISPER")
DataCollectorFrame:RegisterEvent("CHAT_MSG_PARTY")
DataCollectorFrame:RegisterEvent("CHAT_MSG_PARTY_LEADER")
DataCollectorFrame:RegisterEvent("CHAT_MSG_LOOT")
DataCollectorFrame:SetScript("OnEvent", function(_, event, msg, sender)
    if event == "CHAT_MSG_LOOT" then
        if not IsInGroup() or type(msg) ~= "string" then return end
        local plainLoot = StripColors(msg)
        local itemBracket = plainLoot:match("%[([^%]]+)%]")
        if not itemBracket then return end
        local countStr = plainLoot:match("%]x(%d+)")
        local itemCount = tonumber(countStr) or 1

        for _, b in ipairs(GetGroupBots()) do
            if plainLoot:find(b.short, 1, true) then
                IncrementBotLootObjectiveProgress(b.short, itemBracket, itemCount)
                break
            end
        end
        return
    end

    local cleanSender = CleanName(sender)
    local myShort = CleanName(UnitName("player"))
    if cleanSender == "" or cleanSender == myShort then return end

    -- 1. Механизм наград со своими фильтрами (работает независимо)
    if event == "CHAT_MSG_WHISPER" and TryAutoSelectBotReward(cleanSender, sender, msg) then
        return
    end

    -- 2. Отсекаем любые не-квестовые гиперссылки (вещи из items, спеллы, таланты, чары)
    if msg:find("|H", 1, true) and not msg:find("|Hquest:", 1, true) then
        return
    end

    local plain = StripColors(msg)
    if IsInventoryOrForeignMessage(msg, plain) then return end

    local plainLower = plain:lower()
    local body = StripAlsoSuffix(plain):gsub("：", ":")
    local rawBracket = body:match("%[([^%]]+)%]")
    local questTitleInMsg = rawBracket and CleanBracketQuestTitle(rawBracket) or nil

    local targets = ExtractTargetBots(cleanSender, plain)
    local now = GetTime()

    -- 3. Ответ на точечный запрос прогресса "q <questLink>" (разбирается до общих паттернов)
    local rawEnTitle, progText = body:match("^%[([^%]]+)%]:%s*(.+)$")
    local isQueryReplyFormat = (rawEnTitle ~= nil and progText ~= nil)
    if event == "CHAT_MSG_WHISPER" and isQueryReplyFormat then
        local enTitle = CleanBracketQuestTitle(rawEnTitle)
        if enTitle and enTitle ~= "" then
            local exp = ExpectInReply[cleanSender]
            local activeExp = (exp and now <= exp.expire) and exp or nil
            if not activeExp then
                for _, botName in ipairs(targets) do
                    local tExp = ExpectInReply[botName]
                    if tExp and now <= tExp.expire then
                        activeExp = tExp
                        break
                    end
                end
            end
            if not activeExp then return end

            local key = enTitle:lower()
            local knownIDs = EnTitleToQuestIDs[key]
            local qID = nil

            if knownIDs and #knownIDs > 0 then
                if activeExp.questID then
                    for _, cid in ipairs(knownIDs) do
                        if cid == activeExp.questID then
                            qID = cid
                            break
                        end
                    end
                end
                qID = qID or knownIDs[1]
            else
                qID = activeExp.questID
            end

            if qID then
                local staticEn = BotQuestSync_IDToEn and BotQuestSync_IDToEn[qID]
                if not staticEn or staticEn:lower() == key then
                    AddEnToIDMapping(key, qID)
                    if BotQuestSyncDB then
                        BotQuestSyncDB.idToEn = BotQuestSyncDB.idToEn or {}
                        BotQuestSyncDB.idToEn[qID] = key
                    end
                end

                local formattedText, isDone, isQuestDone, cur, req, steps = ParseProgressNumbers(progText)
                QuestProgressCache[qID] = QuestProgressCache[qID] or {}
                for _, botName in ipairs(targets) do
                    QuestProgressCache[qID][botName] = {
                        text = formattedText,
                        isDone = isDone,
                        isQuestDone = isQuestDone,
                        cur = cur,
                        req = req,
                        steps = steps,
                        missing = false
                    }
                    ExpectInReply[botName] = nil
                    HideBotReplyUntil[botName] = now + 2.5
                end

                for _, botName in ipairs(targets) do
                    if BQS_ClassQuests and BQS_ClassQuests.OnBotConfirmedQuest then
                        BQS_ClassQuests.OnBotConfirmedQuest(botName, qID)
                    end
                end
                ExpectInReply[cleanSender] = nil
                HideBotReplyUntil[cleanSender] = now + 2.5
                RebuildMismatches()
            end
        end
        return
    end

    -- 4. Точечная реакция: бот сдал или отменил конкретное задание
    if not isQueryReplyFormat and questTitleInMsg and questTitleInMsg ~= "" and (MatchesAnyPattern(plainLower, BOT_QUEST_TURNIN_PATTERNS) or MatchesAnyPattern(plainLower, BOT_QUEST_ABANDON_PATTERNS)) then
        local key = questTitleInMsg:lower()
        local myQuestsByID = {}
        for _, q in ipairs(GetMyQuestList()) do myQuestsByID[q.questID] = true end
        local qID = ResolveBestQuestID(key, myQuestsByID)

        local isTurnInMsg = MatchesAnyPattern(plainLower, BOT_QUEST_TURNIN_PATTERNS)
        for _, botName in ipairs(targets) do
            if isTurnInMsg and qID and BQS_ClassQuests and BQS_ClassQuests.RecordBotCompletedQuest then
                BQS_ClassQuests.RecordBotCompletedQuest(botName, qID)
            end
            if BotFullQuestLists[botName] then
                BotFullQuestLists[botName][key] = nil
            end
            if qID and QuestProgressCache[qID] then
                QuestProgressCache[qID][botName] = nil
            end
            if qID and BotQuestSyncDB and BotQuestSyncDB.rewardChoices and BotQuestSyncDB.rewardChoices[qID] then
                BotQuestSyncDB.rewardChoices[qID][botName] = nil
                if next(BotQuestSyncDB.rewardChoices[qID]) == nil then
                    BotQuestSyncDB.rewardChoices[qID] = nil
                end
            end
        end
        if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
        if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
        if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
        RebuildMismatches()
        return
    end

    -- 5. Точечная реакция: бот принял задание
    if not isQueryReplyFormat and MatchesAnyPattern(plainLower, BOT_QUEST_ACCEPT_PATTERNS) then
        if questTitleInMsg and questTitleInMsg ~= "" then
            local key = questTitleInMsg:lower()
            local myQuestsByID = {}
            for _, q in ipairs(GetMyQuestList()) do myQuestsByID[q.questID] = true end
            local qID = ResolveBestQuestID(key, myQuestsByID)
            for _, botName in ipairs(targets) do
                BotFullQuestLists[botName] = BotFullQuestLists[botName] or {}
                BotFullQuestLists[botName][key] = { title = questTitleInMsg, status = "progress" }
                if qID and QuestProgressCache[qID] and QuestProgressCache[qID][botName] and QuestProgressCache[qID][botName].missing then
                    QuestProgressCache[qID][botName] = nil
                end
            end
            if qID then LastQueryTime[qID] = nil end
            RebuildMismatches()
        else
            for _, botName in ipairs(targets) do
                for _, qCache in pairs(QuestProgressCache) do
                    if qCache[botName] and qCache[botName].missing then
                        qCache[botName] = nil
                    end
                end
            end
            wipe(LastQueryTime)
            if TriggerBackgroundScanDebounced then
                TriggerBackgroundScanDebounced(1.0)
            end
        end
        return
    end

    -- 6. Точечная реакция: бот выполнил цели задания (только без незавершённых счётчиков cur < req)
    local hasIncompleteCounter = false
    for cStr, rStr in plain:gmatch("(%d+)%s*/%s*(%d+)") do
        local cNum, rNum = tonumber(cStr), tonumber(rStr)
        if cNum and rNum and rNum > 0 and cNum < rNum then
            hasIncompleteCounter = true
            break
        end
    end
    -- BQS_AUDIT_FIX_1_CLEANUP
    if not isScanning and not isQueryReplyFormat and not hasIncompleteCounter and questTitleInMsg and questTitleInMsg ~= "" and (plainLower:find("задание выполнено", 1, true) or IsDoneKeyword(plainLower)) then
        local key = questTitleInMsg:lower()
        local myQuestsByID = {}
        for _, q in ipairs(GetMyQuestList()) do myQuestsByID[q.questID] = true end
        local qID = ResolveBestQuestID(key, myQuestsByID)

        for _, botName in ipairs(targets) do
            BotFullQuestLists[botName] = BotFullQuestLists[botName] or {}
            BotFullQuestLists[botName][key] = { title = questTitleInMsg, status = "done" }
            if qID then
                QuestProgressCache[qID] = QuestProgressCache[qID] or {}
                QuestProgressCache[qID][botName] = {
                    text = L.FALLBACK_TURN_IN or "Ready for turn-in",
                    isDone = true,
                    isQuestDone = true,
                    missing = false
                }
            end
        end
        RebuildMismatches()
        return
    end

    if event ~= "CHAT_MSG_WHISPER" then return end

    local exp = ExpectInReply[cleanSender]
    if not isScanning and exp and now <= exp.expire and not body:find("%[") then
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
            HideBotReplyUntil[botName] = now + 2.5
        end
        ExpectInReply[cleanSender] = nil
        HideBotReplyUntil[cleanSender] = now + 2.5
    end
end)

local function IsGroupBotShort(shortName)
    if not shortName or shortName == "" then return false end
    for _, b in ipairs(GetGroupBots()) do
        if b.short == shortName then
            return true
        end
    end
    return false
end

local function IsCalibrateMessage(msg)
    return type(msg) == "string" and msg:find("[BQS_CALIBRATE_", 1, true) ~= nil
end

local function WhisperInFilter(self, event, msg, sender)
    if IsCalibrateMessage(msg) then
        return true
    end
    if GetSetting("debugMode") then return false end

    local cleanSender = CleanName(sender)
    local myShort = CleanName(UnitName("player"))
    if cleanSender == "" or cleanSender == myShort then return false end

    local plain = StripColors(msg)

    if IsInventoryOrForeignMessage(msg, plain) then
        return false
    end

    local plainLower = BQS_LowerUTF8(plain)

    if IsRewardConfirmMessage(plainLower) then
        return true
    end

    if IsRewardPromptMessage(plainLower) then
        local qTitle = StripAlsoSuffix(plain):match("%[([^%]]+)%]")
        local qID = ResolveQuestIDFromRewardBracket(qTitle)
        for _, botName in ipairs(ExtractTargetBots(cleanSender, plain)) do
            local pref = qID and GetBotRewardPref(qID, botName)
            local effMode = pref or GetSetting("rewardDefaultMode")
            if effMode and effMode ~= "ask" then
                return true
            end
        end
    end

    local now = GetTime()
    local pauseExtra = math.max(0, WhisperQueuePausedUntil - now)
    local targets = ExtractTargetBots(cleanSender, plain)
    table.insert(targets, cleanSender)

    local isQuestsFormat = IsEmptyQuestLogMessage(plainLower)
        or (plain:find("%[[^%]]+%]") and not plain:match("^%[[^%]]+%]:"))

    if isQuestsFormat and (isScanning or (GetTime() - LastWhisperSentTime) < 12.0) and IsGroupBotShort(cleanSender) then
        for _, botName in ipairs(targets) do
            if ExpectFullScanFrom[botName] then
                ExpectFullScanFrom[botName].expire = now + 5.0
            end
        end
        return true
    end

    for _, botName in ipairs(targets) do
        local fullScan = ExpectFullScanFrom[botName]
        if fullScan and now <= (fullScan.expire + pauseExtra) and isQuestsFormat then
            fullScan.expire = now + 5.0
            return true
        end

        local exp = ExpectInReply[botName]
        local hideUntil = HideBotReplyUntil[botName]
        if (exp and now <= (exp.expire + pauseExtra)) or (hideUntil and now <= hideUntil) then
            if plain:match("^%[[^%]]+%]:") or not plain:find("%[") then
                HideBotReplyUntil[botName] = math.max(hideUntil or 0, now + 3.0)
                return true
            end
        end
    end

    -- BQS_WHISPER_ALSO_FILTER_V1
    if IsGroupBotShort(cleanSender) and (now - LastWhisperSentTime) < 45.0 then
        local stripped = StripAlsoSuffix(plain):gsub("：", ":")
        local qTitle, qProg = stripped:match("^%[([^%]]+)%]:%s*(.-)%s*$")
        if qTitle and qProg and (qProg == "-" or qProg == "" or qProg:find("%d+%s*/%s*%d+") or IsDoneKeyword(BQS_LowerUTF8(qProg))) then
            return true
        end
    end

    return false
end

local function WhisperOutFilter(self, event, msg, target)
    if IsCalibrateMessage(msg) then
        if ExpectOutWhisper[msg] and ExpectOutWhisper[msg] > 0 then
            ExpectOutWhisper[msg] = ExpectOutWhisper[msg] - 1
        end
        return true
    end
    if GetSetting("debugMode") then return false end

    local shortTarget = CleanName(target)
    local now = GetTime()

    if ExpectOutWhisper[msg] and ExpectOutWhisper[msg] > 0 then
        ExpectOutWhisper[msg] = ExpectOutWhisper[msg] - 1
        return true
    end

    if shortTarget ~= "" then
        local tag = GetWhisperCmdTag(msg)
        if tag ~= "other" then
            local key = shortTarget .. "\001" .. tag
            local entry = PendingOutWhisperCounts[key]
            if entry and entry.count > 0 and now <= entry.expire then
                entry.count = entry.count - 1
                if entry.count <= 0 then
                    PendingOutWhisperCounts[key] = nil
                end
                return true
            end
        end

        if AutoOutWhisperUntil[shortTarget] and now <= AutoOutWhisperUntil[shortTarget] then
            if msg:find("|Hquest:", 1, true) or msg:find("|Hitem:", 1, true) then
                return true
            end
        end
    end

    return false
end

local ShareErrorPatterns = {}
local ThrottleErrorPatterns = {
    "снова говорить через",
    "speak again in",
    "erneut sprechen in",
    "ponownie mówić za",
    "parler à nouveau dans",
    "volver a hablar en",
    "parlare di nuovo tra",
    "falar novamente em",
    "초 후에 다시 말할 수 있습니다",
    "秒后才能再次发言",
    "秒後才能再次發言",
}
local function BuildSystemErrorPatterns()
    for gName, val in pairs(_G) do
        if type(gName) == "string" and type(val) == "string" and val ~= "" then
            if gName:find("^ERR_QUEST_PUSH_") or gName:find("^ERR_QUEST_ALREADY_") or gName:find("^ERR_QUEST_FAILED_") then
                local cleanPat = val:gsub("%%[0-9%$]*[sd]", ""):match("^%s*(.-)%s*$")
                if #cleanPat >= 5 then
                    table.insert(ShareErrorPatterns, cleanPat)
                end
            elseif gName:find("CHAT_THROTTLED") or gName:find("CHAT_MUTED") then
                local cleanPat = val:gsub("%%[0-9%$]*[sd]", ""):match("^%s*(.-)%s*$")
                if #cleanPat >= 5 then
                    table.insert(ThrottleErrorPatterns, cleanPat)
                end
            end
        end
    end
end
BuildSystemErrorPatterns()

local ScheduleScanFinish

local function HandleChatThrottleDetected(msg)
    local waitSec = tonumber(msg:match("(%d+)")) or 10
    waitSec = math.max(2.0, math.min(60.0, waitSec + 0.5))

    if CalibrationState.active then
        local safeLow = math.min(0.95, (CalibrationState.lastGoodLow or 0.80) + 0.15)
        FinishQueueCalibration(safeLow, true)
        return true
    end

    local hasActiveWork = isScanning or (#WhisperQueueHigh > 0) or (#WhisperQueueLow > 0) or ((GetTime() - LastWhisperSentTime) < 2.0)
    if hasActiveWork then
        BotQuestSync_PauseWhisperQueue(waitSec, true)
        if isScanning then
            ScheduleScanFinish(waitSec + 2.0)
        end
        return true
    end
    return false
end

local function IsThrottleMessage(msg)
    if type(msg) ~= "string" then return false end
    local lowerMsg = BQS_LowerUTF8(msg)
    for _, pat in ipairs(ThrottleErrorPatterns) do
        if lowerMsg:find(BQS_LowerUTF8(pat), 1, true) then
            return true
        end
    end
    return false
end

local function SystemSpamFilter(self, event, msg)
    if type(msg) ~= "string" then return false end

    if IsThrottleMessage(msg) then
        if HandleChatThrottleDetected(msg) then
            return not GetSetting("debugMode")
        end
    end

    if GetTime() <= SuppressShareMsgUntil then
        for _, pat in ipairs(ShareErrorPatterns) do
            if msg:find(pat, 1, true) then
                if LastTriedShareQuestID then
                    UnshareableQuests[LastTriedShareQuestID] = true
                end
                return not GetSetting("debugMode")
            end
        end
    end
    return false
end

local UIErrorThrottleFrame = CreateFrame("Frame")
UIErrorThrottleFrame:RegisterEvent("UI_ERROR_MESSAGE")
UIErrorThrottleFrame:SetScript("OnEvent", function(_, _, _, msg)
    if IsThrottleMessage(msg) then
        HandleChatThrottleDetected(msg)
    end
end)

ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER", WhisperInFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER_INFORM", WhisperOutFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", SystemSpamFilter)

local DEFAULT_CHECK_TAG = "|A:Tracker-Check:16:16:0:0|a "
local DEFAULT_DOT_TAG   = "|cff8c8c8c•|r "

local BQS_TT = {
    TEX_CHECK = 628564,
    TEX_DOT = 3083385,
    extraPool = {},
    activeExtra = 0,
    hoverStart = 0,
    lastQuestID = nil,
    lastSig = nil,
    notOnQuest = QUEST_TOOLTIP_NOT_ON_QUEST or L.FALLBACK_NOT_ON_QUEST or "Not on quest",
    turnIn = QUEST_WATCH_QUEST_READY or L.FALLBACK_TURN_IN or "Ready for turn-in",
}

function BQS_TT.GetLineMarker(tooltip, lineObj)
    if not tooltip or not lineObj then return nil end
    for _, region in ipairs({ tooltip:GetRegions() }) do
        if region and region:GetObjectType() == "Texture" then
            local _, relTo = region:GetPoint(1)
            if relTo == lineObj then return region end
        end
    end
    return nil
end

function BQS_TT.ApplyMarker(tex, isDone, anchorLine, yOffset)
    if not tex or not anchorLine then return end
    tex:SetTexture(isDone and BQS_TT.TEX_CHECK or BQS_TT.TEX_DOT)
    tex:SetTexCoord(0, 1, 0, 1)
    tex:SetSize(16, 16)
    tex:ClearAllPoints()
    tex:SetPoint("TOPRIGHT", anchorLine, "TOPLEFT", -2, yOffset or 2)
    tex:Show()
end

function BQS_TT.ResetExtra()
    for i = 1, BQS_TT.activeExtra do
        if BQS_TT.extraPool[i] then BQS_TT.extraPool[i]:Hide() end
    end
    BQS_TT.activeExtra = 0
end

function BQS_TT.AcquireExtra(tooltip)
    BQS_TT.activeExtra = BQS_TT.activeExtra + 1
    local tex = BQS_TT.extraPool[BQS_TT.activeExtra]
    if not tex then
        tex = tooltip:CreateTexture(nil, "ARTWORK")
        BQS_TT.extraPool[BQS_TT.activeExtra] = tex
    elseif tex:GetParent() ~= tooltip then
        tex:SetParent(tooltip)
    end
    return tex
end

function BQS_TT.GetPlayerObjectives(tooltip, myShortName, botLookup)
    local objectives, inPlayerSection = {}, false
    for i = 2, tooltip:NumLines() do
        local lineObj = _G[tooltip:GetName() .. "TextLeft" .. i]
        local text = lineObj and lineObj:GetText()
        if text then
            local plainText = StripColors(text)
            local firstWord = CleanName(plainText)
            if firstWord == myShortName then
                inPlayerSection = true
            elseif botLookup[firstWord] then
                inPlayerSection = false
            elseif inPlayerSection then
                local cleanLine = plainText:gsub("^%s*[%-%*•]%s*", "")
                if cleanLine ~= "" then table.insert(objectives, cleanLine) end
            end
        end
    end
    return objectives
end

function BQS_TT.FormatLine(lineText, isDone)
    local cleanLine = lineText:gsub("^%s*[%-%*•]%s*", "")
    return (isDone and "|cff808080" or "|cffffffff") .. cleanLine .. "|r"
end

function BQS_TT.BuildBotData(bData, playerObjectives)
    if bData.isQuestDone then
        local readyText = QUEST_WATCH_QUEST_READY or L.FALLBACK_TURN_IN or "Ready for turn-in"
        return { { text = "|cff20ff20" .. readyText .. "|r", isDone = true } }
    end

    if bData.steps and #bData.steps > 0 and playerObjectives and #playerObjectives >= #bData.steps then
        local stepEntries = {}
        for idx, st in ipairs(bData.steps) do
            local pLine = playerObjectives[idx]
            local displayLine = pLine:gsub("%d+%s*/%s*(%d+)", st.cur .. "/" .. st.req, 1)
            local curNum, reqNum = tonumber(st.cur), tonumber(st.req)
            local isDone = st.isDone or (curNum and reqNum and reqNum > 0 and curNum >= reqNum)
            table.insert(stepEntries, { text = BQS_TT.FormatLine(displayLine, isDone), isDone = isDone })
        end
        return stepEntries
    end

    local lines = {}
    for line in (bData.text or ""):gmatch("[^,\r\n]+") do
        local trimmed = line:gsub("^%s*[%-%*•—–]+%s*", ""):match("^%s*(.-)%s*$")
        if trimmed ~= "" then table.insert(lines, trimmed) end
    end
    if #lines == 0 then
        return { { text = "|cffffffff" .. (L.FALLBACK_IN_PROGRESS or "In progress") .. "|r", isDone = false } }
    end

    local stepEntries = {}
    for idx, line in ipairs(lines) do
        local cleanLine = line:gsub("^%s*[%-%*•]%s*", "")
        local cur, req = cleanLine:match("(%d+)%s*/%s*(%d+)")
        local isDone = IsDoneKeyword(cleanLine:lower()) or (cur and req and tonumber(cur) >= tonumber(req))

        local displayLine = cleanLine
        if playerObjectives and playerObjectives[idx] then
            if cur and req and playerObjectives[idx]:find("%d+%s*/%s*%d+") then
                displayLine = playerObjectives[idx]:gsub("%d+%s*/%s*(%d+)", cur .. "/" .. req, 1)
            else
                local pPrefix = playerObjectives[idx]:match("^(.-):%s*%d+%s*/%s*%d+")
                if cur and req and pPrefix and pPrefix ~= "" then
                    displayLine = pPrefix .. ": " .. cur .. "/" .. req
                end
            end
        end
        table.insert(stepEntries, { text = BQS_TT.FormatLine(displayLine, isDone), isDone = isDone })
    end
    return stepEntries
end

-- BQS_LASTNAME_TOOLTIPS_V1
function BQS_TT.BuildSig(questID, cacheForQuest, hideMissing)
    local tipLast = BQS_ShouldShowLastName("tooltips") and "1" or "0"
    local parts = { tostring(questID), hideMissing and "1" or "0", tipLast }
    for _, b in ipairs(GetGroupBots()) do
        local d = cacheForQuest[b.short]
        table.insert(parts, b.short .. ":" .. (d and (d.missing and "M" or (d.isQuestDone and "D" or tostring(d.text or ""))) or "nil"))
    end
    return table.concat(parts, "|")
end

---------------------------------------БЛОК-4---------------------------------------
function BQS_TT.Update(tooltip, forceRefresh)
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
    LastHoveredQuestID = targetQuestID
    if BQS_TT.lastQuestID ~= targetQuestID then
        BQS_TT.lastQuestID = targetQuestID
        BQS_TT.lastSig = nil
        BQS_TT.hoverStart = now
    end

    if (now - BQS_TT.hoverStart) >= GetSetting("hoverDelay") then
        QuerySingleQuestFast(targetQuestID, targetQuestLink)
        TryAutoShareQuest(targetQuestID, targetLogIndex)
    end

    -- BQS_TT_INSTANT_HEADERS_V1
    if BQS_TT.FormatHeaders then
        BQS_TT.FormatHeaders(tooltip)
    end

    local cacheForQuest = QuestProgressCache[targetQuestID]
    if not cacheForQuest then return end

    local hideMissing = GetSetting("hideMissingInTooltip")
    local renderSig = BQS_TT.BuildSig(targetQuestID, cacheForQuest, hideMissing)
    if not forceRefresh and BQS_TT.lastSig == renderSig then return end

    BQS_TT.ResetExtra()

    local myShortName = CleanName(UnitName("player"))
    local botLookup = {}
    for _, b in ipairs(GetGroupBots()) do botLookup[b.short] = true end

    local playerObjectives = BQS_TT.GetPlayerObjectives(tooltip, myShortName, botLookup)
    local currentMember, memberHeaderLine, changed = nil, nil, false
    local pendingExtraMarkers = {}

    for i = 2, numLines do
        local lineObj = _G[tooltip:GetName() .. "TextLeft" .. i]
        local text = lineObj and lineObj:GetText()
        if text then
            local plainText = StripColors(text)
            local firstWord = CleanName(plainText)
            if firstWord == myShortName or botLookup[firstWord] then
                local fmtName = BQS_FormatCharName(plainText, "tooltips")
                local leadColor = text:match("^(|c%x%x%x%x%x%x%x%x)")
                local trailReset = text:match("(|r)$")
                local newHeader = (leadColor or "") .. fmtName .. (trailReset or "")
                if fmtName ~= "" and text ~= newHeader then
                    lineObj:SetText(newHeader)
                    changed = true
                end
            end
            if botLookup[firstWord] then
                currentMember = firstWord
                memberHeaderLine = lineObj
            elseif currentMember then
                local bData = cacheForQuest[currentMember]
                local isPlaceholder = plainText:find(BQS_TT.notOnQuest, 1, true)
                    or plainText:find("Не выполняет задание", 1, true)
                    or plainText:find("Not on quest", 1, true)
                    or (bData and not bData.isQuestDone and (plainText:find(BQS_TT.turnIn, 1, true) or plainText:find("Можно сдать", 1, true)))
                    or (bData and bData.isQuestDone and (plainText:find("%d+%s*/%s*%d+") ~= nil))

                if isPlaceholder and bData then
                    local markerTex = BQS_TT.GetLineMarker(tooltip, lineObj)
                    if bData.missing then
                        if hideMissing then
                            lineObj:SetText("")
                            lineObj:Hide()
                            if markerTex then markerTex:Hide() end
                            if memberHeaderLine then
                                memberHeaderLine:SetText("")
                                memberHeaderLine:Hide()
                            end
                            changed = true
                        end
                    else
                        local entries = BQS_TT.BuildBotData(bData, playerObjectives)
                        local textLines = {}
                        for _, entry in ipairs(entries) do table.insert(textLines, entry.text) end
                        local newText = table.concat(textLines, "\n")

                        BQS_TT.ApplyMarker(markerTex, entries[1] and entries[1].isDone, lineObj, 2)

                        if lineObj:GetText() ~= newText then
                            lineObj:SetText(newText)
                            lineObj:SetJustifyH("LEFT")
                            changed = true
                        end

                        if #entries > 1 then
                            table.insert(pendingExtraMarkers, { lineObj = lineObj, entries = entries })
                        end
                    end
                end
                currentMember, memberHeaderLine = nil, nil
            end
        end
    end

    BQS_TT.lastSig = renderSig
    if changed then tooltip:Show() end

    for _, item in ipairs(pendingExtraMarkers) do
        local lineH = item.lineObj:GetStringHeight() or 14
        local stepH = lineH / #item.entries
        for idx = 2, #item.entries do
            local extraTex = BQS_TT.AcquireExtra(tooltip)
            BQS_TT.ApplyMarker(extraTex, item.entries[idx].isDone, item.lineObj, 2 - ((idx - 1) * stepH))
        end
    end
end

local tooltipTimer = 0
GameTooltip:HookScript("OnShow", function(self)
    BQS_TT.lastSig = nil
    BQS_TT.Update(self, true)
end)
GameTooltip:HookScript("OnHide", function()
    BQS_TT.lastQuestID = nil
    BQS_TT.lastSig = nil
    BQS_TT.ResetExtra()
end)
function BQS_TT.FormatHeaders(tooltip)
    if not IsInGroup() or not tooltip or not tooltip:IsShown() then return false end
    if not IsOwnerInObjectiveTracker(tooltip) then return false end
    local numLines = tooltip:NumLines()
    if numLines < 2 then return false end
    local myShortName = CleanName(UnitName("player"))
    local botLookup = {}
    for _, b in ipairs(GetGroupBots()) do botLookup[b.short] = true end
    local changed = false
    for i = 2, numLines do
        local lineObj = _G[tooltip:GetName() .. "TextLeft" .. i]
        local text = lineObj and lineObj:GetText()
        if text then
            local plainText = StripColors(text)
            local firstWord = CleanName(plainText)
            if firstWord == myShortName or botLookup[firstWord] then
                local fmtName = BQS_FormatCharName(plainText, "tooltips")
                local leadColor = text:match("^(|c%x%x%x%x%x%x%x%x)")
                local trailReset = text:match("(|r)$")
                local newHeader = (leadColor or "") .. fmtName .. (trailReset or "")
                if fmtName ~= "" and text ~= newHeader then
                    lineObj:SetText(newHeader)
                    changed = true
                end
            end
        end
    end
    return changed
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Quest then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Quest, function(tooltip)
        if tooltip == GameTooltip then
            BQS_TT.FormatHeaders(tooltip)
        end
    end)
end

GameTooltip:HookScript("OnUpdate", function(self, elapsed)
    BQS_TT.FormatHeaders(self)
    tooltipTimer = tooltipTimer + elapsed
    if tooltipTimer >= 0.1 then
        tooltipTimer = 0
        BQS_TT.Update(self, false)
    end
end)

---------------------------------------БЛОК-5---------------------------------------

local ParentContainer = ObjectiveTrackerFrame.ContentsFrame or ObjectiveTrackerFrame
local SyncFrame = CreateFrame("Frame", "BotQuestSyncTracker", ParentContainer)
SyncFrame:SetWidth(248)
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

if RefreshBtn.SetSnapToPixelGrid then RefreshBtn:SetSnapToPixelGrid(false) end
local refTex = RefreshBtn:CreateTexture(nil, "ARTWORK")
if refTex.SetSnapToPixelGrid then refTex:SetSnapToPixelGrid(false) end
if refTex.SetTexelSnappingBias then refTex:SetTexelSnappingBias(0) end
refTex:SetPoint("TOPLEFT", RefreshBtn, "TOPLEFT", 0, 0)
refTex:SetPoint("BOTTOMRIGHT", RefreshBtn, "BOTTOMRIGHT", 0, 0)

local refUseAtlas = false
if refTex.SetAtlas then
    refTex:SetAtlas("UI-RotationRight-Big-Up")
    if refTex:GetAtlas() then
        refUseAtlas = true
        refTex:SetVertexColor(1.0, 0.82, 0.0)
    else
        refTex:SetAtlas("UI-RefreshButton")
        if refTex:GetAtlas() then
            refUseAtlas = true
        end
    end
end
if not refUseAtlas then
    refTex:SetTexture("Interface\\Buttons\\UI-RefreshButton")
end

RefreshBtn:SetHighlightAtlas("UI-QuestTrackerButton-Yellow-Highlight", "ADD")
if not RefreshBtn:GetHighlightTexture() or not RefreshBtn:GetHighlightTexture():GetAtlas() then
    RefreshBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    local hl = RefreshBtn:GetHighlightTexture()
    if hl then hl:SetVertexColor(1.0, 0.82, 0.0) end
end

RefreshBtn:SetScript("OnMouseDown", function(self)
    if self:IsEnabled() then
        refTex:ClearAllPoints()
        refTex:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -1)
        refTex:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 1, -1)
    end
end)

RefreshBtn:SetScript("OnMouseUp", function(self)
    refTex:ClearAllPoints()
    refTex:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
    refTex:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
end)

local StatusText = SyncFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
StatusText:SetPoint("TOPLEFT", SyncFrame, "TOPLEFT", 12, -33)
StatusText:SetWidth(215)
StatusText:SetJustifyH("LEFT")
StatusText:SetTextColor(0.65, 0.65, 0.65)
StatusText:SetText(L.STATUS_CLICK_REFRESH or 'Click "Refresh" to sync quests')

-- Анимация вращения круглой стрелки обновления при сканировании группы
local DotsAnimFrame = CreateFrame("Frame", nil, SyncFrame)
DotsAnimFrame:SetSize(1, 1)
DotsAnimFrame:Hide()

local refSpinAngle = 0
local REF_SPIN_ORIGIN = { x = 0.49, y = 0.51 } -------------------------------
DotsAnimFrame:SetScript("OnShow", function()
    refSpinAngle = 0
    if refTex.SetRotation then
        refTex:SetRotation(0, REF_SPIN_ORIGIN)
    end
end)
DotsAnimFrame:SetScript("OnHide", function()
    refSpinAngle = 0
    if refTex.SetRotation then
        refTex:SetRotation(0, REF_SPIN_ORIGIN)
    end
end)
DotsAnimFrame:SetScript("OnUpdate", function(_, elapsed)
    if not refTex.SetRotation then return end
    refSpinAngle = (refSpinAngle - elapsed * 5.2) % (math.pi * 2)
    refTex:SetRotation(refSpinAngle, REF_SPIN_ORIGIN)
end)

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
    if BotQuestSync_ApplyBlizzardItemPressFix then
        BotQuestSync_ApplyBlizzardItemPressFix()
    end
    SyncFrame:SetScale(GetSetting("trackerScale") or 1.0)

    if ObjectiveTrackerFrame.isCollapsed or (ParentContainer ~= ObjectiveTrackerFrame and not ParentContainer:IsShown()) or not IsInGroup() then
        SyncFrame:Hide()
        return
    end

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

local function SendDropQuestToBot(botObj, questInfo)
    if not botObj or not questInfo or not questInfo.link then return end
    local cmd = "drop " .. questInfo.link
    BotQuestSync_EnqueueWhisper({
        priority = "high",
        botShort = botObj.short,
        botFull = botObj.full,
        cmd = cmd
    })

    local bList = BotFullQuestLists[botObj.short]
    if bList then
        local enKey = questInfo.enLower or (questInfo.questID and RuQuestIDToEnTitle[questInfo.questID])
        if enKey then
            bList[enKey] = nil
        end
        if questInfo.questID and questInfo.questID < 99999 then
            for k, data in pairs(bList) do
                if ResolveBestQuestID and ResolveBestQuestID(k, {}, data.status == "done") == questInfo.questID then
                    bList[k] = nil
                end
            end
        end
    end
    if questInfo.questID then
        LastQueryTime[questInfo.questID] = nil
        if QuestProgressCache[questInfo.questID] then
            QuestProgressCache[questInfo.questID][botObj.short] = {
                text = L.FALLBACK_NOT_ON_QUEST or "Not on quest",
                isDone = false,
                isQuestDone = false,
                missing = true
            }
        end
    end
    if BQS_TT then
        BQS_TT.lastSig = nil
        if GameTooltip and GameTooltip:IsShown() and BQS_TT.Update then
            BQS_TT.Update(GameTooltip, true)
        end
    end
end

local function ShareQuestBidirectional(qInfo)
    if not qInfo then return false end
    local bots = GetGroupBots()
    local myShort = CleanName(UnitName("player"))
    local playerHasQuest = (qInfo.memberStates and qInfo.memberStates[myShort] ~= nil)

    if playerHasQuest and qInfo.questID and qInfo.questID < 99999 then
        return ShareQuestWithGroup(qInfo.questID)
    end

    for _, b in ipairs(bots) do
        if qInfo.memberStates and qInfo.memberStates[b.short] then
            local targetArg = qInfo.link or qInfo.displayTitle
            if targetArg and targetArg ~= "" then
                local cmd = "share " .. targetArg
                BotQuestSync_EnqueueWhisper({
                    priority = "high",
                    botShort = b.short,
                    botFull = b.full,
                    cmd = cmd
                })
                return true
            end
        end
    end
    return false
end

local function OpenQuestOnWorldMap(qInfo)
    if not qInfo then return end
    local myShort = CleanName(UnitName("player"))
    local playerHasQuest = (qInfo.memberStates and qInfo.memberStates[myShort] ~= nil)

    if playerHasQuest and qInfo.questID and qInfo.questID < 99999 then
        if QuestMapFrame_OpenToQuestDetails then
            QuestMapFrame_OpenToQuestDetails(qInfo.questID)
            return
        elseif OpenWorldMap then
            OpenWorldMap()
            return
        end
    end

    if BotQuestSync_FocusQuestOnMap then
        BotQuestSync_FocusQuestOnMap(qInfo.questID)
    elseif WorldMapFrame and not WorldMapFrame:IsShown() then
        if ToggleWorldMap then ToggleWorldMap() else ShowUIPanel(WorldMapFrame) end
    end

    if BotQuestSync_OpenMapQuestDetails then
        BotQuestSync_OpenMapQuestDetails(qInfo)
    end
end

local function UntrackMismatchedQuest(qInfo)
    if not qInfo or not qInfo.uniqueKey then return end
    HiddenMismatchedQuests[qInfo.uniqueKey] = qInfo.stateSig or ""
    RebuildMismatches()
end

local function GetQuestUsableItemID(questID)
    if not questID or questID >= 99999 then return nil end

    if GetQuestLogSpecialItemInfo then
        for _, q in ipairs(GetMyQuestList()) do
            if q.questID == questID and q.index then
                local itemLink = GetQuestLogSpecialItemInfo(q.index)
                if itemLink then
                    local id = tonumber(itemLink:match("|Hitem:(%d+)"))
                    if id and id > 0 then
                        if BotQuestSyncDB then
                            BotQuestSyncDB.learnedQuestItems = BotQuestSyncDB.learnedQuestItems or {}
                            BotQuestSyncDB.learnedQuestItems[questID] = id
                        end
                        return id
                    end
                end
            end
        end
    end

    local dbItemID = (BotQuestSyncDB and BotQuestSyncDB.learnedQuestItems and BotQuestSyncDB.learnedQuestItems[questID])
        or (type(BotQuestSync_QuestitemsDB) == "table" and BotQuestSync_QuestitemsDB[questID])

    if dbItemID and dbItemID > 0 then
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(dbItemID)
        end
        local getSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
        if getSpell then
            local spellName = getSpell(dbItemID)
            if spellName and spellName ~= "" then
                return dbItemID
            end
        else
            return dbItemID
        end
    end

    return nil
end

local function UpdateQuestItemButtonVisuals(itemBtn)
    if not itemBtn or not itemBtn:IsShown() or not itemBtn.itemID then return end
    local itemID = itemBtn.itemID
    local getIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    local iconTex = getIcon and getIcon(itemID)
    if not iconTex and C_Item and C_Item.GetItemInfo then
        local _, _, _, _, _, _, _, _, _, infoIcon = C_Item.GetItemInfo(itemID)
        iconTex = infoIcon
    end
    local finalIcon = iconTex or "Interface\\Icons\\INV_Misc_QuestionMark"
    local iconRegion = itemBtn.icon or itemBtn.Icon
    if iconRegion then
        iconRegion:SetTexture(finalIcon)
        iconRegion:SetTexCoord(0, 1, 0, 1)
    elseif SetItemButtonTexture then
        SetItemButtonTexture(itemBtn, finalIcon)
    end

    if itemBtn.Cooldown and CooldownFrame_Set then
        local getCd = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
        if getCd then
            local start, duration, enable = getCd(itemID)
            if start and duration then
                CooldownFrame_Set(itemBtn.Cooldown, start, duration, enable)
            end
        end
    end
end

local function GetQuestItemCommandTarget(itemID)
    if not itemID then return nil end
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local itemName, itemLink = getInfo and getInfo(itemID)
    if itemLink and itemLink ~= "" then return itemLink end
    if itemName and itemName ~= "" then return itemName end
    if C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return nil
end

local ExpectUseReplyUntil = {}

local function UseQuestItemForBot(botObj, itemID, precomputedTarget)
    if not botObj or not itemID or not IsInGroup() then return end
    local targetArg = precomputedTarget or GetQuestItemCommandTarget(itemID)
    if not targetArg then return end

    local cmd = "use " .. targetArg
    local botShort = botObj.short
    ExpectUseReplyUntil[botShort] = GetTime() + 4.0
    ExpectFullScanFrom[botShort] = nil

    BotQuestSync_EnqueueWhisper({
        priority = "high",
        botShort = botShort,
        botFull = botObj.full,
        cmd = cmd,
        onBeforeSend = function(sendNow)
            ExpectUseReplyUntil[botShort] = sendNow + 4.0
            ExpectFullScanFrom[botShort] = nil
        end
    })
end

local function UseQuestItemWithGroupBots(qInfo, itemID)
    if not qInfo or not itemID or not IsInGroup() then return end
    local bots = GetGroupBots()
    if #bots == 0 then return end

    local targetArg = GetQuestItemCommandTarget(itemID)
    if not targetArg then return end

    for _, b in ipairs(bots) do
        if qInfo.memberStates and qInfo.memberStates[b.short] then
            UseQuestItemForBot(b, itemID, targetArg)
        end
    end
end

local LegacyItemMenuFrame = CreateFrame("Frame", "BotQuestSyncLegacyItemMenu", UIParent, "UIDropDownMenuTemplate")
local LegacyItemMenuQuest = nil
local LegacyItemMenuItemID = nil

UIDropDownMenu_Initialize(LegacyItemMenuFrame, function(self, level)
    if not LegacyItemMenuQuest or not LegacyItemMenuItemID then return end
    local qInfo = LegacyItemMenuQuest
    local itemID = LegacyItemMenuItemID
    local holders = {}
    for _, b in ipairs(GetGroupBots()) do
        if qInfo.memberStates and qInfo.memberStates[b.short] then
            table.insert(holders, b)
        end
    end
    if #holders == 0 then return end

    local allInfo = UIDropDownMenu_CreateInfo()
    allInfo.text = "|cff88ee88" .. (L.MENU_USE_ALL or "For all") .. "|r"
    allInfo.notCheckable = true
    allInfo.func = function()
        UseQuestItemWithGroupBots(qInfo, itemID)
        CloseDropDownMenus()
    end
    UIDropDownMenu_AddButton(allInfo, level)

    for _, b in ipairs(holders) do
        local bInfo = UIDropDownMenu_CreateInfo()
        bInfo.text = BQS_FormatCharName(b.full or b.short, "menus")
        bInfo.notCheckable = true
        bInfo.func = function()
            UseQuestItemForBot(b, itemID)
            CloseDropDownMenus()
        end
        UIDropDownMenu_AddButton(bInfo, level)
    end
end, "MENU")

local function ShowQuestItemContextMenu(owner, qInfo, itemID)
    if not qInfo or not itemID then return end
    local holders = {}
    for _, b in ipairs(GetGroupBots()) do
        if qInfo.memberStates and qInfo.memberStates[b.short] then
            table.insert(holders, b)
        end
    end
    if #holders == 0 then return end

    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, rootDescription)
            rootDescription:CreateButton("|cff88ee88" .. (L.MENU_USE_ALL or "For all") .. "|r", function()
                UseQuestItemWithGroupBots(qInfo, itemID)
            end)
            for _, b in ipairs(holders) do
                rootDescription:CreateButton(BQS_FormatCharName(b.full or b.short, "menus"), function()
                    UseQuestItemForBot(b, itemID)
                end)
            end
        end)
    else
        LegacyItemMenuQuest = qInfo
        LegacyItemMenuItemID = itemID
        ToggleDropDownMenu(1, nil, LegacyItemMenuFrame, "cursor", 0, 0)
    end
end

local FocusedMismatchedUniqueKey = nil
local FocusedMismatchedQuestID = nil
BotQuestSync_FocusedQuestID = nil

local function GetCurrentCharCacheKey()
    local name = UnitName("player") or "Unknown"
    local realm = GetRealmName() or "Realm"
    return name .. "-" .. realm
end

local function GetActiveCharStorage()
    if not BotQuestSyncDB then return nil end
    BotQuestSyncDB.perChar = BotQuestSyncDB.perChar or {}
    local key = GetCurrentCharCacheKey()
    BotQuestSyncDB.perChar[key] = BotQuestSyncDB.perChar[key] or {}
    local st = BotQuestSyncDB.perChar[key]
    st.botFullQuestLists = st.botFullQuestLists or {}
    st.questProgressCache = st.questProgressCache or {}
    st.hiddenMismatchedQuests = st.hiddenMismatchedQuests or {}
    return st
end

local function SaveMismatchedFocusToDB()
    local st = GetActiveCharStorage()
    if st then
        st.focusedUniqueKey = FocusedMismatchedUniqueKey
        st.focusedQuestID = FocusedMismatchedQuestID
    end
end

local IsInternalSuperTrackCall = false

local function PlayerHasQuestID(questID)
    if not questID or questID >= 99999 then return false end
    for _, q in ipairs(GetMyQuestList()) do
        if q.questID == questID then
            return true
        end
    end
    return false
end

local function SetMismatchedFocus(qInfo, forceEnable)
    local isUnified = ((GetSetting("superTrackMode") or "separate") == "unified")
    local prevWasPlayerQuest = PlayerHasQuestID(FocusedMismatchedQuestID)
    if not qInfo then
        FocusedMismatchedUniqueKey = nil
        FocusedMismatchedQuestID = nil
        if isUnified and prevWasPlayerQuest and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
            IsInternalSuperTrackCall = true
            C_SuperTrack.SetSuperTrackedQuestID(0)
            IsInternalSuperTrackCall = false
        end
    else
        if PlaySound then
            PlaySound((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856)
        end
        if not forceEnable and FocusedMismatchedUniqueKey == qInfo.uniqueKey then
            FocusedMismatchedUniqueKey = nil
            FocusedMismatchedQuestID = nil
            if isUnified and prevWasPlayerQuest and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
                IsInternalSuperTrackCall = true
                C_SuperTrack.SetSuperTrackedQuestID(0)
                IsInternalSuperTrackCall = false
            end
        elseif PlayerHasQuestID(qInfo.questID) then
            local curSuper = (C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()) or 0
            if isUnified then
                FocusedMismatchedUniqueKey = nil
                FocusedMismatchedQuestID = nil
            end
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
                IsInternalSuperTrackCall = true
                if curSuper == qInfo.questID and not forceEnable then
                    C_SuperTrack.SetSuperTrackedQuestID(0)
                else
                    C_SuperTrack.SetSuperTrackedQuestID(qInfo.questID)
                end
                IsInternalSuperTrackCall = false
            end
        else
            local curSuper = (C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()) or 0
            FocusedMismatchedUniqueKey = qInfo.uniqueKey
            FocusedMismatchedQuestID = qInfo.questID
            if isUnified and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID and curSuper > 0 then
                IsInternalSuperTrackCall = true
                C_SuperTrack.SetSuperTrackedQuestID(0)
                IsInternalSuperTrackCall = false
            end
        end
    end
    BotQuestSync_FocusedQuestID = FocusedMismatchedQuestID
    SaveMismatchedFocusToDB()
    BotQuestSync_UpdateTrackerUI()
    if BotQuestSync_RefreshWorldMapPins then BotQuestSync_RefreshWorldMapPins() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end

if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
    hooksecurefunc(C_SuperTrack, "SetSuperTrackedQuestID", function(questID)
        if IsInternalSuperTrackCall then return end
        if questID and questID > 0 and FocusedMismatchedUniqueKey then
            if GetSetting("superTrackMode") == "unified" or FocusedMismatchedQuestID == questID then
                FocusedMismatchedUniqueKey = nil
                FocusedMismatchedQuestID = nil
                BotQuestSync_FocusedQuestID = nil
                SaveMismatchedFocusToDB()
                BotQuestSync_UpdateTrackerUI()
                if BotQuestSync_RefreshWorldMapPins then BotQuestSync_RefreshWorldMapPins() end
                if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
            end
        end
    end)
end

local LegacyContextMenuFrame = CreateFrame("Frame", "BotQuestSyncLegacyContextMenu", UIParent, "UIDropDownMenuTemplate")
local LegacyContextQuestInfo = nil
local LegacyContextMenuOpts = nil

local function InitLegacyQuestContextMenu(self, level)
    if not LegacyContextQuestInfo then return end
    local qInfo = LegacyContextQuestInfo
    local hideDetailsAndMap = LegacyContextMenuOpts and LegacyContextMenuOpts.hideDetailsAndMap
    local bots = GetGroupBots()
    local myShort = CleanName(UnitName("player"))
    local playerHasQuest = (qInfo.memberStates and qInfo.memberStates[myShort] ~= nil)

    if level == 1 then
        local titleInfo = UIDropDownMenu_CreateInfo()
        titleInfo.text = qInfo.displayTitle
        titleInfo.isTitle = true
        titleInfo.notCheckable = true
        UIDropDownMenu_AddButton(titleInfo, level)

        local isFocused = (FocusedMismatchedUniqueKey ~= nil and FocusedMismatchedUniqueKey == qInfo.uniqueKey)
        local focusInfo = UIDropDownMenu_CreateInfo()
        focusInfo.text = isFocused and (L.MENU_UNFOCUS or "Clear Focus") or (L.MENU_FOCUS or "Focus Quest")
        focusInfo.notCheckable = true
        focusInfo.func = function()
            SetMismatchedFocus(qInfo)
            CloseDropDownMenus()
        end
        UIDropDownMenu_AddButton(focusInfo, level)

        if not hideDetailsAndMap then
            local hasDetails = (qInfo.questID and qInfo.questID < 99999)
            local detailsInfo = UIDropDownMenu_CreateInfo()
            detailsInfo.text = L.MENU_OPEN_DETAILS or "Open Quest Details"
            detailsInfo.notCheckable = true
            detailsInfo.disabled = not (hasDetails and BotQuestSync_OpenQuestDetailWindow)
            detailsInfo.func = function()
                if BotQuestSync_OpenQuestDetailWindow then
                    BotQuestSync_OpenQuestDetailWindow(qInfo)
                end
                CloseDropDownMenus()
            end
            UIDropDownMenu_AddButton(detailsInfo, level)

            local mapInfo = UIDropDownMenu_CreateInfo()
            mapInfo.text = L.MENU_OPEN_QUEST_MAP or "Open Quest Map"
            mapInfo.notCheckable = true
            mapInfo.func = function()
                OpenQuestOnWorldMap(qInfo)
                CloseDropDownMenus()
            end
            UIDropDownMenu_AddButton(mapInfo, level)
        end

        local untrackInfo = UIDropDownMenu_CreateInfo()
        untrackInfo.text = L.MENU_UNTRACK or "Stop Watching"
        untrackInfo.notCheckable = true
        untrackInfo.func = function()
            UntrackMismatchedQuest(qInfo)
            CloseDropDownMenus()
        end
        UIDropDownMenu_AddButton(untrackInfo, level)

        local canShare = (playerHasQuest and qInfo.questID and qInfo.questID < 99999)
        if not canShare then
            for _, b in ipairs(bots) do
                if qInfo.memberStates and qInfo.memberStates[b.short] then
                    canShare = true
                    break
                end
            end
        end
        local shareInfo = UIDropDownMenu_CreateInfo()
        shareInfo.text = L.MENU_SHARE or "Share with Bot"
        shareInfo.notCheckable = true
        shareInfo.disabled = not canShare
        shareInfo.func = function()
            ShareQuestBidirectional(qInfo)
            if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.5) end
            CloseDropDownMenus()
        end
        UIDropDownMenu_AddButton(shareInfo, level)

        local hasAnyBot = false
        for _, b in ipairs(bots) do
            if qInfo.memberStates and qInfo.memberStates[b.short] then
                hasAnyBot = true
                break
            end
        end
        local dropInfo = UIDropDownMenu_CreateInfo()
        dropInfo.text = L.MENU_DROP or "Abandon"
        dropInfo.hasArrow = true
        dropInfo.value = "DROP_MENU"
        dropInfo.notCheckable = true
        local canDropSelf = (playerHasQuest and qInfo.questID and qInfo.questID < 99999)
        dropInfo.disabled = not (canDropSelf or (hasAnyBot and qInfo.link))
        UIDropDownMenu_AddButton(dropInfo, level)

        local hasRewardChoices = (qInfo.questID and type(BotQuestSync_QuestChoices) == "table" and BotQuestSync_QuestChoices[qInfo.questID] ~= nil)
        local rewardInfo = UIDropDownMenu_CreateInfo()
        rewardInfo.text = L.MENU_BOT_REWARD or "Bot reward"
        rewardInfo.notCheckable = true
        rewardInfo.disabled = not hasRewardChoices
        rewardInfo.func = function()
            if BotQuestSync_OpenRewardsWindow then
                BotQuestSync_OpenRewardsWindow(qInfo.questID)
            end
            CloseDropDownMenus()
        end
        UIDropDownMenu_AddButton(rewardInfo, level)

    elseif level == 2 and UIDROPDOWNMENU_MENU_VALUE == "DROP_MENU" then
        local holders = {}
        for _, b in ipairs(bots) do
            if qInfo.memberStates and qInfo.memberStates[b.short] then
                table.insert(holders, b)
            end
        end

        local canDropSelf = (playerHasQuest and qInfo.questID and qInfo.questID < 99999)
        local canDropBots = (#holders > 0 and qInfo.link ~= nil)
        if canDropBots then
            local allDrop = UIDropDownMenu_CreateInfo()
            allDrop.text = "|cffff6666" .. (L.MENU_DROP_ALL or "For all") .. "|r"
            allDrop.notCheckable = true
            allDrop.func = function()
                BotQuestSync_ConfirmAbandon({
                    title = qInfo.displayTitle,
                    mode = "all_bots",
                    onAccept = function()
                        for idx, b in ipairs(holders) do
                            C_Timer.After((idx - 1) * 0.15, function()
                                if not IsInGroup() then return end
                                SendDropQuestToBot(b, qInfo)
                                if idx == #holders then
                                    RebuildMismatches()
                                    if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                                end
                            end)
                        end
                    end
                })
                CloseDropDownMenus()
            end
            UIDropDownMenu_AddButton(allDrop, level)
        end
        if canDropSelf then
            local selfDrop = UIDropDownMenu_CreateInfo()
            selfDrop.text = BQS_FormatCharName(myShort, "menus")
            selfDrop.notCheckable = true
            selfDrop.func = function()
                BotQuestSync_ConfirmAbandon({
                    title = qInfo.displayTitle,
                    mode = "self",
                    onAccept = function()
                        if BotQuestSync_AbandonPlayerQuest then
                            BotQuestSync_AbandonPlayerQuest(qInfo.questID)
                        end
                        RebuildMismatches()
                        if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                    end
                })
                CloseDropDownMenus()
            end
            UIDropDownMenu_AddButton(selfDrop, level)
        end

        for _, b in ipairs(holders) do
            local bItem = UIDropDownMenu_CreateInfo()
            bItem.text = BQS_FormatCharName(b.full or b.short, "menus")
            bItem.notCheckable = true
            bItem.func = function()
                BotQuestSync_ConfirmAbandon({
                    title = qInfo.displayTitle,
                    mode = "bots",
                    bots = { b },
                    onAccept = function()
                        SendDropQuestToBot(b, qInfo)
                        RebuildMismatches()
                        if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                    end
                })
                CloseDropDownMenus()
            end
            UIDropDownMenu_AddButton(bItem, level)
        end
    end
end

UIDropDownMenu_Initialize(LegacyContextMenuFrame, InitLegacyQuestContextMenu, "MENU")

local function ShowMismatchedQuestMenu(owner, qInfo, opts)
    if not qInfo then return end
    local hideDetailsAndMap = opts and opts.hideDetailsAndMap
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, rootDescription)
            local bots = GetGroupBots()
            local myShort = CleanName(UnitName("player"))
            local playerHasQuest = (qInfo.memberStates and qInfo.memberStates[myShort] ~= nil)

            rootDescription:CreateTitle(qInfo.displayTitle)

            local isFocused = (FocusedMismatchedUniqueKey ~= nil and FocusedMismatchedUniqueKey == qInfo.uniqueKey)
            rootDescription:CreateButton(isFocused and (L.MENU_UNFOCUS or "Clear Focus") or (L.MENU_FOCUS or "Focus Quest"), function()
                SetMismatchedFocus(qInfo)
            end)

            if not hideDetailsAndMap then
                local hasDetails = (qInfo.questID and qInfo.questID < 99999)
                local detailsBtn = rootDescription:CreateButton(L.MENU_OPEN_DETAILS or "Open Quest Details", function()
                    if BotQuestSync_OpenQuestDetailWindow then
                        BotQuestSync_OpenQuestDetailWindow(qInfo)
                    end
                end)
                if not (hasDetails and BotQuestSync_OpenQuestDetailWindow) and detailsBtn and detailsBtn.SetEnabled then
                    detailsBtn:SetEnabled(false)
                end

                rootDescription:CreateButton(L.MENU_OPEN_QUEST_MAP or "Open Quest Map", function()
                    OpenQuestOnWorldMap(qInfo)
                end)
            end

            rootDescription:CreateButton(L.MENU_UNTRACK or "Stop Watching", function()
                UntrackMismatchedQuest(qInfo)
            end)

            local canShare = (playerHasQuest and qInfo.questID and qInfo.questID < 99999)
            if not canShare then
                for _, b in ipairs(bots) do
                    if qInfo.memberStates and qInfo.memberStates[b.short] then
                        canShare = true
                        break
                    end
                end
            end
            local shareBtn = rootDescription:CreateButton(L.MENU_SHARE or "Share with Bot", function()
                ShareQuestBidirectional(qInfo)
                if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.5) end
            end)
            if not canShare and shareBtn and shareBtn.SetEnabled then
                shareBtn:SetEnabled(false)
            end

            local holders = {}
            for _, b in ipairs(bots) do
                if qInfo.memberStates and qInfo.memberStates[b.short] then
                    table.insert(holders, b)
                end
            end
            local canDropSelf = (playerHasQuest and qInfo.questID and qInfo.questID < 99999)
            local canDropBots = (#holders > 0 and qInfo.link ~= nil)
            local dropBtn = rootDescription:CreateButton(L.MENU_DROP or "Abandon", function()
                if canDropSelf and BotQuestSync_AbandonPlayerQuest then
                    BotQuestSync_ConfirmAbandon({
                        title = qInfo.displayTitle,
                        mode = "self",
                        onAccept = function()
                            BotQuestSync_AbandonPlayerQuest(qInfo.questID)
                            RebuildMismatches()
                            if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                        end
                    })
                end
            end)
            if canDropBots then
                dropBtn:CreateButton("|cffff6666" .. (L.MENU_DROP_ALL or "For all") .. "|r", function()
                    BotQuestSync_ConfirmAbandon({
                        title = qInfo.displayTitle,
                        mode = "all_bots",
                        onAccept = function()
                            for idx, b in ipairs(holders) do
                                C_Timer.After((idx - 1) * 0.15, function()
                                    if not IsInGroup() then return end
                                    SendDropQuestToBot(b, qInfo)
                                    if idx == #holders then
                                        RebuildMismatches()
                                        if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                                    end
                                end)
                            end
                        end
                    })
                end)
                for _, b in ipairs(holders) do
                    dropBtn:CreateButton(BQS_FormatCharName(b.full or b.short, "menus"), function()
                        BotQuestSync_ConfirmAbandon({
                            title = qInfo.displayTitle,
                            mode = "bots",
                            bots = { b },
                            onAccept = function()
                                SendDropQuestToBot(b, qInfo)
                                RebuildMismatches()
                                if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                            end
                        })
                    end)
                end
            elseif not canDropSelf and dropBtn and dropBtn.SetEnabled then
                dropBtn:SetEnabled(false)
            end

            local hasRewardChoices = (qInfo.questID and type(BotQuestSync_QuestChoices) == "table" and BotQuestSync_QuestChoices[qInfo.questID] ~= nil)
            local rewardBtn = rootDescription:CreateButton(L.MENU_BOT_REWARD or "Bot reward", function()
                if BotQuestSync_OpenRewardsWindow then
                    BotQuestSync_OpenRewardsWindow(qInfo.questID)
                end
            end)
            if not hasRewardChoices and rewardBtn and rewardBtn.SetEnabled then
                rewardBtn:SetEnabled(false)
            end
        end)
    else
        LegacyContextQuestInfo = qInfo
        LegacyContextMenuOpts = opts
        ToggleDropDownMenu(1, nil, LegacyContextMenuFrame, "cursor", 0, 0)
    end
end

BotQuestSync_ShowMismatchedQuestMenu = ShowMismatchedQuestMenu

local function GetQuestLevelInfo(questID)
    if not questID or questID == 99999 then
        return "", 1.0, 0.82, 0.0
    end
    local lvl = nil
    if C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
        lvl = C_QuestLog.GetQuestDifficultyLevel(questID)
    end
    if (not lvl or lvl <= 0) and type(BotQuestSync_MapDB) == "table" and BotQuestSync_MapDB[questID] then
        lvl = BotQuestSync_MapDB[questID].lvl
    end
    if lvl and lvl > 0 then
        local color = GetQuestDifficultyColor and GetQuestDifficultyColor(lvl)
        if color and color.r and color.g and color.b then
            return "[" .. lvl .. "] ", color.r, color.g, color.b
        end
        return "[" .. lvl .. "] ", 1.0, 0.82, 0.0
    end
    return "", 1.0, 0.82, 0.0
end

BotQuestSync_API = {
    GetAllMismatched = function() return AllMismatchedQuests end,
    GetGroupBots = function() return GetGroupBots() end,
    GetMyName = function() return CleanName(UnitName("player")) end,
    GetProgressCache = function() return QuestProgressCache end,
    GetQuestLevelInfo = function(qID) return GetQuestLevelInfo(qID) end,
    IsFocused = function(qInfo) return qInfo ~= nil and FocusedMismatchedUniqueKey ~= nil and FocusedMismatchedUniqueKey == qInfo.uniqueKey end,
    ToggleFocus = function(qInfo) SetMismatchedFocus(qInfo) end,
    OpenMap = function(qInfo) OpenQuestOnWorldMap(qInfo) end,
    ShareQuest = function(qInfo)
        ShareQuestBidirectional(qInfo)
        if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.5) end
    end,
    ToggleTrack = function(qInfo)
        if not qInfo or not qInfo.uniqueKey then return end
        if HiddenMismatchedQuests[qInfo.uniqueKey] then
            HiddenMismatchedQuests[qInfo.uniqueKey] = nil
        else
            HiddenMismatchedQuests[qInfo.uniqueKey] = qInfo.stateSig or ""
        end
        RebuildMismatches()
    end,
    AbandonForAll = function(qInfo)
        if not qInfo then return end
        local bots = GetGroupBots()
        local holders = {}
        for _, b in ipairs(bots) do
            if qInfo.memberStates and qInfo.memberStates[b.short] then
                table.insert(holders, b)
            end
        end
        if #holders == 0 then return end
        BotQuestSync_ConfirmAbandon({
            title = qInfo.displayTitle,
            mode = "all_bots",
            onAccept = function()
                for idx, b in ipairs(holders) do
                    C_Timer.After((idx - 1) * 0.15, function()
                        if not IsInGroup() then return end
                        SendDropQuestToBot(b, qInfo)
                        if idx == #holders then
                            RebuildMismatches()
                            if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                        end
                    end)
                end
            end
        })
    end,
    GetLocalTitle = function(qID, fb) return GetLocalTitleByQuestID(qID, fb) end,
    SafeGetQuestLink = function(qID, fb) return SafeGetQuestLink(qID, fb) end,
    GetHoverDelay = function() return GetSetting("hoverDelay") or 0.2 end,
    IsHideMissingInTooltip = function() return GetSetting("hideMissingInTooltip") and true or false end,
    QueryQuestProgress = function(qID, qLink) QuerySingleQuestFast(qID, qLink) end,
}

local Rows = {}
local function GetRow(index)
    if not Rows[index] then
        local btn = CreateFrame("Button", nil, SyncFrame)
        btn:SetWidth(246)
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        btn.itemBtn = CreateFrame("Button", "BotQuestSyncTrackerItemBtn" .. index, btn, "SecureActionButtonTemplate")
        btn.itemBtn:SetSize(26, 26)
        btn.itemBtn:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
        btn.itemBtn:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonUp")
        btn.itemBtn:SetAttribute("type1", "item")
        btn.itemBtn:Hide()

        btn.itemBtn.icon = btn.itemBtn:CreateTexture(nil, "BORDER")
        btn.itemBtn.icon:SetAllPoints()

        local normTex = btn.itemBtn:CreateTexture(nil, "ARTWORK")
        if normTex.SetAtlas then
            normTex:SetAtlas("UI-QuestTrackerButton-QuestItem-Frame", false)
        else
            normTex:SetTexture("Interface\\Buttons\\UI-Quickslot2")
        end
        normTex:SetSize(42, 42)
        normTex:SetPoint("CENTER", 0, 0)
        btn.itemBtn:SetNormalTexture(normTex)

        local pushTex = btn.itemBtn:CreateTexture(nil, "ARTWORK")
        pushTex:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
        pushTex:SetAllPoints()
        btn.itemBtn:SetPushedTexture(pushTex)

        local hlTex = btn.itemBtn:CreateTexture(nil, "HIGHLIGHT")
        hlTex:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        hlTex:SetBlendMode("ADD")
        hlTex:SetAllPoints()
        btn.itemBtn:SetHighlightTexture(hlTex)

        btn.itemBtn.Cooldown = CreateFrame("Cooldown", "BotQuestSyncTrackerItemBtn" .. index .. "Cooldown", btn.itemBtn, "CooldownFrameTemplate")
        btn.itemBtn.Cooldown:SetAllPoints()

        btn.itemBtn:SetScript("OnEnter", function(self)
            if self.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_NONE")
                GameTooltip:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", 5, 0)
                GameTooltip:SetItemByID(self.itemID)
                GameTooltip:Show()
            end
        end)
        btn.itemBtn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        btn.itemBtn:SetScript("PostClick", function(self, button, down)
            if not self.questInfo or not self.itemID then return end
            if button == "RightButton" and not down then
                ShowQuestItemContextMenu(self, self.questInfo, self.itemID)
            elseif button == "LeftButton" and down then
                UseQuestItemWithGroupBots(self.questInfo, self.itemID)
            end
        end)

        btn.textRightAnchor = btn:CreateTexture(nil, "BACKGROUND")
        btn.textRightAnchor:SetSize(1, 1)
        btn.textRightAnchor:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, 0)

        btn.title = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.title:SetPoint("TOPLEFT", btn, "TOPLEFT", 20, 0)
        btn.title:SetPoint("RIGHT", btn.textRightAnchor, "LEFT", 0, 0)
        btn.title:SetJustifyH("LEFT")

        btn.owners = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        btn.owners:SetPoint("TOPLEFT", btn.title, "BOTTOMLEFT", 0, -3)
        btn.owners:SetPoint("RIGHT", btn.textRightAnchor, "LEFT", 0, 0)
        btn.owners:SetJustifyH("LEFT")

        btn.poiBtn = CreateFrame("Button", nil, btn)
        btn.poiBtn:SetSize(32, 32)
        btn.poiBtn:SetHitRectInsets(5, 5, 5, 5)
        btn.poiBtn:SetPoint("TOPRIGHT", btn.title, "TOPLEFT", 0, 10)

        btn.poiBtn.outerGlow = btn.poiBtn:CreateTexture(nil, "BACKGROUND", nil, -2)
        btn.poiBtn.outerGlow:SetSize(64, 64)
        btn.poiBtn.outerGlow:SetPoint("CENTER", 0, 0)
        if btn.poiBtn.outerGlow.SetAtlas then
            btn.poiBtn.outerGlow:SetAtlas("UI-QuestPoi-OuterGlow", false)
        end
        btn.poiBtn.outerGlow:Hide()

        btn.poiBtn.bg = btn.poiBtn:CreateTexture(nil, "BACKGROUND", nil, 0)
        btn.poiBtn.bg:SetSize(32, 32)
        btn.poiBtn.bg:SetPoint("CENTER", 0, 0)
        if btn.poiBtn.bg.SetAtlas then
            btn.poiBtn.bg:SetAtlas("UI-QuestPoi-QuestNumber", false)
        end

        btn.poiBtn.symbol = btn.poiBtn:CreateTexture(nil, "ARTWORK", nil, 2)
        btn.poiBtn.symbol:SetSize(32, 32)
        btn.poiBtn.symbol:SetPoint("CENTER", 0, 0)

        btn.poiBtn.hoverRing = btn.poiBtn:CreateTexture(nil, "ARTWORK", nil, 3)
        btn.poiBtn.hoverRing:SetSize(32, 32)
        btn.poiBtn.hoverRing:SetPoint("CENTER", 0, 0)
        if btn.poiBtn.hoverRing.SetAtlas then
            btn.poiBtn.hoverRing:SetAtlas("UI-QuestPoi-InnerGlow", false)
        end
        btn.poiBtn.hoverRing:SetBlendMode("ADD")
        btn.poiBtn.hoverRing:SetVertexColor(1.0, 1.0, 1.0, 1.0)
        btn.poiBtn.hoverRing:Hide()

        btn.poiBtn:SetScript("OnEnter", function(self)
            self.hoverRing:Show()
        end)
        btn.poiBtn:SetScript("OnLeave", function(self)
            self.hoverRing:Hide()
        end)

        btn.poiBtn:SetScript("OnClick", function()
            if btn.questInfo then
                SetMismatchedFocus(btn.questInfo)
            end
        end)

        btn:SetScript("OnEnter", function(self)
            self.hoverEnteredAt = GetTime()
            if BotQuestSync_ShowMismatchedTrackerTooltip then
                BotQuestSync_ShowMismatchedTrackerTooltip(self)
            elseif self.questLink then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:SetHyperlink(self.questLink)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnUpdate", function(self)
            if GameTooltip:IsOwned(self) and self.questInfo and BotQuestSync_ShowMismatchedTrackerTooltip then
                local delay = (BotQuestSync_API and BotQuestSync_API.GetHoverDelay()) or 0.2
                if self.hoverEnteredAt and (GetTime() - self.hoverEnteredAt) >= delay then
                    if self.questInfo.questID and self.questInfo.questID < 99999 and self.questInfo.link and BotQuestSync_API then
                        BotQuestSync_API.QueryQuestProgress(self.questInfo.questID, self.questInfo.link)
                    end
                end
                BotQuestSync_ShowMismatchedTrackerTooltip(self)
            end
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        btn:SetScript("OnClick", function(self, button)
            if not self.questInfo then return end

            if button == "RightButton" then
                ShowMismatchedQuestMenu(self, self.questInfo)
                return
            end

            if IsShiftKeyDown() then
                local activeChat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
                if activeChat then
                    if self.questLink then
                        if ChatEdit_InsertLink then
                            ChatEdit_InsertLink(self.questLink)
                        else
                            activeChat:Insert(self.questLink)
                        end
                    end
                else
                    UntrackMismatchedQuest(self.questInfo)
                end
                return
            end

            OpenQuestOnWorldMap(self.questInfo)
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

    if FocusedMismatchedUniqueKey then
        local stillExists = false
        for _, qInfo in ipairs(MismatchedList) do
            if qInfo.uniqueKey == FocusedMismatchedUniqueKey then
                stillExists = true
                break
            end
        end
        local isUnifiedMode = ((GetSetting("superTrackMode") or "separate") == "unified")
        local curSuperID = (C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()) or 0
        if not stillExists or (isUnifiedMode and curSuperID > 0 and FocusedMismatchedQuestID == curSuperID) then
            FocusedMismatchedUniqueKey = nil
            FocusedMismatchedQuestID = nil
            BotQuestSync_FocusedQuestID = nil
            SaveMismatchedFocusToDB()
        end
    end

    if isCollapsed then
        StatusText:Hide()
        DotsAnimFrame:Hide()
        SyncFrame:SetHeight(25)
        return
    end

    if #MismatchedList == 0 then
        DotsAnimFrame:Hide()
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
    if isScanning then
        DotsAnimFrame:Show()
    else
        DotsAnimFrame:Hide()
    end

    local titleFontSize = GetSetting("mismatchedFontSize") or 12
    local ownersFontSize = math.max(9.5, titleFontSize - 0.5)
    local isSeparateMode = (GetSetting("superTrackMode") or "separate") == "separate"
    local inCombat = InCombatLockdown and InCombatLockdown()

    local yOffset = -36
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
        row:SetPoint("TOPRIGHT", SyncFrame, "TOPRIGHT", 0, yOffset)
        row.questInfo = qInfo
        row.questLink = qInfo.link
        row.questID = qInfo.questID

        local isFocused = (FocusedMismatchedUniqueKey ~= nil and FocusedMismatchedUniqueKey == qInfo.uniqueKey)
        row.isFocused = isFocused

        if row.title.SetTextScale then
            local _, tBase = row.title:GetFont()
            tBase = (tBase and tBase > 0) and tBase or 12
            row.title:SetTextScale(titleFontSize / tBase)
        end
        if row.owners.SetTextScale then
            local _, oBase = row.owners:GetFont()
            oBase = (oBase and oBase > 0) and oBase or 11
            row.owners:SetTextScale(ownersFontSize / oBase)
        end

        if qInfo.allHoldersDone then
            row.poiBtn.symbol:SetSize(32, 32)
            row.poiBtn.symbol:SetVertexColor(1.0, 1.0, 1.0, 1.0)
            if row.poiBtn.symbol.SetAtlas then
                row.poiBtn.symbol:SetAtlas("UI-QuestIcon-TurnIn-Normal", false)
            end
        else
            row.poiBtn.symbol:SetSize(32, 32)
            row.poiBtn.symbol:SetVertexColor(1.0, 1.0, 1.0, 1.0)
            if row.poiBtn.symbol.SetAtlas then
                if isFocused then
                    row.poiBtn.symbol:SetAtlas("Quest-In-Progress-Icon-brown", false)
                    if not row.poiBtn.symbol:GetAtlas() then
                        row.poiBtn.symbol:SetAtlas("Quest-In-Progress-Icon-yellow", false)
                        row.poiBtn.symbol:SetVertexColor(0.25, 0.12, 0.0, 1.0)
                    end
                else
                    row.poiBtn.symbol:SetAtlas("Quest-In-Progress-Icon-yellow", false)
                end
            end
        end

        if isFocused then
            if row.poiBtn.bg.SetAtlas then
                row.poiBtn.bg:SetAtlas("UI-QuestPoi-QuestNumber-SuperTracked", false)
            end
            local hlCols = BotQuestSync_GetFocusHighlightColors and BotQuestSync_GetFocusHighlightColors()
            local sepColor = GetSetting("separateFocusColor") or "amber"
            local needDesat = isSeparateMode and (sepColor == "red" or sepColor == "silver")
            row.poiBtn.bg:SetDesaturated(needDesat)
            row.poiBtn.outerGlow:SetDesaturated(needDesat)
            if hlCols then
                row.poiBtn.bg:SetVertexColor(hlCols.bg[1], hlCols.bg[2], hlCols.bg[3], 1.0)
                row.poiBtn.outerGlow:SetVertexColor(hlCols.outer[1], hlCols.outer[2], hlCols.outer[3], 1.0)
            else
                row.poiBtn.bg:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                row.poiBtn.outerGlow:SetVertexColor(1.0, 1.0, 1.0, 1.0)
            end
            row.poiBtn.outerGlow:Show()
        else
            if row.poiBtn.bg.SetAtlas then
                row.poiBtn.bg:SetAtlas("UI-QuestPoi-QuestNumber", false)
            end
            row.poiBtn.bg:SetDesaturated(false)
            row.poiBtn.outerGlow:SetDesaturated(false)
            row.poiBtn.bg:SetVertexColor(1.0, 1.0, 1.0, 1.0)
            row.poiBtn.outerGlow:Hide()
        end

        local usableItemID = (not qInfo.allHoldersDone) and GetQuestUsableItemID(qInfo.questID) or nil
        if usableItemID then
            row.itemBtn.itemID = usableItemID
            row.itemBtn.questInfo = qInfo
            if not inCombat then
                row.itemBtn:SetAttribute("type1", "item")
                row.itemBtn:SetAttribute("item1", "item:" .. usableItemID)
                row.itemBtn:Show()
            end
            UpdateQuestItemButtonVisuals(row.itemBtn)
            row.textRightAnchor:ClearAllPoints()
            row.textRightAnchor:SetPoint("TOPRIGHT", row, "TOPRIGHT", -32, 0)
        else
            row.itemBtn.itemID = nil
            row.itemBtn.questInfo = nil
            if not inCombat then
                row.itemBtn:SetAttribute("item1", nil)
                row.itemBtn:Hide()
            end
            row.textRightAnchor:ClearAllPoints()
            row.textRightAnchor:SetPoint("TOPRIGHT", row, "TOPRIGHT", -2, 0)
        end

        local lvlPrefix, r, g, b = GetQuestLevelInfo(qInfo.questID)
        local tagSuffix = ""
        if qInfo.questID and qInfo.questID < 99999 then
            local tagInfo = C_QuestLog and C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(qInfo.questID)
            local tagName = tagInfo and tagInfo.tagName
            if not tagName and GetQuestTagInfo then
                local _, legacyTagName = GetQuestTagInfo(qInfo.questID)
                tagName = legacyTagName
            end
            if tagName and tagName ~= "" then
                tagSuffix = " (" .. tagName .. ")"
            end
        end
        row.titleR, row.titleG, row.titleB = r, g, b
        row.title:SetTextColor(r, g, b)
        row.title:SetText(lvlPrefix .. qInfo.displayTitle .. tagSuffix)

        -- BQS_LASTNAME_REMAINING_SCOPES_V1
        local coloredNames = {}
        for _, memberName in ipairs(allMembers) do
            local dispName = BQS_FormatCharName(memberName, "tracker")
            local state = qInfo.memberStates and qInfo.memberStates[memberName]
            if state == "done" then
                table.insert(coloredNames, "|cff33ff33" .. dispName .. "|r")
            elseif state == "progress" then
                table.insert(coloredNames, "|cffbfbfbf" .. dispName .. "|r")
            else
                table.insert(coloredNames, "|cffff4444" .. dispName .. "|r")
            end
        end

        row.owners:SetText(table.concat(coloredNames, ", "))
        local textBlockH = row.title:GetStringHeight() + row.owners:GetStringHeight() + 13
        local rowHeight = usableItemID and math.max(34, textBlockH) or textBlockH
        row:SetHeight(rowHeight)
        row:Show()
        yOffset = yOffset - rowHeight
    end

    if totalItems > displayCount then
        local hiddenCount = totalItems - displayCount
        MoreText:ClearAllPoints()
        MoreText:SetPoint("TOPLEFT", SyncFrame, "TOPLEFT", 24, yOffset)
        MoreText:SetText(string.format(L.MORE_QUESTS or "...and %d more quests", hiddenCount))
        MoreText:Show()
        yOffset = yOffset - (MoreText:GetStringHeight() + 8)
    end

    SyncFrame:SetHeight(math.abs(yOffset) + 4)
end

local TrackerItemUpdater = CreateFrame("Frame")
TrackerItemUpdater:RegisterEvent("GET_ITEM_INFO_RECEIVED")
TrackerItemUpdater:RegisterEvent("SPELL_UPDATE_COOLDOWN")
TrackerItemUpdater:RegisterEvent("BAG_UPDATE_COOLDOWN")
TrackerItemUpdater:RegisterEvent("PLAYER_REGEN_ENABLED")
TrackerItemUpdater:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        BotQuestSync_UpdateTrackerUI()
        return
    end
    for _, row in ipairs(Rows) do
        if row:IsShown() and row.itemBtn and row.itemBtn:IsShown() then
            UpdateQuestItemButtonVisuals(row.itemBtn)
        end
    end
end)

local function VerifyMismatchedQuestStatuses()
    if not IsInGroup() or #MismatchedList == 0 then return end
    local bots = GetGroupBots()
    if #bots == 0 then return end

    for _, qInfo in ipairs(MismatchedList) do
        local qID = qInfo.questID
        if qID and qID < 99999 and qInfo.link and not IsDeliveryOnlyQuest(qID) then
            local linkCopy = qInfo.link
            local cmd = "q " .. linkCopy
            for _, b in ipairs(bots) do
                local memberSt = qInfo.memberStates and qInfo.memberStates[b.short]
                if memberSt == "progress" and not (QuestProgressCache[qID] and QuestProgressCache[qID][b.short]) then
                    local botShort = b.short
                    local botFull = b.full
                    BotQuestSync_EnqueueWhisper({
                        priority = "low",
                        botShort = botShort,
                        botFull = botFull,
                        cmd = cmd,
                        validate = function()
                            if isScanning or not IsInGroup() then return false end
                            if QuestProgressCache[qID] and QuestProgressCache[qID][botShort] then
                                return false
                            end
                            return true
                        end,
                        onBeforeSend = function(sendNow)
                            ExpectInReply[botShort] = { questID = qID, expire = sendNow + 45 }
                        end
                    })
                end
            end
        end
    end
end

local ScanFinishTimer = nil

local function HasPendingQuestsInQueue()
    for _, item in ipairs(WhisperQueueHigh) do
        if item and item.cmd == "quests" then
            return true
        end
    end
    return false
end

local function FinishFullGroupScan()
    if HasPendingQuestsInQueue() then
        ScheduleScanFinish(2.5)
        return
    end
    isScanning = false
    for botName, qTable in pairs(PendingFullQuestLists) do
        if next(qTable) ~= nil or BotFullQuestLists[botName] == nil then
            BotFullQuestLists[botName] = qTable
        end
    end

    local myQuestsByID = {}
    for _, q in ipairs(GetMyQuestList()) do myQuestsByID[q.questID] = true end
    for _, b in ipairs(GetGroupBots()) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower, data in pairs(bList) do
                local qID = ResolveBestQuestID(enLower, myQuestsByID, data.status == "done")
                local cachedEntry = qID and QuestProgressCache[qID] and QuestProgressCache[qID][b.short]
                if cachedEntry and (cachedEntry.missing or (cachedEntry.isQuestDone and data.status ~= "done")) then
                    BQS_DebugLog(string.format("Сброс устаревшего кэша для %s (квест #%d, статус=%s)", b.short, qID, tostring(data.status)))
                    QuestProgressCache[qID][b.short] = nil
                end
            end
        end
    end

    RebuildMismatches()
    BQS_DebugLog(string.format("Сканирование завершено. Несовпадающих: %d", #MismatchedList))
    VerifyMismatchedQuestStatuses()
end

ScheduleScanFinish = function(delaySec)
    if ScanFinishTimer then ScanFinishTimer:Cancel() end
    ScanFinishTimer = C_Timer.NewTimer(delaySec, FinishFullGroupScan)
end

local function TriggerFullGroupScan()
    if not IsInGroup() then return end
    BQS_DebugLog("Старт сканирования заданий группы...")
    isScanning = true
    wipe(LastQueryTime)
    wipe(LastShareTime)
    BotQuestSync_UpdateTrackerUI()
    RequestAllBotQuests()

    local botsCount = #GetGroupBots()
    local initialWait = math.max(4.5, botsCount * 1.1 + 3.0)
    ScheduleScanFinish(initialWait)
end

function BotQuestSync_TriggerGroupScan()
    TriggerFullGroupScan()
end

local DebouncedScanTimer = nil
TriggerBackgroundScanDebounced = function(delaySec)
    if not IsInGroup() then return end
    if DebouncedScanTimer then DebouncedScanTimer:Cancel() end
    DebouncedScanTimer = C_Timer.NewTimer(delaySec or 1.2, function()
        TriggerFullGroupScan()
    end)
end

RefreshBtn:SetScript("OnClick", function()
    wipe(HiddenMismatchedQuests)
    wipe(QuestProgressCache)
    TriggerFullGroupScan()
end)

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

local function IsValidQuestsListReply(rawMsg, body)
    -- Любая гиперссылка, отличная от квеста (предметы из items, спеллы, таланты, чары), сразу отклоняется
    if rawMsg:find("|H", 1, true) and not rawMsg:find("|Hquest:", 1, true) then
        return false
    end

    local plainLower = BQS_LowerUTF8(body)
    -- Отклоняем сообщения о выборе/подтверждении награды
    if IsRewardConfirmMessage(plainLower) or IsRewardPromptMessage(plainLower) then
        return false
    end

    if IsEmptyQuestLogMessage(plainLower) then
        return true
    end

    -- Должно быть хотя бы одно название в квадратных скобках, но НЕ формат ответа на "q" ("[Title]: progress")
    if not body:find("%[[^%]]+%]") or body:match("^%[[^%]]+%]:") then
        return false
    end

    return true
end

local DirectCollector = CreateFrame("Frame")
DirectCollector:RegisterEvent("ADDON_LOADED")
DirectCollector:RegisterEvent("CHAT_MSG_WHISPER")
DirectCollector:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == "BotQuestSync" then
        BotQuestSyncDB = BotQuestSyncDB or { idToEn = {}, idToLocale = {}, settings = {} }
        local charSt = GetActiveCharStorage()

        BotFullQuestLists = charSt.botFullQuestLists
        QuestProgressCache = charSt.questProgressCache
        HiddenMismatchedQuests = charSt.hiddenMismatchedQuests

        FocusedMismatchedUniqueKey = charSt.focusedUniqueKey
        FocusedMismatchedQuestID = charSt.focusedQuestID
        BotQuestSync_FocusedQuestID = FocusedMismatchedQuestID

        if BotQuestSync_ApplyUILocale then
            BotQuestSync_ApplyUILocale(BotQuestSyncDB.settings.uiLocale or "auto")
        end

        EnsureQuestDictionary()
        if BQS_ClassQuests and BQS_ClassQuests.BackfillManualChains then
            BQS_ClassQuests.BackfillManualChains()
        end
        if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
        if BQS_ClassQuests and BQS_ClassQuests.RefreshHiddenWindow then BQS_ClassQuests.RefreshHiddenWindow() end
        if BotQuestSync_RefreshRewardsWindowUI then BotQuestSync_RefreshRewardsWindowUI() end
            if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
        return
    end

    if event == "CHAT_MSG_WHISPER" then
        local msg, sender = arg1, arg2
        if not msg or not sender then return end
        local cleanSender = CleanName(sender)
        local myShort = CleanName(UnitName("player"))
        if cleanSender == "" or cleanSender == myShort then return end

        local plain = StripColors(msg)
        if IsInventoryOrForeignMessage(msg, plain) then return end

        local body = StripAlsoSuffix(plain):gsub("：", ":")
        local targets = ExtractTargetBots(cleanSender, plain)
        local now = GetTime()

        if (ExpectUseReplyUntil[cleanSender] and now <= ExpectUseReplyUntil[cleanSender]) then
            return
        end
        for _, botName in ipairs(targets) do
            if ExpectUseReplyUntil[botName] and now <= ExpectUseReplyUntil[botName] then
                return
            end
        end

        local activeSession = nil
        local pauseExtra = math.max(0, WhisperQueuePausedUntil - now)
        for _, botName in ipairs(targets) do
            local expScan = ExpectFullScanFrom[botName]
            if expScan and now <= (expScan.expire + pauseExtra) and expScan.session == ScanSessionID then
                activeSession = expScan.session
                expScan.expire = now + 4.0
            end
        end

        if not activeSession then return end
        if not IsValidQuestsListReply(msg, body) then return end

        if isScanning then
            ScheduleScanFinish(3.2)
        end

        local plainLower = body:lower()
        if IsEmptyQuestLogMessage(plainLower) then
            for _, botName in ipairs(targets) do
                PendingFullQuestLists[botName] = {}
                BotFullQuestLists[botName] = {}
                ExpectFullScanFrom[botName] = nil
            end
            RebuildMismatches()
            return
        end

        local foundAny = false
        for bracketContent, afterPart in body:gmatch("%[([^%]]+)%]%s*([^%[]*)") do
            local enTitle = CleanBracketQuestTitle(bracketContent)
            if enTitle ~= "" then
                foundAny = true
                local key = enTitle:lower()
                local statusStr = afterPart and afterPart:lower() or ""
                local hasUnfinished = false
                for cStr, rStr in statusStr:gmatch("(%d+)%s*/%s*(%d+)") do
                    local cNum, rNum = tonumber(cStr), tonumber(rStr)
                    if cNum and rNum and rNum > 0 and cNum < rNum then
                        hasUnfinished = true
                        break
                    end
                end
                local isDone = (not hasUnfinished) and IsDoneKeyword(statusStr)

                for _, botName in ipairs(targets) do
                    PendingFullQuestLists[botName] = PendingFullQuestLists[botName] or {}
                    PendingFullQuestLists[botName][key] = {
                        title = enTitle,
                        status = isDone and "done" or "progress"
                    }
                    BotFullQuestLists[botName] = BotFullQuestLists[botName] or {}
                    BotFullQuestLists[botName][key] = PendingFullQuestLists[botName][key]
                end
            end
        end

        if foundAny then
            RebuildMismatches()
        end
    end
end)

---------------------------------------БЛОК-6---------------------------------------

;(function()

local OptionsPanel = CreateFrame("Frame", "BotQuestSyncOptionsPanel", UIParent)
OptionsPanel.name = "BotQuestSync"

local MainScroll = CreateFrame("ScrollFrame", "BotQuestSyncMainScrollFrame", OptionsPanel, "UIPanelScrollFrameTemplate")
MainScroll:SetPoint("TOPLEFT", OptionsPanel, "TOPLEFT", 0, -4)
MainScroll:SetPoint("BOTTOMRIGHT", OptionsPanel, "BOTTOMRIGHT", -26, 4)

local MainContent = CreateFrame("Frame", nil, MainScroll)
MainContent:SetSize(610, 900)
MainScroll:SetScrollChild(MainContent)

local function BQS_ApplyQuestieGroupBox(parent, x, y, w, h, titleText)
    local lbl = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 8, y)
    lbl:SetTextColor(1.0, 0.82, 0.0)
    lbl:SetText(titleText or "")

    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 16)
    box:SetSize(w, h)
    box:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    box:SetBackdropColor(0.06, 0.06, 0.06, 0.35)
    box:SetBackdropBorderColor(0.42, 0.38, 0.30, 0.85)
    return lbl, box
end

local function BQS_FormatQuestieHeader(addonName, subTitle)
    return "|cffffd100" .. addonName .. "|r  |cff999999•|r  |cffffd100" .. string.upper(subTitle or "") .. "|r"
end
local OptTitle = MainContent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
OptTitle:SetPoint("TOPLEFT", 16, -14)
OptTitle:SetText(L.OPT_TITLE or "BotQuestSync")

local OptSub = MainContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
OptSub:SetPoint("TOPLEFT", OptTitle, "BOTTOMLEFT", 0, -6)
OptSub:SetJustifyH("LEFT")
OptSub:SetText(L.OPT_SUBTITLE or "")

local LocaleLabel = MainContent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
LocaleLabel:SetPoint("TOPLEFT", 350, -14)
LocaleLabel:SetText(L.OPT_UI_LOCALE or "Addon interface language:")

-- BQS_AUDIT_NO_GLOBAL_DD_TAINT
local BQS_DropdownCapture = nil
local function UIDropDownMenu_AddButton(info, level)
    if BQS_DropdownCapture then
        if info then
            local copy = {}
            for k, v in pairs(info) do copy[k] = v end
            BQS_DropdownCapture[#BQS_DropdownCapture + 1] = copy
        end
        return
    end
    return _G.UIDropDownMenu_AddButton(info, level)
end
local LocaleDD = CreateFrame("Frame", "BotQuestSyncUILocaleDropdown", MainContent, "UIDropDownMenuTemplate")
LocaleDD:SetPoint("TOPLEFT", LocaleLabel, "BOTTOMLEFT", -16, -2)
UIDropDownMenu_SetWidth(LocaleDD, 180)

local function GetUILocaleDisplayName(code)
    if not code or code == "auto" then
        return L.OPT_UI_LOCALE_AUTO or "Auto (Client language)"
    end
    for _, item in ipairs(BotQuestSync_SupportedUILocales or {}) do
        if item.code == code then
            return item.label or code
        end
    end
    return code
end

local function SyncUILocaleDropdown()
    local cur = GetSetting("uiLocale") or "auto"
    UIDropDownMenu_SetText(LocaleDD, GetUILocaleDisplayName(cur))
end
SyncUILocaleDropdown()

UIDropDownMenu_Initialize(LocaleDD, function(self, level)
    for _, item in ipairs(BotQuestSync_SupportedUILocales or {}) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = GetUILocaleDisplayName(item.code)
        info.checked = ((GetSetting("uiLocale") or "auto") == item.code)
        info.func = function()
            BotQuestSyncDB = BotQuestSyncDB or {}
            BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
            BotQuestSyncDB.settings.uiLocale = item.code
            if BotQuestSync_ApplyUILocale then
                BotQuestSync_ApplyUILocale(item.code)
            end
            SyncUILocaleDropdown()
            if HeaderText then HeaderText:SetText(L.HEADER_MISMATCHED or "Mismatched Quests") end
            if BotQuestSync_UpdateMapLog then BotQuestSync_UpdateMapLog() end -- BQS_AUDIT_FIX_1
            if SyncFrame then BQS_AutoFitContainer(SyncFrame) end
            if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
            if BotQuestSync_RefreshOptionsUI then BotQuestSync_RefreshOptionsUI() end
            if BQS_ClassQuests and BQS_ClassQuests.RefreshHiddenWindow then BQS_ClassQuests.RefreshHiddenWindow() end
            if BotQuestSync_RefreshRewardsWindowUI then BotQuestSync_RefreshRewardsWindowUI() end
            if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
        end
        UIDropDownMenu_AddButton(info, level)
    end
end)

local OptionRefreshers = {}

table.insert(OptionRefreshers, function()
    OptTitle:SetText(L.OPT_TITLE or "BotQuestSync")
    OptSub:SetText(L.OPT_SUBTITLE or "")
    LocaleLabel:SetText(L.OPT_UI_LOCALE or "Addon interface language:")
    SyncUILocaleDropdown()
    if _G["BotQuestSyncCooldownSliderLow"] then _G["BotQuestSyncCooldownSliderLow"]:SetText(string.format(L.SEC_LOW or "%d sec", 5)) end
    if _G["BotQuestSyncCooldownSliderHigh"] then _G["BotQuestSyncCooldownSliderHigh"]:SetText(string.format(L.SEC_HIGH or "%d sec", 60)) end
    if _G["BotQuestSyncDelaySliderLow"] then _G["BotQuestSyncDelaySliderLow"]:SetText(string.format(L.SEC_DEC_LOW or "%.1f sec", 0.1)) end
    if _G["BotQuestSyncDelaySliderHigh"] then _G["BotQuestSyncDelaySliderHigh"]:SetText(string.format(L.SEC_DEC_HIGH or "%.1f sec", 1.5)) end
    if _G["BotQuestSyncOptShowLastNamesText"] then _G["BotQuestSyncOptShowLastNamesText"]:SetText(L.OPT_SHOW_LAST_NAMES or "Show character last names in quest log and details") end
    if _G["BotQuestSyncOptFixBlizzItemPressText"] then _G["BotQuestSyncOptFixBlizzItemPressText"]:SetText(L.OPT_FIX_BLIZZ_ITEM_PRESS or "Fix quest item press animation in standard tracker") end
    if _G["BotQuestSyncOptAutoScanLoginText"] then _G["BotQuestSyncOptAutoScanLoginText"]:SetText(L.OPT_AUTO_SCAN_LOGIN or "Auto-sync quests on login / reload") end
    if _G["BotQuestSyncOptDebugModeText"] then _G["BotQuestSyncOptDebugModeText"]:SetText(L.OPT_DEBUG_MODE or "Debug mode") end
    if _G["BotQuestSyncOptShowClassQuestsText"] then _G["BotQuestSyncOptShowClassQuestsText"]:SetText(L.OPT_SHOW_CLASS_QUESTS or "Show available class quests on World Map & Minimap") end
    if _G["BotQuestSyncOptHideOwnClassQuestieText"] then _G["BotQuestSyncOptHideOwnClassQuestieText"]:SetText(L.OPT_HIDE_OWN_CLASS_QUESTIE or "Hide my own class when Questie is enabled (avoids duplicate pins)") end
    if _G["BotQuestSyncOptClassModeAutoText"] then _G["BotQuestSyncOptClassModeAutoText"]:SetText(L.OPT_CLASS_MODE_AUTO or "Auto (match current party classes & races)") end
    if _G["BotQuestSyncOptClassModeManualText"] then _G["BotQuestSyncOptClassModeManualText"]:SetText(L.OPT_CLASS_MODE_MANUAL or "Manual (selected classes below)") end
end)

local function CreateSectionHeader(titleText, yOffset, parent)
    local target = parent or MainContent
    local header = target:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOPLEFT", 16, yOffset)
    header:SetTextColor(1.0, 0.82, 0.0)
    header:SetText(titleText)

    local line = target:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -4)
    line:SetPoint("RIGHT", target, "RIGHT", -16, 0)
    line:SetColorTexture(1.0, 0.82, 0.0, 0.35)
    return header
end

local function CreateCheckbox(name, label, key, yOffset, onToggle, parent)
    local target = parent or MainContent
    local cb = CreateFrame("CheckButton", name, target, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 20, yOffset)
    _G[name .. "Text"]:SetText(label)

    local function syncState()
        cb:SetChecked(GetSetting(key) and true or false)
    end
    syncState()
    table.insert(OptionRefreshers, syncState)

    cb:SetScript("OnShow", syncState)
    cb:SetScript("OnClick", function(self)
        BotQuestSyncDB = BotQuestSyncDB or {}
        BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
        BotQuestSyncDB.settings[key] = self:GetChecked() and true or false
        if onToggle then onToggle() end
    end)
    return cb
end

-- Секция 1: Подсказка при наведении (прогресс задания)
local HdrTooltip = CreateSectionHeader(L.OPT_SEC_TOOLTIP or "Quest Tooltip (Hover Progress)", -68)
table.insert(OptionRefreshers, function() HdrTooltip:SetText(L.OPT_SEC_TOOLTIP or "Quest Tooltip (Hover Progress)") end)

local CbAutoQuery = CreateCheckbox("BotQuestSyncOptAutoQuery", L.OPT_AUTO_QUERY, "autoQueryOnHover", -92)
local CbAutoShare = CreateCheckbox("BotQuestSyncOptAutoShare", L.OPT_AUTO_SHARE, "autoShareOnHover", -118)
local CbHideMissing = CreateCheckbox("BotQuestSyncOptHideMissingTip", L.OPT_HIDE_MISSING_TIP, "hideMissingInTooltip", -144)
table.insert(OptionRefreshers, function()
    _G["BotQuestSyncOptAutoQueryText"]:SetText(L.OPT_AUTO_QUERY)
    _G["BotQuestSyncOptAutoShareText"]:SetText(L.OPT_AUTO_SHARE)
    _G["BotQuestSyncOptHideMissingTipText"]:SetText(L.OPT_HIDE_MISSING_TIP)
end)
local CooldownSlider = CreateFrame("Slider", "BotQuestSyncCooldownSlider", MainContent, "OptionsSliderTemplate")
CooldownSlider:SetPoint("TOPLEFT", 24, -188)
CooldownSlider:SetWidth(270)
CooldownSlider:SetMinMaxValues(5, 60)
CooldownSlider:SetValueStep(1)
CooldownSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncCooldownSliderLow"]:SetText(string.format(L.SEC_LOW or "%d sec", 5))
_G["BotQuestSyncCooldownSliderHigh"]:SetText(string.format(L.SEC_HIGH or "%d sec", 60))

local function SyncCooldownSlider()
    local val = GetSetting("queryCooldown") or 8
    CooldownSlider._bqsSyncing = true
    CooldownSlider:SetValue(val)
    CooldownSlider._bqsSyncing = false
    _G["BotQuestSyncCooldownSliderText"]:SetText(string.format(L.OPT_COOLDOWN or "Quest re-query cooldown: %d sec.", val))
end
SyncCooldownSlider()
table.insert(OptionRefreshers, SyncCooldownSlider)

CooldownSlider:SetScript("OnShow", SyncCooldownSlider)
CooldownSlider:SetScript("OnValueChanged", function(self, value)
    if self._bqsSyncing then return end
    value = math.floor(value + 0.5)
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.queryCooldown = value
    _G["BotQuestSyncCooldownSliderText"]:SetText(string.format(L.OPT_COOLDOWN or "Quest re-query cooldown: %d sec.", value))
end)

local DelaySlider = CreateFrame("Slider", "BotQuestSyncDelaySlider", MainContent, "OptionsSliderTemplate")
DelaySlider:SetPoint("TOPLEFT", 330, -188)
DelaySlider:SetWidth(270)
DelaySlider:SetMinMaxValues(0.1, 1.5)
DelaySlider:SetValueStep(0.1)
DelaySlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncDelaySliderLow"]:SetText(string.format(L.SEC_DEC_LOW or "%.1f sec", 0.1))
_G["BotQuestSyncDelaySliderHigh"]:SetText(string.format(L.SEC_DEC_HIGH or "%.1f sec", 1.5))

local function SyncDelaySlider()
    local val = GetSetting("hoverDelay") or 0.2
    DelaySlider._bqsSyncing = true
    DelaySlider:SetValue(val)
    DelaySlider._bqsSyncing = false
    _G["BotQuestSyncDelaySliderText"]:SetText(string.format(L.OPT_DELAY or "Mouse hover delay: %.1f sec.", val))
end
SyncDelaySlider()
table.insert(OptionRefreshers, SyncDelaySlider)

DelaySlider:SetScript("OnShow", SyncDelaySlider)
DelaySlider:SetScript("OnValueChanged", function(self, value)
    if self._bqsSyncing then return end
    value = math.floor(value * 10 + 0.5) / 10
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.hoverDelay = value
    _G["BotQuestSyncDelaySliderText"]:SetText(string.format(L.OPT_DELAY or "Mouse hover delay: %.1f sec.", value))
end)

-- Секция 2: Блок «Несовпадающие задания»
local HdrTracker = CreateSectionHeader(L.OPT_SEC_TRACKER or "Mismatched Quests Tracker Block", -238)
table.insert(OptionRefreshers, function() HdrTracker:SetText(L.OPT_SEC_TRACKER or "Mismatched Quests Tracker Block") end)

CreateCheckbox("BotQuestSyncOptAutoScan", L.OPT_AUTO_SCAN, "autoScanOnQuestLog", -262)

table.insert(OptionRefreshers, function()
    _G["BotQuestSyncOptAutoScanText"]:SetText(L.OPT_AUTO_SCAN)
    _G["BotQuestSyncOptHideMatchedText"]:SetText(L.OPT_HIDE_MATCHED)
end)
CreateCheckbox("BotQuestSyncOptHideMatched", L.OPT_HIDE_MATCHED, "hideMatchedBlock", -288, BotQuestSync_UpdateTrackerUI)

local MaxRowsSlider = CreateFrame("Slider", "BotQuestSyncMaxRowsSlider", MainContent, "OptionsSliderTemplate")
MaxRowsSlider:SetPoint("TOPLEFT", 24, -334)
MaxRowsSlider:SetWidth(270)
MaxRowsSlider:SetMinMaxValues(3, 20)
MaxRowsSlider:SetValueStep(1)
MaxRowsSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncMaxRowsSliderLow"]:SetText("3")
_G["BotQuestSyncMaxRowsSliderHigh"]:SetText("20")

local function SyncMaxRowsSlider()
    local val = GetSetting("maxMismatchedRows") or 10
    MaxRowsSlider._bqsSyncing = true
    MaxRowsSlider:SetValue(val)
    MaxRowsSlider._bqsSyncing = false
    _G["BotQuestSyncMaxRowsSliderText"]:SetText(string.format(L.OPT_MAX_ROWS or "Max quests in mismatched list: %d", val))
end
SyncMaxRowsSlider()
table.insert(OptionRefreshers, SyncMaxRowsSlider)

MaxRowsSlider:SetScript("OnShow", SyncMaxRowsSlider)
MaxRowsSlider:SetScript("OnValueChanged", function(self, value)
    if self._bqsSyncing then return end
    value = math.floor(value + 0.5)
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.maxMismatchedRows = value
    _G["BotQuestSyncMaxRowsSliderText"]:SetText(string.format(L.OPT_MAX_ROWS or "Max quests in mismatched list: %d", value))
    BotQuestSync_UpdateTrackerUI()
end)

local ScaleSlider = CreateFrame("Slider", "BotQuestSyncScaleSlider", MainContent, "OptionsSliderTemplate")
ScaleSlider:SetPoint("TOPLEFT", 330, -334)
ScaleSlider:SetWidth(270)
ScaleSlider:SetMinMaxValues(0.8, 1.3)
ScaleSlider:SetValueStep(0.05)
ScaleSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncScaleSliderLow"]:SetText("0.80")
_G["BotQuestSyncScaleSliderHigh"]:SetText("1.30")

local function SyncScaleSlider()
    local val = GetSetting("trackerScale") or 1.0
    ScaleSlider._bqsSyncing = true
    ScaleSlider:SetValue(val)
    ScaleSlider._bqsSyncing = false
    _G["BotQuestSyncScaleSliderText"]:SetText(string.format(L.OPT_SCALE or "Mismatched block scale: %.2f", val))
end
SyncScaleSlider()
table.insert(OptionRefreshers, SyncScaleSlider)

ScaleSlider:SetScript("OnShow", SyncScaleSlider)
ScaleSlider:SetScript("OnValueChanged", function(self, value)
    if self._bqsSyncing then return end
    value = math.floor(value * 20 + 0.5) / 20
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.trackerScale = value
    _G["BotQuestSyncScaleSliderText"]:SetText(string.format(L.OPT_SCALE or "Mismatched block scale: %.2f", value))
    BotQuestSync_UpdateTrackerUI()
end)

local FontSizeSlider = CreateFrame("Slider", "BotQuestSyncFontSizeSlider", MainContent, "OptionsSliderTemplate")
FontSizeSlider:SetPoint("TOPLEFT", 24, -388)
FontSizeSlider:SetWidth(270)
FontSizeSlider:SetMinMaxValues(10, 15)
FontSizeSlider:SetValueStep(0.5)
FontSizeSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncFontSizeSliderLow"]:SetText("10")
_G["BotQuestSyncFontSizeSliderHigh"]:SetText("15")

local function SyncFontSizeSlider()
    local val = GetSetting("mismatchedFontSize") or 12
    FontSizeSlider._bqsSyncing = true
    FontSizeSlider:SetValue(val)
    FontSizeSlider._bqsSyncing = false
    _G["BotQuestSyncFontSizeSliderText"]:SetText(string.format(L.OPT_FONT_SIZE or "Mismatched list font size: %.1f", val))
end
SyncFontSizeSlider()
table.insert(OptionRefreshers, SyncFontSizeSlider)

FontSizeSlider:SetScript("OnShow", SyncFontSizeSlider)
FontSizeSlider:SetScript("OnValueChanged", function(self, value)
    if self._bqsSyncing then return end
    value = math.floor(value * 2 + 0.5) / 2
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.mismatchedFontSize = value
    _G["BotQuestSyncFontSizeSliderText"]:SetText(string.format(L.OPT_FONT_SIZE or "Mismatched list font size: %.1f", value))
    BotQuestSync_UpdateTrackerUI()
end)

local function CreateHDRadioButton(name, parent, labelText, x, y)
    local rb = CreateFrame("CheckButton", name, parent)
    rb:SetSize(18, 18)
    rb:SetPoint("TOPLEFT", x, y)

    local bg = rb:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetAtlas("common-radiobutton-circle", false)
    rb.bg = bg

    local hl = rb:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetAtlas("common-radiobutton-circle", false)
    hl:SetBlendMode("ADD")
    hl:SetAlpha(0.35)

    local dot = rb:CreateTexture(nil, "OVERLAY")
    dot:SetSize(10, 10)
    dot:SetPoint("CENTER", 0, 0)
    dot:SetAtlas("common-radiobutton-dot", false)
    rb:SetCheckedTexture(dot)

    local txt = rb:CreateFontString(name .. "Text", "ARTWORK", "GameFontNormal")
    txt:SetPoint("LEFT", rb, "RIGHT", 6, 0)
    txt:SetText(labelText)
    rb.Text = txt

    rb:SetHitRectInsets(0, -math.max(120, txt:GetStringWidth() + 8), -2, -2)
    return rb
end

local FocusModeLabel = MainContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
FocusModeLabel:SetPoint("TOPLEFT", 22, -432)
FocusModeLabel:SetText(L.OPT_FOCUS_MODE_LABEL or "Quest focus (SuperTrack) mode:")

local RadioFocusSeparate = CreateHDRadioButton("BotQuestSyncFocusRadioSeparate", MainContent, L.OPT_FOCUS_SEPARATE or "Separate pointer (keep Blizzard quest focus)", 24, -450)
local RadioFocusUnified = CreateHDRadioButton("BotQuestSyncFocusRadioUnified", MainContent, L.OPT_FOCUS_UNIFIED or "Unified pointer (sync with standard tracker)", 24, -472)

local FocusColorLabel = MainContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
FocusColorLabel:SetPoint("TOPLEFT", 355, -432)
FocusColorLabel:SetText(L.OPT_FOCUS_COLOR_LABEL or "Separate pointer color:")
table.insert(OptionRefreshers, function()
    FocusModeLabel:SetText(L.OPT_FOCUS_MODE_LABEL or "Quest focus (SuperTrack) mode:")
    if _G["BotQuestSyncFocusRadioSeparateText"] then _G["BotQuestSyncFocusRadioSeparateText"]:SetText(L.OPT_FOCUS_SEPARATE or "Separate pointer (keep Blizzard quest focus)") end
    if _G["BotQuestSyncFocusRadioUnifiedText"] then _G["BotQuestSyncFocusRadioUnifiedText"]:SetText(L.OPT_FOCUS_UNIFIED or "Unified pointer (sync with standard tracker)") end
    FocusColorLabel:SetText(L.OPT_FOCUS_COLOR_LABEL or "Separate pointer color:")
end)

local FocusColorDD = CreateFrame("Frame", "BotQuestSyncFocusColorDropdown", MainContent, "UIDropDownMenuTemplate")
FocusColorDD:SetPoint("TOPLEFT", FocusColorLabel, "BOTTOMLEFT", -16, -2)
UIDropDownMenu_SetWidth(FocusColorDD, 175)
UIDropDownMenu_JustifyText(FocusColorDD, "LEFT")

local FOCUS_COLOR_OPTIONS = {
    { value = "amber",  labelKey = "OPT_FOCUS_COLOR_AMBER",  fallback = "Amber (Gold)", tc = "434:496:58:86",  rgb = "255:140:26" },
    { value = "red",    labelKey = "OPT_FOCUS_COLOR_RED",    fallback = "Red",          tc = "434:496:87:117", rgb = "255:36:36" },
    { value = "silver", labelKey = "OPT_FOCUS_COLOR_SILVER", fallback = "Silver",       tc = "434:496:87:117", rgb = "255:255:255" },
}

local function FormatFocusColorText(val)
    for _, opt in ipairs(FOCUS_COLOR_OPTIONS) do
        if opt.value == val then
            local name = L[opt.labelKey] or opt.fallback
            return string.format("|T4618666:15:16:0:0:512:512:%s:%s|t  %s", opt.tc, opt.rgb, name)
        end
    end
    return val
end

local function SyncFocusColorDropdown()
    local mode = GetSetting("superTrackMode") or "separate"
    local curColor = GetSetting("separateFocusColor") or "amber"
    UIDropDownMenu_SetText(FocusColorDD, FormatFocusColorText(curColor))
    if mode == "separate" then
        UIDropDownMenu_EnableDropDown(FocusColorDD)
        FocusColorLabel:SetTextColor(1.0, 1.0, 1.0)
    else
        UIDropDownMenu_DisableDropDown(FocusColorDD)
        FocusColorLabel:SetTextColor(0.5, 0.5, 0.5)
    end
end
SyncFocusColorDropdown()
table.insert(OptionRefreshers, SyncFocusColorDropdown)

UIDropDownMenu_Initialize(FocusColorDD, function(self, level)
    for _, opt in ipairs(FOCUS_COLOR_OPTIONS) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = FormatFocusColorText(opt.value)
        info.checked = ((GetSetting("separateFocusColor") or "amber") == opt.value)
        info.func = function()
            BotQuestSyncDB = BotQuestSyncDB or {}
            BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
            BotQuestSyncDB.settings.separateFocusColor = opt.value
            SyncFocusColorDropdown()
            if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
            if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
        end
        UIDropDownMenu_AddButton(info, level)
    end
end)

local function SyncFocusModeRadios()
    local mode = GetSetting("superTrackMode") or "separate"
    RadioFocusSeparate:SetChecked(mode == "separate")
    RadioFocusUnified:SetChecked(mode == "unified")
    SyncFocusColorDropdown()
end
SyncFocusModeRadios()
table.insert(OptionRefreshers, SyncFocusModeRadios)

RadioFocusSeparate:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.superTrackMode = "separate"
    SyncFocusModeRadios()
    if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end)

RadioFocusUnified:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.superTrackMode = "unified"
    if FocusedMismatchedUniqueKey and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
        C_SuperTrack.SetSuperTrackedQuestID(0)
    end
    SyncFocusModeRadios()
    if BotQuestSync_UpdateTrackerUI then BotQuestSync_UpdateTrackerUI() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end)

local LAST_NAMES_OPT_LABEL = L.OPT_SHOW_LAST_NAMES or "Show character last names in quest log and details"
-- BQS_MAIN_LASTNAMES_GROUP_V1
BQS_ClassQuests.MainLNUI = {
    hdr = CreateSectionHeader(L.OPT_SEC_LAST_NAMES or "Last Name Display", -824),
    items = {
        { key = "tooltips",    lkey = "OPT_LN_TOOLTIPS",     fb = "Show in tracker tooltips" },
        { key = "tracker",     lkey = "OPT_LN_TRACKER",      fb = "Show in mismatched quests tracker" },
        { key = "questLog",    lkey = "OPT_LN_QUESTLOG",     fb = "Show in quest log and quest details" },
        { key = "rewards",     lkey = "OPT_LN_REWARDS",      fb = "Show in reward selection window" },
        { key = "hiddenClass", lkey = "OPT_LN_HIDDEN_CLASS", fb = "Show in hidden class quests window" },
        { key = "menus",       lkey = "OPT_LN_MENUS",        fb = "Show in context menus and prompts" },
    },
    checks = {},
}
do
    local ui = BQS_ClassQuests.MainLNUI
    local cbAll = CreateFrame("CheckButton", "BotQuestSyncMainLN_all", MainContent, "InterfaceOptionsCheckButtonTemplate")
    cbAll:SetPoint("TOPLEFT", 24, -852)
    _G["BotQuestSyncMainLN_allText"]:SetText(L.OPT_LN_ALL or "Show everywhere")
    ui.cbAll = cbAll

    for idx, it in ipairs(ui.items) do
        local nm = "BotQuestSyncMainLN_" .. it.key
        local cb = CreateFrame("CheckButton", nm, MainContent, "InterfaceOptionsCheckButtonTemplate")
        cb:SetPoint("TOPLEFT", 42, -852 - idx * 25)
        _G[nm .. "Text"]:SetText(L[it.lkey] or it.fb)
        cb.lnDef = it
        ui.checks[idx] = cb
    end

    function ui.sync()
        local sc = BQS_ClassQuests.EnsureLastNameScopes()
        ui.hdr:SetText(L.OPT_SEC_LAST_NAMES or "Last Name Display")
        _G["BotQuestSyncMainLN_allText"]:SetText(L.OPT_LN_ALL or "Show everywhere")
        local allOn = sc.all and true or false
        ui.cbAll:SetChecked(allOn)
        for _, cb in ipairs(ui.checks) do
            local fs = _G[cb:GetName() .. "Text"]
            if fs then
                fs:SetText(L[cb.lnDef.lkey] or cb.lnDef.fb)
                if allOn then fs:SetTextColor(0.55, 0.55, 0.55) else fs:SetTextColor(1, 1, 1) end
            end
            cb:SetChecked(allOn or (sc[cb.lnDef.key] and true or false))
            cb:SetEnabled(not allOn)
            cb:SetAlpha(allOn and 0.55 or 1.0)
        end
    end

    cbAll:SetScript("OnClick", function(self)
        local sc = BQS_ClassQuests.EnsureLastNameScopes()
        sc.all = self:GetChecked() and true or false
        BotQuestSyncDB.settings.showBotLastNames = sc.all
        ui.sync()
        BQS_ClassQuests.RefreshAllLastNameViews()
    end)

    for _, cb in ipairs(ui.checks) do
        cb:SetScript("OnClick", function(self)
            local sc = BQS_ClassQuests.EnsureLastNameScopes()
            sc[self.lnDef.key] = self:GetChecked() and true or false
            ui.sync()
            BQS_ClassQuests.RefreshAllLastNameViews()
        end)
    end

    ui.sync()
    table.insert(OptionRefreshers, ui.sync)
end

local FIX_BLIZZ_PRESS_LABEL = L.OPT_FIX_BLIZZ_ITEM_PRESS or "Fix quest item press animation in standard tracker"
CreateCheckbox("BotQuestSyncOptFixBlizzItemPress", FIX_BLIZZ_PRESS_LABEL, "fixBlizzardItemPress", -528, function()
    if BotQuestSync_ApplyBlizzardItemPressFix then
        BotQuestSync_ApplyBlizzardItemPressFix()
    end
end)

local AUTO_SCAN_LOGIN_LABEL = L.OPT_AUTO_SCAN_LOGIN or "Auto-sync quests on login / reload"
CreateCheckbox("BotQuestSyncOptAutoScanLogin", AUTO_SCAN_LOGIN_LABEL, "autoScanOnLogin", -554)

-- Секция 4: Скорость опроса ботов и защита от мута
local HdrQueueSpeed = CreateSectionHeader(L.OPT_SEC_QUEUE_SPEED or "Bot Query Speed & Anti-Spam", -594)

local RadioQueueStandard = CreateHDRadioButton("BotQuestSyncQueueRadioStandard", MainContent, L.OPT_QUEUE_MODE_STANDARD or "Standard (safe for servers with flood limit)", 24, -618)
local RadioQueueAdaptive = CreateHDRadioButton("BotQuestSyncQueueRadioAdaptive", MainContent, L.OPT_QUEUE_MODE_ADAPTIVE or "Adaptive (calibrated for current server)", 24, -640)

local CalibrateBtn = CreateFrame("Button", "BotQuestSyncCalibrateQueueBtn", MainContent, "UIPanelButtonTemplate")
CalibrateBtn:SetSize(130, 22)
CalibrateBtn:SetPoint("LEFT", RadioQueueAdaptive.Text, "RIGHT", 12, 0)
CalibrateBtn:SetText(L.OPT_QUEUE_CALIBRATE_BTN or "Calibrate")

local CalibrateStatusText = MainContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
CalibrateStatusText:SetPoint("TOPLEFT", 46, -662)
CalibrateStatusText:SetTextColor(0.65, 0.90, 0.65)

local CalibrateHintText = MainContent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
CalibrateHintText:SetPoint("TOPLEFT", 46, -678)
CalibrateHintText:SetWidth(555)
CalibrateHintText:SetJustifyH("LEFT")
CalibrateHintText:SetTextColor(0.85, 0.75, 0.55, 0.9)
CalibrateHintText:SetText(L.OPT_QUEUE_CALIBRATE_HINT or "During calibration (~10-20 sec), bot commands and chat may be temporarily muted by server anti-spam.")

local RadioQueueFast = CreateHDRadioButton("BotQuestSyncQueueRadioFast", MainContent, L.OPT_QUEUE_MODE_FAST or "Fast (for servers with chat flood limit disabled)", 24, -710)

local QueueFastHint = MainContent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
QueueFastHint:SetPoint("TOPLEFT", 46, -732)
QueueFastHint:SetWidth(555)
QueueFastHint:SetJustifyH("LEFT")
QueueFastHint:SetTextColor(1.0, 0.82, 0.0, 0.85)
QueueFastHint:SetText(L.OPT_QUEUE_FAST_HINT or "Tip for server owners: set ChatFlood.MessageCount = 0 in AnoWorld.conf / worldserver.conf to disable chat mute.")

local function SyncQueueSpeedUI()
    local mode = GetSetting("queueSpeedMode") or "standard"
    RadioQueueStandard:SetChecked(mode == "standard")
    RadioQueueAdaptive:SetChecked(mode == "adaptive")
    RadioQueueFast:SetChecked(mode == "fast")

    local isCalibrating = BotQuestSync_IsCalibratingQueue and BotQuestSync_IsCalibratingQueue()
    if mode == "adaptive" and not isCalibrating then
        CalibrateBtn:Enable()
    else
        CalibrateBtn:Disable()
    end

    if isCalibrating then
        CalibrateBtn:SetText(L.OPT_QUEUE_CALIBRATING or "Calibrating...")
        CalibrateStatusText:SetText("")
    else
        CalibrateBtn:SetText(L.OPT_QUEUE_CALIBRATE_BTN or "Calibrate")
        if mode == "adaptive" then
            local realm = GetRealmName() or "Default"
            local savedLow = BotQuestSyncDB and BotQuestSyncDB.adaptiveIntervals and BotQuestSyncDB.adaptiveIntervals[realm]
            local displayLow = (type(savedLow) == "number" and savedLow >= 0.08) and savedLow or 0.95
            CalibrateStatusText:SetText(string.format(L.OPT_QUEUE_ADAPTIVE_VAL or "Calibrated interval: %.2f sec", displayLow))
        else
            CalibrateStatusText:SetText("")
        end
    end
end
SyncQueueSpeedUI()
table.insert(OptionRefreshers, SyncQueueSpeedUI)

CalibrateBtn:SetScript("OnClick", function()
    if BotQuestSync_StartQueueCalibration then
        BotQuestSync_StartQueueCalibration(function()
            SyncQueueSpeedUI()
        end)
    end
end)

RadioQueueStandard:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.queueSpeedMode = "standard"
    SyncQueueSpeedUI()
end)

RadioQueueAdaptive:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.queueSpeedMode = "adaptive"
    SyncQueueSpeedUI()
end)

RadioQueueFast:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.queueSpeedMode = "fast"
    SyncQueueSpeedUI()
end)

local HdrRewardsBlink = CreateSectionHeader(L.OPT_SEC_REWARDS_BLINK or "Reward Button Indicator", -770)
table.insert(OptionRefreshers, function()
    HdrRewardsBlink:SetText(L.OPT_SEC_REWARDS_BLINK or "Reward Button Indicator")
    if _G["BotQuestSyncBlinkRadioGlowText"] then _G["BotQuestSyncBlinkRadioGlowText"]:SetText(L.OPT_REWARDS_BLINK_GLOW or "Yellow icon glow (default)") end
    if _G["BotQuestSyncBlinkRadioWavesText"] then _G["BotQuestSyncBlinkRadioWavesText"]:SetText(L.OPT_REWARDS_BLINK_WAVES or "Radial pulse waves (like on map)") end
end)

local RadioBlinkGlow = CreateHDRadioButton("BotQuestSyncBlinkRadioGlow", MainContent, L.OPT_REWARDS_BLINK_GLOW or "Yellow icon glow (default)", 24, -794)
local RadioBlinkWaves = CreateHDRadioButton("BotQuestSyncBlinkRadioWaves", MainContent, L.OPT_REWARDS_BLINK_WAVES or "Radial pulse waves (like on map)", 24, -816)

local function SyncRewardsBlinkUI()
    local mode = GetSetting("rewardsButtonBlinkMode") or "glow"
    RadioBlinkGlow:SetChecked(mode == "glow")
    RadioBlinkWaves:SetChecked(mode == "waves")
    if BotQuestSync_UpdateRewardsButtonBlink then
        BotQuestSync_UpdateRewardsButtonBlink()
    end
end
SyncRewardsBlinkUI()
table.insert(OptionRefreshers, SyncRewardsBlinkUI)

RadioBlinkGlow:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.rewardsButtonBlinkMode = "glow"
    SyncRewardsBlinkUI()
end)

RadioBlinkWaves:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.rewardsButtonBlinkMode = "waves"
    SyncRewardsBlinkUI()
end)

local ClearCacheBtn = CreateFrame("Button", "BotQuestSyncClearCacheBtn", MainContent, "UIPanelButtonTemplate")
ClearCacheBtn:SetSize(220, 26)
ClearCacheBtn:SetPoint("TOPLEFT", 20, -860)
ClearCacheBtn:SetText(L.OPT_CLEAR_CACHE or "Clear Cache")
table.insert(OptionRefreshers, function() ClearCacheBtn:SetText(L.OPT_CLEAR_CACHE or "Clear Cache") end)
ClearCacheBtn:SetScript("OnClick", function()
    wipe(QuestProgressCache)
    wipe(BotFullQuestLists)
    wipe(PendingFullQuestLists)
    wipe(HiddenMismatchedQuests)
    wipe(LastQueryTime)
    wipe(LastShareTime)
    wipe(UnshareableQuests)
    wipe(MismatchedList)
    wipe(QuestIDToLocalTitle)
    wipe(PendingQuestDataLoads)
    wipe(PendingRewardCommands)
    wipe(PreloadedRewardQuests)

    if BotQuestSyncDB then
        if BotQuestSyncDB.botFullNames then wipe(BotQuestSyncDB.botFullNames) end
        BotQuestSyncDB.idToEn = {}
        BotQuestSyncDB.idToLocale = {}
        BotQuestSyncDB.verifiedEnToId = {}
        if BotQuestSyncDB.perChar then
            wipe(BotQuestSyncDB.perChar)
        end
    end

    DictInitialized = false
    EnsureQuestDictionary()
    BotQuestSync_UpdateTrackerUI()
    print("|cff33ff99" .. (L.OPT_CACHE_CLEARED or "BotQuestSync: Cache cleared.") .. "|r")
end)

local DEBUG_MODE_LABEL = L.OPT_DEBUG_MODE or "Debug mode"
CreateCheckbox("BotQuestSyncOptDebugMode", DEBUG_MODE_LABEL, "debugMode", -922)
BotQuestSyncOptDebugMode:ClearAllPoints()
BotQuestSyncOptDebugMode:SetPoint("LEFT", ClearCacheBtn, "RIGHT", 24, 0)

-- Подстраница настроек: Значки на карте (в стиле Questie)
-- BQS_CLEAN_OPTIONS_LAYOUT_V1
local function BQS_StyleSlider(sl, valFmt, valFunc)
    if not sl then return end
    local nm = sl:GetName() or ""
    if not sl._bqsCleanSlider then
        sl._bqsCleanSlider = true
        if sl.SetBackdrop then sl:SetBackdrop(nil) end
        for _, reg in ipairs({ sl:GetRegions() }) do
            if reg and reg:IsObjectType("Texture") then reg:Hide() end
        end
        local l = sl:CreateTexture(nil, "ARTWORK")
        l:SetAtlas("Minimal_SliderBar_Left", true)
        l:SetPoint("LEFT", sl, "LEFT", 0, 0)
        local r = sl:CreateTexture(nil, "ARTWORK")
        r:SetAtlas("Minimal_SliderBar_Right", true)
        r:SetPoint("RIGHT", sl, "RIGHT", 0, 0)
        local m = sl:CreateTexture(nil, "ARTWORK")
        m:SetAtlas("_Minimal_SliderBar_Middle", false)
        m:SetPoint("LEFT", l, "RIGHT", 0, 0)
        m:SetPoint("RIGHT", r, "LEFT", 0, 0)
        m:SetHeight(l:GetHeight() > 0 and l:GetHeight() or 8)
        local th = sl:GetThumbTexture()
        if th then th:Show(); th:SetAtlas("Minimal_SliderBar_Button", true); th:SetSize(16, 16) end
        sl:SetHeight(17)
        local vfs = sl:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        vfs:SetPoint("TOP", sl, "BOTTOM", 0, -2)
        sl._bqsValFS = vfs
        sl:HookScript("OnValueChanged", function(self, v)
            if self._bqsValFS and self._bqsValFn then
                self._bqsValFS:SetText(string.format(self._bqsValFmt, self._bqsValFn(v)))
            end
        end)
    end
    sl._bqsValFmt, sl._bqsValFn = valFmt, valFunc
    local tfs, lfs, hfs = _G[nm .. "Text"], _G[nm .. "Low"], _G[nm .. "High"]
    if tfs then
        tfs:ClearAllPoints(); tfs:SetPoint("BOTTOM", sl, "TOP", 0, 4)
        tfs:SetFontObject("GameFontNormalSmall2"); tfs:SetTextColor(1.0, 0.82, 0.0)
    end
    if lfs then lfs:SetFontObject("GameFontDisableTiny") end
    if hfs then hfs:SetFontObject("GameFontDisableTiny") end
    if valFunc then sl._bqsValFS:SetText(string.format(valFmt, valFunc(sl:GetValue() or 0))) end
end

local function BQS_StyleWowDropdown(dd, w)
    if not dd then return end
    local nm = dd:GetName()
    if nm then
        for _, part in ipairs({ "Left", "Middle", "Right", "Text", "Button", "Icon" }) do
            local obj = _G[nm .. part]
            if obj and obj.Hide then obj:Hide(); obj:SetAlpha(0) end
        end
    end
    dd:SetSize(w, 26)
    if not dd._bqsWow1Btn then
        local ok, btn = pcall(CreateFrame, "DropdownButton", nil, dd, "WowStyle1DropdownTemplate")
        if ok and btn then
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", dd, "TOPLEFT", 0, 0)
            if btn.SetupMenu then
                btn:SetupMenu(function(_, rootDescription)
                    if type(dd.initialize) ~= "function" then return end
                    local items = {}
                    BQS_DropdownCapture = items
                    pcall(dd.initialize, dd, 1)
                    BQS_DropdownCapture = nil
                    local function syncBtnText()
                        local src = nm and _G[nm .. "Text"]
                        local txt = (src and src:GetText()) or ""
                        if btn.OverrideText then btn:OverrideText(txt)
                        elseif btn.Text and btn.Text.SetText then btn.Text:SetText(txt) end
                    end
                    for _, info in ipairs(items) do
                        local item = info
                        local label = item.text or ""
                        local fn = item.func
                        local isChecked = item.checked
                        if item.notCheckable then
                            rootDescription:CreateButton(label, function()
                                if fn then fn(item, item.arg1, item.arg2, true) end
                                syncBtnText()
                            end)
                        else
                            rootDescription:CreateRadio(label, function()
                                if type(isChecked) == "function" then return isChecked(item) end
                                return isChecked and true or false
                            end, function()
                                if fn then fn(item, item.arg1, item.arg2, true) end
                                syncBtnText()
                            end)
                        end
                    end
                end)
            else
                btn:SetScript("OnClick", function()
                    if ToggleDropDownMenu then ToggleDropDownMenu(1, nil, dd, btn, 0, 0) end
                end)
            end
            dd._bqsWow1Btn = btn
        end
    end
    local btn, src = dd._bqsWow1Btn, nm and _G[nm .. "Text"]
    if btn then
        btn:SetSize(w, 26)
        local txt = (src and src:GetText()) or ""
        if btn.OverrideText then btn:OverrideText(txt)
        elseif btn.Text and btn.Text.SetText then btn.Text:SetText(txt) end
        if btn.Text and btn.Text.SetFontObject then btn.Text:SetFontObject("GameFontHighlight") end
    end
end

local function BQS_EnsureGroupBox(parent, key, y, h)
    parent._bqsCleanBoxes = parent._bqsCleanBoxes or {}
    local bx = parent._bqsCleanBoxes[key]
    if not bx then
        bx = CreateFrame("Frame", nil, parent)
        bx:SetFrameLevel(math.max(1, parent:GetFrameLevel()))
        local ok, ns = pcall(CreateFrame, "Frame", nil, bx, "NineSlicePanelTemplate")
        if ok and ns then
            ns:SetAllPoints(bx); ns:SetAlpha(0.45)
            if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
                pcall(NineSliceUtil.ApplyLayoutByName, ns, "TooltipGluesLayout")
            end
            bx._bqsNS = ns
        end
        parent._bqsCleanBoxes[key] = bx
    end
    local baseLvl = math.max(1, parent:GetFrameLevel())
    bx:SetFrameLevel(baseLvl)
    if bx._bqsNS then bx._bqsNS:SetFrameLevel(baseLvl) end
    bx:ClearAllPoints()
    bx:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y)
    bx:SetSize(586, h)
    return bx
end

local function BQS_SkinChecksAndRadios(root)
    for _, reg in ipairs({ root:GetRegions() }) do
        if reg and reg:IsObjectType("Texture") and (reg:GetHeight() or 0) > 0 and (reg:GetHeight() or 0) <= 1.5 then
            reg:Hide()
        end
    end
    for _, ch in ipairs({ root:GetChildren() }) do
        if ch:IsObjectType("CheckButton") then
            local nm = ch:GetName() or ""
            if nm:find("Radio") or nm:find("ClassMode") then
                ch:SetSize(26, 26)
                if ch.ClearNormalTexture then ch:ClearNormalTexture() end
                if ch.ClearPushedTexture then ch:ClearPushedTexture() end
                if ch.ClearHighlightTexture then ch:ClearHighlightTexture() end
                if not ch.bg then
                    ch.bg = ch:CreateTexture(nil, "BACKGROUND")
                    ch.bg:SetAllPoints()
                end
                ch.bg:SetAtlas("gamepad-flyout-circular-slot-normal", false)
                if not ch._bqsRadioHL then
                    ch:SetHighlightAtlas("common-radiobutton-circle", "ADD")
                    local hl = ch:GetHighlightTexture()
                    if hl then
                        hl:ClearAllPoints()
                        hl:SetAllPoints(ch)
                        hl:SetAlpha(0.35)
                    end
                    ch._bqsRadioHL = true
                end
                local ck = ch:GetCheckedTexture()
                if ck then
                    ck:ClearAllPoints()
                    ck:SetPoint("CENTER", ch, "CENTER", 0, 0)
                    ck:SetSize(19, 19)
                    ck:SetAtlas("common-dropdown-icon-radialtick-yellow", false)
                    ck:SetTexCoord(0, 1, 0, 1)
                end
            else
                local nt = ch:GetNormalTexture()
                if nt then nt:SetAtlas("checkbox-minimal", nil, "TRILINEAR") end
            end
            local fs = ch.Text or (nm ~= "" and _G[nm .. "Text"])
            if fs then
                fs:ClearAllPoints(); fs:SetPoint("LEFT", ch, "RIGHT", 8, 0)
                fs:SetFontObject("GameFontHighlight")
            end
        end
    end
end

local function BQS_AttachMinimalSB(panel, sf, name)
    if not panel or not sf or sf._bqsMinSBAttached then return end
    sf._bqsMinSBAttached = true
    local oldSB = sf.ScrollBar or (sf:GetName() and _G[sf:GetName() .. "ScrollBar"])
    if oldSB then oldSB:Hide(); oldSB:SetAlpha(0); oldSB:EnableMouse(false) end
    local ok, sb = pcall(CreateFrame, "EventFrame", name, panel, "MinimalScrollBar")
    if not ok or not sb then return end
    sb:SetPoint("RIGHT", panel, "RIGHT", -12, 0)
    sb:SetPoint("TOP", panel, "TOP", 0, -36)
    sb:SetPoint("BOTTOM", panel, "BOTTOM", 0, 5)
    sf:ClearAllPoints()
    sf:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -4)
    sf:SetPoint("BOTTOM", panel, "BOTTOM", 0, 4)
    sf:SetPoint("RIGHT", sb, "LEFT", -12, 0)
    local syncing = false
    local function upd()
        if syncing then return end
        local rng = sf:GetVerticalScrollRange() or 0
        if rng <= 1 then sb:Hide(); return end
        sb:Show()
        if sb.SetVisibleExtentPercentage then
            sb:SetVisibleExtentPercentage(math.min(1, math.max(0.05, (sf:GetHeight() or 1) / ((sf:GetHeight() or 1) + rng))))
        end
        syncing = true
        if sb.SetScrollPercentage then sb:SetScrollPercentage(math.min(1, math.max(0, (sf:GetVerticalScroll() or 0) / rng))) end
        syncing = false
    end
    if sb.RegisterCallback then
        sb:RegisterCallback("OnScroll", function(_, pct)
            if syncing then return end
            syncing = true; sf:SetVerticalScroll(pct * (sf:GetVerticalScrollRange() or 0)); syncing = false
        end)
    end
    sf:HookScript("OnScrollRangeChanged", upd)
    sf:HookScript("OnVerticalScroll", upd)
    sf:HookScript("OnSizeChanged", upd)
    panel:HookScript("OnShow", upd)
    upd()
end

-- BQS_STICKY_TAB_HEADERS_V2
function BQS_ClassQuests.AttachLocaleToHeader(bar)
    if not bar then return end
    if MainContent and bar == MainContent._bqsHeaderBar then
        if LocaleLabel then
            LocaleLabel:SetParent(bar)
            LocaleLabel:ClearAllPoints()
            LocaleLabel:SetPoint("TOPLEFT", bar, "TOPLEFT", 422, -8)
            LocaleLabel:SetTextColor(1.0, 0.82, 0.0)
            LocaleLabel:Show()
        end
        if LocaleDD then
            LocaleDD:SetParent(bar)
            LocaleDD:ClearAllPoints()
            LocaleDD:SetPoint("TOPLEFT", bar, "TOPLEFT", 422, -24)
            LocaleDD:SetFrameLevel(bar:GetFrameLevel() + 4)
            BQS_StyleWowDropdown(LocaleDD, 174)
            LocaleDD:Show()
        end
        return
    end
    if not bar._bqsLocaleDD and LocaleDD then
        local lbl = bar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        lbl:SetPoint("TOPLEFT", bar, "TOPLEFT", 422, -8)
        lbl:SetTextColor(1.0, 0.82, 0.0)
        lbl:SetText(LocaleLabel and LocaleLabel:GetText() or "")
        bar._bqsLocaleLbl = lbl

        local dd = CreateFrame("Frame", "BotQuestSyncIconsUILocaleDropdown", bar, "UIDropDownMenuTemplate")
        dd:SetPoint("TOPLEFT", bar, "TOPLEFT", 422, -24)
        dd:SetFrameLevel(bar:GetFrameLevel() + 4)
        BQS_StyleWowDropdown(dd, 174)
        if LocaleDD.initialize then
            UIDropDownMenu_Initialize(dd, LocaleDD.initialize)
        end
        bar._bqsLocaleDD = dd

        table.insert(OptionRefreshers, function()
            if bar._bqsLocaleLbl and LocaleLabel then
                bar._bqsLocaleLbl:SetText(LocaleLabel:GetText() or "")
            end
            if bar._bqsLocaleDD then
                local curLoc = (BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.uiLocale) or "auto"
                local curText = (GetUILocaleDisplayName and GetUILocaleDisplayName(curLoc)) or (UIDropDownMenu_GetText and UIDropDownMenu_GetText(LocaleDD))
                if curText then
                    if UIDropDownMenu_SetText then
                        UIDropDownMenu_SetText(bar._bqsLocaleDD, curText)
                    end
                    local wbtn = bar._bqsLocaleDD._bqsWow1Btn
                    if wbtn then
                        if wbtn.OverrideText then wbtn:OverrideText(curText) end
                        if wbtn.Text and wbtn.Text.SetText then wbtn.Text:SetText(curText) end
                    end
                end
            end
        end)
    end
    if bar._bqsLocaleLbl and LocaleLabel then
        bar._bqsLocaleLbl:SetText(LocaleLabel:GetText() or "")
        bar._bqsLocaleLbl:Show()
    end
    if bar._bqsLocaleDD then
        local curText = UIDropDownMenu_GetText and UIDropDownMenu_GetText(LocaleDD)
        if curText and UIDropDownMenu_SetText then
            UIDropDownMenu_SetText(bar._bqsLocaleDD, curText)
        end
        bar._bqsLocaleDD:Show()
    end
end

local function BQS_SetupHeader(root, tfs, subText)
    local scroll = root and root:GetParent()
    local panel = scroll and scroll:GetParent()
    local bar = root._bqsHeaderBar
    if scroll and panel and not bar then
        bar = CreateFrame("Frame", nil, panel)
        bar:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
        bar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -24, 0)
        -- BQS_HEADER_DUAL_LOCALE_CLIP_V1
        bar:SetHeight(66)
        bar:SetFrameLevel((panel:GetFrameLevel() or 1) + 20)
        -- BQS_QUESTIE_EXACT_DIVIDER_AND_CLIP_V1
        root._bqsHeaderBar = bar

        local clipHost = CreateFrame("Frame", nil, panel)
        clipHost:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
        clipHost:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 8)
        if clipHost.SetClipsChildren then clipHost:SetClipsChildren(true) end
        clipHost:SetFrameLevel((panel:GetFrameLevel() or 1) + 1)
        root._bqsClipHost = clipHost

        scroll:SetParent(clipHost)
        scroll:ClearAllPoints()
        scroll:SetAllPoints(clipHost)
        if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
        if root.SetClipsChildren then root:SetClipsChildren(false) end
        scroll:SetFrameLevel(clipHost:GetFrameLevel())

        -- BQS_DIVIDER_CENTER_NO_SCROLLBAR_V1
        local div = bar:CreateTexture(nil, "BORDER")
        div:SetPoint("TOPLEFT", clipHost, "TOPLEFT", 12, 2)
        div:SetPoint("BOTTOMRIGHT", clipHost, "TOPRIGHT", -12, 0.5)
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Options_HorizontalDivider") then
            div:SetAtlas("Options_HorizontalDivider", true)
        else
            div:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
        end
        if div.SetSnapToPixelGrid then div:SetSnapToPixelGrid(false) end
        if div.SetTexelSnappingBias then div:SetTexelSnappingBias(0) end

        panel:HookScript("OnShow", function()
            BQS_ClassQuests.AttachLocaleToHeader(bar)
        end)
    end
    local host = bar or root
    tfs:SetParent(host)
    tfs:SetFontObject("GameFontNormalHuge")
    tfs:SetWidth(0); tfs:SetHeight(0); tfs:SetJustifyH("LEFT")
    tfs:ClearAllPoints(); tfs:SetPoint("TOPLEFT", host, "TOPLEFT", 20, -10)
    tfs:SetText("BotQuestSync")
    if not root._qBullet then
        root._qBullet = host:CreateFontString(nil, "OVERLAY", "Game13Font")
        root._qBullet:SetPoint("LEFT", tfs, "RIGHT", 6, -1)
        root._qBullet:SetTextColor(0.9, 0.9, 0.9, 1.0); root._qBullet:SetText("•")
        root._qSub = host:CreateFontString(nil, "OVERLAY", "Game13Font")
        root._qSub:SetPoint("LEFT", root._qBullet, "RIGHT", 6, 0)
        root._qSub:SetTextColor(0.9, 0.9, 0.9, 1.0)
    end
    root._qSub:SetText(subText)
    if bar then
        for _, r in ipairs({ root:GetRegions() }) do
            if r ~= tfs and r:GetObjectType() == "FontString" then
                local _, _, _, xOfs, yOfs = r:GetPoint(1)
                if yOfs and yOfs <= -30 and yOfs >= -52 and (xOfs or 0) >= 0 then
                    r:SetParent(bar)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", bar, "TOPLEFT", 20, -38)
                    r:SetWidth(385)
                    r:SetJustifyH("LEFT")
                end
            end
        end
        if panel:IsShown() then
            BQS_ClassQuests.AttachLocaleToHeader(bar)
        end
    end
end

-- BQS_SHIFT_CONTENT_BELOW_STICKY_BAR_V1
-- BQS_ALL_GAPS_EXACT_28_V1
local function BQS_ApplyCleanMainLayout()
    local genSub = L.OPT_SEC_GENERAL or L.OPT_TITLE or "General"
    BQS_SetupHeader(MainContent, OptTitle, genSub)
    if MainContent._bqsHeaderBar then
        OptSub:SetParent(MainContent._bqsHeaderBar)
        OptSub:ClearAllPoints()
        OptSub:SetPoint("TOPLEFT", MainContent._bqsHeaderBar, "TOPLEFT", 20, -38)
        OptSub:SetWidth(385)
        OptSub:SetJustifyH("LEFT")
        BQS_ClassQuests.AttachLocaleToHeader(MainContent._bqsHeaderBar)
    end
    BQS_SkinChecksAndRadios(MainContent)

    BQS_EnsureGroupBox(MainContent, 1, -104, 158)
    HdrTooltip:ClearAllPoints(); HdrTooltip:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 20, -86)
    CbAutoQuery:ClearAllPoints(); CbAutoQuery:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -114)
    CbAutoShare:ClearAllPoints(); CbAutoShare:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -140)
    CbHideMissing:ClearAllPoints(); CbHideMissing:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -166)
    CooldownSlider:ClearAllPoints(); CooldownSlider:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 28, -218); CooldownSlider:SetWidth(258)
    DelaySlider:ClearAllPoints(); DelaySlider:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 322, -218); DelaySlider:SetWidth(258)
    BQS_StyleSlider(CooldownSlider, "%d", function(v) return math.floor(v + 0.5) end)
    BQS_StyleSlider(DelaySlider, "%.1f", function(v) return math.floor(v * 10 + 0.5) / 10 end)

    BQS_EnsureGroupBox(MainContent, 2, -290, 360)
    HdrTracker:ClearAllPoints(); HdrTracker:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 20, -272)
    BotQuestSyncOptAutoScan:ClearAllPoints(); BotQuestSyncOptAutoScan:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -300)
    BotQuestSyncOptHideMatched:ClearAllPoints(); BotQuestSyncOptHideMatched:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -326)
    MaxRowsSlider:ClearAllPoints(); MaxRowsSlider:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 28, -378); MaxRowsSlider:SetWidth(258)
    ScaleSlider:ClearAllPoints(); ScaleSlider:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 322, -378); ScaleSlider:SetWidth(258)
    FontSizeSlider:ClearAllPoints(); FontSizeSlider:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 28, -434); FontSizeSlider:SetWidth(258)
    BQS_StyleSlider(MaxRowsSlider, "%d", function(v) return math.floor(v + 0.5) end)
    BQS_StyleSlider(ScaleSlider, "%.2f", function(v) return math.floor(v * 20 + 0.5) / 20 end)
    BQS_StyleSlider(FontSizeSlider, "%.1f", function(v) return math.floor(v * 2 + 0.5) / 2 end)
    FocusModeLabel:ClearAllPoints(); FocusModeLabel:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -482)
    RadioFocusSeparate:ClearAllPoints(); RadioFocusSeparate:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -502)
    RadioFocusSeparate.Text:SetWidth(330); RadioFocusSeparate.Text:SetWordWrap(false)
    RadioFocusUnified:ClearAllPoints(); RadioFocusUnified:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -528)
    RadioFocusUnified.Text:SetWidth(330); RadioFocusUnified.Text:SetWordWrap(false)
    FocusColorLabel:ClearAllPoints(); FocusColorLabel:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 394, -482); FocusColorLabel:SetFontObject("GameFontNormalSmall")
    FocusColorDD:ClearAllPoints(); FocusColorDD:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 394, -502)
    BQS_StyleWowDropdown(FocusColorDD, 186)
    BotQuestSyncOptFixBlizzItemPress:ClearAllPoints(); BotQuestSyncOptFixBlizzItemPress:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -562)
    BotQuestSyncOptAutoScanLogin:ClearAllPoints(); BotQuestSyncOptAutoScanLogin:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -588)

    -- BQS_QUEUE_BOX_TALL_GAP28_V1
    BQS_EnsureGroupBox(MainContent, 3, -678, 174)
    HdrQueueSpeed:ClearAllPoints(); HdrQueueSpeed:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 20, -660)
    RadioQueueStandard:ClearAllPoints(); RadioQueueStandard:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -688)
    RadioQueueAdaptive:ClearAllPoints(); RadioQueueAdaptive:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -714)
    CalibrateBtn:ClearAllPoints(); CalibrateBtn:SetPoint("TOPRIGHT", MainContent, "TOPLEFT", 584, -713)
    CalibrateStatusText:ClearAllPoints(); CalibrateStatusText:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 54, -738)
    CalibrateHintText:ClearAllPoints(); CalibrateHintText:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 54, -754); CalibrateHintText:SetWidth(526)
    RadioQueueFast:ClearAllPoints(); RadioQueueFast:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -780)
    QueueFastHint:ClearAllPoints(); QueueFastHint:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 54, -804); QueueFastHint:SetWidth(526)

    BQS_EnsureGroupBox(MainContent, 5, -880, 204)
    if BQS_ClassQuests.MainLNUI then
        BQS_ClassQuests.MainLNUI.hdr:ClearAllPoints()
        BQS_ClassQuests.MainLNUI.hdr:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 20, -862)
        BQS_ClassQuests.MainLNUI.cbAll:ClearAllPoints()
        BQS_ClassQuests.MainLNUI.cbAll:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -890)
        for idx, cb in ipairs(BQS_ClassQuests.MainLNUI.checks) do
            cb:ClearAllPoints()
            cb:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 42, -890 - idx * 25)
        end
    end

    BQS_EnsureGroupBox(MainContent, 4, -1112, 72)
    HdrRewardsBlink:ClearAllPoints(); HdrRewardsBlink:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 20, -1094)
    RadioBlinkGlow:ClearAllPoints(); RadioBlinkGlow:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -1122)
    RadioBlinkWaves:ClearAllPoints(); RadioBlinkWaves:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 24, -1148)

    ClearCacheBtn:ClearAllPoints(); ClearCacheBtn:SetPoint("TOPLEFT", MainContent, "TOPLEFT", 12, -1202)
    BotQuestSyncOptDebugMode:ClearAllPoints(); BotQuestSyncOptDebugMode:SetPoint("LEFT", ClearCacheBtn, "RIGHT", 24, 0)
    MainContent:SetSize(610, 1246)
    BQS_AttachMinimalSB(OptionsPanel, MainScroll, "BotQuestSyncMainMinimalScrollBar")
end
table.insert(OptionRefreshers, BQS_ApplyCleanMainLayout)
BQS_ApplyCleanMainLayout()
local IconsSubPanel = CreateFrame("Frame", "BotQuestSyncIconsSubPanel", UIParent)
IconsSubPanel.name = L.OPT_SEC_MAP_ICONS or "Map Icons"
IconsSubPanel.parent = OptionsPanel.name

local IconsScroll = CreateFrame("ScrollFrame", "BotQuestSyncIconsScrollFrame", IconsSubPanel, "UIPanelScrollFrameTemplate")
IconsScroll:SetPoint("TOPLEFT", IconsSubPanel, "TOPLEFT", 0, -4)
IconsScroll:SetPoint("BOTTOMRIGHT", IconsSubPanel, "BOTTOMRIGHT", -26, 4)

local IconsContent = CreateFrame("Frame", nil, IconsScroll)
IconsContent:SetSize(610, 940)
IconsScroll:SetScrollChild(IconsContent)

local SubTitle = IconsContent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
SubTitle:SetPoint("TOPLEFT", 16, -12)
SubTitle:SetText(L.OPT_SEC_MAP_ICONS or "Map Icons")

local SubDesc = IconsContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
SubDesc:SetPoint("TOPLEFT", SubTitle, "BOTTOMLEFT", 0, -6)
SubDesc:SetText(L.OPT_MAP_ICONS_SUB or "")

local SubHdrPinDisplay = CreateSectionHeader(L.OPT_SEC_PIN_DISPLAY or "Display Options", -60, IconsContent)
table.insert(OptionRefreshers, function()
    SubTitle:SetText(L.OPT_SEC_MAP_ICONS or "Map Icons")
    SubDesc:SetText(L.OPT_MAP_ICONS_SUB or "")
    SubHdrPinDisplay:SetText(L.OPT_SEC_PIN_DISPLAY or "Display Options")
    if _G["BotQuestSyncOptShowMapPinsText"] then _G["BotQuestSyncOptShowMapPinsText"]:SetText(L.OPT_SHOW_MAP_PINS) end
    if _G["BotQuestSyncOptShowMinimapPinsText"] then _G["BotQuestSyncOptShowMinimapPinsText"]:SetText(L.OPT_SHOW_MINIMAP_PINS) end
    if _G["BotQuestSyncOptMapPinBadgeText"] then _G["BotQuestSyncOptMapPinBadgeText"]:SetText(L.OPT_MAP_PIN_BADGE) end
end)

CreateCheckbox("BotQuestSyncOptShowMapPins", L.OPT_SHOW_MAP_PINS, "showWorldMapPins", -84, function()
    if BotQuestSync_RefreshWorldMapPins then BotQuestSync_RefreshWorldMapPins() end
end, IconsContent)
CreateCheckbox("BotQuestSyncOptShowMinimapPins", L.OPT_SHOW_MINIMAP_PINS, "showMinimapPins", -110, function()
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end, IconsContent)
CreateCheckbox("BotQuestSyncOptMapPinBadge", L.OPT_MAP_PIN_BADGE, "showMapPinBadge", -136, function()
    if BotQuestSync_RefreshWorldMapPins then BotQuestSync_RefreshWorldMapPins() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end, IconsContent)

local SubHdrPinScale = CreateSectionHeader(L.OPT_SEC_PIN_SCALE or "Scale & Density", -174, IconsContent)
table.insert(OptionRefreshers, function() SubHdrPinScale:SetText(L.OPT_SEC_PIN_SCALE or "Scale & Density") end)

local MapPinScaleSlider = CreateFrame("Slider", "BotQuestSyncMapPinScaleSlider", IconsContent, "OptionsSliderTemplate")
MapPinScaleSlider:SetPoint("TOPLEFT", 24, -214)
MapPinScaleSlider:SetWidth(265)
MapPinScaleSlider:SetMinMaxValues(50, 200)
MapPinScaleSlider:SetValueStep(5)
MapPinScaleSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncMapPinScaleSliderLow"]:SetText("50%")
_G["BotQuestSyncMapPinScaleSliderHigh"]:SetText("200%")

local function SyncMapPinScaleSlider()
    local pct = math.floor((GetSetting("mapPinScale") or 1.0) * 100 + 0.5)
    MapPinScaleSlider:SetValue(pct)
    _G["BotQuestSyncMapPinScaleSliderText"]:SetText(string.format(L.OPT_MAP_PIN_SCALE, pct))
end
SyncMapPinScaleSlider()
table.insert(OptionRefreshers, SyncMapPinScaleSlider)

MapPinScaleSlider:SetScript("OnShow", SyncMapPinScaleSlider)
MapPinScaleSlider:SetScript("OnValueChanged", function(_, value)
    local pct = math.floor(value / 5 + 0.5) * 5
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.mapPinScale = pct / 100
    _G["BotQuestSyncMapPinScaleSliderText"]:SetText(string.format(L.OPT_MAP_PIN_SCALE, pct))
    if BotQuestSync_RefreshWorldMapPins then BotQuestSync_RefreshWorldMapPins() end
end)

local MinimapPinScaleSlider = CreateFrame("Slider", "BotQuestSyncMinimapPinScaleSlider", IconsContent, "OptionsSliderTemplate")
MinimapPinScaleSlider:SetPoint("TOPLEFT", 320, -214)
MinimapPinScaleSlider:SetWidth(265)
MinimapPinScaleSlider:SetMinMaxValues(50, 200)
MinimapPinScaleSlider:SetValueStep(5)
MinimapPinScaleSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncMinimapPinScaleSliderLow"]:SetText("50%")
_G["BotQuestSyncMinimapPinScaleSliderHigh"]:SetText("200%")

local function SyncMinimapPinScaleSlider()
    local pct = math.floor((GetSetting("minimapPinScale") or 1.0) * 100 + 0.5)
    MinimapPinScaleSlider:SetValue(pct)
    _G["BotQuestSyncMinimapPinScaleSliderText"]:SetText(string.format(L.OPT_MINIMAP_PIN_SCALE, pct))
end
SyncMinimapPinScaleSlider()
table.insert(OptionRefreshers, SyncMinimapPinScaleSlider)

MinimapPinScaleSlider:SetScript("OnShow", SyncMinimapPinScaleSlider)
MinimapPinScaleSlider:SetScript("OnValueChanged", function(_, value)
    local pct = math.floor(value / 5 + 0.5) * 5
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.minimapPinScale = pct / 100
    _G["BotQuestSyncMinimapPinScaleSliderText"]:SetText(string.format(L.OPT_MINIMAP_PIN_SCALE, pct))
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end)

local PinMinDistSlider = CreateFrame("Slider", "BotQuestSyncPinMinDistSlider", IconsContent, "OptionsSliderTemplate")
PinMinDistSlider:SetPoint("TOPLEFT", 24, -268)
PinMinDistSlider:SetWidth(265)
PinMinDistSlider:SetMinMaxValues(0.5, 10.0)
PinMinDistSlider:SetValueStep(0.5)
PinMinDistSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncPinMinDistSliderLow"]:SetText("0.5%")
_G["BotQuestSyncPinMinDistSliderHigh"]:SetText("10%")

local function SyncPinMinDistSlider()
    local pct = math.floor(((GetSetting("mapPinMinDist") or 0.025) * 100) * 2 + 0.5) / 2
    PinMinDistSlider:SetValue(pct)
    _G["BotQuestSyncPinMinDistSliderText"]:SetText(string.format(L.OPT_MAP_PIN_MINDIST, pct))
end
SyncPinMinDistSlider()
table.insert(OptionRefreshers, SyncPinMinDistSlider)

PinMinDistSlider:SetScript("OnShow", SyncPinMinDistSlider)
PinMinDistSlider:SetScript("OnValueChanged", function(_, value)
    local pct = math.floor(value * 2 + 0.5) / 2
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.mapPinMinDist = pct / 100
    _G["BotQuestSyncPinMinDistSliderText"]:SetText(string.format(L.OPT_MAP_PIN_MINDIST, pct))
    if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
end)

local MinimapFadeSlider = CreateFrame("Slider", "BotQuestSyncMinimapFadeSlider", IconsContent, "OptionsSliderTemplate")
MinimapFadeSlider:SetPoint("TOPLEFT", 320, -268)
MinimapFadeSlider:SetWidth(265)
MinimapFadeSlider:SetMinMaxValues(0, 40)
MinimapFadeSlider:SetValueStep(1)
MinimapFadeSlider:SetObeyStepOnDrag(true)
_G["BotQuestSyncMinimapFadeSliderLow"]:SetText("0")
_G["BotQuestSyncMinimapFadeSliderHigh"]:SetText("40")

local function SyncMinimapFadeSlider()
    local val = GetSetting("minimapFadeDist") or 15
    MinimapFadeSlider:SetValue(val)
    _G["BotQuestSyncMinimapFadeSliderText"]:SetText(string.format(L.OPT_MINIMAP_FADE_DIST, val))
end
SyncMinimapFadeSlider()
table.insert(OptionRefreshers, SyncMinimapFadeSlider)

MinimapFadeSlider:SetScript("OnShow", SyncMinimapFadeSlider)
MinimapFadeSlider:SetScript("OnValueChanged", function(_, value)
    local val = math.floor(value + 0.5)
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.minimapFadeDist = val
    _G["BotQuestSyncMinimapFadeSliderText"]:SetText(string.format(L.OPT_MINIMAP_FADE_DIST, val))
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end)
local SubHdrPinOverrides = CreateSectionHeader(L.OPT_SEC_PIN_OVERRIDES or "Icon Overrides", -312, IconsContent)
table.insert(OptionRefreshers, function() SubHdrPinOverrides:SetText(L.OPT_SEC_PIN_OVERRIDES or "Icon Overrides") end)

local function CreateCenteredSubDivider(titleText, yOffset)
    local lbl = IconsContent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    lbl:SetPoint("TOP", IconsContent, "TOP", 0, yOffset)
    lbl:SetTextColor(1.0, 0.82, 0.0)
    lbl:SetText(titleText)


    return lbl
end

local ICON_DROPDOWN_ORDER = {
    "slay", "slay_mono", "loot", "loot_mono", "object", "object_mono",
    "event", "talk", "interact",
    "q_norm", "q_rep", "q_event", "q_pvp"
}

local function GetLocalizedIconDisplayName(specKey, spec)
    if specKey == "slay" then return L.ICON_CAT_SLAY or "Slay" end
    if specKey == "slay_mono" then return (L.ICON_CAT_SLAY or "Slay") .. " (Mono)" end
    if specKey == "loot" then return L.ICON_CAT_LOOT or "Loot" end
    if specKey == "loot_mono" then return (L.ICON_CAT_LOOT or "Loot") .. " (Mono)" end
    if specKey == "object" then return L.ICON_CAT_OBJECT or "Object" end
    if specKey == "object_mono" then return (L.ICON_CAT_OBJECT or "Object") .. " (Mono)" end
    if specKey == "event" then return L.ICON_CAT_EVENT or "Event" end
    if specKey == "talk" then return L.ICON_CAT_TALK or "Talk" end
    if specKey == "interact" then return L.ICON_CAT_INTERACT or "Interact" end
    if specKey == "q_norm" then return L.ICON_CAT_TURNIN or "Turn-in (Normal)" end
    if specKey == "q_rep" then return L.ICON_CAT_TURNIN_REP or "Turn-in (Repeatable)" end
    if specKey == "q_event" then return L.ICON_CAT_TURNIN_EVENT or "Turn-in (Event)" end
    if specKey == "q_pvp" then return L.ICON_CAT_TURNIN_PVP or "Turn-in (PvP)" end
    return (spec and spec.name) or specKey or ""
end

local function FormatIconLabel(spec, specKey)
    if not spec then return "" end
    local w, h = 256, 256
    local l = math.floor((spec.tc[1] or 0) * w + 0.5)
    local r = math.floor((spec.tc[2] or 1) * w + 0.5)
    local t = math.floor((spec.tc[3] or 0) * h + 0.5)
    local b = math.floor((spec.tc[4] or 1) * h + 0.5)
    local cr = math.floor((spec.col[1] or 1) * 255 + 0.5)
    local cg = math.floor((spec.col[2] or 1) * 255 + 0.5)
    local cb = math.floor((spec.col[3] or 1) * 255 + 0.5)
    local dispName = GetLocalizedIconDisplayName(specKey, spec)
    return string.format("|T%s:14:14:0:0:%d:%d:%d:%d:%d:%d:%d:%d:%d|t  %s",
        spec.tex, w, h, l, r, t, b, cr, cg, cb, dispName)
end

local SubDivObjectives = CreateCenteredSubDivider(L.OPT_SUB_OBJECTIVES or "Quest Objectives", -338)

local OBJECTIVE_ICON_UI = {
    { key = "slay",     lkey = "ICON_CAT_SLAY",     fallback = "Slay",     col = 0, row = 0 },
    { key = "loot",     lkey = "ICON_CAT_LOOT",     fallback = "Loot",     col = 1, row = 0 },
    { key = "object",   lkey = "ICON_CAT_OBJECT",   fallback = "Object",   col = 2, row = 0 },
    { key = "event",    lkey = "ICON_CAT_EVENT",    fallback = "Event",    col = 0, row = 1 },
    { key = "talk",     lkey = "ICON_CAT_TALK",     fallback = "Talk",     col = 1, row = 1 },
    { key = "interact", lkey = "ICON_CAT_INTERACT", fallback = "Interact", col = 2, row = 1 },
}

local TURNIN_ICON_UI = {
    { key = "turnin_norm",  lkey = "ICON_CAT_TURNIN",       fallback = "Turn-in (Normal)",     col = 0, row = 0 },
    { key = "turnin_rep",   lkey = "ICON_CAT_TURNIN_REP",   fallback = "Turn-in (Repeatable)", col = 1, row = 0 },
    { key = "turnin_event", lkey = "ICON_CAT_TURNIN_EVENT", fallback = "Turn-in (Event)",      col = 0, row = 1 },
    { key = "turnin_pvp",   lkey = "ICON_CAT_TURNIN_PVP",   fallback = "Turn-in (PvP)",        col = 1, row = 1 },
}

local IconDropdownSyncers = {}

local function BuildIconDropdown(cat, xPos, yPos, ddWidth)
    local lbl = IconsContent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    lbl:SetPoint("TOPLEFT", xPos, yPos)
    lbl:SetText(L[cat.lkey] or cat.fallback)

    local dd = CreateFrame("Frame", "BotQuestSyncIconDD_" .. cat.key, IconsContent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", xPos - 16, yPos - 15)
    UIDropDownMenu_SetWidth(dd, ddWidth)
    UIDropDownMenu_JustifyText(dd, "LEFT")

    local function UpdateDDText()
        lbl:SetText(L[cat.lkey] or cat.fallback)
        local chosenKey = DefaultMapIconOverrides[cat.key]
        if BotQuestSyncDB and BotQuestSyncDB.mapIcons and BotQuestSyncDB.mapIcons[cat.key] then
            chosenKey = BotQuestSyncDB.mapIcons[cat.key]
        end
        local spec = BotQuestSync_IconCatalog[chosenKey] or BotQuestSync_IconCatalog.slay
        UIDropDownMenu_SetText(dd, FormatIconLabel(spec, chosenKey))
    end
    UpdateDDText()
    table.insert(IconDropdownSyncers, UpdateDDText)

    UIDropDownMenu_Initialize(dd, function(self, level)
        for _, optKey in ipairs(ICON_DROPDOWN_ORDER) do
            local optSpec = BotQuestSync_IconCatalog[optKey]
            local info = UIDropDownMenu_CreateInfo()
            info.text = FormatIconLabel(optSpec, optKey)
            info.notCheckable = true
            info.func = function()
                BotQuestSyncDB = BotQuestSyncDB or {}
                BotQuestSyncDB.mapIcons = BotQuestSyncDB.mapIcons or {}
                BotQuestSyncDB.mapIcons[cat.key] = optKey
                UpdateDDText()
                if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
end

for _, cat in ipairs(OBJECTIVE_ICON_UI) do
    BuildIconDropdown(cat, 18 + cat.col * 195, -360 - cat.row * 56, 155)
end

local SubDivTurnins = CreateCenteredSubDivider(L.OPT_SUB_TURNINS or "Quest Turn-ins", -482)
table.insert(OptionRefreshers, function()
    if SubDivObjectives then SubDivObjectives:SetText(L.OPT_SUB_OBJECTIVES or "Quest Objectives") end
    if SubDivTurnins then SubDivTurnins:SetText(L.OPT_SUB_TURNINS or "Quest Turn-ins") end
    for _, fn in ipairs(IconDropdownSyncers) do fn() end
end)

for _, cat in ipairs(TURNIN_ICON_UI) do
    BuildIconDropdown(cat, 18 + cat.col * 285, -504 - cat.row * 56, 235)
end
local SubHdrClassQuests = CreateSectionHeader(L.OPT_SEC_CLASS_QUESTS or "Class Quests on Map", -622, IconsContent)

local function RefreshClassPinsEverywhere()
    if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
    if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
end

CreateCheckbox("BotQuestSyncOptShowClassQuests", L.OPT_SHOW_CLASS_QUESTS or "Show available class quests on World Map & Minimap", "showClassQuests", -646, RefreshClassPinsEverywhere, IconsContent)
CreateCheckbox("BotQuestSyncOptHideOwnClassQuestie", L.OPT_HIDE_OWN_CLASS_QUESTIE or "Hide my own class when Questie is enabled (avoids duplicate pins)", "hideOwnClassWithQuestie", -672, RefreshClassPinsEverywhere, IconsContent)

local ClassModeAutoRB = CreateHDRadioButton("BotQuestSyncOptClassModeAuto", IconsContent, L.OPT_CLASS_MODE_AUTO or "Auto (match current party classes & races)", 22, -702)
local ClassModeManualRB = CreateHDRadioButton("BotQuestSyncOptClassModeManual", IconsContent, L.OPT_CLASS_MODE_MANUAL or "Manual (selected classes below)", 22, -724)

local ClassFilterDesc = IconsContent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
ClassFilterDesc:SetPoint("TOPLEFT", 24, -752)
ClassFilterDesc:SetText(L.OPT_CLASS_FILTER_DESC or "Select classes whose available class quests should be displayed:")

local ClassCheckboxes = {}
for idx, cInfo in ipairs(BQS_ClassQuests.CLASSES) do
    local colIdx = (idx - 1) % 3
    local rowIdx = math.floor((idx - 1) / 3)
    local cbName = "BotQuestSyncOptClassCB_" .. cInfo.file
    local cb = CreateFrame("CheckButton", cbName, IconsContent, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 22 + colIdx * 185, -770 - rowIdx * 26)
    local locName = L["CLASS_" .. cInfo.file] or (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cInfo.file]) or cInfo.file
    local cCol = (RAID_CLASS_COLORS and RAID_CLASS_COLORS[cInfo.file]) or { r = 1, g = 1, b = 1 }
    _G[cbName .. "Text"]:SetText(string.format("|cff%02x%02x%02x%s|r", cCol.r * 255, cCol.g * 255, cCol.b * 255, locName))
    cb.classBit = cInfo.bit
    cb.classFile = cInfo.file
    cb:SetScript("OnClick", function(self)
        BotQuestSyncDB = BotQuestSyncDB or {}
        BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
        local curMask = BotQuestSyncDB.settings.classQuestMask
        if curMask == nil then curMask = BQS_ClassQuests.ALL_MASK end
        if self:GetChecked() then
            curMask = bit.bor(curMask, self.classBit)
        else
            if bit.band(curMask, self.classBit) ~= 0 then
                curMask = bit.bxor(curMask, self.classBit)
            end
        end
        BotQuestSyncDB.settings.classQuestMask = curMask
        RefreshClassPinsEverywhere()
    end)
    ClassCheckboxes[#ClassCheckboxes + 1] = cb
end

local BtnClassAll = CreateFrame("Button", "BotQuestSyncBtnClassAll", IconsContent, "UIPanelButtonTemplate")
BtnClassAll:SetSize(64, 22)
BtnClassAll:SetPoint("TOPLEFT", 24, -856)
BtnClassAll:SetText(L.OPT_CLASS_SELECT_ALL or "All")

local BtnClassNone = CreateFrame("Button", "BotQuestSyncBtnClassNone", IconsContent, "UIPanelButtonTemplate")
BtnClassNone:SetSize(78, 22)
BtnClassNone:SetPoint("LEFT", BtnClassAll, "RIGHT", 6, 0)
BtnClassNone:SetText(L.OPT_CLASS_SELECT_NONE or "None")

local BtnClassManageHidden = CreateFrame("Button", "BotQuestSyncBtnClassManageHidden", IconsContent, "UIPanelButtonTemplate")
BtnClassManageHidden:SetSize(185, 22)
BtnClassManageHidden:SetPoint("LEFT", BtnClassNone, "RIGHT", 8, 0)

local BtnClassPollBots = CreateFrame("Button", "BotQuestSyncBtnClassPollBots", IconsContent, "UIPanelButtonTemplate")
BtnClassPollBots:SetSize(185, 22)
BtnClassPollBots:SetPoint("LEFT", BtnClassManageHidden, "RIGHT", 8, 0)
BtnClassPollBots:SetText(L.OPT_CLASS_POLL_BTN or "Poll Bots")
BtnClassPollBots:SetScript("OnClick", function()
    if BQS_ClassQuests and BQS_ClassQuests.StartPoll then
        BQS_ClassQuests.StartPoll()
    end
end)
BtnClassPollBots:SetScript("OnEnter", function(self)
    if not BQS_ClassQuests or not BQS_ClassQuests.BuildPollTasks then return end
    local tasks = BQS_ClassQuests.BuildPollTasks(true)
    local cnt = #tasks
    local est = BQS_ClassQuests.GetPollEstimate(cnt)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.OPT_CLASS_POLL_BTN or "Poll Bots")
    if cnt > 0 then
        GameTooltip:AddLine(string.format(L.CLASS_POLL_TIP_CANDIDATES or "Candidates to check: %d", cnt), 1, 1, 1)
        GameTooltip:AddLine(string.format(L.CLASS_POLL_TIP_EST or "Estimated polling time: %d sec.", est), 0.3, 0.85, 1.0)
        GameTooltip:AddLine(L.CLASS_POLL_TIP_DESC or "Polls from highest level down respecting queue delay.", 0.7, 0.7, 0.7, true)
    else
        GameTooltip:AddLine(L.CLASS_POLL_TIP_EMPTY or "No unverified quests for current party bots.", 0.7, 0.7, 0.7, true)
    end
    GameTooltip:Show()
end)
BtnClassPollBots:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

BQS_ClassQuests.RefreshPollButton = function()
    local st = BQS_ClassQuests and BQS_ClassQuests.PollState
    local baseLabel = L.OPT_CLASS_POLL_BTN or "Poll Bots"
    if st and st.active then
        local rem = math.max(0, #st.tasks - st.index + (st.waitingBot and 1 or 0))
        local est = BQS_ClassQuests.GetPollEstimate(rem)
        BtnClassPollBots:SetText(string.format("%s (%ds)", string.format(L.OPT_CLASS_POLL_STOP or "Stop (%d)", rem), est))
    else
        local cnt = (BQS_ClassQuests and BQS_ClassQuests.BuildPollTasks) and #BQS_ClassQuests.BuildPollTasks(true) or 0
        if cnt > 0 then
            local est = BQS_ClassQuests.GetPollEstimate(cnt)
            BtnClassPollBots:SetText(string.format("%s (%ds)", baseLabel, est))
        else
            BtnClassPollBots:SetText(baseLabel)
        end
    end
end
local BQS_HiddenWinState = {
    classMask = 0,
    showActive = true,
    showManual = true,
    showAuto = true,
    sortMode = "status_name"
}

local BQS_HIDDEN_SORT_MODES = {
    { key = "status_name", lkey = "CLASS_HIDDEN_SORT_STATUS",   fallback = "Status + A-Z" },
    { key = "name_asc",    lkey = "CLASS_HIDDEN_SORT_NAME",     fallback = "Name A-Z" },
    { key = "lvl_asc",     lkey = "CLASS_HIDDEN_SORT_LVL_ASC",  fallback = "Level (Asc)" },
    { key = "lvl_desc",    lkey = "CLASS_HIDDEN_SORT_LVL_DESC", fallback = "Level (Desc)" },
    { key = "class_asc",   lkey = "CLASS_HIDDEN_SORT_CLASS",    fallback = "By Class" },
}

local okHiddenFlat, HiddenClassQuestsWin = pcall(CreateFrame, "Frame", "BotQuestSyncHiddenClassQuestsFrame", UIParent, "DefaultPanelFlatTemplate")
if not okHiddenFlat or not HiddenClassQuestsWin then
    HiddenClassQuestsWin = CreateFrame("Frame", "BotQuestSyncHiddenClassQuestsFrame", UIParent, "BasicFrameTemplateWithInset")
end
HiddenClassQuestsWin:SetSize(553, 487)
HiddenClassQuestsWin:SetPoint("CENTER")
HiddenClassQuestsWin:SetFrameStrata("DIALOG")
HiddenClassQuestsWin:SetToplevel(true)
HiddenClassQuestsWin:SetMovable(true)
HiddenClassQuestsWin:EnableMouse(true)
HiddenClassQuestsWin:SetScript("OnMouseDown", function(self) self:Raise() end)
HiddenClassQuestsWin:RegisterForDrag("LeftButton")
HiddenClassQuestsWin:SetScript("OnDragStart", HiddenClassQuestsWin.StartMoving)
HiddenClassQuestsWin:SetScript("OnDragStop", HiddenClassQuestsWin.StopMovingOrSizing)
HiddenClassQuestsWin:Hide()
table.insert(UISpecialFrames, "BotQuestSyncHiddenClassQuestsFrame")

local hiddenWinTitle = L.CLASS_HIDDEN_WIN_TITLE or "Hidden Class Quests"
if HiddenClassQuestsWin.TitleContainer and HiddenClassQuestsWin.TitleContainer.TitleText then
    HiddenClassQuestsWin.TitleContainer.TitleText:SetText(hiddenWinTitle)
elseif HiddenClassQuestsWin.TitleText then
    HiddenClassQuestsWin.TitleText:SetText(hiddenWinTitle)
end
if HiddenClassQuestsWin.InsetBg then HiddenClassQuestsWin.InsetBg:Hide() end
if HiddenClassQuestsWin.Bg then HiddenClassQuestsWin.Bg:Hide() end

local hiddenBgClip = CreateFrame("Frame", nil, HiddenClassQuestsWin)
hiddenBgClip:SetPoint("TOPLEFT", HiddenClassQuestsWin, "TOPLEFT", 4, -22)
hiddenBgClip:SetPoint("BOTTOMRIGHT", HiddenClassQuestsWin, "BOTTOMRIGHT", -4, 4)
hiddenBgClip:SetFrameLevel(HiddenClassQuestsWin:GetFrameLevel() + 1)
hiddenBgClip:SetClipsChildren(true)

local hiddenMainBg = hiddenBgClip:CreateTexture(nil, "BACKGROUND", nil, -1)
hiddenMainBg:SetPoint("TOPLEFT", hiddenBgClip, "TOPLEFT", -10, 6)
hiddenMainBg:SetPoint("BOTTOMRIGHT", hiddenBgClip, "BOTTOMRIGHT", 10, -10)
if hiddenMainBg.SetAtlas then hiddenMainBg:SetAtlas("Profession-Background-Overview", false) end
if not hiddenMainBg.GetAtlas or not hiddenMainBg:GetAtlas() then hiddenMainBg:SetTexture(8164399) end
hiddenMainBg:SetVertexColor(1.0, 1.0, 1.0, 1.0)

local CloseHiddenWinBtn = CreateFrame("Button", nil, HiddenClassQuestsWin, "UIPanelCloseButton")
CloseHiddenWinBtn:SetSize(28, 28)
CloseHiddenWinBtn:SetPoint("TOPRIGHT", HiddenClassQuestsWin, "TOPRIGHT", 0, 3)
CloseHiddenWinBtn:SetFrameLevel(HiddenClassQuestsWin:GetFrameLevel() + 550)
HiddenClassQuestsWin.CloseButton = CloseHiddenWinBtn

local function ApplyHiddenAtlasBg(panel, atlasName, r, g, b)
    local clip = CreateFrame("Frame", nil, panel)
    clip:SetPoint("TOPLEFT", 2, -2)
    clip:SetPoint("BOTTOMRIGHT", -2, 4)
    clip:SetClipsChildren(true)
    local bg = clip:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetPoint("CENTER", clip, "CENTER", 0, 0)
    local hasAtlas, origW, origH = false, 0, 0
    if bg.SetAtlas then
        bg:SetAtlas(atlasName, true)
        if bg.GetAtlas and bg:GetAtlas() then
            hasAtlas = true
            origW, origH = bg:GetSize()
            if (origW <= 0 or origH <= 0) and C_Texture and C_Texture.GetAtlasInfo then
                local aInfo = C_Texture.GetAtlasInfo(atlasName)
                if aInfo then origW, origH = aInfo.width or 0, aInfo.height or 0 end
            end
        end
    end
    if hasAtlas then
        local function UpdateBgAspect()
            local cw, ch = clip:GetSize()
            if cw and cw > 0 and ch and ch > 0 then
                if origW > 0 and origH > 0 then
                    local scale = math.max(cw / origW, ch / origH)
                    bg:SetSize(origW * scale, origH * scale)
                else
                    local side = math.max(cw, ch)
                    bg:SetSize(side, side)
                end
            end
        end
        clip:SetScript("OnSizeChanged", UpdateBgAspect)
        UpdateBgAspect()
    else
        bg:ClearAllPoints()
        bg:SetAllPoints(clip)
        bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble", "REPEAT", "REPEAT")
        bg:SetHorizTile(true)
        bg:SetVertTile(true)
    end
    bg:SetVertexColor(r or 0.95, g or 0.95, b or 0.95, 1.0)
end

local function ApplyHiddenOrnateBorder(panel, atlasName, fallbackTexID, topOffset)
    local borderFrame = CreateFrame("Frame", nil, panel)
    borderFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, topOffset or 0)
    borderFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    borderFrame:SetFrameLevel(panel:GetFrameLevel() + 12)
    local tex = borderFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    tex:SetAllPoints()
    if tex.SetAtlas then tex:SetAtlas(atlasName, false) end
    if (not tex.GetAtlas or not tex:GetAtlas()) and fallbackTexID then tex:SetTexture(fallbackTexID) end
end

local HiddenSubText = HiddenClassQuestsWin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
HiddenSubText:SetPoint("TOPLEFT", HiddenClassQuestsWin, "TOPLEFT", 16, -32)
HiddenSubText:SetPoint("RIGHT", HiddenClassQuestsWin, "RIGHT", -16, 0)
HiddenSubText:SetJustifyH("LEFT")
HiddenSubText:SetText(L.CLASS_HIDDEN_WIN_SUB or "Restore individual quests or reset the entire hidden list:")

local HiddenFilterBar = CreateFrame("Frame", nil, HiddenClassQuestsWin, "BackdropTemplate")
HiddenFilterBar:SetPoint("TOPLEFT", HiddenClassQuestsWin, "TOPLEFT", 14, -49)
HiddenFilterBar:SetPoint("TOPRIGHT", HiddenClassQuestsWin, "TOPRIGHT", -10, -49)
HiddenFilterBar:SetHeight(60)
HiddenFilterBar:SetFrameLevel(HiddenClassQuestsWin:GetFrameLevel() + 10)
HiddenFilterBar:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = false, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
})
HiddenFilterBar:SetBackdropColor(0.08, 0.08, 0.08, 0.45)
HiddenFilterBar:SetBackdropBorderColor(0.45, 0.42, 0.36, 0.75)

local RefreshHiddenClassQuestsWindow
local HiddenClassFilterBtns = {}
local BtnHiddenClassAll = CreateFrame("Button", nil, HiddenFilterBar, "UIPanelButtonTemplate")
BtnHiddenClassAll:SetSize(48, 22)
BtnHiddenClassAll:SetPoint("TOPLEFT", HiddenFilterBar, "TOPLEFT", 8, -7)
BtnHiddenClassAll:SetText(L.OPT_CLASS_SELECT_ALL or "All")
BtnHiddenClassAll:SetFrameLevel(HiddenFilterBar:GetFrameLevel() + 5)
BtnHiddenClassAll:SetScript("OnClick", function()
    BQS_HiddenWinState.classMask = 0
    if RefreshHiddenClassQuestsWindow then RefreshHiddenClassQuestsWindow() end
end)

local BQS_OrderedClasses = BQS_ClassQuests.CLASSES or {
    { bit = 1, file = "WARRIOR" },
    { bit = 2, file = "PALADIN" },
    { bit = 4, file = "HUNTER" },
    { bit = 8, file = "ROGUE" },
    { bit = 16, file = "PRIEST" },
    { bit = 64, file = "SHAMAN" },
    { bit = 128, file = "MAGE" },
    { bit = 256, file = "WARLOCK" },
    { bit = 1024, file = "DRUID" },
}

for idx, cInfo in ipairs(BQS_OrderedClasses) do
    local b = CreateFrame("Button", nil, HiddenFilterBar)
    b:SetSize(23, 23)
    b:SetPoint("LEFT", (idx == 1) and BtnHiddenClassAll or HiddenClassFilterBtns[idx - 1], "RIGHT", (idx == 1) and 8 or 4, 0)

    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0.05, 0.05, 0.05, 0.85)

    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetPoint("TOPLEFT", 1, -1)
    b.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    b.tex:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cInfo.file]
    if coords then b.tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4]) end

    b.border = b:CreateTexture(nil, "OVERLAY")
    b.border:SetAllPoints()
    b.border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    b.border:SetTexCoord(0.18, 0.82, 0.18, 0.82)
    b.border:SetVertexColor(0.5, 0.45, 0.35, 0.8)

    b.hl = b:CreateTexture(nil, "OVERLAY", nil, 2)
    b.hl:SetPoint("TOPLEFT", -3, 3)
    b.hl:SetPoint("BOTTOMRIGHT", 3, -3)
    b.hl:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    b.hl:SetBlendMode("ADD")
    b.hl:SetVertexColor(1, 0.82, 0.1, 1.0)
    b.hl:Hide()

    b.classBit = cInfo.bit
    b.classFile = cInfo.file
    b.className = L["CLASS_" .. cInfo.file] or (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cInfo.file]) or cInfo.file
    b:SetFrameLevel(HiddenFilterBar:GetFrameLevel() + 5)
    b:SetScript("OnClick", function(self)
        BQS_HiddenWinState.classMask = bit.bxor(BQS_HiddenWinState.classMask or 0, self.classBit)
        if RefreshHiddenClassQuestsWindow then RefreshHiddenClassQuestsWindow() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.className, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    HiddenClassFilterBtns[idx] = b
end

local function CreateHiddenTypeCheck(parent, anchorTo, labelText, stateKey, colorHex)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(20, 20)
    if anchorTo then
        cb:SetPoint("LEFT", anchorTo, "RIGHT", 8, 0)
    else
        cb:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 7, 5)
    end
    cb.text = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    cb.text:SetPoint("LEFT", cb, "RIGHT", 1, 0)
    cb.text:SetText((colorHex or "|cffffffff") .. labelText .. "|r")
    cb:SetScript("OnClick", function(self)
        BQS_HiddenWinState[stateKey] = self:GetChecked() and true or false
        if RefreshHiddenClassQuestsWindow then RefreshHiddenClassQuestsWindow() end
    end)
    return cb
end

local CBHiddenActive = CreateHiddenTypeCheck(HiddenFilterBar, nil, L.CLASS_HIDDEN_FILTER_ACTIVE or "Active", "showActive", "|cff33ff66")
local CBHiddenManual = CreateHiddenTypeCheck(HiddenFilterBar, CBHiddenActive.text, L.CLASS_HIDDEN_FILTER_MANUAL or "Manual", "showManual", "|cffffb347")
local CBHiddenAuto   = CreateHiddenTypeCheck(HiddenFilterBar, CBHiddenManual.text, L.CLASS_HIDDEN_FILTER_AUTO or "Auto", "showAuto", "|cffaaaaaa")

local BtnHiddenSort = CreateFrame("Button", nil, HiddenFilterBar, "UIPanelButtonTemplate")
BtnHiddenSort:SetSize(148, 21)
BtnHiddenSort:SetPoint("BOTTOMRIGHT", HiddenFilterBar, "BOTTOMRIGHT", -8, 5)
BtnHiddenSort:SetScript("OnClick", function()
    local curIdx = 1
    for i, m in ipairs(BQS_HIDDEN_SORT_MODES) do
        if m.key == BQS_HiddenWinState.sortMode then curIdx = i; break end
    end
    local nextIdx = (curIdx % #BQS_HIDDEN_SORT_MODES) + 1
    BQS_HiddenWinState.sortMode = BQS_HIDDEN_SORT_MODES[nextIdx].key
    if RefreshHiddenClassQuestsWindow then RefreshHiddenClassQuestsWindow() end
end)

local HiddenSortLabel = HiddenFilterBar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
HiddenSortLabel:SetPoint("RIGHT", BtnHiddenSort, "LEFT", -6, 0)
HiddenSortLabel:SetText(L.CLASS_HIDDEN_SORT_LABEL or "Sort:")

local HiddenInset = CreateFrame("Frame", nil, HiddenClassQuestsWin)
HiddenInset:SetPoint("TOPLEFT", HiddenClassQuestsWin, "TOPLEFT", 14, -114)
HiddenInset:SetPoint("BOTTOMRIGHT", HiddenClassQuestsWin, "BOTTOMRIGHT", -22, 42)
ApplyHiddenAtlasBg(HiddenInset, "groupfinder-background", 0.95, 0.95, 0.95)
ApplyHiddenOrnateBorder(HiddenInset, "common-insideframe", 8124459, 2)

local HiddenScroll = CreateFrame("ScrollFrame", "BotQuestSyncHiddenClassScroll", HiddenInset)
HiddenScroll:SetPoint("TOPLEFT", HiddenInset, "TOPLEFT", 6, -6)
HiddenScroll:SetPoint("BOTTOMRIGHT", HiddenInset, "BOTTOMRIGHT", -6, 6)

local HiddenScrollBar = CreateFrame("EventFrame", "BotQuestSyncHiddenClassScrollBar", HiddenClassQuestsWin, "MinimalScrollBar")
HiddenScrollBar:SetPoint("TOPLEFT", HiddenInset, "TOPRIGHT", 3, -2)
HiddenScrollBar:SetPoint("BOTTOMLEFT", HiddenInset, "BOTTOMRIGHT", 3, 2)
if ScrollUtil and ScrollUtil.InitScrollFrameWithScrollBar then
    ScrollUtil.InitScrollFrameWithScrollBar(HiddenScroll, HiddenScrollBar, true)
end

local HiddenContent = CreateFrame("Frame", nil, HiddenScroll)
HiddenContent:SetSize(498, 315)
HiddenScroll:SetScrollChild(HiddenContent)

local HiddenEmptyText = HiddenContent:CreateFontString(nil, "OVERLAY", "GameFontDisable")
HiddenEmptyText:SetPoint("CENTER", 0, 0)
HiddenEmptyText:SetText(L.CLASS_HIDDEN_EMPTY or "No hidden class quests yet.")

local HiddenCountFS = HiddenClassQuestsWin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
HiddenCountFS:SetPoint("BOTTOMRIGHT", HiddenClassQuestsWin, "BOTTOMRIGHT", -16, 16)
HiddenCountFS:SetJustifyH("RIGHT")

local HiddenRows = {}
local BtnHiddenResetAll
RefreshHiddenClassQuestsWindow = function()
    local hTitle = L.CLASS_HIDDEN_WIN_TITLE or "Hidden Class Quests"
    if HiddenClassQuestsWin.TitleContainer and HiddenClassQuestsWin.TitleContainer.TitleText then
        HiddenClassQuestsWin.TitleContainer.TitleText:SetText(hTitle)
    elseif HiddenClassQuestsWin.TitleText then
        HiddenClassQuestsWin.TitleText:SetText(hTitle)
    end
    BtnHiddenClassAll:SetText(L.OPT_CLASS_SELECT_ALL or "All")
    CBHiddenActive.text:SetText("|cff33ff66" .. (L.CLASS_HIDDEN_FILTER_ACTIVE or "Active") .. "|r")
    CBHiddenManual.text:SetText("|cffffb347" .. (L.CLASS_HIDDEN_FILTER_MANUAL or "Manual") .. "|r")
    CBHiddenAuto.text:SetText("|cffaaaaaa" .. (L.CLASS_HIDDEN_FILTER_AUTO or "Auto") .. "|r")
    HiddenSortLabel:SetText(L.CLASS_HIDDEN_SORT_LABEL or "Sort:")
    HiddenSubText:SetText(L.CLASS_HIDDEN_WIN_SUB or "Restore individual quests or reset the entire hidden list:")
    HiddenEmptyText:SetText(L.CLASS_HIDDEN_EMPTY or "No hidden class quests yet.")
    if BtnHiddenResetAll then BtnHiddenResetAll:SetText(L.CLASS_HIDDEN_RESET_ALL or "Reset All") end
    local curClassMask = BQS_HiddenWinState.classMask or 0
    if curClassMask == 0 then BtnHiddenClassAll:Disable() else BtnHiddenClassAll:Enable() end
    for _, b in ipairs(HiddenClassFilterBtns) do
        if b.classFile then b.className = L["CLASS_" .. b.classFile] or b.className end
        local isSel = (curClassMask ~= 0) and (bit.band(curClassMask, b.classBit) ~= 0)
        b.hl:SetShown(isSel)
        b.tex:SetDesaturated((curClassMask ~= 0) and not isSel)
        b:SetAlpha((curClassMask == 0 or isSel) and 1.0 or 0.45)
    end
    CBHiddenActive:SetChecked(BQS_HiddenWinState.showActive)
    CBHiddenManual:SetChecked(BQS_HiddenWinState.showManual)
    CBHiddenAuto:SetChecked(BQS_HiddenWinState.showAuto)
    for _, m in ipairs(BQS_HIDDEN_SORT_MODES) do
        if m.key == BQS_HiddenWinState.sortMode then BtnHiddenSort:SetText(L[m.lkey] or m.fallback); break end
    end
    BQS_HiddenWinState.expandedGroups = BQS_HiddenWinState.expandedGroups or {}
    local function BQS_GetLocalizedNpcLabel(npcID)
        if not npcID or npcID <= 0 then return "" end
        local loc = (GetSetting and GetSetting("uiLocale")) or (GetLocale and GetLocale()) or "enUS"
        if loc == "auto" and GetLocale then loc = GetLocale() end
        local db = BotQuestSync_NpcDB
        local nm = (db and db[loc] and db[loc][npcID]) or (db and db.enUS and db.enUS[npcID]) or ("NPC #" .. npcID)
        return nm .. " |cff888888(#" .. npcID .. ")|r"
    end
    local pLow, pHigh = 0, 0
    if UnitRace then
        local _, _, raceID = UnitRace("player")
        if raceID and raceID >= 1 and raceID <= 32 then pLow = bit.lshift(1, raceID - 1)
        elseif raceID and raceID > 32 and raceID <= 64 then pHigh = bit.lshift(1, raceID - 33) end
    end
    for _, row in ipairs(HiddenRows) do row:Hide() end
    local rawItems = BQS_ClassQuests.GetHiddenQuestsList(BQS_HiddenWinState)
    local eligible = {}
    for _, it in ipairs(rawItems) do
        local info = BotQuestSync_ClassDB and BotQuestSync_ClassDB[it.qID]
        local rMask = info and info.r or 0
        if BQS_ClassQuests.IsFactionAllowed(rMask) and MatchesRaceMask64(rMask, pLow, pHigh) then
            it.npcID = info and info.npc or 0
            it.npcLabel = BQS_GetLocalizedNpcLabel(it.npcID)
            eligible[#eligible + 1] = it
        end
    end
    local groups, groupMap = {}, {}
    for _, it in ipairs(eligible) do
        local gKey = tostring(it.clsMask or 0) .. "::" .. (it.title or ("#" .. it.qID))
        local g = groupMap[gKey]
        if not g then g = { key = gKey, head = it, children = {} }; groupMap[gKey] = g; groups[#groups + 1] = g end
        g.children[#g.children + 1] = it
    end
    local items = {}
    for _, g in ipairs(groups) do
        if #g.children > 1 then
            table.sort(g.children, function(a, b)
                if (a.npcLabel or "") ~= (b.npcLabel or "") then return (a.npcLabel or "") < (b.npcLabel or "") end
                return (a.qID or 0) < (b.qID or 0)
            end)
            local isExp = BQS_HiddenWinState.expandedGroups[g.key] and true or false
            local copy = {}; for k, v in pairs(g.head) do copy[k] = v end
            copy.isGroupHeader, copy.groupKey, copy.groupCount, copy.isExpanded = true, g.key, #g.children, isExp
            items[#items + 1] = copy
            if isExp then
                for idx, ch in ipairs(g.children) do
                    local cCopy = {}; for k, v in pairs(ch) do cCopy[k] = v end
                    cCopy.isGroupChild, cCopy.isLastChild = true, (idx == #g.children)
                    items[#items + 1] = cCopy
                end
            end
        else
            items[#items + 1] = g.children[1]
        end
    end
    HiddenCountFS:SetText((L.CLASS_HIDDEN_SHOWN_CNT or "Shown: ") .. "|cffffd100" .. #eligible .. "|r")
    if #items == 0 then HiddenEmptyText:Show(); HiddenContent:SetHeight(315); return end
    HiddenEmptyText:Hide()
    local rowH, curY = 44, 2
    for i, item in ipairs(items) do
        local row = HiddenRows[i]
        if not row then
            row = CreateFrame("Frame", nil, HiddenContent, "BackdropTemplate")
            row:SetSize(494, 40)
            row:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = false, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
            row.iconFrame = CreateFrame("Frame", nil, row); row.iconFrame:SetSize(26, 26); row.iconFrame:SetPoint("LEFT", row, "LEFT", 7, 0)
            row.icon = row.iconFrame:CreateTexture(nil, "ARTWORK"); row.icon:SetPoint("TOPLEFT", 1, -1); row.icon:SetPoint("BOTTOMRIGHT", -1, 1)
            row.iconBorder = row.iconFrame:CreateTexture(nil, "OVERLAY"); row.iconBorder:SetAllPoints()
            row.iconBorder:SetTexture("Interface\\Buttons\\UI-Quickslot2"); row.iconBorder:SetTexCoord(0.18, 0.82, 0.18, 0.82); row.iconBorder:SetVertexColor(0.65, 0.58, 0.45, 0.9)
            row.titleFS = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
            row.titleFS:SetPoint("TOPLEFT", row.iconFrame, "TOPRIGHT", 8, 1); row.titleFS:SetPoint("RIGHT", row, "RIGHT", -90, 0); row.titleFS:SetJustifyH("LEFT")
            row.metaFS = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            row.metaFS:SetPoint("TOPLEFT", row.titleFS, "BOTTOMLEFT", 0, -2); row.metaFS:SetPoint("RIGHT", row, "RIGHT", -90, 0); row.metaFS:SetJustifyH("LEFT"); row.metaFS:SetWordWrap(false)
            row.btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate"); row.btn:SetSize(78, 22); row.btn:SetPoint("RIGHT", row, "RIGHT", -7, 0)
            row.btn:SetText(L.CLASS_HIDDEN_RESTORE_BTN or "Restore")
            row.treeV = row:CreateTexture(nil, "OVERLAY"); row.treeV:SetColorTexture(0.75, 0.62, 0.32, 0.80); row.treeV:SetWidth(2)
            row.treeH = row:CreateTexture(nil, "OVERLAY"); row.treeH:SetColorTexture(0.75, 0.62, 0.32, 0.80); row.treeH:SetSize(12, 2)
            row.toggleBtn = CreateFrame("Button", nil, row); row.toggleBtn:SetSize(20, 20); row.toggleBtn:SetPoint("RIGHT", row, "RIGHT", -10, 0)
            HiddenRows[i] = row
        end
        row:SetWidth(item.isGroupChild and 430 or 494)
        if item.isGroupChild then
            row:SetBackdropColor(0.11, 0.09, 0.06, 0.72); row:SetBackdropBorderColor(0.68, 0.56, 0.30, 0.85)
            row.treeV:ClearAllPoints(); row.treeV:SetPoint("TOPLEFT", row, "TOPLEFT", -14, 4); row.treeV:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", -14, item.isLastChild and 20 or -4)
            row.treeH:ClearAllPoints(); row.treeH:SetPoint("LEFT", row, "LEFT", -14, 0)
            row.treeV:Show(); row.treeH:Show()
        else
            row:SetBackdropColor(0.08, 0.08, 0.08, 0.48); row.treeV:Hide(); row.treeH:Hide()
            row:SetBackdropBorderColor(0.45, 0.42, 0.36, 0.75)
        end
        row:SetPoint("TOPLEFT", HiddenContent, "TOPLEFT", item.isGroupChild and 26 or 2, -curY)
        curY = curY + rowH + (item.isLastChild and 6 or 0)
        if item.isGroupHeader then
            row.toggleBtn:SetNormalTexture(item.isExpanded and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
            row.toggleBtn:SetPushedTexture(item.isExpanded and "Interface\\Buttons\\UI-MinusButton-Down" or "Interface\\Buttons\\UI-PlusButton-Down")
            row.toggleBtn:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
            row.toggleBtn:Show(); row.btn:Hide()
            local gk = item.groupKey
            row.toggleBtn:SetScript("OnClick", function() BQS_HiddenWinState.expandedGroups[gk] = not BQS_HiddenWinState.expandedGroups[gk]; RefreshHiddenClassQuestsWindow() end)
        else
            row.toggleBtn:Hide(); row.btn:Show()
        end
        local cFile = nil
        for _, cInfo in ipairs(BQS_OrderedClasses) do
            if bit.band(item.clsMask or 0, cInfo.bit) ~= 0 then cFile = cInfo.file; break end
        end
        if cFile and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cFile] then
            row.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
            row.icon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[cFile]))
        else
            row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
        local lvlTag = (item.lvl and item.lvl > 0) and ("|cffaaaaaa[" .. item.lvl .. "]|r ") or ""
        row.titleFS:SetText(lvlTag .. "|cffffd100" .. (item.title or ("#" .. item.qID)) .. "|r")
        local reasonColored = item.isActive and ("|cff33ff66(" .. (item.reason or "In progress") .. ")|r") or (item.isManual and ("|cffffb347(" .. (item.reason or "Hidden manually") .. ")|r") or ("|cff888888(" .. (item.reason or "") .. ")|r"))
        if item.isGroupChild then
            row.metaFS:SetText(((item.npcLabel and item.npcLabel ~= "") and item.npcLabel or ("#" .. item.qID)) .. " |cff666666[q:" .. item.qID .. "]|r " .. reasonColored)
        elseif item.isGroupHeader then
            row.metaFS:SetText((item.classLabel or "") .. " |cffaaaaaa(" .. item.groupCount .. ")|r " .. reasonColored)
        else
            row.metaFS:SetText((item.classLabel or "") .. " " .. reasonColored)
        end
        BQS_AutoFitFontString(row.titleFS, 290, 7.2)
        BQS_AutoFitFontString(row.metaFS, 290, 5.5)
        local targetQID = item.qID
        if item.isActive or item.isGroupHeader then
            row.btn:Hide()
        else
            row.btn:SetText(L.CLASS_HIDDEN_RESTORE_BTN or "Restore")
            row.btn:Show()
            row.btn:SetScript("OnClick", function() BQS_ClassQuests.RestoreQuest(targetQID); RefreshHiddenClassQuestsWindow() end)
        end
        row:Show()
    end
    HiddenContent:SetHeight(math.max(315, curY + 4))
    if HiddenClassQuestsWin then BQS_AutoFitContainer(HiddenClassQuestsWin) end
end
BQS_ClassQuests.RefreshHiddenWindow = function()
    if HiddenClassQuestsWin then RefreshHiddenClassQuestsWindow() end
end

BtnHiddenResetAll = CreateFrame("Button", nil, HiddenClassQuestsWin, "UIPanelButtonTemplate")
BtnHiddenResetAll:SetSize(180, 24)
BtnHiddenResetAll:SetPoint("BOTTOMLEFT", HiddenClassQuestsWin, "BOTTOMLEFT", 14, 10)
BtnHiddenResetAll:SetText(L.CLASS_HIDDEN_RESET_ALL or "Reset All")
BtnHiddenResetAll:SetScript("OnClick", function()
    BQS_ClassQuests.ResetManualDone()
    RefreshHiddenClassQuestsWindow()
end)

local function SyncClassQuestOptionsUI()
    local qMode = GetSetting("classQuestMode") or "auto"
    local isManual = (qMode == "manual")
    ClassModeAutoRB:SetChecked(not isManual)
    ClassModeManualRB:SetChecked(isManual)

    local curMask = GetSetting("classQuestMask")
    if curMask == nil then curMask = BQS_ClassQuests.ALL_MASK end
    for _, cb in ipairs(ClassCheckboxes) do
        if cb.classFile then
            local locName = L["CLASS_" .. cb.classFile] or (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cb.classFile]) or cb.classFile
            local cCol = (RAID_CLASS_COLORS and RAID_CLASS_COLORS[cb.classFile]) or { r = 1, g = 1, b = 1 }
            local fs = _G[cb:GetName() .. "Text"]
            if fs then
                fs:SetText(string.format("|cff%02x%02x%02x%s|r", cCol.r * 255, cCol.g * 255, cCol.b * 255, locName))
            end
        end
        cb:SetChecked(bit.band(curMask, cb.classBit) ~= 0)
        cb:SetEnabled(isManual)
        cb:SetAlpha(isManual and 1.0 or 0.45)
    end
    ClassFilterDesc:SetAlpha(isManual and 1.0 or 0.5)
    BtnClassAll:SetEnabled(isManual)
    BtnClassNone:SetEnabled(isManual)

    local hiddenCnt = BQS_ClassQuests.GetManualDoneCount()
    BtnClassManageHidden:SetText(string.format(L.OPT_CLASS_HIDDEN_BTN or "Hidden Quests (%d)...", hiddenCnt))
    if BQS_ClassQuests.RefreshPollButton then BQS_ClassQuests.RefreshPollButton() end
    if HiddenClassQuestsWin:IsShown() then RefreshHiddenClassQuestsWindow() end
end
SyncClassQuestOptionsUI()
table.insert(OptionRefreshers, SyncClassQuestOptionsUI)

ClassModeAutoRB:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.classQuestMode = "auto"
    SyncClassQuestOptionsUI()
    RefreshClassPinsEverywhere()
end)

ClassModeManualRB:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.classQuestMode = "manual"
    SyncClassQuestOptionsUI()
    RefreshClassPinsEverywhere()
end)

BtnClassAll:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.classQuestMask = BQS_ClassQuests.ALL_MASK
    SyncClassQuestOptionsUI()
    RefreshClassPinsEverywhere()
end)

BtnClassNone:SetScript("OnClick", function()
    BotQuestSyncDB = BotQuestSyncDB or {}
    BotQuestSyncDB.settings = BotQuestSyncDB.settings or {}
    BotQuestSyncDB.settings.classQuestMask = 0
    SyncClassQuestOptionsUI()
    RefreshClassPinsEverywhere()
end)

BtnClassManageHidden:SetScript("OnClick", function()
    RefreshHiddenClassQuestsWindow()
    HiddenClassQuestsWin:Show()
end)

IconsSubPanel:HookScript("OnShow", function()
    for _, fn in ipairs(IconDropdownSyncers) do fn() end
    SyncClassQuestOptionsUI()
    BQS_AutoFitContainer(IconsSubPanel)
end)

table.insert(OptionRefreshers, function()
    HdrQueueSpeed:SetText(L.OPT_SEC_QUEUE_SPEED or "Bot Query Speed & Anti-Spam")
    if _G["BotQuestSyncQueueRadioStandardText"] then _G["BotQuestSyncQueueRadioStandardText"]:SetText(L.OPT_QUEUE_MODE_STANDARD or "Standard (safe for servers with flood limit)") end
    if _G["BotQuestSyncQueueRadioAdaptiveText"] then _G["BotQuestSyncQueueRadioAdaptiveText"]:SetText(L.OPT_QUEUE_MODE_ADAPTIVE or "Adaptive (calibrated for current server)") end
    if _G["BotQuestSyncQueueRadioFastText"] then _G["BotQuestSyncQueueRadioFastText"]:SetText(L.OPT_QUEUE_MODE_FAST or "Fast (for servers with chat flood limit disabled)") end
    CalibrateBtn:SetText(L.OPT_QUEUE_CALIBRATE_BTN or "Calibrate")
    CalibrateHintText:SetText(L.OPT_QUEUE_CALIBRATE_HINT or "During calibration (~10-20 sec), bot commands and chat may be temporarily muted by server anti-spam.")
    QueueFastHint:SetText(L.OPT_QUEUE_FAST_HINT or "Tip for server owners: set ChatFlood.MessageCount = 0 in AnoWorld.conf / worldserver.conf to disable chat mute.")
    SubHdrClassQuests:SetText(L.OPT_SEC_CLASS_QUESTS or "Class Quests on Map")
    ClassFilterDesc:SetText(L.OPT_CLASS_FILTER_DESC or "Select classes whose available class quests should be displayed:")
    BtnClassAll:SetText(L.OPT_CLASS_SELECT_ALL or "All")
    BtnClassNone:SetText(L.OPT_CLASS_SELECT_NONE or "None")
    BtnClassPollBots:SetText(L.OPT_CLASS_POLL_BTN or "Poll Bots")
end)
local function BQS_SetDividerWings(parent, fs, xLeft, xRight)
    if not parent or not fs then return end
    if not fs._bqsWingL then
        fs._bqsWingL = parent:CreateTexture(nil, "ARTWORK")
        fs._bqsWingL:SetAtlas("Options_HorizontalDivider", false)
        fs._bqsWingL:SetTexCoord(1, 0.4, 0, 1)
    end
    if not fs._bqsWingR then
        fs._bqsWingR = parent:CreateTexture(nil, "ARTWORK")
        fs._bqsWingR:SetAtlas("Options_HorizontalDivider", false)
        fs._bqsWingR:SetTexCoord(0.4, 1, 0, 1)
    end
    local halfW = math.max(40, (xRight - xLeft) * 0.5 - (fs:GetStringWidth() or 100) * 0.5 - 10)
    fs._bqsWingL:ClearAllPoints()
    fs._bqsWingL:SetSize(halfW, 2)
    fs._bqsWingL:SetPoint("RIGHT", fs, "LEFT", -10, 0)
    fs._bqsWingR:ClearAllPoints()
    fs._bqsWingR:SetSize(halfW, 2)
    fs._bqsWingR:SetPoint("LEFT", fs, "RIGHT", 10, 0)
end

local function BQS_ApplyCleanIconsLayout()
    if BotQuestSyncDB and BotQuestSyncDB.mapIcons and BotQuestSyncDB.mapIcons.interact == "object" then
        BotQuestSyncDB.mapIcons.interact = "interact"
    end
    local iconSub = L.OPT_SEC_MAP_ICONS or "Map Icons"
    BQS_SetupHeader(IconsContent, SubTitle, iconSub)
    if IconsContent._bqsHeaderBar then
        SubDesc:SetParent(IconsContent._bqsHeaderBar)
        SubDesc:ClearAllPoints()
        SubDesc:SetPoint("TOPLEFT", IconsContent._bqsHeaderBar, "TOPLEFT", 20, -38)
        SubDesc:SetWidth(385)
        SubDesc:SetJustifyH("LEFT")
    end
    if MainContent and MainContent._bqsHeaderBar then
        BQS_ClassQuests.AttachLocaleToHeader(MainContent._bqsHeaderBar)
    end
    BQS_SkinChecksAndRadios(IconsContent)

    BQS_EnsureGroupBox(IconsContent, 1, -104, 98)
    SubHdrPinDisplay:ClearAllPoints(); SubHdrPinDisplay:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 20, -86)
    BotQuestSyncOptShowMapPins:ClearAllPoints(); BotQuestSyncOptShowMapPins:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -114)
    BotQuestSyncOptShowMinimapPins:ClearAllPoints(); BotQuestSyncOptShowMinimapPins:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -140)
    BotQuestSyncOptMapPinBadge:ClearAllPoints(); BotQuestSyncOptMapPinBadge:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -166)

    BQS_EnsureGroupBox(IconsContent, 2, -230, 134)
    SubHdrPinScale:ClearAllPoints(); SubHdrPinScale:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 20, -212)
    MapPinScaleSlider:ClearAllPoints(); MapPinScaleSlider:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 28, -260); MapPinScaleSlider:SetWidth(258)
    MinimapPinScaleSlider:ClearAllPoints(); MinimapPinScaleSlider:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 322, -260); MinimapPinScaleSlider:SetWidth(258)
    PinMinDistSlider:ClearAllPoints(); PinMinDistSlider:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 28, -318); PinMinDistSlider:SetWidth(258)
    MinimapFadeSlider:ClearAllPoints(); MinimapFadeSlider:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 322, -318); MinimapFadeSlider:SetWidth(258)
    BQS_StyleSlider(MapPinScaleSlider, "%d%%", function(v) return math.floor(v / 5 + 0.5) * 5 end)
    BQS_StyleSlider(MinimapPinScaleSlider, "%d%%", function(v) return math.floor(v / 5 + 0.5) * 5 end)
    BQS_StyleSlider(PinMinDistSlider, "%.1f%%", function(v) return math.floor(v * 2 + 0.5) / 2 end)
    BQS_StyleSlider(MinimapFadeSlider, "%d", function(v) return math.floor(v + 0.5) end)

    -- BQS_PIN_OVERRIDES_SYMMETRIC_V1
    BQS_EnsureGroupBox(IconsContent, 3, -392, 312)
    SubHdrPinOverrides:ClearAllPoints(); SubHdrPinOverrides:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 20, -374)
    SubDivObjectives:ClearAllPoints(); SubDivObjectives:SetPoint("TOP", IconsContent, "TOPLEFT", 305, -410)
    BQS_SetDividerWings(IconsContent, SubDivObjectives, 36, 572)
    SubDivTurnins:ClearAllPoints(); SubDivTurnins:SetPoint("TOP", IconsContent, "TOPLEFT", 305, -558)
    BQS_SetDividerWings(IconsContent, SubDivTurnins, 36, 572)

    local ddLabels = {}
    for _, reg in ipairs({ IconsContent:GetRegions() }) do
        if reg and reg:IsObjectType("FontString") and reg ~= SubDivObjectives and reg ~= SubDivTurnins then
            if reg:GetFontObject() == GameFontNormalSmall then
                table.insert(ddLabels, reg)
            end
        end
    end

    local ddGrid = {
        { key = "slay",         x = 24,  y = -448, w = 174 },
        { key = "loot",         x = 218, y = -448, w = 174 },
        { key = "object",       x = 412, y = -448, w = 174 },
        { key = "event",        x = 24,  y = -508, w = 174 },
        { key = "talk",         x = 218, y = -508, w = 174 },
        { key = "interact",     x = 412, y = -508, w = 174 },
        { key = "turnin_norm",  x = 24,  y = -596, w = 270 },
        { key = "turnin_rep",   x = 316, y = -596, w = 270 },
        { key = "turnin_event", x = 24,  y = -656, w = 270 },
        { key = "turnin_pvp",   x = 316, y = -656, w = 270 },
    }
    for idx, slotDef in ipairs(ddGrid) do
        local dd = _G["BotQuestSyncIconDD_" .. slotDef.key]
        if dd then
            dd:ClearAllPoints()
            dd:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", slotDef.x, slotDef.y)
            BQS_StyleWowDropdown(dd, slotDef.w)
            local lbl = ddLabels[idx]
            if lbl then
                lbl:ClearAllPoints()
                lbl:SetPoint("BOTTOMLEFT", dd._bqsWow1Btn or dd, "TOPLEFT", 2, 3)
            end
        end
    end

    BQS_EnsureGroupBox(IconsContent, 4, -732, 266)
    SubHdrClassQuests:ClearAllPoints(); SubHdrClassQuests:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 20, -714)
    BotQuestSyncOptShowClassQuests:ClearAllPoints(); BotQuestSyncOptShowClassQuests:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -744)
    BotQuestSyncOptHideOwnClassQuestie:ClearAllPoints(); BotQuestSyncOptHideOwnClassQuestie:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -770)
    ClassModeAutoRB:ClearAllPoints(); ClassModeAutoRB:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -800)
    ClassModeManualRB:ClearAllPoints(); ClassModeManualRB:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -826)
    ClassFilterDesc:ClearAllPoints(); ClassFilterDesc:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -856)
    for idx, cb in ipairs(ClassCheckboxes) do
        local colIdx = (idx - 1) % 3
        local rowIdx = math.floor((idx - 1) / 3)
        cb:ClearAllPoints()
        cb:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24 + colIdx * 188, -880 - rowIdx * 26)
    end
    BtnClassAll:ClearAllPoints(); BtnClassAll:SetPoint("TOPLEFT", IconsContent, "TOPLEFT", 24, -962)
    BtnClassNone:ClearAllPoints(); BtnClassNone:SetPoint("LEFT", BtnClassAll, "RIGHT", 6, 0)
    BtnClassManageHidden:ClearAllPoints(); BtnClassManageHidden:SetPoint("LEFT", BtnClassNone, "RIGHT", 8, 0)
    BtnClassPollBots:ClearAllPoints(); BtnClassPollBots:SetPoint("LEFT", BtnClassManageHidden, "RIGHT", 8, 0)

    IconsContent:SetSize(610, 1036)
    BQS_AttachMinimalSB(IconsSubPanel, IconsScroll, "BotQuestSyncIconsMinimalScrollBar")
end
table.insert(OptionRefreshers, BQS_ApplyCleanIconsLayout)
BQS_ApplyCleanIconsLayout()
function BotQuestSync_RefreshOptionsUI()
    for _, fn in ipairs(OptionRefreshers) do
        fn()
    end
    for _, fn in ipairs(IconDropdownSyncers) do
        fn()
    end
    if MainContent then BQS_AutoFitContainer(MainContent) end
    if IconsSubPanel then BQS_AutoFitContainer(IconsSubPanel) end
end

OptionsPanel:HookScript("OnShow", function()
    BotQuestSync_RefreshOptionsUI()
    C_Timer.After(0, BotQuestSync_RefreshOptionsUI)
end)

local IconsSettingsSubCategory = nil
if Settings and Settings.RegisterCanvasLayoutCategory then
    local category = Settings.RegisterCanvasLayoutCategory(OptionsPanel, OptionsPanel.name)
    Settings.RegisterAddOnCategory(category)
    if Settings.RegisterCanvasLayoutSubcategory then
        IconsSettingsSubCategory = Settings.RegisterCanvasLayoutSubcategory(category, IconsSubPanel, IconsSubPanel.name)
        Settings.RegisterAddOnCategory(IconsSettingsSubCategory)
    end
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(OptionsPanel)
    InterfaceOptions_AddCategory(IconsSubPanel)
end

table.insert(OptionRefreshers, function()
    local subName = L.OPT_SEC_MAP_ICONS or "Map Icons"
    IconsSubPanel.name = subName
    if IconsSettingsSubCategory then
        IconsSettingsSubCategory.name = subName
        if IconsSettingsSubCategory.SetName then
            pcall(IconsSettingsSubCategory.SetName, IconsSettingsSubCategory, subName)
        end
    end
    if InterfaceAddOnsList_Update then
        pcall(InterfaceAddOnsList_Update)
    end
    if SettingsPanel and SettingsPanel.CategoryList and SettingsPanel.CategoryList.CreateCategories then
        pcall(SettingsPanel.CategoryList.CreateCategories, SettingsPanel.CategoryList)
    end
end)

-- Сигнатура журнала игрока: меняется ТОЛЬКО при принятии, сдаче, отмене или прогрессе квеста,
-- но НЕ при простом клике/пролистывании списка заданий (кнопка L)
local LastQuestLogSignature = nil

local function BuildQuestLogSignature()
    local myQuests = GetMyQuestList()
    local parts = {}
    for _, q in ipairs(myQuests) do
        local objPart = ""
        if C_QuestLog and C_QuestLog.GetQuestObjectives then
            local objs = C_QuestLog.GetQuestObjectives(q.questID)
            if type(objs) == "table" then
                for _, o in ipairs(objs) do
                    objPart = objPart .. tostring(o.numFulfilled or 0) .. "/" .. tostring(o.numRequired or 0) .. ";"
                end
            end
        elseif GetQuestLogLeaderBoard and q.index then
            local numObj = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(q.index) or 0
            for j = 1, numObj do
                local desc = GetQuestLogLeaderBoard(j, q.index)
                if desc then
                    objPart = objPart .. desc .. ";"
                end
            end
        end
        table.insert(parts, tostring(q.questID) .. ":" .. (q.isComplete and "1" or "0") .. ":" .. objPart)
    end
    table.sort(parts)
    return table.concat(parts, "|")
end

local StartupFrame = CreateFrame("Frame")
StartupFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
StartupFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
StartupFrame:RegisterEvent("QUEST_LOG_UPDATE")
StartupFrame:RegisterEvent("QUEST_REMOVED")
StartupFrame:RegisterEvent("QUEST_DATA_LOAD_RESULT")
StartupFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" then
        LastQuestLogSignature = BuildQuestLogSignature()
        if BotQuestSync_RefreshOptionsUI then
            BotQuestSync_RefreshOptionsUI()
        end
        C_Timer.After(1.5, function()
            RebuildMismatches()
            if event == "PLAYER_ENTERING_WORLD" and BQS_ClassQuests and BQS_ClassQuests.ScanPlayerCompletedClassQuests then
            BQS_ClassQuests.ScanPlayerCompletedClassQuests()
            if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
        end
        if event == "PLAYER_ENTERING_WORLD" and GetSetting("autoScanOnLogin") and IsInGroup() then
                TriggerBackgroundScanDebounced(0.5)
            end
        end)
        C_Timer.After(2.5, function()
            if BotQuestSync_SyncAllPreselectedRewards then
                BotQuestSync_SyncAllPreselectedRewards()
            end
        end)
    elseif event == "QUEST_DATA_LOAD_RESULT" then
        local loadedQuestID, success = arg1, arg2
        if loadedQuestID then
            PendingQuestDataLoads[loadedQuestID] = nil
            if success and C_QuestLog and C_QuestLog.GetTitleForQuestID then
                local title = C_QuestLog.GetTitleForQuestID(loadedQuestID)
                if title and title ~= "" then
                    SaveLocaleTitle(loadedQuestID, title)
                    if not StartupFrame.rebuildScheduled then
                        StartupFrame.rebuildScheduled = true
                        C_Timer.After(0.15, function()
                            StartupFrame.rebuildScheduled = false
                            RebuildMismatches()
                        end)
                    end
                end
            end
        end
    elseif event == "QUEST_LOG_UPDATE" or event == "QUEST_REMOVED" then
        local newSig = BuildQuestLogSignature()
        if event == "QUEST_LOG_UPDATE" and LastQuestLogSignature == newSig then
            return
        end
        LastQuestLogSignature = newSig

        RebuildMismatches()
        if GetSetting("autoScanOnQuestLog") and IsInGroup() and next(BotFullQuestLists) ~= nil then
            TriggerBackgroundScanDebounced(1.2)
        end
    end
end)

end)()

---------------------------------------БЛОК-7---------------------------------------

;(function()

local function SafeGetItemInfo(itemID)
    if not itemID then return nil end
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(itemID)
    elseif GetItemInfo then
        return GetItemInfo(itemID)
    end
    return nil
end

local CLASS_USABLE_ARMOR = {
    WARRIOR = { [1]=true, [2]=true, [3]=true, [4]=true, [6]=true },
    PALADIN = { [1]=true, [2]=true, [3]=true, [4]=true, [6]=true },
    HUNTER  = { [1]=true, [2]=true, [3]=true },
    ROGUE   = { [1]=true, [2]=true },
    PRIEST  = { [1]=true },
    SHAMAN  = { [1]=true, [2]=true, [3]=true, [6]=true },
    MAGE    = { [1]=true },
    WARLOCK = { [1]=true },
    DRUID   = { [1]=true, [2]=true },
}

local CLASS_USABLE_WEAPONS = {
    WARRIOR = { [0]=true,[1]=true,[2]=true,[3]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[10]=true,[13]=true,[15]=true,[18]=true,[19]=true },
    PALADIN = { [0]=true,[1]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true },
    HUNTER  = { [0]=true,[1]=true,[2]=true,[3]=true,[6]=true,[7]=true,[8]=true,[10]=true,[13]=true,[15]=true,[18]=true },
    ROGUE   = { [2]=true,[3]=true,[4]=true,[7]=true,[13]=true,[15]=true,[18]=true,[19]=true },
    PRIEST  = { [4]=true,[10]=true,[15]=true,[19]=true },
    SHAMAN  = { [0]=true,[1]=true,[4]=true,[5]=true,[10]=true,[13]=true,[15]=true },
    MAGE    = { [7]=true,[10]=true,[15]=true,[19]=true },
    WARLOCK = { [7]=true,[10]=true,[15]=true,[19]=true },
    DRUID   = { [4]=true,[5]=true,[6]=true,[10]=true,[13]=true,[15]=true },
}

local RecipeCheckTooltip = CreateFrame("GameTooltip", "BotQuestSyncRecipeCheckTooltip", UIParent, "GameTooltipTemplate")
RecipeCheckTooltip:SetOwner(UIParent, "ANCHOR_NONE")

local function IsRecipeUnusableByPlayer(itemID)
    if not itemID then return false end
    RecipeCheckTooltip:ClearLines()
    RecipeCheckTooltip:SetItemByID(itemID)
    for i = 2, RecipeCheckTooltip:NumLines() do
        local lineObj = _G["BotQuestSyncRecipeCheckTooltipTextLeft" .. i]
        if lineObj then
            local r, g, b = lineObj:GetTextColor()
            if r and g and b and r > 0.9 and g < 0.2 and b < 0.2 then
                return true
            end
        end
    end
    return false
end

local function IsItemUsableByClass(itemID, classFile, checkPlayerRecipe)
    if not itemID or not classFile then return false end
    local _, _, _, _, _, _, _, _, equipLoc, _, _, classID, subClassID = SafeGetItemInfo(itemID)
    if not classID then return true end
    if classID == 9 and checkPlayerRecipe then
        return not IsRecipeUnusableByPlayer(itemID)
    end
    if equipLoc == "INVTYPE_CLOAK" or equipLoc == "INVTYPE_NECK" or equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_TRINKET" then
        return true
    end
    if classID == 4 then
        return CLASS_USABLE_ARMOR[classFile] and CLASS_USABLE_ARMOR[classFile][subClassID] or false
    elseif classID == 2 then
        return CLASS_USABLE_WEAPONS[classFile] and CLASS_USABLE_WEAPONS[classFile][subClassID] or false
    end
    return true
end

if BotQuestSync_API then
    BotQuestSync_API.IsItemUsableByClass = IsItemUsableByClass
    BotQuestSync_API.SafeGetItemInfo = SafeGetItemInfo
end

local function CollectGroupQuestsWithChoices()
    local result = {}
    if type(BotQuestSync_QuestChoices) ~= "table" then return result end
    local seen = {}

    local myQuestsByID = {}
    for _, q in ipairs(GetMyQuestList()) do
        myQuestsByID[q.questID] = q
    end

    local currentAreaID = nil
    if C_Map and C_Map.GetBestMapForUnit and BotQuestSync_ResolveAreaFromMap then
        currentAreaID = BotQuestSync_ResolveAreaFromMap(C_Map.GetBestMapForUnit("player"))
    end

    for _, b in ipairs(GetGroupBots()) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower, data in pairs(bList) do
                local preferNoObj = (data.status == "done")
                local qID = ResolveBestQuestID(enLower, myQuestsByID, preferNoObj, currentAreaID)
                if qID and BotQuestSync_QuestChoices[qID] then
                    local progCache = QuestProgressCache[qID] and QuestProgressCache[qID][b.short]
                    local isBotDone = (data.status == "done")
                    if progCache and not progCache.missing then
                        if progCache.isQuestDone then
                            isBotDone = true
                        elseif progCache.steps and #progCache.steps > 0 then
                            isBotDone = false
                        end
                    end
                    if not seen[qID] then
                        local locTitle = GetLocalTitleByQuestID(qID, data.title)
                        seen[qID] = {
                            questID = qID,
                            title = locTitle,
                            choices = BotQuestSync_QuestChoices[qID],
                            allHoldersDone = isBotDone
                        }
                        table.insert(result, seen[qID])
                    else
                        if not isBotDone then
                            seen[qID].allHoldersDone = false
                        end
                    end
                end
            end
        end
    end

    table.sort(result, function(a, b) return (a.title or "") < (b.title or "") end)
    return result
end

local okFlat, RewardsWin = pcall(CreateFrame, "Frame", "BotQuestSyncRewardsWindow", UIParent, "DefaultPanelFlatTemplate")
if not okFlat or not RewardsWin then
    RewardsWin = CreateFrame("Frame", "BotQuestSyncRewardsWindow", UIParent, "BasicFrameTemplateWithInset")
end
RewardsWin:SetSize(698, 487)
RewardsWin:SetPoint("CENTER")
RewardsWin:SetFrameStrata("DIALOG")
RewardsWin:SetToplevel(true)
RewardsWin:SetMovable(true)
RewardsWin:EnableMouse(true)
RewardsWin:SetScript("OnMouseDown", function(self) self:Raise() end)
RewardsWin:RegisterForDrag("LeftButton")
RewardsWin:SetScript("OnDragStart", RewardsWin.StartMoving)
RewardsWin:SetScript("OnDragStop", RewardsWin.StopMovingOrSizing)
RewardsWin:Hide()
table.insert(UISpecialFrames, "BotQuestSyncRewardsWindow")

local winTitle = L.REWARDS_WIN_TITLE or "Bot Reward Selection"
if RewardsWin.TitleContainer and RewardsWin.TitleContainer.TitleText then
    RewardsWin.TitleContainer.TitleText:SetText(winTitle)
elseif RewardsWin.TitleText then
    RewardsWin.TitleText:SetText(winTitle)
end
if RewardsWin.InsetBg then
    RewardsWin.InsetBg:Hide()
end
if RewardsWin.Bg then
    RewardsWin.Bg:Hide()
end
local bgClipFrame = CreateFrame("Frame", nil, RewardsWin)
bgClipFrame:SetPoint("TOPLEFT", RewardsWin, "TOPLEFT", 4, -22)
bgClipFrame:SetPoint("BOTTOMRIGHT", RewardsWin, "BOTTOMRIGHT", -4, 4)
bgClipFrame:SetFrameLevel(RewardsWin:GetFrameLevel() + 1)
bgClipFrame:SetClipsChildren(true)

local mainBg = bgClipFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
mainBg:SetPoint("TOPLEFT", bgClipFrame, "TOPLEFT", -10, 6)
mainBg:SetPoint("BOTTOMRIGHT", bgClipFrame, "BOTTOMRIGHT", 10, -10)
if mainBg.SetAtlas then
    mainBg:SetAtlas("Profession-Background-Overview", false)
end
if not mainBg.GetAtlas or not mainBg:GetAtlas() then
    mainBg:SetTexture(8164399)
end
mainBg:SetVertexColor(1.0, 1.0, 1.0, 1.0)
RewardsWin.customMainBg = mainBg

local CloseRewardsBtn = CreateFrame("Button", nil, RewardsWin, "UIPanelCloseButton")
CloseRewardsBtn:SetSize(28, 28)
CloseRewardsBtn:SetPoint("TOPRIGHT", RewardsWin, "TOPRIGHT", 0, 3)
CloseRewardsBtn:SetFrameLevel(RewardsWin:GetFrameLevel() + 550)
RewardsWin.CloseButton = CloseRewardsBtn

local function ApplyAtlasOrDarkBg(panel, atlasName, r, g, b)
    local bg = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetPoint("TOPLEFT", 2, -2)
    bg:SetPoint("BOTTOMRIGHT", -2, 4)
    if bg.SetAtlas then
        bg:SetAtlas(atlasName, false)
    end
    if not bg.GetAtlas or not bg:GetAtlas() then
        bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble", "REPEAT", "REPEAT")
        bg:SetHorizTile(true)
        bg:SetVertTile(true)
    end
    bg:SetVertexColor(r or 1.0, g or 1.0, b or 1.0, 1.0)
    panel.customAtlasBg = bg
end

local SelectedRewardQuestID = nil
local RewardQuestList = {}

local function ApplyOrnateFrameBorder(panel, atlasName, fallbackTexID, topOffset)
    local borderFrame = CreateFrame("Frame", nil, panel)
    borderFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, topOffset or 0)
    borderFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    borderFrame:SetFrameLevel(panel:GetFrameLevel() + 12)

    local tex = borderFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    tex:SetAllPoints()
    if tex.SetAtlas then
        tex:SetAtlas(atlasName, false)
    end
    if (not tex.GetAtlas or not tex:GetAtlas()) and fallbackTexID then
        tex:SetTexture(fallbackTexID)
    end
    panel.ornateBorderFrame = borderFrame
end

local LeftPanel = CreateFrame("Frame", nil, RewardsWin)
LeftPanel:SetPoint("TOPLEFT", RewardsWin, "TOPLEFT", 14, -32)
LeftPanel:SetPoint("BOTTOMLEFT", RewardsWin, "BOTTOMLEFT", 14, 40)   ---------------------------------
LeftPanel:SetWidth(220)
ApplyAtlasOrDarkBg(LeftPanel, "QuestLog-main-background", 0.95, 0.95, 0.95)
ApplyOrnateFrameBorder(LeftPanel, "common-insideframe", 8124459, 2)

local LeftScroll = CreateFrame("ScrollFrame", "BotQuestSyncRewardsLeftScroll", LeftPanel)
LeftScroll:SetPoint("TOPLEFT", LeftPanel, "TOPLEFT", 4, -6)
LeftScroll:SetPoint("BOTTOMRIGHT", LeftPanel, "BOTTOMRIGHT", -4, 6)

local LeftScrollBar = CreateFrame("EventFrame", "BotQuestSyncRewardsLeftScrollBar", RewardsWin, "MinimalScrollBar")
LeftScrollBar:SetPoint("TOPLEFT", LeftPanel, "TOPRIGHT", 4, -2)
LeftScrollBar:SetPoint("BOTTOMLEFT", LeftPanel, "BOTTOMRIGHT", 4, 2)
if ScrollUtil and ScrollUtil.InitScrollFrameWithScrollBar then
    ScrollUtil.InitScrollFrameWithScrollBar(LeftScroll, LeftScrollBar, true)
end

local LeftContent = CreateFrame("Frame", nil, LeftScroll)
LeftContent:SetSize(212, 370)
LeftScroll:SetScrollChild(LeftContent)

local RefreshRewardsBtn = CreateFrame("Button", nil, RewardsWin, "UIPanelButtonTemplate")
RefreshRewardsBtn:SetSize(220, 24)
RefreshRewardsBtn:SetPoint("TOPLEFT", LeftPanel, "BOTTOMLEFT", 0, -4)    ---------------------------------
RefreshRewardsBtn:SetText(L.REWARDS_BTN_REFRESH or "Refresh")
RefreshRewardsBtn:SetScript("OnClick", function()
    if BotQuestSync_TriggerGroupScan then
        BotQuestSync_TriggerGroupScan()
    end
end)

local RightPane = CreateFrame("Frame", nil, RewardsWin)
RightPane:SetPoint("TOPLEFT", LeftScrollBar, "TOPRIGHT", 4, 2)
RightPane:SetPoint("BOTTOMRIGHT", RewardsWin, "BOTTOMRIGHT", -11, 10)
ApplyAtlasOrDarkBg(RightPane, "groupfinder-background", 0.95, 0.95, 0.95)
ApplyOrnateFrameBorder(RightPane, "common-insideframe", 8124459, 2)

local EmptyRightText = RightPane:CreateFontString(nil, "OVERLAY", "GameFontDisable")
EmptyRightText:SetPoint("CENTER")
EmptyRightText:SetWidth(380)
EmptyRightText:SetText(L.REWARDS_SELECT_QUEST or "Select a quest on the left")

local QuestTitleBtn = CreateFrame("Button", nil, RightPane)
QuestTitleBtn:SetPoint("TOPLEFT", RightPane, "TOPLEFT", 12, -10)
QuestTitleBtn:SetPoint("TOPRIGHT", RightPane, "TOPRIGHT", -12, -10)
QuestTitleBtn:SetHeight(22)

local QuestHeaderLabel = QuestTitleBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
QuestHeaderLabel:SetAllPoints()
QuestHeaderLabel:SetJustifyH("LEFT")
QuestHeaderLabel:SetWordWrap(false)

QuestTitleBtn:SetScript("OnEnter", function(self)
    if SelectedRewardQuestID then
        local link = SafeGetQuestLink(SelectedRewardQuestID, QuestHeaderLabel:GetText())
        if link then
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
            GameTooltip:SetHyperlink(link)
            GameTooltip:Show()
        end
    end
end)
QuestTitleBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
QuestTitleBtn:SetScript("OnClick", function()
    if SelectedRewardQuestID and IsShiftKeyDown() then
        local link = SafeGetQuestLink(SelectedRewardQuestID, QuestHeaderLabel:GetText())
        if link then ChatFrame_OpenChat(link) end
    end
end)

local HeaderDivider = RightPane:CreateTexture(nil, "ARTWORK")
HeaderDivider:SetHeight(1)
HeaderDivider:SetPoint("TOPLEFT", RightPane, "TOPLEFT", 10, -36)
HeaderDivider:SetPoint("TOPRIGHT", RightPane, "TOPRIGHT", -10, -36)
HeaderDivider:SetColorTexture(1.0, 0.82, 0.0, 0.3)

local RewardsHeaderCollapsed = false

local ServerHeaderCard = CreateFrame("Frame", nil, RightPane, "BackdropTemplate")
ServerHeaderCard:SetPoint("TOPLEFT", HeaderDivider, "BOTTOMLEFT", 0, -6)
ServerHeaderCard:SetPoint("TOPRIGHT", HeaderDivider, "BOTTOMRIGHT", 0, -6)
ServerHeaderCard:SetHeight(138) -- BQS_PREBETA_FIX_V1
ServerHeaderCard:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = false, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
})
ServerHeaderCard:SetBackdropColor(0.08, 0.08, 0.08, 0.35)
ServerHeaderCard:SetBackdropBorderColor(0.45, 0.42, 0.36, 0.70)

local CollapseRewardsHeaderBtn = CreateFrame("Button", nil, ServerHeaderCard)
CollapseRewardsHeaderBtn:SetSize(20, 20)
CollapseRewardsHeaderBtn:SetPoint("RIGHT", ServerHeaderCard, "TOPRIGHT", -5, -13)
CollapseRewardsHeaderBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-CollapseButton-Up")
CollapseRewardsHeaderBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-CollapseButton-Down")
CollapseRewardsHeaderBtn:SetDisabledTexture("Interface\\Buttons\\UI-Panel-CollapseButton-Up")
local disTex = CollapseRewardsHeaderBtn:GetDisabledTexture()
if disTex then
    disTex:SetDesaturated(true)
    disTex:SetVertexColor(0.55, 0.55, 0.55, 0.85)
end
CollapseRewardsHeaderBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
CollapseRewardsHeaderBtn:SetScript("OnEnter", function(self)
    if not self:IsEnabled() then
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText(L.REWARDS_SERVER_LABEL or "Server bot reward setting", 1, 0.82, 0)
        GameTooltip:AddLine(L.REWARDS_SERVER_COLLAPSE_LOCKED or "Select how the server is configured before collapsing this panel.", 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end
end)
CollapseRewardsHeaderBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local CollapsedColDivider = ServerHeaderCard:CreateTexture(nil, "ARTWORK")
CollapsedColDivider:SetWidth(1)
CollapsedColDivider:SetPoint("TOPLEFT", ServerHeaderCard, "TOPLEFT", 268, -5)
CollapsedColDivider:SetPoint("BOTTOMLEFT", ServerHeaderCard, "BOTTOMLEFT", 268, 5)
CollapsedColDivider:SetColorTexture(1.0, 0.82, 0.0, 0.18)
CollapsedColDivider:Hide()

local CollapsedSummaryIcon = ServerHeaderCard:CreateTexture(nil, "OVERLAY")
CollapsedSummaryIcon:SetSize(18, 18)
CollapsedSummaryIcon:SetPoint("LEFT", ServerHeaderCard, "LEFT", 7, 0)
if ServerHeaderCard.CreateMaskTexture and CollapsedSummaryIcon.AddMaskTexture then
    local cMask = ServerHeaderCard:CreateMaskTexture()
    cMask:SetAllPoints(CollapsedSummaryIcon)
    cMask:SetTexture(2922105, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    CollapsedSummaryIcon:AddMaskTexture(cMask)
else
    CollapsedSummaryIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end
CollapsedSummaryIcon:Hide()

local CollapsedSummaryIconBorder = ServerHeaderCard:CreateTexture(nil, "OVERLAY", nil, 2)
CollapsedSummaryIconBorder:SetAllPoints(CollapsedSummaryIcon)
CollapsedSummaryIconBorder:SetTexture(651080)
CollapsedSummaryIconBorder:SetVertexColor(0.6, 0.6, 0.6, 1.0)
CollapsedSummaryIconBorder:Hide()

local CollapsedSummaryLabel = ServerHeaderCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
CollapsedSummaryLabel:SetPoint("LEFT", CollapsedSummaryIcon, "RIGHT", 6, 0)
CollapsedSummaryLabel:SetPoint("RIGHT", CollapsedColDivider, "LEFT", -6, 0)
CollapsedSummaryLabel:SetJustifyH("LEFT")
CollapsedSummaryLabel:SetJustifyV("MIDDLE")
CollapsedSummaryLabel:SetWordWrap(false)
CollapsedSummaryLabel:Hide()

local CollapsedRightLabel = ServerHeaderCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
CollapsedRightLabel:SetPoint("LEFT", CollapsedColDivider, "RIGHT", 8, 0)
CollapsedRightLabel:SetPoint("RIGHT", CollapseRewardsHeaderBtn, "LEFT", -6, 0)
CollapsedRightLabel:SetJustifyH("LEFT")
CollapsedRightLabel:SetJustifyV("MIDDLE")
CollapsedRightLabel:SetWordWrap(false)
CollapsedRightLabel:SetTextColor(1.0, 0.82, 0.0)
CollapsedRightLabel:Hide()

local ServerHelpBtn = CreateFrame("Button", nil, ServerHeaderCard)
ServerHelpBtn:SetSize(23, 23)
ServerHelpBtn:SetPoint("LEFT", ServerHeaderCard, "TOPLEFT", 7, -13)

ServerHelpBtn.icon = ServerHelpBtn:CreateTexture(nil, "ARTWORK")
ServerHelpBtn.icon:SetAllPoints()
ServerHelpBtn.icon:SetTexture("Interface\\COMMON\\help-i")

ServerHelpBtn.pulseGlow = ServerHelpBtn:CreateTexture(nil, "OVERLAY")
ServerHelpBtn.pulseGlow:SetAllPoints()
ServerHelpBtn.pulseGlow:SetTexture("Interface\\COMMON\\help-i")
ServerHelpBtn.pulseGlow:SetBlendMode("ADD")
ServerHelpBtn.pulseGlow:SetVertexColor(1.0, 0.82, 0.0, 0.85)

ServerHelpBtn.hlTex = ServerHelpBtn:CreateTexture(nil, "HIGHLIGHT")
ServerHelpBtn.hlTex:SetAllPoints()
ServerHelpBtn.hlTex:SetTexture("Interface\\COMMON\\help-i")
ServerHelpBtn.hlTex:SetBlendMode("ADD")
ServerHelpBtn.hlTex:SetVertexColor(1.0, 0.90, 0.40, 0.45)

ServerHelpBtn.waveOverlay = CreateFrame("Frame", nil, ServerHelpBtn)
ServerHelpBtn.waveOverlay:SetSize(48, 48)
ServerHelpBtn.waveOverlay:SetPoint("CENTER", ServerHelpBtn, "CENTER", 0, 0)
ServerHelpBtn.waveOverlay:SetFrameLevel(math.max(1, ServerHelpBtn:GetFrameLevel() - 1))
ServerHelpBtn.waveOverlay:Hide()

ServerHelpBtn.waveAnim = ServerHelpBtn.waveOverlay:CreateAnimationGroup()
ServerHelpBtn.waveAnim:SetLooping("REPEAT")

for wIdx = 1, 3 do
    local ring = ServerHelpBtn.waveOverlay:CreateTexture(nil, "BACKGROUND")
    ring:SetPoint("CENTER")
    ring:SetSize(14, 14)
    ring:SetTexture("Interface\\Minimap\\Ping\\ping2")
    ring:SetBlendMode("ADD")
    ring:SetVertexColor(1.0, 0.82, 0.0, 1.0)
    ring:SetAlpha(0)

    local delay = (wIdx - 1) * 0.35
    local scaleUp = ServerHelpBtn.waveAnim:CreateAnimation("Scale")
    scaleUp:SetTarget(ring)
    scaleUp:SetStartDelay(delay)
    scaleUp:SetDuration(1.05)
    scaleUp:SetScaleFrom(0.5, 0.5)
    scaleUp:SetScaleTo(2.3, 2.3)
    scaleUp:SetSmoothing("OUT")

    local fadeIn = ServerHelpBtn.waveAnim:CreateAnimation("Alpha")
    fadeIn:SetTarget(ring)
    fadeIn:SetStartDelay(delay)
    fadeIn:SetDuration(0.15)
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(0.85)

    local fadeOut = ServerHelpBtn.waveAnim:CreateAnimation("Alpha")
    fadeOut:SetTarget(ring)
    fadeOut:SetStartDelay(delay + 0.15)
    fadeOut:SetDuration(0.9)
    fadeOut:SetFromAlpha(0.85)
    fadeOut:SetToAlpha(0)
end
ServerHelpBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(L.REWARDS_SERVER_HELP_TITLE or "How to identify the server setting", 1, 0.82, 0)
    GameTooltip:AddLine(L.REWARDS_SERVER_HELP_BODY or "", 0.92, 0.92, 0.92, true)
    GameTooltip:Show()
end)
ServerHelpBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local ServerModeHeader = ServerHeaderCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
ServerModeHeader:SetPoint("LEFT", ServerHelpBtn, "RIGHT", 4, 0)
ServerModeHeader:SetPoint("RIGHT", CollapseRewardsHeaderBtn, "LEFT", -6, 0)
ServerModeHeader:SetJustifyH("LEFT")
ServerModeHeader:SetJustifyV("MIDDLE")
ServerModeHeader:SetWordWrap(false)
ServerModeHeader:SetTextColor(1.0, 0.82, 0.0)
ServerModeHeader:SetText(L.REWARDS_SERVER_LABEL or "Server bot reward setting:")

local HeaderInnerLine = ServerHeaderCard:CreateTexture(nil, "ARTWORK")
HeaderInnerLine:SetHeight(1)
HeaderInnerLine:SetPoint("TOPLEFT", ServerHeaderCard, "TOPLEFT", 7, -26)
HeaderInnerLine:SetPoint("TOPRIGHT", ServerHeaderCard, "TOPRIGHT", -7, -26)
HeaderInnerLine:SetColorTexture(1.0, 0.82, 0.0, 0.18)

local HeaderBottomLine = ServerHeaderCard:CreateTexture(nil, "ARTWORK")
HeaderBottomLine:SetHeight(1)
HeaderBottomLine:SetPoint("BOTTOMLEFT", ServerHeaderCard, "BOTTOMLEFT", 7, 21)
HeaderBottomLine:SetPoint("BOTTOMRIGHT", ServerHeaderCard, "BOTTOMRIGHT", -7, 21)
HeaderBottomLine:SetColorTexture(1.0, 0.82, 0.0, 0.18)

local HeaderColDivider = ServerHeaderCard:CreateTexture(nil, "ARTWORK")
HeaderColDivider:SetWidth(1)
HeaderColDivider:SetPoint("TOPLEFT", ServerHeaderCard, "TOPLEFT", 184, -30)
HeaderColDivider:SetPoint("BOTTOMLEFT", HeaderBottomLine, "TOPLEFT", 177, 5)
HeaderColDivider:SetColorTexture(1.0, 0.82, 0.0, 0.18)

local ServerConfirmBlocker = CreateFrame("Button", nil, UIParent)
ServerConfirmBlocker:SetAllPoints()
ServerConfirmBlocker:SetFrameStrata("FULLSCREEN")
ServerConfirmBlocker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
ServerConfirmBlocker:Hide()

local ServerConfirmDialog = CreateFrame("Frame", "BotQuestSyncServerModeConfirmDialog", UIParent, "BackdropTemplate")
ServerConfirmDialog:SetSize(340, 185)
ServerConfirmDialog:SetPoint("CENTER")
ServerConfirmDialog:SetFrameStrata("FULLSCREEN_DIALOG")
ServerConfirmDialog:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 }
})
ServerConfirmDialog:EnableMouse(true)
ServerConfirmDialog:Hide()

ServerConfirmDialog.title = ServerConfirmDialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
ServerConfirmDialog.title:SetPoint("TOP", 0, -14)

ServerConfirmDialog.desc = ServerConfirmDialog:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
ServerConfirmDialog.desc:SetPoint("TOPLEFT", 18, -42)
ServerConfirmDialog.desc:SetPoint("TOPRIGHT", -18, -42)
ServerConfirmDialog.desc:SetJustifyH("LEFT")
ServerConfirmDialog.desc:SetWordWrap(true)

local PendingServerModeValue = nil
local function CloseServerConfirmDialog()
    PendingServerModeValue = nil
    ServerConfirmDialog:Hide()
    ServerConfirmBlocker:Hide()
end

ServerConfirmBlocker:SetScript("OnClick", CloseServerConfirmDialog)

local ServerDlgConfirmBtn = CreateFrame("Button", nil, ServerConfirmDialog, "UIPanelButtonTemplate")
ServerDlgConfirmBtn:SetSize(120, 24)
ServerDlgConfirmBtn:SetPoint("BOTTOMRIGHT", ServerConfirmDialog, "BOTTOM", -6, 14)
ServerDlgConfirmBtn:SetText(L.REWARDS_SRV_CONFIRM_BTN or "Confirm")
ServerDlgConfirmBtn:SetScript("OnClick", function()
    if PendingServerModeValue and BotQuestSyncDB and BotQuestSyncDB.settings then
        BotQuestSyncDB.settings.serverRewardMode = PendingServerModeValue
        BotQuestSyncDB.settings.rewardDefaultMode = "ask"
    end
    CloseServerConfirmDialog()
    if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
end)

local ServerDlgCancelBtn = CreateFrame("Button", nil, ServerConfirmDialog, "UIPanelButtonTemplate")
ServerDlgCancelBtn:SetSize(120, 24)
ServerDlgCancelBtn:SetPoint("BOTTOMLEFT", ServerConfirmDialog, "BOTTOM", 6, 14)
ServerDlgCancelBtn:SetText(L.REWARDS_SRV_CANCEL_BTN or "Cancel")
ServerDlgCancelBtn:SetScript("OnClick", CloseServerConfirmDialog)

RewardsWin:HookScript("OnHide", CloseServerConfirmDialog)

local ServerModeButtons = {}
local SERVER_MODE_DEFS = {
    {
        value = "bot",
        icon = "Interface\\Icons\\INV_Gizmo_02",
        titleKey = "REWARDS_SRV_BOT_TITLE",
        descKey = "REWARDS_SRV_BOT_DESC",
        fallbackTitle = "Bot chooses",
        fallbackDesc = "Bots pick the best reward automatically."
    },
    {
        value = "ask",
        icon = "Interface\\Icons\\INV_Misc_Note_01",
        titleKey = "REWARDS_SRV_ASK_TITLE",
        descKey = "REWARDS_SRV_ASK_DESC",
        fallbackTitle = "Asks player",
        fallbackDesc = "Bots ask you in chat before completing quests with reward choices."
    }
}

for idx, sDef in ipairs(SERVER_MODE_DEFS) do
    local sBtn = CreateFrame("Button", nil, ServerHeaderCard, "BackdropTemplate")
    sBtn:SetSize(168, 30)
    sBtn:SetPoint("TOPLEFT", ServerHeaderCard, "TOPLEFT", 8, -31 - (idx - 1) * 34)
    sBtn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    sBtn:SetBackdropColor(0.16, 0.16, 0.20, 0.90)
    sBtn:SetBackdropBorderColor(0.50, 0.45, 0.32, 0.75)

    sBtn.pulseGlow = sBtn:CreateTexture(nil, "ARTWORK", nil, 2)
    sBtn.pulseGlow:SetPoint("TOPLEFT", 2, -2)
    sBtn.pulseGlow:SetPoint("BOTTOMRIGHT", -2, 2)
    sBtn.pulseGlow:SetTexture("Interface\\Buttons\\WHITE8x8")
    sBtn.pulseGlow:SetBlendMode("ADD")
    sBtn.pulseGlow:SetVertexColor(1.0, 0.82, 0.0, 0.22)

    sBtn.check = sBtn:CreateTexture(nil, "OVERLAY")
    sBtn.check:SetSize(19, 19)
    sBtn.check:SetPoint("LEFT", 6, 0)
    if sBtn.check.SetAtlas then
        sBtn.check:SetAtlas("UI-QuestTracker-Tracker-Check", false)
    end
    if not sBtn.check.GetAtlas or not sBtn.check:GetAtlas() then
        sBtn.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    end

    sBtn.checkGlow = sBtn:CreateTexture(nil, "OVERLAY", nil, 1)
    sBtn.checkGlow:SetSize(16, 16)
    sBtn.checkGlow:SetPoint("CENTER", sBtn.check, "CENTER", 0, 0)
    if sBtn.checkGlow.SetAtlas then
        sBtn.checkGlow:SetAtlas("UI-QuestTracker-Tracker-Check", false)
    end
    sBtn.checkGlow:SetBlendMode("ADD")
    sBtn.checkGlow:Hide()

    sBtn.icon = sBtn:CreateTexture(nil, "OVERLAY")
    sBtn.icon:SetSize(20, 20)
    sBtn.icon:SetPoint("LEFT", sBtn.check, "RIGHT", 4, 0)
    sBtn.icon:SetTexture(sDef.icon)
    if sBtn.CreateMaskTexture and sBtn.icon.AddMaskTexture then
        sBtn.iconMask = sBtn:CreateMaskTexture()
        sBtn.iconMask:SetAllPoints(sBtn.icon)
        sBtn.iconMask:SetTexture(2922105, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        sBtn.icon:AddMaskTexture(sBtn.iconMask)
    else
        sBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    sBtn.iconBorder = sBtn:CreateTexture(nil, "OVERLAY", nil, 2)
    sBtn.iconBorder:SetAllPoints(sBtn.icon)
    sBtn.iconBorder:SetTexture(651080)
    sBtn.iconBorder:SetVertexColor(0.6, 0.6, 0.6, 1.0)

    sBtn.label = sBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sBtn.label:SetPoint("LEFT", sBtn.icon, "RIGHT", 6, 0)
    sBtn.label:SetPoint("RIGHT", -6, 0)
    sBtn.label:SetJustifyH("LEFT")
    sBtn.label:SetWordWrap(false)
    sBtn.label:SetText(L[sDef.titleKey] or sDef.fallbackTitle)

    sBtn:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight", "ADD")
    local hl = sBtn:GetHighlightTexture()
    if hl then
        hl:ClearAllPoints()
        hl:SetPoint("TOPLEFT", 2, -2)
        hl:SetPoint("BOTTOMRIGHT", -2, 2)
        hl:SetVertexColor(1.0, 0.82, 0.0, 0.28)
    end

    sBtn.modeValue = sDef.value
    sBtn.titleKey = sDef.titleKey
    sBtn.descKey = sDef.descKey
    sBtn.fallbackTitle = sDef.fallbackTitle
    sBtn.fallbackDesc = sDef.fallbackDesc

    sBtn:SetScript("OnEnter", function(self)
        if ServerConfirmDialog:IsShown() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(L[self.titleKey] or self.fallbackTitle, 1, 0.82, 0)
        GameTooltip:AddLine(L[self.descKey] or self.fallbackDesc, 0.92, 0.92, 0.92, true)
        GameTooltip:Show()
    end)
    sBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    sBtn:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        PendingServerModeValue = self.modeValue
        ServerConfirmDialog.title:SetText(L[self.titleKey] or self.fallbackTitle)
        ServerConfirmDialog.desc:SetText(L[self.descKey] or self.fallbackDesc)
        ServerConfirmBlocker:Show()
        ServerConfirmDialog:Show()
    end)
    ServerModeButtons[idx] = sBtn
end

local ServerPulseTimer = 0
RightPane:HookScript("OnUpdate", function(_, elapsed)
    local confirmedSrvMode = BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.serverRewardMode
    if RewardsHeaderCollapsed or confirmedSrvMode == "bot" or confirmedSrvMode == "ask" then
        ServerHelpBtn.pulseGlow:Hide()
        if ServerHelpBtn.waveOverlay:IsShown() then
            ServerHelpBtn.waveAnim:Stop()
            ServerHelpBtn.waveOverlay:Hide()
        end
        ServerHeaderCard:SetBackdropBorderColor(0.45, 0.42, 0.36, 0.70)
        for _, sBtn in ipairs(ServerModeButtons) do sBtn.pulseGlow:Hide() end
        return
    end
    if not ServerHelpBtn.waveOverlay:IsShown() then
        ServerHelpBtn.waveOverlay:Show()
        ServerHelpBtn.waveAnim:Play()
    end
    ServerPulseTimer = ServerPulseTimer + elapsed
    local wave = 0.35 + 0.65 * math.abs(math.sin(ServerPulseTimer * 3.2))
    ServerHelpBtn.pulseGlow:SetAlpha(wave * 0.45)
    ServerHelpBtn.pulseGlow:Show()
    ServerHeaderCard:SetBackdropBorderColor(1.0, 0.82, 0.0, 0.45 + 0.45 * wave)
    for _, sBtn in ipairs(ServerModeButtons) do
        sBtn.pulseGlow:SetAlpha(wave * 0.35)
        sBtn:SetBackdropBorderColor(1.0, 0.82, 0.0, 0.55 + 0.45 * wave)
        sBtn.pulseGlow:Show()
    end
end)

local UsableHintLabel = ServerHeaderCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
UsableHintLabel:SetPoint("TOPLEFT", ServerHeaderCard, "TOPLEFT", 192, -31)
UsableHintLabel:SetPoint("RIGHT", ServerHeaderCard, "RIGHT", -8, 0)
UsableHintLabel:SetJustifyH("LEFT")
UsableHintLabel:SetWordWrap(true)
if UsableHintLabel.SetTextScale then UsableHintLabel:SetTextScale(0.95) end
UsableHintLabel._bqsNoScale = true
UsableHintLabel:SetTextColor(0.95, 0.82, 0.35)
UsableHintLabel:SetText("|cffffffff-|r " .. (L.REWARDS_USABLE_HINT or "Unusable items for the bot's class are dimmed"))

local LockChoiceHintLabel = ServerHeaderCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
LockChoiceHintLabel:SetPoint("TOPLEFT", UsableHintLabel, "BOTTOMLEFT", 0, -2)
LockChoiceHintLabel:SetPoint("RIGHT", ServerHeaderCard, "RIGHT", -8, 0)
LockChoiceHintLabel:SetJustifyH("LEFT")
LockChoiceHintLabel:SetWordWrap(true)
if LockChoiceHintLabel.SetTextScale then LockChoiceHintLabel:SetTextScale(0.90) end
LockChoiceHintLabel._bqsMaxHeight = 50
LockChoiceHintLabel:SetTextColor(0.95, 0.82, 0.35)
LockChoiceHintLabel:SetText("|cffffffff-|r " .. (L.REWARDS_LOCK_HINT or "Once you confirm a reward for a bot on a quest, you cannot revert it back to the default mode (chooses/asks) for this quest, you can only select a different reward"))

local ControlsHintLabel = ServerHeaderCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ControlsHintLabel:SetPoint("BOTTOMLEFT", ServerHeaderCard, "BOTTOMLEFT", 8, 6)
ControlsHintLabel:SetPoint("BOTTOMRIGHT", ServerHeaderCard, "BOTTOMRIGHT", -8, 6)
ControlsHintLabel:SetJustifyH("CENTER")
ControlsHintLabel:SetWordWrap(false)
if ControlsHintLabel.SetTextScale then ControlsHintLabel:SetTextScale(0.90) end
ControlsHintLabel:SetTextColor(0.75, 0.75, 0.75)
local combinedControlsHint = (L.REWARDS_CONTROLS_HINT or "Click — assign  •  Alt+Click — assign to all  •  Shift+Click — link  •  Ctrl+Click — preview"):gsub("\n", " • ")
combinedControlsHint = combinedControlsHint:gsub("%s*•%s*", "  |cffffd100|||r  ")
ControlsHintLabel:SetText(combinedControlsHint)

CollapseRewardsHeaderBtn:SetScript("OnClick", function(self)
    local srv = BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.serverRewardMode
    if srv ~= "bot" and srv ~= "ask" then return end
    RewardsHeaderCollapsed = not RewardsHeaderCollapsed
    if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
end)

local ResetQuestBtn = CreateFrame("Button", nil, RightPane, "UIPanelButtonTemplate")
ResetQuestBtn:SetSize(145, 24)
ResetQuestBtn:SetPoint("BOTTOMLEFT", RightPane, "BOTTOMLEFT", 11, 13)
ResetQuestBtn:SetText(L.REWARDS_BTN_RESET_CHOICE or L.REWARDS_BTN_RESET_QUEST or "Reset Choice")
ResetQuestBtn:Disable()

local ConfirmRewardsBtn = CreateFrame("Button", nil, RightPane, "UIPanelButtonTemplate")
ConfirmRewardsBtn:SetSize(145, 24)
ConfirmRewardsBtn:SetPoint("BOTTOMRIGHT", RightPane, "BOTTOMRIGHT", -11, 13)
ConfirmRewardsBtn:SetText(L.REWARDS_BTN_CONFIRM or "Confirm Choice")
ConfirmRewardsBtn:Disable()

function BotQuestSync_RefreshRewardsWindowUI()
    local wTitle = L.REWARDS_WIN_TITLE or "Bot Reward Selection"
    if RewardsWin.TitleContainer and RewardsWin.TitleContainer.TitleText then
        RewardsWin.TitleContainer.TitleText:SetText(wTitle)
    elseif RewardsWin.TitleText then
        RewardsWin.TitleText:SetText(wTitle)
    end
    RefreshRewardsBtn:SetText(L.REWARDS_BTN_REFRESH or "Refresh")
    EmptyRightText:SetText(L.REWARDS_SELECT_QUEST or "Select a quest on the left")
    ServerModeHeader:SetText(L.REWARDS_SERVER_LABEL or "Server bot reward setting:")
    ServerDlgConfirmBtn:SetText(L.REWARDS_SRV_CONFIRM_BTN or "Confirm")
    ServerDlgCancelBtn:SetText(L.REWARDS_SRV_CANCEL_BTN or "Cancel")
    for _, sb in ipairs(ServerModeButtons) do
        if sb.label and sb.titleKey then
            sb.label:SetText(L[sb.titleKey] or sb.fallbackTitle or "")
        end
    end
    UsableHintLabel:SetText("|cffffffff-|r " .. (L.REWARDS_USABLE_HINT or "Unusable items for the bot's class are dimmed"))
    LockChoiceHintLabel:SetText("|cffffffff-|r " .. (L.REWARDS_LOCK_HINT or "Once you confirm a reward for a bot on a quest, you cannot revert it back to the default mode (chooses/asks) for this quest, you can only select a different reward"))
    BQS_AutoFitFontString(LockChoiceHintLabel, (ServerHeaderCard:GetWidth() or 430) - 200, 7.0)
    local cHint = (L.REWARDS_CONTROLS_HINT or "Click — assign  •  Alt+Click — assign to all  •  Shift+Click — link  •  Ctrl+Click — preview"):gsub("\n", " • ")
    cHint = cHint:gsub("%s*•%s*", "  |cffffd100|||r  ")
    ControlsHintLabel:SetText(cHint)
    BQS_AutoFitFontString(ControlsHintLabel, 405, 4.5)
    ResetQuestBtn:SetText(L.REWARDS_BTN_RESET_CHOICE or L.REWARDS_BTN_RESET_QUEST or "Reset Choice")
    ConfirmRewardsBtn:SetText(L.REWARDS_BTN_CONFIRM or "Confirm Choice")
    if RewardsWin then BQS_AutoFitContainer(RewardsWin) end
    if ServerConfirmDialog then BQS_AutoFitContainer(ServerConfirmDialog) end
end
if RewardsWin then
    RewardsWin:HookScript("OnShow", function()
        if BotQuestSync_RefreshRewardsWindowUI then BotQuestSync_RefreshRewardsWindowUI() end
            if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
    end)
end
if HiddenClassQuestsWin then
    HiddenClassQuestsWin:HookScript("OnShow", function()
        if BQS_ClassQuests and BQS_ClassQuests.RefreshHiddenWindow then
            BQS_ClassQuests.RefreshHiddenWindow()
        else
            BQS_AutoFitContainer(HiddenClassQuestsWin)
        end
    end)
end

local BQS_ScaleWatcher = CreateFrame("Frame")
BQS_ScaleWatcher:RegisterEvent("DISPLAY_SIZE_CHANGED")
BQS_ScaleWatcher:RegisterEvent("UI_SCALE_CHANGED")
BQS_ScaleWatcher:SetScript("OnEvent", function()
    if SyncFrame and SyncFrame:IsShown() then BQS_AutoFitContainer(SyncFrame) end
    if RewardsWin and RewardsWin:IsShown() and BotQuestSync_RefreshRewardsWindowUI then
        BotQuestSync_RefreshRewardsWindowUI()
    end
    if HiddenClassQuestsWin and HiddenClassQuestsWin:IsShown() and BQS_ClassQuests and BQS_ClassQuests.RefreshHiddenWindow then
        BQS_ClassQuests.RefreshHiddenWindow()
    end
    if MainContent and MainContent:IsShown() then BQS_AutoFitContainer(MainContent) end
    if IconsSubPanel and IconsSubPanel:IsShown() then BQS_AutoFitContainer(IconsSubPanel) end
end)



local function GetBotsWithRewardQuest(questID)
    local allBots = GetGroupBots()
    if not questID then return allBots end
    local myQuestsByID = {}
    for _, q in ipairs(GetMyQuestList()) do
        myQuestsByID[q.questID] = q
    end
    local currentAreaID = nil
    if C_Map and C_Map.GetBestMapForUnit and BotQuestSync_ResolveAreaFromMap then
        currentAreaID = BotQuestSync_ResolveAreaFromMap(C_Map.GetBestMapForUnit("player"))
    end
    local filtered = {}
    for _, b in ipairs(allBots) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower, data in pairs(bList) do
                local preferNoObj = (data.status == "done")
                local resolvedID = ResolveBestQuestID(enLower, myQuestsByID, preferNoObj, currentAreaID)
                if resolvedID == questID then
                    table.insert(filtered, b)
                    break
                end
            end
        end
    end
    return filtered
end

local BotsDivider = RightPane:CreateTexture(nil, "ARTWORK")
BotsDivider:SetHeight(1)
BotsDivider:SetPoint("TOPLEFT", ServerHeaderCard, "BOTTOMLEFT", 0, -6)
BotsDivider:SetPoint("TOPRIGHT", ServerHeaderCard, "BOTTOMRIGHT", 0, -6)
BotsDivider:SetColorTexture(1.0, 0.82, 0.0, 0.3)

local function GetConfirmedBotReward(questID, botShort)
    if BotQuestSyncDB and BotQuestSyncDB.confirmedRewardChoices and BotQuestSyncDB.confirmedRewardChoices[questID] then
        return BotQuestSyncDB.confirmedRewardChoices[questID][botShort]
    end
    return nil
end

local function SetConfirmedBotReward(questID, botShort, itemID)
    if not BotQuestSyncDB or not questID or not botShort then return end
    BotQuestSyncDB.confirmedRewardChoices = BotQuestSyncDB.confirmedRewardChoices or {}
    BotQuestSyncDB.confirmedRewardChoices[questID] = BotQuestSyncDB.confirmedRewardChoices[questID] or {}
    BotQuestSyncDB.confirmedRewardChoices[questID][botShort] = itemID
    if next(BotQuestSyncDB.confirmedRewardChoices[questID]) == nil then
        BotQuestSyncDB.confirmedRewardChoices[questID] = nil
    end
end

local function GetMostExpensiveChoiceID(questID)
    local choices = questID and BotQuestSync_QuestChoices and BotQuestSync_QuestChoices[questID]
    if not choices or #choices == 0 then return nil end
    local bestItemID = choices[1]
    local bestPrice = -1
    for _, itemID in ipairs(choices) do
        local _, _, _, _, _, _, _, _, _, _, sellPrice = SafeGetItemInfo(itemID)
        if (sellPrice or 0) > bestPrice then
            bestPrice = sellPrice or 0
            bestItemID = itemID
        end
    end
    return bestItemID
end

local BotRows = {}
local function GetBotRow(idx)
    if not BotRows[idx] then
        local row = CreateFrame("Frame", nil, RightPane, "BackdropTemplate")
        row:SetSize(416, 46)
        row:SetBackdrop({
            bgFile = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal-Desaturated",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        row:SetBackdropColor(0.22, 0.22, 0.25, 0.78)
        row:SetBackdropBorderColor(0.55, 0.48, 0.35, 0.60)

        row.classIcon = row:CreateTexture(nil, "ARTWORK")
        row.classIcon:SetSize(24, 24)
        row.classIcon:SetPoint("LEFT", 8, 0)
        row.classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")

        row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.nameText:SetPoint("LEFT", row.classIcon, "RIGHT", 6, 0)
        row.nameText:SetWidth(90)
        row.nameText:SetJustifyH("LEFT")
        row.nameText:SetWordWrap(false)

        row.lastNameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.lastNameText:SetPoint("TOPLEFT", row.nameText, "BOTTOMLEFT", 0, -1)
        row.lastNameText:SetWidth(90)
        row.lastNameText:SetJustifyH("LEFT")
        row.lastNameText:SetWordWrap(false)
        row.lastNameText:Hide()

        row.itemButtons = {}
        for cIdx = 1, 6 do
            local ib = CreateFrame("Button", nil, row)
            ib:SetSize(32, 32)
            ib:SetPoint("LEFT", row, "LEFT", 134 + (cIdx - 1) * 34, 0)

            ib.icon = ib:CreateTexture(nil, "ARTWORK")
            ib.icon:SetAllPoints()
            if ib.CreateMaskTexture and ib.icon.AddMaskTexture then
                ib.iconMask = ib:CreateMaskTexture()
                ib.iconMask:SetAllPoints(ib.icon)
                ib.iconMask:SetTexture(2922105, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                ib.icon:AddMaskTexture(ib.iconMask)
            else
                ib.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end

            ib.qualityBorder = ib:CreateTexture(nil, "OVERLAY")
            ib.qualityBorder:SetAllPoints()
            ib.qualityBorder:SetTexture(651080)
            ib.qualityBorder:SetVertexColor(0.6, 0.6, 0.6, 1.0)

            ib.selectedBorder = ib:CreateTexture(nil, "OVERLAY", nil, 1)
            ib.selectedBorder:SetAllPoints()
            ib.selectedBorder:SetTexture("Interface\\Buttons\\CheckButtonHilight")
            ib.selectedBorder:SetBlendMode("ADD")
            ib.selectedBorder:SetVertexColor(1.0, 1.0, 1.0, 0.85)
            if ib.iconMask and ib.selectedBorder.AddMaskTexture then
                ib.selectedBorder:AddMaskTexture(ib.iconMask)
            end

            ib.selectedBorder:Hide()

            ib.confirmedShadow = ib:CreateTexture(nil, "OVERLAY", nil, 3)
            ib.confirmedShadow:SetSize(22, 22)
            ib.confirmedShadow:SetPoint("BOTTOMRIGHT", 5, -5)
            ib.confirmedShadow:SetTexture("Interface\\AddOns\\BotQuestSync\\Icons\\check_shadow.tga")
            ib.confirmedShadow:SetVertexColor(0.0, 0.0, 0.0, 0.85)
            ib.confirmedShadow:Hide()

            ib.confirmedCheck = ib:CreateTexture(nil, "OVERLAY", nil, 4)
            ib.confirmedCheck:SetSize(19, 19)
            ib.confirmedCheck:SetPoint("BOTTOMRIGHT", 2, -2)
            if ib.confirmedCheck.SetAtlas then
                ib.confirmedCheck:SetAtlas("UI-QuestTracker-Tracker-Check", false)
            end
            if not ib.confirmedCheck.GetAtlas or not ib.confirmedCheck:GetAtlas() then
                ib.confirmedCheck:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
            end
            ib.confirmedCheck:SetDesaturated(true)
            ib.confirmedCheck:SetVertexColor(1.0, 0.92, 0.05, 1.0)
            ib.confirmedCheck:Hide()

            ib.confirmedGlow = ib:CreateTexture(nil, "OVERLAY", nil, 5)
            ib.confirmedGlow:SetSize(16, 16)
            ib.confirmedGlow:SetPoint("CENTER", ib.confirmedCheck, "CENTER", 0, 0)
            if ib.confirmedGlow.SetAtlas then
                ib.confirmedGlow:SetAtlas("UI-QuestTracker-Tracker-Check", false)
            end
            ib.confirmedGlow:SetDesaturated(true)
            ib.confirmedGlow:SetVertexColor(1.0, 0.85, 0.0, 0.80)
            ib.confirmedGlow:SetBlendMode("ADD")
            ib.confirmedGlow:Hide()

            ib:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

            ib:SetScript("OnEnter", function(self)
                self.isHovered = true
                if self.itemID then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetItemByID(self.itemID)
                    GameTooltip:Show()
                end
            end)
            ib:SetScript("OnLeave", function(self)
                self.isHovered = false
                ResetCursor()
                GameTooltip:Hide()
            end)
            ib:SetScript("OnUpdate", function(self)
                if self.isHovered then
                    if IsControlKeyDown() then
                        SetCursor("INSPECT_CURSOR")
                    else
                        ResetCursor()
                    end
                end
            end)
            ib:SetScript("OnClick", function(self)
                if not self.itemID or not SelectedRewardQuestID or not row.botShort then return end
                local _, itemLink = SafeGetItemInfo(self.itemID)
                if IsShiftKeyDown() then
                    if itemLink then ChatFrame_OpenChat(itemLink) end
                    return
                end
                if IsControlKeyDown() then
                    if itemLink and DressUpItemLink then DressUpItemLink(itemLink) end
                    return
                end

                if IsAltKeyDown() then
                    local eligibleBots = GetBotsWithRewardQuest(SelectedRewardQuestID)
                    if #eligibleBots == 0 then return end
                    local allHaveThisItem = true
                    for _, b in ipairs(eligibleBots) do
                        if GetBotRewardPref(SelectedRewardQuestID, b.short) ~= self.itemID then
                            allHaveThisItem = false
                            break
                        end
                    end
                    for _, b in ipairs(eligibleBots) do
                        local confirmedID = GetConfirmedBotReward(SelectedRewardQuestID, b.short)
                        if allHaveThisItem then
                            SetBotRewardPref(SelectedRewardQuestID, b.short, confirmedID)
                        else
                            SetBotRewardPref(SelectedRewardQuestID, b.short, self.itemID)
                        end
                    end
                    if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
                    return
                end

                local curPref = GetBotRewardPref(SelectedRewardQuestID, row.botShort)
                local confirmedID = GetConfirmedBotReward(SelectedRewardQuestID, row.botShort)
                if curPref == self.itemID then
                    if confirmedID and confirmedID ~= self.itemID then
                        SetBotRewardPref(SelectedRewardQuestID, row.botShort, confirmedID)
                    elseif not confirmedID then
                        SetBotRewardPref(SelectedRewardQuestID, row.botShort, nil)
                    end
                else
                    SetBotRewardPref(SelectedRewardQuestID, row.botShort, self.itemID)
                end
                if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
            end)
            ib:Hide()
            row.itemButtons[cIdx] = ib
        end


        row.mostExpBtn = CreateFrame("Button", nil, row)
        row.mostExpBtn:SetSize(32, 32)
        row.mostExpBtn:SetPoint("LEFT", row.itemButtons[6], "RIGHT", 6, 0)

        row.mostExpBtn.icon = row.mostExpBtn:CreateTexture(nil, "ARTWORK")
        row.mostExpBtn.icon:SetAllPoints()
        row.mostExpBtn.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
        if row.mostExpBtn.CreateMaskTexture and row.mostExpBtn.icon.AddMaskTexture then
            row.mostExpBtn.iconMask = row.mostExpBtn:CreateMaskTexture()
            row.mostExpBtn.iconMask:SetAllPoints(row.mostExpBtn.icon)
            row.mostExpBtn.iconMask:SetTexture(2922105, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            row.mostExpBtn.icon:AddMaskTexture(row.mostExpBtn.iconMask)
        else
            row.mostExpBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end

        row.mostExpBtn.border = row.mostExpBtn:CreateTexture(nil, "OVERLAY")
        row.mostExpBtn.border:SetAllPoints()
        row.mostExpBtn.border:SetTexture(651080)
        row.mostExpBtn.border:SetVertexColor(0.85, 0.72, 0.25, 1.0)

        row.mostExpBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        row.mostExpBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L.REWARDS_BTN_MOST_EXPENSIVE or "Most expensive item", 1, 0.82, 0)
            local bestID = SelectedRewardQuestID and GetMostExpensiveChoiceID(SelectedRewardQuestID)
            local confID = (SelectedRewardQuestID and row.botShort) and GetConfirmedBotReward(SelectedRewardQuestID, row.botShort)
            if bestID and confID == bestID then
                GameTooltip:AddLine(L.REWARDS_BTN_MOST_EXPENSIVE_CONFIRMED or "This item is already confirmed", 0.75, 0.75, 0.75, true)
                local lastLine = _G["GameTooltipTextLeft" .. GameTooltip:NumLines()]
                if lastLine then lastLine:SetFontObject("GameTooltipTextSmall") end
            end
            GameTooltip:Show()
        end)
        row.mostExpBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.mostExpBtn:SetScript("OnClick", function()
            if not SelectedRewardQuestID or not row.botShort then return end
            local bestItemID = GetMostExpensiveChoiceID(SelectedRewardQuestID)
            if not bestItemID then return end

            if IsAltKeyDown() then
                local eligibleBots = GetBotsWithRewardQuest(SelectedRewardQuestID)
                if #eligibleBots == 0 then return end
                local allHaveBest = true
                for _, b in ipairs(eligibleBots) do
                    if GetBotRewardPref(SelectedRewardQuestID, b.short) ~= bestItemID then
                        allHaveBest = false
                        break
                    end
                end
                for _, b in ipairs(eligibleBots) do
                    local confirmedID = GetConfirmedBotReward(SelectedRewardQuestID, b.short)
                    if allHaveBest then
                        SetBotRewardPref(SelectedRewardQuestID, b.short, confirmedID)
                    else
                        SetBotRewardPref(SelectedRewardQuestID, b.short, bestItemID)
                    end
                end
                if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
                return
            end

            local curPref = GetBotRewardPref(SelectedRewardQuestID, row.botShort)
            local confirmedID = GetConfirmedBotReward(SelectedRewardQuestID, row.botShort)
            if curPref == bestItemID then
                if confirmedID and confirmedID ~= bestItemID then
                    SetBotRewardPref(SelectedRewardQuestID, row.botShort, confirmedID)
                elseif not confirmedID then
                    SetBotRewardPref(SelectedRewardQuestID, row.botShort, nil)
                end
            else
                SetBotRewardPref(SelectedRewardQuestID, row.botShort, bestItemID)
            end
            if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
        end)

        row.botAutoBtn = CreateFrame("Button", nil, row)
        row.botAutoBtn:SetSize(32, 32)
        row.botAutoBtn:SetPoint("LEFT", row.mostExpBtn, "RIGHT", 2, 0)

        row.botAutoBtn.icon = row.botAutoBtn:CreateTexture(nil, "ARTWORK")
        row.botAutoBtn.icon:SetAllPoints()
        row.botAutoBtn.icon:SetTexture("Interface\\Icons\\INV_Gizmo_02")
        if row.botAutoBtn.CreateMaskTexture and row.botAutoBtn.icon.AddMaskTexture then
            row.botAutoBtn.iconMask = row.botAutoBtn:CreateMaskTexture()
            row.botAutoBtn.iconMask:SetAllPoints(row.botAutoBtn.icon)
            row.botAutoBtn.iconMask:SetTexture(2922105, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            row.botAutoBtn.icon:AddMaskTexture(row.botAutoBtn.iconMask)
        else
            row.botAutoBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end

        row.botAutoBtn.border = row.botAutoBtn:CreateTexture(nil, "OVERLAY")
        row.botAutoBtn.border:SetAllPoints()
        row.botAutoBtn.border:SetTexture(651080)
        row.botAutoBtn.border:SetVertexColor(0.6, 0.6, 0.6, 1.0)


        row.botAutoBtn.selectedBorder = row.botAutoBtn:CreateTexture(nil, "OVERLAY", nil, 1)
        row.botAutoBtn.selectedBorder:SetAllPoints()
        row.botAutoBtn.selectedBorder:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        row.botAutoBtn.selectedBorder:SetBlendMode("ADD")
        row.botAutoBtn.selectedBorder:SetVertexColor(1.0, 1.0, 1.0, 0.85)
        if row.botAutoBtn.iconMask and row.botAutoBtn.selectedBorder.AddMaskTexture then
            row.botAutoBtn.selectedBorder:AddMaskTexture(row.botAutoBtn.iconMask)
        end

        row.botAutoBtn.selectedBorder:Hide()

        row.botAutoBtn.confirmedShadow = row.botAutoBtn:CreateTexture(nil, "OVERLAY", nil, 3)
        row.botAutoBtn.confirmedShadow:SetSize(20, 20)
        row.botAutoBtn.confirmedShadow:SetPoint("BOTTOMRIGHT", 4, -4)
        if row.botAutoBtn.confirmedShadow.SetAtlas then
            row.botAutoBtn.confirmedShadow:SetAtlas("UI-QuestTracker-Tracker-Check", false)
        end
        row.botAutoBtn.confirmedShadow:SetDesaturated(true)
        row.botAutoBtn.confirmedShadow:SetVertexColor(0.0, 0.0, 0.0, 0.7)
        row.botAutoBtn.confirmedShadow:Hide()

        row.botAutoBtn.confirmedCheck = row.botAutoBtn:CreateTexture(nil, "OVERLAY", nil, 4)
        row.botAutoBtn.confirmedCheck:SetSize(19, 19)
        row.botAutoBtn.confirmedCheck:SetPoint("BOTTOMRIGHT", 2, -2)
        if row.botAutoBtn.confirmedCheck.SetAtlas then
            row.botAutoBtn.confirmedCheck:SetAtlas("UI-QuestTracker-Tracker-Check", false)
        end
        if not row.botAutoBtn.confirmedCheck.GetAtlas or not row.botAutoBtn.confirmedCheck:GetAtlas() then
            row.botAutoBtn.confirmedCheck:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        end
        row.botAutoBtn.confirmedCheck:SetDesaturated(true)
        row.botAutoBtn.confirmedCheck:SetVertexColor(0.30, 0.72, 1.0, 1.0)
        row.botAutoBtn.confirmedCheck:Hide()

        row.botAutoBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        row.botAutoBtn:SetScript("OnEnter", function(self)
            local srvMode = BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.serverRewardMode
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L.REWARDS_BTN_BOT_DECIDES or "Bot chooses automatically", 1, 0.82, 0)
            if srvMode ~= "bot" then
                GameTooltip:AddLine(L.REWARDS_BTN_BOT_DECIDES_DISABLED or "Unavailable when server mode is set to 'Asks player'", 0.85, 0.35, 0.35, true)
                local lastLine = _G["GameTooltipTextLeft" .. GameTooltip:NumLines()]
                if lastLine then lastLine:SetFontObject("GameTooltipTextSmall") end
            end
            GameTooltip:Show()
        end)
        row.botAutoBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.botAutoBtn:SetScript("OnClick", function()
            if not SelectedRewardQuestID or not row.botShort then return end
            local srvMode = BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.serverRewardMode
            if srvMode ~= "bot" then return end
            if GetConfirmedBotReward(SelectedRewardQuestID, row.botShort) then return end
            SetBotRewardPref(SelectedRewardQuestID, row.botShort, nil)
            if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
        end)

        BotRows[idx] = row
    end
    return BotRows[idx]
end

local function SetLeftQuestStatusSprite(btn, state)
    if not btn or not btn.statusIcon then return end
    local tex = btn.statusIcon
    local glow = btn.statusGlow
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", btn.iconSlot, "CENTER", 0, 0)
    tex:SetDesaturated(false)
    tex:SetVertexColor(1.0, 1.0, 1.0, 1.0)
    if glow then glow:Hide() end
    if state == "confirmed_bot" then
        tex:SetSize(18, 18)
        if tex.SetAtlas then tex:SetAtlas("UI-QuestTracker-Tracker-Check", false) end
        tex:SetDesaturated(true)
        tex:SetVertexColor(0.30, 0.72, 1.0, 1.0)
        if glow then
            glow:SetSize(18, 18)
            if glow.SetAtlas then glow:SetAtlas("UI-QuestTracker-Tracker-Check", false) end
            glow:SetDesaturated(true)
            glow:SetVertexColor(0.25, 0.65, 1.0, 0.65)
            glow:Show()
        end
    elseif state == "confirmed_item" then
        tex:SetSize(18, 18)
        if tex.SetAtlas then tex:SetAtlas("UI-QuestTracker-Tracker-Check", false) end
        tex:SetDesaturated(true)
        tex:SetVertexColor(1.0, 0.92, 0.05, 1.0)
        if glow then
            glow:SetSize(18, 18)
            if glow.SetAtlas then glow:SetAtlas("UI-QuestTracker-Tracker-Check", false) end
            glow:SetDesaturated(true)
            glow:SetVertexColor(1.0, 0.85, 0.0, 0.80)
            glow:Show()
        end
    elseif state == "selected_unconfirmed" then
        tex:SetSize(22, 22)
        if tex.SetAtlas then tex:SetAtlas("QuestNormal", false) end
    else
        tex:SetSize(22, 22)
        if tex.SetAtlas then tex:SetAtlas("QuestTurnin", false) end
    end
    tex:Show()
end

local LeftQuestButtons = {}
local function GetLeftQuestButton(idx)
    if not LeftQuestButtons[idx] then
        local btn = CreateFrame("Button", nil, LeftContent)
        btn:SetSize(212, 28)

        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
        if btn.bg.SetAtlas then
            btn.bg:SetAtlas("QuestLog-quest-glow-yellow", false)
        else
            btn.bg:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
        end
        btn.bg:SetBlendMode("ADD")
        btn.bg:SetVertexColor(1.0, 0.85, 0.25, 0.85)
        btn.bg:Hide()

        btn.hoverGlow = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.hoverGlow:SetAllPoints()
        if btn.hoverGlow.SetAtlas then
            btn.hoverGlow:SetAtlas("QuestLog-quest-glow-yellow", false)
        else
            btn.hoverGlow:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
        end
        btn.hoverGlow:SetBlendMode("ADD")
        btn.hoverGlow:SetVertexColor(1.0, 0.90, 0.45, 0.55)

        btn.iconSlot = CreateFrame("Frame", nil, btn)
        btn.iconSlot:SetSize(22, 22)
        btn.iconSlot:SetPoint("LEFT", btn, "LEFT", 4, 0)

        btn.statusIcon = btn.iconSlot:CreateTexture(nil, "ARTWORK")
        btn.statusIcon:SetSize(22, 22)
        btn.statusIcon:SetPoint("CENTER", btn.iconSlot, "CENTER", 0, 0)

        btn.statusGlow = btn.iconSlot:CreateTexture(nil, "OVERLAY")
        btn.statusGlow:SetSize(18, 18)
        btn.statusGlow:SetPoint("CENTER", btn.iconSlot, "CENTER", 0, 0)
        btn.statusGlow:SetBlendMode("ADD")
        btn.statusGlow:Hide()

        btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.text:SetPoint("LEFT", btn.iconSlot, "RIGHT", 4, 0)
        btn.text:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
        btn.text:SetJustifyH("LEFT")
        btn.text:SetWordWrap(false)

        btn:SetScript("OnEnter", function(self)
            if self.questID then
                local link = SafeGetQuestLink(self.questID, self.rawTitle)
                if link then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetHyperlink(link)
                    GameTooltip:Show()
                end
            end
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

        btn:SetScript("OnClick", function(self)
            SelectedRewardQuestID = self.questID
            BotQuestSync_RefreshRewardsWin()
        end)

        LeftQuestButtons[idx] = btn
    end
    return LeftQuestButtons[idx]
end

ResetQuestBtn:SetScript("OnClick", function()
    if not SelectedRewardQuestID or not BotQuestSyncDB then return end
    local confirmedMap = BotQuestSyncDB.confirmedRewardChoices and BotQuestSyncDB.confirmedRewardChoices[SelectedRewardQuestID]
    if confirmedMap and next(confirmedMap) ~= nil then
        BotQuestSyncDB.rewardChoices = BotQuestSyncDB.rewardChoices or {}
        BotQuestSyncDB.rewardChoices[SelectedRewardQuestID] = {}
        for botName, confItemID in pairs(confirmedMap) do
            BotQuestSyncDB.rewardChoices[SelectedRewardQuestID][botName] = confItemID
        end
    elseif BotQuestSyncDB.rewardChoices then
        BotQuestSyncDB.rewardChoices[SelectedRewardQuestID] = nil
    end
    if BotQuestSync_RefreshRewardsWin then
        BotQuestSync_RefreshRewardsWin()
    end
end)

ConfirmRewardsBtn:SetScript("OnClick", function()
    if not SelectedRewardQuestID then return end
    local bots = GetBotsWithRewardQuest(SelectedRewardQuestID)
    local sentIdx = 0
    for _, b in ipairs(bots) do
        local pref = GetBotRewardPref(SelectedRewardQuestID, b.short)
        local confID = GetConfirmedBotReward(SelectedRewardQuestID, b.short)
        if type(pref) == "number" and pref ~= confID then
            SetConfirmedBotReward(SelectedRewardQuestID, b.short, pref)
            sentIdx = sentIdx + 1
            if BotQuestSync_SendPreselectedRewardForBot then
                BotQuestSync_SendPreselectedRewardForBot(SelectedRewardQuestID, b.short, sentIdx * 0.1)
            end
        end
    end
    if BotQuestSync_RefreshRewardsWin then
        BotQuestSync_RefreshRewardsWin()
    end
end)

function BotQuestSync_RefreshRewardsWin()
    if not RewardsWin:IsShown() then return end

    RewardQuestList = CollectGroupQuestsWithChoices()

    local foundSelected = false
    if SelectedRewardQuestID then
        for _, q in ipairs(RewardQuestList) do
            if q.questID == SelectedRewardQuestID then
                foundSelected = true
                break
            end
        end
    end

    if not foundSelected then
        SelectedRewardQuestID = RewardQuestList[1] and RewardQuestList[1].questID or nil
    end

    local confirmedSrvMode = BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.serverRewardMode
    local hasConfirmedSrv = (confirmedSrvMode == "bot" or confirmedSrvMode == "ask")

    for _, b in ipairs(LeftQuestButtons) do b:Hide() end
    for i, q in ipairs(RewardQuestList) do
        local btn = GetLeftQuestButton(i)
        btn:SetPoint("TOPLEFT", 0, -(i - 1) * 29)
        btn.questID = q.questID
        btn.rawTitle = q.title or ("Quest " .. q.questID)

        local qBots = GetBotsWithRewardQuest(q.questID)
        local hasUnconfirmedChoice = false
        local hasAnyConfirmedItem = false
        local allBotsHaveConfirmedItem = (#qBots > 0)
        for _, qb in ipairs(qBots) do
            local pref = GetBotRewardPref(q.questID, qb.short)
            local confID = GetConfirmedBotReward(q.questID, qb.short)
            if type(pref) == "number" and pref ~= confID then
                hasUnconfirmedChoice = true
            end
            if confID ~= nil then
                hasAnyConfirmedItem = true
            else
                allBotsHaveConfirmedItem = false
            end
        end

        local spriteState = "unselected"
        if hasUnconfirmedChoice then
            spriteState = "selected_unconfirmed"
        elseif hasAnyConfirmedItem and (allBotsHaveConfirmedItem or confirmedSrvMode ~= "bot") then
            spriteState = "confirmed_item"
        elseif confirmedSrvMode == "bot" then
            spriteState = "confirmed_bot"
        end
        SetLeftQuestStatusSprite(btn, spriteState)

        local lvlPrefix, r, g, b = GetQuestLevelInfo(q.questID)
        btn.text:SetTextColor(r, g, b)
        btn.text:SetText(lvlPrefix .. btn.rawTitle)

        if q.questID == SelectedRewardQuestID then
            btn.bg:Show()
        else
            btn.bg:Hide()
        end
        btn:Show()
    end
    LeftContent:SetHeight(math.max(370, #RewardQuestList * 29))

    for _, br in ipairs(BotRows) do br:Hide() end

    local activeQuest = nil
    for _, q in ipairs(RewardQuestList) do
        if q.questID == SelectedRewardQuestID then activeQuest = q break end
    end

    if not activeQuest then
        EmptyRightText:SetText(#RewardQuestList == 0 and (L.REWARDS_NO_QUESTS or "No quests with reward choices") or (L.REWARDS_SELECT_QUEST or "Select a quest"))
        EmptyRightText:Show()
        QuestTitleBtn:Hide()
        HeaderDivider:Hide()
        ServerHeaderCard:Hide()
        BotsDivider:Hide()
        ResetQuestBtn:Hide()
        ConfirmRewardsBtn:Hide()
        return
    end

    EmptyRightText:Hide()
    QuestHeaderLabel:SetText(activeQuest.title)
    QuestTitleBtn:Show()
    HeaderDivider:Show()
    ServerHeaderCard:Show()

    if not hasConfirmedSrv then
        RewardsHeaderCollapsed = false
        CollapseRewardsHeaderBtn:Disable()
    else
        CollapseRewardsHeaderBtn:Enable()
    end

    if RewardsHeaderCollapsed then
        CollapseRewardsHeaderBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-ExpandButton-Up")
        CollapseRewardsHeaderBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-ExpandButton-Down")
        ServerHeaderCard:SetHeight(28)
        ServerHelpBtn:Hide()
        ServerModeHeader:Hide()
        HeaderInnerLine:Hide()
        HeaderBottomLine:Hide()
        HeaderColDivider:Hide()
        UsableHintLabel:Hide()
        LockChoiceHintLabel:Hide()
        ControlsHintLabel:Hide()
        local activeDef = (confirmedSrvMode == "bot") and SERVER_MODE_DEFS[1] or SERVER_MODE_DEFS[2]
        CollapsedSummaryIcon:SetTexture(activeDef.icon)
        CollapsedSummaryIcon:Show()
        CollapsedSummaryIconBorder:Show()
        CollapsedColDivider:Show()
        CollapsedSummaryLabel:SetText("|cffffd100" .. (L.REWARDS_SERVER_SHORT or "Server setting:") .. "|r " .. (L[activeDef.titleKey] or activeDef.fallbackTitle))
        CollapsedSummaryLabel:Show()
        CollapsedRightLabel:SetText(L.REWARDS_HELP_SHORT or "Help:")
        CollapsedRightLabel:Show()
    else
        CollapseRewardsHeaderBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-CollapseButton-Up")
        CollapseRewardsHeaderBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-CollapseButton-Down")
        ServerHeaderCard:SetHeight(138)
        CollapsedSummaryIcon:Hide()
        CollapsedSummaryIconBorder:Hide()
        CollapsedColDivider:Hide()
        CollapsedSummaryLabel:Hide()
        CollapsedRightLabel:Hide()
        ServerHelpBtn:Show()
        ServerModeHeader:Show()
        HeaderInnerLine:Show()
        HeaderBottomLine:Show()
        HeaderColDivider:Show()
        UsableHintLabel:Show()
        LockChoiceHintLabel:Show()
        ControlsHintLabel:Show()
    end

    BotsDivider:Show()
    ResetQuestBtn:Show()
    ConfirmRewardsBtn:Show()

    for _, sBtn in ipairs(ServerModeButtons) do
        local isThisSrv = (hasConfirmedSrv and confirmedSrvMode == sBtn.modeValue)
        if not hasConfirmedSrv then
            sBtn.icon:SetDesaturated(false)
            sBtn.icon:SetVertexColor(1, 1, 1)
            sBtn.check:Hide()
            if sBtn.checkGlow then sBtn.checkGlow:Hide() end
            sBtn:SetBackdropColor(0.20, 0.18, 0.14, 0.92)
            sBtn:SetBackdropBorderColor(1.0, 0.82, 0.0, 0.85)
            sBtn.label:SetTextColor(1.0, 0.90, 0.45)
        elseif isThisSrv then
            sBtn.icon:SetDesaturated(false)
            sBtn.icon:SetVertexColor(1, 1, 1)
            sBtn.check:SetDesaturated(true)
            if sBtn.modeValue == "bot" then
                sBtn.check:SetVertexColor(0.30, 0.72, 1.0, 1.0)
                if sBtn.checkGlow then
                    sBtn.checkGlow:SetDesaturated(true)
                    sBtn.checkGlow:SetVertexColor(0.25, 0.65, 1.0, 0.65)
                    sBtn.checkGlow:Show()
                end
            else
                sBtn.check:SetVertexColor(1.0, 0.92, 0.05, 1.0)
                if sBtn.checkGlow then
                    sBtn.checkGlow:SetDesaturated(true)
                    sBtn.checkGlow:SetVertexColor(1.0, 0.85, 0.0, 0.80)
                    sBtn.checkGlow:Show()
                end
            end
            sBtn.check:Show()
            sBtn:SetBackdropColor(0.28, 0.23, 0.10, 0.95)
            sBtn:SetBackdropBorderColor(1.0, 0.82, 0.0, 0.95)
            sBtn.label:SetTextColor(1.0, 0.88, 0.25)
        else
            sBtn.icon:SetDesaturated(true)
            sBtn.icon:SetVertexColor(0.45, 0.45, 0.45)
            sBtn.check:Hide()
            if sBtn.checkGlow then sBtn.checkGlow:Hide() end
            sBtn:SetBackdropColor(0.12, 0.12, 0.14, 0.70)
            sBtn:SetBackdropBorderColor(0.32, 0.32, 0.34, 0.50)
            sBtn.label:SetTextColor(0.55, 0.55, 0.55)
        end
        if RewardsHeaderCollapsed then
            sBtn:Hide()
        else
            sBtn:Show()
        end
    end

    local bots = GetBotsWithRewardQuest(activeQuest.questID)
    local showLastNames = BQS_ShouldShowLastName("rewards")
    local hasPendingConfirm = false

    local bestChoiceItemID = GetMostExpensiveChoiceID(activeQuest.questID)

    for idx, b in ipairs(bots) do
        local row = GetBotRow(idx)
        row:SetPoint("TOPLEFT", BotsDivider, "BOTTOMLEFT", 0, -8 - (idx - 1) * 50)
        row.botShort = b.short

        if b.classFile and CLASS_ICON_TCOORDS[b.classFile] then
            row.classIcon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[b.classFile]))
        end

        local cr, cg, cbCol = 1, 0.82, 0
        if b.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[b.classFile] then
            local cc = RAID_CLASS_COLORS[b.classFile]
            cr, cg, cbCol = cc.r, cc.g, cc.b
        end
        row.nameText:SetTextColor(cr, cg, cbCol)
        local firstNameOnly = (b.short and b.short:match("^([^%s]+)")) or b.short
        row.nameText:SetText(firstNameOnly)

        local lastName = (showLastNames and b.full) and b.full:match("^[^%s]+%s+(.+)$") or nil
        if lastName and lastName ~= "" then
            row.nameText:ClearAllPoints()
            row.nameText:SetPoint("LEFT", row.classIcon, "RIGHT", 7, 6)
            row.lastNameText:SetTextColor(cr, cg, cbCol)
            row.lastNameText:SetText(lastName)
            row.lastNameText:Show()
        else
            row.nameText:ClearAllPoints()
            row.nameText:SetPoint("LEFT", row.classIcon, "RIGHT", 7, 0)
            row.lastNameText:Hide()
        end

        local pref = GetBotRewardPref(activeQuest.questID, b.short)
        local confID = GetConfirmedBotReward(activeQuest.questID, b.short)
        if type(pref) == "number" and pref ~= confID then
            hasPendingConfirm = true
        end

        for cIdx = 1, 6 do
            local ib = row.itemButtons[cIdx]
            local itemID = activeQuest.choices[cIdx]
            if itemID then
                ib.itemID = itemID
                local _, _, itemQuality, _, _, _, _, _, _, icon = SafeGetItemInfo(itemID)
                if not icon and C_Item and C_Item.RequestLoadItemDataByID then
                    C_Item.RequestLoadItemDataByID(itemID)
                end
                ib.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")

                if itemQuality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[itemQuality] then
                    local qc = ITEM_QUALITY_COLORS[itemQuality]
                    ib.qualityBorder:SetVertexColor(qc.r, qc.g, qc.b, 1.0)
                else
                    ib.qualityBorder:SetVertexColor(0.6, 0.6, 0.6, 1.0)
                end

                if b.classFile and not IsItemUsableByClass(itemID, b.classFile) then
                    ib.icon:SetDesaturated(true)
                    ib.icon:SetVertexColor(0.55, 0.55, 0.55)
                else
                    ib.icon:SetDesaturated(false)
                    ib.icon:SetVertexColor(1, 1, 1)
                end

                if pref == itemID and confID ~= itemID then
                    ib.selectedBorder:Show()
                else
                    ib.selectedBorder:Hide()
                end

                if confID == itemID then
                    ib.confirmedShadow:Show()
                    ib.confirmedCheck:Show()
                    ib.confirmedGlow:Show()
                else
                    ib.confirmedShadow:Hide()
                    ib.confirmedCheck:Hide()
                    ib.confirmedGlow:Hide()
                end

                ib:Show()
            else
                ib.itemID = nil
                ib:Hide()
            end
        end

        if bestChoiceItemID and confID == bestChoiceItemID then
            row.mostExpBtn.icon:SetDesaturated(true)
            row.mostExpBtn.icon:SetVertexColor(0.50, 0.50, 0.50)
            row.mostExpBtn.border:SetVertexColor(0.40, 0.40, 0.40, 1.0)
        else
            row.mostExpBtn.icon:SetDesaturated(false)
            row.mostExpBtn.icon:SetVertexColor(1, 1, 1)
            row.mostExpBtn.border:SetVertexColor(0.85, 0.72, 0.25, 1.0)
        end

        if confirmedSrvMode == "bot" then
            row.botAutoBtn.icon:SetDesaturated(false)
            row.botAutoBtn.icon:SetVertexColor(1, 1, 1)
            row.botAutoBtn.border:SetVertexColor(0.6, 0.6, 0.6, 1.0)
            if confID == nil and type(pref) ~= "number" then
                row.botAutoBtn.selectedBorder:Hide()
                row.botAutoBtn.confirmedShadow:Show()
                row.botAutoBtn.confirmedCheck:Show()
            else
                row.botAutoBtn.selectedBorder:Hide()
                row.botAutoBtn.confirmedShadow:Hide()
                row.botAutoBtn.confirmedCheck:Hide()
            end
        else
            row.botAutoBtn.icon:SetDesaturated(true)
            row.botAutoBtn.icon:SetVertexColor(0.45, 0.45, 0.45)
            row.botAutoBtn.border:SetVertexColor(0.35, 0.35, 0.35, 1.0)
            row.botAutoBtn.selectedBorder:Hide()
            row.botAutoBtn.confirmedShadow:Hide()
            row.botAutoBtn.confirmedCheck:Hide()
        end

        row:Show()
    end

    if hasPendingConfirm then
        ResetQuestBtn:Enable()
        ConfirmRewardsBtn:Enable()
    else
        ResetQuestBtn:Disable()
        ConfirmRewardsBtn:Disable()
    end
end

function BotQuestSync_OpenRewardsWindow(questID)
    if questID then
        SelectedRewardQuestID = questID
    end
    if BotQuestSync_RefreshRewardsWindowUI then BotQuestSync_RefreshRewardsWindowUI() end
            if BotQuestSync_RefreshRewardsWin then BotQuestSync_RefreshRewardsWin() end
    RewardsWin:Show()
    BotQuestSync_RefreshRewardsWin()
end

local RewardItemLoadFrame = CreateFrame("Frame")
RewardItemLoadFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
RewardItemLoadFrame:SetScript("OnEvent", function()
    if RewardsWin:IsShown() then
        BotQuestSync_RefreshRewardsWin()
    end
end)

local TrackerRewardsBtn = CreateFrame("Button", "BotQuestSyncTrackerRewardsBtn", UIParent)
TrackerRewardsBtn:SetSize(16, 16)

local trTex = TrackerRewardsBtn:CreateTexture(nil, "ARTWORK")
trTex:SetPoint("TOPLEFT", TrackerRewardsBtn, "TOPLEFT", 0, 0)
trTex:SetPoint("BOTTOMRIGHT", TrackerRewardsBtn, "BOTTOMRIGHT", 0, 0)

local trGlowTex = TrackerRewardsBtn:CreateTexture(nil, "OVERLAY")
trGlowTex:SetPoint("TOPLEFT", TrackerRewardsBtn, "TOPLEFT", 0, 0)
trGlowTex:SetPoint("BOTTOMRIGHT", TrackerRewardsBtn, "BOTTOMRIGHT", 0, 0)
trGlowTex:SetBlendMode("ADD")
trGlowTex:SetAlpha(0)
trGlowTex:Hide()

local lootSpec = BotQuestSync_IconCatalog and BotQuestSync_IconCatalog.loot
if lootSpec then
    trTex:SetTexture(lootSpec.tex)
    trTex:SetTexCoord(lootSpec.tc[1], lootSpec.tc[2], lootSpec.tc[3], lootSpec.tc[4])
    trTex:SetVertexColor(lootSpec.col[1], lootSpec.col[2], lootSpec.col[3])
    trGlowTex:SetTexture(lootSpec.tex)
    trGlowTex:SetTexCoord(lootSpec.tc[1], lootSpec.tc[2], lootSpec.tc[3], lootSpec.tc[4])
else
    trTex:SetTexture("Interface\\GossipFrame\\VendorGossipIcon")
    trTex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    trGlowTex:SetTexture("Interface\\GossipFrame\\VendorGossipIcon")
    trGlowTex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
end
trGlowTex:SetVertexColor(1.0, 0.85, 0.0, 1.0)

TrackerRewardsBtn.waveOverlay = CreateFrame("Frame", nil, TrackerRewardsBtn)
TrackerRewardsBtn.waveOverlay:SetSize(44, 44)
TrackerRewardsBtn.waveOverlay:SetPoint("CENTER", TrackerRewardsBtn, "CENTER", 0, 0)
TrackerRewardsBtn.waveOverlay:SetFrameLevel(math.max(1, TrackerRewardsBtn:GetFrameLevel() - 1))
TrackerRewardsBtn.waveOverlay:Hide()

TrackerRewardsBtn.waveAnim = TrackerRewardsBtn.waveOverlay:CreateAnimationGroup()
TrackerRewardsBtn.waveAnim:SetLooping("REPEAT")

for wIdx = 1, 3 do
    local ring = TrackerRewardsBtn.waveOverlay:CreateTexture(nil, "BACKGROUND")
    ring:SetPoint("CENTER")
    ring:SetSize(12, 12)
    ring:SetTexture("Interface\\Minimap\\Ping\\ping2")
    ring:SetBlendMode("ADD")
    ring:SetVertexColor(1.0, 0.82, 0.0, 1.0)
    ring:SetAlpha(0)

    local delay = (wIdx - 1) * 0.35
    local scaleUp = TrackerRewardsBtn.waveAnim:CreateAnimation("Scale")
    scaleUp:SetTarget(ring)
    scaleUp:SetStartDelay(delay)
    scaleUp:SetDuration(1.05)
    scaleUp:SetScaleFrom(0.5, 0.5)
    scaleUp:SetScaleTo(2.4, 2.4)
    scaleUp:SetSmoothing("OUT")

    local fadeIn = TrackerRewardsBtn.waveAnim:CreateAnimation("Alpha")
    fadeIn:SetTarget(ring)
    fadeIn:SetStartDelay(delay)
    fadeIn:SetDuration(0.15)
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(0.85)

    local fadeOut = TrackerRewardsBtn.waveAnim:CreateAnimation("Alpha")
    fadeOut:SetTarget(ring)
    fadeOut:SetStartDelay(delay + 0.15)
    fadeOut:SetDuration(0.9)
    fadeOut:SetFromAlpha(0.85)
    fadeOut:SetToAlpha(0)
end

TrackerRewardsBtn:SetHighlightAtlas("UI-QuestTrackerButton-Yellow-Highlight", "ADD")
if not TrackerRewardsBtn:GetHighlightTexture() or not TrackerRewardsBtn:GetHighlightTexture():GetAtlas() then
    TrackerRewardsBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    local hl = TrackerRewardsBtn:GetHighlightTexture()
    if hl then hl:SetVertexColor(1.0, 0.82, 0.0) end
end

TrackerRewardsBtn:SetScript("OnMouseDown", function(self)
    trTex:ClearAllPoints()
    trTex:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -1)
    trTex:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 1, -1)
    trGlowTex:ClearAllPoints()
    trGlowTex:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -1)
    trGlowTex:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 1, -1)
end)
TrackerRewardsBtn:SetScript("OnMouseUp", function(self)
    trTex:ClearAllPoints()
    trTex:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
    trTex:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
    trGlowTex:ClearAllPoints()
    trGlowTex:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
    trGlowTex:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
end)

TrackerRewardsBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L.REWARDS_WIN_TITLE or "Bot Reward Selection", 1, 0.82, 0)
    GameTooltip:Show()
end)
TrackerRewardsBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
TrackerRewardsBtn:SetScript("OnClick", function()
    local win = _G["BotQuestSyncRewardsWindow"] or RewardsWin
    local classWin = _G["BotQuestSyncHiddenClassQuestsFrame"]
    if win and win:IsShown() then
        win:Hide()
    else
        if classWin and classWin:IsShown() then classWin:Hide() end
        BotQuestSync_OpenRewardsWindow(nil)
        if win then win:Raise() end
    end
end)

function BotQuestSync_HasUnconfirmedRewards()
    if not CollectGroupQuestsWithChoices or not GetBotsWithRewardQuest then return false end
    local qList = CollectGroupQuestsWithChoices()
    if not qList or #qList == 0 then return false end

    local confirmedSrvMode = BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.serverRewardMode
    for _, q in ipairs(qList) do
        local qBots = GetBotsWithRewardQuest(q.questID)
        local hasUnconfirmedChoice = false
        local hasAnyConfirmedItem = false
        local allBotsHaveConfirmedItem = (#qBots > 0)
        for _, qb in ipairs(qBots) do
            local pref = GetBotRewardPref(q.questID, qb.short)
            local confID = GetConfirmedBotReward(q.questID, qb.short)
            if type(pref) == "number" and pref ~= confID then
                hasUnconfirmedChoice = true
            end
            if confID ~= nil then
                hasAnyConfirmedItem = true
            else
                allBotsHaveConfirmedItem = false
            end
        end

        if hasUnconfirmedChoice then
            return true
        end
        if not (hasAnyConfirmedItem and (allBotsHaveConfirmedItem or confirmedSrvMode ~= "bot")) and confirmedSrvMode ~= "bot" then
            return true
        end
    end
    return false
end

local RewardsBtnBlinkActive = false
local RewardsBtnBlinkTimer = 0

function BotQuestSync_UpdateRewardsButtonBlink()
    RewardsBtnBlinkActive = TrackerRewardsBtn:IsShown() and BotQuestSync_HasUnconfirmedRewards()
    local mode = (BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.rewardsButtonBlinkMode) or "glow"

    if not RewardsBtnBlinkActive then
        trGlowTex:Hide()
        if TrackerRewardsBtn.waveOverlay:IsShown() then
            TrackerRewardsBtn.waveAnim:Stop()
            TrackerRewardsBtn.waveOverlay:Hide()
        end
        return
    end

    if mode == "waves" then
        trGlowTex:Hide()
        if not TrackerRewardsBtn.waveOverlay:IsShown() then
            TrackerRewardsBtn.waveOverlay:Show()
            TrackerRewardsBtn.waveAnim:Play()
        end
    else
        if TrackerRewardsBtn.waveOverlay:IsShown() then
            TrackerRewardsBtn.waveAnim:Stop()
            TrackerRewardsBtn.waveOverlay:Hide()
        end
        trGlowTex:Show()
    end
end

TrackerRewardsBtn:SetScript("OnUpdate", function(_, elapsed)
    if not RewardsBtnBlinkActive then return end
    local mode = (BotQuestSyncDB and BotQuestSyncDB.settings and BotQuestSyncDB.settings.rewardsButtonBlinkMode) or "glow"
    if mode ~= "glow" then return end
    RewardsBtnBlinkTimer = RewardsBtnBlinkTimer + elapsed
    local wave = 0.25 + 0.75 * math.abs(math.sin(RewardsBtnBlinkTimer * 3.5))
    trGlowTex:SetAlpha(wave)
end)

local TrackerClassQuestsBtn = CreateFrame("Button", "BotQuestSyncTrackerClassQuestsBtn", UIParent)
TrackerClassQuestsBtn:SetSize(16, 16)

local tcBookTex = TrackerClassQuestsBtn:CreateTexture(nil, "ARTWORK")
tcBookTex:SetSize(24, 24)
tcBookTex:SetPoint("CENTER", TrackerClassQuestsBtn, "CENTER", 0, 0)

local tcQuestTex = TrackerClassQuestsBtn:CreateTexture(nil, "OVERLAY")
tcQuestTex:SetSize(14, 14)
tcQuestTex:SetPoint("CENTER", TrackerClassQuestsBtn, "CENTER", -1, -1)

local function ApplyTrackerClassQuestsAtlases()
    local bookAtlas = SpellbookMicroButton and SpellbookMicroButton:GetNormalTexture() and SpellbookMicroButton:GetNormalTexture():GetAtlas()
    if bookAtlas and tcBookTex.SetAtlas then
        tcBookTex:SetAtlas(bookAtlas, false)
    elseif tcBookTex.SetAtlas then
        tcBookTex:SetAtlas("UI-HUD-MicroMenu-SpellbookAbilities-Up", false)
    end
    if not tcBookTex.GetAtlas or not tcBookTex:GetAtlas() then
        tcBookTex:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        tcBookTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    local questAtlas = QuestLogMicroButton and QuestLogMicroButton:GetNormalTexture() and QuestLogMicroButton:GetNormalTexture():GetAtlas()
    if questAtlas and tcQuestTex.SetAtlas then
        tcQuestTex:SetAtlas(questAtlas, false)
    elseif tcQuestTex.SetAtlas then
        tcQuestTex:SetAtlas("UI-HUD-MicroMenu-Questlog-Up", false)
    end
    if not tcQuestTex.GetAtlas or not tcQuestTex:GetAtlas() then
        tcQuestTex:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
    end
end
ApplyTrackerClassQuestsAtlases()

TrackerClassQuestsBtn:SetHighlightAtlas("UI-QuestTrackerButton-Yellow-Highlight", "ADD")
if not TrackerClassQuestsBtn:GetHighlightTexture() or not TrackerClassQuestsBtn:GetHighlightTexture():GetAtlas() then
    TrackerClassQuestsBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    local hl = TrackerClassQuestsBtn:GetHighlightTexture()
    if hl then hl:SetVertexColor(1.0, 0.82, 0.0) end
end

TrackerClassQuestsBtn:SetScript("OnMouseDown", function(self)
    tcBookTex:ClearAllPoints()
    tcBookTex:SetPoint("CENTER", self, "CENTER", 1, -1)
    tcQuestTex:ClearAllPoints()
    tcQuestTex:SetPoint("CENTER", self, "CENTER", 0, -1)
end)
TrackerClassQuestsBtn:SetScript("OnMouseUp", function(self)
    tcBookTex:ClearAllPoints()
    tcBookTex:SetPoint("CENTER", self, "CENTER", 0, 0)
    tcQuestTex:ClearAllPoints()
    tcQuestTex:SetPoint("CENTER", self, "CENTER", -1, 0)
end)
TrackerClassQuestsBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L.CLASS_HIDDEN_WIN_TITLE or "Hidden Class Quests", 1, 0.82, 0)
    GameTooltip:Show()
end)
TrackerClassQuestsBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
TrackerClassQuestsBtn:SetScript("OnClick", function()
    local win = _G["BotQuestSyncHiddenClassQuestsFrame"] or HiddenClassQuestsWin
    local rewWin = _G["BotQuestSyncRewardsWindow"]
    if not win then return end
    if win:IsShown() then
        win:Hide()
    else
        if rewWin and rewWin:IsShown() then rewWin:Hide() end
        if BQS_ClassQuests and BQS_ClassQuests.RefreshHiddenWindow then
            BQS_ClassQuests.RefreshHiddenWindow()
        end
        win:Show()
        win:Raise()
    end
end)

local function AnchorRewardsButtonToQuestHeader()
    local qHeader = QuestObjectiveTracker and QuestObjectiveTracker.Header
    if not qHeader or not qHeader:IsShown() then
        TrackerRewardsBtn:Hide()
        TrackerClassQuestsBtn:Hide()
        BotQuestSync_UpdateRewardsButtonBlink()
        return
    end
    TrackerRewardsBtn:SetParent(qHeader)
    TrackerRewardsBtn:SetFrameLevel(qHeader:GetFrameLevel() + 5)
    TrackerRewardsBtn.waveOverlay:SetFrameLevel(math.max(1, TrackerRewardsBtn:GetFrameLevel() - 1))
    TrackerRewardsBtn:ClearAllPoints()
    if qHeader.MinimizeButton and qHeader.MinimizeButton:IsShown() then
        TrackerRewardsBtn:SetPoint("RIGHT", qHeader.MinimizeButton, "LEFT", -6, 0)
    else
        TrackerRewardsBtn:SetPoint("RIGHT", qHeader, "RIGHT", -22, 0)
    end
    TrackerRewardsBtn:Show()

    ApplyTrackerClassQuestsAtlases()
    TrackerClassQuestsBtn:SetParent(qHeader)
    TrackerClassQuestsBtn:SetFrameLevel(qHeader:GetFrameLevel() + 5)
    TrackerClassQuestsBtn:ClearAllPoints()
    TrackerClassQuestsBtn:SetPoint("RIGHT", TrackerRewardsBtn, "LEFT", -6, 0)
    TrackerClassQuestsBtn:Show()

    if BotQuestSync_UpdateMemWatch then
        BotQuestSync_UpdateMemWatch()
    end

    BotQuestSync_UpdateRewardsButtonBlink()
end

local MemWatchBtn = CreateFrame("Button", "BotQuestSyncTrackerMemWatchBtn", UIParent)
MemWatchBtn:SetSize(48, 16)
MemWatchBtn:Hide()

local mwText = MemWatchBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
mwText:SetPoint("RIGHT", MemWatchBtn, "RIGHT", 0, 0)
mwText:SetJustifyH("RIGHT")

local function CountTbl(t, deep)
    if type(t) ~= "table" then return 0 end
    local n = 0
    for _, v in pairs(t) do
        if deep and type(v) == "table" then
            for _ in pairs(v) do n = n + 1 end
        else
            n = n + 1
        end
    end
    return n
end

local MemWatchState = { baseKB = nil, curKB = 0, acc = 0, lastSnap = nil }

local function CollectMemWatchSnapshot()
    UpdateAddOnMemoryUsage()
    local kb = GetAddOnMemoryUsage("BotQuestSync") or 0
    if not MemWatchState.baseKB then MemWatchState.baseKB = kb end
    MemWatchState.curKB = kb
    local snap = {
        { "QuestProgressCache", CountTbl(QuestProgressCache, true) },
        { "BotFullQuestLists", CountTbl(BotFullQuestLists, true) },
        { "ExpectOutWhisper", CountTbl(ExpectOutWhisper) },
        { "PendingOutWhisperCounts", CountTbl(PendingOutWhisperCounts) },
        { "ExpectInReply", CountTbl(ExpectInReply) },
        { "ExpectFullScanFrom", CountTbl(ExpectFullScanFrom) },
        { "HideBotReplyUntil", CountTbl(HideBotReplyUntil) },
        { "PendingQuestDataLoads", CountTbl(PendingQuestDataLoads) },
        { "PendingRewardCommands", #PendingRewardCommands },
        { "PreloadedRewardQuests", CountTbl(PreloadedRewardQuests) },
        { "HiddenMismatchedQuests", CountTbl(HiddenMismatchedQuests) },
        { "WhisperQueue H/L", #WhisperQueueHigh + #WhisperQueueLow },
    }
    MemWatchState.lastSnap = snap
    local deltaKB = kb - MemWatchState.baseKB
    local maxCache = 0
    for i = 3, 11 do
        if snap[i][2] > maxCache then maxCache = snap[i][2] end
    end
    if deltaKB >= 1024 then
        mwText:SetText(string.format("+%.1fM", deltaKB / 1024))
    elseif deltaKB >= 64 then
        mwText:SetText(string.format("+%.0fK", deltaKB))
    else
        mwText:SetText(string.format("%.1fM", kb / 1024))
    end
    if deltaKB >= 512 or maxCache > 150 then
        mwText:SetTextColor(1.0, 0.25, 0.25)
    elseif deltaKB >= 128 or maxCache > 60 then
        mwText:SetTextColor(1.0, 0.82, 0.0)
    else
        mwText:SetTextColor(0.65, 0.90, 0.65)
    end
end

function BotQuestSync_UpdateMemWatch()
    local qHeader = QuestObjectiveTracker and QuestObjectiveTracker.Header
    if not GetSetting("debugMode") or not qHeader or not qHeader:IsShown() or not TrackerClassQuestsBtn:IsShown() then
        MemWatchBtn:Hide()
        return
    end
    MemWatchBtn:SetParent(qHeader)
    MemWatchBtn:SetFrameLevel(qHeader:GetFrameLevel() + 5)
    MemWatchBtn:ClearAllPoints()
    MemWatchBtn:SetPoint("RIGHT", TrackerClassQuestsBtn, "LEFT", -4, 0)
    CollectMemWatchSnapshot()
    MemWatchBtn:Show()
end

MemWatchBtn:SetScript("OnUpdate", function(_, elapsed)
    MemWatchState.acc = MemWatchState.acc + elapsed
    if MemWatchState.acc < 2.0 then return end
    MemWatchState.acc = 0
    if not GetSetting("debugMode") then
        MemWatchBtn:Hide()
        return
    end
    CollectMemWatchSnapshot()
end)

MemWatchBtn:SetScript("OnClick", function()
    collectgarbage("collect")
    UpdateAddOnMemoryUsage()
    MemWatchState.baseKB = GetAddOnMemoryUsage("BotQuestSync") or 0
    CollectMemWatchSnapshot()
end)

MemWatchBtn:SetScript("OnEnter", function(self)
    CollectMemWatchSnapshot()
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("BQS Debug: Memory & Caches", 1, 0.82, 0)
    local deltaKB = MemWatchState.curKB - (MemWatchState.baseKB or MemWatchState.curKB)
    GameTooltip:AddDoubleLine("Memory:", string.format("%.2f MB (%.0f KB)", MemWatchState.curKB / 1024, MemWatchState.curKB), 0.85, 0.85, 0.85, 1, 1, 1)
    GameTooltip:AddDoubleLine("Delta vs base:", string.format("%+.1f KB", deltaKB), 0.85, 0.85, 0.85, deltaKB >= 512 and 1 or 0.4, deltaKB >= 512 and 0.3 or 1, 0.4)
    GameTooltip:AddLine(" ")
    for _, row in ipairs(MemWatchState.lastSnap or {}) do
        GameTooltip:AddDoubleLine(row[1], tostring(row[2]), 0.75, 0.75, 0.75, 1, row[2] > 150 and 0.3 or 1, row[2] > 150 and 0.3 or 1)
    end
    GameTooltip:AddLine("Click: GC + reset baseline", 0.55, 0.85, 1.0)
    GameTooltip:Show()
end)
MemWatchBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- BQS_MemWatchAutoWired
C_Timer.After(2.0, function()
    if BotQuestSync_UpdateMemWatch then BotQuestSync_UpdateMemWatch() end
end)
if BotQuestSync_UpdateTrackerUI then
    hooksecurefunc("BotQuestSync_UpdateTrackerUI", function()
        if BotQuestSync_UpdateMemWatch then BotQuestSync_UpdateMemWatch() end
    end)
end
if _G["BotQuestSyncOptDebugMode"] then
    _G["BotQuestSyncOptDebugMode"]:HookScript("OnClick", function()
        if BotQuestSync_UpdateMemWatch then BotQuestSync_UpdateMemWatch() end
    end)
end

C_Timer.After(1.0, AnchorRewardsButtonToQuestHeader)
if ObjectiveTrackerFrame.Update then
    hooksecurefunc(ObjectiveTrackerFrame, "Update", AnchorRewardsButtonToQuestHeader)
end
if QuestObjectiveTracker and QuestObjectiveTracker.Update then
    hooksecurefunc(QuestObjectiveTracker, "Update", AnchorRewardsButtonToQuestHeader)
end
if BotQuestSync_UpdateTrackerUI then
    hooksecurefunc("BotQuestSync_UpdateTrackerUI", function()
        if BotQuestSync_UpdateRewardsButtonBlink then
            BotQuestSync_UpdateRewardsButtonBlink()
        end
    end)
end

local function BotQuestSync_ApplyAbandonTargetLine(self, line)
    local textFS = self.Text or _G[self:GetName() .. "Text"]
    local btnContainer = self.ButtonContainer or self.button1 or _G[self:GetName() .. "Button1"]
    if not textFS then return end
    if not self.bqsTargetFS then
        local fs = self:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        fs:SetJustifyH("CENTER")
        self.bqsTargetFS = fs
    end
    local fs = self.bqsTargetFS
    fs:ClearAllPoints()
    fs:SetPoint("TOP", textFS, "BOTTOM", 0, -9)
    fs:SetWidth(math.max(textFS:GetWidth() or 0, 290))
    fs:SetText("|cffffd100" .. (line or "") .. "|r")
    fs:Show()
    local extraH = (fs:GetStringHeight() or 12) + 9
    if btnContainer then
        btnContainer:ClearAllPoints()
        btnContainer:SetPoint("TOP", fs, "BOTTOM", 0, -9)
    end
    self:SetHeight((self:GetHeight() or 100) + extraH)
end

for _, nativeKey in ipairs({ "ABANDON_QUEST", "ABANDON_QUEST_WITH_ITEMS" }) do
    local nativeDlg = StaticPopupDialogs and StaticPopupDialogs[nativeKey]
    if nativeDlg and not nativeDlg.bqsSelfLineHooked then
        nativeDlg.bqsSelfLineHooked = true
        local origOnShow = nativeDlg.OnShow
        local origOnHide = nativeDlg.OnHide
        nativeDlg.OnShow = function(self, ...)
            if origOnShow then origOnShow(self, ...) end
            BotQuestSync_ApplyAbandonTargetLine(self, L.DROP_CONFIRM_SELF or "For current character")
        end
        nativeDlg.OnHide = function(self, ...)
            if self.bqsTargetFS then
                self.bqsTargetFS:Hide()
            end
            if origOnHide then origOnHide(self, ...) end
        end
    end
end

StaticPopupDialogs["BOTQUESTSYNC_ABANDON_QUEST"] = {
    text = ABANDON_QUEST_CONFIRM or 'Abandon "%s"?',
    button1 = YES,
    button2 = NO,
    OnShow = function(self, data)
        local dlg = StaticPopupDialogs["BOTQUESTSYNC_ABANDON_QUEST"]
        local line = (data and data.targetLine) or (dlg and dlg.pendingTargetLine) or ""
        BotQuestSync_ApplyAbandonTargetLine(self, line)
    end,
    OnHide = function(self)
        if self.bqsTargetFS then
            self.bqsTargetFS:Hide()
        end
    end,
    OnAccept = function(self, data)
        local dlg = StaticPopupDialogs["BOTQUESTSYNC_ABANDON_QUEST"]
        local fn = (data and data.onAccept) or (dlg and dlg.pendingOnAccept)
        if fn then
            fn()
        end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
}

function BotQuestSync_ConfirmAbandon(opts)
    if not opts or not opts.onAccept then return end
    local qTitle = opts.title or ""
    local targetLine = ""
    if opts.mode == "self" then
        targetLine = L.DROP_CONFIRM_SELF or "For current character"
    elseif opts.mode == "all_bots" then
        targetLine = L.DROP_CONFIRM_ALL_BOTS or "For all bots"
    elseif opts.mode == "bots" and opts.bots and #opts.bots > 0 then
        local names = {}
        for _, b in ipairs(opts.bots) do
            local rawName = type(b) == "table" and (b.full or (BQS_ClassQuests and BQS_ClassQuests.GetDisplayCharName and BQS_ClassQuests.GetDisplayCharName(b.short)) or b.short) or tostring(b)
            local cleanFull = BQS_FormatCharName(rawName, "menus")
            if cleanFull ~= "" then
                table.insert(names, cleanFull)
            end
        end
        targetLine = string.format(L.DROP_CONFIRM_BOTS_FMT or "For: %s", table.concat(names, ", "))
    end
    local dlg = StaticPopupDialogs["BOTQUESTSYNC_ABANDON_QUEST"]
    dlg.pendingTargetLine = targetLine
    dlg.pendingOnAccept = opts.onAccept
    StaticPopup_Hide("BOTQUESTSYNC_ABANDON_QUEST")
    StaticPopup_Show("BOTQUESTSYNC_ABANDON_QUEST", qTitle, nil, { onAccept = opts.onAccept, targetLine = targetLine })
end

function BotQuestSync_AbandonPlayerQuest(questID)
    if not questID or questID <= 0 or questID >= 99999 then return end
    if C_QuestLog and C_QuestLog.SetSelectedQuest and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest then
        C_QuestLog.SetSelectedQuest(questID)
        C_QuestLog.SetAbandonQuest()
        C_QuestLog.AbandonQuest()
    elseif GetNumQuestLogEntries and SelectQuestLogEntry and SetAbandonQuest and AbandonQuest then
        for i = 1, GetNumQuestLogEntries() do
            local _, _, _, isHeader, _, _, _, id = GetQuestLogTitle(i)
            if not isHeader and id == questID then
                SelectQuestLogEntry(i)
                SetAbandonQuest()
                AbandonQuest()
                break
            end
        end
    end
end

if Menu and Menu.ModifyMenu then
    local function AppendBotRewardMenuButton(owner, rootDescription, contextData)
        local qID = (contextData and contextData.questID)
            or (owner and (owner.questID or owner.id or (owner.block and (owner.block.questID or owner.block.id))))

        if not qID and MenuUtil and MenuUtil.TraverseMenu then
            MenuUtil.TraverseMenu(rootDescription, function(elemDesc)
                if qID then return end
                local rawTitle = MenuUtil.GetElementText and MenuUtil.GetElementText(elemDesc)
                if type(rawTitle) == "string" and rawTitle ~= "" then
                    local cleanTitle = StripColors(rawTitle):match("^%s*(.-)%s*$")
                    for _, q in ipairs(GetMyQuestList()) do
                        if q.title and (cleanTitle == q.title or cleanTitle:find(q.title, 1, true)) then
                            qID = q.questID
                            break
                        end
                    end
                end
            end)
        end

        if not qID and LastHoveredQuestID then
            qID = LastHoveredQuestID
        end

        if qID and MenuUtil and MenuUtil.TraverseMenu and MenuUtil.GetElementText then
            local bots = GetGroupBots()
            local holders = {}
            local qTitle = GetLocalTitleByQuestID(qID)
            local qLink = SafeGetQuestLink(qID, qTitle)
            local qInfoStub = { questID = qID, displayTitle = qTitle, link = qLink, enLower = RuQuestIDToEnTitle[qID] }

            local qCache = QuestProgressCache and QuestProgressCache[qID]
            local mismatchStates = nil
            if AllMismatchedQuests then
                for _, mq in ipairs(AllMismatchedQuests) do
                    if mq.questID == qID or (qTitle ~= "" and mq.displayTitle == qTitle) then
                        mismatchStates = mq.memberStates
                        break
                    end
                end
            end

            for _, b in ipairs(bots) do
                local cEntry = qCache and qCache[b.short]
                local hasQuest = (cEntry ~= nil and not cEntry.missing) or (mismatchStates and mismatchStates[b.short] ~= nil)
                if hasQuest then
                    table.insert(holders, b)
                end
            end

            if #holders > 0 and qLink then
                MenuUtil.TraverseMenu(rootDescription, function(elemDesc)
                    local txt = MenuUtil.GetElementText(elemDesc)
                    if txt == ABANDON_QUEST_ABBREV or txt == ABANDON_QUEST then
                        elemDesc:CreateButton("|cffff6666" .. (L.MENU_DROP_ALL or "For all") .. "|r", function()
                            BotQuestSync_ConfirmAbandon({
                                title = qTitle,
                                mode = "all_bots",
                                onAccept = function()
                                    for idx, b in ipairs(holders) do
                                        C_Timer.After((idx - 1) * 0.15, function()
                                            if not IsInGroup() then return end
                                            SendDropQuestToBot(b, qInfoStub)
                                            if idx == #holders then
                                                RebuildMismatches()
                                                if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                                            end
                                        end)
                                    end
                                end
                            })
                        end)
                        for _, b in ipairs(holders) do
                            elemDesc:CreateButton(BQS_FormatCharName(b.full or b.short, "menus"), function()
                                BotQuestSync_ConfirmAbandon({
                                    title = qTitle,
                                    mode = "bots",
                                    bots = { b },
                                    onAccept = function()
                                        SendDropQuestToBot(b, qInfoStub)
                                        RebuildMismatches()
                                        if TriggerBackgroundScanDebounced then TriggerBackgroundScanDebounced(1.2) end
                                    end
                                })
                            end)
                        end
                    end
                end)
            end
        end

        local hasChoices = (qID and type(BotQuestSync_QuestChoices) == "table" and BotQuestSync_QuestChoices[qID] ~= nil)
        local btn = rootDescription:CreateButton(L.MENU_BOT_REWARD or "Bot reward", function()
            BotQuestSync_OpenRewardsWindow(qID)
        end)
        if not hasChoices and btn and btn.SetEnabled then
            btn:SetEnabled(false)
        end
    end

    Menu.ModifyMenu("MENU_QUEST_OBJECTIVE_TRACKER", AppendBotRewardMenuButton)
    Menu.ModifyMenu("MENU_QUEST_MAP_LOG_TITLE", AppendBotRewardMenuButton)
end

end)()


---------------------------------------БЛОК-8---------------------------------------

;(function()

local UIMAP_TO_AREA = {
    -- Kalimdor
    [1411] = 14,   -- Дуротар
    [1412] = 215,  -- Мулгор
    [1413] = 17,   -- Степи
    [1438] = 141,  -- Тельдрассил
    [1439] = 148,  -- Темные берега
    [1440] = 331,  -- Ясеневый лес
    [1441] = 400,  -- Тысяча Игл
    [1442] = 406,  -- Когтистые горы
    [1443] = 405,  -- Пустоши
    [1444] = 15,   -- Пылевые топи
    [1445] = 357,  -- Фералас
    [1446] = 440,  -- Танарис
    [1447] = 16,   -- Азшара
    [1448] = 361,  -- Оскверненный лес
    [1449] = 490,  -- Кратер Ун'Горо
    [1450] = 493,  -- Лунная поляна
    [1451] = 1377, -- Силитус
    [1452] = 618,  -- Зимние Ключи
    [1454] = 1637, -- Оргриммар
    [1456] = 1638, -- Громовой Утес
    [1457] = 1657, -- Дарнасс
    -- Eastern Kingdoms (точные ID твоего клиента)
    [1416] = 36,   -- Альтеракские горы
    [1417] = 45,   -- Нагорье Арати
    [1418] = 3,    -- Бесплодные земли
    [1419] = 4,    -- Выжженные земли
    [1420] = 85,   -- Тирисфальские леса
    [1421] = 130,  -- Серебряный бор
    [1422] = 28,   -- Западные Чумные земли
    [1423] = 139,  -- Восточные Чумные земли
    [1424] = 267,  -- Предгорья Хилсбрада
    [1425] = 47,   -- Внутренние земли
    [1426] = 1,    -- Дун Морог
    [1427] = 51,   -- Тлеющее ущелье
    [1428] = 46,   -- Пылающие степи
    [1429] = 12,   -- Элвиннский лес
    [1430] = 41,   -- Перевал Мертвого Ветра
    [1431] = 10,   -- Сумеречный лес
    [1432] = 38,   -- Лок Модан
    [1433] = 44,   -- Красногорье
    [1434] = 33,   -- Тернистая долина
    [1435] = 8,    -- Болото Печали
    [1436] = 40,   -- Западный Край
    [1437] = 11,   -- Болотина
    [1453] = 1519, -- Штормград
    [1455] = 1537, -- Стальгорн
    [1458] = 1497, -- Подгород
}

local function ResolveAreaIDFromUIMap(uiMapID)
    if not uiMapID then return nil end
    return UIMAP_TO_AREA[uiMapID]
end

BotQuestSync_ResolveAreaFromMap = ResolveAreaIDFromUIMap

local AREA_TO_UIMAP = {}
for uID, aID in pairs(UIMAP_TO_AREA) do
    AREA_TO_UIMAP[aID] = uID
end

local function GetOrFindUIMapForArea(areaID)
    if not areaID then return nil end
    return AREA_TO_UIMAP[areaID]
end

local PingOverlay = nil
local PingAnimGroup = nil
local PingTimer = nil

local function PlayGoldWavesAtPin(pin)
    if not pin or not pin:IsShown() then return end
    if not PingOverlay then
        PingOverlay = CreateFrame("Frame", "BotQuestSyncMapPingOverlay", WorldMapFrame)
        PingOverlay:SetSize(72, 72)
        PingOverlay:SetFrameStrata("HIGH")
        PingOverlay:SetFrameLevel(490)
        PingOverlay:Hide()

        PingAnimGroup = PingOverlay:CreateAnimationGroup()
        PingAnimGroup:SetLooping("REPEAT")

        for i = 1, 3 do
            local ring = PingOverlay:CreateTexture(nil, "OVERLAY")
            ring:SetPoint("CENTER")
            ring:SetSize(22, 22)
            ring:SetTexture("Interface\\Minimap\\Ping\\ping2")
            ring:SetBlendMode("ADD")
            ring:SetVertexColor(1.0, 0.82, 0.0, 1.0)
            ring:SetAlpha(0)

            local delay = (i - 1) * 0.35
            local scaleUp = PingAnimGroup:CreateAnimation("Scale")
            scaleUp:SetTarget(ring)
            scaleUp:SetStartDelay(delay)
            scaleUp:SetDuration(1.05)
            scaleUp:SetScaleFrom(0.4, 0.4)
            scaleUp:SetScaleTo(2.8, 2.8)
            scaleUp:SetSmoothing("OUT")

            local fadeIn = PingAnimGroup:CreateAnimation("Alpha")
            fadeIn:SetTarget(ring)
            fadeIn:SetStartDelay(delay)
            fadeIn:SetDuration(0.15)
            fadeIn:SetFromAlpha(0)
            fadeIn:SetToAlpha(1.0)

            local fadeOut = PingAnimGroup:CreateAnimation("Alpha")
            fadeOut:SetTarget(ring)
            fadeOut:SetStartDelay(delay + 0.15)
            fadeOut:SetDuration(0.9)
            fadeOut:SetFromAlpha(1.0)
            fadeOut:SetToAlpha(0)
        end
    end

    if PingTimer then
        PingTimer:Cancel()
        PingTimer = nil
    end

    PingOverlay:SetParent(pin)
    PingOverlay:ClearAllPoints()
    PingOverlay:SetPoint("CENTER", pin, "CENTER", 0, 0)
    PingOverlay:SetFrameStrata("HIGH")
    PingOverlay:SetFrameLevel(math.max(1, pin:GetFrameLevel() - 5))
    PingOverlay:Show()
    PingAnimGroup:Stop()
    PingAnimGroup:Play()

    PingTimer = C_Timer.NewTimer(3.5, function()
        if PingAnimGroup then PingAnimGroup:Stop() end
        if PingOverlay then PingOverlay:Hide() end
        PingTimer = nil
    end)
end

local BQS_BuildMapPinTooltipData

function BQS_PopulateMapPinTooltip(tooltip, pin)
    local lvlPrefix, r, g, b = GetQuestLevelInfo(pin.questID)
    tooltip:SetText(lvlPrefix .. (pin.questTitle or ""), r, g, b)

    local entries = pin.botProgress

    if entries and #entries > 0 then
        for _, bEntry in ipairs(entries) do
            local dispName = BQS_FormatCharName(bEntry.short, "tooltips")
            tooltip:AddLine(dispName, 1.0, 0.82, 0.0)
            if bEntry.lines then
                local lazyLabels = (not pin.isTurnIn and pin.questID and BQS_GetLocalizedObjectiveLabels) and BQS_GetLocalizedObjectiveLabels(pin.questID) or nil
                for _, line in ipairs(bEntry.lines) do
                    if pin.isTurnIn then
                        tooltip:AddLine("-" .. line, 0.13, 1.0, 0.13)
                    else
                        local dispLine = line
                        if lazyLabels and dispLine:match("^%d+%s*/%s*%d+$") and pin.objIdx and lazyLabels[pin.objIdx] and lazyLabels[pin.objIdx] ~= "" then
                            dispLine = lazyLabels[pin.objIdx] .. ": " .. dispLine
                        end
                        tooltip:AddLine("-" .. dispLine, 1.0, 1.0, 1.0)
                    end
                end
            end
        end
    elseif pin.botNamesStr and pin.botNamesStr ~= "" then
        tooltip:AddLine(pin.botNamesStr, 1, 1, 1, true)
    end
end

local MapPinPool = {}
local function GetMapPin(idx)
    if not MapPinPool[idx] then
        local canvas = (WorldMapFrame and WorldMapFrame:GetCanvas()) or WorldMapFrame
        local pin = CreateFrame("Button", nil, canvas)
        pin:SetSize(14, 14)
        pin:SetFrameStrata("HIGH")
        pin:SetFrameLevel(500 + idx)

        pin.bg = pin:CreateTexture(nil, "BACKGROUND")
        pin.bg:SetSize(16, 16)
        pin.bg:SetPoint("CENTER", pin, "CENTER", 0, 0)
        pin.bg:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        pin.bg:SetVertexColor(0.05, 0.05, 0.07, 0.92)

        pin.ring = pin:CreateTexture(nil, "OVERLAY")
        pin.ring:SetSize(20, 20)
        pin.ring:SetPoint("CENTER", pin, "CENTER", 0, 0)
        pin.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        pin.ring:SetTexCoord(0.03, 0.59, 0.03, 0.59)

        pin.tex = pin:CreateTexture(nil, "ARTWORK")
        pin.tex:SetSize(12, 12)
        pin.tex:SetPoint("CENTER", pin, "CENTER", 0, 0)

        pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        pin:SetScript("OnEnter", function(self)
            if not self.questTitle then return end
            BQS_ClassQuests.HoveredPin = self
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if self.isClassQuest then
                local lvlPref = (self.reqLevel and self.reqLevel > 0) and ("[" .. self.reqLevel .. "] ") or ""
                GameTooltip:SetText("|cffffd100" .. lvlPref .. self.questTitle .. "|r")
                GameTooltip:AddLine(L.MAP_PIN_CLASS_QUEST or "Available class quest", 0.3, 0.85, 1.0)
                if self.classLabel and self.classLabel ~= "" then
                    GameTooltip:AddLine(self.classLabel, 1, 1, 1)
                end
                if self.reqLevel and self.reqLevel > 0 then
                    GameTooltip:AddLine(string.format(L.MAP_PIN_CLASS_REQ_LVL or "Required level: %d", self.reqLevel), 0.8, 0.8, 0.8)
                end
                local chainLines = BQS_ClassQuests.GetQuestChainLines and BQS_ClassQuests.GetQuestChainLines(self.questID)
                if chainLines then
                    if IsControlKeyDown() then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine(L.MAP_PIN_CLASS_CHAIN_HDR or "Quest chain:", 0.3, 0.85, 1.0)
                        for _, cl in ipairs(chainLines) do
                            GameTooltip:AddLine(cl.text, cl.r, cl.g, cl.b, true)
                        end
                    else
                        GameTooltip:AddLine(L.MAP_PIN_CLASS_HINT_CTRL or "Ctrl: show quest chain", 0.6, 0.6, 0.6)
                    end
                end
                GameTooltip:AddLine(L.MAP_PIN_CLASS_HINT_RMB or "Right-click: Mark completed (hide)", 0.6, 0.6, 0.6)
            elseif BQS_PopulateMapPinTooltip then
                BQS_PopulateMapPinTooltip(GameTooltip, self)
            end
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave", function(self)
            if BQS_ClassQuests.HoveredPin == self then
                BQS_ClassQuests.HoveredPin = nil
            end
            GameTooltip:Hide()
        end)
        pin:SetScript("OnClick", function(self, button)
            if not self.isClassQuest or not self.questID or button ~= "RightButton" then return end
            local qID = self.questID
            local qTitle = self.questTitle or ("Quest #" .. qID)
            if MenuUtil and MenuUtil.CreateContextMenu then
                MenuUtil.CreateContextMenu(self, function(_, rootDescription)
                    rootDescription:CreateTitle(qTitle)
                    rootDescription:CreateButton(L.MENU_CLASS_MARK_DONE or "Mark as Completed (Hide)", function()
                        if BQS_ClassQuests and BQS_ClassQuests.MarkManualDone then
                            BQS_ClassQuests.MarkManualDone(qID)
                        end
                    end)
                    if BotQuestSync_OpenMapQuestDetails then
                        rootDescription:CreateButton(L.MENU_CLASS_OPEN_DETAILS or "Open Quest Details", function()
                            BotQuestSync_OpenMapQuestDetails({ questID = qID, displayTitle = qTitle, title = qTitle })
                        end)
                    end
                end)
            elseif BQS_ClassQuests and BQS_ClassQuests.MarkManualDone then
                BQS_ClassQuests.MarkManualDone(qID)
            end
        end)

        MapPinPool[idx] = pin
    end
    return MapPinPool[idx]
end

local lastAppliedMapScale = nil

local function UpdateMapPinsScale(force)
    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local scale = 1
    if WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.GetCanvasScale then
        scale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
    elseif WorldMapFrame.GetCanvasScale then
        scale = WorldMapFrame:GetCanvasScale() or 1
    end
    if scale <= 0 then scale = 1 end

    if not force and lastAppliedMapScale == scale then
        return
    end
    lastAppliedMapScale = scale

 local userPinScale = GetSetting("mapPinScale") or 1.0
 local pinScale = userPinScale / scale
    for _, pin in ipairs(MapPinPool) do
        if pin:IsShown() and pin.baseX and pin.baseY then
            pin:SetScale(pinScale)
            pin:ClearAllPoints()
            pin:SetPoint("CENTER", pin:GetParent(), "TOPLEFT", pin.baseX / pinScale, -pin.baseY / pinScale)
        end
    end
end

local TempFocusedQuestID = nil
local PendingPingQuestID = nil
local CachedBotMapQuests = {}
local PrebuiltZonePins = {}
local MapCacheDirty = true

local function ProjectPointToMapID(srcAreaID, nx, ny, targetMapID, isContinent)
    if not isContinent then
        if srcAreaID == ResolveAreaIDFromUIMap(targetMapID) then
            return nx, ny
        end
        return nil, nil
    end
    local srcMapID = GetOrFindUIMapForArea(srcAreaID)
    if not srcMapID or not C_Map or not C_Map.GetWorldPosFromMapPos or not C_Map.GetMapPosFromWorldPos then
        return nil, nil
    end
    local continentID, worldPos = C_Map.GetWorldPosFromMapPos(srcMapID, CreateVector2D(nx, ny))
    if not continentID or not worldPos then return nil, nil end
    local _, viewPos = C_Map.GetMapPosFromWorldPos(continentID, worldPos, targetMapID)
    if not viewPos then return nil, nil end
    local vx, vy = viewPos:GetXY()
    if vx and vy and vx > 0 and vx < 1 and vy > 0 and vy < 1 then
        return vx, vy
    end
    return nil, nil
end

function BQS_GetLocalizedObjectiveLabels(qID)
    local labels = {}
    local fn = BotQuestSync_GetQuestDescriptionAndObjectives or GetQuestDescriptionAndObjectives
    if type(fn) == "function" then
        local _, _, objs = fn(qID)
        if type(objs) == "table" then
            for i, line in ipairs(objs) do
                if type(line) == "string" and line ~= "" then
                    local clean = line:gsub("^%s*%-%s*", ""):gsub(":%s*%d+%s*/%s*%d+%s*$", ""):gsub("%s*%d+%s*/%s*%d+%s*$", ""):gsub("^%d+%s*[xXхХ]%s*", "")
                    if clean ~= "" and not clean:find(":%s*$") then table.insert(labels, clean) end
                end
            end
        end
    end
    return labels
end

local function BQS_GetBotPinObjectiveState(qID, botObj, objIdx, isTurnIn)
    if isTurnIn then
        return true, { (L.FALLBACK_TURN_IN or "Ready for turn-in") }
    end
    local qCache = QuestProgressCache and QuestProgressCache[qID]
    local bData = qCache and qCache[botObj.short]
    if not bData or bData.missing then
        return true, { (L.FALLBACK_IN_PROGRESS or "In progress") }
    end
    if bData.isQuestDone then
        return false, nil
    end

    local labels = BQS_GetLocalizedObjectiveLabels(qID)
    local lines = {}

    if bData.steps and #bData.steps > 0 then
        local targetIndices = {}
        if objIdx and objIdx >= 1 and objIdx <= #bData.steps then
            targetIndices = { objIdx }
        else
            for i = 1, #bData.steps do targetIndices[i] = i end
        end

        local anyUnfinished = false
        for _, idx in ipairs(targetIndices) do
            local st = bData.steps[idx]
            if st then
                local cNum = tonumber(st.cur) or 0
                local rNum = tonumber(st.req) or 1
                local stepDone = st.isDone or (rNum > 0 and cNum >= rNum)
                if not stepDone then
                    anyUnfinished = true
                    local lbl = labels[idx]
                    if lbl and lbl ~= "" then
                        table.insert(lines, lbl .. ": " .. st.cur .. "/" .. st.req)
                    else
                        table.insert(lines, st.cur .. "/" .. st.req)
                    end
                end
            end
        end
        if not anyUnfinished then
            return false, nil
        end
        return true, lines
    end

    if bData.text and bData.text ~= "" then
        local anyUnfinished = false
        local partIdx = 0
        for part in bData.text:gmatch("[^,\r\n]+") do
            local tr = part:match("^%s*(.-)%s*$")
            if tr ~= "" then
                partIdx = partIdx + 1
                if not objIdx or objIdx == partIdx then
                    local cStr, rStr = tr:match("(%d+)%s*/%s*(%d+)")
                    local done = IsDoneKeyword(tr:lower()) or (cStr and rStr and tonumber(rStr) > 0 and tonumber(cStr) >= tonumber(rStr))
                    if not done then
                        anyUnfinished = true
                        local lbl = labels[partIdx]
                        if lbl and lbl ~= "" and cStr and rStr and not tr:find("[:а-яА-Яa-zA-Z]") then
                            table.insert(lines, lbl .. ": " .. cStr .. "/" .. rStr)
                        else
                            table.insert(lines, tr)
                        end
                    end
                end
            end
        end
        if not anyUnfinished then
            return false, nil
        end
        return true, (#lines > 0 and lines or { (L.FALLBACK_IN_PROGRESS or "In progress") })
    end

    return true, { (L.FALLBACK_IN_PROGRESS or "In progress") }
end

BQS_BuildMapPinTooltipData = function(qID, objIdx, isTurnIn)
    local activeBots = {}
    local namesColored = {}
    for _, b in ipairs(GetGroupBots()) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            local hasThisQuest = false
            local listStatusDone = false
            for enLower, data in pairs(bList) do
                if ResolveBestQuestID(enLower, {}) == qID then
                    hasThisQuest = true
                    listStatusDone = (data.status == "done")
                    break
                end
            end
            if hasThisQuest then
                if isTurnIn then
                    local progCache = QuestProgressCache and QuestProgressCache[qID] and QuestProgressCache[qID][b.short]
                    local isDone = listStatusDone
                    if progCache and not progCache.missing then
                        if progCache.isQuestDone then isDone = true
                        elseif progCache.steps and #progCache.steps > 0 then isDone = false end
                    end
                    if isDone then
                        table.insert(namesColored, "|cffffd100" .. b.short .. "|r")
                        table.insert(activeBots, { short = b.short, classFile = b.classFile, lines = { L.FALLBACK_TURN_IN or "Ready for turn-in" } })
                    end
                elseif not listStatusDone then
                    local stillNeeds, objLines = BQS_GetBotPinObjectiveState(qID, b, objIdx, false)
                    if stillNeeds then
                        table.insert(namesColored, "|cffffd100" .. b.short .. "|r")
                        table.insert(activeBots, { short = b.short, classFile = b.classFile, lines = objLines })
                    end
                end
            end
        end
    end
    return activeBots, table.concat(namesColored, ", ")
end

local function AddPrebuiltPinForMaps(qID, areasTable, catKey, isTurnIn, title, botNamesStr, extraMeta)
    if not areasTable then return end
    local spec = (extraMeta and extraMeta.spec) or GetMapIconSpec(catKey)
    local continentMaps = { 947, 1414, 1415 }
    local minDist = GetSetting("mapPinMinDist") or 0.01
    local minDistSq = minDist * minDist
    local botProgress = extraMeta and extraMeta.botProgress or nil
    local objIdx = extraMeta and extraMeta.objIdx or nil

    for srcAreaID, coordsData in pairs(areasTable) do
        local directMapID = GetOrFindUIMapForArea(srcAreaID)
        local firstPointAddedForCont = {}
        local placedZonePoints = {}

        local rawPoints = {}
        if type(coordsData) == "table" then
            for _, pt in ipairs(coordsData) do
                if type(pt) == "table" and pt[1] and pt[2] then
                    table.insert(rawPoints, { pt[1] / 100, pt[2] / 100 })
                end
            end
        elseif type(coordsData) == "string" then
            for pair in coordsData:gmatch("[^;]+") do
                local xRaw, yRaw = pair:match("^(%d+),(%d+)$")
                if xRaw and yRaw then
                    table.insert(rawPoints, { tonumber(xRaw) / 10000, tonumber(yRaw) / 10000 })
                end
            end
        end

        for _, rpt in ipairs(rawPoints) do
            local nx, ny = rpt[1], rpt[2]

            if directMapID then
                local tooClose = false
                for _, pt in ipairs(placedZonePoints) do
                    local dx = nx - pt[1]
                    local dy = ny - pt[2]
                    if (dx * dx + dy * dy) < minDistSq then
                        tooClose = true
                        break
                    end
                end
                if not tooClose then
                    table.insert(placedZonePoints, { nx, ny })
                    PrebuiltZonePins[directMapID] = PrebuiltZonePins[directMapID] or {}
                    table.insert(PrebuiltZonePins[directMapID], {
                        qID = qID, nx = nx, ny = ny, spec = spec,
                        isTurnIn = isTurnIn, title = title, botNamesStr = botNamesStr,
                        botProgress = botProgress, catKey = catKey, objIdx = objIdx,
                        isClassQuest = extraMeta and extraMeta.isClassQuest or false,
                        classLabel = extraMeta and extraMeta.classLabel or nil,
                        reqLevel = extraMeta and extraMeta.reqLevel or nil
                    })
                end
            end

            for _, cMapID in ipairs(continentMaps) do
                if not firstPointAddedForCont[cMapID] then
                    local vx, vy = ProjectPointToMapID(srcAreaID, nx, ny, cMapID, true)
                    if vx and vy then
                        firstPointAddedForCont[cMapID] = true
                        PrebuiltZonePins[cMapID] = PrebuiltZonePins[cMapID] or {}
                        table.insert(PrebuiltZonePins[cMapID], {
                            qID = qID, nx = vx, ny = vy, spec = spec,
                            isTurnIn = isTurnIn, title = title, botNamesStr = botNamesStr,
                            botProgress = botProgress, catKey = catKey, objIdx = objIdx,
                            isClassQuest = extraMeta and extraMeta.isClassQuest or false,
                            classLabel = extraMeta and extraMeta.classLabel or nil,
                            reqLevel = extraMeta and extraMeta.reqLevel or nil
                        })
                    end
                end
            end
        end
    end
end

local function RebuildBotMapQuestsCache()
    wipe(CachedBotMapQuests)
    wipe(PrebuiltZonePins)
    MapCacheDirty = false

    local myQuestsByID = {}
    for _, q in ipairs(GetMyQuestList()) do
        myQuestsByID[q.questID] = true
    end

    if GetSetting("showClassQuests") and type(BotQuestSync_ClassDB) == "table" and BQS_ClassQuests then
        local qMode = GetSetting("classQuestMode") or "auto"
        local filterCtx = {
            mode = qMode,
            effectiveMask = (qMode == "manual") and BQS_ClassQuests.GetEffectiveClassMask() or 0,
            partySpecs = BQS_ClassQuests.GetAutoPartySpecs()
        }
        local hasTargets = (qMode == "auto" and filterCtx.partySpecs and #filterCtx.partySpecs > 0) or (qMode == "manual" and filterCtx.effectiveMask > 0)
        if hasTargets then
            local activeSet, completedSet = BQS_ClassQuests.BuildFilterState(myQuestsByID)
            for qID, cInfo in pairs(BotQuestSync_ClassDB) do
                if BQS_ClassQuests.IsQuestAvailableToShow(qID, cInfo, filterCtx, activeSet, completedSet) then
                    local qTitle = GetLocalTitleByQuestID(qID, cInfo.en)
                    AddPrebuiltPinForMaps(qID, cInfo.s, nil, false, qTitle, "", {
                        spec = BQS_ClassQuests.SPEC,
                        isClassQuest = true,
                        classLabel = BQS_ClassQuests.FormatClassesLabel(cInfo.cls),
                        reqLevel = cInfo.lvl or 0
                    })
                end
            end
        end
    end

    if type(BotQuestSync_MapDB) ~= "table" or not IsInGroup() then return end

    for _, b in ipairs(GetGroupBots()) do
        local bList = BotFullQuestLists[b.short]
        if bList then
            for enLower, data in pairs(bList) do
                local qID = ResolveBestQuestID(enLower, myQuestsByID)
                if qID and not myQuestsByID[qID] and BotQuestSync_MapDB[qID] then
                    if not CachedBotMapQuests[qID] then
                        CachedBotMapQuests[qID] = {
                            questID = qID,
                            title = GetLocalTitleByQuestID(qID, data.title),
                            inProgressHolders = {},
                            doneHolders = {},
                            hasInProgress = false,
                            hasDone = false
                        }
                    end
                    local progCache = QuestProgressCache[qID] and QuestProgressCache[qID][b.short]
                    local isDone = (data.status == "done")
                    if progCache and not progCache.missing then
                        if progCache.isQuestDone then
                            isDone = true
                        elseif progCache.steps and #progCache.steps > 0 then
                            isDone = false
                        end
                    end

                    if isDone then
                        CachedBotMapQuests[qID].hasDone = true
                        table.insert(CachedBotMapQuests[qID].doneHolders, "|cffffd100" .. b.short .. "|r")
                    else
                        CachedBotMapQuests[qID].hasInProgress = true
                        table.insert(CachedBotMapQuests[qID].inProgressHolders, "|cffffd100" .. b.short .. "|r")
                    end
                end
            end
        end
    end

    for qID, qData in pairs(CachedBotMapQuests) do
        local mapEntry = BotQuestSync_MapDB[qID]
        if mapEntry then
            if qData.hasInProgress and type(mapEntry.objs) == "table" and next(mapEntry.objs) ~= nil then
                for objIdx, oInfo in pairs(mapEntry.objs) do
                    if oInfo and oInfo.p and next(oInfo.p) ~= nil then
                        local activeBots, namesStr = BQS_BuildMapPinTooltipData(qID, objIdx, false)
                        if #activeBots > 0 then
                            AddPrebuiltPinForMaps(qID, oInfo.p, oInfo.c or "slay", false, qData.title, namesStr, {
                                botProgress = activeBots,
                                objIdx = objIdx
                            })
                        end
                    end
                end
            end

            if qData.hasDone and mapEntry.e then
                local turninKey = "turnin_" .. (mapEntry.qt or "norm")
                local activeTurnInBots, turnInNamesStr = BQS_BuildMapPinTooltipData(qID, nil, true)
                if #activeTurnInBots > 0 then
                    AddPrebuiltPinForMaps(qID, mapEntry.e, turninKey, true, qData.title, turnInNamesStr, { botProgress = activeTurnInBots })
                end
            end
        end
    end
end

local lastMapCacheBuildTime = 0
function BotQuestSync_InvalidateMapCache()
    MapCacheDirty = true
    local now = GetTime and GetTime() or 0
    if (now - lastMapCacheBuildTime) < 0.2 then
        return
    end
    lastMapCacheBuildTime = now
    RebuildBotMapQuestsCache()
    if WorldMapFrame and WorldMapFrame:IsShown() and BotQuestSync_RefreshWorldMapPins then
        BotQuestSync_RefreshWorldMapPins()
    end
end

local function GetFirstPointNormCoords(coordsData)
    if type(coordsData) == "table" then
        for _, pt in ipairs(coordsData) do
            if type(pt) == "table" and pt[1] and pt[2] then
                return pt[1] / 100, pt[2] / 100
            end
        end
    elseif type(coordsData) == "string" then
        local xRaw, yRaw = coordsData:match("^(%d+),(%d+)")
        if xRaw and yRaw then
            return tonumber(xRaw) / 10000, tonumber(yRaw) / 10000
        end
    end
    return nil, nil
end

-- BQS_MAP_PRIORITY_FIX_V1
local function PickBestMapWithPriority(tbl, playerMapID, px, py, pInst)
    if type(tbl) ~= "table" then return nil, 0, nil end
    local bestMap, bestPrio, bestDist = nil, 0, nil
    for aID, coordsData in pairs(tbl) do
        local mID = GetOrFindUIMapForArea(aID)
        if mID then
            local prio, distSq = 1, nil
            if playerMapID and mID == playerMapID then
                prio = 3
            end
            local nx, ny = GetFirstPointNormCoords(coordsData)
            if nx and ny and C_Map and C_Map.GetWorldPosFromMapPos then
                local instID, wPos = C_Map.GetWorldPosFromMapPos(mID, CreateVector2D(nx, ny))
                if instID and wPos then
                    local wx, wy = wPos:GetXY()
                    if wx and wy and px and py and pInst and instID == pInst then
                        if prio < 2 then prio = 2 end
                        local dx, dy = wx - px, wy - py
                        distSq = dx * dx + dy * dy
                    end
                end
            end
            local better = (prio > bestPrio)
                or (prio == bestPrio and distSq and (not bestDist or distSq < bestDist))
                or (prio == bestPrio and not distSq and not bestMap)
            if better then
                bestMap, bestPrio, bestDist = mID, prio, distSq
            end
        end
    end
    return bestMap, bestPrio, bestDist
end

local function PickClosestMapFromTable(tbl, playerMapID, px, py, pInst)
    local mID = PickBestMapWithPriority(tbl, playerMapID, px, py, pInst)
    return mID
end

local function PickClosestMapFromObjs(objs, playerMapID, px, py, pInst)
    if type(objs) ~= "table" then return nil end
    local bestMap, bestPrio, bestDist = nil, 0, nil
    for _, oInfo in pairs(objs) do
        if oInfo and oInfo.p then
            local mID, prio, distSq = PickBestMapWithPriority(oInfo.p, playerMapID, px, py, pInst)
            if mID then
                local better = (prio > bestPrio)
                    or (prio == bestPrio and distSq and (not bestDist or distSq < bestDist))
                    or (prio == bestPrio and not distSq and not bestMap)
                if better then
                    bestMap, bestPrio, bestDist = mID, prio, distSq
                end
            end
        end
    end
    return bestMap
end
local function ResolveQuestTargetMapID(questID)
    if not questID or type(BotQuestSync_MapDB) ~= "table" then return nil end
    local entry = BotQuestSync_MapDB[questID]
    if not entry then return nil end

    if MapCacheDirty then
        RebuildBotMapQuestsCache()
    end
    local qData = CachedBotMapQuests[questID]

    local playerMapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local px, py, _, pInst = UnitPosition("player")

    if qData and qData.hasDone and not qData.hasInProgress then
        local turnInMap = PickClosestMapFromTable(entry.e, playerMapID, px, py, pInst)
        if turnInMap then return turnInMap end
        return PickClosestMapFromObjs(entry.objs, playerMapID, px, py, pInst)
    end

    local objMap = PickClosestMapFromObjs(entry.objs, playerMapID, px, py, pInst)
    if objMap then return objMap end
    return PickClosestMapFromTable(entry.e, playerMapID, px, py, pInst)
end

function BotQuestSync_RefreshWorldMapPins()
    for _, pin in ipairs(MapPinPool) do
        pin:Hide()
    end

    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local showAllPins = GetSetting("showWorldMapPins")
    local hasClassPins = GetSetting("showClassQuests") and type(BotQuestSync_ClassDB) == "table"
    if (not showAllPins and not TempFocusedQuestID) or (not IsInGroup() and not hasClassPins) then return end

    if MapCacheDirty then
        RebuildBotMapQuestsCache()
    end

    local viewMapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    if not viewMapID then return end

    local zonePins = PrebuiltZonePins[viewMapID]
    if not zonePins or #zonePins == 0 then return end

    local useBadge = GetSetting("showMapPinBadge")
    local canvas = WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
    if not canvas then return end
    local cWidth = canvas:GetWidth()
    local cHeight = canvas:GetHeight()
    if not cWidth or cWidth <= 0 or not cHeight or cHeight <= 0 then return end

    local pinIndex = 0
    local pingTargetPin = nil

    for _, pData in ipairs(zonePins) do
        if showAllPins or pData.qID == TempFocusedQuestID then
            pinIndex = pinIndex + 1
            local pin = GetMapPin(pinIndex)
            pin:SetParent(canvas)
            pin:SetFrameStrata("HIGH")
            pin:SetFrameLevel(500 + pinIndex)
            pin.baseX = pData.nx * cWidth
            pin.baseY = pData.ny * cHeight
            pin.tex:SetTexture(pData.spec.tex)
            pin.tex:SetTexCoord(pData.spec.tc[1], pData.spec.tc[2], pData.spec.tc[3], pData.spec.tc[4])
            pin.tex:SetVertexColor(pData.spec.col[1], pData.spec.col[2], pData.spec.col[3])
            if useBadge then
                pin.bg:Show()
                pin.ring:Show()
            else
                pin.bg:Hide()
                pin.ring:Hide()
            end
            pin.questID = pData.qID
            pin.questTitle = pData.title
            pin.isTurnIn = pData.isTurnIn
            pin.botNamesStr = pData.botNamesStr
            pin.botProgress = pData.botProgress
            pin.catKey = pData.catKey
            pin.objIdx = pData.objIdx
            pin.isClassQuest = pData.isClassQuest
            pin.classLabel = pData.classLabel
            pin.reqLevel = pData.reqLevel
            pin:Show()
            if PendingPingQuestID and pData.qID == PendingPingQuestID and not pingTargetPin then
                pingTargetPin = pin
            end
        end
    end

    UpdateMapPinsScale(true)

    if pingTargetPin then
        PendingPingQuestID = nil
        PlayGoldWavesAtPin(pingTargetPin)
    end
end

function BotQuestSync_FocusQuestOnMap(questID)
    if not questID or type(BotQuestSync_MapDB) ~= "table" then return end
    if not BotQuestSync_MapDB[questID] then return end

    local targetMapID = ResolveQuestTargetMapID(questID)
    TempFocusedQuestID = questID
    PendingPingQuestID = questID

    if OpenWorldMap and targetMapID then
        OpenWorldMap(targetMapID)
    elseif WorldMapFrame then
        if not WorldMapFrame:IsShown() then
            if ToggleWorldMap then ToggleWorldMap() else ShowUIPanel(WorldMapFrame) end
        end
        if targetMapID and WorldMapFrame.SetMapID then
            WorldMapFrame:SetMapID(targetMapID)
        end
    end

    C_Timer.After(0.15, function()
        if WorldMapFrame and WorldMapFrame:IsShown() and targetMapID then
            if WorldMapFrame:GetMapID() ~= targetMapID and WorldMapFrame.SetMapID then
                WorldMapFrame:SetMapID(targetMapID)
            end
            BotQuestSync_RefreshWorldMapPins()
        end
    end)
end

if WorldMapFrame then
    WorldMapFrame:HookScript("OnShow", function()
        lastAppliedMapScale = nil
        C_Timer.After(0.05, BotQuestSync_RefreshWorldMapPins)
    end)

    WorldMapFrame:HookScript("OnHide", function()
        TempFocusedQuestID = nil
        PendingPingQuestID = nil
        if PingTimer then PingTimer:Cancel(); PingTimer = nil end
        if PingAnimGroup then PingAnimGroup:Stop() end
        if PingOverlay then PingOverlay:Hide() end
    end)

    local zoomHookTarget = WorldMapFrame.ScrollContainer or WorldMapFrame
    zoomHookTarget:HookScript("OnUpdate", function()
        UpdateMapPinsScale(false)
    end)

    if WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
            lastAppliedMapScale = nil
            C_Timer.After(0.02, BotQuestSync_RefreshWorldMapPins)
        end)
    end

    if WorldMapFrame.SetMapID then
        hooksecurefunc(WorldMapFrame, "SetMapID", function()
            lastAppliedMapScale = nil
            C_Timer.After(0.02, BotQuestSync_RefreshWorldMapPins)
        end)
    end
end

local MinimapPinPool = {}
local HBDPins = LibStub and LibStub("HereBeDragons-Pins-2.0", true)
local HBD = LibStub and LibStub("HereBeDragons-2.0", true)
local MinimapFaderFrame = nil

local FOCUS_ARROW_TEXTURES = {
    gold   = { tc = { 0.845703125, 0.974609375, 0.11328125,   0.169921880 },  rgb = { 1.0, 1.0,  1.0  }, inset = 14 },
    amber  = { tc = { 0.845703125, 0.974609375, 0.11328125,   0.169921880 },  rgb = { 1.0, 0.55, 0.1  }, inset = 14 },
    red    = { tc = { 0.845703125, 0.974609375, 0.1708984375, 0.228515630 },  rgb = { 1.0, 0.14, 0.14 }, inset = 14 },
    silver = { tc = { 0.845703125, 0.974609375, 0.1708984375, 0.228515630 },  rgb = { 1.0, 1.0,  1.0  }, inset = 14 },
}

local FOCUS_ICON_HIGHLIGHT_COLORS = {
    gold   = { bg = { 1.0,  1.0,  1.0  }, outer = { 1.0,  1.0,  1.0  } },
    amber  = { bg = { 1.0,  0.55, 0.1  }, outer = { 1.0,  0.50, 0.05 } },
    red    = { bg = { 1.0,  0.14, 0.14 }, outer = { 0.95, 0.08, 0.08 } },
    silver = { bg = { 0.72, 0.80, 0.92 }, outer = { 0.62, 0.72, 0.88 } },
}

function BotQuestSync_GetFocusHighlightColors()
    local isSeparate = (GetSetting("superTrackMode") or "separate") == "separate"
    local key = isSeparate and (GetSetting("separateFocusColor") or "amber") or "gold"
    return FOCUS_ICON_HIGHLIGHT_COLORS[key] or FOCUS_ICON_HIGHLIGHT_COLORS.gold
end

local function ApplyFocusArrowStyle(tex, styleKey)
    local spec = FOCUS_ARROW_TEXTURES[styleKey] or FOCUS_ARROW_TEXTURES.gold
    tex:SetSize(28, 25)
    tex:SetTexture(4618666)
    tex:SetTexCoord(spec.tc[1], spec.tc[2], spec.tc[3], spec.tc[4])
    tex:SetVertexColor(spec.rgb[1], spec.rgb[2], spec.rgb[3], 1.0)
end

local function DisablePixelSnap(tex)
    if not tex then return end
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
end

local MinimapFocusArrow = CreateFrame("Button", "BotQuestSyncMinimapFocusArrow", Minimap)
MinimapFocusArrow:SetSize(28, 26)
MinimapFocusArrow:SetFrameStrata("MEDIUM")
MinimapFocusArrow:SetFrameLevel(12)
MinimapFocusArrow:Hide()
MinimapFocusArrow.tex = MinimapFocusArrow:CreateTexture(nil, "OVERLAY")
MinimapFocusArrow.tex:SetAllPoints()
DisablePixelSnap(MinimapFocusArrow.tex)
ApplyFocusArrowStyle(MinimapFocusArrow.tex, "gold")

local function GetMinimapPin(idx)
    if not MinimapPinPool[idx] then
        local pin = CreateFrame("Button", nil, Minimap)
        pin:SetSize(14, 14)
        pin:SetFrameStrata("MEDIUM")
        pin:SetFrameLevel(8 + idx)

        pin.bg = pin:CreateTexture(nil, "BACKGROUND")
        pin.bg:SetSize(16, 16)
        pin.bg:SetPoint("CENTER", pin, "CENTER", 0, 0)
        pin.bg:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        pin.bg:SetVertexColor(0.05, 0.05, 0.07, 0.92)
        DisablePixelSnap(pin.bg)

        pin.ring = pin:CreateTexture(nil, "OVERLAY")
        pin.ring:SetSize(20, 20)
        pin.ring:SetPoint("CENTER", pin, "CENTER", 0, 0)
        pin.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        pin.ring:SetTexCoord(0.03, 0.59, 0.03, 0.59)
        DisablePixelSnap(pin.ring)

        pin.tex = pin:CreateTexture(nil, "ARTWORK")
        pin.tex:SetSize(12, 12)
        pin.tex:SetPoint("CENTER", pin, "CENTER", 0, 0)
        DisablePixelSnap(pin.tex)

        pin:SetScript("OnEnter", function(self)
            if not self.questTitle then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            if self.isClassQuest then
                local lvlPref = (self.reqLevel and self.reqLevel > 0) and ("[" .. self.reqLevel .. "] ") or ""
                GameTooltip:SetText("|cffffd100" .. lvlPref .. self.questTitle .. "|r")
                GameTooltip:AddLine(L.MAP_PIN_CLASS_QUEST or "Available class quest", 0.3, 0.85, 1.0)
                if self.classLabel and self.classLabel ~= "" then
                    GameTooltip:AddLine(self.classLabel, 1, 1, 1)
                end
            elseif BQS_PopulateMapPinTooltip then
                BQS_PopulateMapPinTooltip(GameTooltip, self)
            end
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        MinimapPinPool[idx] = pin
    end
    return MinimapPinPool[idx]
end

local MINIMAP_RADII_OUTDOOR = { [0] = 233.33, [1] = 200, [2] = 166.67, [3] = 133.33, [4] = 100, [5] = 66.67 }
local MINIMAP_RADII_INDOOR  = { [0] = 150,    [1] = 120, [2] = 90,     [3] = 60,     [4] = 40,  [5] = 25 }

local function UpdateMinimapFocusArrow(px, py, pInst, viewRadius, halfW, halfH, rotateMinimap, sinF, cosF)
    local focusedQID = BotQuestSync_FocusedQuestID
    if not focusedQID or focusedQID == 99999 or not IsInGroup() or IsInInstance() or PlayerHasQuestID(focusedQID) then
        MinimapFocusArrow:Hide()
        return
    end

    local bestDist = nil
    local bestDx, bestDy = nil, nil
    local bestTitle = nil

    for _, pin in ipairs(MinimapPinPool) do
        if pin.activeData and pin.questID == focusedQID and pin.worldInst == pInst and pin.worldX and pin.worldY then
            local dx = -(pin.worldY - py)
            local dy = (pin.worldX - px)
            if rotateMinimap then
                local rx = dx * cosF - dy * sinF
                local ry = dx * sinF + dy * cosF
                dx, dy = rx, ry
            end
            local dist = math.sqrt(dx * dx + dy * dy)
            if not bestDist or dist < bestDist then
                bestDist = dist
                bestDx = dx
                bestDy = dy
                bestTitle = pin.questTitle
            end
        end
    end

    if bestDist and bestDist > (viewRadius * 0.92) then
        local isSeparateMode = (GetSetting("superTrackMode") or "separate") == "separate"
        local arrowColor = isSeparateMode and (GetSetting("separateFocusColor") or "amber") or "gold"
        local spec = FOCUS_ARROW_TEXTURES[arrowColor] or FOCUS_ARROW_TEXTURES.gold

        local angle = math.atan2(bestDy, bestDx)
        local edgeRadius = math.min(halfW, halfH) - (spec.inset or 15)
        local ax = math.cos(angle) * edgeRadius
        local ay = math.sin(angle) * edgeRadius

        if MinimapFocusArrow.currentStyle ~= arrowColor then
            MinimapFocusArrow.currentStyle = arrowColor
            ApplyFocusArrowStyle(MinimapFocusArrow.tex, arrowColor)
        end

        if not MinimapFocusArrow.hasPoint then
            MinimapFocusArrow:ClearAllPoints()
            MinimapFocusArrow.hasPoint = true
        end
        MinimapFocusArrow:SetPoint("CENTER", Minimap, "CENTER", ax, ay)
        MinimapFocusArrow.tex:SetRotation(angle - math.pi / 2)
        MinimapFocusArrow.questTitle = bestTitle
        MinimapFocusArrow.distYards = bestDist
        MinimapFocusArrow:Show()
    else
        MinimapFocusArrow:Hide()
    end
end

local function UpdateNativeMinimapPins()
    local px, py, _, pInst = UnitPosition("player")
    if not px or not py then
        for _, pin in ipairs(MinimapPinPool) do pin:Hide() end
        MinimapFocusArrow:Hide()
        return
    end

    local fadeDist = GetSetting("minimapFadeDist") or 15
    local userScale = GetSetting("minimapPinScale") or 1.0
    local rotateMinimap = (GetCVar("rotateMinimap") == "1")
    local facing = rotateMinimap and GetPlayerFacing() or 0
    local sinF, cosF = math.sin(facing), math.cos(facing)

    local zoom = Minimap:GetZoom() or 0
    local isIndoor = ((tonumber(GetCVar("minimapZoom")) or zoom) ~= zoom)
    local viewRadius = (C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius())
        or (isIndoor and MINIMAP_RADII_INDOOR[zoom] or MINIMAP_RADII_OUTDOOR[zoom])
        or 150

    local halfW = (Minimap:GetWidth() or 140) * 0.5
    local halfH = (Minimap:GetHeight() or 140) * 0.5
    local focusedQID = BotQuestSync_FocusedQuestID

    for _, pin in ipairs(MinimapPinPool) do
        if pin.activeData and pin.worldInst == pInst and pin.worldX and pin.worldY then
            local dx = -(pin.worldY - py)
            local dy = (pin.worldX - px)

            if rotateMinimap then
                local rx = dx * cosF - dy * sinF
                local ry = dx * sinF + dy * cosF
                dx, dy = rx, ry
            end

            local dist = math.sqrt(dx * dx + dy * dy)
            if dist <= viewRadius * 1.02 then
                local isFocusedPin = (focusedQID and pin.questID == focusedQID)
                local pScale = isFocusedPin and (userScale * 1.2) or userScale
                pin:SetParent(Minimap)
                pin:SetScale(pScale)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", Minimap, "CENTER", (dx / viewRadius) * (halfW / pScale), (dy / viewRadius) * (halfH / pScale))

                if isFocusedPin then
                    pin.ring:SetVertexColor(1.0, 0.85, 0.1, 1.0)
                    pin:SetAlpha(1.0)
                else
                    pin.ring:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                    if fadeDist > 0 and dist < fadeDist then
                        pin:SetAlpha(0.35 + 0.65 * (dist / fadeDist))
                    else
                        pin:SetAlpha(1.0)
                    end
                end
                pin:Show()
            else
                pin:Hide()
            end
        else
            pin:Hide()
        end
    end

    UpdateMinimapFocusArrow(px, py, pInst, viewRadius, halfW, halfH, rotateMinimap, sinF, cosF)
end

local function UpdateMinimapPinsFade()
    if HBDPins then
        local px, py, _, pInst = UnitPosition("player")
        if not px or not py then
            MinimapFocusArrow:Hide()
            return
        end
        local fadeDist = GetSetting("minimapFadeDist") or 15
        for _, pin in ipairs(MinimapPinPool) do
            if pin:IsShown() and pin.worldX and pin.worldY and pin.worldInst == pInst then
                if fadeDist <= 0 then
                    pin:SetAlpha(1.0)
                else
                    local dx = pin.worldX - px
                    local dy = pin.worldY - py
                    local dist = math.sqrt(dx * dx + dy * dy)
                    if dist < fadeDist then
                        pin:SetAlpha(0.35 + 0.65 * (dist / fadeDist))
                    else
                        pin:SetAlpha(1.0)
                    end
                end
            end
        end
        local rotateMinimap = (GetCVar("rotateMinimap") == "1")
        local facing = rotateMinimap and GetPlayerFacing() or 0
        local zoom = Minimap:GetZoom() or 0
        local isIndoor = ((tonumber(GetCVar("minimapZoom")) or zoom) ~= zoom)
        local viewRadius = (C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius())
            or (isIndoor and MINIMAP_RADII_INDOOR[zoom] or MINIMAP_RADII_OUTDOOR[zoom])
            or 150
        UpdateMinimapFocusArrow(px, py, pInst, viewRadius, (Minimap:GetWidth() or 140) * 0.5, (Minimap:GetHeight() or 140) * 0.5, rotateMinimap, math.sin(facing), math.cos(facing))
    else
        UpdateNativeMinimapPins()
    end
end

function BotQuestSync_RefreshMinimapPins()
    if HBDPins then
        HBDPins:RemoveAllMinimapIcons("BotQuestSync")
    end
    for _, pin in ipairs(MinimapPinPool) do
        pin.activeData = false
        pin:Hide()
    end
    MinimapFocusArrow:Hide()

    local hasClassPins = GetSetting("showClassQuests") and type(BotQuestSync_ClassDB) == "table"
    if (not IsInGroup() and not hasClassPins) or IsInInstance() then return end
    local showAllMinimap = GetSetting("showMinimapPins")
    local focusedQID = BotQuestSync_FocusedQuestID
    if not showAllMinimap and not focusedQID then return end

    if MapCacheDirty then
        RebuildBotMapQuestsCache()
    end

    local userScale = GetSetting("minimapPinScale") or 1.0
    local useBadge = GetSetting("showMapPinBadge")
    local pinIndex = 0

    for mapID, zonePins in pairs(PrebuiltZonePins) do
        if mapID ~= 947 and mapID ~= 1414 and mapID ~= 1415 and mapID ~= 1463 and mapID ~= 1464 then
            for _, pData in ipairs(zonePins) do
                if showAllMinimap or (focusedQID and pData.qID == focusedQID) then
                    local wX, wY, wInst
                    if HBD and HBD.GetWorldCoordinatesFromZone then
                        wX, wY, wInst = HBD:GetWorldCoordinatesFromZone(pData.nx, pData.ny, mapID)
                    elseif C_Map and C_Map.GetWorldPosFromMapPos then
                        local instID, wPos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(pData.nx, pData.ny))
                        if instID and wPos then
                            wX, wY = wPos:GetXY()
                            wInst = instID
                        end
                    end

                    if wX and wY and wInst then
                        pinIndex = pinIndex + 1
                        local pin = GetMinimapPin(pinIndex)
                        pin.activeData = true
                        pin.questID = pData.qID
                        pin:SetScale(userScale)
                        pin.tex:SetTexture(pData.spec.tex)
                        pin.tex:SetTexCoord(pData.spec.tc[1], pData.spec.tc[2], pData.spec.tc[3], pData.spec.tc[4])
                        pin.tex:SetVertexColor(pData.spec.col[1], pData.spec.col[2], pData.spec.col[3])
                        if useBadge then
                            pin.bg:Show()
                            pin.ring:Show()
                        else
                            pin.bg:Hide()
                            pin.ring:Hide()
                        end
                        pin.questTitle = pData.title
                        pin.isTurnIn = pData.isTurnIn
                        pin.botNamesStr = pData.botNamesStr
                        pin.botProgress = pData.botProgress
                        pin.catKey = pData.catKey
                        pin.objIdx = pData.objIdx
                        pin.isClassQuest = pData.isClassQuest
                        pin.classLabel = pData.classLabel
                        pin.reqLevel = pData.reqLevel
                        pin.worldX = wX
                        pin.worldY = wY
                        pin.worldInst = wInst

                        if HBDPins then
                            HBDPins:AddMinimapIconWorld("BotQuestSync", pin, wInst, wX, wY, false)
                        end
                    end
                end
            end
        end
    end

    if pinIndex > 0 and not MinimapFaderFrame then
        MinimapFaderFrame = CreateFrame("Frame")
        local elapsedAcc = 0
        MinimapFaderFrame:SetScript("OnUpdate", function(_, elapsed)
            elapsedAcc = elapsedAcc + elapsed
            if elapsedAcc >= (HBDPins and 0.15 or 0.05) then
                elapsedAcc = 0
                UpdateMinimapPinsFade()
            elseif HBDPins and BotQuestSync_FocusedQuestID then
                local px, py, _, pInst = UnitPosition("player")
                if px and py then
                    local rotateMinimap = (GetCVar("rotateMinimap") == "1")
                    local facing = rotateMinimap and GetPlayerFacing() or 0
                    local zoom = Minimap:GetZoom() or 0
                    local isIndoor = ((tonumber(GetCVar("minimapZoom")) or zoom) ~= zoom)
                    local viewRadius = (C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius())
                        or (isIndoor and MINIMAP_RADII_INDOOR[zoom] or MINIMAP_RADII_OUTDOOR[zoom])
                        or 150
                    UpdateMinimapFocusArrow(px, py, pInst, viewRadius, (Minimap:GetWidth() or 140) * 0.5, (Minimap:GetHeight() or 140) * 0.5, rotateMinimap, math.sin(facing), math.cos(facing))
                end
            end
        end)
    end
    UpdateMinimapPinsFade()
end

hooksecurefunc("BotQuestSync_UpdateTrackerUI", function()
    if BotQuestSync_InvalidateMapCache then
        BotQuestSync_InvalidateMapCache()
    end
    if BotQuestSync_RefreshMinimapPins then
        BotQuestSync_RefreshMinimapPins()
    end
    if BotQuestSync_RefreshRewardsWin then
        BotQuestSync_RefreshRewardsWin()
    end
end)

end)()

---------------------------------------БЛОК-9---------------------------------------

;(function()

local QuestTextCache = {}
local HiddenTextTooltip = CreateFrame("GameTooltip", "BotQuestSyncTextScraperTooltip", UIParent, "GameTooltipTemplate")
HiddenTextTooltip:SetOwner(UIParent, "ANCHOR_NONE")

local function GetFullDisplayName(fullName)
    if not fullName or fullName == "" then return "" end
    local clean = fullName:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    return clean:match("^([^-]+)") or clean
end

local function FormatQuestMarkup(text)
    if not text or text == "" then return "" end
    local pName = UnitName("player") or "Hero"
    local pClass = UnitClass("player") or "Adventurer"
    local pRace = UnitRace("player") or "Traveler"
    local pSex = UnitSex("player") or 2

    local out = text:gsub("%$[Bb]", "\n")
    out = out:gsub("%$[Nn]", pName)
    out = out:gsub("%$[Cc]", pClass)
    out = out:gsub("%$[Rr]", pRace)
    out = out:gsub("%$[Gg]([^:;]+):([^;]+);", function(maleStr, femaleStr)
        return (pSex == 3) and femaleStr or maleStr
    end)
    return out
end

BotQuestSync_GetQuestDescriptionAndObjectives = function(questID, fallbackTitle)
    if not questID or questID == 99999 then
        return fallbackTitle or "Quest", "", {}, ""
    end
    if QuestTextCache[questID] and (QuestTextCache[questID].desc ~= "" or QuestTextCache[questID].story ~= "") then
        local c = QuestTextCache[questID]
        return c.title, c.desc, c.objectives, c.story or ""
    end

    local title = (BotQuestSync_API and BotQuestSync_API.GetLocalTitle(questID, fallbackTitle)) or fallbackTitle or ("Quest #" .. questID)
    local desc = ""
    local story = ""
    local objectives = {}

    if type(BotQuestSync_TextDB) == "table" and BotQuestSync_TextDB[questID] then
        local dbEntry = BotQuestSync_TextDB[questID]
        if dbEntry.t then
            local locTitle = dbEntry.t[CurrentClientLocale] or dbEntry.t.enUS
            if locTitle and locTitle ~= "" then
                title = locTitle
            end
        end
        if type(dbEntry.s) == "table" then
            local locSum = dbEntry.s[CurrentClientLocale] or dbEntry.s.enUS
            if locSum and locSum ~= "" then
                desc = FormatQuestMarkup(locSum)
            end
        elseif type(dbEntry.s) == "string" and dbEntry.s ~= "" then
            desc = FormatQuestMarkup(dbEntry.s)
        end
        if dbEntry.d and dbEntry.d ~= "" then
            story = FormatQuestMarkup(dbEntry.d)
        end
    end

    if desc == "" or #objectives == 0 then
        HiddenTextTooltip:ClearLines()
        HiddenTextTooltip:SetHyperlink("quest:" .. questID .. ":0")
        local nLines = HiddenTextTooltip:NumLines()
        local collectedLines = {}
        for i = 2, nLines do
            local lineObj = _G["BotQuestSyncTextScraperTooltipTextLeft" .. i]
            local txt = lineObj and lineObj:GetText()
            if txt and txt ~= "" then
                local clean = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
                if clean ~= "" and not clean:find("^Требуется уровень") and not clean:find("^Requires Level") then
                    table.insert(collectedLines, clean)
                end
            end
        end
        if #collectedLines > 0 then
            if desc == "" then
                desc = FormatQuestMarkup(collectedLines[1])
            end
            if #objectives == 0 then
                for j = 2, #collectedLines do
                    table.insert(objectives, FormatQuestMarkup(collectedLines[j]))
                end
            end
        end
    end

    if desc ~= "" or #objectives > 0 then
        QuestTextCache[questID] = { title = title, desc = desc, objectives = objectives, story = story }
    end
    return title, desc, objectives, story
end
local function GetQuestDescriptionAndObjectives(questID, fallbackTitle)
    return BotQuestSync_GetQuestDescriptionAndObjectives(questID, fallbackTitle)
end

local function GetPlayerObjectivesForQuest(questID)
    local res = {}
    if not questID or questID >= 99999 then return res end

    if C_QuestLog and C_QuestLog.GetQuestObjectives then
        local objs = C_QuestLog.GetQuestObjectives(questID)
        if type(objs) == "table" and #objs > 0 then
            for _, o in ipairs(objs) do
                if o.text and o.text ~= "" then
                    table.insert(res, { text = o.text, done = o.finished and true or false, isDone = o.finished and true or false })
                end
            end
            if #res > 0 then return res end
        end
    end

    if not GetNumQuestLogEntries then return res end
    local numEntries = GetNumQuestLogEntries()
    for i = 1, numEntries do
        local _, _, _, isHeader, _, _, _, qID = GetQuestLogTitle(i)
        if not isHeader and qID == questID then
            local nObj = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i) or 0
            for j = 1, nObj do
                local desc, _, done = GetQuestLogLeaderBoard(j, i)
                if desc and desc ~= "" then
                    table.insert(res, { text = desc, done = done and true or false, isDone = done and true or false })
                end
            end
            break
        end
    end
    return res
end

local BOT_BLOCK_GAP = 4
local MEMBER_INDENT_X = 8
local PARCHMENT_NAME_SIZE = 13

local function IsEmptyOrHiddenObjectiveText(txt)
    if not txt then return true end
    local clean = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    if clean == "" or clean == "-" or clean == "—" or clean == "–" then
        return true
    end
    if clean:match("^:%s*%d+%s*/%s*%d+$") then
        return true
    end
    return false
end

local function FormatStaticStepLine(stObj, cur, req)
    local lineBody, replaced = stObj:gsub("%d+%s*/%s*(%d+)", cur .. "/" .. req, 1)
    if replaced == 0 then
        local clean = lineBody:gsub("%s*:%s*$", "")
        lineBody = clean .. ": " .. cur .. "/" .. req
    end
    return lineBody
end

local function BuildMemberObjectiveBlocks(qInfo, api, onParchment)
    if not qInfo or not api then return {} end
    local myShort = api.GetMyName()
    local rawMyName = (GetUnitName and GetUnitName("player", false)) or UnitName("player")
    local myDisplay = BQS_FormatCharName(rawMyName, "questLog")
    local _, myClass = UnitClass("player")
    local members = { { short = myShort, display = myDisplay, classFile = myClass, isPlayer = true } }
    for _, b in ipairs(api.GetGroupBots()) do
        table.insert(members, {
            short = b.short,
            display = BQS_FormatCharName(b.full or b.short, "questLog"),
            classFile = b.classFile,
            isPlayer = false
        })
    end

    local colProg    = onParchment and "|cff2e1f0f" or "|cffcccccc"
    local colDoneObj = onParchment and "|cff6e6253" or "|cff808080"
    local colTurnIn  = onParchment and "|cff147a14" or "|cff33ff33"
    local colMissing = onParchment and "|cff9e2424" or "|cffcc4444"
    local bullet     = onParchment and "" or "- "

    local progCache = api.GetProgressCache()
    local qCache = qInfo.questID and progCache and progCache[qInfo.questID]
    local _, _, staticObjectives = GetQuestDescriptionAndObjectives(qInfo.questID, qInfo.displayTitle)
    local playerObjectives = GetPlayerObjectivesForQuest(qInfo.questID)

    local cleanStaticObjectives = {}
    for _, stObj in ipairs(staticObjectives or {}) do
        if not IsEmptyOrHiddenObjectiveText(stObj) then
            table.insert(cleanStaticObjectives, stObj)
        end
    end

    local blocks = {}
    for _, m in ipairs(members) do
        local headerLine
        if onParchment then
            headerLine = "|cff000000" .. m.display .. "|r"
        else
            local cc = m.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.classFile]
            local nameColor = cc and string.format("|cff%02x%02x%02x", cc.r * 255, cc.g * 255, cc.b * 255) or "|cffffffff"
            headerLine = nameColor .. m.display .. "|r"
        end
        local objLines = {}

        local st = qInfo.memberStates and qInfo.memberStates[m.short]
        if not st then
            table.insert(objLines, colMissing .. bullet .. (L.FALLBACK_NOT_ON_QUEST or "Not on quest") .. "|r")
        elseif m.isPlayer then
            if st == "done" then
                table.insert(objLines, colTurnIn .. bullet .. (L.FALLBACK_TURN_IN or "Ready for turn-in") .. "|r")
            elseif #playerObjectives > 0 then
                for _, po in ipairs(playerObjectives) do
                    if not IsEmptyOrHiddenObjectiveText(po.text) then
                        local cHex = po.isDone and colDoneObj or colProg
                        table.insert(objLines, cHex .. bullet .. po.text .. "|r")
                    end
                end
            end
            if #objLines == 0 then
                table.insert(objLines, colProg .. bullet .. (L.FALLBACK_IN_PROGRESS or "In progress") .. "|r")
            end
        else
            local bData = qCache and qCache[m.short]
            if bData and not bData.missing then
                if bData.isQuestDone then
                    table.insert(objLines, colTurnIn .. bullet .. (L.FALLBACK_TURN_IN or "Ready for turn-in") .. "|r")
                elseif bData.steps and #bData.steps > 0 and #cleanStaticObjectives > 0 and #cleanStaticObjectives <= #bData.steps then
                    for idx, stObj in ipairs(cleanStaticObjectives) do
                        local step = bData.steps[idx]
                        local cur = (step and step.cur) or "0"
                        local req = (step and step.req) or "1"
                        local done = (step and step.isDone) or (tonumber(cur) >= tonumber(req) and tonumber(req) > 0)
                        local lineBody = FormatStaticStepLine(stObj, cur, req)
                        local cHex = done and colDoneObj or colProg
                        table.insert(objLines, cHex .. bullet .. lineBody .. "|r")
                    end
                elseif bData.text and not IsEmptyOrHiddenObjectiveText(bData.text) then
                    for part in bData.text:gmatch("[^,]+") do
                        local trimmed = part:match("^%s*(.-)%s*$")
                        if not IsEmptyOrHiddenObjectiveText(trimmed) then
                            local cur, req = trimmed:match("(%d+)%s*/%s*(%d+)")
                            local done = (cur and req and tonumber(cur) >= tonumber(req) and tonumber(req) > 0)
                            local lineBody = onParchment and trimmed:gsub("(%d+)%s*/%s*(%d+)", ": %1/%2", 1):gsub(":%s*:", ":") or trimmed
                            if not IsEmptyOrHiddenObjectiveText(lineBody) then
                                local cHex = done and colDoneObj or colProg
                                table.insert(objLines, cHex .. bullet .. lineBody .. "|r")
                            end
                        end
                    end
                end
            end

            if #objLines == 0 then
                if st == "done" then
                    table.insert(objLines, colTurnIn .. bullet .. (L.FALLBACK_TURN_IN or "Ready for turn-in") .. "|r")
                else
                    table.insert(objLines, colProg .. bullet .. (L.FALLBACK_IN_PROGRESS or "In progress") .. "|r")
                end
            end
        end

        table.insert(blocks, { header = headerLine, body = table.concat(objLines, "\n") })
    end

    return blocks
end

function BotQuestSync_ShowMismatchedTrackerTooltip(rowBtn)
    if not rowBtn or not rowBtn.questInfo or not BotQuestSync_API then return end
    local qInfo = rowBtn.questInfo
    local api = BotQuestSync_API

    local hideMissing = api.IsHideMissingInTooltip()
    local myShort = api.GetMyName()
    local rawMyName = (GetUnitName and GetUnitName("player", false)) or UnitName("player")
    local myDisplay = BQS_FormatCharName(rawMyName, "tooltips")

    local members = { { short = myShort, display = myDisplay, isPlayer = true } }
    for _, b in ipairs(api.GetGroupBots()) do
        table.insert(members, {
            short = b.short,
            display = BQS_FormatCharName(b.full or b.short, "tooltips"),
            isPlayer = false
        })
    end

    local progCache = api.GetProgressCache()
    local qCache = qInfo.questID and progCache and progCache[qInfo.questID]
    local _, _, staticObjectives = GetQuestDescriptionAndObjectives(qInfo.questID, qInfo.displayTitle)
    local playerObjectives = GetPlayerObjectivesForQuest(qInfo.questID)

    local cleanStaticObjectives = {}
    for _, stObj in ipairs(staticObjectives or {}) do
        if not IsEmptyOrHiddenObjectiveText(stObj) then
            table.insert(cleanStaticObjectives, stObj)
        end
    end

    GameTooltip:SetOwner(rowBtn, "ANCHOR_LEFT")
    GameTooltip:ClearLines()
    for i = 1, 30 do
        local oldTex = _G["GameTooltipTexture" .. i]
        if oldTex then oldTex:Hide() end
    end
    if BQS_TT and BQS_TT.ResetExtra then
        BQS_TT.ResetExtra()
    end
    GameTooltip:SetText(qInfo.displayTitle, 1.0, 0.8235, 0, 1, false)

    local turnInLabel = QUEST_WATCH_QUEST_READY or L.FALLBACK_TURN_IN or "Ready for turn-in"
    local inProgressLabel = L.FALLBACK_IN_PROGRESS or "In progress"
    local notOnQuestLabel = BQS_TT.notOnQuest or QUEST_TOOLTIP_NOT_ON_QUEST or L.FALLBACK_NOT_ON_QUEST or "Not on quest"

    local pendingEntries = {}
    local function AddNativeTooltipEntry(text, isDone)
        GameTooltip:AddLine(text, 1, 1, 1, false)
        local lineIdx = GameTooltip:NumLines()
        local lineObj = _G["GameTooltipTextLeft" .. lineIdx]
        if lineObj then
            lineObj:SetJustifyH("LEFT")
            table.insert(pendingEntries, { lineObj = lineObj, isDone = isDone })
        end
    end

    for _, m in ipairs(members) do
        local st = qInfo.memberStates and qInfo.memberStates[m.short]
        if st or not hideMissing then
            GameTooltip:AddLine(m.display, 1.0, 0.8235, 0, false)
            local addedAny = false

            if not st then
                AddNativeTooltipEntry("|cff808080" .. notOnQuestLabel .. "|r", false)
                addedAny = true
            elseif m.isPlayer then
                if st == "done" then
                    AddNativeTooltipEntry("|cff20ff20" .. turnInLabel .. "|r", true)
                    addedAny = true
                else
                    for _, po in ipairs(playerObjectives) do
                        if not IsEmptyOrHiddenObjectiveText(po.text) then
                            AddNativeTooltipEntry((po.isDone and "|cff808080" or "|cffffffff") .. po.text .. "|r", po.isDone)
                            addedAny = true
                        end
                    end
                end
                if not addedAny then
                    AddNativeTooltipEntry("|cffffffff" .. inProgressLabel .. "|r", false)
                end
            else
                local bData = qCache and qCache[m.short]
                if bData and not bData.missing then
                    if bData.isQuestDone then
                        AddNativeTooltipEntry("|cff20ff20" .. turnInLabel .. "|r", true)
                        addedAny = true
                    elseif bData.steps and #bData.steps > 0 and #cleanStaticObjectives > 0 and #cleanStaticObjectives <= #bData.steps then
                        for idx, stObj in ipairs(cleanStaticObjectives) do
                            local step = bData.steps[idx]
                            local cur = (step and step.cur) or "0"
                            local req = (step and step.req) or "1"
                            local done = (step and step.isDone) or (tonumber(cur) >= tonumber(req) and tonumber(req) > 0)
                            local lineBody = FormatStaticStepLine(stObj, cur, req)
                            AddNativeTooltipEntry((done and "|cff808080" or "|cffffffff") .. lineBody .. "|r", done)
                            addedAny = true
                        end
                    elseif bData.text and not IsEmptyOrHiddenObjectiveText(bData.text) then
                        for part in bData.text:gmatch("[^,]+") do
                            local trimmed = part:match("^%s*(.-)%s*$")
                            if not IsEmptyOrHiddenObjectiveText(trimmed) then
                                local cur, req = trimmed:match("(%d+)%s*/%s*(%d+)")
                                local done = (cur and req and tonumber(cur) >= tonumber(req) and tonumber(req) > 0)
                                local lineBody = trimmed:gsub("%s*(%d+)%s*/%s*(%d+)", ": %1/%2", 1):gsub(":%s*:", ":")
                                AddNativeTooltipEntry((done and "|cff808080" or "|cffffffff") .. lineBody .. "|r", done)
                                addedAny = true
                            end
                        end
                    end
                end
                if not addedAny then
                    if st == "done" then
                        AddNativeTooltipEntry("|cff20ff20" .. turnInLabel .. "|r", true)
                    else
                        AddNativeTooltipEntry("|cffffffff" .. inProgressLabel .. "|r", false)
                    end
                end
            end
        end
    end

    GameTooltip:Show()

    local entryLookup = {}
    for _, item in ipairs(pendingEntries) do
        entryLookup[item.lineObj] = true
    end

    local maxNeededWidth = GameTooltip:GetWidth() or 0
    for _, item in ipairs(pendingEntries) do
        local lineObj = item.lineObj
        local p, rel, rp, x, y = lineObj:GetPoint(1)
        if p and rel then
            local offsetX = entryLookup[rel] and 0 or 18
            lineObj:ClearAllPoints()
            lineObj:SetPoint("TOPLEFT", rel, "BOTTOMLEFT", offsetX, y or -2)
        end
        local strW = (lineObj:GetStringWidth() or 0) + 38
        if strW > maxNeededWidth then
            maxNeededWidth = strW
        end
        if BQS_TT and BQS_TT.AcquireExtra and BQS_TT.ApplyMarker then
            local tex = BQS_TT.AcquireExtra(GameTooltip)
            BQS_TT.ApplyMarker(tex, item.isDone, lineObj, 2)
        end
    end
    if maxNeededWidth > (GameTooltip:GetWidth() or 0) then
        GameTooltip:SetWidth(maxNeededWidth)
    end
end

local function RenderMemberObjectiveBlocks(container, anchorTop, topOffsetY, rightAnchor, fixedWidth, fontTemplate, fontSize, qInfo, api, onParchment)
    container.memberBlocks = container.memberBlocks or {}
    for _, item in ipairs(container.memberBlocks) do
        item.headerFs:Hide()
        item.bodyFs:Hide()
    end

    local blocks = BuildMemberObjectiveBlocks(qInfo, api, onParchment)
    local prevFs = nil
    local totalHeight = 0
    local indentX = onParchment and MEMBER_INDENT_X or 0
    local bodyTemplate = onParchment and "QuestFontNormalSmall" or (fontTemplate or "GameFontHighlight")

    for idx, block in ipairs(blocks) do
        local item = container.memberBlocks[idx]
        if not item then
            local drawLayer = onParchment and "ARTWORK" or "OVERLAY"
            local hFs = container:CreateFontString(nil, drawLayer, fontTemplate or "GameFontHighlight")
            if not hFs:GetFont() then hFs:SetFontObject("GameFontHighlight") end
            local bFs = container:CreateFontString(nil, drawLayer, bodyTemplate)
            if not bFs:GetFont() then bFs:SetFontObject("GameFontHighlightSmall") end

            if onParchment and PARCHMENT_NAME_SIZE and hFs.SetTextScale then
                local _, hBase = hFs:GetFont()
                hBase = (hBase and hBase > 0) and hBase or 12
                hFs:SetTextScale(PARCHMENT_NAME_SIZE / hBase)
            elseif fontSize then
                if hFs.SetTextScale then
                    local _, hBase = hFs:GetFont()
                    hBase = (hBase and hBase > 0) and hBase or 12
                    hFs:SetTextScale(fontSize / hBase)
                end
                if bFs.SetTextScale then
                    local _, bBase = bFs:GetFont()
                    bBase = (bBase and bBase > 0) and bBase or 10
                    bFs:SetTextScale(fontSize / bBase)
                end
            end

            hFs:SetJustifyH("LEFT")
            hFs:SetWordWrap(true)
            bFs:SetJustifyH("LEFT")
            bFs:SetWordWrap(true)
            item = { headerFs = hFs, bodyFs = bFs }
            container.memberBlocks[idx] = item
        end

        item.headerFs:ClearAllPoints()
        if idx == 1 then
            item.headerFs:SetPoint("TOPLEFT", anchorTop, "BOTTOMLEFT", indentX, topOffsetY)
        else
            item.headerFs:SetPoint("TOPLEFT", prevFs, "BOTTOMLEFT", indentX, -BOT_BLOCK_GAP)
        end

        item.bodyFs:ClearAllPoints()
        item.bodyFs:SetPoint("TOPLEFT", item.headerFs, "BOTTOMLEFT", -indentX, -1)

        if rightAnchor then
            item.headerFs:SetPoint("RIGHT", rightAnchor, "LEFT", -2, 0)
            item.bodyFs:SetPoint("RIGHT", rightAnchor, "LEFT", -2, 0)
        elseif fixedWidth then
            item.headerFs:SetWidth(fixedWidth - indentX)
            item.bodyFs:SetWidth(fixedWidth)
        end

        item.headerFs:SetText(block.header)
        item.bodyFs:SetText(block.body)
        item.headerFs:Show()
        item.bodyFs:Show()

        local h = (item.headerFs:GetStringHeight() or 14) + (item.bodyFs:GetStringHeight() or 12) + 1
        totalHeight = totalHeight + h + (idx > 1 and BOT_BLOCK_GAP or 0)
        prevFs = item.bodyFs
    end

    return totalHeight, prevFs
end

local ActiveScrollQuestInfo = nil
local PopupCustomContent = nil
local PopupCustomButtons = nil
local HiddenPopupScrollObjects = {}
local RefreshDetailScrollWin

local function HideCustomPopupDetails()
    ActiveScrollQuestInfo = nil
    if PopupCustomContent then
        PopupCustomContent:Hide()
        PopupCustomContent:SetHeight(10)
    end
    if PopupCustomButtons then PopupCustomButtons:Hide() end
    for _, obj in ipairs(HiddenPopupScrollObjects) do
        if obj and obj.Show then obj:Show() end
    end
    wipe(HiddenPopupScrollObjects)

    if QuestLogPopupDetailFrame then
        local pf = QuestLogPopupDetailFrame
        if pf.ShowMapButton then pf.ShowMapButton:Show() end
        if pf.AbandonButton then pf.AbandonButton:Show() end
        if pf.ShareButton then pf.ShareButton:Show() end
        if pf.TrackButton then pf.TrackButton:Show() end
        if pf.ScrollFrame then
            local sc = pf.ScrollFrame:GetScrollChild()
            if sc then
                local nativeH = 330
                if QuestInfoSpacerFrame and QuestInfoSpacerFrame:IsShown() and sc:GetTop() and QuestInfoSpacerFrame:GetBottom() then
                    local diff = sc:GetTop() - QuestInfoSpacerFrame:GetBottom()
                    if diff > 50 then
                        nativeH = diff
                    end
                end
                sc:SetHeight(nativeH)
            end
            if pf.ScrollFrame.UpdateScrollChildRect then
                pf.ScrollFrame:UpdateScrollChildRect()
            end
        end
    end
end

local function EnsureCustomPopupDetails()
    if PopupCustomContent or not QuestLogPopupDetailFrame or not QuestLogPopupDetailFrame.ScrollFrame then return end
    local pf = QuestLogPopupDetailFrame
    local scrollChild = pf.ScrollFrame:GetScrollChild()
    if not scrollChild then return end

    local box = CreateFrame("Frame", "BotQuestSyncPopupDetailsContent", scrollChild)
    box:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
    box:SetWidth(292)
    box:SetHeight(340)
    box:Hide()

    box.title = box:CreateFontString(nil, "OVERLAY", "QuestTitleFont")
    if not box.title:GetFont() then box.title:SetFontObject("GameFontNormalLarge") end
    box.title:SetPoint("TOPLEFT", 6, -8)
    box.title:SetWidth(276)
    box.title:SetJustifyH("LEFT")
    box.title:SetTextColor(0, 0, 0)

    box.summaryBody = box:CreateFontString(nil, "OVERLAY", "QuestFont")
    if not box.summaryBody:GetFont() then box.summaryBody:SetFontObject("GameFontHighlight") end
    box.summaryBody:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -8)
    box.summaryBody:SetWidth(274)
    box.summaryBody:SetJustifyH("LEFT")
    box.summaryBody:SetTextColor(0.18, 0.12, 0.06)

    box.descHeader = box:CreateFontString(nil, "OVERLAY", "QuestTitleFont")
    if not box.descHeader:GetFont() then box.descHeader:SetFontObject("GameFontNormal") end
    box.descHeader:SetPoint("TOPLEFT", box.summaryBody, "BOTTOMLEFT", 0, -14)
    box.descHeader:SetWidth(274)
    box.descHeader:SetJustifyH("LEFT")
    box.descHeader:SetTextColor(0, 0, 0)
    box.descHeader:SetText(L.DETAIL_DESCRIPTION or "Description")
    box.descHeader:Hide()

    box.descBody = box:CreateFontString(nil, "OVERLAY", "QuestFont")
    if not box.descBody:GetFont() then box.descBody:SetFontObject("GameFontHighlight") end
    box.descBody:SetPoint("TOPLEFT", box.descHeader, "BOTTOMLEFT", 0, -6)
    box.descBody:SetWidth(274)
    box.descBody:SetJustifyH("LEFT")
    box.descBody:SetTextColor(0.18, 0.12, 0.06)
    box.descBody:Hide()

    box.rewardsHeader = box:CreateFontString(nil, "OVERLAY", "QuestTitleFont")
    if not box.rewardsHeader:GetFont() then box.rewardsHeader:SetFontObject("GameFontNormal") end
    box.rewardsHeader:SetPoint("TOPLEFT", box.descBody, "BOTTOMLEFT", 0, -14)
    box.rewardsHeader:SetWidth(274)
    box.rewardsHeader:SetJustifyH("LEFT")
    box.rewardsHeader:SetTextColor(0, 0, 0)
    box.rewardsHeader:SetText(QUEST_REWARDS or L.REWARDS_CHOICES_LABEL or "Rewards")
    box.rewardsHeader:Hide()

    box.rewardsSubText = box:CreateFontString(nil, "OVERLAY", "QuestFont")
    if not box.rewardsSubText:GetFont() then box.rewardsSubText:SetFontObject("GameFontHighlight") end
    box.rewardsSubText:SetPoint("TOPLEFT", box.rewardsHeader, "BOTTOMLEFT", 0, -6)
    box.rewardsSubText:SetWidth(274)
    box.rewardsSubText:SetJustifyH("LEFT")
    box.rewardsSubText:SetTextColor(0.18, 0.12, 0.06)
    box.rewardsSubText:SetText(REWARD_CHOICES or "You will be able to choose one of these rewards:")
    box.rewardsSubText:Hide()

    box.alsoReceiveText = box:CreateFontString(nil, "OVERLAY", "QuestFont")
    if not box.alsoReceiveText:GetFont() then box.alsoReceiveText:SetFontObject("GameFontHighlight") end
    box.alsoReceiveText:SetWidth(286)
    box.alsoReceiveText:SetJustifyH("LEFT")
    box.alsoReceiveText:SetTextColor(0.18, 0.12, 0.06)
    box.alsoReceiveText:SetText(REWARD_ITEMS or "You will also receive:")
    box.alsoReceiveText:Hide()

    box.moneyRow = CreateFrame("Frame", nil, box)
    box.moneyRow:SetSize(286, 20)
    box.moneyRow:Hide()

    box.moneyLabel = box.moneyRow:CreateFontString(nil, "OVERLAY", "QuestFont")
    if not box.moneyLabel:GetFont() then box.moneyLabel:SetFontObject("GameFontHighlight") end
    box.moneyLabel:SetPoint("LEFT", box.moneyRow, "LEFT", 0, 0)
    box.moneyLabel:SetTextColor(0.18, 0.12, 0.06)
    box.moneyLabel:SetText(REWARD_ITEMS_ONLY or "You will receive:")

    box.moneyFrame = CreateFrame("Frame", "BotQuestSyncPopupRewardMoneyFrame", box.moneyRow, "MoneyFrameTemplate")
    MoneyFrame_SetType(box.moneyFrame, "STATIC")
    box.moneyFrame:SetPoint("LEFT", box.moneyLabel, "RIGHT", 6, 0)

    box.xpRow = CreateFrame("Frame", nil, box)
    box.xpRow:SetSize(286, 20)
    box.xpRow:Hide()

    box.xpLabel = box.xpRow:CreateFontString(nil, "OVERLAY", "QuestFont")
    if not box.xpLabel:GetFont() then box.xpLabel:SetFontObject("GameFontHighlight") end
    box.xpLabel:SetPoint("LEFT", box.xpRow, "LEFT", 0, 0)
    box.xpLabel:SetTextColor(0.18, 0.12, 0.06)
    box.xpLabel:SetText(EXPERIENCE_COLON or "Experience:")

    box.xpValue = box.xpRow:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    box.xpValue:SetPoint("LEFT", box.xpLabel, "RIGHT", 6, 0)
    box.xpValue:SetTextColor(1, 1, 1)

    box.rewardButtons = {}
    for i = 1, 6 do
        local rBtn = CreateFrame("Button", nil, box, "LargeQuestRewardItemButtonTemplate")
        if not rBtn or not rBtn.Icon then
            rBtn = CreateFrame("Button", nil, box, "SmallQuestRewardItemButtonTemplate")
        end
        rBtn:SetSize(147, 41)
        if rBtn.IconOverlay then rBtn.IconOverlay:Hide() end
        if rBtn.IconOverlay2 then rBtn.IconOverlay2:Hide() end
        rBtn:EnableMouse(true)
        rBtn:SetScript("OnEnter", function(self)
            if self.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.itemID)
                GameTooltip:Show()
            end
        end)
        rBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        rBtn:Hide()
        box.rewardButtons[i] = rBtn
    end

    local btnBar = CreateFrame("Frame", nil, pf)
    btnBar:SetAllPoints(pf)
    btnBar:SetFrameLevel(pf:GetFrameLevel() + 15)
    btnBar:Hide()
    btnBar:HookScript("OnShow", function(self)
        if self.btnShowMap then BQS_FitButton(self.btnShowMap, 46, 7.5) end
        if self.btnAbandon then BQS_FitButton(self.btnAbandon, 14, 7.5) end
        if self.btnShare then BQS_FitButton(self.btnShare, 14, 7.5) end
        if self.btnTrack then BQS_FitButton(self.btnTrack, 14, 7.5) end
    end)

    btnBar.btnShowMap = CreateFrame("Button", nil, btnBar)
    btnBar.btnShowMap:SetSize(138, 32)
    btnBar.btnShowMap:SetPoint("TOPRIGHT", pf, "TOPRIGHT", -24, -25)

    local mapIcon = btnBar.btnShowMap:CreateTexture(nil, "ARTWORK", nil, 0)
    mapIcon:SetSize(36, 25)
    mapIcon:SetPoint("RIGHT", btnBar.btnShowMap, "RIGHT", -7, 0)
    mapIcon:SetTexture(130718)

    local mapBorder = btnBar.btnShowMap:CreateTexture(nil, "ARTWORK", nil, 1)
    mapBorder:SetSize(48, 32)
    mapBorder:SetPoint("RIGHT", btnBar.btnShowMap, "RIGHT", 0, 0)
    mapBorder:SetTexture(316593)
    mapBorder:SetTexCoord(0.125, 0.875, 0, 0.5)

    local mapHl = btnBar.btnShowMap:CreateTexture(nil, "HIGHLIGHT")
    mapHl:SetSize(36, 25)
    mapHl:SetPoint("RIGHT", btnBar.btnShowMap, "RIGHT", -7, 0)
    mapHl:SetTexture(130718)
    mapHl:SetBlendMode("ADD")
    mapHl:SetAlpha(0.55)

    btnBar.btnShowMap.text = btnBar.btnShowMap:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btnBar.btnShowMap.text:SetPoint("RIGHT", mapBorder, "LEFT", 0, 0)
    btnBar.btnShowMap.text:SetText(L.DETAIL_SHOW_MAP or "Show Map")

    btnBar.btnAbandon = CreateFrame("Button", nil, btnBar, "UIPanelButtonTemplate")
    btnBar.btnAbandon:SetSize(pf.AbandonButton and pf.AbandonButton:GetWidth() or 110, pf.AbandonButton and pf.AbandonButton:GetHeight() or 22)
    btnBar.btnAbandon:SetPoint("BOTTOMLEFT", pf, "BOTTOMLEFT", 4, 5)
    btnBar.btnAbandon:SetText(L.MENU_DROP or "Abandon")

    btnBar.btnShare = CreateFrame("Button", nil, btnBar, "UIPanelButtonTemplate")
    btnBar.btnShare:SetSize(pf.ShareButton and pf.ShareButton:GetWidth() or 116, pf.ShareButton and pf.ShareButton:GetHeight() or 22)
    btnBar.btnShare:SetPoint("LEFT", btnBar.btnAbandon, "RIGHT", 0, 0)
    btnBar.btnShare:SetText(L.DETAIL_SHARE or "Share")

    btnBar.btnTrack = CreateFrame("Button", nil, btnBar, "UIPanelButtonTemplate")
    btnBar.btnTrack:SetSize(pf.TrackButton and pf.TrackButton:GetWidth() or 100, pf.TrackButton and pf.TrackButton:GetHeight() or 22)
    btnBar.btnTrack:SetPoint("BOTTOMRIGHT", pf, "BOTTOMRIGHT", -8, 5)
    btnBar.btnTrack:SetText(L.MENU_UNTRACK or "Stop Watching")

    btnBar.btnShowMap:SetScript("OnClick", function()
        if ActiveScrollQuestInfo and BotQuestSync_API then
            BotQuestSync_API.OpenMap(ActiveScrollQuestInfo)
        end
    end)
    btnBar.btnAbandon:SetScript("OnClick", function()
        if ActiveScrollQuestInfo and BotQuestSync_API then
            BotQuestSync_API.AbandonForAll(ActiveScrollQuestInfo)
            HideCustomPopupDetails()
            HideUIPanel(pf)
        end
    end)
    btnBar.btnShare:SetScript("OnClick", function()
        if ActiveScrollQuestInfo and BotQuestSync_API then
            BotQuestSync_API.ShareQuest(ActiveScrollQuestInfo)
        end
    end)
    btnBar.btnTrack:SetScript("OnClick", function()
        if ActiveScrollQuestInfo and BotQuestSync_API then
            BotQuestSync_API.ToggleTrack(ActiveScrollQuestInfo)
            if BotQuestSync_OpenQuestDetailWindow and ActiveScrollQuestInfo then
                BotQuestSync_OpenQuestDetailWindow(ActiveScrollQuestInfo)
            end
        end
    end)

    pf:HookScript("OnHide", HideCustomPopupDetails)
    if pf.ShowQuest then
        hooksecurefunc(pf, "ShowQuest", function()
            if not pf.isBotQuestSyncOpening then
                HideCustomPopupDetails()
            end
        end)
    end
    if QuestLogPopupDetailFrame_Show then
        hooksecurefunc("QuestLogPopupDetailFrame_Show", function()
            if not pf.isBotQuestSyncOpening then
                HideCustomPopupDetails()
            end
        end)
    end

    local popupReloadScheduled = false
    local popupItemLoader = CreateFrame("Frame")
    popupItemLoader:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    popupItemLoader:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    popupItemLoader:RegisterEvent("QUEST_DATA_LOAD_RESULT")
    popupItemLoader:SetScript("OnEvent", function()
        if PopupCustomContent and PopupCustomContent:IsShown() and ActiveScrollQuestInfo and not popupReloadScheduled then
            popupReloadScheduled = true
            C_Timer.After(0.05, function()
                popupReloadScheduled = false
                if PopupCustomContent and PopupCustomContent:IsShown() and ActiveScrollQuestInfo then
                    RefreshDetailScrollWin()
                end
            end)
        end
    end)

    PopupCustomContent = box
    PopupCustomButtons = btnBar
end

RefreshDetailScrollWin = function()
    if not QuestLogPopupDetailFrame or not QuestLogPopupDetailFrame:IsShown() or not ActiveScrollQuestInfo then return end
    if not PopupCustomContent or not PopupCustomContent:IsShown() then return end

    local qInfo = ActiveScrollQuestInfo
    local title, desc, _, story = GetQuestDescriptionAndObjectives(qInfo.questID, qInfo.displayTitle)
    PopupCustomContent.title:SetText(title)

    local hasSummary = (desc ~= nil and desc ~= "")
    PopupCustomContent.summaryBody:SetText(hasSummary and desc or "")
    PopupCustomContent.summaryBody:SetShown(hasSummary)

    local blocksAnchor = hasSummary and PopupCustomContent.summaryBody or PopupCustomContent.title
    local progH, lastProgFs = RenderMemberObjectiveBlocks(PopupCustomContent, blocksAnchor, -10, nil, 274, "QuestFont", nil, qInfo, BotQuestSync_API, true)

    local lastBottomAnchor = lastProgFs or blocksAnchor
    local hasStory = (story ~= nil and story ~= "" and story ~= desc)
    local storyH = 0
    if hasStory then
        PopupCustomContent.descHeader:ClearAllPoints()
        PopupCustomContent.descHeader:SetPoint("TOPLEFT", lastBottomAnchor, "BOTTOMLEFT", 0, -14)
        PopupCustomContent.descHeader:SetText(L.DETAIL_DESCRIPTION or "Description")
        PopupCustomContent.descHeader:Show()

        PopupCustomContent.descBody:ClearAllPoints()
        PopupCustomContent.descBody:SetPoint("TOPLEFT", PopupCustomContent.descHeader, "BOTTOMLEFT", 0, -6)
        PopupCustomContent.descBody:SetText(story)
        PopupCustomContent.descBody:Show()
        storyH = (PopupCustomContent.descHeader:GetStringHeight() or 16) + (PopupCustomContent.descBody:GetStringHeight() or 0) + 20
        lastBottomAnchor = PopupCustomContent.descBody
    else
        PopupCustomContent.descHeader:Hide()
        PopupCustomContent.descBody:Hide()
    end

    for _, rBtn in ipairs(PopupCustomContent.rewardButtons) do
        rBtn:Hide()
        rBtn.itemID = nil
    end
    PopupCustomContent.alsoReceiveText:Hide()
    PopupCustomContent.moneyRow:Hide()
    PopupCustomContent.xpRow:Hide()

    local rewardItems = {}
    local isChoiceList = false
    local xpVal = 0
    local moneyVal = 0

    if qInfo.questID and qInfo.questID < 99999 then
        local prevSel = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
        if C_QuestLog and C_QuestLog.SetSelectedQuest then
            C_QuestLog.SetSelectedQuest(qInfo.questID)
        end

        if GetQuestLogRewardXP then xpVal = GetQuestLogRewardXP(qInfo.questID) or 0 end
        if GetQuestLogRewardMoney then moneyVal = GetQuestLogRewardMoney(qInfo.questID) or 0 end

        if type(BotQuestSync_QuestChoices) == "table" and BotQuestSync_QuestChoices[qInfo.questID] then
            isChoiceList = true
            local getInfo = (BotQuestSync_API and BotQuestSync_API.SafeGetItemInfo) or (C_Item and C_Item.GetItemInfo) or GetItemInfo
            local getIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
            for _, itemID in ipairs(BotQuestSync_QuestChoices[qInfo.questID]) do
                local name, _, quality, _, _, _, _, _, _, icon = getInfo and getInfo(itemID)
                if not icon and getIcon then
                    icon = getIcon(itemID)
                end
                if (not name or not icon) and C_Item and C_Item.RequestLoadItemDataByID then
                    C_Item.RequestLoadItemDataByID(itemID)
                end
                table.insert(rewardItems, { itemID = itemID, name = name, texture = icon, count = 1, quality = quality })
            end
        elseif GetNumQuestLogChoices and GetQuestLogChoiceInfo then
            local nChoices = GetNumQuestLogChoices(qInfo.questID) or 0
            if nChoices > 0 then
                isChoiceList = true
                for i = 1, nChoices do
                    local name, tex, num, qual, _, itemID = GetQuestLogChoiceInfo(i, qInfo.questID)
                    if itemID then table.insert(rewardItems, { itemID = itemID, name = name, texture = tex, count = num, quality = qual }) end
                end
            elseif GetNumQuestLogRewards and GetQuestLogRewardInfo then
                local nRew = GetNumQuestLogRewards(qInfo.questID) or 0
                for i = 1, nRew do
                    local name, tex, num, qual, _, itemID = GetQuestLogRewardInfo(i, qInfo.questID)
                    if itemID then table.insert(rewardItems, { itemID = itemID, name = name, texture = tex, count = num, quality = qual }) end
                end
            end
        end

        if prevSel and prevSel > 0 and C_QuestLog and C_QuestLog.SetSelectedQuest then
            C_QuestLog.SetSelectedQuest(prevSel)
        end
    end

    local _, playerClass = UnitClass("player")
    local hasAnyReward = (#rewardItems > 0 or xpVal > 0 or moneyVal > 0)
    local rewardsH = 0
    if hasAnyReward then
        PopupCustomContent.rewardsHeader:ClearAllPoints()
        PopupCustomContent.rewardsHeader:SetPoint("TOPLEFT", lastBottomAnchor, "BOTTOMLEFT", 0, -14)
        PopupCustomContent.rewardsHeader:SetText(QUEST_REWARDS or "Rewards")
        PopupCustomContent.rewardsHeader:Show()

        local lastLeft = PopupCustomContent.rewardsHeader
        local textBlocksH = (PopupCustomContent.rewardsHeader:GetStringHeight() or 16) + 14

        if #rewardItems > 0 then
            PopupCustomContent.rewardsSubText:ClearAllPoints()
            PopupCustomContent.rewardsSubText:SetPoint("TOPLEFT", lastLeft, "BOTTOMLEFT", 0, -6)
            PopupCustomContent.rewardsSubText:SetText(isChoiceList and (REWARD_CHOICES or "You will be able to choose one of these rewards:") or (REWARD_ITEMS_ONLY or "You will receive:"))
            PopupCustomContent.rewardsSubText:Show()
            lastLeft = PopupCustomContent.rewardsSubText
            textBlocksH = textBlocksH + (PopupCustomContent.rewardsSubText:GetStringHeight() or 14) + 6

            for i, item in ipairs(rewardItems) do
                local rBtn = PopupCustomContent.rewardButtons[i]
                if not rBtn then break end
                rBtn.itemID = item.itemID
                local usable = true
                if BotQuestSync_API and BotQuestSync_API.IsItemUsableByClass and playerClass then
                    usable = BotQuestSync_API.IsItemUsableByClass(item.itemID, playerClass, true)
                end
                if rBtn.Icon then
                    rBtn.Icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
                    rBtn.Icon:SetTexCoord(0, 1, 0, 1)
                    if usable then
                        rBtn.Icon:SetVertexColor(1, 1, 1)
                    else
                        rBtn.Icon:SetVertexColor(1.0, 0.1, 0.1)
                    end
                end
                if rBtn.Name then
                    rBtn.Name:SetText(item.name or ("Item #" .. item.itemID))
                    rBtn.Name:SetTextColor(1, 1, 1)
                end
                if rBtn.NameFrame then
                    if usable then
                        rBtn.NameFrame:SetVertexColor(1, 1, 1)
                    else
                        rBtn.NameFrame:SetVertexColor(1.0, 0.1, 0.1)
                    end
                end
                if rBtn.Count then
                    if item.count and item.count > 1 then
                        rBtn.Count:SetText(item.count)
                        rBtn.Count:Show()
                    else
                        rBtn.Count:Hide()
                    end
                end
                local q = item.quality
                if (not q or q < 0) and BotQuestSync_API and BotQuestSync_API.SafeGetItemInfo then
                    local _, _, itemQ = BotQuestSync_API.SafeGetItemInfo(item.itemID)
                    q = itemQ
                end
                q = q or 1
                if SetItemButtonQuality then
                    SetItemButtonQuality(rBtn, q, item.itemID)
                end
                if rBtn.IconOverlay then rBtn.IconOverlay:Hide() end
                if rBtn.IconOverlay2 then rBtn.IconOverlay2:Hide() end
                rBtn:ClearAllPoints()
                if (i - 1) % 2 == 0 then
                    rBtn:SetPoint("TOPLEFT", lastLeft, "BOTTOMLEFT", 0, -6)
                    lastLeft = rBtn
                else
                    rBtn:SetPoint("TOPLEFT", PopupCustomContent.rewardButtons[i - 1], "TOPRIGHT", 4, 0)
                end
                rBtn:Show()
            end
        else
            PopupCustomContent.rewardsSubText:Hide()
        end

        local hasMoneyOrXP = (moneyVal > 0 or xpVal > 0)
        if hasMoneyOrXP then
            if #rewardItems > 0 then
                PopupCustomContent.alsoReceiveText:ClearAllPoints()
                PopupCustomContent.alsoReceiveText:SetPoint("TOPLEFT", lastLeft, "BOTTOMLEFT", 0, -8)
                PopupCustomContent.alsoReceiveText:SetText(REWARD_ITEMS or "You will also receive:")
                PopupCustomContent.alsoReceiveText:Show()
                lastLeft = PopupCustomContent.alsoReceiveText
                textBlocksH = textBlocksH + (PopupCustomContent.alsoReceiveText:GetStringHeight() or 14) + 8
            end

            if moneyVal > 0 then
                PopupCustomContent.moneyLabel:SetText(#rewardItems == 0 and (REWARD_ITEMS_ONLY or "You will receive:") or "")
                PopupCustomContent.moneyFrame:ClearAllPoints()
                if #rewardItems == 0 then
                    PopupCustomContent.moneyFrame:SetPoint("LEFT", PopupCustomContent.moneyLabel, "RIGHT", 6, 0)
                else
                    PopupCustomContent.moneyFrame:SetPoint("LEFT", PopupCustomContent.moneyRow, "LEFT", 0, 0)
                end
                MoneyFrame_Update(PopupCustomContent.moneyFrame, moneyVal)
                PopupCustomContent.moneyRow:ClearAllPoints()
                PopupCustomContent.moneyRow:SetPoint("TOPLEFT", lastLeft, "BOTTOMLEFT", 0, -4)
                PopupCustomContent.moneyRow:Show()
                lastLeft = PopupCustomContent.moneyRow
                textBlocksH = textBlocksH + 24
            end

            if xpVal > 0 then
                PopupCustomContent.xpValue:SetText(tostring(xpVal))
                PopupCustomContent.xpRow:ClearAllPoints()
                PopupCustomContent.xpRow:SetPoint("TOPLEFT", lastLeft, "BOTTOMLEFT", 0, -4)
                PopupCustomContent.xpRow:Show()
                lastLeft = PopupCustomContent.xpRow
                textBlocksH = textBlocksH + 24
            end
        end

        lastBottomAnchor = lastLeft
    else
        PopupCustomContent.rewardsHeader:Hide()
        PopupCustomContent.rewardsSubText:Hide()
    end

    if PopupCustomButtons then
        PopupCustomButtons.btnTrack:SetText(qInfo.isTracked and (L.MENU_UNTRACK or "Stop Watching") or (L.DETAIL_TRACK or "Track"))
    end

    local finalHeight = 330
    local boxTop = PopupCustomContent:GetTop()
    local elemBot = lastBottomAnchor and lastBottomAnchor:GetBottom()
    if boxTop and elemBot and boxTop > elemBot then
        finalHeight = math.max(330, (boxTop - elemBot) + 15)
    else
        local summaryH = hasSummary and (PopupCustomContent.summaryBody:GetStringHeight() + 10) or 0
        finalHeight = math.max(330, PopupCustomContent.title:GetStringHeight() + summaryH + progH + storyH + 40)
    end

    PopupCustomContent:SetHeight(finalHeight)

    local sf = QuestLogPopupDetailFrame.ScrollFrame
    local scrollChild = sf and sf:GetScrollChild()
    if scrollChild then
        scrollChild:SetHeight(finalHeight)
    end
    if sf and sf.UpdateScrollChildRect then
        sf:UpdateScrollChildRect()
    end
end

function BotQuestSync_OpenQuestDetailWindow(qInfo)
    if not qInfo or not QuestLogPopupDetailFrame then return end

    local myLogIndex = nil
    for _, q in ipairs(GetMyQuestList()) do
        if q.questID == qInfo.questID then
            myLogIndex = q.index
            break
        end
    end

    if myLogIndex and qInfo.questID and qInfo.questID < 99999 then
        HideCustomPopupDetails()
        if QuestLogPopupDetailFrame_Show then
            QuestLogPopupDetailFrame_Show(myLogIndex)
        elseif QuestLogPopupDetailFrame.ShowQuest then
            QuestLogPopupDetailFrame:ShowQuest(qInfo.questID)
        end
        return
    end

    EnsureCustomPopupDetails()
    if not PopupCustomContent then return end

    local pf = QuestLogPopupDetailFrame
    pf.isBotQuestSyncOpening = true
    ShowUIPanel(pf)
    pf.isBotQuestSyncOpening = false

    ActiveScrollQuestInfo = qInfo

    if pf.TitleContainer and pf.TitleContainer.TitleText then
        pf.TitleContainer.TitleText:SetText(L.HEADER_MISMATCHED or "Mismatched Quests")
    elseif QuestLogPopupDetailFrameTitleText then
        QuestLogPopupDetailFrameTitleText:SetText(L.HEADER_MISMATCHED or "Mismatched Quests")
    end

    local scrollChild = pf.ScrollFrame and pf.ScrollFrame:GetScrollChild()
    for _, obj in ipairs(HiddenPopupScrollObjects) do
        if obj and obj.Show then obj:Show() end
    end
    wipe(HiddenPopupScrollObjects)
    if scrollChild then
        for _, child in ipairs({ scrollChild:GetChildren() }) do
            if child ~= PopupCustomContent and child:IsShown() then
                child:Hide()
                table.insert(HiddenPopupScrollObjects, child)
            end
        end
        for _, reg in ipairs({ scrollChild:GetRegions() }) do
            if reg:IsShown() and reg.Hide then
                reg:Hide()
                table.insert(HiddenPopupScrollObjects, reg)
            end
        end
    end

    if pf.ShowMapButton then pf.ShowMapButton:Hide() end
    if pf.AbandonButton then pf.AbandonButton:Hide() end
    if pf.ShareButton then pf.ShareButton:Hide() end
    if pf.TrackButton then pf.TrackButton:Hide() end

    PopupCustomContent:Show()
    if PopupCustomButtons then PopupCustomButtons:Show() end
    RefreshDetailScrollWin()

    if pf.ScrollFrame then
        pf.ScrollFrame:SetVerticalScroll(0)
    end
end

local MapCustomContent = nil
local MapCustomButtons = nil
local ActiveMapDetailQuest = nil
local HiddenNativeScrollObjects = {}
local CustomRewardsInner = nil
local BASE_COLLAPSED_REWARDS_H = 113
local ActiveRewardsFullHeight = BASE_COLLAPSED_REWARDS_H

local function GetQuestTagVisualInfo(questID)
    if not questID or questID >= 99999 then return nil, nil end
    if C_QuestLog and C_QuestLog.GetQuestTagInfo then
        local info = C_QuestLog.GetQuestTagInfo(questID)
        if info and info.tagID then
            local atlas = QuestUtils_GetQuestTagAtlas and QuestUtils_GetQuestTagAtlas(info.tagID)
            return atlas, info.tagName
        end
    end
    return nil, nil
end

local function HideCustomMapDetails()
    ActiveMapDetailQuest = nil
    ActiveRewardsFullHeight = BASE_COLLAPSED_REWARDS_H
    if CustomRewardsInner then CustomRewardsInner:Hide() end
    if MapCustomContent then MapCustomContent:Hide() end
    if MapCustomButtons then MapCustomButtons:Hide() end
    for _, obj in ipairs(HiddenNativeScrollObjects) do
        if obj and obj.Show then obj:Show() end
    end
    wipe(HiddenNativeScrollObjects)

    local nativeElements = {
        QuestInfoTitleHeader,
        QuestInfoObjectivesText,
        QuestInfoDescriptionHeader,
        QuestInfoDescriptionText,
        QuestInfoObjectivesFrame,
        QuestInfoSpacerFrame,
    }
    for _, elem in ipairs(nativeElements) do
        if elem and elem.Show then
            elem:Show()
        end
    end

    if MapQuestInfoRewardsFrame then MapQuestInfoRewardsFrame:Show() end
    if QuestInfoFrame then QuestInfoFrame:Show() end
    if QuestMapFrame and QuestMapFrame.DetailsFrame then
        local df = QuestMapFrame.DetailsFrame
        if df.AbandonButton then df.AbandonButton:Show() end
        if df.ShareButton then df.ShareButton:Show() end
        if df.TrackButton then df.TrackButton:Show() end
        if df.ScrollFrame then
            df.ScrollFrame:ClearAllPoints()
            df.ScrollFrame:SetPoint("TOPLEFT", df, "TOPLEFT", 5, -43)
            df.ScrollFrame:SetPoint("BOTTOMLEFT", df, "BOTTOMLEFT", 5, 29)
            local sc = (df.ScrollFrame.GetScrollChild and df.ScrollFrame:GetScrollChild()) or df.ScrollFrame.Contents
            if sc and sc.SetHeight then
                sc:SetHeight(199)
            end
        end
        if df.RewardsFrameContainer then
            df.RewardsFrameContainer:SetParent(df)
            df.RewardsFrameContainer:ClearAllPoints()
            df.RewardsFrameContainer:SetPoint("BOTTOMLEFT", df, "BOTTOMLEFT", 0, 23)
            if QuestMapFrame_UpdateRewardsFrame then
                QuestMapFrame_UpdateRewardsFrame(df)
            end
        end
    end
end

local UpdateRewardsContainerScrollHeight

local function EnsureCustomMapDetails()
    if MapCustomContent or not QuestMapFrame or not QuestMapFrame.DetailsFrame then return end
    local df = QuestMapFrame.DetailsFrame
    local scrollChild = (df.ScrollFrame and df.ScrollFrame.Contents) or QuestMapDetailsScrollFrame:GetScrollChild()
    if not scrollChild then return end

    local box = CreateFrame("Frame", "BotQuestSyncMapDetailsContent", scrollChild)
    box:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
    box:SetWidth(286)
    box:SetHeight(320)
    box:SetFrameLevel(scrollChild:GetFrameLevel() + 1)
    box:Hide()

    box.title = box:CreateFontString(nil, "ARTWORK", "QuestTitleFont")
    if not box.title:GetFont() then box.title:SetFontObject("GameFontNormalLarge") end
    box.title:SetPoint("TOPLEFT", 5, -10)
    box.title:SetWidth(268)
    box.title:SetJustifyH("LEFT")
    box.title:SetTextColor(0, 0, 0)

    box.tagHover = CreateFrame("Frame", nil, box)
    box.tagHover:SetSize(22, 22)
    box.tagHover:SetPoint("TOPLEFT", box.title, "TOPLEFT", 0, 0)
    box.tagHover:EnableMouse(true)
    box.tagHover:SetScript("OnEnter", function(self)
        if self.tagName and self.tagName ~= "" then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tagName, 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    box.tagHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    box.tagHover:Hide()
    box.summaryBody = box:CreateFontString(nil, "ARTWORK", "QuestFont")
    if not box.summaryBody:GetFont() then box.summaryBody:SetFontObject("GameFontHighlight") end
    box.summaryBody:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -8)
    box.summaryBody:SetWidth(262)
    box.summaryBody:SetJustifyH("LEFT")
    box.summaryBody:SetTextColor(0.18, 0.12, 0.06)

    box.descHeader = box:CreateFontString(nil, "ARTWORK", "QuestTitleFont")
    if not box.descHeader:GetFont() then box.descHeader:SetFontObject("GameFontNormal") end
    box.descHeader:SetPoint("TOPLEFT", box.summaryBody, "BOTTOMLEFT", 0, -14)
    box.descHeader:SetWidth(262)
    box.descHeader:SetJustifyH("LEFT")
    box.descHeader:SetTextColor(0, 0, 0)
    box.descHeader:SetText(L.DETAIL_DESCRIPTION or "Description")
    box.descHeader:Hide()

    box.descBody = box:CreateFontString(nil, "ARTWORK", "QuestFont")
    if not box.descBody:GetFont() then box.descBody:SetFontObject("GameFontHighlight") end
    box.descBody:SetPoint("TOPLEFT", box.descHeader, "BOTTOMLEFT", 0, -6)
    box.descBody:SetWidth(262)
    box.descBody:SetJustifyH("LEFT")
    box.descBody:SetTextColor(0.18, 0.12, 0.06)
    box.descBody:Hide()

local btnBar = CreateFrame("Frame", nil, df)
    btnBar:SetAllPoints(df)
    btnBar:SetFrameLevel(df:GetFrameLevel() + 15)
    btnBar:Hide()

    btnBar.btnAbandon = CreateFrame("Button", nil, btnBar, "UIPanelButtonTemplate")
    btnBar.btnAbandon:SetSize(90, 22)
    btnBar.btnAbandon:SetPoint("BOTTOMLEFT", df, "BOTTOMLEFT", -3, -2)
    btnBar.btnAbandon:SetText(L.MENU_DROP or "Abandon")

    btnBar.btnShare = CreateFrame("Button", nil, btnBar, "UIPanelButtonTemplate")
    btnBar.btnShare:SetSize(103, 22)
    btnBar.btnShare:SetPoint("LEFT", btnBar.btnAbandon, "RIGHT", 0, 0)
    btnBar.btnShare:SetText(L.DETAIL_SHARE or "Share")

    btnBar.btnTrack = CreateFrame("Button", nil, btnBar, "UIPanelButtonTemplate")
    btnBar.btnTrack:SetSize(120, 22)
    btnBar.btnTrack:SetPoint("LEFT", btnBar.btnShare, "RIGHT", 0, 0)
    btnBar.btnTrack:SetText(L.MENU_UNTRACK or "Stop Watching")

    btnBar.btnAbandon:SetScript("OnClick", function()
        if ActiveMapDetailQuest and BotQuestSync_API then
            BotQuestSync_API.AbandonForAll(ActiveMapDetailQuest)
            HideCustomMapDetails()
            if QuestMapFrame_ReturnFromQuestDetails then
                QuestMapFrame_ReturnFromQuestDetails()
            else
                df:Hide()
                if QuestScrollFrame then QuestScrollFrame:Show() end
            end
        end
    end)
    btnBar.btnShare:SetScript("OnClick", function()
        if ActiveMapDetailQuest and BotQuestSync_API then
            BotQuestSync_API.ShareQuest(ActiveMapDetailQuest)
        end
    end)
    btnBar.btnTrack:SetScript("OnClick", function()
        if ActiveMapDetailQuest and BotQuestSync_API then
            BotQuestSync_API.ToggleTrack(ActiveMapDetailQuest)
            if BotQuestSync_OpenMapQuestDetails then
                BotQuestSync_OpenMapQuestDetails(ActiveMapDetailQuest)
            end
        end
    end)

    df:HookScript("OnHide", HideCustomMapDetails)
    if df.BackFrame and df.BackFrame.BackButton then
        df.BackFrame.BackButton:HookScript("OnClick", HideCustomMapDetails)
    end
    if QuestInfoFrame then
        QuestInfoFrame:HookScript("OnShow", function(self)
            if ActiveMapDetailQuest then self:Hide() end
        end)
    end
    if QuestMapFrame_ShowQuestDetails then
        hooksecurefunc("QuestMapFrame_ShowQuestDetails", HideCustomMapDetails)
    end
    if df.ScrollFrame then
        df.ScrollFrame:HookScript("OnVerticalScroll", function()
            if ActiveMapDetailQuest then
                UpdateRewardsContainerScrollHeight()
            end
        end)
    end

    MapCustomContent = box
    MapCustomButtons = btnBar
end

local function EnsureCustomRewardsInner(parentFrame)
    if CustomRewardsInner then return CustomRewardsInner end

    local f = CreateFrame("Frame", "BotQuestSyncCustomRewardsInner", parentFrame)
    f:SetSize(285, 140)
    f:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", 12, -53)

    local origChoose = MapQuestInfoRewardsFrame and MapQuestInfoRewardsFrame.ItemChooseText

    f.subLabel = f:CreateFontString(nil, "OVERLAY", "QuestMapRewardsFont")
    if not f.subLabel:GetFont() then f.subLabel:SetFontObject("GameFontHighlight") end
    f.subLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -5)
    f.subLabel:SetWidth(265)
    f.subLabel:SetJustifyH("LEFT")
    if origChoose then
        f.subLabel:SetTextColor(origChoose:GetTextColor())
    else
        f.subLabel:SetTextColor(0.902, 0.788, 0.671)
    end

    f.alsoLabel = f:CreateFontString(nil, "OVERLAY", "QuestMapRewardsFont")
    if not f.alsoLabel:GetFont() then f.alsoLabel:SetFontObject("GameFontHighlight") end
    f.alsoLabel:SetWidth(265)
    f.alsoLabel:SetJustifyH("LEFT")
    if origChoose then
        f.alsoLabel:SetTextColor(origChoose:GetTextColor())
    else
        f.alsoLabel:SetTextColor(0.902, 0.788, 0.671)
    end
    f.alsoLabel:SetText(REWARD_ITEMS or "You will also receive:")
    f.alsoLabel:Hide()

    f.xpFrame = CreateFrame("Button", "BotQuestSyncRewardXPBtn", f, "SmallQuestRewardItemButtonTemplate")
    f.xpFrame:SetSize(134, 30)
    f.xpFrame:EnableMouse(false)
    if f.xpFrame.Icon then
        f.xpFrame.Icon:SetTexture("Interface\\Icons\\XP_Icon")
        f.xpFrame.Icon:SetTexCoord(0, 1, 0, 1)
    end
    if SetItemButtonQuality then
        SetItemButtonQuality(f.xpFrame, 1)
    end
    if f.xpFrame.Count then
        f.xpFrame.Count:Hide()
    end
    f.xpValue = f.xpFrame.Name

    f.moneyFrame = CreateFrame("Frame", "BotQuestSyncRewardMoneyFrame", f, "MoneyFrameTemplate")
    MoneyFrame_SetType(f.moneyFrame, "STATIC")
    f.moneyFrame:Hide()

    f.itemButtons = {}
    for idx = 1, 10 do
        local btn = CreateFrame("Button", "BotQuestSyncRewardBtn" .. idx, f, "SmallQuestRewardItemButtonTemplate")
        btn:SetSize(134, 30)
        btn:EnableMouse(true)
        btn:SetHitRectInsets(0, 0, 0, 0)
        for _, child in ipairs({ btn:GetChildren() }) do
            if child.EnableMouse then child:EnableMouse(false) end
        end
        btn:SetScript("OnEnter", function(self)
            if self.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.itemID)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        btn:Hide()
        f.itemButtons[idx] = btn
    end

    CustomRewardsInner = f
    return f
end

UpdateRewardsContainerScrollHeight = function()
    if not QuestMapFrame or not QuestMapFrame.DetailsFrame then return end
    local df = QuestMapFrame.DetailsFrame
    local rfc = df.RewardsFrameContainer
    if not rfc or not rfc:IsShown() or not ActiveMapDetailQuest then return end

    local sf = df.ScrollFrame
    if not sf then return end
    local curScroll = sf:GetVerticalScroll() or 0
    local maxScroll = sf:GetVerticalScrollRange() or 0

    if ActiveRewardsFullHeight <= BASE_COLLAPSED_REWARDS_H then
        rfc:SetHeight(BASE_COLLAPSED_REWARDS_H)
        if rfc.RewardsFrame then rfc.RewardsFrame:SetHeight(BASE_COLLAPSED_REWARDS_H) end
        return
    end

    if maxScroll <= 1 then
        rfc:SetHeight(ActiveRewardsFullHeight)
        if rfc.RewardsFrame then rfc.RewardsFrame:SetHeight(ActiveRewardsFullHeight) end
        return
    end

    local expandRoom = ActiveRewardsFullHeight - BASE_COLLAPSED_REWARDS_H
    local startExpandScroll = math.max(0, maxScroll - expandRoom)
    local revealed = math.max(0, math.min(expandRoom, curScroll - startExpandScroll))
    local newH = BASE_COLLAPSED_REWARDS_H + revealed
    rfc:SetHeight(newH)
    if rfc.RewardsFrame then
        rfc.RewardsFrame:SetHeight(newH)
    end
end

local function SetupRewardItemButton(btn, itemID, name, texture, count, quality, isUsable)
    btn.itemID = itemID
    if btn.Icon then
        btn.Icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
        btn.Icon:SetTexCoord(0, 1, 0, 1)
        if isUsable == false then
            btn.Icon:SetVertexColor(1.0, 0.1, 0.1)
        else
            btn.Icon:SetVertexColor(1.0, 1.0, 1.0)
        end
    end
    if btn.Name then
        btn.Name:SetText(name or ("Item #" .. itemID))
        btn.Name:SetTextColor(1.0, 1.0, 1.0)
    end
    if btn.NameFrame then
        if isUsable == false then
            btn.NameFrame:SetVertexColor(1.0, 0.1, 0.1)
        else
            btn.NameFrame:SetVertexColor(1.0, 1.0, 1.0)
        end
    end
    if btn.Count then
        if count and count > 1 then
            btn.Count:SetText(count)
            btn.Count:Show()
        else
            btn.Count:Hide()
        end
    end
    if SetItemButtonQuality then
        local q = quality
        if (not q or q < 0) and itemID then
            local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
            if getInfo then
                local _, _, itemQ = getInfo(itemID)
                q = itemQ
            end
        end
        SetItemButtonQuality(btn, q or 1, itemID)
    end
end

local function PopulateNativeRewardsForCustomQuest(questID)
    if not QuestMapFrame or not QuestMapFrame.DetailsFrame then return BASE_COLLAPSED_REWARDS_H end
    local df = QuestMapFrame.DetailsFrame
    local rfc = df.RewardsFrameContainer
    if not rfc then return BASE_COLLAPSED_REWARDS_H end

    if MapQuestInfoRewardsFrame then
        MapQuestInfoRewardsFrame:Hide()
    end

    local prevSelected = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
    if questID and questID < 99999 and C_QuestLog and C_QuestLog.SetSelectedQuest then
        C_QuestLog.SetSelectedQuest(questID)
    end

    local xpVal = (questID and questID < 99999 and GetQuestLogRewardXP) and GetQuestLogRewardXP(questID) or 0
    local moneyVal = (questID and questID < 99999 and GetQuestLogRewardMoney) and GetQuestLogRewardMoney(questID) or 0
    local numChoices = (questID and questID < 99999 and GetNumQuestLogChoices) and GetNumQuestLogChoices(questID) or 0
    local numRewards = (questID and questID < 99999 and GetNumQuestLogRewards) and GetNumQuestLogRewards(questID) or 0

    local choicesData = {}
    for i = 1, numChoices do
        local name, texture, numItems, quality, isUsable, itemID = GetQuestLogChoiceInfo(i, questID)
        if itemID then
            table.insert(choicesData, { itemID = itemID, name = name, texture = texture, count = numItems, quality = quality, isUsable = isUsable })
        end
    end

    local rewardsData = {}
    for i = 1, numRewards do
        local name, texture, numItems, quality, isUsable, itemID = GetQuestLogRewardInfo(i, questID)
        if itemID then
            table.insert(rewardsData, { itemID = itemID, name = name, texture = texture, count = numItems, quality = quality, isUsable = isUsable })
        end
    end

    if prevSelected and prevSelected > 0 and C_QuestLog and C_QuestLog.SetSelectedQuest then
        C_QuestLog.SetSelectedQuest(prevSelected)
    end

    local targetParent = rfc.RewardsFrame or rfc
    local inner = EnsureCustomRewardsInner(targetParent)
    inner:SetParent(targetParent)
    inner:SetSize(285, 220)
    inner:ClearAllPoints()
    inner:SetPoint("TOPLEFT", targetParent, "TOPLEFT", 12, -53)
    inner:SetFrameLevel(targetParent:GetFrameLevel() + 10)
    inner:Show()

    for _, btn in ipairs(inner.itemButtons) do
        btn:Hide()
        btn.itemID = nil
    end
    inner.alsoLabel:Hide()
    inner.xpFrame:Hide()
    inner.moneyFrame:Hide()

    local hasChoices = (#choicesData > 0)
    local hasGuaranteed = (#rewardsData > 0 or xpVal > 0 or moneyVal > 0)
    local lastLeftAnchor = inner.subLabel
    local btnIdx = 0

    if hasChoices then
        inner.subLabel:SetText(REWARD_CHOICES or "You will be able to choose one of these rewards:")
        inner.subLabel:Show()
        for i, item in ipairs(choicesData) do
            btnIdx = btnIdx + 1
            local btn = inner.itemButtons[btnIdx]
            if not btn then break end
            SetupRewardItemButton(btn, item.itemID, item.name, item.texture, item.count, item.quality, item.isUsable)
            btn:ClearAllPoints()
            if (i - 1) % 2 == 0 then
                btn:SetPoint("TOPLEFT", lastLeftAnchor, "BOTTOMLEFT", 0, -5)
                lastLeftAnchor = btn
            else
                btn:SetPoint("TOPLEFT", inner.itemButtons[btnIdx - 1], "TOPRIGHT", 5, 0)
            end
            btn:Show()
        end

        if hasGuaranteed then
            inner.alsoLabel:ClearAllPoints()
            inner.alsoLabel:SetPoint("TOPLEFT", lastLeftAnchor, "BOTTOMLEFT", 0, -5)
            inner.alsoLabel:Show()
            lastLeftAnchor = inner.alsoLabel
        end
    else
        inner.subLabel:SetText(REWARD_ITEMS_ONLY or "You will receive:")
        inner.subLabel:SetShown(hasGuaranteed)
    end

    if hasGuaranteed then
        if xpVal > 0 then
            inner.xpValue:SetText(tostring(xpVal))
            inner.xpFrame:ClearAllPoints()
            inner.xpFrame:SetPoint("TOPLEFT", lastLeftAnchor, "BOTTOMLEFT", 0, -5)
            inner.xpFrame:Show()
            lastLeftAnchor = inner.xpFrame
        end

        for _, item in ipairs(rewardsData) do
            btnIdx = btnIdx + 1
            local btn = inner.itemButtons[btnIdx]
            if not btn then break end
            SetupRewardItemButton(btn, item.itemID, item.name, item.texture, item.count, item.quality, item.isUsable)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", lastLeftAnchor, "BOTTOMLEFT", 0, -5)
            lastLeftAnchor = btn
            btn:Show()
        end

        if moneyVal > 0 then
            MoneyFrame_Update(inner.moneyFrame, moneyVal)
            inner.moneyFrame:ClearAllPoints()
            inner.moneyFrame:SetPoint("TOPLEFT", lastLeftAnchor, "BOTTOMLEFT", 0, -5)
            inner.moneyFrame:Show()
            lastLeftAnchor = inner.moneyFrame
        end
    end


    local choiceRows = math.ceil(#choicesData / 2)
    local guarRows = #rewardsData + (xpVal > 0 and 1 or 0)

    local calcH = 63
    if hasChoices or hasGuaranteed then
        calcH = calcH + (inner.subLabel:GetStringHeight() or 14) + 5
    end
    calcH = calcH + choiceRows * 35
    if hasChoices and hasGuaranteed then
        calcH = calcH + (inner.alsoLabel:GetStringHeight() or 14) + 5
    end
    calcH = calcH + guarRows * 35
    if moneyVal > 0 then
        calcH = calcH + 22
    end

    ActiveRewardsFullHeight = math.max(BASE_COLLAPSED_REWARDS_H, calcH)

    rfc:SetParent(df)
    rfc:SetFrameLevel(df:GetFrameLevel() + 8)
    rfc:ClearAllPoints()
    rfc:SetPoint("BOTTOMLEFT", df, "BOTTOMLEFT", 0, 23)
    rfc:SetWidth(307)
    rfc:SetHeight(BASE_COLLAPSED_REWARDS_H)
    if rfc.RewardsFrame then rfc.RewardsFrame:SetHeight(BASE_COLLAPSED_REWARDS_H) end
    rfc:Show()
    return ActiveRewardsFullHeight
end

function BotQuestSync_OpenMapQuestDetails(qInfo)
    if not qInfo then return end
    EnsureCustomMapDetails()
    if not MapCustomContent or not QuestMapFrame or not QuestMapFrame.DetailsFrame then return end

    for _, rf in ipairs({ QuestInfoRewardsFrame, MapQuestInfoRewardsFrame }) do
        if rf then
            rf.numRows = rf.numRows or 0
            rf.numHeaders = rf.numHeaders or 0
            rf.numCurrencies = rf.numCurrencies or 0
        end
    end

    local df = QuestMapFrame.DetailsFrame
    local scrollChild = (df.ScrollFrame and df.ScrollFrame.Contents) or QuestMapDetailsScrollFrame:GetScrollChild()
    ActiveMapDetailQuest = qInfo

    if QuestInfo_Display and QUEST_TEMPLATE_MAP_DETAILS and scrollChild then
        pcall(QuestInfo_Display, QUEST_TEMPLATE_MAP_DETAILS, scrollChild)
    end

    local title, desc, _, story = GetQuestDescriptionAndObjectives(qInfo.questID, qInfo.displayTitle or qInfo.title)
    local tagAtlas, tagName = GetQuestTagVisualInfo(qInfo.questID)
    if tagAtlas then
        MapCustomContent.title:SetText("|A:" .. tagAtlas .. ":14:14:0:-1|a " .. title)
        MapCustomContent.tagHover.tagName = tagName
        MapCustomContent.tagHover:Show()
    else
        MapCustomContent.title:SetText(title)
        MapCustomContent.tagHover.tagName = nil
        MapCustomContent.tagHover:Hide()
    end
    local hasSummary = (desc ~= nil and desc ~= "")
    MapCustomContent.summaryBody:SetText(hasSummary and desc or "")
    MapCustomContent.summaryBody:SetShown(hasSummary)

    local blocksAnchor = hasSummary and MapCustomContent.summaryBody or MapCustomContent.title
    local progH, lastProgFs = RenderMemberObjectiveBlocks(MapCustomContent, blocksAnchor, -10, nil, 262, "QuestFont", nil, qInfo, BotQuestSync_API, true)

    local hasStory = (story ~= nil and story ~= "" and story ~= desc)
    local storyH = 0
    if hasStory then
        MapCustomContent.descHeader:ClearAllPoints()
        MapCustomContent.descHeader:SetPoint("TOPLEFT", lastProgFs or blocksAnchor, "BOTTOMLEFT", 0, -14)
        MapCustomContent.descHeader:SetText(L.DETAIL_DESCRIPTION or "Description")
        MapCustomContent.descHeader:Show()

        MapCustomContent.descBody:ClearAllPoints()
        MapCustomContent.descBody:SetPoint("TOPLEFT", MapCustomContent.descHeader, "BOTTOMLEFT", 0, -6)
        MapCustomContent.descBody:SetText(story)
        MapCustomContent.descBody:Show()
        storyH = (MapCustomContent.descHeader:GetStringHeight() or 16) + (MapCustomContent.descBody:GetStringHeight() or 0) + 20
    else
        MapCustomContent.descHeader:Hide()
        MapCustomContent.descBody:Hide()
    end

    MapCustomButtons.btnTrack:SetText(qInfo.isTracked and (L.MENU_UNTRACK or "Stop Watching") or (L.DETAIL_TRACK or "Track"))

    local rewBoxHeight = PopulateNativeRewardsForCustomQuest(qInfo.questID)
    local summaryH = hasSummary and (MapCustomContent.summaryBody:GetStringHeight() + 10) or 0
    local totalH = MapCustomContent.title:GetStringHeight() + summaryH + progH + storyH + rewBoxHeight + 16

    for _, obj in ipairs(HiddenNativeScrollObjects) do
        if obj and obj.Show then obj:Show() end
    end
    wipe(HiddenNativeScrollObjects)
    if scrollChild then
        for _, child in ipairs({ scrollChild:GetChildren() }) do
            if child ~= MapCustomContent and child ~= df.RewardsFrameContainer and child:IsShown() then
                child:Hide()
                table.insert(HiddenNativeScrollObjects, child)
            end
        end
        for _, reg in ipairs({ scrollChild:GetRegions() }) do
            if reg:IsShown() and reg.Hide then
                reg:Hide()
                table.insert(HiddenNativeScrollObjects, reg)
            end
        end
    end

    if QuestScrollFrame then QuestScrollFrame:Hide() end
    if QuestInfoFrame then QuestInfoFrame:Hide() end
    if df.AbandonButton then df.AbandonButton:Hide() end
    if df.ShareButton then df.ShareButton:Hide() end
    if df.TrackButton then df.TrackButton:Hide() end

    df:Show()
    MapCustomContent:Show()
    MapCustomButtons:Show()

    MapCustomContent:SetHeight(math.max(200, totalH))
    if scrollChild then scrollChild:SetHeight(math.max(200, totalH)) end
    if df.ScrollFrame then
        df.ScrollFrame:ClearAllPoints()
        df.ScrollFrame:SetPoint("TOPLEFT", df, "TOPLEFT", 5, -43)
        df.ScrollFrame:SetPoint("BOTTOMLEFT", df, "BOTTOMLEFT", 5, 29)
        df.ScrollFrame:Show()
        df.ScrollFrame:SetVerticalScroll(0)
        C_Timer.After(0, UpdateRewardsContainerScrollHeight)
    end
end

local LogCategoryCollapsed = false
local LogHeaderBtn = nil
local LogQuestRows = {}

local function ToggleMapLogCollapsed()
    LogCategoryCollapsed = not LogCategoryCollapsed
    if BotQuestSync_UpdateMapLog then
        BotQuestSync_UpdateMapLog()
    end
end

local function InitNativeLogHeader(contents)
    if LogHeaderBtn then return end

    LogHeaderBtn = CreateFrame("Button", "BotQuestSyncMapLogHeader", contents, "QuestLogHeaderTemplate")
    LogHeaderBtn:SetFrameLevel(contents:GetFrameLevel() + 10)
    LogHeaderBtn:RegisterForClicks("LeftButtonUp")
    LogHeaderBtn.info = { isCollapsed = LogCategoryCollapsed }
    LogHeaderBtn:SetText(L.HEADER_MISMATCHED or "Mismatched Quests")

    LogHeaderBtn:SetScript("OnClick", ToggleMapLogCollapsed)
    if LogHeaderBtn.CollapseButton then
        LogHeaderBtn.CollapseButton:EnableMouse(false)
    end
end

local function ApplyNativeHeaderCollapseState(collapsed)
    if not LogHeaderBtn then return end
    LogHeaderBtn.info = LogHeaderBtn.info or {}
    LogHeaderBtn.info.isCollapsed = collapsed

    if LogHeaderBtn.UpdateCollapsedState then
        pcall(LogHeaderBtn.UpdateCollapsedState, LogHeaderBtn, collapsed)
    end
    if LogHeaderBtn.CollapseButton and LogHeaderBtn.CollapseButton.Icon and LogHeaderBtn.CollapseButton.Icon.SetAtlas then
        LogHeaderBtn.CollapseButton.Icon:SetAtlas(collapsed and "common-button-list-plus" or "common-button-list-minus", true)
    end
end

local function GetLogQuestRow(parent, idx)
    if not LogQuestRows[idx] then
        local btn = CreateFrame("Button", nil, parent, "QuestLogTitleTemplate")
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        -- Скрываем лишние иконки кампаний/сюжета нативного шаблона
        if btn.StorylineTexture then btn.StorylineTexture:Hide() end
        if btn.TaskIcon then btn.TaskIcon:Hide() end
        if btn.TagTexture then btn.TagTexture:Hide() end

        -- Интерактивный значок состояния/фокуса поверх стандартного места иконки
        btn.poiBtn = CreateFrame("Button", nil, btn)
        btn.poiBtn:SetSize(32, 32)
        btn.poiBtn:SetHitRectInsets(5, 5, 5, 5)
        btn.poiBtn:SetPoint("CENTER", btn, "TOPLEFT", 16, -15.5)

        btn.poiBtn.outerGlow = btn.poiBtn:CreateTexture(nil, "BACKGROUND", nil, -2)
        btn.poiBtn.outerGlow:SetSize(64, 64)
        btn.poiBtn.outerGlow:SetPoint("CENTER", 0, 0)
        if btn.poiBtn.outerGlow.SetAtlas then
            btn.poiBtn.outerGlow:SetAtlas("UI-QuestPoi-OuterGlow", false)
        end
        btn.poiBtn.outerGlow:Hide()

        btn.poiBtn.bg = btn.poiBtn:CreateTexture(nil, "BACKGROUND", nil, 0)
        btn.poiBtn.bg:SetSize(32, 32)
        btn.poiBtn.bg:SetPoint("CENTER", 0, 0)
        if btn.poiBtn.bg.SetAtlas then
            btn.poiBtn.bg:SetAtlas("UI-QuestPoi-QuestNumber", false)
        end

        btn.poiBtn.symbol = btn.poiBtn:CreateTexture(nil, "ARTWORK", nil, 2)
        btn.poiBtn.symbol:SetSize(32, 32)
        btn.poiBtn.symbol:SetPoint("CENTER", 0, 0)

        btn.poiBtn.hoverRing = btn.poiBtn:CreateTexture(nil, "ARTWORK", nil, 3)
        btn.poiBtn.hoverRing:SetSize(32, 32)
        btn.poiBtn.hoverRing:SetPoint("CENTER", 0, 0)
        if btn.poiBtn.hoverRing.SetAtlas then
            btn.poiBtn.hoverRing:SetAtlas("UI-QuestPoi-InnerGlow", false)
        end
        btn.poiBtn.hoverRing:SetBlendMode("ADD")
        btn.poiBtn.hoverRing:SetVertexColor(1.0, 1.0, 1.0, 1.0)
        btn.poiBtn.hoverRing:Hide()

        btn.poiBtn:SetScript("OnEnter", function(self) self.hoverRing:Show() end)
        btn.poiBtn:SetScript("OnLeave", function(self) self.hoverRing:Hide() end)
        btn.poiBtn:SetScript("OnClick", function()
            if btn.questInfo and BotQuestSync_API then
                BotQuestSync_API.ToggleFocus(btn.questInfo)
            end
        end)

        -- Нативный чекбокс отслеживания из QuestLogTitleTemplate (является Frame и ловит OnMouseUp)
        btn.info = {}
        btn.trackCheck = btn.Checkbox
        if btn.trackCheck then
            btn.trackCheck:EnableMouse(true)
            btn.trackCheck:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" and btn.questInfo and BotQuestSync_API then
                    BotQuestSync_API.ToggleTrack(btn.questInfo)
                end
            end)
        end

        -- Нативный заголовок Text и свечение HighlightTexture уже привязаны друг к другу в XML
        btn.title = btn.Text
        btn.hl = btn.HighlightTexture
        if btn.hl then
            btn.hl:SetAtlas("QuestLog-quest-glow-yellow", false)
            btn.hl:Hide()
        end

        btn:SetScript("OnEnter", function(self)
            if self.questID and self.questID < 99999 then
                LastHoveredQuestID = self.questID
            end
            if self.hl then
                self.hl:SetAtlas("QuestLog-quest-glow-yellow", false)
                self.hl:Show()
            end
            if self.ShowCustomTooltip then self:ShowCustomTooltip() end
        end)
        btn:SetScript("OnLeave", function(self)
            if self.hl then self.hl:Hide() end
            GameTooltip:SetMinimumWidth(0)
            GameTooltip:Hide()
        end)

        btn:SetScript("OnClick", function(self, button)
            local qInfo = self.questInfo
            local api = BotQuestSync_API
            if not qInfo or not api then return end

            if button == "RightButton" then
                GameTooltip:SetMinimumWidth(0)
                GameTooltip:Hide()
                if BotQuestSync_ShowMismatchedQuestMenu then
                    BotQuestSync_ShowMismatchedQuestMenu(self, qInfo, { hideDetailsAndMap = true })
                end
                return
            end

            if IsShiftKeyDown() then
                local activeChat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
                if activeChat then
                    if qInfo.link then
                        if ChatEdit_InsertLink then
                            ChatEdit_InsertLink(qInfo.link)
                        else
                            activeChat:Insert(qInfo.link)
                        end
                    end
                else
                    api.ToggleTrack(qInfo)
                end
                return
            end

            api.OpenMap(qInfo)
        end)

        LogQuestRows[idx] = btn
    end
    return LogQuestRows[idx]
end

local function AttachNativeRowTooltip(btn)
    if btn.ShowCustomTooltip then return end
    btn.ShowCustomTooltip = function(self)
        if not self.questInfo then return end
        local qInfo = self.questInfo
        local title, desc, staticObjs = GetQuestDescriptionAndObjectives(qInfo.questID, qInfo.displayTitle)
        local scrollFrame = QuestScrollFrame or QuestMapFrame or self
        local relY = (self:GetTop() or scrollFrame:GetTop()) - (scrollFrame:GetTop() or 0)
        if relY > 0 then relY = 0 end

        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 20, relY)
        GameTooltip:EnableMouse(false)
        GameTooltip:SetMinimumWidth(280)
        GameTooltip:ClearLines()
        GameTooltip:AddLine(title, 1.0, 0.82, 0.0, true)

        local cleanDescLines = {}
        if desc and desc ~= "" then
            for line in desc:gmatch("[^\n]+") do
                if not line:find("%d+%s*/%s*%d+") and not line:find("^Требования:") and not line:find("^Requirements:") then
                    table.insert(cleanDescLines, line)
                end
            end
        end
        local cleanDesc = table.concat(cleanDescLines, "\n")
        if cleanDesc ~= "" then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(cleanDesc, 1.0, 1.0, 1.0, true)
        end

        local objLines = {}
        local playerObjs = GetPlayerObjectivesForQuest(qInfo.questID)
        if #playerObjs > 0 then
            for _, po in ipairs(playerObjs) do
                if po.text:find("%d+%s*/%s*%d+") or #playerObjs > 1 then
                    table.insert(objLines, { text = "-" .. po.text, done = po.isDone })
                end
            end
        elseif staticObjs and #staticObjs > 0 then
            for _, stLine in ipairs(staticObjs) do
                if stLine:find("%d+%s*/%s*%d+") or #staticObjs > 1 then
                    table.insert(objLines, { text = "-" .. stLine, done = false })
                end
            end
        end

        if #objLines > 0 then
            GameTooltip:AddLine(" ")
            for _, item in ipairs(objLines) do
                local c = item.done and 0.5 or 0.9
                GameTooltip:AddLine(item.text, c, c, c, true)
            end
        end

        local clickHint = QUEST_TOOLTIP_CLICK_FOR_DETAILS or L.TOOLTIP_CLICK_DETAILS
        if not clickHint or clickHint == "TOOLTIP_CLICK_DETAILS" then
            clickHint = L.TOOLTIP_CLICK_DETAILS or "<Click to view quest details>"
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(clickHint, 0.1, 1.0, 0.1, false)
        local hintLine = _G["GameTooltipTextLeft" .. GameTooltip:NumLines()]
        local tipW = math.max(280, ((hintLine and hintLine:GetStringWidth()) or 0) + 20.48)
        GameTooltip:SetMinimumWidth(tipW)
        GameTooltip:Show()
        GameTooltip:SetWidth(tipW)
    end
end

local function UpdateNativeQuestCountDisplay()
    if not QuestLogQuestCount or not QuestLogCount then return end
    local baseText = QuestLogQuestCount:GetText()
    if not baseText or baseText == "" then return end

    baseText = baseText:gsub("%s*|cff33ff99%+%d+|r", ""):gsub("%s*%+%d+", "")
    local api = BotQuestSync_API
    local allList = (api and api.GetAllMismatched()) or {}
    local extraCount = IsInGroup() and #allList or 0

    QuestLogQuestCount:SetWidth(0)
    if extraCount > 0 then
        QuestLogQuestCount:SetText(baseText .. " |cff33ff99+" .. extraCount .. "|r")
    else
        QuestLogQuestCount:SetText(baseText)
    end

    local textW = QuestLogQuestCount:GetStringWidth() or 80
    local overflow = math.max(0, textW - 86)
    local rightOffset = -5 + math.min(0, overflow)

    QuestLogQuestCount:ClearAllPoints()
    QuestLogQuestCount:SetPoint("TOPRIGHT", QuestLogCount, "TOPRIGHT", rightOffset, -5)
end

local function MatchesLogSearch(qInfo, searchLower)
    if not searchLower or searchLower == "" then return true end
    if qInfo.displayTitle and qInfo.displayTitle:lower():find(searchLower, 1, true) then
        return true
    end
    if qInfo.memberStates then
        for memberName in pairs(qInfo.memberStates) do
            if memberName:lower():find(searchLower, 1, true) then
                return true
            end
        end
    end
    return false
end

local SearchBoxHooked = false

local function SetNoSearchResultsVisible(visible)
    if not QuestScrollFrame then return end
    local noResText = QUEST_LOG_NO_RESULTS or "Результатов не найдено"
    for _, reg in ipairs({ QuestScrollFrame:GetRegions() }) do
        if reg.GetText and reg:GetText() == noResText then
            reg:SetShown(visible)
        end
    end
end

local function UpdateMapQuestLogCategory()
    if not QuestScrollFrame or not QuestScrollFrame.Contents then return end
    if QuestScrollFrame.SearchBox and not SearchBoxHooked then
        SearchBoxHooked = true
        QuestScrollFrame.SearchBox:HookScript("OnTextChanged", function()
            UpdateMapQuestLogCategory()
        end)
    end

    local contents = QuestScrollFrame.Contents
    local api = BotQuestSync_API
    local allList = (api and api.GetAllMismatched()) or {}

    InitNativeLogHeader(contents)
    for _, row in ipairs(LogQuestRows) do row:Hide() end
    UpdateNativeQuestCountDisplay()

    if not IsInGroup() or #allList == 0 then
        LogHeaderBtn:Hide()
        return
    end

    local searchRaw = QuestScrollFrame.SearchBox and QuestScrollFrame.SearchBox:GetText() or ""
    local searchLower = searchRaw:lower():match("^%s*(.-)%s*$")
    local filteredList = {}
    for _, qInfo in ipairs(allList) do
        if MatchesLogSearch(qInfo, searchLower) then
            table.insert(filteredList, qInfo)
        end
    end

    if #filteredList == 0 then
        LogHeaderBtn:Hide()
        return
    end

    if searchLower ~= "" then
        SetNoSearchResultsVisible(false)
        contents:Show()
        if (contents:GetWidth() or 0) < 100 then
            contents:SetWidth(QuestScrollFrame:GetWidth() or 298)
        end
    end

    ApplyNativeHeaderCollapseState(LogCategoryCollapsed)

    local contentsTop = contents:GetTop()
    local lowestBottom = contentsTop
    for _, child in ipairs({ contents:GetChildren() }) do
        if child ~= LogHeaderBtn and child:IsShown() then
            local isOurRow = false
            for _, r in ipairs(LogQuestRows) do
                if child == r then isOurRow = true break end
            end
            if not isOurRow and child:GetBottom() and child:GetHeight() > 8 then
                if not lowestBottom or child:GetBottom() < lowestBottom then
                    lowestBottom = child:GetBottom()
                end
            end
        end
    end

    local startY = -6
    if contentsTop and lowestBottom and lowestBottom < contentsTop then
        startY = -(contentsTop - lowestBottom) - 6
    end

    LogHeaderBtn:ClearAllPoints()
    LogHeaderBtn:SetPoint("TOPLEFT", contents, "TOPLEFT", 9, startY)
    LogHeaderBtn:SetText(L.HEADER_MISMATCHED or "Mismatched Quests")
    LogHeaderBtn:Show()

    local isSeparateMode = (GetSetting("superTrackMode") or "separate") == "separate"
    local showObjectives = (GetCVarBool and GetCVarBool("showQuestObjectivesInLog")) ~= false
    local curY = startY - (LogHeaderBtn:GetHeight() + 4)

    if not LogCategoryCollapsed then
        for i, qInfo in ipairs(filteredList) do
            local row = GetLogQuestRow(contents, i)
            AttachNativeRowTooltip(row)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", contents, "TOPLEFT", 4, curY)
            row.questInfo = qInfo
            row.questID = qInfo.questID
            if row.hl then row.hl:Hide() end

            local isFocused = api.IsFocused(qInfo)

            if qInfo.allHoldersDone then
                row.poiBtn.symbol:SetSize(32, 32)
                row.poiBtn.symbol:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                if row.poiBtn.symbol.SetAtlas then
                    row.poiBtn.symbol:SetAtlas("UI-QuestIcon-TurnIn-Normal", false)
                end
            else
                row.poiBtn.symbol:SetSize(32, 32)
                row.poiBtn.symbol:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                if row.poiBtn.symbol.SetAtlas then
                    if isFocused then
                        row.poiBtn.symbol:SetAtlas("Quest-In-Progress-Icon-brown", false)
                        if not row.poiBtn.symbol:GetAtlas() then
                            row.poiBtn.symbol:SetAtlas("Quest-In-Progress-Icon-yellow", false)
                            row.poiBtn.symbol:SetVertexColor(0.25, 0.12, 0.0, 1.0)
                        end
                    else
                        row.poiBtn.symbol:SetAtlas("Quest-In-Progress-Icon-yellow", false)
                    end
                end
            end

            if isFocused then
                if row.poiBtn.bg.SetAtlas then row.poiBtn.bg:SetAtlas("UI-QuestPoi-QuestNumber-SuperTracked", false) end
                local hlCols = BotQuestSync_GetFocusHighlightColors and BotQuestSync_GetFocusHighlightColors()
                local sepColor = GetSetting("separateFocusColor") or "amber"
                local needDesat = isSeparateMode and (sepColor == "red" or sepColor == "silver")
                row.poiBtn.bg:SetDesaturated(needDesat)
                row.poiBtn.outerGlow:SetDesaturated(needDesat)
                if hlCols then
                    row.poiBtn.bg:SetVertexColor(hlCols.bg[1], hlCols.bg[2], hlCols.bg[3], 1.0)
                    row.poiBtn.outerGlow:SetVertexColor(hlCols.outer[1], hlCols.outer[2], hlCols.outer[3], 1.0)
                end
                row.poiBtn.outerGlow:Show()
            else
                if row.poiBtn.bg.SetAtlas then row.poiBtn.bg:SetAtlas("UI-QuestPoi-QuestNumber", false) end
                row.poiBtn.bg:SetDesaturated(false)
                row.poiBtn.outerGlow:SetDesaturated(false)
                row.poiBtn.bg:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                row.poiBtn.outerGlow:Hide()
            end

            local lvlPrefix, r, g, b = api.GetQuestLevelInfo(qInfo.questID)
            row.title:SetTextColor(r, g, b)
            row.title:SetText(lvlPrefix .. qInfo.displayTitle)
            row.title:SetWordWrap(false)

            local _, tagName = GetQuestTagVisualInfo(qInfo.questID)
            if row.TagText then
                if tagName and tagName ~= "" then
                    row.TagText:ClearAllPoints()
                    if row.trackCheck then
                        row.TagText:SetPoint("RIGHT", row.trackCheck, "LEFT", -2, 0)
                    else
                        row.TagText:SetPoint("RIGHT", row, "RIGHT", -22, 0)
                    end
                    row.TagText:SetTextColor(r, g, b)
                    row.TagText:SetText("(" .. tagName .. ")")
                    row.TagText:Show()

                    row.title:ClearAllPoints()
                    row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 31, -8)
                    row.title:SetPoint("RIGHT", row.TagText, "LEFT", -4, 0)
                else
                    row.TagText:SetText("")
                    row.TagText:Hide()

                    row.title:ClearAllPoints()
                    row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 31, -8)
                    if row.trackCheck then
                        row.title:SetPoint("RIGHT", row.trackCheck, "LEFT", -4, 0)
                    else
                        row.title:SetPoint("RIGHT", row, "RIGHT", -22, 0)
                    end
                end
            end

            if row.trackCheck and row.trackCheck.CheckMark then
                row.trackCheck.CheckMark:SetShown(qInfo.isTracked == true)
            end

            local objTotalH = 0
            if showObjectives then
                objTotalH = RenderMemberObjectiveBlocks(row, row.title, -3.0, row.trackCheck, nil, "GameFontHighlight", 12, qInfo, api, false)
                if row.memberBlocks then
                    for _, item in ipairs(row.memberBlocks) do
                        if item.headerFs and item.headerFs:IsShown() then
                            item.headerFs:SetWidth(220)
                        end
                        if item.bodyFs and item.bodyFs:IsShown() then
                            item.bodyFs:SetWidth(220)
                            local rCol, gCol, bCol = item.bodyFs:GetTextColor()
                            if rCol and rCol > 0.85 and gCol > 0.85 and bCol > 0.85 then
                                item.bodyFs:SetTextColor(0.8, 0.8, 0.8)
                            end
                        end
                    end
                end
            elseif row.memberBlocks then
                for _, item in ipairs(row.memberBlocks) do
                    item.headerFs:Hide()
                    item.bodyFs:Hide()
                end
            end

            local rowHeight = showObjectives
                and math.max(30, row.title:GetStringHeight() + objTotalH + 10)
                or math.max(27, row.title:GetStringHeight() + 15)
            row:SetHeight(rowHeight)
            row:Show()
            curY = curY - rowHeight
        end
    end

    local totalNeededH = math.abs(curY) + 14
    if contents:GetHeight() < totalNeededH then
        contents:SetHeight(totalNeededH)
    end
    if QuestScrollFrame.UpdateScrollChildRect then
        QuestScrollFrame:UpdateScrollChildRect()
    end
end

BotQuestSync_UpdateMapLog = UpdateMapQuestLogCategory

if QuestLogQuests_Update then
    hooksecurefunc("QuestLogQuests_Update", function()
        C_Timer.After(0, UpdateMapQuestLogCategory)
    end)
end

if QuestMapLogTitleButton_OnEnter then
    hooksecurefunc("QuestMapLogTitleButton_OnEnter", function(self)
        local qID = self and (self.questID or (self.info and self.info.questID))
        if type(qID) == "number" and qID > 0 and qID < 99999 then
            LastHoveredQuestID = qID
        end
    end)
end

if QuestLogQuests_ShowQuestCount then
    hooksecurefunc("QuestLogQuests_ShowQuestCount", UpdateNativeQuestCountDisplay)
end


if WorldMapFrame then
    WorldMapFrame:HookScript("OnShow", function()
        C_Timer.After(0.05, UpdateMapQuestLogCategory)
    end)
    WorldMapFrame:HookScript("OnHide", function()
        HideCustomMapDetails()
    end)
end

hooksecurefunc("BotQuestSync_UpdateTrackerUI", function()
    UpdateMapQuestLogCategory()
    RefreshDetailScrollWin()
    if MapCustomContent and MapCustomContent:IsShown() and ActiveMapDetailQuest then
        BotQuestSync_OpenMapQuestDetails(ActiveMapDetailQuest)
    end
end)

local MapDetailItemLoader = CreateFrame("Frame")
MapDetailItemLoader:RegisterEvent("GET_ITEM_INFO_RECEIVED")
MapDetailItemLoader:RegisterEvent("QUEST_DATA_LOAD_RESULT")
MapDetailItemLoader:SetScript("OnEvent", function(_, event, questID)
    if MapCustomContent and MapCustomContent:IsShown() and ActiveMapDetailQuest then
        if event == "GET_ITEM_INFO_RECEIVED" or questID == ActiveMapDetailQuest.questID then
            QuestTextCache[ActiveMapDetailQuest.questID] = nil
            BotQuestSync_OpenMapQuestDetails(ActiveMapDetailQuest)
        end
    end
end)

end)()

local BQS_ChainModWatcher = CreateFrame("Frame")
BQS_ChainModWatcher:RegisterEvent("MODIFIER_STATE_CHANGED")
BQS_ChainModWatcher:RegisterEvent("UNIT_LEVEL")
BQS_ChainModWatcher:SetScript("OnEvent", function(_, event, arg1)
    if event == "UNIT_LEVEL" then
        if arg1 == "player" or (type(arg1) == "string" and arg1:match("^party%d$")) then
            if BotQuestSync_InvalidateMapCache then BotQuestSync_InvalidateMapCache() end
            if BotQuestSync_RefreshMinimapPins then BotQuestSync_RefreshMinimapPins() end
        end
        return
    end
    local key = arg1
    if (key == "LCTRL" or key == "RCTRL") and BQS_ClassQuests and BQS_ClassQuests.HoveredPin and BQS_ClassQuests.HoveredPin:IsShown() and BQS_ClassQuests.HoveredPin:IsMouseOver() then
        local onEnter = BQS_ClassQuests.HoveredPin:GetScript("OnEnter")
        if onEnter then onEnter(BQS_ClassQuests.HoveredPin) end
    end
end)
