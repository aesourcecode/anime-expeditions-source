local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 28 + 16,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local logStates = props.LogStates
            local layoutItem = scope:KeyOf(props.Layout, index)
            local text = scope:KeyOf(layoutItem, "Text")

            return scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                ZIndex = 10000,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = text,
                        TextSize = 28,
                        TextGradient = scope:Output(Utils.overlay, logStates.Gradient, Colors.White, 0.5),
                        GradientRotation = 90
                    })
                }
            })
        end
    }
end
