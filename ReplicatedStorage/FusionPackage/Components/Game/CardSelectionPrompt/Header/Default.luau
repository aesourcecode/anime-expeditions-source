local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    DarkTag = require(Package.Components.Labels.DarkTag),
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
    DisplayStack: Fusion.UsedAs<boolean>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    ZIndex = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: GameUpgradeProcessor.State = props.UpgradeStates
    local buttonStates: ButtonStates.State = props.ButtonStates
    local hasStacks = scope:Computed(function(use)
        local stack = use(upgradeStates.Stack) or 0
        if use(props.DisplayStack) then
            return use(upgradeStates.IsStackable) == true and stack > 1
        end
        return stack > 0
    end)

    -- Styling
    local intro = props.Intro or scope:Intro(12)
    local gradient = upgradeStates.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)
    local hasStars = scope:IsGreaterThan(upgradeStates.Stars, 0)

    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })
    local brightScrollingGradient = scope:ScrollingGradient({
        ColorSequence = brightGradient,
        Keypoints = 5
    })

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            Stars = scope:Computed(function(use, scope: typeof(scope))
                if use(hasStars) then
                    local stars = scope:Output(table.create, upgradeStates.Stars, true)

                    return scope:StyledBlock({
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, -4),
                        LayoutOrder = -20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:ForPairs(scope:StableKeys(stars), function(use, scope: typeof(scope), index: number)
                                return index,
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Sparkle,
                                        ImageGradient = brightScrollingGradient,
                                        GradientRotation = 45
                                    })
                            end)
                        },
                        Styling = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = UDim.new(1, 0)
                                }
                            },
                            scope:Stroke({
                                Thickness = 4,
                                CornerRadius = UDim.new(1, 0)
                            }),
                            scope:Stroke({
                                Thickness = 2,
                                Color = Colors.DarkGray,
                                CornerRadius = UDim.new(1, 0)
                            })
                        }
                    })
                end
            end),
            Icon = scope:StyledBlock({
                ZIndex = -10,

                Content = scope:Image({
                    Size = scope:Lerp(
                        UDim2.fromOffset(320, 320),
                        scope:Lerp(
                            UDim2.fromOffset(112, 112),
                            UDim2.fromOffset(128, 128),
                            buttonStates.HoverSelectionSpring
                        ),
                        intro
                    ),
                    Image = upgradeStates.Icon,
                    ImageGradient = scope:Switch(buttonStates.Selected)({
                        [false] = scrollingGradient,
                        [true] = brightScrollingGradient
                    }),
                    GradientRotation = 45
                }),
                Styling = {
                    scope:SoftGlow({
                        Size = UDim2.fromScale(3, 3),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageColor3 = Colors.Black,
                        ZIndex = -10
                    }),
                    scope:Shine({
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = scrollingGradient,
                        GradientRotation = 45,
                        Transparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring)
                    }),
                    scope:SparkleDecal({
                        Position = UDim2.fromScale(0.25, 0.5),
                        AnchorPoint = scope:Lerp(
                            Vector2.new(0.5, 0.5),
                            Vector2.new(1, 0.5),
                            buttonStates.HoverSelectionSpring
                        ),
                        ImageTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring),
                        MirrorYAxis = true,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient,
                            Rotation = 45
                        }
                    }),
                    scope:SparkleDecal({
                        Position = UDim2.fromScale(0.75, 0.5),
                        AnchorPoint = scope:Lerp(
                            Vector2.new(0.5, 0.5),
                            Vector2.new(0, 0.5),
                            buttonStates.HoverSelectionSpring
                        ),
                        ImageTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring),
                        MirrorXAxis = true,
                        MirrorYAxis = true,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient,
                            Rotation = 45
                        }
                    }),
                    scope:DivinityOutline({
                        Size = scope:Lerp(
                            UDim2.fromScale(1, 1),
                            UDim2.fromScale(1.75, 1.75),
                            buttonStates.HoverSelectionSpring
                        ),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageTransparency = scope:Lerp(1, 0.5, buttonStates.HoverSelectionSpring),

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = brightScrollingGradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    })
                },
                Overlay = {
                    Stacks = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasStacks) then
                            return scope:DarkTag({
                                Position = UDim2.new(1, -8, 1, -8),
                                AnchorPoint = Vector2.one,
                                Text = scope:Output(string.format, "%ix", upgradeStates.Stack),
                                TextSize = 18,
                                VerticalPadding = UDim.new(0, 4),
                                HorizontalPadding = UDim.new(0, 12)
                            })
                        end
                    end)
                }
            }),
            Text = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    Name = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = upgradeStates.Name,
                        TextSize = 24,
                        -- TextGradient = scrollingGradient, GradientRotation = 0,
                        TextTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSelectionSpring),
                        TextXAlignment = Enum.TextXAlignment.Center
                    }),
                    Sets = scope:Computed(function(use, scope: typeof(scope))
                        if use(upgradeStates.HasSets) then
                            local isPreviewing = scope:And(
                                scope:Not(props.Confirmed, scope:IsGreaterThan(upgradeStates.Stack, 0)),
                                buttonStates.HoveringOrSelected
                            )

                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                Wraps = true,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:StableKeys(upgradeStates.Sets),
                                        function(use, scope: typeof(scope), index: number)
                                            return index,
                                                scope:SetLabel({
                                                    Set = scope:KeyOf(upgradeStates.Sets, index),
                                                    IsPreviewing = isPreviewing,
                                                    LayoutOrder = index
                                                })
                                        end
                                    )
                                }
                            })
                        end
                    end)
                    -- Rarity = scope:StyledTextLabel { Size = UDim2.fromScale(1, 0),
                    -- AutomaticSize = Enum.AutomaticSize.Y, Text =
                    -- scope:Output(string.format, "%s Card", upgradeStates.Rarity),
                    -- TextSize = 20, TextGradient = brightScrollingGradient,
                    -- GradientRotation = 0, TextXAlignment = Enum.TextXAlignment.Center,
                    -- TextWrapped = true, FontFace = Font.fromName("Montserrat",
                    -- Enum.FontWeight.ExtraBold), LayoutOrder = 20, },
                }
            })
        },
        Styling = scope:RoundFrame({
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.25,
            CornerRadius = props.CornerRadius,
            CornerPosition = Vector2.new(0.5, 0)
        })
    }))
end
