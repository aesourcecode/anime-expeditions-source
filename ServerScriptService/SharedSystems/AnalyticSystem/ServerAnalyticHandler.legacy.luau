local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")
local ServerStorage = game:GetService("ServerStorage")
local PlayersService = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Information = require(Shared.Information)
local OnboardingFunnel = require(script.Parent.OnboardingFunnel)
local FunnelSteps = OnboardingFunnel.Steps

type EconomyEventData = {
    Player: Player,
    FlowType: Enum.AnalyticsEconomyFlowType,
    AssetName: string,
    Amount: number,
    EndingBalance: number,
    TransactionType: Enum.AnalyticsEconomyTransactionType,
    EventTime: number,
    ItemSku: string?
}

const RATE_LIMIT = 20
const RATE_LIMIT_RESET_TIME = 60
const EVENT_GROUP_UP_MAX_TIME = 3

local GROUPABLE_TRANSACTION_TYPES = {
    TraitReroll = true,
    StatReroll = true,
    StatLock = true,
    EquipmentReroll = true,
    EquipmentLock = true,
    Gem = true
}

local EventQueue = {} :: {
    [Player]: { EconomyEventData? }
}

local RateLimits = {} :: {
    [Player]: {
        LastEventTime: number,
        EventCount: number
    }
}

local function getFlowType(assetName: string, amount: number): Enum.AnalyticsEconomyFlowType
    return amount > 0 and Enum.AnalyticsEconomyFlowType.Source or Enum.AnalyticsEconomyFlowType.Sink
end

local function getTransactionType(transactionType: Enum.AnalyticsEconomyTransactionType | string)
    return typeof(transactionType) == "string" and transactionType or transactionType.Name
end

local function nextEconomyEvent(player: Player)
    local playerQueue = EventQueue[player]
    if not playerQueue then
        return
    end

    local playerRateLimits = RateLimits[player]
    if not playerRateLimits then
        return
    end

    if RateLimits[player].EventCount >= RATE_LIMIT then
        return
    end

    local nextEvent: EconomyEventData = table.remove(playerQueue, 1)
    if not nextEvent or not next(nextEvent) then
        return
    end

    if not player:IsDescendantOf(PlayersService) and not next(EventQueue[player]) then
        EventQueue[player] = nil
        RateLimits[player] = nil
    end

    AnalyticsService:LogEconomyEvent(
        player,
        nextEvent.FlowType,
        nextEvent.AssetName,
        nextEvent.Amount,
        nextEvent.EndingBalance,
        nextEvent.TransactionType,
        nextEvent.ItemSku
    )
    -- warn("[Analytics]:", nextEvent)

    if RateLimits[player] then
        RateLimits[player].EventCount += 1
        RateLimits[player].LastEventTime = os.clock()
    end
end

local function canGroupEvents(eventA: EconomyEventData, eventB: EconomyEventData): boolean?
    if not GROUPABLE_TRANSACTION_TYPES[eventA.AssetName] then
        return
    end
    if eventA.FlowType ~= eventB.FlowType then
        return
    end
    if eventA.AssetName ~= eventB.AssetName then
        return
    end
    if eventA.TransactionType ~= eventB.TransactionType then
        return
    end
    if eventA.EventTime - eventB.EventTime >= EVENT_GROUP_UP_MAX_TIME then
        return
    end
    return true
end

local function queueEconomyEvent(player: Player, newEconomyEventData: EconomyEventData)
    local playerQueue = EventQueue[player]
    if not playerQueue then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    for index, economyEventData in playerQueue do
        if not canGroupEvents(economyEventData, newEconomyEventData) then
            continue
        end

        economyEventData.Amount += newEconomyEventData.Amount
        economyEventData.EndingBalance = playerClass:GetAssetAmount(newEconomyEventData.AssetName)
        nextEconomyEvent(player)
        return
    end

    table.insert(EventQueue[player], newEconomyEventData)
    nextEconomyEvent(player)
end

local function logEconomyEvent(
    player: Player,
    assetName: string,
    amount: number,
    transactionType: Enum.AnalyticsEconomyTransactionType | string,
    itemSku: string?
)
    if RunService:IsStudio() then
        return
    end
    if not table.find(Information.AllowedEconomyItems, assetName) then
        return
    end
    if transactionType == "Command" then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local assetInfo = Information:GetAsset(assetName)
    if not assetInfo then
        return
    end

    local flowType = getFlowType(assetName, amount)
    local transactionType = getTransactionType(transactionType)
    local endingBalance = playerClass:GetAssetAmount(assetName)

    queueEconomyEvent(player, {
        Player = player,
        FlowType = flowType,
        AssetName = assetName,
        Amount = math.abs(amount),
        EndingBalance = endingBalance,
        TransactionType = transactionType,
        ItemSku = itemSku,
        EventTime = os.clock()
    })
end

-- Players whose client closed the join screen before their PlayerClass existed (possible
-- on match-arrival servers). Flushed once the class loads.
local pendingLoadingComplete: { [Player]: boolean } = {}

local function onPlayerClassLoaded(player: Player, playerClass: PlayerClasses.Class)
    if not EventQueue[player] then
        EventQueue[player] = {}
    end

    if not RateLimits[player] then
        RateLimits[player] = {
            LastEventTime = 0,
            EventCount = 0
        }
    end

    if pendingLoadingComplete[player] then
        pendingLoadingComplete[player] = nil
        Nodes.LOG_ONBOARDING_EVENT:FireSelf(player, FunnelSteps.LOADING_COMPLETE)
    end
end
local function processQueue()
    for player in EventQueue do
        local playerRateLimit = RateLimits[player]
        if not playerRateLimit then
            continue
        end

        if os.clock() - playerRateLimit.LastEventTime >= RATE_LIMIT_RESET_TIME then
            RateLimits[player].EventCount = 0
        end

        for i = 1, RATE_LIMIT - RateLimits[player].EventCount do
            nextEconomyEvent(player)
        end
    end
end

task.spawn(function()
    while task.wait(10) do
        processQueue()
    end
end)

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(onPlayerClassLoaded)
Nodes.LOG_ECONOMY_EVENT:Connect(logEconomyEvent)

local function isPlayerFunnelEventLogged(player: Player, eventType: string, eventName: string): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    local funnelLog = playerClass:Get({ "FunnelEventLog" }) or {}
    return funnelLog[eventType] and funnelLog[eventType][eventName] == true
end

local function saveFunnelEventLog(player: Player, eventType: string, eventName: string): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    playerClass:ReconcileSet({ "FunnelEventLog", eventType, eventName }, true)
    return true
end

Nodes.IS_PLAYER_FUNNEL_LOGGED:IgnoreClient()
Nodes.IS_PLAYER_FUNNEL_LOGGED:Connect(isPlayerFunnelEventLogged)

-- Onboarding Events Step numbers come from OnboardingFunnel (step = position in its ORDER
-- list). Call with (player, stepName, customFields?). The legacy (player, step, stepName,
-- customFields?) shape is still accepted for callers outside this repo (step 1).
local function logOnBoardingEvent(player: Player, stepNameOrStep: string | number, ...): boolean?
    local stepName: string
    local customFields: {}?

    if typeof(stepNameOrStep) == "number" then
        -- Legacy shape: (player, step, stepName, customFields)
        local legacyStep = stepNameOrStep
        stepName, customFields = ...
        assert(typeof(stepName) == "string", `Step Name must be a string!`)
        local registered = OnboardingFunnel.GetStepNumber(stepName)
        if registered and registered ~= legacyStep then
            warn(
                `Onboarding step "{stepName}" was fired as {legacyStep} but OnboardingFunnel defines it as {registered}; using {registered}`
            )
        end
    else
        stepName = stepNameOrStep
        customFields = ...
    end

    assert(typeof(stepName) == "string", `Step Name must be a string!`)
    local step = OnboardingFunnel.GetStepNumber(stepName)
    assert(step, `Onboarding step "{stepName}" is not registered in OnboardingFunnel`)

    if isPlayerFunnelEventLogged(player, "Onboarding", stepName) then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    local lastLogout = playerClass:Get({ "LastLogout" })
    local firstStep = playerClass:Get({ "FunnelEventLog", "Onboarding", FunnelSteps.JOINED_GAME })

    -- Do not track onboarding, if they joined the game before, and have not started the
    -- first step.
    if lastLogout and not firstStep then
        return
    end

    AnalyticsService:LogOnboardingFunnelStepEvent(player, step, stepName, customFields)
    saveFunnelEventLog(player, "Onboarding", stepName)
    return true
end
Nodes.LOG_ONBOARDING_EVENT:IgnoreClient()
Nodes.LOG_ONBOARDING_EVENT:Connect(logOnBoardingEvent)

Nodes.BANNER_SUMMONED:Connect(function(bannerId, player, summonCount)
    logOnBoardingEvent(player, FunnelSteps.SUMMONED_FIRST_UNIT)
end)

-- "Loading Complete": the client reports when the join screen has actually hidden.
-- Client-reachable on purpose (no IgnoreClient). Once per server session here; across
-- sessions the FunnelEventLog dedupe in logOnBoardingEvent applies.
local joinScreenReported: { [Player]: boolean } = {}

local function onJoinScreenClosed(player: Player)
    if joinScreenReported[player] then
        return
    end
    joinScreenReported[player] = true

    if PlayerClasses[player] then
        logOnBoardingEvent(player, FunnelSteps.LOADING_COMPLETE)
    else
        pendingLoadingComplete[player] = true
    end
end
Nodes.JOIN_SCREEN_CLOSED:Connect(onJoinScreenClosed)

PlayersService.PlayerRemoving:Connect(function(player: Player)
    joinScreenReported[player] = nil
    pendingLoadingComplete[player] = nil
end)

-- Progression Events
local function logProgressionEvent(
    player: Player,
    progressionPathName: string,
    progressionType: Enum.AnalyticsProgressionType,
    level: number,
    levelName: string,
    customFields: {}?
): boolean
    assert(typeof(progressionPathName) == "string", `Progression Path Name must be a string!`)
    assert(
        progressionType.EnumType == Enum.AnalyticsProgressionType,
        `EnumType must be an Enum.AnalyticsProgressionType!`
    )
    assert(typeof(level) == "number", `Level must be a number!`)
    assert(typeof(levelName) == "string", `Level Name must be a string!`)

    if isPlayerFunnelEventLogged(player, "Progression", levelName) then
        return
    end

    AnalyticsService:LogProgressionEvent(player, progressionPathName, progressionType, level, levelName, customFields)
    saveFunnelEventLog(player, "Progression", levelName)
    return true
end
Nodes.LOG_PROGRESSION_EVENT:IgnoreClient()
Nodes.LOG_PROGRESSION_EVENT:Connect(logProgressionEvent)

-- Custom Events
local function logCustomEvent(player: Player, eventName: string, value: number?, customFields: {}?)
    if RunService:IsStudio() then
        return
    end
    AnalyticsService:LogCustomEvent(player, eventName, value or 1, customFields)
end
Nodes.LOG_CUSTOM_EVENT:IgnoreClient()
Nodes.LOG_CUSTOM_EVENT:Connect(logCustomEvent)
