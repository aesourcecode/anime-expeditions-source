local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Checkered = require(Package.Components.Patterns.Checkered),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars),
    SparkleBurst = require(Package.Components.Effects.SparkleBurst),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade),
    PlayerIcon = require(Package.Components.Notifications.VoteWindow.PlayerIcon),
    FooterInputs = require(Package.Components.Tooltips.Styling.Footer.Inputs),
    SetLabel = require(Package.Components.Gamemodes.Expedition.Set.SetLabel),
    SetBonusLabel = require(Package.Components.Gamemodes.Expedition.Set.SetBonusLabel),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
}

type Properties = ButtonBase.Properties & {
    Data: Fusion.UsedAs<{}>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Index: number?,
    Players: Fusion.UsedAs<{ Player }>,
    Selected: Fusion.UsedAs<boolean>?,
    Confirmed: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(280, 400),
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local index = props.Index or 1
    local osClock = scope:OsClock(1 / 30)
    local hasPlayers = scope:IsFilled(props.Players)
    local upgradeStates = scope:GameUpgradeProcessor(props)

    -- Styling
    local styling = scope:Value()
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 20, 0.5)
    local intro = scope:Intro(6)
    local hasStars = scope:IsGreaterThan(upgradeStates.Stars, 0)

    local gradient = upgradeStates.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)

    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })
    local brightScrollingGradient = scope:ScrollingGradient({
        ColorSequence = brightGradient,
        Keypoints = 5
    })
    local maxSize = scope:Spring(
        scope:Switch(props.Selected)({
            Default = UDim2.new(1, 12, 1, 24),
            [true] = UDim2.new(1, 24, 1, 48)
        }),
        45
    )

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
            Parent = styling
        })
    end
    local function confirmEffect()
        shine(0)

        scope:SparkleRing({
            Size = UDim2.fromScale(1.5, 1.5),
            Gradient = gradient,
            Enabled = true,
            ZIndex = 10,
            Parent = button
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
            Parent = button,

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
            shine()
        end
    end)
    scope:Observer(props.Confirmed):onChange(function()
        if peek(props.Selected) and peek(props.Confirmed) then
            confirmEffect()
        end
    end)
    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            buttonStates.HoverSelectionSpring:addVelocity(-40)
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), maxSize, buttonStates.HoverSelectionSpring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local osClock = use(osClock) / 6 + index * 0.1
                    local progress = osClock % 1
                    local height = math.sin(progress * math.pi * 2) * 0.05
                    return UDim2.fromScale(0.5, 0.5 - height)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                Content = {
                    Header = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 0),
                        ZIndex = 10,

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
                                            scope:ForPairs(
                                                scope:StableKeys(stars),
                                                function(use, scope: typeof(scope), index: number)
                                                    return index,
                                                        scope:Icon_26px({
                                                            Icon = Images.Icons_26px.Sparkle,
                                                            ImageGradient = brightScrollingGradient,
                                                            GradientRotation = 45
                                                        })
                                                end
                                            )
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
                                        -- TextGradient = scrollingGradient,
                                        -- GradientRotation = 0,
                                        TextTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSelectionSpring),
                                        TextXAlignment = Enum.TextXAlignment.Center
                                    }),
                                    Sets = scope:Computed(function(use, scope: typeof(scope))
                                        if use(upgradeStates.HasSets) then
                                            local isPreviewing =
                                                scope:And(scope:Not(props.Confirmed), buttonStates.HoveringOrSelected)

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
                                    -- Rarity = scope:StyledTextLabel { Size =
                                    -- UDim2.fromScale(1, 0), AutomaticSize =
                                    -- Enum.AutomaticSize.Y, Text =
                                    -- scope:Output(string.format, "%s Card",
                                    -- upgradeStates.Rarity), TextSize = 20, TextGradient =
                                    -- brightScrollingGradient, GradientRotation = 0,
                                    -- TextXAlignment = Enum.TextXAlignment.Center,
                                    -- TextWrapped = true, FontFace =
                                    -- Font.fromName("Montserrat",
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
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:DarkGrayScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                CanvasSize = UDim2.fromScale(1, 0),
                                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.25,
                                ScrollBarBackgroundColor3 = Colors.Black,
                                ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                                StyledBlockConstructor = Components.BlackBlock,

                                Content = {
                                    Description = scope:SplitTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = upgradeStates.FormattedDescription,
                                        TextSize = 18,
                                        TextTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSelectionSpring),
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        Processors = TextProcessors.Unit,
                                        LayoutOrder = 20
                                    })
                                }
                            })
                        }
                    }),
                    scope:FooterInputs({
                        Inputs = {
                            MouseLeftButton = {
                                Text = "Select Card"
                            }
                        }
                    })
                },
                Styling = {
                    styling:set(scope:New "Frame" {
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
                            -- scope:ScrollingStars { Size = UDim2.fromScale(1, 1),
                            -- Gradient = gradient, ZIndex = 10, }, scope:ScrollingStars {
                            -- Size = UDim2.fromScale(2, 2), Gradient = gradient, ZIndex =
                            -- 10, },
                            scope:Checkered({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0.5,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                }
                            }),
                            scope:ShineDecal({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0.5,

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
                    })
                },
                Overlay = {
                    SetBonusLabels = scope:Computed(function(use, scope: typeof(scope))
                        if not use(upgradeStates.HasSets) then
                            return
                        end
                        if use(props.Confirmed) or not use(buttonStates.HoveringOrSelected) then
                            return
                        end

                        local labels = scope:ForPairs(
                            scope:StableKeys(upgradeStates.Sets),
                            function(use, scope: typeof(scope), index: number)
                                local setStates = scope:SetProcessor({
                                    Set = scope:KeyOf(upgradeStates.Sets, index)
                                })

                                return index,
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(setStates.HasBonusNextUpgrade) then
                                            return scope:SetBonusLabel({
                                                SetStates = setStates,
                                                UpgradeKey = setStates.NextBonusKey,
                                                LayoutOrder = index
                                            })
                                        end
                                    end)
                            end
                        )
                        local hasLabels = scope:Computed(function(use, scope: typeof(scope))
                            for _, label in use(labels) do
                                if use(label) ~= nil then
                                    return true
                                end
                            end
                            return false
                        end)

                        return scope:Computed(function(use, scope: typeof(scope))
                            if use(hasLabels) then
                                return scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Position = UDim2.new(0.5, 0, 0, -24),
                                    AnchorPoint = Vector2.new(0.5, 1),
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 8),

                                    Content = {
                                        -- scope:New "UIPadding" { PaddingLeft =
                                        -- UDim.new(0, 24), PaddingRight = UDim.new(0,
                                        -- 24), PaddingTop = UDim.new(0, 12),
                                        -- PaddingBottom = UDim.new(0, 12), },
                                        labels
                                    }
                                })
                            end
                        end)
                    end),
                    PlayerIcons = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPlayers) then
                            return scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.new(0.5, 0, 1, 12),
                                AnchorPoint = Vector2.new(0.5, 0),
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 2),
                                Wraps = true,
                                ZIndex = 100,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 6),
                                        PaddingRight = UDim.new(0, 6),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:ForPairs(
                                        scope:StableKeys(props.Players),
                                        function(use, scope: typeof(scope), index: number)
                                            local player = scope:KeyOf(props.Players, index)

                                            return index,
                                                scope:PlayerIcon({
                                                    Size = UDim2.fromOffset(48, 48),
                                                    Player = player,
                                                    Response = true,

                                                    [Keys.Tooltip] = false
                                                })
                                        end
                                    )
                                }
                            })
                        end
                    end),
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
                [Children] = scope:New "UIScale" {
                    Scale = scope:Lerp(1, 1, buttonStates.SelectionSpring)
                }
            })
        }
    })))
end
