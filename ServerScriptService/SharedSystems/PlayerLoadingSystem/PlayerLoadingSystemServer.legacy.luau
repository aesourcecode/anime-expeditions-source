local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function loadCharacter(player: Player)
    local success, result

    while not success do
        success, result = pcall(function()
            return player:LoadCharacterAsync()
        end)
        task.wait()
    end

    local character = player.Character
    local humanoid = character:FindFirstChildOfClass("Humanoid")

    local forceField = character:FindFirstChildOfClass("ForceField")

    if forceField then
        forceField:Destroy()
    end

    character:SetAttribute("Loaded", true)
    humanoid.Died:Once(function()
        loadCharacter(player)
    end)
end

local function onPlayerAdded(player: Player, playerClass: PlayerClasses.Class)
    local joinData = player:GetJoinData()
    local teleportData = joinData and joinData.TeleportData
    local isAFKJoin = teleportData and (teleportData.AFK or teleportData.QueueData)
    local isFriendJoining = teleportData and teleportData.JoinedFriend

    if isAFKJoin or not playerClass:HasGameAccess() or isFriendJoining then
        local loadingBox = game.Workspace:WaitForChild("LoadingBox")
        local baseSpawnLocation = loadingBox:WaitForChild("SpawnLocation")
        player.RespawnLocation = baseSpawnLocation
        loadCharacter(player)

        -- BE GOOOOOOOOOOOOOOOOOOOOOOOOOOOOOONE
        if game.Workspace:FindFirstChild("Lobby") then
            game.Workspace:FindFirstChild("Lobby"):Destroy()
        end
    else
        local lobby = game.Workspace:WaitForChild("Lobby", 999)
        local spawnLocation = lobby:WaitForChild("SpawnLocation")
        player.RespawnLocation = spawnLocation
        loadCharacter(player)
        player:SetAttribute("CloseJoinScreen", true)
    end

    if isAFKJoin or not playerClass:HasGameAccess() then
        task.defer(function()
            task.wait(2)
            if not isAFKJoin then
                Nodes.REQUEST_AFK:FireSelf(player)
            end
        end)
    end

    Nodes.LOADING_FINISHED:FireSelf(player)
end

local handledPlayers = {} -- [Player] = true

local function handlePlayerClass(player: Player, playerClass: PlayerClasses.Class)
    if handledPlayers[player] then
        return
    end
    handledPlayers[player] = true
    onPlayerAdded(player, playerClass)
end

Nodes.PLAYER_CLASS_LOADED:Connect(handlePlayerClass)

for player, playerClass in PlayerClasses do
    task.spawn(handlePlayerClass, player, playerClass)
end

Players.PlayerRemoving:Connect(function(player: Player)
    handledPlayers[player] = nil
end)
