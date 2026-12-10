--[[

Fragile

An enemy afflicted with $Fragile takes +HydroIncrease more damage from $Hydro units and
from units holding the FragileBeneficiary modifier, and FlameReduction less damage from
$Flame units. A Duration of math.huge keeps it for the rest of the enemy's life.

--]]

const BaseEffect = require("@game/ServerScriptService/GameSystems/StatusEffectSystem/Components/BaseEffect")
const EnemyClass = require("@game/ServerScriptService/GameSystems/EnemySystem/EnemyClass")
const Lifetime = require("@game/ServerScriptService/GameSystems/StatusEffectSystem/Components/Lifetime")

const DEFAULT_DURATION = 4

const StatusEffect = BaseEffect.extend({})

StatusEffect.BeneficiaryModifier = "FragileBeneficiary"

export type Parameters = BaseEffect.Parameters & {
    HydroIncrease: number?,
    FlameReduction: number?
}

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class,
    HydroIncrease: number,
    FlameReduction: number
}

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    const self = BaseEffect.new(StatusEffect, enemy, params) :: Class

    self.HydroIncrease = params.HydroIncrease or 0
    self.FlameReduction = params.FlameReduction or 0

    self.Lifetime = self:Use(Lifetime.new(self.Clock, params.Duration or DEFAULT_DURATION))
    self.Lifetime.Expired:Connect(function()
        self:End()
    end)

    return self
end

function StatusEffect.GetDuration(self: Class): number
    return self.Lifetime.Duration
end

function StatusEffect.Apply(self: Class)
    BaseEffect.Apply(self)
    if not next(self) then
        return
    end

    const hydroMultiplier = 1 + self.HydroIncrease
    const flameMultiplier = 1 - self.FlameReduction

    self.Maid:Add(self.Target:BeforeDamageTaken(function(damageInfo)
        const sourceUnit = damageInfo.Unit
        const hasUnit = sourceUnit ~= nil and next(sourceUnit) ~= nil
        const element = if hasUnit then sourceUnit:GetElement() else damageInfo.Element
        const isBeneficiary = hasUnit and (sourceUnit:GetModifier(StatusEffect.BeneficiaryModifier, "Sum") or 0) > 0

        if element == "Hydro" or isBeneficiary then
            damageInfo.Damage *= hydroMultiplier
        elseif element == "Flame" then
            damageInfo.Damage *= flameMultiplier
        end
    end))
end

return StatusEffect
