local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)

-- Rules shared with Components/BaseEffect
local Rules = ServerScriptService.GameSystems.StatusEffectSystem.Components.Rules
local ApplyGate = require(Rules.ApplyGate)
local Bookkeeping = require(Rules.Bookkeeping)
local EffectDamage = require(Rules.EffectDamage)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

-- Types
export type Parameters = {
    Source: string?,
    EffectName: string,

    Damage: number,
    Scaling: number?,
    DecayedDamageScaling: number?,
    SpeedScaling: number?,
    Duration: number?,
    Ticks: number?,
    TickDuration: number?,
    Cooldown: number?,
    CooldownId: string?,
    ApplyCap: number?,

    CanStack: boolean?,

    IgnoreDuration: boolean?,
    IgnoreCooldown: boolean?,
    IgnoreApplyCount: boolean?,
    -- No enemy modifier can refuse or cap this application
    IgnoreModifiers: boolean?,
    -- Stagger only: stopped for the whole Duration instead of in bursts
    Unbroken: boolean?,
    -- false: applying doesn't count toward the enemy's apply cap (e.g. refreshing an
    -- effect that already counted)
    CountTowardCap: boolean?,
    -- The first tick lands one tick interval after applying instead of right away, so the
    -- last one lands as the duration ends
    DelayFirstTick: boolean?,
    -- Set by Transfer: the effect only changed owner, so it isn't a new application (no
    -- quests or stats)
    Transferred: boolean?,
    TransferredFrom: string?, -- the previous owner's unit ID

    Unit: any?,
    TimeManager: TimeManager.Class?
}

type StatusEffect = typeof(setmetatable(
    {} :: {
        EffectInfo: Types.StatusEffectInfo,
        EffectName: string,

        Target: EnemyClass.Class,
        Source: string,
        Unit: any?,
        SourceTags: { [string]: boolean }?,
        Tick: number,
        PauseCount: number,

        Damage: number,
        DecayedDamage: number?,
        Ticks: number,
        Scaling: number,
        SpeedScaling: number?,
        ApplyCap: number?,

        Duration: number,
        Cooldown: number?,

        CooldownId: string?,
        IgnoreCooldown: boolean?,
        IgnoreDuration: boolean?,
        IgnoreApplyCount: boolean?,
        CountTowardCap: boolean?,

        DamageShield: boolean?,
        AttackId: string,
        Parameters: Parameters,
        AppliedAt: number?,
        StartTime: number?,
        LastTickTime: number?,
        ForceRemoved: boolean?,
        ProtectedBy: any?, -- see Protect

        Ticked: Signal.Signal<number, number?>,
        Destroyed: Signal.Signal<>,
        Ended: Signal.Signal<boolean?>,
        TimeManager: TimeManager.Class,
        Maid: Maid.Class
    },
    StatusEffect
))
export type Class = StatusEffect

-- Constructor
function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    local effectInfo: Types.StatusEffectInfo = Information.StatusEffects.Effects[params.EffectName] or {}
    local self: Class = setmetatable({
        EffectInfo = effectInfo,
        EffectName = params.EffectName,

        Source = params.Source or "Game",
        Target = enemy,
        Unit = params.Unit,
        SourceTags = params.Unit and next(params.Unit) and table.clone((params.Unit :: {
            GetTags: (unknown) -> { [string]: boolean }
        }):GetTags()),

        Element = params.Unit and next(params.Unit) and params.Unit:GetElement(),
        Archetype = params.Unit and next(params.Unit) and params.Unit:GetArchetype(),

        DecayedDamage = params.DecayedDamage,
        Damage = params.Damage,

        Ticks = params.Ticks or effectInfo.Ticks or 0,
        TickDuration = params.TickDuration or 0.5,
        DecayedDamageScaling = params.DecayedDamageScaling or effectInfo.DecayedDamageScaling or 0,
        Scaling = params.Scaling or effectInfo.Scaling or 0,
        SpeedScaling = params.SpeedScaling or effectInfo.SpeedScaling,
        Duration = params.Duration or effectInfo.Duration or 1,
        CooldownId = params.CooldownId,
        Cooldown = params.Cooldown or effectInfo.Cooldown,
        IgnoreDuration = params.IgnoreDuration,
        IgnoreCooldown = params.IgnoreCooldown,
        IgnoreApplyCount = params.IgnoreApplyCount,
        CountTowardCap = params.CountTowardCap,
        CanStack = params.CanStack,
        DamageShield = params.DamageShield,
        ApplyCap = params.ApplyCap,
        Parameters = params,

        Tick = 0,
        PauseCount = 0,
        IsActive = true,
        AttackId = HttpService:GenerateGUID(false),

        Ticked = Signal.new(),
        Ended = Signal.new(),
        Destroyed = Signal.new(),

        -- Runs on the target's time (match time), not the clock of the unit that applied
        -- it
        TimeManager = enemy.MatchTimeManager or enemy.TimeManager or params.TimeManager,
        Maid = Maid.new()
    }, StatusEffect)

    self.Maid:GiveTask(self.Ticked)
    self.Maid:GiveTask(self.Ended)
    self.Maid:GiveTask(self.Destroyed)

    if not self.TimeManager then
        self.TimeManager = TimeManager.new()
        self.Maid:GiveTask(self.TimeManager)
    end

    return self
end

function StatusEffect.IncrementQuests(self: Class)
    Bookkeeping.IncrementQuests(self)
end

function StatusEffect.Apply(self: Class)
    Bookkeeping.RecordApply(self, self.IgnoreDuration and 0 or self.Duration)
    if not next(self) then
        return
    end

    local thread = task.defer(function()
        self.StartTime = self.TimeManager.Time
        self.LastTickTime = if self.Parameters.DelayFirstTick then self.StartTime else 0

        local function waitWhilePaused()
            local pauseStartTime = nil

            while self and next(self) and self:IsPaused() do
                pauseStartTime = pauseStartTime or self.TimeManager.Time
                task.wait()
            end

            if not pauseStartTime then
                return
            end
            if not self or not next(self) or not self.TimeManager or not self.TimeManager.Time then
                return
            end

            local pausedDuration = self.TimeManager.Time - pauseStartTime
            self.StartTime += pausedDuration
            self.LastTickTime += pausedDuration
        end

        -- AddTicks and Restart can leave ticks to deal while it waits out its duration,
        -- so it goes back to ticking
        repeat
            while self and next(self) and self.Target.Alive and self.Tick < self.Ticks do
                waitWhilePaused()
                if not self or not next(self) or not self.Target.Alive then
                    break
                end

                if self.TimeManager.Time - self.LastTickTime < self.Duration / self.Ticks then
                    repeat
                        task.wait()
                        waitWhilePaused()
                    until not self
                        or not next(self)
                        or not self.TimeManager
                        or not self.TimeManager.Time
                        or self.TimeManager.Time - self.LastTickTime >= self.Duration / self.Ticks
                end
                if not self or not next(self) or not self.Target.Alive then
                    break
                end

                self.Tick += 1
                self:TickDamage(self.Tick)
                self.LastTickTime = self.TimeManager.Time
            end

            if
                self
                and next(self)
                and self.TimeManager
                and self.TimeManager.Time
                and self.TimeManager.Time - self.StartTime < self.Duration
            then
                repeat
                    task.wait()
                    waitWhilePaused()
                until not self
                    or not next(self)
                    or not self.TimeManager
                    or not self.TimeManager.Time
                    or not self.StartTime
                    or not self.Duration
                    or self.TimeManager.Time - self.StartTime >= self.Duration
                    or (self.Target.Alive and self.Tick < self.Ticks)
            end
        until not self or not next(self) or not self.Target.Alive or self.Tick >= self.Ticks

        if not self or not next(self) then
            return
        end

        self.IsActive = false
        self.Ended:Fire(self.Target.Alive)
        self:Destroy()
    end)

    self.Maid:Add(function()
        pcall(task.cancel, thread)
    end)

    if self.Target and self.Target.Alive then
        self.Target.Maid:Add(function()
            pcall(task.cancel, thread)
        end)
    end
end

function StatusEffect.Pause(self: Class)
    self.PauseCount += 1
end

function StatusEffect.Resume(self: Class)
    self.PauseCount = math.max(self.PauseCount - 1, 0)
end

function StatusEffect.IsPaused(self: Class): boolean
    return self.PauseCount > 0
end

-- // Changing a running effect Adds ticks at the damage each tick already deals, so the
-- total grows. Not a new application
function StatusEffect.AddTicks(self: Class, ticks: number, seconds: number)
    if self.Ticks > 0 then
        local growth = (self.Ticks + ticks) / self.Ticks
        self.Scaling *= growth
        self.DecayedDamageScaling *= growth
    end
    self.Ticks += ticks
    self.Duration += seconds

    if self.Cooldown and self.Target.Alive and not self.IgnoreDuration then
        local elapsed = if self.StartTime then self.TimeManager.Time - self.StartTime else 0
        Bookkeeping.ApplyCooldown(self, math.max(self.Duration - elapsed, 0))
    end
end

-- Runs it again from its first tick, as a fresh application would. Not a new application
function StatusEffect.Restart(self: Class)
    local now = self.TimeManager.Time
    self.Tick = 0
    self.StartTime = now
    self.LastTickTime = if self.Parameters.DelayFirstTick then now else 0
    self.AppliedAt = now

    if self.Cooldown and self.Target.Alive then
        self:ApplyCooldown()
    end
end

-- // Apply rules (Components/Rules/ApplyGate and Bookkeeping)
function StatusEffect.IncreaseApplyCount(self: Class)
    Bookkeeping.IncreaseApplyCount(self)
end

function StatusEffect.GetApplyCap(self: Class): number
    return ApplyGate.GetApplyCap(self)
end

function StatusEffect.GetApplyCount(self: Class): number
    return ApplyGate.GetApplyCount(self)
end

function StatusEffect.GetCooldownIds(self: Class): { string }
    return ApplyGate.GetCooldownIds(self)
end

function StatusEffect.ApplyCooldown(self: Class)
    Bookkeeping.ApplyCooldown(self, self.IgnoreDuration and 0 or self.Duration)
end

function StatusEffect.ResetCooldown(self: Class)
    Bookkeeping.ResetCooldown(self)
end

function StatusEffect.HasCooldown(self: Class): boolean
    return ApplyGate.HasCooldown(self)
end

function StatusEffect.IsStackAllowed(self: Class)
    return ApplyGate.IsStackAllowed(self)
end

function StatusEffect.CanApply(self: Class)
    return ApplyGate.CanApply(self)
end

-- // Damage rules (Components/Rules/EffectDamage)
function StatusEffect.GetTickDamage(self: Class): number
    return EffectDamage.GetTickDamage(self.Damage, self.Scaling, self.Ticks)
end

function StatusEffect.GetDecayedTickDamage(self: Class): number
    return EffectDamage.GetTickDamage(self.Damage, self.DecayedDamageScaling, self.Ticks)
end

function StatusEffect.GetCritDamage(self: Class, baseDamage: number?): number
    return EffectDamage.GetCritDamage(self, baseDamage or self:GetTickDamage())
end

function StatusEffect.AddTotalDamage(
    self: Class,
    damage: number,
    target: EnemyClass.Class,
    damageInfo: Types.TakenDamageInfo
)
    EffectDamage.AddTotalDamage(self, damage, target, damageInfo)
end

function StatusEffect.TickDamage(self: Class, tickIndex: number?): number
    return EffectDamage.DealTick(self, tickIndex, self.Ticks, self:GetTickDamage(), self:GetDecayedTickDamage())
end

-- // Ownership A protected effect can only be changed, refreshed or consumed by the unit
-- protecting it. Anything that changes another unit's effect checks CanBeModifiedBy
-- first. Protection lapses once that unit is gone
function StatusEffect.Protect(self: Class, unit)
    self.ProtectedBy = unit
end

function StatusEffect.CanBeModifiedBy(self: Class, unit): boolean
    local protector = self.ProtectedBy
    if not protector or not next(protector) or protector.IsDestroying then
        return true
    end
    return protector == unit
end

-- Re-applies what's left of this effect (damage, factor, remaining ticks and time) as the
-- given unit's, then removes this one. The new effect is added first, so the enemy is
-- never without it. The previous owner's lockout is cleared, since it no longer has an
-- effect running. Not a new application: skips CanApply, the apply cap, quests and stats
function StatusEffect.Transfer(self: Class, unit, extraParams: Parameters?): Class?
    local target = self.Target
    if not target or not target.Alive or self.Unit == unit then
        return
    end

    local remainingTicks = math.max(self.Ticks - self.Tick, 0)
    local remainingShare = if self.Ticks > 0 then remainingTicks / self.Ticks else 1
    local elapsed = self.TimeManager.Time - (self.AppliedAt or self.TimeManager.Time)
    local remainingDuration = if self.Ticks > 0
        then self.Duration * remainingShare
        else math.max(self.Duration - elapsed, 0)
    if remainingDuration <= 0 then
        return
    end

    -- Damage is shared across ticks, so fewer ticks keep the same per-tick damage with a
    -- smaller total
    local params: Parameters = table.clone(self.Parameters)
    params.Source = unit.ID
    params.Unit = unit
    params.Damage = (self.Damage or 0) * remainingShare
    params.DecayedDamage = self.DecayedDamage and self.DecayedDamage * remainingShare
    params.Scaling = self.Scaling
    params.DecayedDamageScaling = self.DecayedDamageScaling
    params.Ticks = remainingTicks
    params.Duration = remainingDuration
    params.CooldownId = self.EffectName .. "Transfer" .. HttpService:GenerateGUID(false)
    params.IgnoreCooldown = true
    params.IgnoreApplyCount = true
    params.CountTowardCap = false
    params.Transferred = true
    params.TransferredFrom = self.Source
    for key, value in extraParams or {} do
        params[key] = value
    end

    local EffectClass = StatusEffect.GetClass(self.EffectName)
    local newEffect = EffectClass.new(target, params)
    newEffect:Apply()
    if unit.StoreStatusEffect then
        unit:StoreStatusEffect(newEffect)
    end

    if self.Cooldown then
        self:ResetCooldown()
    end
    self.ForceRemoved = true
    self:Destroy()

    return newEffect
end

-- // Damage Damage factors are additive: a 0.25 factor with +0.05 becomes 0.3
function StatusEffect.AddDamageFactor(self: Class, amount: number)
    self.Scaling = (self.Scaling or 0) + amount
end

-- Deals every remaining tick right now, then ends the effect as if it ran out (Ended
-- fires). Each tick still rolls DoT crit and counts as this effect's damage. Returns the
-- damage dealt
function StatusEffect.CompleteInstantly(self: Class): number
    if not self.IsActive then
        return 0
    end

    local dealtDamage = 0
    while next(self) and self.Target.Alive and self.Tick < self.Ticks do
        self.Tick += 1
        dealtDamage += self:TickDamage(self.Tick)
    end
    if not next(self) then
        return dealtDamage
    end

    self.IsActive = false
    self.Ended:Fire(self.Target.Alive)
    self:Destroy()
    return dealtDamage
end

-- // Destroy
function StatusEffect.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

function StatusEffect.GetClass(effectName: string): typeof(StatusEffect)
    local moduleScript = script:FindFirstChild(effectName)
    if moduleScript then
        return require(moduleScript)
    end
    return StatusEffect
end

return StatusEffect
