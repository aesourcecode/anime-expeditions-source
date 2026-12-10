local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope, gameUnitId: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State)

    local gameUnitData = scope:KeyOf(Dependencies.GameUnits, gameUnitId)
    local unitGameId = scope:KeyOf(gameUnitData, "GameID")
    local playerGameId = scope:KeyOf(Dependencies.GamePlayerState, "GameID")
    local unitAsset = scope:KeyOf(gameUnitData, "UnitData", "Asset")
    local archetype =
        scope:Fallback(scope:KeyOf(gameUnitData, "Archetype"), scope:KeyOf(Dependencies.Assets, unitAsset, "Archetype"))
    local adjustment = scope:KeyOf(Dependencies.GameState, "ArchetypeDamageAdjustments", archetype)

    -- Display only: combat already includes this adjustment in Unit.GetDamage.
    return scope:Computed(function(use)
        local gameId = use(unitGameId)
        if not gameId or gameId ~= use(playerGameId) then
            return
        end

        local value = use(adjustment)
        if type(value) ~= "number" or value == 0 then
            return
        end

        return {
            Stat = use(archetype),
            Type = "Add",
            Value = value,
            Source = "Expedition Encounters"
        }
    end)
end
