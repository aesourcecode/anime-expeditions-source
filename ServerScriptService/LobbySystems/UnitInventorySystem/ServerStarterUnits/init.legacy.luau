local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerService = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local newPlayerEvent = Nodes.WAIT_FOR_EVENT:InvokeSelf("NewPlayerEvent")

const STARTER_UNIT_LIST = { "Luffy", "Goku", "Sasuke" }
const STARTER_REWARDS = Information.StarterRewards

local startingTutorial = {}

-- New players skip the starter pick and go straight into the tutorial match with a loaned
-- team.
local function startTutorialMatch(player: Player)
    if startingTutorial[player] then
        return
    end
    startingTutorial[player] = true

    local match = TutorialSteps.Match
    Nodes.START_GAME:InvokeSelf({
        QueueData = {
            Gamemode = match.Gamemode,
            MapName = match.MapName,
            ActName = match.ActName,
            Difficulty = match.Difficulty
        },
        Players = { player },
        Leader = player,
        Teleport = true
    })
    -- Only guards against duplicate starts; a later join (or a failed teleport) may start
    -- it again.
    startingTutorial[player] = nil
end

local function onPlayerAdded(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass:Get({ "NewPlayer" }) or not playerClass:HasGameAccess() then
        return
    end
    if playerClass:IsInGamePlace() then
        return
    end

    if TutorialSteps.IsMatchPending(Nodes.GET_TUTORIAL:InvokeSelf(player)) then
        startTutorialMatch(player)
        return
    end
    Nodes.PROMPT_CHOOSE_STARTER_UNIT:FireClient(player, STARTER_UNIT_LIST)
end

local function chooseStarterUnit(player: Player, unitName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass:Get({ "NewPlayer" }) then
        return
    end
    if not unitName or not table.find(STARTER_UNIT_LIST, unitName) then
        return
    end

    -- OG reward
    if Information.Update == 0 then
        table.insert(STARTER_REWARDS, { Asset = "OGTitle" })
    end

    local unitId, unitData = playerClass:AddUnit(unitName)
    playerClass:EquipUnit(unitId)
    playerClass:Set({ "NewPlayer" }, false)
    playerClass:AddRewardEntries(STARTER_REWARDS, nil, false)
    Nodes.STARTER_UNIT_CHOSEN:FireClient(player, unitData)
    Nodes.STARTER_UNIT_CHOSEN:FireSelf(player)

    -- Navigation to NewPlayerEvent
    local eventNpc = newPlayerEvent.NPC
    if eventNpc then
        eventNpc:NavigatePlayer(player)
    else
        warn(`Unable to find NewPlayerEvent NPC!`)
    end

    return true
end

-- Client Nodes
Nodes.PLAYER_REPLICA_RECEIVED:Connect(onPlayerAdded)
PlayerService.PlayerRemoving:Connect(function(player: Player)
    startingTutorial[player] = nil
end)
Nodes.CHOOSE_STARTER_UNIT:Connect(chooseStarterUnit)
