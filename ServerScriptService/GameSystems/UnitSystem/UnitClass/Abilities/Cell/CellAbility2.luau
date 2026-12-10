local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
    On activation:
    - This unit will reset back to Imperfect form
    - Permanently increase its own damage by {1}%
    - Permanently increase its own range by {2}% (Capacity: {3}%)
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    if not unit.CellPermanentBuffs then
        unit.CellPermanentBuffs = {}
    end

    local resetCount = unit:GetAttribute("ResetCount") or 0
    unit:SetAttribute("ResetCount", resetCount + 1)
    unit:ResetTransformation()
    unit:GetSignal("AbilityTransformationReset"):Fire()

    unit.Perfect = false
    unit.SemiPerfect = false

    local buffs = {
        Damage = {
            Value = parameters[1] and parameters[1] / 100 or 0.1
        },

        Range = {
            Value = parameters[2] and parameters[2] / 100 or 0.1,
            Cap = parameters[3] and parameters[3] / 100 or 0.2
        }
    }

    for statName, buffData in buffs do
        local buffValue = buffData.Value
        local buffCap = buffData.Cap or math.huge

        local resetCount = unit:GetAttribute("ResetCount")
        local newValue = math.min(buffCap, buffValue * resetCount)

        if not unit.CellPermanentBuffs[statName] then
            unit.CellPermanentBuffs[statName] = unit:ApplyBuff(unit, {
                Stat = statName,
                Type = "Multiply",
                Value = newValue,
                SourceText = "$" .. script.Name
            })
        elseif unit.CellPermanentBuffs[statName]:GetValue() ~= newValue then
            unit.CellPermanentBuffs[statName]:SetValue(newValue)
        end
    end
end

return Ability
