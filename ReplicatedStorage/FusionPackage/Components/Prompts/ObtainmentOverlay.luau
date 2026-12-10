local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    GradientShine = require(Package.Components.Effects.GradientShine),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    HideGui: Fusion.UsedAs<boolean>?,
    OnClose: (() -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        HideUI = true,
        StackOrder = 5,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local isDestroying = scope:Value(false)
            local assetStates = scope:AssetDataProcessor(props)

            -- Styling
            local deviceScale = scope:DeviceScale()
            local intro = scope:Intro(6)
            local outro = scope:Intro(16, nil, nil, isDestroying)
            local alpha = scope:Lerp(0, scope:Lerp(1, 0, outro), intro)
            local transparency = scope:Lerp(1, 0, alpha)

            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = assetStates.Gradient
            })

            scope:Observer(isDestroying):onChange(function()
                task.delay(0.1, function()
                    if props.OnClose then
                        props.OnClose()
                    end
                end)
            end)

            return {
                CloseInput = scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = 5,

                    [OnEvent("Activated")] = function()
                        if peek(intro) < 0.95 then
                            return
                        end
                        isDestroying:set(true)

                        if props.OnClose then
                            props.OnClose()
                        end
                    end
                },
                Content = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.HideGui) == true then
                        return
                    end

                    return {
                        scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            ZIndex = 10,

                            [Children] = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 24),

                                Content = {
                                    scope:New "UIScale" {
                                        Scale = deviceScale
                                    },
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill,
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = scope:InsetPadding(
                                            "Left",
                                            scope:Lerp(UDim.new(0, 240), UDim.new(0, 80), intro),
                                            true
                                        )
                                    },
                                    Header = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, -4),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, -4),
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:Frame({
                                                        Size = UDim2.new(1, 0, 0, 72),

                                                        [Children] = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = scope:Lerp(
                                                                    UDim.new(0, 64),
                                                                    UDim.new(),
                                                                    intro
                                                                )
                                                            },
                                                            scope:StyledTextLabel({
                                                                Size = UDim2.fromOffset(0, 72),
                                                                AutomaticSize = Enum.AutomaticSize.X,
                                                                Text = assetStates.DisplayName,
                                                                TextSize = 80,
                                                                TextTransparency = transparency,
                                                                TextGradient = Colors.Gradients.CutWhite,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                StrokeThickness = 4,
                                                                StrokeTransparency = scope:Lerp(1, 0.25, alpha),
                                                                FontFace = Font.fromId(
                                                                    12187376739,
                                                                    Enum.FontWeight.Heavy
                                                                )
                                                            }),
                                                            scope:StyledTextLabel({
                                                                Size = UDim2.fromOffset(0, 100),
                                                                AutomaticSize = Enum.AutomaticSize.X,
                                                                Position = scope:Lerp(
                                                                    UDim2.new(0, 80, 1, -4),
                                                                    UDim2.new(0, -24, 1, -4),
                                                                    intro
                                                                ),
                                                                AnchorPoint = Vector2.yAxis,
                                                                Text = assetStates.DisplayName,
                                                                TextSize = 100,
                                                                TextTransparency = scope:Lerp(0, 0.75, intro),
                                                                TextColor3 = Colors.Black,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                StrokeThickness = 0,
                                                                StrokeTransparency = 1,
                                                                FontFace = Font.fromId(
                                                                    12187376739,
                                                                    Enum.FontWeight.Heavy
                                                                ),
                                                                ZIndex = -10,

                                                                [Children] = scope:StyledTextLabel({
                                                                    Size = UDim2.fromOffset(0, 100),
                                                                    AutomaticSize = Enum.AutomaticSize.X,
                                                                    Text = assetStates.DisplayName,
                                                                    TextSize = 100,
                                                                    TextTransparency = transparency,
                                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                                    StrokeThickness = 0,
                                                                    StrokeTransparency = 1,
                                                                    FontFace = Font.fromId(
                                                                        12187376739,
                                                                        Enum.FontWeight.Heavy
                                                                    ),
                                                                    ZIndex = -10,

                                                                    [Children] = scope:GradientShine({
                                                                        Color = assetStates.Gradient,
                                                                        Speed = 0.25,
                                                                        Interval = 0.5,
                                                                        Rotation = 0
                                                                    })
                                                                })
                                                            })
                                                        }
                                                    }),
                                                    scope:FlowLabel({
                                                        Size = UDim2.fromOffset(800, 0),
                                                        Text = scope:Output(
                                                            string.format,
                                                            "%s Unit",
                                                            assetStates.Rarity
                                                        ),
                                                        TextSize = 32,
                                                        TextGradient = scrollingGradient,
                                                        GradientRotation = 0,
                                                        StrokeThickness = 3,
                                                        TextTransparency = transparency,
                                                        StrokeTransparency = scope:Lerp(1, 0.25, alpha),
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),

                                                        Styling = {
                                                            scope:DirectionalSpecks({
                                                                Size = UDim2.fromScale(0.5, 1),
                                                                Position = UDim2.new(),
                                                                AnchorPoint = Vector2.zero,
                                                                Gradient = assetStates.Gradient,
                                                                Transparency = transparency,
                                                                Direction = Vector2.new(1, 0),
                                                                Count = 8
                                                            })
                                                        },
                                                        [Children] = scope:New "UIPadding" {
                                                            PaddingLeft = scope:Lerp(
                                                                UDim.new(0, 96),
                                                                UDim.new(),
                                                                intro
                                                            )
                                                        }
                                                    })
                                                }
                                            })
                                        }
                                    }),
                                    Tags = scope:StyledBlock({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = scope:Lerp(UDim.new(0, 64), UDim.new(0, 8), intro),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            Types = scope:ForPairs({ "Element", "Archetype" }, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                key: string
                                            )
                                                local value = assetStates[key] or scope:KeyOf(assetStates.Info, key)
                                                local hasValue = scope:IsValid(value)

                                                return index,
                                                    scope:Computed(function(use, scope: typeof(scope))
                                                        if use(hasValue) then
                                                            return scope:StyledIconLabel({
                                                                Icon = scope:Switch(value)(Images.Icons_26px),
                                                                Text = value,
                                                                Gradient = scope:Switch(value)(Colors.Gradients),
                                                                LayoutOrder = index,

                                                                [Children] = scope:New "UIScale" {
                                                                    Scale = 1.35
                                                                }
                                                            })
                                                        end
                                                    end)
                                            end),
                                            Shiny = scope:Computed(function(use, scope: typeof(scope))
                                                if use(assetStates.Shiny) then
                                                    return scope:ShinyIconLabel({
                                                        AssetType = assetStates.Type,
                                                        LayoutOrder = -10,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 1.35
                                                        }
                                                    })
                                                end
                                            end),
                                            Limited = scope:Computed(function(use, scope: typeof(scope))
                                                if use(assetStates.IsLimited) then
                                                    return scope:LimitedIconLabel({
                                                        AssetType = assetStates.Type,
                                                        ObtainedAt = assetStates.ObtainedAt,
                                                        LayoutOrder = 10,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 1.35
                                                        }
                                                    })
                                                end
                                            end)
                                        },
                                        Styling = scope:Frame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 0.5,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(1, 0)
                                                },
                                                scope:New "UIGradient" {
                                                    Transparency = NumberSequence.new({
                                                        NumberSequenceKeypoint.new(0, 0),
                                                        NumberSequenceKeypoint.new(0.5, 0.5),
                                                        NumberSequenceKeypoint.new(1, 0)
                                                    })
                                                }
                                            }
                                        }),
                                        Overlay = scope:Frame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = scope:Lerp(0, 1, intro),

                                            [Children] = scope:New "UICorner" {
                                                CornerRadius = UDim.new(1, 0)
                                            }
                                        }),
                                        [Children] = scope:New "UIPadding" {
                                            PaddingLeft = scope:Lerp(UDim.new(0, 32), UDim.new(0, -8), intro)
                                        }
                                    }),
                                    Tooltip = scope:StyledBlock({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 20,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = scope:Lerp(UDim.new(0, 64), UDim.new(0, 8), intro),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:AssetTooltip({
                                                AssetStates = assetStates,
                                                BackgroundTransparency = 0.5,
                                                StrokeTransparency = 0.25,
                                                DisableHeader = true,
                                                DisableFooter = true,
                                                HidePreview = true,
                                                UIScale = 1.25
                                            })
                                        },
                                        Styling = scope:Frame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = scope:Lerp(1, 0.5, alpha),

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 12)
                                                },
                                                scope:New "UIGradient" {
                                                    Transparency = NumberSequence.new({
                                                        NumberSequenceKeypoint.new(0, 0),
                                                        NumberSequenceKeypoint.new(0.5, 0.5),
                                                        NumberSequenceKeypoint.new(1, 0)
                                                    })
                                                }
                                            }
                                        }),
                                        Overlay = scope:Frame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = scope:Lerp(0, 1, intro),

                                            [Children] = scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 12)
                                            }
                                        }),
                                        [Children] = scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, -8)
                                        }
                                    })
                                },
                                Styling = scope:Frame({
                                    Size = UDim2.new(0, 720, 1, 0),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = scope:Lerp(1, 0.25, alpha),

                                    [Children] = scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(0, 1)
                                    }
                                })
                            })
                        }),
                        scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,

                            [Children] = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                Padding = UDim.new(0, 32),

                                [Children] = {
                                    scope:New "UIScale" {
                                        Scale = deviceScale
                                    },
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill,
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    Footer = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        LayoutOrder = 100,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingBottom = scope:InsetPadding(
                                                    "Bottom",
                                                    scope:Lerp(UDim.new(0, 96), UDim.new(0, 48), intro),
                                                    true
                                                )
                                            },
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "(Click anywhere to close)",
                                                TextSize = 24,
                                                TextTransparency = scope:Lerp(1, 0.25, alpha),
                                                StrokeTransparency = scope:Lerp(1, 0.25, alpha),
                                                TextXAlignment = Enum.TextXAlignment.Center,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                }
                            })
                        })
                    }
                end)
            }
        end
    })

    return promptScope
end
