local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
For every $RegularAttack from another unit in this unit's range:
- Increase this unit's damage by {1}% (Capacity: {2}%)

For every $CriticalAttack from another unit in this unit's range:
- Increase this unit's critical chance by {3}% (Capacity: {4}%)

For every $FollowUpAttack from another unit in this unit's range:
- Increase this unit's critical damage by {5}% (Capacity: {6}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damagePerHit = parameters[1] and parameters[1] / 100 or 0.01
    local damageCap = parameters[2] and parameters[2] / 100 or 0.05

    local critChancePerHit = parameters[3] or 10
    local critChanceCap = parameters[4] or 250

    local critDamagePerHit = parameters[5] or 10
    local critDamageCap = parameters[6] or 50

    local connections = {}

    local reactions = {
        {
            Stat = "Damage",
            Type = "Multiply",
            PerHit = damagePerHit,
            Cap = damageCap,

            Check = function(attackType, attackData)
                return attackType == "Default"
            end
        },

        {
            Stat = "CritChance",
            Type = "Add",
            PerHit = critChancePerHit,
            Cap = critChanceCap,

            Check = function(attackType, attackData)
                return attackData.IsCrit
            end
        },

        {
            Stat = "CritDamage",
            Type = "Add",
            PerHit = critDamagePerHit,
            Cap = critDamageCap,

            Check = function(attackType, attackData)
                return attackType == "FollowUp"
            end
        }
    }

    for _, reaction in reactions do
        reaction.Stacks = 0
    end

    local function onAttack(attackType, attackData)
        for _, reaction in reactions do
            if not reaction.Check(attackType, attackData) then
                continue
            end
            reaction.Stacks += 1

            local value = math.min(reaction.Stacks * reaction.PerHit, reaction.Cap)
            if reaction.Negative then
                value = -value
            end

            if reaction.Buff and reaction.Buff:GetValue() ~= value then
                reaction.Buff:SetValue(value)
                continue
            end

            if not reaction.Buff then
                reaction.Buff = unit:ApplyBuff(unit, {
                    Stat = reaction.Stat,
                    Type = reaction.Type,
                    Value = value,
                    SourceText = "$" .. script.Name
                })
            end
        end
    end

    local function onUnitAdded(otherUnit: UnitClass.Class)
        connections[otherUnit] = otherUnit.AttackStarted:Connect(function(skillName, attackType, attackData)
            onAttack(attackType, attackData)
        end)
    end

    local function onUnitRemoved(otherUnit: UnitClass.Class)
        if not connections[otherUnit] then
            return
        end
        connections[otherUnit]:Disconnect()
        connections[otherUnit] = nil
    end

    maid:Add(PassiveUtils:ConnectUnitAddedInRange(unit, { IncludePlacedUnits = true }, onUnitAdded))
    maid:Add(PassiveUtils:ConnectUnitRemovedInRange(unit, nil, onUnitRemoved))
    maid:Add(function()
        for _, connection in connections do
            connection:Disconnect()
        end
        table.clear(connections)
    end)
end
