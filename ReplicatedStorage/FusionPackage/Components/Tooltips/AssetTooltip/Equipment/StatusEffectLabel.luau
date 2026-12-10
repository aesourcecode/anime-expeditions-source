local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    TextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = StyledBlock.Properties & {
    Name: Fusion.UsedAs<string>,
    Type: Fusion.UsedAs<string>,
    Description: Fusion.UsedAs<string>,
    Source: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Animated: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Padding = UDim.new(0, 6),
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local gradient = Colors.Gradients.Cyan
    local hasName = scope:IsValid(props.Name)

    return scope:StyledBlock(Utils.merge(props, {
        Name = "",
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 1),
                PaddingBottom = UDim.new(0, 8)
            },
            Name = scope:Computed(function(use, scope: typeof(scope))
                if use(hasName) then
                    return scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 6),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 6),
                                PaddingBottom = UDim.new(0, 6)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local name = use(props.Name)
                                    local displayType = use(props.Type)
                                    local source = use(props.Source)
                                    local formattedName = Utils.color(Utils.weight(name, "ExtraBold"), Colors.White)

                                    if source then
                                        return `{source} {displayType}  {formattedName}`
                                    end
                                    return `{displayType}  {formattedName}`
                                end),
                                TextColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                                TextSize = 18,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextWrapped = true,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        },
                        Styling = scope:RoundFrame({
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 0)
                        })
                    })
                end
            end),
            Description = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Description,
                        TextSize = 18,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextWrapped = true,
                        Processors = TextProcessors.Unit
                    })
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }
        },
        Overlay = {
            props.Overlay,

            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius
            }),
            scope:Stroke({
                Thickness = 2,
                Color = Colors.Black,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
