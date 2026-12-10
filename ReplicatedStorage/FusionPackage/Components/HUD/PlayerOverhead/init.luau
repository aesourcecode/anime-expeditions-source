local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    OverheadGui = require(Package.Components.HUD.PlayerOverhead.OverheadGui),
    Billboards = require(Package.Components.Base.Billboards)
}

type Properties = {
    [any]: any
}
local Parameters = {
    Offset = 1.3,
    VisibleDistance = 50,
    DetailedDistance = 30
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local spectators = scope:KeyOf(Dependencies.MapState, "Spectators")
    local stableKeys = scope:StableKeys(Dependencies.PlayerOverheadData)
    local billboardStates = scope:Billboards()

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), player: Player)
        local isVisible = scope:Value(false)
        local isDetailed = scope:Value(false)

        local isSpectator = scope:KeyOf(spectators, player.UserId)
        local character = scope:PropertyOf(player, "Character")
        local rootPart = scope:ChildOf(character, "Head")
        local isHidden = scope:HasTag(character, "ModelHidden")

        local uiScale = scope:New "UIScale" {}
        local gui = scope:Computed(function(use, scope: typeof(scope))
            if use(isVisible) and not use(isSpectator) and not use(isHidden) then
                local overheadData = scope:KeyOf(Dependencies.PlayerOverheadData, player)
                local username = scope:PropertyOf(player, "Name")
                local displayName = scope:Fallback(
                    scope:AttributeOf(player, "MorphDisplayName"),
                    scope:PropertyOf(player, "DisplayName")
                )

                return scope:OverheadGui({
                    AnchorPoint = Vector2.new(0.5, 1),
                    Player = player,
                    Username = username,
                    DisplayName = displayName,
                    OverheadData = overheadData,
                    Adornee = rootPart,
                    AlwaysOnTop = false,
                    Detailed = isDetailed,
                    UIScale = uiScale
                })
            end
        end)

        billboardStates[rootPart] = {
            Gui = gui,
            UIScale = uiScale,
            Visible = isVisible,
            Detailed = isDetailed,
            Offset = Vector3.new(0, Parameters.Offset, 0),
            MaxVisibleDistance = Parameters.VisibleDistance,
            MaxDetailedDistance = Parameters.DetailedDistance
        }

        table.insert(scope, function()
            billboardStates[rootPart] = nil
        end)
        return player, gui
    end)
end
