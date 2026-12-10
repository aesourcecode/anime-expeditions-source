local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    StyledTextLabel = StyledTextLabel
}

export type Properties = MultiLabeledBar.Properties & StyledTextLabel.Properties & {
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?
}
local DefaultProperties: Properties = {
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Center,
    HorizontalFlex = Enum.UIFlexAlignment.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:MultiLabeledBar(Utils.merge(props, {
        Labels = {
            Utils.merge(props, {
                Size = UDim2.new(),
                AutomaticSize = Enum.AutomaticSize.XY
            })
        }
    }))
end
