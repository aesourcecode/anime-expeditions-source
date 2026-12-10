local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Every time this unit uses an Active Ability, reduce the Active Ability cooldown by {1}% (Capacity: {2}%).
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local abilityUses = {}
    local reduction = parameters[1] and parameters[1] / 100 or 0.1
    local reductionCapacity = parameters[2] and parameters[2] / 100 or 0.1

    local function getReduction(abilityName)
        local uses = abilityUses[abilityName] or 0
        return math.min(uses * reduction, reductionCapacity)
    end

    maid:Add(unit.AbilityUsed:Connect(function(abilityName, cooldown, status)
        if status == false or typeof(status) == "string" then
            return
        end
        abilityUses[abilityName] = (abilityUses[abilityName] or 0) + 1
    end))

    maid:Add(unit:BeforeAbilityCooldownApplied(function(params)
        if params.Duration and params.Duration > 0 and params.Duration < 999_999 then
            local currentReduction = getReduction(params.Name)
            params.Duration -= (params.Duration * currentReduction)

            print(params.Duration)
            print(currentReduction)
        end
    end))
end
