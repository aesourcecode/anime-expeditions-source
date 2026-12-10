local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Information = require(ReplicatedStorage.Shared.Information)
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

function StatusEffect.TickDamage(self: Class, tickIndex: number?): (number, boolean?)
    local effectName = self.EffectName
    local effectInfo = Information.StatusEffects.Effects[effectName]

    local _tickDamage = self:GetTickDamage()
    local target = self.Target
    if not target or not target.Alive then
        return
    end

    -- Parameters.Unbroken (with Ticks = 1): any status effect landing on the enemy
    -- recalculates its speed, so it's stopped again every frame. Removing this effect
    -- gives the enemy its speed back
    if self.Parameters.Unbroken then
        local holdThread = task.spawn(function()
            while target.Replica and next(target.Replica) and target.Alive do
                local replicaData = target.Replica.Data
                if replicaData and not replicaData.Reversed and replicaData.Speed ~= 0 then
                    target:SetSpeed(0)
                end
                task.wait()
            end
        end)

        self.Maid:Add(holdThread)
        self.Target.Maid:Add(holdThread)
        return
    end

    local thread = task.spawn(function()
        for i = 1, self.Ticks do
            if target.Replica and next(target.Replica) and target.Replica.Data and not target.Replica.Data.Reversed then
                target:SetSpeed(0)
            end
            task.wait(self.TickDuration)

            target:UpdateSpeed()
            task.wait((self.Duration / self.Ticks))
        end
    end)

    self.Maid:Add(thread)
    self.Target.Maid:Add(thread)
end

return StatusEffect
