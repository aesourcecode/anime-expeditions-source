local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    SetLabel = require(Package.Components.Gamemodes.Expedition.Set.SetLabel)
}

type Properties = StyledBlock.Properties & {
    UpgradeStates: GameUpgradeProcessor.State,
    ButtonStates: ButtonStates.State,
    Confirmed: Fusion.UsedAs<boolean>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: GameUpgradeProcessor.State = props.UpgradeStates
    local buttonStates: ButtonStates.State = props.ButtonStates

    -- Styling
    local stylingLayer = scope:Value()
    local overlayLayer = scope:Value()
    local intro = props.Intro or scope:Intro(12)
    local gradient = upgradeStates.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)
    local _hasStars = scope:IsGreaterThan(upgradeStates.Stars, 0)

    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })
    local brightScrollingGradient = scope:ScrollingGradient({
        ColorSequence = brightGradient,
        Keypoints = 5
    })

    -- Functions
    local function shine(transparency: number?)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = transparency or 0.25,
            Gradient = gradient,
            Rotation = 45,
            Lifetime = 1,
            CornerRadius = props.CornerRadius,
            ZIndex = -10,
            Parent = stylingLayer
        })
    end
    local function confirmEffect()
        scope:PlaySound("DefaultCardConfirm", 0.1)
        shine(0)

        scope:SparkleRing({
            Size = UDim2.fromScale(1.5, 1.5),
            Gradient = gradient,
            Enabled = true,
            ZIndex = 10,
            Parent = overlayLayer
        })
        scope:SparkleBurst({
            Size = UDim2.fromScale(3, 3),
            MinSize = 8,
            MaxSize = 48,
            Gradient = gradient,
            Lifetime = 2,
            Enabled = true,
            Count = 8,
            ZIndex = 10,
            Parent = overlayLayer,

            [Children] = scope:New "UIAspectRatioConstraint" {
                AspectRatio = 1
            }
        })
    end
    scope:Observer(buttonStates.Hovering):onChange(function()
        if peek(buttonStates.Hovering) then
            shine()
        end
    end)
    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            buttonStates.HoverSelectionSpring:addVelocity(-40)
            shine()
        end
    end)
    scope:Observer(props.Confirmed):onChange(function()
        if peek(props.Selected) and peek(props.Confirmed) then
            confirmEffect()
        end
    end)
    scope:Observer(buttonStates.Selected):onChange(function()
        if peek(buttonStates.Selected) then
            scope:PlaySound("DefaultCardSelect", 0.1)
        end
    end)

    scope:PlaySound("DefaultCardAppear", 0.1)

    return {
        Styling = {
            stylingLayer:set(scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray,
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = scrollingGradient,
                        Rotation = 45
                    },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    BackgroundGradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        -- BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = brightScrollingGradient,
                                Transparency = NumberSequence.new(0, 1),
                                Rotation = 45
                            }
                        }
                    },
                    scope:Checkered({
                        Size = UDim2.fromScale(1, 1),
                        ImageTransparency = 0.5,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),
                    scope:ShineDecal({
                        Size = UDim2.fromScale(1, 1),
                        ImageTransparency = 0,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = brightScrollingGradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    })
                }
            }),
            Glow = scope:BorderGlow({
                Size = scope:Lerp(
                    UDim2.new(1, 104, 1, 104),
                    UDim2.new(1, 120, 1, 120),
                    buttonStates.HoverSelectionSpring
                ),
                ImageTransparency = scope:Lerp(0.75, 0.5, buttonStates.SelectionSpring),
                ZIndex = -210,

                [Children] = scope:New "UIGradient" {
                    Color = scrollingGradient,
                    Rotation = 90
                }
            }),
            Selection = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Selected) then
                    return {
                        scope:Stroke({
                            Color = Colors.White,
                            Inset = 0,
                            Thickness = 8,
                            Transparency = 0,
                            CornerRadius = props.CornerRadius,
                            ZIndex = -20,

                            [Children] = scope:New "UIGradient" {
                                Color = brightScrollingGradient,
                                Rotation = 90
                            }
                        }),
                        scope:Stroke({
                            Color = Colors.White,
                            Inset = 0,
                            Thickness = 2,
                            Transparency = 0,
                            CornerRadius = props.CornerRadius,
                            ZIndex = 20,

                            [Children] = scope:GradientShine({
                                Color = scrollingGradient,
                                Speed = 0.25,
                                Interval = 0.5,
                                Rotation = 45
                            })
                        })
                    }
                end
            end),
            OuterStroke = scope:Stroke({
                Inset = 0,
                Thickness = 5,
                Transparency = 0,
                CornerRadius = props.CornerRadius
            }),
            InnerStroke = scope:Stroke({
                Color = Colors.Gray,
                Thickness = 2,
                Inset = 0,
                CornerRadius = props.CornerRadius,
                ZIndex = 10,

                [Children] = scope:New "UIGradient" {
                    Color = scrollingGradient,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.5, 0.5),
                        NumberSequenceKeypoint.new(1, 0)
                    }),
                    Rotation = 90
                }
            })
        },
        Overlay = {
            overlayLayer:set(scope:Frame({
                Size = UDim2.fromScale(1, 1),
                ZIndex = 100
            })),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.75,
                ZIndex = 90,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:GradientShine({
                        Color = scrollingGradient,
                        Speed = 0.25,
                        Interval = 1,
                        Rotation = 45
                    })
                }
            }
        }
    }
end
