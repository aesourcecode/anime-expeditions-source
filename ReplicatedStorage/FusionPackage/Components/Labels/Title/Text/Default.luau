local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}
type Properties = TitleProcessor.Properties & {
    TitleStates: TitleProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 24),
    AutomaticSize = Enum.AutomaticSize.X,
    TextSize = 24
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)

    return scope:StyledTextLabel(Utils.merge(props, {
        Text = scope:Fallback(titleStates.TitleText, "No Title")
    }))
end
