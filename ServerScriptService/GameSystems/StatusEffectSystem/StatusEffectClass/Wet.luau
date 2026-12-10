local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

local DefaultSpeedBoost = 0.15 -- 15% speed boost
local MaxStacks = 5 -- max number of wet stacks at a time, not the same as ApplyCap
local ScriptStatusEffectName = script.Name

type Class = typeof(setmetatable({} :: {}, StatusEffect)) & StatusEffectClass.Class

function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)

    self.CanStack = true
    self.EffectInfo.Stack = true

    return self
end

function StatusEffect.CanApply(self: Class)
    if self.Target:GetStatusEffectCount(ScriptStatusEffectName) >= MaxStacks then
        return false
    end
    return StatusEffectClass.CanApply(self)
end

function StatusEffect.Apply(self: Class)
    self.SpeedScaling = nil
    StatusEffectClass.Apply(self)

    if self.Target.Maid.WetSpeedBoost then -- make sure speed boost is only applied once
        return
    end

    self.Target.Maid.WetSpeedBoost = self.Target:AddDebuff("Speed", -DefaultSpeedBoost)
end

function StatusEffect.Destroy(self: Class)
    local target = self.Target
    StatusEffectClass.Destroy(self)

    if not target or not next(target) or not target.Alive then
        return
    end

    if target:HasStatusEffect(ScriptStatusEffectName) then
        return
    end

    target.Maid.WetSpeedBoost = nil
end

return StatusEffect
