local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    UnitEquipmentPrompt = require(Package.Components.Prompts.UnitEquipment)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:UnitEquipmentPrompt({
        UnitID = "8",
        SelectedCategory = "Equipment",
        SelectedIndex = 1
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
