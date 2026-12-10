local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

const STEPS = TutorialSteps.Steps
const LOBBY = TutorialSteps.Lobby
const POLL_INTERVAL = 0.25
const REMIND_INTERVAL = 20
const CAPTION_LIFETIME = 8
const CLIENT_READY_TIMEOUT = 20
const CHARACTER_TIMEOUT = 15
const REOPEN_TEXT = {
    Summon = "You closed the Summon menu. Press the glowing Summon button to bring it back!",
    UnitInventory = "You closed your units. Press the glowing Units button to bring them back!",
    ItemInventory = "You closed your items. Press the glowing Items button to bring them back!"
}

-- Phase 2 of the tutorial: summon room, first team, unit inventory and feeding. Runs in
-- the lobby from the saved step, so a rejoin resumes where the player left off.
local watching: { [Player]: boolean } = {}
local summonCounts: { [Player]: number } = {}
-- False from the guided summon until the player closes its results.
local resultsClosed: { [Player]: boolean } = {}
local awaitingAck: { [Player]: string } = {}
local receivedAck: { [Player]: boolean } = {}
local actionLines: { [Player]: boolean } = {}
local clientReady: { [Player]: boolean } = {}
-- True while the player has closed the menu the current step needs.
local menuClosed: { [Player]: boolean } = {}

local function getTutorial(playerClass: any): { Status: string, Step: number, [string]: any }?
    return playerClass:Get({ "Tutorial" })
end

local function getStep(playerClass: any): number
    local tutorial = getTutorial(playerClass)
    return if tutorial then tutorial.Step else 0
end

local function isLobbyPending(playerClass: any): boolean
    local tutorial = getTutorial(playerClass)
    return tutorial ~= nil
        and tutorial.Status == "Active"
        and tutorial.Step >= STEPS.MatchWon
        and tutorial.Step < STEPS.Quests
end

local function isRunning(player: Player, playerClass: any): boolean
    return player.Parent ~= nil and PlayerClasses[player] == playerClass and isLobbyPending(playerClass)
end

-- A unit says the line in the corner dialogue: the tutorial unit unless another speaker
-- is given. Action lines stay up until the stage that sent them ends. Stacked lines sit
-- above the unit, clear of an open menu.
local function caption(
    playerClass: any,
    text: string,
    mode: ("Timed" | "Action")?,
    unit: string?,
    placement: "Stacked"?
)
    actionLines[playerClass.Player] = mode == "Action"
    playerClass:SendDialogue({
        Unit = unit or TutorialSteps.Match.Unit,
        Text = text,
        Mode = mode or "Timed",
        Lifetime = CAPTION_LIFETIME,
        Placement = placement
    })
end

local function clearActionLine(playerClass: any)
    if actionLines[playerClass.Player] then
        actionLines[playerClass.Player] = nil
        playerClass:ClearDialogue()
    end
end

local function sendState(player: Player, state: { [string]: any })
    Nodes.TUTORIAL_LOBBY_STATE:FireClient(player, state)
end

local function advance(player: Player, step: number)
    Nodes.ADVANCE_TUTORIAL:FireSelf(player, step)
end

local function waitUntil(
    player: Player,
    playerClass: any,
    condition: () -> boolean,
    timeout: number?,
    remind: (() -> ())?,
    onPoll: (() -> ())?
): boolean
    local started = os.clock()
    local lastReminder = started
    while isRunning(player, playerClass) do
        if condition() then
            return true
        end
        if onPoll then
            onPoll()
        end
        local now = os.clock()
        if timeout and now - started >= timeout then
            return false
        end
        if remind and now - lastReminder >= REMIND_INTERVAL then
            lastReminder = now
            remind()
        end
        task.wait(POLL_INTERVAL)
    end
    return false
end

-- Highest rarity first, then base damage. Farm units are taught separately.
local function getBestUnit(playerClass: any): string?
    local bestId, bestRank, bestDamage = nil, -1, -1
    for unitId, unitData in playerClass:Get({ "UnitData" }) or {} do
        local asset = unitData.Asset
        local info = asset and Information:GetAsset(asset)
        -- Units missing sheet info can't be judged, so they're skipped rather than
        -- erroring.
        local hasStats, stats = pcall(UnitUtils.GetUpgradeStats, UnitUtils, asset, 0)
        if not info or not hasStats or not stats or stats.HitboxType == "Farm" or (stats.Farm or 0) > 0 then
            continue
        end
        local rank = table.find(Information.OrderedRarities, info.Rarity) or 0
        local damage = stats.Damage or 0
        if rank > bestRank or (rank == bestRank and damage > bestDamage) then
            bestId, bestRank, bestDamage = unitId, rank, damage
        end
    end
    return bestId
end

local function getFoodItem(): (string?, number)
    local bestName, bestExp = nil, math.huge
    for itemName in Information.Items do
        local info = Information:GetAsset(itemName) or {}
        local exp = info.EXP or 0
        if info.SubType == "Food" and exp > 0 and exp < bestExp then
            bestName, bestExp = itemName, exp
        end
    end
    return bestName, bestExp
end

local function hasFood(playerClass: any): boolean
    for itemName, itemData in playerClass:Get({ "ItemData" }) or {} do
        local info = Information:GetAsset(itemName) or {}
        if info.SubType == "Food" and (info.EXP or 0) > 0 and (itemData.Amount or 0) > 0 then
            return true
        end
    end
    return false
end

-- Waits on a step that happens in a menu. If the player closes that menu, the line points
-- them back to the glowing button; the client restores the step when it reopens.
local function waitInMenu(
    player: Player,
    playerClass: any,
    text: string,
    guidance: { [string]: any },
    condition: () -> boolean,
    placement: "Stacked"?
): boolean
    menuClosed[player] = false
    sendState(player, { Guidance = guidance })

    local function say()
        caption(playerClass, if menuClosed[player] then REOPEN_TEXT[guidance.Menu] else text, "Action", nil, placement)
    end
    say()
    local wasClosed = false
    local done = waitUntil(player, playerClass, condition, nil, say, function()
        if (menuClosed[player] == true) ~= wasClosed then
            wasClosed = not wasClosed
            say()
        end
    end)

    menuClosed[player] = nil
    if player.Parent then
        sendState(player, {})
    end
    return done
end

local function arrive(player: Player, playerClass: any): boolean
    Nodes.TELEPORT_TO_AREA:FireSelf(player, LOBBY.Area)
    task.wait(1.5)
    sendState(player, { Step = STEPS.SummonRoom, Pan = true })
    caption(playerClass, "Welcome to the Summon Room! Time to build your first team.")
    task.wait(4)
    return true
end

local function summon(player: Player, playerClass: any): boolean
    -- Rejoining after the summon but before its results closed.
    if playerClass:Get({ "Tutorial", "Summoned" }) == true then
        return true
    end

    local gems = playerClass:GetAssetAmount("Gem") or 0
    if gems < LOBBY.SummonGems and playerClass:Get({ "Tutorial", "GemsToppedUp" }) ~= true then
        playerClass:Set({ "Tutorial", "GemsToppedUp" }, true)
        playerClass:AddRewardEntries({ { Asset = "Gem", Amount = LOBBY.SummonGems - gems } }, nil, false)
    end
    -- The one top-up is spent, so waiting on this step could never finish.
    if (playerClass:GetAssetAmount("Gem") or 0) < LOBBY.SummonCost then
        return true
    end

    summonCounts[player] = 0
    local text = `Summon {LOBBY.SummonCount} units at once with your Gems! Press the highlighted button.`
    local done = waitInMenu(player, playerClass, text, {
        Menu = "Summon",
        Navigation = "SummonBanner",
        Arguments = { LOBBY.Banner }
    }, function()
        return (summonCounts[player] or 0) >= LOBBY.SummonCount
    end)
    summonCounts[player] = nil
    clearActionLine(playerClass)
    if done then
        -- The next step waits until every summoned unit has been clicked through.
        waitUntil(player, playerClass, function()
            return resultsClosed[player] ~= false
        end)
    end
    resultsClosed[player] = nil
    return done
end

local function equipBest(player: Player, playerClass: any): boolean
    local unitId = getBestUnit(playerClass)
    if not unitId then
        return false
    end
    if playerClass:FindHotbarIndex(unitId) then
        return true
    end

    local text = "This is your strongest unit. Press Equip to add it to your team!"
    return waitInMenu(player, playerClass, text, { Menu = "UnitInventory", SelectUnit = unitId }, function()
        return playerClass:FindHotbarIndex(unitId) ~= nil
    end, "Stacked")
end

local function giveFarm(player: Player, playerClass: any): boolean
    local unitId = playerClass:Get({ "Tutorial", "FarmUnitId" })
    if playerClass:Get({ "Tutorial", "FarmGiven" }) ~= true then
        playerClass:Set({ "Tutorial", "FarmGiven" }, true)
        local unitIds = playerClass:AddRewardEntries({ { Asset = LOBBY.FarmUnit, Amount = 1 } }, nil, true)
        unitId = unitIds and unitIds[1]
        playerClass:Set({ "Tutorial", "FarmUnitId" }, unitId)
    end
    if not unitId or not playerClass:GetUnitData(unitId) then
        return false
    end
    if not playerClass:FindHotbarIndex(unitId) then
        playerClass:EquipUnit(unitId)
    end
    caption(
        playerClass,
        "I'm a farm unit! Place me early in a match and I'll earn you extra yen.",
        "Timed",
        LOBBY.FarmUnit
    )
    task.wait(5)
    return playerClass:FindHotbarIndex(unitId) ~= nil
end

local function tour(player: Player, playerClass: any): boolean
    local completed = true
    for _, stop in TutorialSteps.InventoryTour do
        caption(playerClass, stop.Text, if stop.Ack then "Action" else "Timed", nil, "Stacked")
        if stop.Ack then
            awaitingAck[player] = stop.Ack
            receivedAck[player] = false
            sendState(player, {
                AwaitAck = stop.Ack,
                Guidance = if stop.Ack == "UnitsOpened" then { Menu = "UnitInventory" } else nil
            })
            if
                not waitUntil(player, playerClass, function()
                    return receivedAck[player] == true
                end)
            then
                completed = false
            end
            awaitingAck[player] = nil
        else
            task.wait(stop.Dwell or 4)
        end
        if not isRunning(player, playerClass) then
            return false
        end
    end
    return completed
end

local function getUnitProgress(playerClass: any): { [string]: { EXP: number, Level: number } }
    local progress = {}
    for unitId, unitData in playerClass:Get({ "UnitData" }) or {} do
        progress[unitId] = { EXP = unitData.EXP or 0, Level = unitData.Level or 1 }
    end
    return progress
end

local function hasFedAnyUnit(playerClass: any, startProgress: { [string]: { EXP: number, Level: number } }): boolean
    for unitId, unitData in playerClass:Get({ "UnitData" }) or {} do
        local start = startProgress[unitId]
        if start and ((unitData.EXP or 0) > start.EXP or (unitData.Level or 1) > start.Level) then
            return true
        end
    end
    return false
end

local function feed(player: Player, playerClass: any): boolean
    if not hasFood(playerClass) and playerClass:Get({ "Tutorial", "FoodGiven" }) ~= true then
        local itemName, exp = getFoodItem()
        if itemName then
            playerClass:Set({ "Tutorial", "FoodGiven" }, true)
            local amount = math.clamp(math.ceil(LOBBY.FeedExp / exp), 1, 20)
            playerClass:AddRewardEntries({ { Asset = itemName, Amount = amount } }, nil, true)
        end
    end

    local startProgress = getUnitProgress(playerClass)
    local text = "Level up a unit with EXP items! Press Feed Item, then pick any unit you like."
    -- With no food left, the step could never finish.
    return waitInMenu(player, playerClass, text, { Menu = "ItemInventory", Navigation = "FeedUnit" }, function()
        return hasFedAnyUnit(playerClass, startProgress) or not hasFood(playerClass)
    end, "Stacked")
end

const STAGES = {
    { Step = STEPS.SummonRoom, Run = arrive },
    { Step = STEPS.Summoned, Run = summon },
    { Step = STEPS.EquippedBest, Run = equipBest },
    { Step = STEPS.FarmGiven, Run = giveFarm },
    { Step = STEPS.InventoryTour, Run = tour },
    { Step = STEPS.Fed, Run = feed }
}

local function run(player: Player, playerClass: any)
    waitUntil(player, playerClass, function()
        return clientReady[player] == true
    end, CLIENT_READY_TIMEOUT)

    -- A rejoin past the arrival stage skips its teleport, so the player has to be put
    -- back in the room.
    if getStep(playerClass) >= STEPS.SummonRoom then
        waitUntil(player, playerClass, function()
            return player.Character ~= nil
        end, CHARACTER_TIMEOUT)
        Nodes.TELEPORT_TO_AREA:FireSelf(player, LOBBY.Area)
        task.wait(1.5)
    end

    for _, stage in STAGES do
        if getStep(playerClass) >= stage.Step then
            continue
        end
        local completed = stage.Run(player, playerClass)
        clearActionLine(playerClass)
        if not isRunning(player, playerClass) then
            return
        end
        if completed then
            advance(player, stage.Step)
        end
    end
    sendState(player, { Step = STEPS.Quests })
    caption(playerClass, "Your team is ready! Follow your pinned quests to keep going.")
    advance(player, STEPS.Quests)
end

-- Waits out the tutorial match (it runs on this server in Studio), then runs the lobby
-- steps once.
local function watch(player: Player)
    local playerClass = PlayerClasses[player]
    if watching[player] or not playerClass or playerClass:IsInGamePlace() then
        return
    end
    watching[player] = true
    task.spawn(function()
        while player.Parent and PlayerClasses[player] == playerClass do
            if isLobbyPending(playerClass) and not playerClass:IsInGame() then
                local success, message = xpcall(run, debug.traceback, player, playerClass)
                if not success then
                    warn(`[TutorialLobby] {message}`)
                end
                break
            end
            if not isLobbyPending(playerClass) and not TutorialSteps.IsMatchPending(getTutorial(playerClass)) then
                break
            end
            task.wait(1)
        end
        watching[player] = nil
    end)
end

Nodes.TUTORIAL_LOBBY_STATE:IgnoreClient()

Nodes.BANNER_SUMMONED:Connect(function(bannerId: string, player: Player, summonCount: number)
    if summonCounts[player] and bannerId == LOBBY.Banner and type(summonCount) == "number" then
        summonCounts[player] = math.max(summonCounts[player], summonCount)
        -- The results prompt opens just before this fires.
        if summonCounts[player] >= LOBBY.SummonCount then
            resultsClosed[player] = false
            local playerClass = PlayerClasses[player]
            if playerClass then
                playerClass:Set({ "Tutorial", "Summoned" }, true)
            end
        end
    end
end)

-- Only the summoning player's own prompt close counts, and it grants nothing.
Nodes.PROMPT_CLOSED:Connect(function(player: Player)
    if resultsClosed[player] == false then
        resultsClosed[player] = true
    end
end)

-- UI-only stops report here. Only the ack the current stop waits for counts, and it
-- grants nothing.
Nodes.TUTORIAL_ACKNOWLEDGE:Connect(function(player: Player, ack: unknown)
    if ack == "LobbyReady" then
        clientReady[player] = true
    elseif ack == "MenuClosed" or ack == "MenuOpened" then
        if menuClosed[player] ~= nil then
            menuClosed[player] = ack == "MenuClosed"
        end
    elseif typeof(ack) == "string" and awaitingAck[player] == ack then
        receivedAck[player] = true
    end
end)

Nodes.PLAYER_REPLICA_RECEIVED:Connect(watch)
Players.PlayerRemoving:Connect(function(player: Player)
    summonCounts[player] = nil
    resultsClosed[player] = nil
    awaitingAck[player] = nil
    receivedAck[player] = nil
    actionLines[player] = nil
    clientReady[player] = nil
    menuClosed[player] = nil
end)
