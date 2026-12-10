local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Information = require(Shared:WaitForChild("Information"))
local Utils = require(Shared:WaitForChild("Utils"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local PlayerFolder = Instance.new("Folder")
PlayerFolder.Name = "Players"
PlayerFolder.Parent = workspace

PhysicsService:RegisterCollisionGroup("UnitModels")
PhysicsService:CollisionGroupSetCollidable("UnitModels", "Default", false)

local UnitAssetsActive = {}
local PlayerUnitFollowers = {}

-- // basic character / player functionality

local function addUnitsToPlayer(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local curr = (PlayerUnitFollowers[player] or 0) + 1
    PlayerUnitFollowers[player] = curr

    Information:WaitForSync()

    if PlayerUnitFollowers[player] ~= curr then
        return
    end

    Nodes.REMOVE_ALL_UNITS_FOR_PLAYER:FireAllClients(player)

    local hotbarData = playerClass:GetHotbarData()
    local slotKeys = {}
    for slotKey in hotbarData do
        table.insert(slotKeys, slotKey)
    end
    table.sort(slotKeys, function(a, b)
        return tonumber(a) < tonumber(b)
    end)

    for _, slotKey in slotKeys do
        if not playerClass:ShouldShowUnitFollower(slotKey) then
            continue
        end

        local equippedId = hotbarData[slotKey]
        local unitData = playerClass:GetUnitData(equippedId)
        if not unitData then
            continue
        end

        Nodes.UNIT_ADD_TO_PLAYER:FireAllClients(player, equippedId, {
            UnitData = unitData,
            SkinData = playerClass:GetUnitEquippedSkinData(equippedId),
            AccessoryData = playerClass:GetUnitEquippedAccessoryData(equippedId),
            HotbarSlot = slotKey
        })
    end
end

local function onPlayerClassLoaded(player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local function onCharacterAdded(character)
        RunService.Stepped:Wait()
        local root = character:WaitForChild("HumanoidRootPart")
        local humanoid: Humanoid = character:WaitForChild("Humanoid")

        character.Parent = PlayerFolder
        character.PrimaryPart = root
        Utils:SetCollisionGroup(character, "Player")
        character.Head.CanCollide = false

        -- addUnitsToPlayer(player)
        task.delay(1, addUnitsToPlayer, player)
    end
    local function onCharacterRemoving(character)
        Nodes.REMOVE_ALL_UNITS_FOR_PLAYER:FireAllClients(player)
    end
    player.CharacterAdded:Connect(onCharacterAdded)
    player.CharacterRemoving:Connect(onCharacterRemoving)
    if player.Character then
        task.spawn(function()
            onCharacterAdded(player.Character)
        end)
    end
end

local function loadCharacter(player: Player)
    local success, character = pcall(function()
        return player:LoadCharacterAsync()
    end)

    if not success then
        warn(character)
        return
    end

    return character
end

local function onPlayerAdded(player: Player)
    local spawnPosition = Vector3.zero
    player:RequestStreamAroundAsync(spawnPosition)
end

local handledClassLoads = {} -- [Player] = true

local function onPlayerRemoved(player)
    PlayerUnitFollowers[player] = nil
    handledClassLoads[player] = nil
    Nodes.REMOVE_ALL_UNITS_FOR_PLAYER:FireAllClients(player)
end

-- Dedupe between the event and the startup sweep: without it a player whose class loads
-- after the sweep already ran for them gets onPlayerClassLoaded twice, connecting
-- duplicate CharacterAdded handlers (double unit spawns per respawn). Only mark handled
-- once the class actually exists, so the sweep doesn't block the later event for players
-- still loading.
local function onPlayerClassLoadedOnce(player)
    if handledClassLoads[player] then
        return
    end
    if not PlayerClasses[player] then
        return
    end
    handledClassLoads[player] = true
    onPlayerClassLoaded(player)
end

Nodes.PLAYER_CLASS_LOADED:Connect(onPlayerClassLoadedOnce)
for _, player in Players:GetPlayers() do
    task.spawn(onPlayerClassLoadedOnce, player)
end

Players.PlayerRemoving:Connect(onPlayerRemoved)
Players.PlayerAdded:Connect(onPlayerAdded)

Nodes.GAME_PLAYER_ADDED:IgnoreClient()
Nodes.GAME_PLAYER_ADDED:Connect(function(player: Player)
    PlayerUnitFollowers[player] = (PlayerUnitFollowers[player] or 0) + 1
    Nodes.REMOVE_ALL_UNITS_FOR_PLAYER:FireAllClients(player)
end)

Nodes.GAME_PLAYER_REMOVED:Connect(function(player: Player)
    if player.Character then
        addUnitsToPlayer(player)
    end
end)

Nodes.REFRESH_UNIT_FOLLOWERS:IgnoreClient()
Nodes.REFRESH_UNIT_FOLLOWERS:Connect(function(player: Player)
    if player.Character then
        Nodes.REMOVE_ALL_UNITS_FOR_PLAYER:FireAllClients(player)
        task.wait(0.1)
        if not player or not player.Parent or not player.Character or not player.Character.Parent then
            return
        end
        addUnitsToPlayer(player)
    end
end)

-- Add/Set exp
local function AddExp(player: Player, amount: number)
    local playerClass = PlayerClasses[player]
    playerClass:AddPlayerExp(amount)
end

local function SetExp(player: Player, amount: number)
    local playerClass = PlayerClasses[player]
    playerClass:SetPlayerExp(amount)
end

Nodes.PLAYER_ADD_EXP:IgnoreClient()
Nodes.PLAYER_ADD_EXP:Connect(AddExp)

Nodes.PLAYER_SET_EXP:IgnoreClient()
Nodes.PLAYER_SET_EXP:Connect(SetExp)
