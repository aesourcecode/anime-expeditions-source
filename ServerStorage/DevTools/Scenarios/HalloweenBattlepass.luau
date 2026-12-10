-- 5.0 HalloweenEvent battlepass + quests on Ricky's player, in steps so the UI can be
-- screenshotted: Start -> Match -> Rewards -> Open -> (screens) -> End. Everything given
-- is restored by EndSession.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any

const EVENT_NAME = "HalloweenEvent"
const DAILY = "HalloweenEvent_Daily"
const EXP_ASSET = "HalloweenBattlepassEXP"
const PROBE_NAME = "EventActionProbe"

local Steps = {}
local state: any = {}
local harness: any

local function getQuest(category: string, questName: string): any
    return harness.GetData({ "QuestData", category, "Quests", questName })
end

local function getTotalExp(): number
    local data = harness.GetData({ "BattlepassData", EVENT_NAME }) or {}
    local battlepass = Nodes.GET_BATTLEPASS:InvokeSelf(EVENT_NAME)
    local perLevel = battlepass and battlepass:GetExpPerLevel() or 1
    return (data.Level or 0) * perLevel + (data.EXP or 0)
end

function Steps.Start(H: any)
    H.BeginSession()
    local deadline = os.clock() + 90
    while not workspace:GetAttribute("1stSynced") and os.clock() < deadline do
        task.wait(1)
    end
    H.Check("first live sheet sync done", workspace:GetAttribute("1stSynced") == true)

    -- Sheet rows (Battlepass Data 202-226, Asset Data 632-636)
    local info = Information.Battlepass.Battlepasses[EVENT_NAME]
    H.Check("Battlepass Data season HalloweenEvent synced", info ~= nil)
    if info then
        H.Check("25 tiers", #info.Rewards == 25, tostring(#info.Rewards))
        H.Check("EXP asset", info.EXP == EXP_ASSET, tostring(info.EXP))
        H.Check("display name", info.DisplayName == "Halloween Event", tostring(info.DisplayName))
        H.Check("premium product", info.PremiumProduct == "HalloweenBattlepass", tostring(info.PremiumProduct))
        H.Check("3 skip products", type(info.SkipProducts) == "table" and #info.SkipProducts == 3)
        H.Check("Update 5", info.Update == 5, tostring(info.Update))
        H.Check(
            "gradient parsed",
            typeof(info.Gradient) == "ColorSequence" or type(info.Gradient) == "string",
            typeof(info.Gradient)
        )
        local t10, t25 = info.Rewards[10].Premium, info.Rewards[25].Premium
        H.Check(
            "tier 10 premium CandyCorn x1000",
            t10.Asset == "CandyCorn" and t10.Amount == 1000,
            `{t10.Asset} {t10.Amount}`
        )
        H.Check(
            "tier 25 premium CandyCorn x2500",
            t25.Asset == "CandyCorn" and t25.Amount == 2500,
            `{t25.Asset} {t25.Amount}`
        )
        local missing = {}
        for tier, rewards in info.Rewards do
            for _, rewardTier in { "Free", "Premium" } do
                local entry = rewards[rewardTier]
                if not entry or not Information:GetAsset(entry.Asset) then
                    table.insert(missing, `{tier}{rewardTier}`)
                end
            end
        end
        H.Check("every reward asset exists", #missing == 0, table.concat(missing, ", "))
    end
    local expInfo = Information:GetAsset(EXP_ASSET)
    H.Check(
        "HalloweenBattlepassEXP asset is BattlepassEXP",
        expInfo ~= nil and expInfo.SubType == "BattlepassEXP",
        expInfo and tostring(expInfo.SubType)
    )
    for _, product in
        {
            "HalloweenBattlepass",
            "HalloweenBattlepass1LevelSkip",
            "HalloweenBattlepass10LevelSkip",
            "HalloweenBattlepass25LevelSkip"
        }
    do
        local productInfo = Information:GetAsset(product)
        state[product] = productInfo
            and {
                Type = productInfo.Type,
                SubType = productInfo.SubType,
                ProductId = productInfo.ProductId,
                RewardAmount = productInfo.RewardAmount
            }
    end

    -- Battlepass registration
    local battlepass = Nodes.GET_BATTLEPASS:InvokeSelf(EVENT_NAME)
    state.RegisteredAtBoot = battlepass ~= nil
    if not battlepass then
        -- Boot used the cached SheetDumps, which don't have the season yet. Register it
        -- the way the event does at start (EventClass:SetupEventBattlepass), as a server
        -- booted with refreshed dumps would.
        battlepass = Nodes.ADD_BATTLEPASS:InvokeSelf(EVENT_NAME)
    end
    H.Check("battlepass registered", battlepass ~= nil)
    H.Check("battlepass EXP name", battlepass ~= nil and battlepass:GetExpName() == EXP_ASSET)
    local waitUntil = os.clock() + 10
    while not H.GetData({ "BattlepassData", EVENT_NAME }) and os.clock() < waitUntil do
        task.wait(0.5)
    end
    H.Check("battlepass data initialised for Ricky", H.GetData({ "BattlepassData", EVENT_NAME }) ~= nil)

    -- Quests
    local event = Nodes.EVENT_GET:InvokeSelf(EVENT_NAME)
    H.Check("event active", event ~= nil and event:GetActive() == true)
    H.Check(
        "server event module is HalloweenEvent",
        event ~= nil and getmetatable(event).__index ~= nil and event:GetDirectory().Name == EVENT_NAME
    )
    for _, category in { EVENT_NAME, DAILY } do
        local categoryInfo = Information.Quests:GetCategoryInfo(category)
        H.Check(`{category} category registered`, categoryInfo ~= nil and categoryInfo.RequiredEvent == EVENT_NAME)
        local questData = H.GetData({ "QuestData", category, "Quests" }) or {}
        local count = 0
        for _ in questData do
            count += 1
        end
        state[`{category}Count`] = count
    end
    H.Check("daily has 3 quests assigned", state[`{DAILY}Count`] == 3, tostring(state[`{DAILY}Count`]))
    local quests = Information.Quests.Quests[EVENT_NAME] or {}
    local questCount = 0
    for _ in quests do
        questCount += 1
    end
    -- VI's layout: 3 + 3 + 3 + 2 wave quests and CompleteAll
    H.Check("main category has 12 quests", questCount == 12, tostring(questCount))
    H.Check("CompleteAll goal 11", quests.CompleteAll and quests.CompleteAll.Objectives.ClaimQuest.Goal == 11)
    state.ExpBefore = getTotalExp()
    return {
        Summary = H.Summary(),
        RegisteredAtBoot = state.RegisteredAtBoot,
        Products = { state.HalloweenBattlepass, state.HalloweenBattlepass1LevelSkip },
        MainAssigned = state[`{EVENT_NAME}Count`]
    }
end

-- Real Soul Furnace match: drop info on spawned enemies, then a loss at wave 11 fires
-- FinishMap.
function Steps.Match(H: any)
    local player = H.GetPlayer()
    local ok, err = pcall(H.StartStage, "SoulFurnace", "SoulFurnace", nil, "Hard")
    H.Check("Soul Furnace match started", ok, tostring(err))
    local currentGame = H.GetGame()
    local voteDeadline = os.clock() + 20
    local vote
    repeat
        vote = currentGame and currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        task.wait(0.25)
    until vote or os.clock() > voteDeadline
    H.Check("start vote found", vote ~= nil)
    if vote then
        vote:Request_Response(player, true)
    end
    local stats = {
        Spawned = 0,
        WithInfo = 0,
        Rate = {} :: { [string]: boolean },
        Dropping = {} :: { [string]: number },
        Types = {} :: { [string]: number }
    }
    local function sample()
        for _, enemy in currentGame.Enemies or {} do
            if stats[enemy] then
                continue
            end
            stats[enemy] = true
            stats.Spawned += 1
            local spawnInfo = enemy.SpawnInfo or {}
            if spawnInfo.BattlepassEXP == EXP_ASSET then
                stats.WithInfo += 1
            end
            stats.Rate[tostring(spawnInfo.BattlepassExpDropRate)] = true
            local typeKey = enemy:GetTypeKey()
            stats.Types[typeKey] = (stats.Types[typeKey] or 0) + 1
            if enemy.Replica and enemy.Replica.Data.BattlepassEXP == EXP_ASSET then
                stats.Dropping[typeKey] = (stats.Dropping[typeKey] or 0) + 1
            end
        end
    end
    local deadline = os.clock() + 20
    while os.clock() < deadline and stats.Spawned < 5 do
        sample()
        task.wait(0.25)
    end
    -- A boss wave too, so the guaranteed Elite/Boss drop shows
    for _, wave in { 10, 11 } do
        H.SkipToWave(wave)
        local waveDeadline = os.clock() + 8
        while os.clock() < waveDeadline do
            sample()
            task.wait(0.25)
        end
    end
    H.Check("enemies spawned", stats.Spawned > 0, tostring(stats.Spawned))
    H.Check(
        "every enemy carries HalloweenBattlepassEXP",
        stats.Spawned > 0 and stats.WithInfo == stats.Spawned,
        `{stats.WithInfo}/{stats.Spawned}`
    )
    H.Check("drop rate 0.05", stats.Rate["0.05"] == true and next(stats.Rate, next(stats.Rate)) == nil)
    local guaranteed = true
    for typeKey, count in stats.Types do
        if (typeKey == "Elite" or typeKey == "Boss") and (stats.Dropping[typeKey] or 0) ~= count then
            guaranteed = false
        end
    end
    H.Check("all Elite/Boss enemies drop the EXP", guaranteed)

    state.WaveAtEnd = currentGame:GetWave()
    H.LoseNow()
    task.wait(2)
    local reach10 = getQuest(EVENT_NAME, "ReachWave11") or {}
    local reach20 = getQuest(EVENT_NAME, "ReachWave21") or {}
    local daily = getQuest(DAILY, "FinishMap") or {}
    H.Check("Reach wave 10 #1 completed by the run", reach10.Completed == true)
    H.Check(
        "Reach wave 10 #2 progressed to 1",
        ((getQuest(EVENT_NAME, "ReachWave12") or {}).ObjectiveProgress or {}).FinishMap == 1
    )
    H.Check(
        "Reach wave 20 not progressed",
        not reach20.Completed and ((reach20.ObjectiveProgress or {}).FinishMap or 0) == 0
    )
    H.Check("daily Finish a run completed", daily.Completed == true)
    stats = { Spawned = stats.Spawned, WithInfo = stats.WithInfo, Types = stats.Types, Dropping = stats.Dropping }
    return { Summary = H.Summary(), WaveAtEnd = state.WaveAtEnd, Stats = stats, Reach10 = reach10, Daily = daily }
end

-- Normal quest-reward path: claiming grants HalloweenBattlepassEXP, which PlayerClass
-- routes to the pass.
function Steps.Rewards(H: any)
    local player = H.GetPlayer()
    local before = getTotalExp()
    local candyBefore = H.GetItemAmount("CandyCorn")
    Nodes.QUEST_CLAIM:InvokeSelf(player, DAILY, "FinishMap")
    Nodes.QUEST_CLAIM:InvokeSelf(player, EVENT_NAME, "ReachWave11")
    task.wait(2)
    local after = getTotalExp()
    H.Check("daily quest claimed", (getQuest(DAILY, "FinishMap") or {}).Claimed == true)
    H.Check("wave quest claimed", (getQuest(EVENT_NAME, "ReachWave11") or {}).Claimed == true)
    H.Check("pass EXP rose by 1000 (500 + 500)", after - before >= 1000, `{before} -> {after}`)
    H.Check("no HalloweenBattlepassEXP item stacked", H.GetItemAmount(EXP_ASSET) == 0)
    H.Check(
        "Candy Corn granted (500 + 500)",
        H.GetItemAmount("CandyCorn") - candyBefore == 1000,
        `{candyBefore} -> {H.GetItemAmount("CandyCorn")}`
    )
    local collector = ((getQuest(DAILY, "ObtainAsset") or {}).ObjectiveProgress or {}).ObtainAsset
    H.Check("Candy Corn grant progressed the daily collector", (collector or 0) >= 1000, tostring(collector))
    return { Summary = H.Summary(), Before = before, After = after, Data = H.GetData({ "BattlepassData", EVENT_NAME }) }
end

function Steps.Open(H: any)
    local player = H.GetPlayer()
    local playerGui = player:WaitForChild("PlayerGui")
    local existing = playerGui:FindFirstChild(PROBE_NAME)
    if existing then
        existing:Destroy()
    end
    ServerStorage.DevTools[PROBE_NAME]:Clone().Parent = playerGui
    Nodes.CLIENT_VIEW_EVENTS:FireClient(player, EVENT_NAME)
    return { Mark = H.Mark() }
end

function Steps.End(H: any)
    assert(#Players:GetPlayers() > 0, "Ricky is not in the server")
    local player = H.GetPlayer()
    local probe = player:WaitForChild("PlayerGui"):FindFirstChild(PROBE_NAME)
    if probe then
        probe:Destroy()
    end
    state = {}
    local result = H.EndSession()
    H.Check("data restored to the snapshot", #result.Remaining == 0, table.concat(result.Remaining, ", "))
    return { Summary = H.Summary(), Restored = result.Restored, Remaining = result.Remaining }
end

return function(H: any, step: string)
    harness = H
    local callback = Steps[step]
    assert(callback, `unknown step {step}`)
    local ok, result = pcall(callback, H)
    if not ok then
        H.Check(`{step} ran without throwing: {tostring(result)}`, false)
        return H.Summary()
    end
    return result
end
