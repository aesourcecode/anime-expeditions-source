local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Title = require(Package.Components.Labels.Title),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:Title({
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Asset = "CidTitle",
        Data = {
            Season = 2
        },
        Parent = target

        -- [Children] = scope:New "UIScale" { Scale = 2, }
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
