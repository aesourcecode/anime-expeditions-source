local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local parameters = scope:KeyOf(Dependencies.GameState, "Parameters")
    local gamemode = scope:KeyOf(parameters, "Gamemode")
    local difficulty = scope:KeyOf(parameters, "Difficulty")

    local baseHealth = scope:KeyOf(Dependencies.GameState, "BaseHealth")
    local baseShield = scope:KeyOf(Dependencies.GameState, "BaseShield")
    local maxBaseHealth = scope:KeyOf(Dependencies.GameState, "BaseMaxHealth")
    local currentWave = scope:KeyOf(Dependencies.GameState, "Wave")
    local maxWave = scope:KeyOf(Dependencies.GameState, "MaxWave")
    local enemyCount = scope:KeyOf(Dependencies.GameState, "EnemyCount")
    local sessionTime = scope:KeyOf(Dependencies.GameState, "SessionTime")
    local gameTime = scope:KeyOf(Dependencies.GameState, "GameTime")
    local endTime = scope:KeyOf(Dependencies.GameState, "EndTime")
    local gameIncrement = scope:KeyOf(Dependencies.GameState, "GameIncrement")
    local globalPlacementCap = scope:KeyOf(Dependencies.GameState, "GlobalUnitPlacementCap")
    local playerPlacementCap = scope:KeyOf(Dependencies.GamePlayerState, "TotalUnitPlacementCap")
    local totalPlacementCap = scope:Fallback(playerPlacementCap, globalPlacementCap)

    local isGlobalPlacementCap = scope:Computed(function(use)
        return use(playerPlacementCap) == nil
    end)

    local gameResistances = scope:Fallback(
        scope:KeyOf(Dependencies.GameState, "DisplayGameResistances"),
        scope:TKeyOf(Dependencies.GameState, { "GameResistances" }, {})
    )

    return {
        Parameters = parameters,
        Gamemode = gamemode,
        Difficulty = difficulty,

        GameResistances = gameResistances,

        BaseHealth = baseHealth,
        BaseShield = baseShield,
        MaxBaseHealth = maxBaseHealth,
        CurrentWave = currentWave,
        MaxWave = maxWave,
        EnemyCount = enemyCount,
        SessionTime = sessionTime,
        GameTime = gameTime,
        EndTime = endTime,
        GameIncrement = gameIncrement,
        GlobalPlacementCap = globalPlacementCap,
        IsGlobalPlacementCap = isGlobalPlacementCap,
        TotalPlacementCap = totalPlacementCap
    }
end

export type State = typeof(processor())
return processor
