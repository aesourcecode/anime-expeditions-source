local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

export type Properties = StyledBlock.Properties & {
    Icon: Fusion.UsedAs<string>,
    Label: Fusion.UsedAs<string>,
    Text: Fusion.UsedAs<string>,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Visible: Fusion.UsedAs<boolean>?,
    LabelContent: Fusion.Child?,
    HideLabel: Fusion.UsedAs<boolean>?,
    ShineOnChange: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 40),
    AutomaticSize = Enum.AutomaticSize.X,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 4),
    CornerRadius = UDim.new(1, 0),
    Visible = true,
    ShineOnChange = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling
    local intro = scope:Intro(12, nil, nil, props.Visible)
    local effectContainer = scope:Value()

    if props.ShineOnChange then
        local function shine()
            if not peek(props.Visible) then
                return
            end

            scope:ShineSwipe({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.75,
                BackgroundColor3 = props.Color,
                Gradient = props.Gradient,
                Lifetime = 1,
                Rotation = 0,
                CornerRadius = props.CornerRadius,
                Parent = effectContainer,
                ZIndex = 5
            })
        end
        table.insert(
            scope,
            scope:Observer(props.Text):onBind(function()
                Utils.debounceCall(0.25, false, shine)
            end)
        )
    end

    return scope:StyledBlock(Utils.merge(props, {
        Visible = true,

        [Keys.Tooltip] = scope:Switch(props.HideLabel)({
            [true] = props.Label
        }),

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = scope:Switch(props.HideLabel)({
                    Default = UDim.new(0, 12),
                    [true] = UDim.new(0, 16)
                })
            },
            scope:Icon_26px({
                Icon = props.Icon,
                ImageColor3 = props.Color,
                ImageTransparency = scope:Lerp(1, 0.25, intro),

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = props.GradientRotation
                }
            }),
            Labels = scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    props.LabelContent,

                    Text = scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 22),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = props.Text,
                        TextSize = 22,
                        TextTransparency = scope:Lerp(1, 0, intro),
                        StrokeTransparency = scope:Lerp(1, 0.35, intro),

                        [Children] = scope:StyledTextLabel({
                            Size = UDim2.fromOffset(0, 22),
                            AutomaticSize = Enum.AutomaticSize.X,
                            Text = props.Text,
                            TextSize = 22,
                            TextTransparency = scope:Lerp(1, 0.5, intro),
                            StrokeTransparency = 1,
                            TextColor3 = props.Color,
                            TextGradient = props.Gradient,
                            GradientRotation = 90,
                            GradientTransparency = NumberSequence.new(1, 0)
                        })
                    }),
                    Label = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.HideLabel) then
                            return scope:Block({
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                                LayoutOrder = 100,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 2),
                                        PaddingBottom = UDim.new(0, 2),
                                        PaddingLeft = UDim.new(0, 10),
                                        PaddingRight = UDim.new(0, 10)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromOffset(0, 16),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        Text = scope:Output(string.lower, props.Label),
                                        TextSize = 16,
                                        TextTransparency = scope:Lerp(1, 0.25, intro),
                                        StrokeTransparency = scope:Lerp(1, 0.5, intro),
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        LayoutOrder = 15
                                    })
                                }
                            })
                        end
                    end)
                }
            })
        },
        Styling = {
            effectContainer:set(scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = scope:Lerp(1, 0.65, intro),
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }),
            scope:New "Frame" {
                Size = UDim2.new(1, -10, 1, -10),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = scope:Lerp(1, 0.55, intro),
                BackgroundColor3 = Colors.Black,
                ZIndex = 10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0, 1)
                    }
                }
            },
            scope:New "ImageLabel" {
                Size = UDim2.new(1, 240, 1, 80),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = Images.SoftGlow,
                ImageColor3 = Colors.Black,
                ImageTransparency = scope:Lerp(1, 0.5, intro),
                ZIndex = -100
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                CornerRadius = props.CornerRadius,
                Transparency = scope:Lerp(1, 0.55, intro),
                ZIndex = 10
            })
        }
    }))
end
