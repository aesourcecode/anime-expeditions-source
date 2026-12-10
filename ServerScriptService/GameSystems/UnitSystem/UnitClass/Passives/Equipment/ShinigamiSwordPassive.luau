local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Increase Damage by {1}% for each enemy in range. (Capacity: {2}%)

    Increase Damage by 0.5% to 1% for each enemy in range. (Capacity: 15%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damagePerEnemy = unit:GetPassiveValue(parameters, 1, true, 0.5)
    local maxDamage = unit:GetPassiveValue(parameters, 2, true, 15)

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = "ShinigamiSword"
    })
    maid:Add(newZone)

    local enemiesInRange = {}
    local activeBuff

    local function updateBuff()
        local enemyCount = GeneralUtils:GetDictLength(enemiesInRange)
        local buffValue = math.min(damagePerEnemy * enemyCount, maxDamage)

        if enemyCount > 0 then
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

    maid:Add(newZone.Entered:Connect(function(enemy)
        enemiesInRange[enemy] = true
        updateBuff()

        maid[enemy] = enemy.Destroyed:Once(function()
            enemiesInRange[enemy] = nil
            maid[enemy] = nil
            updateBuff()
        end)
    end))

    maid:Add(newZone.Exited:Connect(function(enemy)
        enemiesInRange[enemy] = nil
        maid[enemy] = nil
        updateBuff()
    end))
end
