local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local MapProcessor = require(script.Parent)
local Rules = require(game:GetService("ReplicatedStorage").Shared.FourthGateRules)
local State = require(Package.State)
local Utils = require(Package.Utils)

return function(parentScope: Fusion.Scope, props)
    local scope = Fusion.innerScope(parentScope, Fusion, State)
    local states = MapProcessor(scope, props)
    local rewards = scope:Computed(function(use)
        local result = table.clone(use(states.Rewards) or {})
        if use(states.ActName) == Rules.StageNames[Rules.StageCount] then
            table.insert(result, { Asset = Rules.RewardItem, Amount = 1, Chance = 100 })
        end
        return result
    end)
    return Utils.merge(states, {
        Rewards = rewards,
        -- Matches FourthGate.GetResistances on the server: map values, with the act's
        -- overriding per element
        EnemyResistances = scope:Computed(function(use)
            local Maps = require(game.ReplicatedStorage.Shared.Information.Maps)
            local mapName = use(states.MapName)
            local map = Maps:GetMapData(Rules.Gamemode, mapName)
            local act = Maps:GetActData(Rules.Gamemode, mapName, use(states.ActName))

            local resistances = table.clone(map and map.Resistances or {})
            for element, value in act and act.Resistances or {} do
                resistances[element] = value
            end
            return resistances
        end)
    })
end
