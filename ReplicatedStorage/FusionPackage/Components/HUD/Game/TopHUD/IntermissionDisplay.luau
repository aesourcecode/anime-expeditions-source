local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Wheel = require(Package.Components.Decals.Wheel),
    Wind = require(Package.Components.Decals.Wind),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    GameIntermissionProcessor = require(Package.Components.Processors.GameIntermission)
}

type Properties = StyledBlock.Properties & {
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(480, 60),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates = scope:GameMapProcessor()
    local intermissionStates = scope:GameIntermissionProcessor()

    -- Styling
    local intro = scope:Intro(8, 1, 0.1, intermissionStates.IsIntermission, true)
    local outro = scope:Intro(8, 1, 1, intermissionStates.HasIntermissionEnded)
    local alpha = scope:Lerp(intro, 0, outro)
    local rotation = scope:Value(0)
    local rotationSpring = scope:Spring(rotation, 12)
    local changeSpring = scope:Spring(scope:Value(1), 12)
    local transparency = scope:Lerp(1, 0, alpha)

    local transparencyGradient = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.25, 0),
        NumberSequenceKeypoint.new(0.75, 0),
        NumberSequenceKeypoint.new(1, 1)
    })

    scope:Observer(intermissionStates.TimeLeft):onChange(function()
        local timeLeft = peek(intermissionStates.TimeLeft)
        if timeLeft and timeLeft > 0 then
            scope:PlaySound("WaveCountdown")
        end

        rotation:set(peek(rotation) + 22.5)
        changeSpring:addVelocity(10)
    end)

    scope:Observer(intermissionStates.HasIntermissionEnded):onChange(function()
        if peek(intermissionStates.HasIntermissionEnded) then
            scope:PlaySound("WaveStart")
        end
    end)

    return scope:StyledBlock(Utils.merge(
        props,
        {
            Content = {
                scope:New "UIPadding" {
                    PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(), alpha)
                },
                scope:GlowTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = scope:Switch(intermissionStates.IsIntermission)({
                        [false] = intermissionStates.Text,
                        [true] = intermissionStates.TimeLeft
                    }),
                    TextSize = scope:Switch(intermissionStates.IsIntermission)({
                        [false] = 32,
                        [true] = 56
                    }),
                    TextGradient = Colors.Gradients.White,
                    GradientRotation = 90,
                    TextTransparency = transparency,
                    StrokeTransparency = transparency,
                    StrokeThickness = scope:Switch(intermissionStates.IsIntermission)({
                        [false] = 3,
                        [true] = 4
                    })
                })
            },
            Overlay = {
                scope:GlowTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Position = scope:Lerp(UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.5, 0, 0, -16), alpha),
                    AnchorPoint = scope:Lerp(Vector2.new(0.5, 0.5), Vector2.new(0.5, 0), alpha),
                    Text = intermissionStates.Text,
                    TextSize = 24,
                    TextGradient = mapStates.GamemodeGradient,
                    GradientRotation = 90,
                    TextTransparency = scope:Lerp(1, 0, alpha),
                    StrokeTransparency = transparency,
                    StrokeThickness = 3,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    Visible = intermissionStates.IsIntermission
                })
            },
            Styling = {
                scope:Frame({
                    Size = scope:Lerp(UDim2.fromScale(0.5, 1), UDim2.fromScale(1, 1), alpha),
                    Position = scope:Lerp(UDim2.fromScale(0.5, 1), UDim2.fromScale(0.5, 0.5), alpha),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = scope:Lerp(1, 0.5, alpha),
                    BackgroundColor3 = Colors.Black,

                    [Children] = {
                        scope:New "UIGradient" {
                            Transparency = transparencyGradient
                        },
                        scope:Frame({
                            Size = UDim2.new(1, 0, 0, 3),
                            BackgroundTransparency = scope:Lerp(1, 0.5, alpha),
                            BackgroundColor3 = Colors.Black,

                            [Children] = scope:New "UIGradient" {
                                Transparency = transparencyGradient
                            }
                        }),
                        scope:Frame({
                            Size = UDim2.new(1, 0, 0, 3),
                            Position = UDim2.fromScale(0, 1),
                            AnchorPoint = Vector2.yAxis,
                            BackgroundTransparency = scope:Lerp(1, 0.5, alpha),
                            BackgroundColor3 = Colors.Black,

                            [Children] = scope:New "UIGradient" {
                                Transparency = transparencyGradient
                            }
                        }),
                        scope:Frame({
                            Size = UDim2.new(1, 0, 1, -12),
                            Position = UDim2.fromScale(0, 0.5),
                            AnchorPoint = Vector2.new(0, 0.5),
                            BackgroundTransparency = scope:Lerp(1, 0.75, alpha),
                            BackgroundColor3 = Colors.Black,

                            [Children] = scope:New "UIGradient" {
                                Transparency = transparencyGradient
                            }
                        }),
                        scope:Wind({
                            Position = UDim2.new(0, 200, 0.5, 16),
                            AnchorPoint = Vector2.new(1, 0.5),
                            ImageTransparency = transparency,
                            MirrorXAxis = true,

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = alpha
                                },
                                scope:New "UIGradient" {
                                    Color = mapStates.GamemodeGradient,
                                    Rotation = 180
                                }
                            }
                        }),
                        scope:Wind({
                            Position = UDim2.new(1, -200, 0.5, 16),
                            AnchorPoint = Vector2.new(0, 0.5),
                            ImageTransparency = transparency,

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = alpha
                                },
                                scope:New "UIGradient" {
                                    Color = mapStates.GamemodeGradient
                                }
                            }
                        }),
                        scope:Wheel({
                            Size = scope:Lerp(UDim2.new(), UDim2.fromOffset(120, 120), alpha),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Rotation = scope:Lerp(-120, rotationSpring, alpha),
                            ImageTransparency = transparency,

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = changeSpring
                                },
                                scope:New "UIGradient" {
                                    Color = mapStates.GamemodeGradient,
                                    Rotation = 90
                                }
                            }
                        })
                    }
                })
            }
        } :: Properties
    ))
end
