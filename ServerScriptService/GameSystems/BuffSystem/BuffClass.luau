local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local Signal = require("@packages/Signal")
local StatUtils = require(ReplicatedStorage.Shared.UnitUtils.StatUtils)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("BuffData")

local Buff = {}
Buff.__index = Buff

-- Types
export type Parameters = {
    Source: string?,

    Stat: string,
    Value: number,
    Type: StatUtils.BuffType?,
    Duration: number?,
    StartTime: number?,
    HideValueChanges: boolean?,
    HideIndicator: boolean?,
    StackId: string?,
    StackLimit: number?, -- Opt in to capped addition within a matching StackId.
    IsDebuff: boolean?,
    -- Shown like any buff (overhead, buff list, stat multipliers) but left out of stat
    -- calculations, e.g. to show a bonus that only one attack gets (AttackParams.Buffs)
    DisplayOnly: boolean?,
    RequiredArchetype: string?, -- destroyed as soon as the target stops being this archetype

    SourceText: string?,
    TimeManager: TimeManager.Class?
}

type Buff = typeof(setmetatable(
    {} :: {
        Source: string?,
        RequiredArchetype: string?,
        Receiver: any?,
        Replica: ReplicaService.Replica,

        Ended: Signal.Signal<boolean?>,
        Updated: Signal.Signal<>,
        Destroying: Signal.Signal<>,

        TimeManager: TimeManager.Class,
        Maid: Maid.Class
    },
    Buff
))
export type Class = Buff

-- Constructor
function Buff.new(params: Parameters): Class
    local self: Class = setmetatable({
        Source = params.Source or "Game",
        RequiredArchetype = params.RequiredArchetype,
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                HideValueChanges = params.HideValueChanges,
                HideIndicator = params.HideIndicator,

                Stat = params.Stat,
                Value = params.Value,
                Type = params.Type or "Multiply",
                Duration = params.Duration,
                IsDebuff = params.IsDebuff,
                DisplayOnly = params.DisplayOnly,

                Source = params.SourceText,
                StackId = params.StackId,
                StackLimit = params.StackLimit,
                StartTime = nil
            }
        }),

        TimeManager = params.TimeManager,
        Ended = Signal.new(),
        Updated = Signal.new(),
        Destroying = Signal.new(),
        Maid = Maid.new()
    }, Buff)

    self.Maid:GiveTask(self.Ended)
    self.Maid:GiveTask(self.Updated)
    self.Maid:GiveTask(self.Destroying)

    -- Its clock and StartTime are set once it's applied (see UseClockOf)

    return self
end

-- A buff runs on the clock of whoever holds it, so on a slowed unit it lasts as long as
-- the unit's own timing does (an attack window, a cooldown), whatever clock the unit that
-- gave it is on
function Buff.UseClockOf(self: Class, target)
    local timeManager = target.TimeManager or self.TimeManager
    if not timeManager then
        timeManager = TimeManager.new()
        self.Maid:GiveTask(timeManager)
    end

    self.TimeManager = timeManager
    self.Replica:Set({ "StartTime" }, timeManager.Time)
end

function Buff.GetStat(self: Class): string
    return self.Replica.Data.Stat
end
function Buff.GetValue(self: Class): number
    return self.Replica.Data.Value
end
function Buff.GetType(self: Class): StatUtils.BuffType
    return self.Replica.Data.Type
end
function Buff.GetDuration(self: Class): number
    return self.Replica.Data.Duration
end
function Buff.GetStackId(self: Class): string?
    return self.Replica.Data.StackId
end
function Buff.IsDebuff(self: Class): boolean
    return self.Replica.Data.IsDebuff
end

function Buff.GetData(self: Class)
    return self.Replica.Data :: {
        Stat: string,
        Value: number,
        Type: StatUtils.BuffType,
        Duration: number,

        Source: string,
        StartTime: number,
        StackLimit: number?
    }
end

function Buff.SetStat(self: Class, stat: string)
    self.Replica:Set({ "Stat" }, stat)
    self.Updated:Fire()
end
function Buff.SetValue(self: Class, value: number)
    ReplicaUtils:SetDeferred(self.Replica, { "Value" }, value)
    -- self.Replica:Set({"Value"}, value)
    self.Updated:Fire()
end
function Buff.SetType(self: Class, buffType: string)
    self.Replica:Set({ "Type" }, buffType)
    self.Updated:Fire()
end
-- Timing only: these don't change the stats the buff gives, so they don't fire Updated
-- (which recalculates them)
function Buff.SetDuration(self: Class, duration: number)
    self.Replica:Set({ "Duration" }, duration)
end
function Buff.SetStartTime(self: Class, startTime: number?)
    local newTime = startTime or self.TimeManager.Time
    self.Replica:Set({ "StartTime" }, newTime)
end

function Buff.IsStat(self: Class, stat: string): boolean
    return self:GetStat() == stat
end
function Buff.IsGreaterThan(self: Class, otherBuff: Class): boolean
    local statName = otherBuff:GetStat()
    local buffType = otherBuff:GetType()

    if not self:IsStat(statName) or self:GetType() ~= buffType then
        warn(`Buffs with the same StackId must have the same stat and type`)
        warn(self:GetStat(), statName, self:GetType(), buffType)
        return
    end

    local value = self:GetValue() or 0
    local otherValue = otherBuff:GetValue() or 0
    local isReverse = buffType == "Add" and statName == "SPA"
    return if isReverse then value < otherValue else value > otherValue
end

function Buff.GetSource(self: Class): string
    local buffData = self:GetData()
    return buffData.Source
end

function Buff.GetSourceType(self: Class): string
    return typeof(self.Source) == "table" and self.Source.ClassName or self.Source
end

-- Runs `cleanup` if `maid` is cleaned while this buff lives. The task leaves `maid` when
-- the buff goes first, so a unit's maid doesn't keep one per buff it ever received
function Buff.BindToMaid(self: Class, maid: Maid.Class, cleanup: () -> ())
    local key = {}
    local buffGone = false

    maid[key] = function()
        if not buffGone then
            cleanup()
        end
    end
    self.Maid:GiveTask(function()
        buffGone = true
        maid[key] = nil
    end)
end

function Buff.Apply(self: Class, target): boolean
    if target and target.ReceiveBuff then
        self:UseClockOf(target)

        -- `== false` on purpose: receivers without veto support (PhantomUnitClass) return
        -- nothing.
        if target:ReceiveBuff(self) == false then
            return false
        end
        if not self or not next(self) then
            return false
        end
        if self.Receiver then
            return true
        end
        self.Receiver = target
        self.Replica:SetParent(target.Replica)

        local requiredArchetype = self.RequiredArchetype
        if requiredArchetype and target.ArchetypeChanged then
            self.Maid:GiveTask(target.ArchetypeChanged:Connect(function(newArchetype)
                if newArchetype ~= requiredArchetype then
                    self:Destroy()
                end
            end))
        end

        -- Main thread
        if self:GetDuration() then
            local thread = task.spawn(function()
                local startTime = self.TimeManager.Time

                repeat
                    task.wait()
                until self.TimeManager.Time - startTime >= self:GetDuration()

                self.Ended:Fire()
                self:Destroy()
            end)

            self:BindToMaid(target.Maid, function()
                pcall(task.cancel, thread)
            end)

            self.Maid:GiveTask(function()
                pcall(task.cancel, thread)
            end)
        end

        return true
    end
    return false
end

-- // Destroy
function Buff.Destroy(self: Class)
    self.Destroying:Fire()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Buff
