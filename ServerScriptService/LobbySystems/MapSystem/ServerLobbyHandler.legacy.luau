local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local persistentInstances = {}
local lobbyPlayers = {}

local function loadPersistentInstances()
    local models = workspace:WaitForChild("Lobby", 999):QueryDescendants("Model")

    for _, model: Model in models do
        if model.ModelStreamingMode == Enum.ModelStreamingMode.PersistentPerPlayer then
            persistentInstances[model] = true
        end
    end
end

local function addLobbyPlayer(player: Player)
    if lobbyPlayers[player] then
        return
    end
    lobbyPlayers[player] = true

    for instance: Model in persistentInstances do
        if not instance or not instance.Parent then
            continue
        end
        if not instance:IsA("Model") then
            continue
        end
        instance:AddPersistentPlayer(player)
    end
end

local function removeLobbyPlayer(player: Player)
    if not lobbyPlayers[player] then
        return
    end
    lobbyPlayers[player] = nil

    for instance: Model in persistentInstances do
        if not instance or not instance.Parent then
            continue
        end
        if not instance:IsA("Model") then
            continue
        end
        instance:RemovePersistentPlayer(player)
    end
end

local function addPersistentModel(instance: Instance)
    if not instance:IsA("Model") then
        instance = instance:FindFirstAncestorWhichIsA("Model")
    end
    if instance and not persistentInstances[instance] then
        persistentInstances[instance] = true

        for player in lobbyPlayers do
            instance:AddPersistentPlayer(player)
        end
    end
end

local function removePersistentModel(instance: Instance)
    if not instance:IsA("Model") then
        instance = instance:FindFirstAncestorWhichIsA("Model")
    end
    if instance then
        persistentInstances[instance] = nil
    end
end

loadPersistentInstances()

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass: PlayerClasses.Class)
    if playerClass:IsInGame() then
        removeLobbyPlayer(player)
    else
        addLobbyPlayer(player)
    end

    playerClass.GameJoined:Connect(function()
        removeLobbyPlayer(player)
    end)

    playerClass.GameLeft:Connect(function()
        addLobbyPlayer(player)
    end)

    playerClass.Maid:GiveTask(function()
        lobbyPlayers[player] = nil
    end)
end)
