local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Increase Damage by {1}% (Capacity: {2}%) for each enemy with $Bleed or $Mark applied to them
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local activeBuff: UnitClass.Buff? = nil
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0.05
    local damageCapacity = parameters[2] and parameters[2] / 100 or 0.1

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(newZone)

    local function getEnemiesCount()
        local totalEnemies = 0
        for _, enemy: UnitClass.Enemy in newZone.Inside do
            if enemy:HasStatusEffect("Bleed") or enemy:HasStatusEffectType("Mark") then
                totalEnemies += 1
            end
        end
        return totalEnemies
    end

    local function updateBuff()
        local totalEnemies = getEnemiesCount()
        local buffValue = math.min(damageIncrease * totalEnemies, damageCapacity)
        if totalEnemies > 0 then
            if not activeBuff then
                activeBuff = unit:ApplyBuff(unit, {
                    Stat = "Damage",
                    Type = "Multiply",
                    Value = buffValue,
                    SourceText = "$" .. script.Name,
                    HideValueChanges = true
                })
                maid:Add(activeBuff)
            elseif activeBuff:GetValue() ~= buffValue then
                activeBuff:SetValue(buffValue)
            end
        elseif activeBuff then
            activeBuff:Destroy()
            activeBuff = nil
        end
    end

    maid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
        updateBuff()
    end))
end
