local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EnemyPassiveUtils = require(ServerScriptService.GameSystems.EnemySystem.EnemyPassiveUtils)

const INTERACT_DISTANCE = 12

local InfernalMechanic = {}
InfernalMechanic.__index = InfernalMechanic

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,

        Infernals: { [BasePart]: EnemyClass.Class },

        Maid: Maid.Class
    },
    InfernalMechanic
))

function InfernalMechanic.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties,

        Infernals = {},

        Maid = Maid.new()
    }, InfernalMechanic)

    return self
end

--[[
Infernals spawn randomly throughout the map(Not on path). Each infernal will autolock onto
a random placed unit and directly walk towards them. If the infernal manages to reach the
unit, that unit will be stund for X seconds and will display a fire ring vfx. The goal of
the player is to put the infernal to rest before it reaches a unit. Players will have to
walk up to and interact to "kill" it. Once you interact with the infernal it despawns and
cannot stun a unit. The goal is so these infernals spawn frequently enough so players want
to stop them but not so much to be a total game killer
]]

function InfernalMechanic.Initialize(self: Class)
    local owner = self.Owner
    local gameClass = owner.GameClass

    self.Maid:Add(owner.Destroyed:Once(function()
        self:ClearInfernals()
        self.Maid:Destroy()
    end))

    self.Maid:Add(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, foundAsset: unknown)
        local infernal = self.Infernals[foundAsset]
        if not infernal or not next(infernal) then
            return
        end
        if not gameClass:HasPlayer(player) then
            return
        end
        infernal:Destroy()
    end))

    self.Maid:Add(task.spawn(function()
        while next(owner) and owner.Alive do
            local interval = math.random(self.Properties.Interval[1], self.Properties.Interval[2])
            gameClass.TimeManager:wait(interval)
            if not next(owner) or not owner.Alive then
                break
            end
            if owner.IsFrozen then
                continue
            end
            self:SpawnInfernal()
        end
    end))
end

-- Spawn Infernal enemy, that is untargetable. Generates its own path of nodes towards a
-- random unit If it reaches the unit, stun the unit Players can walk up and interact with
-- it to put it out
function InfernalMechanic.SpawnInfernal(self: Class)
    local owner = self.Owner
    local properties = self.Properties
    local gameClass = owner.GameClass
    local mapClass = gameClass.MapClass
    local map = mapClass:GetMap()

    if not map or TableUtils.Count(self.Infernals) >= properties.MaxActive then
        return
    end

    local unit = EnemyPassiveUtils:GetRandomUnits(owner, {
        Amount = 1,
        Filter = function(unit)
            return not unit:IsFarm() and not unit:IsClone()
        end
    })[1]
    if not unit then
        return
    end

    local goal = unit:GetPosition()
    local angle = math.random() * math.pi * 2
    local radius = properties.SpawnRadiusMin + math.random() * (properties.SpawnRadiusMax - properties.SpawnRadiusMin)
    local start = goal + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius

    -- Unique name per infernal, so nothing cached for an old path can be reused
    local pathName = `Infernal_{HttpService:GenerateGUID(false)}`
    mapClass.Replica:Set({ "Paths", pathName }, self:GenerateNodesTowardsPoint(start, goal))

    local infernal = gameClass:SpawnEnemy({
        Name = "Inferno",
        ModelName = properties.ModelName or "Inferno",
        Type = "Basic 1",
        Health = 1,
        MaxHealth = 1,
        Speed = properties.Speed,
        PathIndex = pathName,
        Tags = { "InfernalMechanic" },

        Untargetable = true,
        DisabledBaseDamage = true,
        YenDropDisabled = true,
        Sandbox = true,

        BypassScaling = true,
        NoAttacking = true
    })
    if not infernal then
        mapClass.Replica:Set({ "Paths", pathName }, nil)
        return
    end

    local infernalId = infernal:GetId()
    local infernalMaid = Maid.new()
    self.Maid[infernalId] = infernalMaid
    self.Infernals[infernalId] = infernal
    infernalMaid:Add(function()
        self.Infernals[infernalId] = nil
        if next(mapClass) and not mapClass.Replica.Destroyed then
            mapClass.Replica:Set({ "Paths", pathName }, nil)
        end
    end)

    infernalMaid:Add(infernal.Replica.OnServerEvent:Connect(function(player: Player, action: string)
        if action ~= "PutOut" then
            return
        end
        if not gameClass:HasPlayer(player) then
            return
        end

        local character = player.Character
        if not character or not next(infernal) then
            return
        end

        local offset = (character:GetPivot().Position - infernal:GetCFrame().Position) * Vector3.new(1, 0, 1)
        if offset.Magnitude > INTERACT_DISTANCE + 6 then
            return
        end

        infernal:Destroy()
    end))

    -- Reached the end of the path: stun the unit (Enemy.Finish destroys it right after)
    infernalMaid:Add(infernal.Finished:Once(function()
        if unit and next(unit) then
            owner:StunUnit(unit, { Duration = properties.StunDuration })
        end
    end))

    infernalMaid:Add(infernal.Destroyed:Once(function()
        self.Maid[infernalId] = nil
    end))
    infernalMaid:Add(unit.Destroying:Once(function()
        if next(infernal) then
            infernal:Destroy()
        end
    end))
end

function InfernalMechanic.GenerateNodesTowardsPoint(self: Class, start: Vector3, goal: Vector3): { Vector3 }
    return { start, goal }
end

function InfernalMechanic.ClearInfernals(self: Class)
    for _, infernal in self.Infernals do
        if next(infernal) then
            infernal:Destroy()
        end
    end
end

function InfernalMechanic.Destroy(self: Class)
    self:ClearInfernals()
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return InfernalMechanic
