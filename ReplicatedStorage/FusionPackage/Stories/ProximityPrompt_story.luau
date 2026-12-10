local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ProximityPrompt = require(Package.Components.HUD.ProximityPrompt)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:ProximityPrompt({
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        ProximityPrompt = scope:New "ProximityPrompt" {
            ObjectText = "Shopkeeper",
            ActionText = "Interact"
        },
        Parent = target
    })

    return function()
        scope:doCleanup()
    end
end
