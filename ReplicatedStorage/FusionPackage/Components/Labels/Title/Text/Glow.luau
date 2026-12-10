local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}
type Properties = TitleProcessor.Properties & {
    TitleStates: TitleProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 24),
    AutomaticSize = Enum.AutomaticSize.X,
    TextSize = 24,
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)
    local textGradient = scope:Computed(function(use, scope: typeof(scope))
        local titleBorderGradient = use(titleStates.AssetGradient) or Colors.Gradients.White
        local keypoints = {}

        for _, keypoint: ColorSequenceKeypoint in titleBorderGradient.Keypoints do
            local h, s, v = keypoint.Value:ToHSV()
            local color = Color3.fromHSV(h, s, 1)
            table.insert(keypoints, ColorSequenceKeypoint.new(keypoint.Time, color))
        end
        return ColorSequence.new(keypoints)
    end)

    return scope:GlowTextLabel(Utils.merge(props, {
        Text = scope:Fallback(titleStates.TitleText, "No Title"),
        TextGradient = textGradient
    }))
end
