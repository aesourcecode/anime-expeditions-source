local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    FeedUnitPrompt = require(Package.Components.Prompts.FeedUnit),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _responses = scope:Value({})

    scope:FeedUnitPrompt({
        UnitData = scope:KeyOf(Dependencies.UnitData, "1"),
        Gradient = Colors.Gradients.Blue,

        OnConfirm = function(...)
            warn(...)
        end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
