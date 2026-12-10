local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

local ScriptStatusEffectName = script.Name

type Class = typeof(setmetatable({} :: {}, StatusEffect)) & StatusEffectClass.Class

function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)

    return self
end

function StatusEffect.Apply(self: Class)
    StatusEffectClass.Apply(self)

    if self.Target and self.Target.Alive then
        self.Target:MakeUntargetable()
    end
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

    target:MakeTargetable()
end

return StatusEffect
