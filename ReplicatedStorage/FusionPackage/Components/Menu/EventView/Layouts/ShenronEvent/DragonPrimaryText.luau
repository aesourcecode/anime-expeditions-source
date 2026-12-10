local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = StyledTextLabel.Properties & {
    GlowGradient: Fusion.UsedAs<ColorSequence>?,
    GlowTransparency: Fusion.UsedAs<number>?
}

local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    TextColor3 = Colors.Black,
    TextTransparency = 0,
    StrokeThickness = 3,
    StrokeColor = Color3.fromHex("#FCDC33"),
    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local strokeScale = scope:Computed(function(use)
        local textSize = use(props.TextSize) or Constants.TextDefaults.TextSize
        return textSize / 48
    end)

    return scope:StyledTextLabel(Utils.merge(props, {
        TextTransparency = 1,
        StrokeThickness = scope:Lerp(0, props.StrokeThickness, strokeScale),

        [Children] = scope:Sizeless({
            [Children] = {
                scope:StyledTextLabel(Utils.merge(props, {
                    Position = UDim2.new(),
                    AnchorPoint = Vector2.zero,
                    StrokeThickness = scope:Lerp(0, 1.5, strokeScale),
                    StrokeColor = Color3.fromHex("#F9FF9D")
                }))
            }
        })
    }))
end
