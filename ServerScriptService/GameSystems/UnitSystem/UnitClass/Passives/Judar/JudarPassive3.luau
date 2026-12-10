local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On switching to Ice Magic:
- This unit becomes $Freeze DoT

On Attack:
- Gain {1} stack of $JudarMeter per enemy hit (Capacity: {2})

At {2} $JudarMeter stacks:
- This unit's next attack against enemies inflicted with $Freeze will shatter, unfreezing
  them and dealing {3}% additional damage in a small AoE ({4} range)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local stackPerHit = parameters[1] or 1
    local stackCapacity = parameters[2] or 10
    local stacksReq = parameters[2] or 10
    local damageMulti = parameters[3] and parameters[3] / 100 or 0.1
    local splashRange = parameters[4] or 5

    local statusEffectInfo = {}
    local newMeter = unit:GetMeter("Frostbite", {
        MaxValue = stackCapacity, -- 100
        FillGradient = "Rare",
        TooltipTitle = "Frostbite",
        DisplayName = "Frostbite",
        Hidden = true,
        Passive = parameters.Passive
    })

    -- Apply Freeze
    local function applyFreeze(enemy: UnitClass.Enemy, modeMaid: Maid.Class)
        local statusEffect = unit:ApplyStatusEffect(enemy, "Freeze", statusEffectInfo)
        if statusEffect then
            modeMaid:Add(statusEffect)
        end
    end

    -- Meter stuff
    local function handleMeter(enemy: UnitClass.Enemy)
        newMeter:Add(1)

        if newMeter:GetValue() >= newMeter:GetMaxValue() and enemy:HasStatusEffect("Freeze") then
            newMeter:Empty()

            local origin = enemy:GetCFrame()
            local attackInfo = {
                Damage = unit:GetDamage() * damageMulti,
                AttackType = "Extra"
            }
            PassiveUtils:DamageEnemiesFromPosition(unit, splashRange, origin, attackInfo)
        end
    end

    maid:Add(unit:GetSignal("ModeChanged"):Connect(function(modeName)
        if modeName ~= "Ice" then
            return
        end

        local modeMaid = Maid.new()
        unit.Maid.CurrentMode = modeMaid
        unit:SetOverridedBaseStats({ SkillName = "Skill1" })
        maid:Add(modeMaid)

        -- Show meter
        newMeter:Show()
        modeMaid:Add(function()
            if newMeter and next(newMeter) then
                newMeter:Hide()
            end
        end)

        -- Connect attack
        modeMaid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
            local enemy: UnitClass.Enemy = damageInfo.Enemy
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            -- Try apply freeze
            applyFreeze(enemy, modeMaid)

            -- Do meter stuff
            handleMeter(enemy)
        end))
    end))
end
