local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Soul Reaper gains permanent $Buffs after attacking different enemy types:
    For each enemy type attacked:
    - Increase Damage by {1}%
    - Increase Critical Chance by {2}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageIncrease = parameters[1] and parameters[1] / 100 or 0.1
    local critIncrease = parameters[2] or 10

    local buffs = {}
    local hitData = {}

    local function updateBuffs()
        for _, buffName in { "Damage", "CritChance" } do
            local newBuffValue = #hitData * (buffName == "CritChance" and critIncrease or damageIncrease)
            if newBuffValue <= 0 then
                continue
            end

            if not buffs[buffName] then
                buffs[buffName] = unit:ApplyBuff(unit, {
                    Value = 0,
                    Stat = buffName,
                    Type = buffName == "CritChance" and "Add" or "Multiply",
                    SourceText = "$" .. parameters.Passive
                })
                maid:Add(buffs[buffName])
            end

            if buffs[buffName]:GetValue() ~= newBuffValue then
                buffs[buffName]:SetValue(newBuffValue)
            end
        end
    end

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not enemy or not enemy.Alive then
            return
        end

        local enemyType = enemy:GetTypeKey()
        if table.find(hitData, enemyType) then
            return
        end
        table.insert(hitData, enemyType)
        updateBuffs()
    end))

    maid:Add(function()
        table.clear(hitData)
    end)
end
