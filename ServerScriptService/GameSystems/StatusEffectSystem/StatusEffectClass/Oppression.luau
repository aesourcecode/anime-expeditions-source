local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

--[[
    Oppression

    Enemies afflicted take `Parameters.Potency` more damage from all sources.
    Potency is read live from the parameters table so other sources
    (e.g. UlquiorraAbility1) can modify it while the effect is active.

    Only one instance per enemy. Applying it again while active doesn't add a second one;
    the active one is strengthened instead (see Strengthen), so a weaker Oppression from one
    unit never blocks a stronger one from another (e.g. a transformed UlquiorraAbility1).
]]

type Class = typeof(setmetatable({} :: {}, StatusEffect)) & StatusEffectClass.Class

function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)

    return self
end

-- Keeps the stronger of the two: the higher potency, and permanence if either is
-- permanent. A finite duration isn't refreshed, since this one's remaining time isn't
-- tracked here
function StatusEffect.Strengthen(self: Class, params: { Potency: number?, Duration: number? })
    local parameters = self.Parameters :: any

    if params.Potency then
        parameters.Potency = math.max(parameters.Potency or 0, params.Potency)
    end

    -- The duration thread re-reads self.Duration every frame
    if params.Duration == math.huge then
        self.Duration = math.huge
        parameters.Duration = math.huge
    end
end

function StatusEffect.CanApply(self: Class): boolean
    -- A destroyed effect on a dead enemy is a cleared table; the base check rejects dead
    -- targets
    local existing = self.Target:GetStatusEffectByName(self.EffectName)
    if existing and existing.Strengthen then
        existing:Strengthen(self.Parameters :: any)
        return false
    end

    return StatusEffectClass.CanApply(self)
end

function StatusEffect.Apply(self: Class)
    StatusEffectClass.Apply(self)

    local target = self.Target
    if not target or not next(target) or not target.Alive then
        return
    end

    -- Captured so the hook never indexes a cleared self
    local parameters: any = self.Parameters
    self.Maid:Add(target:BeforeDamageTaken(function(damageInfo)
        damageInfo.Damage *= 1 + (parameters.Potency or 0)
    end))
end

function StatusEffect.Destroy(self: Class)
    StatusEffectClass.Destroy(self)
end

return StatusEffect
