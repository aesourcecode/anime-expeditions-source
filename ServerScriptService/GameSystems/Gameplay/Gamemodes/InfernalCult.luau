local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EventInformation = require(ReplicatedStorage.Shared.Information.Events.ShoQuestlineEvent)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local EnemyPassiveUtils = require(ServerScriptService.GameSystems.EnemySystem.EnemyPassiveUtils)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)

const INTERACT_DISTANCE = 12
const MAX_ACTIVE = 3
const SPAWN_RADIUS_MIN = 25
const SPAWN_RADIUS_MAX = 40
const INFERNO_SPEED = 3
const STUN_DURATION = 5
const SPAWN_INTERVAL_MIN = 8
const SPAWN_INTERVAL_MAX = 20

local InfernalCult = {}
InfernalCult.__index = InfernalCult

type InfernalCult = typeof(setmetatable({} :: {}, InfernalCult))

export type Class = InfernalCult & GameClass.Class

function InfernalCult.new(params: GameClass.Parameters?): Class
    local self = setmetatable(
        BaseGamemode.new(TableUtils.Merge(params, {
            MapName = EventInformation:GetTaggedMap(os.time()),
            Difficulty = "Hard"
        })) :: any,
        InfernalCult
    ) :: Class
    setmetatable(InfernalCult, BaseGamemode)

    self:UpdateMapData()

    -- Copy-paste and modified of InfernalMechanic, to work across the whole game instead
    self.Infernals = {}

    self.GameStarted:Connect(function()
        self:ClearInfernals()

        self.GameMaid:Add(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, foundAsset: unknown)
            local infernal = self.Infernals[foundAsset]
            if not infernal or not next(infernal) then
                return
            end
            if not self:HasPlayer(player) then
                return
            end
            infernal:Destroy()
        end))

        self.GameMaid:Add(task.spawn(function()
            while true do
                local interval = math.random(SPAWN_INTERVAL_MIN, SPAWN_INTERVAL_MAX)
                self.TimeManager:wait(interval)
                if not self:IsActive() then
                    continue
                end
                self:SpawnInfernal()
            end
        end))
    end)

    return self
end

function InfernalCult.UpdateScaling(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Story"
    parameters.Type = "InfernalCult"
    BaseGamemode.UpdateScaling(self, parameters)
end

function InfernalCult.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Event"
    parameters.MapName = "InfernalCult"
    return BaseGamemode.UpdateMapData(self, parameters)
end

-- Spawn Infernal enemy, that is untargetable. Generates its own path of nodes towards a
-- random unit If it reaches the unit, stun the unit Players can walk up and interact with
-- it to put it out
function InfernalCult.SpawnInfernal(self: Class)
    local map = self.MapClass:GetMap()

    if not map or TableUtils.Count(self.Infernals) >= MAX_ACTIVE then
        return
    end

    local unit = EnemyPassiveUtils:GetRandomUnits(nil, {
        GameID = self.GameID,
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
    local radius = SPAWN_RADIUS_MIN + math.random() * (SPAWN_RADIUS_MAX - SPAWN_RADIUS_MIN)
    local start = goal + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius

    -- Unique name per infernal, so nothing cached for an old path can be reused
    local pathName = `Infernal_{HttpService:GenerateGUID(false)}`
    -- Infernal-only routes have no reverse summon path.
    self.MapClass:DisableSummonPath(pathName)
    self.MapClass.Replica:Set({ "Paths", pathName }, self:GenerateNodesTowardsPoint(start, goal))

    local infernal = self:SpawnEnemy({
        Name = "Inferno",
        ModelName = "Inferno",
        Type = "Basic 1",
        Health = 1,
        MaxHealth = 1,
        Speed = INFERNO_SPEED,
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
        self.MapClass.Replica:Set({ "Paths", pathName }, nil)
        self.MapClass:EnableSummonPath(pathName)
        return
    end

    local infernalId = infernal:GetId()
    local infernalMaid = Maid.new()
    self.GameMaid[infernalId] = infernalMaid
    self.Infernals[infernalId] = infernal
    infernalMaid:Add(function()
        self.Infernals[infernalId] = nil
        if next(self.MapClass) and not self.MapClass.Replica.Destroyed then
            self.MapClass.Replica:Set({ "Paths", pathName }, nil)
            self.MapClass:EnableSummonPath(pathName)
        end
    end)

    infernalMaid:Add(infernal.Replica.OnServerEvent:Connect(function(player: Player, action: string)
        if action ~= "PutOut" then
            return
        end
        if not self:HasPlayer(player) then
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
            infernal:StunUnit(unit, { Duration = STUN_DURATION })
        end
    end))

    infernalMaid:Add(infernal.Destroyed:Once(function()
        self.GameMaid[infernalId] = nil
    end))
    infernalMaid:Add(unit.Destroying:Once(function()
        if next(infernal) then
            infernal:Destroy()
        end
    end))
end

function InfernalCult.GenerateNodesTowardsPoint(self: Class, start: Vector3, goal: Vector3): { Vector3 }
    return { start, goal }
end

function InfernalCult.ClearInfernals(self: Class)
    for _, infernal in self.Infernals do
        if next(infernal) then
            infernal:Destroy()
        end
    end
end

return InfernalCult
