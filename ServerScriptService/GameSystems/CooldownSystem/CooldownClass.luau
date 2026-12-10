local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local ReplicaToken = ReplicaService.Token("CooldownData")
local Nodes = require(ReplicatedStorage.Nodes)

local ActiveCooldowns = {}
local Cooldown = {}
Cooldown.__index = Cooldown

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Maid: Maid.Class,
        TimeManager: TimeManager.Class,

        Started: Signal.Signal<>,
        Ended: Signal.Signal<>,
        Destroyed: Signal.Signal<>
    },
    Cooldown
))

export type CooldownType = "PerPlayer" | "Global" | "Local"

export type CooldownParams = {
    Name: string,
    Duration: number,
    Type: CooldownType
}

function Cooldown.new(params: CooldownParams): Class
    local self = setmetatable({
        Replica = ReplicaService.New({
            Token = ReplicaToken,
            Data = {
                Name = params.Name,
                Duration = params.Duration,
                Type = params.Type,
                StartTime = nil
            }
        }),

        TimeManager = params.TimeManager,
        Maid = Maid.new(),

        Started = Signal.new(),
        Ended = Signal.new(),
        Destroyed = Signal.new()
    }, Cooldown)

    self.Maid:Add(self.Started)
    self.Maid:Add(self.Ended)
    self.Maid:Add(self.Destroyed)
    return self
end

function Cooldown.GetCooldownType(self: Class)
    return self.Replica.Data.Type
end

function Cooldown.SetDuration(self: Class, duration: number)
    self.Replica:Set({ "Duration" }, duration)
end

function Cooldown.SetStartTime(self: Class, newTime: number)
    self.Replica:Set({ "StartTime" }, newTime)
end

function Cooldown.ResetStartTime(self: Class)
    self.Replica:Set({ "StartTime" }, self.TimeManager.Time)
end

function Cooldown.GetDuration(self: Class)
    return self.Replica.Data.Duration or math.huge
end

function Cooldown.Apply(self: Class, unit: {}): boolean
    local oldCooldown = Cooldown.Get(unit, self.Replica.Data.Name)
    if oldCooldown and oldCooldown.Replica.Data.Type == self.Replica.Data.Type then
        warn(`Can't overwrite cooldown with same name and type!`)
        self:Destroy()
        return false
    end

    local cooldownType = self:GetCooldownType()
    self:UseClockOf(unit, cooldownType)

    if cooldownType == "Local" then
        local replicaId = unit:GetReplicaID()
        self.Replica:Set({ "ParentID" }, tostring(replicaId))

        -- It's on the unit's clock, which goes with the unit
        if unit.Destroying then
            self.Maid:Add(unit.Destroying:Once(function()
                self:Destroy()
            end))
        end
    elseif cooldownType == "PerPlayer" then
        local owner = unit:GetOwner()
        local gamePlayerClass = Nodes.GET_GAME_PLAYER:InvokeSelf(owner)
        self.Replica:Set({ "ParentID" }, tostring(gamePlayerClass.Replica.Id))
    elseif cooldownType == "Global" then
        self.Replica:Set({ "ParentID" }, tostring(unit:GetGameID()))
    end

    -- Replicate to game
    local gameClass = unit.GameClass
    local gameReplica = gameClass and gameClass.Replica
    if gameReplica then
        self.Replica:SetParent(gameReplica)
    end

    self:Store(unit)
    self.Started:Fire(self)

    -- don't want to use GameEnded because player can use ability with gcd after game ends
    -- and in next game it will be on cd also game restart skip gameEnded event
    local connection = unit.GameClass.GameStarted:Once(function()
        self:Destroy()
    end)
    self.Maid:Add(connection)

    local thread
    thread = task.spawn(function()
        self.Replica:Set({ "StartTime" }, self.TimeManager.Time)

        while task.wait() do
            if self.TimeManager.Time - self.Replica.Data.StartTime >= self:GetDuration() then
                break
            end
        end

        self.Ended:Fire()
        self:Destroy()
        thread = nil
    end)

    self.Maid:Add(function()
        if thread then
            pcall(task.cancel, thread)
            thread = nil
        end
    end)

    return true
end

-- A unit's own (Local) cooldown runs on the unit's clock, so it slows with the unit.
-- Shared ones (PerPlayer, Global) outlive the unit and run on match time
function Cooldown.UseClockOf(self: Class, unit: {}, cooldownType: CooldownType)
    local timeManager = if cooldownType == "Local" then unit.TimeManager else unit.MatchTimeManager or unit.TimeManager
    timeManager = timeManager or self.TimeManager

    if not timeManager then
        timeManager = TimeManager.new()
        self.Maid:Add(timeManager)
    end
    self.TimeManager = timeManager
end

function Cooldown.Get(unit: {}, cooldownName: string): Class
    -- Per Unit
    local unitReplicaId = tostring(unit:GetReplicaID())
    if ActiveCooldowns[unitReplicaId] and ActiveCooldowns[unitReplicaId][cooldownName] then
        return ActiveCooldowns[unitReplicaId][cooldownName]
    end

    -- Per Player
    local owner = unit:GetOwner()
    local gamePlayerClass = Nodes.GET_GAME_PLAYER:InvokeSelf(owner)
    local ownerReplicaId = tostring(gamePlayerClass.Replica.Id)

    if ActiveCooldowns[ownerReplicaId] and ActiveCooldowns[ownerReplicaId][cooldownName] then
        return ActiveCooldowns[ownerReplicaId][cooldownName]
    end

    -- Global: same key Apply stores it under. In the lobby showcase each player has their
    -- own game ID, which isn't the shared game's replica ID
    local gameId = tostring(unit:GetGameID())

    if ActiveCooldowns[gameId] and ActiveCooldowns[gameId][cooldownName] then
        return ActiveCooldowns[gameId][cooldownName]
    end
end

function Cooldown.GetAll(): { Class }
    return ActiveCooldowns
end

function Cooldown.Store(self: Class, unit: {})
    local parentReplicaId = tostring(self.Replica.Data.ParentID or self.Replica.Parent.Id)
    if not ActiveCooldowns[parentReplicaId] then
        ActiveCooldowns[parentReplicaId] = {}
    end
    ActiveCooldowns[parentReplicaId][self.Replica.Data.Name] = self

    self.Maid:Add(function()
        ActiveCooldowns[parentReplicaId][self.Replica.Data.Name] = nil
    end)

    self.Replica.Parent.Maid:Add(function()
        if self and self.Destroy then
            self:Destroy()
        end
    end)
end

function Cooldown.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

function Cooldown.DestroyAll()
    for replicaId, cooldowns in ActiveCooldowns do
        for _, cooldown in cooldowns do
            if cooldown.Destroy then
                cooldown:Destroy()
            end
        end
    end
    table.clear(ActiveCooldowns)
end

return Cooldown
