local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Children = Fusion.Children
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped

local Components = {
    EventView = require(Package.Components.Menu.EventView),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, parentScope)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else scoped(Fusion, State, Components)
    local selectedPage = scope:Value("Home")

    scope:New "Frame" {
        Name = "KaijuEventFreshPreview",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target,
        [Children] = scope:EventView({
            Event = "KaijuEvent",
            SelectedPage = selectedPage,
            Preview = true,
            PreviewActive = true
        })
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
