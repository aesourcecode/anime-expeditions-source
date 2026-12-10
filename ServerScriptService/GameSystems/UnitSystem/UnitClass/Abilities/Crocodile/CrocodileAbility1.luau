local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
On activation:
- $CrocodilePassive1 will increase {1}% in size every {2} seconds (Capacity: {3}%}
- This unit will not $Attack whilst this ability is active.

If $CrocodileAbility1 is re-triggered before {3}% range is reached:
- $Slow enemies in $CrocodileAbility1 by {4}%
- Deal {5}% of this unit's current damage to all enemies in range

If $CrocodileAbility1 reaches {3}% range:
- $Stun enemies in $CrocodileAbility1 for {6} seconds
- Deal {7}% of this unit's current damage to all enemies in range
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local sizeIncrease = parameters[1] and parameters[1] / 100 or 0.1
    local sizeIncreaseInterval = parameters[2] or 1
    local maxSize = parameters[3] and parameters[3] / 100 or 1

    local slowMultiplier = parameters[4] and parameters[4] / 100 or 0.5
    local stunDuration = parameters[6] or 5

    local earlyDamageMultiplier = parameters[5] and parameters[5] / 100 or 0.5
    local fullDamageMultiplier = parameters[7] and parameters[7] / 100 or 1

    local passive1Zone = unit.Passive1Zone
    if not passive1Zone then
        return false
    end

    if unit.Maid.ActiveMaid then
        for _, enemy in table.clone(passive1Zone.Inside) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            unit:ApplyStatusEffect(enemy, "Slow", { SpeedScaling = slowMultiplier })
        end

        PassiveUtils:CallOnEnemiesInRange(unit, nil, function(enemy)
            unit:DamageEnemy(enemy, { Damage = unit:GetDamage() * earlyDamageMultiplier, AttackType = "Extra" })
        end)

        unit.Maid.ActiveMaid = nil

        unit:GetSignal("TogglePassive1"):Fire(true)
        return
    end

    local activeMaid = Maid.new()
    unit.Maid.ActiveMaid = activeMaid

    unit:GetSignal("TogglePassive1"):Fire(false)
    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    activeMaid:Add(function()
        unit:ClearQueuedAttacks()
        unit:ResumeAttackLoop()
    end)

    activeMaid:Add(PassiveUtils:RunInterval(unit, sizeIncreaseInterval, function()
        local oldSize = passive1Zone:GetSizeMultiplier()
        local newSize = math.min(oldSize + sizeIncrease, maxSize)
        passive1Zone:SetProperty("SizeMultiplier", newSize)
    end))

    activeMaid:Add(passive1Zone.Changed:Connect(function(propertyName, newValue)
        if propertyName ~= "SizeMultiplier" then
            return
        end
        if newValue < maxSize then
            return
        end

        for _, enemy in table.clone(passive1Zone.Inside) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            unit:ApplyStatusEffect(enemy, "Stun", { Duration = stunDuration })
        end

        PassiveUtils:CallOnEnemiesInRange(unit, nil, function(enemy)
            unit:DamageEnemy(enemy, { Damage = unit:GetDamage() * fullDamageMultiplier, AttackType = "Extra" })
        end)

        local abilityInfo = Information.Abilities:GetInfo(parameters.Ability)
        local cooldownParams = {
            Name = parameters.Ability,
            Duration = abilityInfo.Cooldown,
            Type = abilityInfo.CooldownType or "Local"
        }
        PassiveUtils:CreateCooldown(unit, cooldownParams)
        unit.Maid.ActiveMaid = nil
        unit:GetSignal("TogglePassive1"):Fire(true)
    end))

    return false
end

return Ability
