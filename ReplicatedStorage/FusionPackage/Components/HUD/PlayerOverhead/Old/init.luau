local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    OverheadGui = require(Package.Components.HUD.PlayerOverhead.OverheadGui)
}

type Properties = {
    [any]: any
}
local Parameters = {
    Offset = 3,
    MaxDistance = 50
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local spectators = scope:KeyOf(Dependencies.MapState, "Spectators")
    local stableKeys = scope:StableKeys(Dependencies.PlayerOverheadData)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), player: Player)
        local overheadData = scope:KeyOf(Dependencies.PlayerOverheadData, player)
        local username = scope:PropertyOf(player, "Name")
        local displayName = scope:PropertyOf(player, "DisplayName")
        local character = scope:PropertyOf(player, "Character")
        local rootPart = scope:ChildOf(character, "Head")

        local isSpectator = scope:Computed(function(use, scope: typeof(scope))
            local spectators = use(spectators) or {}
            return spectators[player.UserId] == true
        end)

        return player,
            scope:OverheadGui({
                Username = username,
                DisplayName = displayName,
                OverheadData = overheadData,
                Adornee = rootPart,
                AlwaysOnTop = false,
                Enabled = scope:Not(isSpectator)
            })
    end)
end
