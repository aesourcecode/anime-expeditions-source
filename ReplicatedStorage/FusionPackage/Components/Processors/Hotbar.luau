local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local hotbarData = Dependencies.HotbarState

    return {
        Slots = scope:KeyOf(hotbarData, "Slots"),
        MaxSlots = scope:KeyOf(hotbarData, "MaxSlots"),
        SlotLevels = scope:KeyOf(hotbarData, "SlotLevels"),
        PlacementAllowed = scope:KeyOf(hotbarData, "PlacementAllowed"),
        UnitManagement = scope:KeyOf(hotbarData, "UnitManagement"),
        HideHitboxIndicator = scope:KeyOf(hotbarData, "HideHitboxIndicator"),
        HideRangeIndicator = scope:KeyOf(hotbarData, "HideRangeIndicator"),
        Priority = scope:KeyOf(hotbarData, "Priority")
    }
end
