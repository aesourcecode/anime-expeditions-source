local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When an enemy with $GowtherMark dies:
    - Summon a $GowtherDoll in front of the killed enemy. (Capacity: 1)
    - $GowtherDolls will have {2}% of Puppet's current damage as health
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local summonCap = parameters[1] or 2
    local damageMulti = parameters[2] and parameters[2] / 100 or 0.1
    local activeSummons = {}

    local function getSummonModelName()
        if unit:IsShiny() then
            return "PuppetShiny"
        end
        return "Puppet"
    end

    maid:Add(PassiveUtils:OnAttributeChanged(unit, "MakedEnemy", function(enemyId: string)
        unit.Maid.MarkedEnemyDied = nil

        local enemy: UnitClass.Enemy = Nodes.GET_ENEMY_BY_ID:InvokeSelf(enemyId)
        if not enemy then
            return
        end

        unit.Maid.MarkedEnemyDied = enemy.Died:Connect(function()
            if #activeSummons >= summonCap then
                return
            end
            local newSummon = PassiveUtils:SpawnSummonOnEnemy(unit, enemy, {
                Name = "Puppet",
                ModelName = getSummonModelName(),
                Health = unit:GetStat("Damage") * damageMulti,
                Speed = 2
            })

            if not newSummon then
                return
            end
            table.insert(activeSummons, newSummon)
            maid:Add(newSummon)

            newSummon.Maid:Add(function()
                local index = table.find(activeSummons, newSummon)
                if index then
                    table.remove(activeSummons, index)
                end
            end)
        end)
    end))

    maid:Add(function()
        unit.Maid.MarkedEnemyDied = nil
    end)
end
