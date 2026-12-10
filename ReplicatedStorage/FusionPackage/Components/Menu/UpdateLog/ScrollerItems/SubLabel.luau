local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 18,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local logStates = props.LogStates
            local layoutItem = scope:KeyOf(props.Layout, index)
            local text = scope:KeyOf(layoutItem, "Text")

            return scope:StyledTextLabel({
                Size = UDim2.new(1, 0, 0, 24),
                Text = text,
                TextSize = 24,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                ZIndex = 10000
            })
        end
    }
end
