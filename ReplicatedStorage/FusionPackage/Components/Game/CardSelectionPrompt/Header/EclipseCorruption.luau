local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AnvilDecal = require(Package.Components.Decals.AnvilDecal),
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
    DisplayStack: Fusion.UsedAs<boolean>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    ZIndex = -10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: GameUpgradeProcessor.State = props.UpgradeStates
    local buttonStates: ButtonStates.State = props.ButtonStates
    local alignment = scope:TKeyOf(upgradeStates.Data, { "MeterType" }, "Neutral")

    -- Styling
    local intro = props.Intro or scope:Intro(8)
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

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.new(1, 0, 0, 200),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, -12),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            Text = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 10,

                [Children] = {
                    Name = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = upgradeStates.Name,
                        TextSize = 28,
                        TextGradient = Colors.Gradients.White,
                        GradientRotation = 90,
                        TextXAlignment = Enum.TextXAlignment.Center
                    }),
                    Alignment = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Output(string.format, "%s Upgrade", alignment),
                        TextSize = 18,
                        TextGradient = brightGradient,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 20
                    })
                }
            })
        },
        Overlay = {
            Stacks = scope:Computed(function(use, scope: typeof(scope))
                local stack = use(upgradeStates.Stack) or 0
                if not use(props.DisplayStack) or not use(upgradeStates.IsStackable) or stack <= 1 then
                    return
                end

                return scope:DarkTag({
                    Position = UDim2.new(1, -12, 0, 12),
                    AnchorPoint = Vector2.xAxis,
                    Text = scope:Output(string.format, "%ix", upgradeStates.Stack),
                    TextSize = 18,
                    VerticalPadding = UDim.new(0, 4),
                    HorizontalPadding = UDim.new(0, 12)
                })
            end)
        },
        Styling = {
            Eclipse = scope:Image({
                Size = UDim2.fromOffset(170, 170),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = "rbxassetid://93357427308067",
                ImageGradient = scrollingGradient,
                GradientRotation = 90,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 5
            }),
            Sword = scope:Image({
                Size = UDim2.fromOffset(104, 240),
                Position = scope:Lerp(UDim2.fromScale(0.5, 0), UDim2.fromScale(0.5, 0.45), intro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = scope:Lerp(0, 30, buttonStates.HoverSelectionSpring),
                Image = "rbxassetid://85298601458530",
                ImageGradient = scrollingGradient,
                GradientRotation = 90,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 10
            }),
            LeftWing = scope:Image({
                Size = UDim2.fromOffset(84, 148),
                Position = scope:Lerp(UDim2.fromScale(0.5, 0.55), UDim2.fromScale(0.3, 0.55), intro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = "rbxassetid://98687525198693",
                ImageGradient = scrollingGradient,
                GradientRotation = 90,
                ScaleType = Enum.ScaleType.Fit
            }),
            RightWing = scope:Image({
                Size = UDim2.fromOffset(84, 148),
                Position = scope:Lerp(UDim2.fromScale(0.5, 0.55), UDim2.fromScale(0.7, 0.55), intro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = "rbxassetid://98687525198693",
                ImageGradient = scrollingGradient,
                GradientRotation = 90,
                ImageWidth = 168,
                ImageHeight = 296,
                MirrorXAxis = true,
                ScaleType = Enum.ScaleType.Fit
            }),
            LeftDivider = scope:Image({
                Size = UDim2.fromOffset(25, 180),
                Position = UDim2.new(0, 2, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                Image = "rbxassetid://123797381272988",
                ImageGradient = scrollingGradient,
                GradientRotation = 90,
                ImageWidth = 50,
                ImageHeight = 360,
                ScaleType = Enum.ScaleType.Fit
            }),
            RightDivider = scope:Image({
                Size = UDim2.fromOffset(25, 180),
                Position = UDim2.new(1, -2, 0.5, 0),
                AnchorPoint = Vector2.new(1, 0.5),
                Image = "rbxassetid://123797381272988",
                ImageGradient = scrollingGradient,
                GradientRotation = 90,
                ImageWidth = 50,
                ImageHeight = 360,
                ScaleType = Enum.ScaleType.Fit
            }),
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                ClipsDescendants = true,

                [Children] = {
                    scope:Stroke({
                        Size = UDim2.fromOffset(220, 220),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        CornerRadius = UDim.new(1, 0),
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = 0.75,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient,
                            Rotation = 45
                        }
                    })
                }
            }),

            scope:SoftGlow({
                Size = UDim2.fromScale(2, 2),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageColor3 = Colors.White,
                ImageTransparency = 0.5,
                ZIndex = -10,

                [Children] = scope:New "UIGradient" {
                    Color = scrollingGradient,
                    Rotation = 45
                }
            }),
            scope:Shine({
                Size = UDim2.fromScale(1.5, 1.5),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Gradient = scrollingGradient,
                GradientRotation = 45,
                Transparency = scope:Lerp(1, 0.25, buttonStates.HoverSelectionSpring),
                ZIndex = -10,

                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
        }
    }))
end
