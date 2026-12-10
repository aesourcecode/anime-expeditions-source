local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GameModifierProcessor = require(Package.Components.Processors.GameModifier)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    ModifierStates: GameModifierProcessor.State?
}
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local modifierStates = props.ModifierStates

    return scope:StyledTextLabel({
        Size = UDim2.fromScale(1, 24 / 56),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Text = modifierStates.Value,
        TextScaled = true,
        TextGradient = scope:Output(Utils.overlay, modifierStates.Gradient),
        GradientRotation = 90,
        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
        RichText = false,
        ZIndex = 100
    })
end
