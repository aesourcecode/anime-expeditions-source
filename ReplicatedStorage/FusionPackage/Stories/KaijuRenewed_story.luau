local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local Components = {
    EventView = require(Package.Components.Menu.EventView),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    scope:New "ScreenGui" {
        Name = "KaijuRenewedPreview",
        ScreenInsets = Enum.ScreenInsets.None,
        ClipToDeviceSafeArea = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = target,
        [Children] = scope:EventView({ Event = "KaijuEvent", Preview = true })
    }
    scope:TooltipController({})
    return function()
        scope:doCleanup()
    end
end
