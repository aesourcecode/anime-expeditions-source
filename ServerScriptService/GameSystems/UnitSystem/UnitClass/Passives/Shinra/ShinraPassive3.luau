local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When $DemonHead expires:

- Detonate in a small radius
- Apply $Fire
- Deal {1}% of all stored $EnhancedBurn damage

If $DemonMeter is at capacity:

- Deal {2}% of this unit's current damage as extra damage
- Reset $DemonMeter
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local storedDamageMulti = parameters[1] and parameters[1] / 100 or 1
    local extraDamageMulti = parameters[2] and parameters[2] / 100 or 1

    maid:Add(unit:GetSignal("DemonHeadExpired"):Connect(function(
        demonHeadCFrame: CFrame,
        storedDamage: number?,
        demonMeterMaxed: boolean?
    )
        local damage = (storedDamage or 0) * storedDamageMulti

        if demonMeterMaxed then
            damage += unit:GetDamage() * extraDamageMulti
        end

        for _, enemy in
            PassiveUtils:GetEnemiesInRange(unit, {
                Range = 5,
                Origin = demonHeadCFrame
            })
        do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:ApplyStatusEffect(enemy, "Fire")

            if damage > 0 then
                unit:DamageEnemy(enemy, {
                    Damage = damage,
                    AttackType = "Extra",
                    SkillName = script.Name
                })
            end
        end

        if demonMeterMaxed then
            unit:GetSignal("ResetDemonMeter"):Fire()
        end
    end))
end
