local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 28,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local layoutItem = scope:KeyOf(props.Layout, index)

            local text = scope:KeyOf(layoutItem, "Text")
            local icon = scope:KeyOf(layoutItem, "Icon")
            local gradient = scope:KeyOf(layoutItem, "Gradient")

            return scope:FlowLabel({
                Text = text,
                TextSize = 28,
                Icon = icon,
                TextGradient = gradient,
                ZIndex = 10000
            })
        end
    }
end
