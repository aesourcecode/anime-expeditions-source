local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Noise = require(Package.Components.Patterns.Noise),
    ElementIcon = require(Package.Components.Icons.Element),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    LogoVector = require(Package.Components.Decals.LogoVector),
    Divider = require(Package.Components.Decals.Divider),
    Shine = require(Package.Components.Effects.Shine),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

type Properties = {
    Enabled: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    MapParameters: Fusion.UsedAs<{
        MapName: Fusion.UsedAs<string>?,
        ActName: Fusion.UsedAs<string>?,
        Difficulty: Fusion.UsedAs<string>?,
        Gamemode: Fusion.UsedAs<string>?
    }>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isEnabled = props.Enabled or scope:Value(true)
    local isDisabled = scope:Not(isEnabled)

    local mapStates = scope:QueueDataProcessor(props.MapParameters or {})
    local hasMapImage = scope:IsValid(mapStates.PreviewImage)
    local hasStage = scope:IsValid(mapStates.ActName)

    local elements = scope:KeyOf(Dependencies.Information.Elements, "ElementData")
    local elementCount = scope:Length(elements)
    local sortedElements = scope:Computed(function(use, scope: typeof(scope))
        local elements = use(elements) or {}
        local output = {}

        for element in elements do
            table.insert(output, element)
        end
        table.sort(output)
        return output
    end)

    -- Styling
    local osClock = scope:OsClock(1 / 30)
    local deviceScale = scope:DeviceScale()
    local introSpeed = 40
    local outro = scope:Intro(introSpeed, 1, nil, isDisabled)
    local intro = scope:Lerp(1, 0, outro)

    local transparency = scope:Lerp(0, 1, outro)
    local gradient = props.Gradient
        or scope:Switch(hasMapImage)({
            [false] = Colors.Gradients.Grey,
            [true] = Colors.Gradients.SolidWhite
        })

    local elementIndex = scope:Computed(function(use, scope: typeof(scope))
        local elementCount = use(elementCount)
        local osClock = use(osClock)
        return math.floor((osClock * 4) % elementCount) + 1
    end)
    local selectedElement = scope:KeyOf(sortedElements, elementIndex)

    return {
        Fill = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = scope:Image({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = scope:Lerp(Colors.Black, Colors.White, 0.1),
                BackgroundTransparency = transparency,
                Image = scope:Fallback(mapStates.PreviewImage, ""),
                ImageTransparency = scope:Lerp(1, 0.5, intro),
                Active = scope:IsLessThan(transparency, 0.99),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIGradient" {
                        Color = scope:Switch(hasMapImage)({
                            [false] = gradient,
                            [true] = Colors.Gradients.SolidWhite
                        }),
                        Rotation = 90
                    },
                    Gradient = scope:Image({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = transparency,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.5, 1),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            Rotation = 90
                        }
                    }),
                    scope:Shine({
                        Size = scope:Lerp(UDim2.fromScale(2, 2), UDim2.fromScale(3, 3), intro),
                        Position = UDim2.fromScale(0.5, 0.0),
                        AnchorPoint = Vector2.new(0.5, 0.7),
                        Transparency = scope:Lerp(1, 0.75, intro),
                        Gradient = gradient,
                        ZIndex = 10,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    }),
                    scope:Noise({
                        ImageTransparency = scope:Lerp(1, 0.95, intro)
                    }),
                    scope:ScreenRays({
                        Intro = intro,
                        BackgroundColor3 = Colors.Black
                    })
                }
            })
        }),
        scope:Block({
            Size = scope:Lerp(UDim2.fromScale(1.5, 1.5), UDim2.fromScale(1, 1), intro),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = scope:Lerp(UDim.new(0, 96), UDim.new(0, 48), intro),
            ZIndex = 10,

            [Children] = {
                scope:New "UIScale" {
                    Scale = scope:DeviceScale()
                },
                scope:New "UIPadding" {
                    PaddingTop = scope:Lerp(UDim.new(0, 240), UDim.new(0, 160), intro)
                },
                scope:LogoVector({
                    Position = UDim2.fromScale(0.5, 0.4),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageTransparency = transparency,
                    ImageGradient = gradient,
                    GradientRotation = 90
                }),
                scope:Frame({
                    Size = UDim2.fromOffset(0, 128),
                    LayoutOrder = 5
                }),
                scope:Block({
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 0),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Switch(hasMapImage)({
                                [false] = "Loading...",
                                [true] = "Teleporting..."
                            }),
                            TextSize = 28,
                            TextTransparency = scope:Lerp(1, 0.25, intro),
                            StrokeTransparency = transparency,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        }),
                        Map = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasMapImage) then
                                return scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Switch(hasStage)({
                                        [false] = mapStates.DisplayName,
                                        [true] = mapStates.Label
                                    }),
                                    TextSize = 48,
                                    TextGradient = Colors.Gradients.White,
                                    TextTransparency = transparency,
                                    StrokeTransparency = transparency,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    LayoutOrder = 10
                                })
                            end
                        end),
                        Stage = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasStage) then
                                return {
                                    Gamemode = scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = mapStates.GamemodeDisplayName,
                                        TextSize = 36,
                                        TextGradient = mapStates.GamemodeGradient,
                                        TextTransparency = transparency,
                                        StrokeTransparency = transparency,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        LayoutOrder = 20
                                    }),
                                    Difficulty = scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = mapStates.DifficultyLabel,
                                        TextSize = 36,
                                        TextGradient = mapStates.DifficultyGradient,
                                        TextTransparency = transparency,
                                        StrokeTransparency = transparency,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        LayoutOrder = 30
                                    })
                                }
                            end
                        end)
                    }
                }),
                scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    LayoutOrder = 20,

                    [Children] = {
                        scope:Divider({
                            BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                            Gradient = gradient
                        }),
                        scope:Block({
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            LayoutOrder = 10,

                            [Children] = {
                                scope:ForPairs(
                                    sortedElements,
                                    function(use, scope: typeof(scope), index: number, element: string)
                                        local isSelected = scope:IsEqual(selectedElement, element)
                                        local selectionSpring = scope:Spring(
                                            scope:Switch(isSelected)({
                                                [false] = 0,
                                                [true] = 1
                                            }),
                                            25
                                        )
                                        local imageTransparency = scope:Lerp(0.75, 0, selectionSpring)

                                        return index,
                                            scope:Frame({
                                                Size = UDim2.fromOffset(48, 48),
                                                LayoutOrder = index,
                                                ZIndex = selectionSpring,

                                                [Children] = scope:ElementIcon({
                                                    Size = scope:Lerp(
                                                        UDim2.fromOffset(48, 48),
                                                        UDim2.fromOffset(64, 64),
                                                        selectionSpring
                                                    ),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Element = element,
                                                    Gradient = gradient,
                                                    ImageTransparency = scope:Lerp(1, imageTransparency, intro)
                                                })
                                            })
                                    end
                                )
                            }
                        }),
                        scope:Divider({
                            BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                            Gradient = gradient,
                            LayoutOrder = 20
                        })
                    }
                }),
                scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 30,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = `Tip: {Dependencies.Information.LoadingScreenTips.GetRandomTip()}`,
                            TextSize = 24,
                            TextTransparency = scope:Lerp(1, 0.5, intro),
                            StrokeTransparency = transparency,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            LayoutOrder = 10
                        })
                    }
                })
            }
        })
    }
end
