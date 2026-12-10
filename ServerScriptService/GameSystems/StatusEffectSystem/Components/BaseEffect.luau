local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)

local ApplyGate = require(script.Parent.Rules.ApplyGate)
local Bookkeeping = require(script.Parent.Rules.Bookkeeping)
local Clock = require(script.Parent.Clock)
local EffectDamage = require(script.Parent.Rules.EffectDamage)
local Scheduler = require(script.Parent.Scheduler)
local Types = require(script.Parent.Types)

--[[
Base for status effects built from components (Lifetime, Ticker, StackingFactor...). An
effect creates its components in `new`, registers them with self:Use and wires them
together there; this owns everything around them:

- Lifecycle: components start on Apply, step every frame (skipped while paused) and are
  destroyed with the effect. self:End() ends it after the current frame's step, so a tick
  due on the same frame still lands.
- Rules: applying, bookkeeping and damage go through Components/Rules, shared with
  StatusEffectClass.
- The interface the rest of the game uses on any status effect (enemy.StatusEffects,
  cleanses, Sho's time stop, DoT cards): EffectName, Source, Unit, Target, Parameters,
  Maid, IsActive, ForceRemoved, Ticked, Ended, Destroyed, SpeedScaling, Scaling, Ticks,
  CanApply, Apply, Destroy, Pause, Resume, IsPaused, GetTickDamage, ResetCooldown.

Scaling and Ticks are computed (from GetScaling and GetTicks). They, and the timing fields
old effects keep (Tick, Duration, TickDuration), can't be written: code that changes them
on an old effect errors here instead of doing nothing. Change the components instead.

Ended(alive) fires when the effect ends by itself or its target dies, never when it's
force removed (a cleanse or RemoveStatusEffectByName just destroys it). Destroy is safe to
call any number of times.

Effect classes are made with BaseEffect.extend and create instances with
BaseEffect.new(Class, ...).
]]

local BaseEffect = {}

-- Instances one enemy can have at once. Effect classes can raise it
BaseEffect.MaxInstances = 1

local COMPUTED = {
    Scaling = "GetScaling",
    Ticks = "GetTicks"
}

local READ_ONLY = {
    Scaling = true,
    Ticks = true,
    Tick = true,
    Duration = true,
    TickDuration = true
}

export type Parameters = Types.Parameters

-- Written out in full: instances resolve through an __index function (see extend), which
-- type inference can't follow
export type Class = {
    EffectName: string,
    EffectInfo: { [string]: any },
    Parameters: Parameters,
    Source: string,
    Target: EnemyClass.Class,
    Unit: any?,
    SourceTags: { [string]: boolean }?,
    Element: any?,
    Archetype: any?,

    Damage: number,
    DecayedDamageScaling: number,
    SpeedScaling: number?,
    DamageShield: boolean?,

    Cooldown: number?,
    CooldownId: string?,
    ApplyCap: number?,
    CanStack: boolean?,
    CountTowardCap: boolean?,
    IgnoreDuration: boolean?,
    IgnoreCooldown: boolean?,
    IgnoreApplyCount: boolean?,

    AttackId: string,
    AppliedAt: number?,
    IsActive: boolean,
    ForceRemoved: boolean?,
    EndPending: boolean?,

    Ticked: Signal.Signal<number, number?>,
    Ended: Signal.Signal<boolean>,
    Destroyed: Signal.Signal<>,

    TimeManager: TimeManager.Class,
    Clock: Clock.Class,
    Components: { Types.Component },
    Maid: Maid.Class,

    -- From the class
    MaxInstances: number,

    -- Computed from GetScaling and GetTicks. Writing them errors
    Scaling: number,
    Ticks: number,

    Use: <T>(self: Class, component: T & Types.Component) -> T,
    GetScaling: (self: Class) -> number,
    GetTicks: (self: Class) -> number,
    GetDuration: (self: Class) -> number,

    CanApply: (self: Class) -> boolean,
    Apply: (self: Class) -> (),
    ResetCooldown: (self: Class) -> (),
    Step: (self: Class) -> (),
    End: (self: Class) -> (),
    Finish: (self: Class, alive: boolean) -> (),
    Pause: (self: Class) -> (),
    Resume: (self: Class) -> (),
    IsPaused: (self: Class) -> boolean,

    GetTickDamage: (self: Class) -> number,
    DealTick: (self: Class, tickIndex: number) -> number,
    Destroy: (self: Class) -> ()
}

-- Makes `class` an effect class: it inherits BaseEffect, computes Scaling and Ticks and
-- rejects writes to the read-only fields
function BaseEffect.extend<T>(class: T): T
    local effectClass = class :: any
    setmetatable(effectClass, { __index = BaseEffect })

    effectClass.__index = function(self, key)
        local getter = COMPUTED[key]
        if getter then
            return effectClass[getter](self)
        end
        return effectClass[key]
    end

    effectClass.__newindex = function(self, key, value)
        if READ_ONLY[key] then
            error(`{rawget(self, "EffectName")}.{key} can't be set: it comes from the effect's components`, 2)
        end
        rawset(self, key, value)
    end

    return class
end

function BaseEffect.new(class: any, enemy: EnemyClass.Class, params: Parameters): Class
    local unit = params.Unit
    local hasUnit = unit and next(unit)
    local effectInfo = Information.StatusEffects.Effects[params.EffectName] or {}

    local self = setmetatable({}, class)
    self.EffectName = params.EffectName
    self.EffectInfo = effectInfo
    self.Parameters = params
    self.Source = params.Source or "Game"
    self.Target = enemy
    self.Unit = unit
    self.SourceTags = if hasUnit
        then table.clone((unit :: { GetTags: (unknown) -> { [string]: boolean } }):GetTags())
        else nil
    self.Element = if hasUnit then unit:GetElement() else nil
    self.Archetype = if hasUnit then unit:GetArchetype() else nil

    self.Damage = params.Damage or 0
    self.DecayedDamageScaling = params.DecayedDamageScaling or effectInfo.DecayedDamageScaling or 0
    self.SpeedScaling = params.SpeedScaling or effectInfo.SpeedScaling
    self.DamageShield = params.DamageShield

    self.Cooldown = params.Cooldown or effectInfo.Cooldown
    self.CooldownId = params.CooldownId
    self.ApplyCap = params.ApplyCap
    self.CanStack = params.CanStack
    self.CountTowardCap = params.CountTowardCap
    self.IgnoreDuration = params.IgnoreDuration
    self.IgnoreCooldown = params.IgnoreCooldown
    self.IgnoreApplyCount = params.IgnoreApplyCount

    self.AttackId = HttpService:GenerateGUID(false)
    self.IsActive = false

    self.Ticked = Signal.new()
    self.Ended = Signal.new()
    self.Destroyed = Signal.new()
    self.Maid = Maid.new()
    self.Maid:Add(self.Ticked)
    self.Maid:Add(self.Ended)
    self.Maid:Add(self.Destroyed)

    -- Runs on the target's time (match time), not the clock of the unit that applied it
    self.TimeManager = enemy.MatchTimeManager or enemy.TimeManager or params.TimeManager
    if not self.TimeManager then
        self.TimeManager = TimeManager.new()
        self.Maid:Add(self.TimeManager)
    end
    self.Clock = Clock.new(self.TimeManager)
    self.Components = {}

    return self
end

-- Registers a component: started on Apply, stepped every frame, destroyed with the
-- effect. Components step in the order they're registered
function BaseEffect.Use<T>(self: Class, component: T & Types.Component): T
    table.insert(self.Components, component)
    self.Maid:Add(component)
    return component
end

-- // Overridden by effects The damage factor (read as Scaling)
function BaseEffect.GetScaling(_self: Class): number
    return 0
end

-- Ticks per run (read as Ticks). 0 for an effect that doesn't tick
function BaseEffect.GetTicks(_self: Class): number
    return 0
end

-- How long one application lasts, added to its cooldown
function BaseEffect.GetDuration(_self: Class): number
    return 0
end

-- // Applying
function BaseEffect.CanApply(self: Class): boolean
    local target = self.Target
    if not target or not next(target) then
        return false
    end

    local count = 0
    for _, effect in target.StatusEffects do
        if effect ~= self and next(effect) and effect.EffectName == self.EffectName and effect.IsActive then
            count += 1
        end
    end
    if count >= self.MaxInstances then
        return false
    end

    return ApplyGate.CanApply(self)
end

function BaseEffect.Apply(self: Class)
    -- Running before it's added to the enemy, so an error in the bookkeeping can't leave
    -- it on the enemy without ever ending
    local now = self.Clock:Now() or 0
    for _, component in self.Components do
        if component.Start then
            component:Start(now)
        end
    end
    Scheduler.Add(self)

    -- Adding it to the enemy fires listeners, which can remove it straight away (e.g. a
    -- cleanse). Destroy takes it off the Scheduler again
    self.IsActive = true
    Bookkeeping.RecordApply(self, if self.IgnoreDuration then 0 else self:GetDuration())
end

-- Clears this effect's lockout on its target, e.g. before replacing it with a refreshed
-- one
function BaseEffect.ResetCooldown(self: Class)
    Bookkeeping.ResetCooldown(self)
end

-- // Running Called by the Scheduler every frame
function BaseEffect.Step(self: Class)
    local target = self.Target
    if not next(target) or not target.Alive then
        self:Finish(false)
        return
    end

    local now = self.Clock:Now()
    if not now then
        self:Destroy()
        return
    end

    if not self.Clock:IsPaused() then
        for _, component in self.Components do
            if not component.Step then
                continue
            end
            component:Step(now)
            if not next(self) then
                return
            end
        end
    end

    if self.EndPending then
        self:Finish(true)
    end
end

-- Ends it after this frame's step, as if it ran out (Ended fires)
function BaseEffect.End(self: Class)
    self.EndPending = true
end

function BaseEffect.Finish(self: Class, alive: boolean)
    self.IsActive = false
    self.Ended:Fire(alive)
    -- An Ended listener may have destroyed it already
    if next(self) then
        self:Destroy()
    end
end

function BaseEffect.Pause(self: Class)
    self.Clock:Pause()
end

function BaseEffect.Resume(self: Class)
    self.Clock:Resume()
end

function BaseEffect.IsPaused(self: Class): boolean
    return self.Clock:IsPaused()
end

-- // Damage
function BaseEffect.GetTickDamage(self: Class): number
    local ticks = self:GetTicks()
    if ticks <= 0 then
        return 0
    end
    return EffectDamage.GetTickDamage(self.Damage, self:GetScaling(), ticks)
end

-- Deals one tick of this effect's damage. Returns the damage taken
function BaseEffect.DealTick(self: Class, tickIndex: number): number
    local ticks = self:GetTicks()
    if ticks <= 0 then
        return 0
    end

    local decayedTickDamage = EffectDamage.GetTickDamage(self.Damage, self.DecayedDamageScaling, ticks)
    return EffectDamage.DealTick(self, tickIndex, ticks, self:GetTickDamage(), decayedTickDamage)
end

-- // Destroy
function BaseEffect.Destroy(self: Class)
    if not next(self) then
        return
    end

    self.IsActive = false
    Scheduler.Remove(self)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return BaseEffect
