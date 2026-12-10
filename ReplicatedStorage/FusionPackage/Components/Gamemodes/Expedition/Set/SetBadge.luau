local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
}

type Properties = StyledBlock.Properties & SetProcessor.Properties & {
    SetStates: SetProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(52, 52),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(1, 0),
    Padding = UDim.new(0, 18)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local setStates: SetProcessor.State = props.SetStates or scope:SetProcessor(props)

    -- Styling
    local _intro = scope:Intro(12)
    local brightGradient = scope:Output(Utils.overlay, setStates.Gradient)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:Image({
                Size = UDim2.fromOffset(48, 48),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = setStates.Icon,
                ImageGradient = brightGradient,
                GradientRotation = 45,
                ImageColor3 = scope:Switch(setStates.IsActive)({
                    Default = Colors.Gray,
                    [true] = Colors.White
                }),
                ZIndex = 10
            })
        },
        Styling = {
            scope:Frame({
                Size = UDim2.new(1, 0, 1, 0),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = scope:Switch(setStates.IsActive)({
                    Default = 0.25,
                    [true] = 0
                }),
                BackgroundColor3 = scope:Switch(setStates.IsActive)({
                    Default = Colors.Black,
                    [true] = Colors.LightGray
                }),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = setStates.Gradient,
                        Rotation = 45
                    },
                    scope:Stroke({
                        Thickness = 4,
                        Inset = 4,
                        Color = Colors.White,
                        Transparency = scope:Switch(setStates.IsActive)({
                            Default = 0.9,
                            [true] = 0.5
                        }),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = brightGradient,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 0.75),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            Rotation = 45
                        }
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Color = Colors.Black,
                        Transparency = 0.25,
                        CornerRadius = props.CornerRadius
                    }),
                    ActiveShine = scope:Computed(function(use, scope: typeof(scope))
                        if use(setStates.IsActive) then
                            return scope:Stroke({
                                Thickness = 3,
                                Inset = 3,
                                Color = Colors.White,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius,
                                ZIndex = 10,

                                [Children] = scope:GradientShine({
                                    Color = brightGradient,
                                    Rotation = 45,
                                    Interval = 1,
                                    Speed = 0.5
                                })
                            })
                        end
                    end)
                }
            })
        },
        Overlay = {
            scope:BlackBlock({
                Position = UDim2.new(1, 4, 1, 4),
                AnchorPoint = Vector2.one,
                BackgroundTransparency = 0,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                CornerRadius = props.CornerRadius,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = setStates.UpgradeCount,
                        TextSize = 18,
                        TextTransparency = 0,
                        StrokeTransparency = 0.5,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                },
                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
        }
    }))
end
