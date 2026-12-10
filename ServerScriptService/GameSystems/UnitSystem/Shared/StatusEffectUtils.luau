local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)

local StatusEffectUtils = {}

function StatusEffectUtils:IsDebuff(statusName: string): boolean
    return Information.StatusEffects[statusName].Stun
end

return StatusEffectUtils
