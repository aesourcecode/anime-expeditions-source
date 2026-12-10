local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    Billboards = require(Package.Components.Base.Billboards),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    KeyButton = require(Package.Components.Labels.Key.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Wind = require(Package.Components.Decals.Wind),
    Wheel = require(Package.Components.Decals.Wheel),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DialogueProcessor = require(Package.Components.Processors.Dialogue)
}

type Properties = {
    ProximityPrompt: ProximityPrompt,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Parent: Fusion.Child?,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 6)
}

return function(externalScope: Fusion.Scope, props: Properties)
    local scope = scoped(Fusion, State, Components)

    -- States
    local isVisible = scope:Value(true)
    local billboardStates = scope:Billboards()
    local proximityPrompt = props.ProximityPrompt

    local objectText = scope:PropertyOf(proximityPrompt, "ObjectText")
    local actionText = scope:PropertyOf(proximityPrompt, "ActionText")
    local parent = scope:PropertyOf(proximityPrompt, "Parent")
    local adornee = scope:Computed(function(use, scope: typeof(scope))
        local parent = use(parent)
        if typeof(parent) == "Instance" then
            if parent:IsA("Model") then
                return parent.PrimaryPart or parent:FindFirstChildOfClass("BasePart")
            end
            return parent
        end
    end)

    -- Styling
    local introSpeed = scope:Value(12)
    local intro = scope:Intro(introSpeed, 1, nil, isVisible)
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.BrightBlue)
    local transparency = scope:Lerp(1, 0, intro)

    local gui = scope:New "Frame" {
        Size = UDim2.fromOffset(40, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:KeyButton({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Input = "InteractPrompt",
                TextSize = 28,
                Transparency = transparency,
                CornerRadius = UDim.new(0, 4),

                [OnEvent("MouseButton1Down")] = function()
                    local input = "InteractPrompt"
                    Actions[`{input}InputAction`](true)
                end,
                [OnEvent("MouseButton1Up")] = function()
                    local input = "InteractPrompt"
                    Actions[`{input}InputAction`](false)
                end,

                [Children] = scope:New "UIScale" {
                    Scale = intro
                }
            }),
            scope:Wheel({
                Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(120, 120), intro),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageTransparency = transparency,
                IntroSpring = intro,
                ZIndex = -100,

                [Children] = scope:New "UIGradient" {
                    Color = gradient,
                    Rotation = 45
                }
            }),

            scope:StyledBlock({
                Size = UDim2.fromOffset(0, 48),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = scope:Lerp(UDim2.new(1, 32, 0.5, 0), UDim2.new(1, 8, 0.5, 0), intro),
                AnchorPoint = Vector2.new(0, 0.5),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 80)
                    },
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Fallback(actionText, "Interact"),
                        TextSize = 24,
                        TextTransparency = transparency,
                        StrokeTransparency = transparency
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(1, 8, 1, 16), UDim2.fromScale(1, 1), intro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Lerp(1, 0.15, intro),

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Parameters.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.5, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                })
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                CornerRadius = Parameters.CornerRadius,
                                Transparency = transparency,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(0, 1)
                                }
                            }),
                            scope:ShineSwipe({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = scope:Lerp(1, 0.75, intro),
                                Gradient = gradient,
                                Lifetime = 0.75,
                                Rotation = 180,
                                CornerRadius = Parameters.CornerRadius,
                                ZIndex = -10
                            })
                        }
                    }
                },
                Overlay = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        AnchorPoint = Vector2.new(0, 0.5),
                        Text = objectText,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = gradient,
                            Keypoints = 3
                        }),
                        TextTransparency = transparency,
                        StrokeTransparency = transparency,
                        GradientRotation = 0,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextSize = 18
                    })
                }
            })
        }
    }

    billboardStates[adornee] = {
        Gui = gui,
        Visible = scope:Value(),
        Detailed = scope:Value(),
        MaxVisibleDistance = math.huge,
        DisableScaling = true
    }

    table.insert(
        scope,
        proximityPrompt.Triggered:Connect(function()
            intro:setPosition(1)
            intro:addVelocity(15)
        end)
    )

    table.insert(externalScope, function()
        introSpeed:set(45)
        isVisible:set(false)
        task.delay(0.5, function()
            scope:doCleanup()
        end)
    end)

    return gui
end
