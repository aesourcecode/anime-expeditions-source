local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DefaultTheme = require(Package.Components.Base.PrimaryButton.Themes.Default)
local Components = {
    DefaultTheme = require(Package.Components.Base.PrimaryButton.Themes.Default),
    Image = require(Package.Components.Base.Image),
    Cross = require(Package.Components.Patterns.Cross)
}

export type Properties = DefaultTheme.Properties & {
    HasDecal: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    GradientTransparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.5, 1),
        NumberSequenceKeypoint.new(1, 0)
    })
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local primaryColor = scope:KeyOf(props.Gradient, "Keypoints", 2, "Value")
    local crossColor = scope:Output(Utils.overlay, primaryColor, Colors.Black, 1)

    return {
        TextGradient = Colors.Gradients.SummerWhite,

        Styling = scope:DefaultTheme(Utils.merge(props, {
            [Children] = {
                props[Children],

                scope:Cross({
                    Size = UDim2.new(1, -6, 1, -6),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageColor3 = crossColor,
                    ImageTransparency = 0.75,
                    GradientTransparency = props.GradientTransparency,
                    ZIndex = 5,

                    [Children] = scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }),
                Decal = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.HasDecal) then
                        return
                    end

                    return scope:Image({
                        Size = UDim2.new(1, -6, 1, -6),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://75348014489735",
                        ImageGradient = props.Gradient,
                        ImageTransparency = scope:Switch(props.ButtonStates.Hovering)({
                            Default = 0,
                            [true] = 0.5
                        }),
                        GradientRotation = 90,
                        ScaleType = Enum.ScaleType.Crop,
                        ZIndex = 10
                    })
                end)
            }
        }))
    }
end
