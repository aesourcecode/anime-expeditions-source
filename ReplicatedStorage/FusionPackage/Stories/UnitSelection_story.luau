local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:UnitSelectionPrompt({
        SelectionCount = math.huge,
        Filters = {
            Rarity = "Rare"
        },
        OnSelect = function(...)
            warn(...)
        end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
