local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Wind = require(Package.Components.Decals.Wind),
    GoldenCompass = require(Package.Components.Decals.GoldenCompass),
    MapIsland = require(Package.Components.Decals.MapIsland),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

type Properties = {
    TeleportData: Fusion.UsedAs<{
        MapName: string,
        ActName: string,
        Gamemode: string,
        Difficulty: string
    }>,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local mapStates = scope:QueueDataProcessor(props.TeleportData)
    local hasPreviewArt = scope:IsValid(mapStates.PreviewArt)
    local hasStage = scope:IsValid(mapStates.ActName)

    -- Styling
    local outro = scope:Intro(25, 1, 3)
    local intro = scope:Intro(8, 0.5, 0.1)
    local dampenedIntro = scope:Intro(12, 1, 0.1)

    local alpha = scope:Lerp(intro, 0, outro)
    local dampenedAlpha = scope:Lerp(dampenedIntro, 0, outro)
    local transparency = scope:Lerp(1, 0, alpha)
    local deviceScale = scope:DeviceScale()

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = scope:Lerp(1, 0.5, dampenedAlpha),
        BackgroundColor3 = Colors.Black,
        Parent = props.Parent,

        [Children] = {
            scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 560),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = scope:Lerp(-45, 0, dampenedIntro),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = scope:Lerp(UDim.new(0, 64), UDim.new(0, 8), dampenedIntro),

                Content = {
                    scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = transparency,
                        LayoutOrder = -10,

                        [Children] = {
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.25, 0),
                                    NumberSequenceKeypoint.new(0.75, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                })
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 120),
                                PaddingRight = UDim.new(0, 120),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            Gamemode = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = mapStates.GamemodeDisplayName,
                                TextSize = 28,
                                TextGradient = mapStates.GamemodeGradient,
                                TextTransparency = transparency,
                                StrokeTransparency = transparency,
                                StrokeThickness = 4,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    }),
                    MapName = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Switch(hasStage)({
                            [false] = mapStates.DisplayName,
                            [true] = mapStates.Label
                        }),
                        TextSize = 48,
                        TextGradient = Colors.Gradients.White,
                        TextTransparency = transparency,
                        StrokeTransparency = transparency,
                        StrokeThickness = 4,
                        LayoutOrder = 10
                    }),
                    WindLabel = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 20,
                        ZIndex = -10,

                        Content = {
                            Difficulty = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Position = scope:Lerp(UDim2.new(0.5, 0, 0.5, 32), UDim2.new(0.5, 0, 0.5, 80), alpha),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Text = mapStates.DifficultyLabel,
                                TextSize = 28,
                                TextGradient = mapStates.DifficultyGradient,
                                TextTransparency = transparency,
                                StrokeTransparency = transparency,
                                StrokeThickness = 4,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            DifficultySkulls = scope:Computed(function(use, scope: typeof(scope))
                                if use(mapStates.Gamemode) == "Expedition" then
                                    local difficultyLevel =
                                        scope:Fallback(scope:KeyOf(props.TeleportData, "DifficultyLevel"), 0)
                                    local input = scope:Output(table.create, difficultyLevel, true)

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                        [Children] = scope:ForPairs(
                                            input,
                                            function(use, scope: typeof(scope), index: number)
                                                return index,
                                                    scope:Icon_26px({
                                                        Size = UDim2.fromOffset(32, 32),
                                                        Icon = Images.Icons_26px.Skull,
                                                        ImageTransparency = transparency,
                                                        ImageGradient = mapStates.DifficultyGradient,
                                                        GradientRotation = 90,
                                                        LayoutOrder = 10
                                                    })
                                            end
                                        )
                                    })
                                end
                            end)
                        },
                        Styling = scope:Block({
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = scope:Lerp(UDim.new(0, -64), UDim.new(0, 24), dampenedAlpha),

                            [Children] = {
                                scope:Wind({
                                    Size = UDim2.new(0, 800, 0, 80),
                                    ImageGradient = mapStates.DifficultyGradient,
                                    ImageTransparency = transparency,
                                    MirrorXAxis = true
                                }),
                                scope:Wind({
                                    Size = UDim2.new(0, 800, 0, 80),
                                    ImageGradient = mapStates.DifficultyGradient,
                                    ImageTransparency = transparency
                                })
                            }
                        })
                    })
                },
                Styling = {
                    PreviewArt = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPreviewArt) then
                            return scope:MapIsland({
                                Size = scope:Lerp(UDim2.fromScale(0.7, 0.7), UDim2.fromScale(1, 1), alpha),
                                Position = UDim2.fromScale(0.5, 0.45),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                MapStates = mapStates,
                                ImageColor3 = Colors.Black,
                                ImageTransparency = transparency,
                                ScaleType = Enum.ScaleType.Fit,

                                [Children] = {
                                    scope:New "UIScale" {
                                        Scale = scope:Lerp(0.5, 1, dampenedAlpha)
                                    },
                                    scope:MapIsland({
                                        Size = UDim2.new(1, -8, 1, -8),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        MapStates = mapStates,
                                        ImageColor3 = scope:Lerp(Colors.White, Colors.Gray, dampenedAlpha),
                                        ImageTransparency = transparency,
                                        ScaleType = Enum.ScaleType.Fit,

                                        [Children] = scope:MapIsland({
                                            Size = UDim2.fromScale(1, 1),
                                            MapStates = mapStates,
                                            ImageTransparency = transparency,
                                            ScaleType = Enum.ScaleType.Fit,

                                            [Children] = scope:ShineSwipeGradient({
                                                Lifetime = 3,
                                                Rotation = -90,
                                                Delay = 0.25
                                            })
                                        })
                                    })
                                }
                            })
                        end
                    end),
                    Backup = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasPreviewArt) then
                            return {
                                scope:GoldenCompass({
                                    Size = scope:Lerp(UDim2.fromOffset(160, 160), UDim2.fromOffset(320, 320), alpha),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    Rotation = scope:Lerp(180, 0, alpha),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageColor3 = Colors.LightGray,
                                    ImageTransparency = transparency
                                }),
                                scope:Shine({
                                    Size = UDim2.fromScale(1, 1),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Gradient = Colors.Gradients.Gold,
                                    Transparency = scope:Lerp(1, 0.5, dampenedAlpha),
                                    ZIndex = -10,

                                    [Children] = scope:New "UIAspectRatioConstraint" {}
                                })
                            }
                        end
                    end)
                },
                Overlay = scope:SparkleRing({
                    Size = UDim2.fromScale(0.8, 0.8),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Gradient = mapStates.GamemodeGradient,
                    GradientRotation = 45,
                    ImageTransparency = 0.25,
                    Delay = 0.1,
                    ZIndex = 5
                }),
                [Children] = scope:New "UIScale" {
                    Scale = deviceScale
                }
            }),
            BlackStrip = scope:New "Frame" {
                Size = scope:Lerp(
                    UDim2.fromScale(0.8, 0),
                    scope:Computed(function(use, scope: typeof(scope))
                        local deviceScale = use(deviceScale)
                        return UDim2.new(1, 0, 0, deviceScale * 200)
                    end),
                    alpha
                ),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Lerp(1, 0.25, alpha),
                ZIndex = -100,

                [Children] = {
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.5, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }

                    -- scope:New "Frame" { Size = scope:Computed(function(use, scope:
                    -- typeof(scope)) local deviceScale = use(deviceScale) return
                    -- UDim2.new(1, 0, 0, deviceScale * 3) end), Position =
                    -- scope:Computed(function(use, scope: typeof(scope)) local
                    -- deviceScale = use(deviceScale) return UDim2.new(0, 0, 0,
                    -- deviceScale * 3) end), BackgroundTransparency = 0.9,

                    --  [Children] = scope:New "UIGradient" { Transparency =
                    --  NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
                    --  NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1,
                    --  1), }), }, }, scope:New "Frame" { Size =
                    --  scope:Computed(function(use, scope: typeof(scope)) local
                    --  deviceScale = use(deviceScale) return UDim2.new(1, 0, 0,
                    --  deviceScale * 3) end), Position = scope:Computed(function(use,
                    --  scope: typeof(scope)) local deviceScale = use(deviceScale) return
                    --  UDim2.new(0, 0, 1, -deviceScale * 3) end), AnchorPoint =
                    --  Vector2.yAxis, BackgroundTransparency = 0.9,

                    --  [Children] = scope:New "UIGradient" { Transparency =
                    --  NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
                    --  NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1,
                    --  1), }), }, },
                }
            }
        }
    }
end
