local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

type Class = typeof(setmetatable({} :: {}, StatusEffect)) & StatusEffectClass.Class

-- Constructor
function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)
    return self
end

function StatusEffect.Apply(self: Class)
    StatusEffectClass.Apply(self)
    -- self.Target:UpdatePosition(true)
end

function StatusEffect.Destroy(self: Class)
    -- if self.Target.Alive then self.Target:UpdatePosition(true) end
    StatusEffectClass.Destroy(self)
end

return StatusEffect
