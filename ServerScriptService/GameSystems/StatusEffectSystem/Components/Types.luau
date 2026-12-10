local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)

local Types = {}

-- The fields the shared rules (Components/Rules) read from an effect. Both
-- StatusEffectClass and BaseEffect have them as plain fields. Timing (duration, ticks) is
-- never read here: callers pass it in
export type RuleEffect = {
    EffectName: string,
    Target: EnemyClass.Class,
    Source: any,
    Unit: any?,
    Element: any?,
    Archetype: any?,
    AttackId: string,
    Parameters: { [string]: any },

    Damage: number?,
    DecayedDamageScaling: number?,
    DamageShield: boolean?,

    Cooldown: number?,
    CooldownId: string?,
    ApplyCap: number?,
    CanStack: boolean?,
    CountTowardCap: boolean?,
    IgnoreCooldown: boolean?,
    IgnoreApplyCount: boolean?,

    AppliedAt: number?,
    Ticked: Signal.Signal<number, number?>,
    TimeManager: TimeManager.Class,
    Maid: Maid.Class
}

-- What a BaseEffect reads from its parameters. Effects add their own on top
export type Parameters = {
    EffectName: string,
    Source: string?,
    Unit: any?,
    TimeManager: TimeManager.Class?,

    Damage: number?,
    Scaling: number?,
    DecayedDamageScaling: number?,
    SpeedScaling: number?,
    DamageShield: boolean?,
    Duration: number?,
    Ticks: number?,

    Cooldown: number?,
    CooldownId: string?,
    ApplyCap: number?,
    CanStack: boolean?,
    CountTowardCap: boolean?,
    IgnoreDuration: boolean?,
    IgnoreCooldown: boolean?,
    IgnoreApplyCount: boolean?,
    IgnoreModifiers: boolean?,
    Transferred: boolean?
}

-- A piece of an effect, registered with BaseEffect:Use. Started when the effect is
-- applied, stepped every frame while it's running and not paused, destroyed with it
export type Component = {
    Start: ((self: any, now: number) -> ())?,
    Step: ((self: any, now: number) -> ())?,
    Destroy: (self: any) -> ()
}

return Types
