local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local STORED_PROPERTIES = {
    BasePart = "Transparency",
    MeshPart = "Transparency",
    Part = "Transparency",
    Decal = "Transparency",
    Texture = "Transparency",
    ParticleEmitter = "Enabled",
    Beam = "Enabled",
    Trail = "Enabled"
}

local GHOST_VALUES = {
    Transparency = { Value = 0.825, AtLeast = 1 },
    Enabled = { Value = false }
}

local Spectators = {}

local function handleInstance(instance: any, ghost: boolean, spectatorInfo: {})
    local storedValue = spectatorInfo.Properties[instance]
    local property = STORED_PROPERTIES[instance.ClassName]
    local ghostProperty = GHOST_VALUES[property]

    if property and ghostProperty then
        local current = instance[property]
        if ghostProperty.AtLeast and current >= ghostProperty.AtLeast then
            return
        end
        instance[property] = if ghost then ghostProperty.Value else (storedValue and storedValue[property] or current)
    end
end

local function storeInstanceProperties(instance: any, spectatorInfo: {})
    spectatorInfo.Properties[instance] = {}

    local property = STORED_PROPERTIES[instance.ClassName]
    if property then
        spectatorInfo.Properties[instance][property] = instance[property]
    end
end

local function ghostCharacter(character: Model, spectatorInfo: {})
    local humanoid = character and character:WaitForChild("Humanoid", 1)
    if not humanoid or not character or not character.Parent then
        return
    end

    character:AddTag("Uninteractable")

    for _, instance in character:GetDescendants() do
        if not spectatorInfo.Properties[instance] then
            storeInstanceProperties(instance, spectatorInfo)
        end
        handleInstance(instance, true, spectatorInfo)
    end

    spectatorInfo.Maid.InstanceAdded = character.DescendantAdded:Connect(function(instance)
        if not spectatorInfo.Properties[instance] then
            storeInstanceProperties(instance, spectatorInfo)
        end
        handleInstance(instance, true, spectatorInfo)
    end)
end

local function unghostCharacter(character: Model, spectatorInfo: {})
    if not character or not character.Parent then
        return
    end

    character:RemoveTag("Uninteractable")

    for _, instance in character:GetDescendants() do
        handleInstance(instance, false, spectatorInfo)
    end
end

local function addSpectator(playerId: string)
    local player = Players:GetPlayerByUserId(playerId)
    if not player or Spectators[playerId] then
        return
    end

    local maid = Maid.new()
    Spectators[playerId] = {
        Properties = {},
        Maid = maid
    }
    maid:GiveTask(function()
        unghostCharacter(player and player.Character, Spectators[playerId])
    end)

    if player.Character then
        ghostCharacter(player.Character, Spectators[playerId])
    end

    maid:GiveTask(player.CharacterAdded:Connect(function(character: Model)
        if Spectators[playerId] then
            maid.InstanceAdded = nil
            ghostCharacter(character, Spectators[playerId])
        end
    end))
end

local function removeSpectator(playerId: string)
    local player = Players:GetPlayerByUserId(playerId)
    if not player or not Spectators[playerId] then
        return
    end

    Spectators[playerId].Maid:Destroy()
    Spectators[playerId] = nil
end

local function onSpectatorsChanged(spectators: {})
    for playerId, _ in Spectators do
        if not spectators[playerId] then
            removeSpectator(playerId)
        end
    end

    for playerId, _ in spectators do
        if not Spectators[playerId] and playerId ~= LocalPlayer.UserId then
            addSpectator(playerId)
        end
    end
end

Players.PlayerRemoving:Connect(function(player: Player)
    local playerId = player.UserId
    if Spectators[playerId] then
        removeSpectator(playerId)
    end
end)

Nodes.SPECTATOR_CHANGED:Connect(onSpectatorsChanged)
Nodes.ADD_GHOST_PLAYER:Connect(addSpectator)
Nodes.REMOVE_GHOST_PLAYER:Connect(removeSpectator)
