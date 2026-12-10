local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    Button = require(Package.Components.Base.Button),
    Container = require(Package.Components.Base.Container),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Block = require(Package.Components.Base.Block),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    MapIslandDecal = require(Package.Components.Decals.MapIsland),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    DragonShine = require(Package.Components.Effects.DragonShine),
    ImageRain = require(Package.Components.Effects.ImageRain),
    EclipseEffect = require(Package.Components.Effects.EclipseEffect),
    UIParticles = require(Package.Components.UIParticles.UIParticles),
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = {
    Map: Fusion.UsedAs<string>?,
    Gamemode: Fusion.UsedAs<string>?,
    IsEclipsed: Fusion.UsedAs<boolean>?,
    IsGoldenHour: Fusion.UsedAs<boolean>?,
    Tags: Fusion.UsedAs<{ [string]: true }>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties: Properties = {
    Tags = {}
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates = scope:MapProcessor({
        MapName = props.Map,
        Gamemode = props.Gamemode
    })
    local orderedTags = scope:OrderedKeys(props.Tags)
    local isEclipsed = scope:TKeyOf(props.Tags, { "Eclipsed" }, false)
    local isGoldenHour = scope:TKeyOf(props.Tags, { "GoldenHour" }, false)
    local isInfernalCult = scope:TKeyOf(props.Tags, { "InfernalCult" }, false)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25, 0.5)

    local gradient = scope:Computed(function(use)
        if use(isEclipsed) then
            return ColorSequence.new(Colors.EclipseOrange)
        end
        if use(isGoldenHour) then
            return Colors.Gradients.BrightYellow
        end
        return use(props.Gradient)
    end)

    local widthGoal = scope:Value(0)
    local heightGoal = scope:Value(0)
    local widthTween = TweenInfo.new(math.random(3, 5), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
    local heightTween = TweenInfo.new(math.random(2, 6), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
    local width = scope:Tween(widthGoal, widthTween)
    local height = scope:Tween(heightGoal, heightTween)
    widthGoal:set(1)
    heightGoal:set(1)

    local decalPosition = scope:Computed(function(use, scope: typeof(scope))
        local offset = use(mapStates.PreviewArtOffset) or Vector2.zero
        return UDim2.new(0.5, offset.X, 0.4, offset.Y)
    end)

    return button:set(scope:Button({
        Size = scope:Lerp(UDim2.fromOffset(560, 560), UDim2.fromOffset(600, 600), buttonStates.Spring),
        Position = UDim2.fromScale(0.5, 1),
        AnchorPoint = Vector2.new(0.5, 1),
        Interactable = props.Interactable,
        DisableScaling = true,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        Content = {
            Content = {
                Labels = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0, 1),
                    AnchorPoint = Vector2.yAxis,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 16),
                    ZIndex = 10,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 64),
                            PaddingRight = UDim.new(0, 64)
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            BackgroundTransparency = 0.25,
                            BackgroundColor3 = Colors.Black,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 4),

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
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = mapStates.DisplayName,
                                    TextSize = 36,
                                    StrokeThickness = 5
                                }),

                                Effects = scope:Container({
                                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = -10,

                                            [Children] = {
                                                content
                                            }
                                        })
                                    end,
                                    Content = {
                                        Tags = scope:ForPairs(
                                            scope:StableKeys(orderedTags),
                                            function(use, scope: typeof(scope), index: number)
                                                local tagName = scope:KeyOf(orderedTags, index)
                                                local tagGradient = scope:Switch(tagName)({
                                                    Default = Colors.Gradients.White,
                                                    Eclipsed = Colors.Gradients.EclipseOrange,
                                                    GoldenHour = Colors.Gradients.BrightYellow,
                                                    InfernalCult = Colors.Gradients.SolidWhite
                                                })

                                                return index,
                                                    scope:StyledIconLabel({
                                                        Text = scope:Switch(tagName)({
                                                            Default = tagName,
                                                            Eclipsed = "Eclipse",
                                                            GoldenHour = "Golden Hour",
                                                            InfernalCult = "Infernal"
                                                        }),
                                                        Theme = "Outlined",
                                                        Gradient = tagGradient,
                                                        TextGradient = tagGradient,
                                                        Icon = scope:Switch(tagName)({
                                                            Eclipsed = Images.Icons_26px.Eclipse,
                                                            GoldenHour = Images.Icons_26px.Upgrade,
                                                            InfernalCult = Images.Icons_26px.Flame
                                                        })
                                                    })
                                            end
                                        )
                                    }
                                })
                            }
                        }),
                        scope:MultiLabeledBar({
                            Progress = mapStates.Completion,
                            Gradient = Colors.Gradients.BrightYellow,
                            Labels = {
                                [1] = {
                                    Text = "Completion Progress"
                                },
                                [2] = {
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local completion = use(mapStates.Completion)
                                        return `{math.round(completion * 100)}%`
                                    end)
                                }
                            },
                            LayoutOrder = 10
                        })
                    }
                })
            },

            Styling = {
                Shine = scope:Computed(function(use, scope: typeof(scope))
                    if use(buttonStates.Hovering) then
                        local intro = scope:Intro(12)

                        return scope:Shine({
                            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(2, 2), intro),
                            Position = UDim2.fromScale(0.5, 0.65),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Gradient = gradient,
                            Transparency = scope:Lerp(1, 0.25, intro),
                            StaticGradient = true,
                            TransparencyGradient = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.3, 0),
                                NumberSequenceKeypoint.new(0.7, 1),
                                NumberSequenceKeypoint.new(1, 1)
                            }),
                            GradientRotation = 90,
                            ZIndex = -100
                        })
                    end
                end),

                IsEclipsed = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isEclipsed) then
                        return
                    end

                    local intro = scope:Intro(12)

                    return {
                        scope:SoftGlow({
                            Size = UDim2.fromScale(2, 2),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageColor3 = Colors.Black,
                            ZIndex = -200
                        }),
                        scope:SoftGlow({
                            Size = UDim2.fromScale(2, 2),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageColor3 = Colors.Black,
                            ZIndex = -200
                        }),
                        scope:EclipseEffect({
                            Visible = props.Active
                        })
                    }
                end),

                IsGoldenHour = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isGoldenHour) then
                        return
                    end

                    local intro = scope:Intro(12)

                    return {
                        scope:SoftGlow({
                            Size = UDim2.fromScale(2, 2),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageColor3 = Colors.Black,
                            ZIndex = -200
                        }),
                        scope:DragonShine({
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.65),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Color = Colors.White,
                            Gradient = Colors.Gradients.BrightYellow,
                            Transparency = scope:Lerp(1, 0, intro),
                            StaticGradient = true,
                            TransparencyGradient = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.3, 0),
                                NumberSequenceKeypoint.new(0.7, 1),
                                NumberSequenceKeypoint.new(1, 1)
                            }),
                            GradientRotation = 90,
                            ZIndex = -100
                        }),
                        scope:ImageRain({
                            Image = "rbxassetid://135239612382433",
                            ParticleSize = 48,
                            ClipsDescendants = false,
                            Visible = props.Active
                        })
                    }
                end),

                IsInfernalCult = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isInfernalCult) then
                        return
                    end

                    local intro = scope:Intro(12)

                    return {
                        scope:UIParticles({
                            Preset = "Feathers"
                        }),
                        scope:UIParticles({
                            Preset = "RisingSparkles"
                        }),
                        scope:UIParticles({
                            Size = UDim2.fromScale(1.5, 1.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Preset = "Shine",
                            ZIndex = -100
                        })
                    }
                end),

                scope:SoftGlow({
                    Size = scope:Spring(
                        scope:Switch(buttonStates.Hovering)({
                            [true] = UDim2.fromScale(1.6, 1.6),
                            [false] = UDim2.fromScale(1.2, 1.2)
                        }),
                        25
                    ),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageColor3 = Colors.White,
                    ImageTransparency = scope:Spring(
                        scope:Switch(buttonStates.Hovering)({
                            [true] = 0.5,
                            [false] = 0.75
                        }),
                        25
                    ),
                    ZIndex = -50,

                    [Children] = scope:New "UIGradient" {
                        Color = gradient
                    }
                }),
                scope:MapIslandDecal({
                    Size = UDim2.fromScale(1, 1),
                    Position = decalPosition,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageColor3 = scope:Switch(isEclipsed)({
                        Default = Colors.White,
                        [true] = Colors.EclipseOrange
                    }),
                    ImageTransparency = scope:Spring(
                        scope:Switch(buttonStates.Hovering)({
                            [true] = 0,
                            [false] = 0.2
                        }),
                        25
                    ),
                    MapStates = mapStates,

                    [Children] = {
                        scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.25, 0),
                                NumberSequenceKeypoint.new(1, 0.75)
                            }),
                            Rotation = 90,
                            Offset = scope:Spring(
                                scope:Switch(buttonStates.Hovering)({
                                    [true] = Vector2.yAxis,
                                    [false] = Vector2.zero
                                }),
                                25
                            )
                        },
                        scope:MapIslandDecal({
                            Size = UDim2.fromScale(1, 1),
                            MapStates = mapStates,
                            ImageColor3 = scope:Switch(isEclipsed)({
                                Default = Colors.White,
                                [true] = Colors.EclipseBright
                            }),

                            [Children] = scope:GradientShine({
                                Speed = 0.5,
                                Interval = 1,
                                Rotation = 45,
                                StepTime = false
                            })
                        })
                    }
                }),
                scope:MapIslandDecal({
                    Size = scope:Lerp(UDim2.new(1, 8, 1, 8), UDim2.new(1, 16, 1, 16), buttonStates.Spring),
                    Position = decalPosition,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageColor3 = Colors.Black,
                    MapStates = mapStates,
                    ZIndex = -5
                }),
                scope:MapIslandDecal({
                    Size = scope:Computed(function(use, scope: typeof(scope))
                        local width = use(width)
                        local height = use(height)
                        local x = 1.1 + width * 0.1
                        local y = 1.1 + height * 0.05
                        return UDim2.fromScale(x, y)
                    end),
                    Position = scope:Computed(function(use, scope: typeof(scope))
                        local offset = use(mapStates.PreviewArtOffset) or Vector2.zero
                        return UDim2.new(0.5, -offset.X, 0.5, -offset.Y)
                    end),
                    AnchorPoint = Vector2.new(0.5, 0),
                    MapStates = mapStates,
                    ImageColor3 = Colors.Purple,
                    ImageTransparency = scope:Spring(
                        scope:Switch(buttonStates.Hovering)({
                            [true] = 0.25,
                            [false] = scope:Lerp(0.35, 0.65, width)
                        }),
                        25
                    ),

                    MirrorYAxis = true,
                    ZIndex = -10,

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.25, 0.5),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Rotation = 90
                    }
                })
            }
        }
    }))
end
