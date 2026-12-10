local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    DarkTag = require(Package.Components.Labels.DarkTag),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    UnitStates: UnitProcessor.State,
    Selected: Fusion.UsedAs<boolean>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates

    return {
        Header = ""
    }
end
