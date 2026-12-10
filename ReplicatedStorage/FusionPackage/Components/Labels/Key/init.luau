local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local InputBindingProcessor = require(Package.Components.Processors.InputBinding)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    InputKeyProcessor = require(Package.Components.Processors.InputKey),
    InputBindingProcessor = require(Package.Components.Processors.InputBinding)
}

export type Properties = StyledBlock.Properties & {
    InputStates: InputBindingProcessor.State?,
    Input: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    Transparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(24, 24),
    TextSize = 16,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(0, 4)
}

return function(scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local inputStates = props.InputStates or scope:InputBindingProcessor(props.Input)
    local transparency = props.Transparency or 0
    local icon = scope:Fallback(props.Icon, inputStates.Icon)
    local hasIcon = scope:IsValid(icon)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 6),
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4)
            },
            Text = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasIcon) then
                    return scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = inputStates.KeyShortName,
                        TextSize = props.TextSize,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextTransparency = transparency,
                        StrokeTransparency = transparency
                    })
                end
            end),
            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) then
                    return scope:New "Frame" {
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local textSize = use(props.TextSize) or 16
                            return UDim2.fromOffset(textSize, textSize)
                        end),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:Sizeless({
                                [Children] = scope:New "ImageLabel" {
                                    Size = UDim2.fromScale(1.5, 1.5),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = scope:Fallback(icon, ""),
                                    ImageTransparency = transparency,
                                    ScaleType = Enum.ScaleType.Fit
                                }
                            })
                        }
                    }
                end
            end)
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(94, 94, 94),
                BackgroundTransparency = transparency,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = 3,
                Inset = 3,
                Color = Colors.White,
                Transparency = scope:Lerp(0.75, 1, transparency),
                CornerRadius = props.CornerRadius,
                ZIndex = 10
            }),
            scope:Stroke({
                Thickness = 2,
                CornerRadius = props.CornerRadius,
                Transparency = transparency
            })
        }
    }))
end
