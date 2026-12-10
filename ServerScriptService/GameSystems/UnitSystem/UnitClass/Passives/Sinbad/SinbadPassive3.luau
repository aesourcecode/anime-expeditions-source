local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
While active:
- Increase Damage by {1}%
- Attacks apply $Freeze
- This unit auto targets the boss

After $Freeze effect wears off:
- Permanently slow the enemy by {2}% (Can’t stack)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local slowMulti = parameters[2] and parameters[2] / 100 or 0.1

    local isActive = false
    local modeMaid = Maid.new()
    maid:Add(modeMaid)

    local function startPassive()
        modeMaid:Destroy()
        isActive = true

        modeMaid:Add(unit:ApplyBuff(unit, {
            Value = damageMulti,
            Stat = "Damage",
            Type = "Multiply",
            SourceText = "$" .. script.Name
        }))

        modeMaid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
            local enemy = damageInfo.Enemy
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            local newEffect = unit:ApplyStatusEffect(enemy, "Freeze")
            if not newEffect then
                return
            end

            modeMaid:Add(newEffect.Ended:Once(function()
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end
                if enemy.SinbadSlowed then
                    return
                end
                enemy:AddDebuff("Speed", slowMulti)
                enemy.SinbadSlowed = true
            end))
        end))

        modeMaid:Add(function()
            isActive = false
        end)

        unit:Transform({ TransformationName = "SinbadFox" })
        modeMaid:Add(function()
            unit:ResetTransformation()
        end)

        local oldPriority = unit:GetTargetPriority()
        unit:SetTargetPriority("Boss")
        unit:LockTargetPriority()

        modeMaid:Add(function()
            unit:UnlockTargetPriority()
            unit:SetTargetPriority(oldPriority or "First")
        end)
    end

    maid:Add(unit.AttributeChanged:Connect(function(attributeName, newValue)
        if attributeName ~= "HaveBossInRange" then
            return
        end

        if not newValue then
            modeMaid:Destroy()
            return
        end

        if not isActive then
            startPassive()
        end
    end))
end
