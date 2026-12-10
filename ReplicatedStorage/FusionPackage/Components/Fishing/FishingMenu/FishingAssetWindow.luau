local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Block = require(Package.Components.Base.Block)
local getQualityDisplayName = require(Package.Components.Fishing.getQualityDisplayName)
local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    UIShadow = require(Package.Components.Base.UIShadow),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    EquipButton = require(Package.Components.Base.AssetPreview.EquipButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Checkered = require(Package.Components.Patterns.Checkered),
    PassiveProcessor = require(Package.Components.Processors.Passive),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    DragonShine = require(Package.Components.Effects.DragonShine)
}

type Properties = Block.Properties & {
    Asset: Fusion.UsedAs<string>?,
    AssetStates: AssetDataProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 480, 1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    Theme = "DarkWater"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local starCount = scope:Switch(assetStates.Rarity)({
        Default = 0,
        Rare = 1,
        Epic = 2,
        Legendary = 3,
        Mythic = 4,
        Secret = 5
    })
    local displayedStats = scope:Computed(function(use)
        local assetType = use(assetStates.SubType) or use(assetStates.Type)
        if assetType == "FishingRod" then
            return {
                "LureSpeed",
                "Control",
                "ControlZoneSize"
            }
        elseif assetType == "Fish" then
            return {
                "Speed",
                "MovementFrequency",
                "Tracking",
                "Length",
                "EXP"
            }
        end
    end)
    local hasStats = scope:IsFilled(displayedStats)
    local isPreview = scope:KeyOf(assetStates.Data, "Preview")
    local isIndexed =
        scope:TKeyOf(Dependencies.PlayerData, { "Index", assetStates.SubType, assetStates.Asset, "Obtained" }, false)

    -- Styling
    local gradient = props.Gradient
    local assetIntro = scope:Intro(12, 0.5)
    local assetWindow = scope:Value()

    scope:Observer(assetStates.Asset):onBind(function()
        assetIntro:setPosition(0)

        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,

            Gradient = gradient,
            Lifetime = 1,
            Rotation = 45,
            CornerRadius = Constants.CornerRadius.Block,
            Parent = assetWindow
        })
    end)

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:ThemedBlock({
                        Theme = "Water",

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 4),
                                PaddingRight = UDim.new(0, 4),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:Icon_26px({
                                Icon = scope:Switch(assetStates.Type)({
                                    Default = Images.Icons_26px.Fish,
                                    FishingRod = Images.Icons_26px.FishingRod
                                }),
                                ImageGradient = gradient
                            })
                        }
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = assetStates.DisplayName,
                        TextSize = 26,
                        TextGradient = Colors.Gradients.SummerWhite,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.SplitWord,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:ThemedBlock({
                        Theme = "Water",
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, -6),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 4),
                                PaddingRight = UDim.new(0, 4),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:ForPairs(
                                scope:Output(table.create, starCount, true),
                                function(use, scope: typeof(scope), index: number)
                                    return index,
                                        scope:Icon_26px({
                                            Icon = Images.Icons_26px.AscensionStar,
                                            ImageGradient = Colors.Gradients.Yen
                                        })
                                end
                            )
                        }
                    })
                }
            }),
            Preview = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 8),
                ClipsDescendants = true,
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Location = scope:Computed(function(use, scope: typeof(scope))
                        if use(assetStates.SubType) ~= "Fish" then
                            return
                        end

                        local maps = scope:KeyOf(assetStates.Info, "Maps")

                        return scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 6),
                            Theme = "Color",
                            BackgroundColor3 = Colors.WaterShadow,
                            BackgroundTransparency = 0.5,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 4),
                                    PaddingBottom = UDim.new(0, 4),
                                    PaddingLeft = UDim.new(0, 8),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Search,
                                    ImageGradient = Colors.Gradients.SummerWhite
                                }),
                                scope:SplitTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Computed(function(use)
                                        local events = peek(Shared.Events)
                                        local maps = use(maps)
                                        local displayedMaps = table.clone(maps)

                                        for index, mapName in displayedMaps do
                                            if mapName == "Lobby" then
                                                continue
                                            end

                                            local isEvent = events[mapName] ~= nil
                                            if isEvent then
                                                displayedMaps[index] = `$Event_{mapName}`
                                            else
                                                displayedMaps[index] = `$Story{mapName}`
                                            end
                                        end
                                        return `Found in {table.concat(displayedMaps, ", ")}`
                                    end),
                                    TextSize = 20,
                                    TextGradient = Colors.Gradients.SummerWhite,
                                    Processors = TextProcessors.Quest,
                                    StrokeColor = Colors.WaterShadow,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    UseAbsoluteContentSize = false,
                                    Wraps = false
                                })
                            }
                        })
                    end),

                    Description = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        Theme = "DarkWater",
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = assetStates.Description,
                                TextSize = 20,
                                TextColor3 = Colors.WaterWhite,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                StrokeColor = Colors.WaterShadow,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                            })
                        }
                    })
                },
                Styling = {
                    scope:Frame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.WaterPrimary,
                        BackgroundTransparency = 0.75,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 1),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            Rotation = 90
                        }
                    }),
                    scope:Checkered({
                        Size = UDim2.fromScale(1, 1),
                        ImageGradient = gradient,
                        ImageColor3 = Colors.White,
                        ImageTransparency = 0.75,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Block
                            },
                            scope:GradientShine({
                                Color = gradient,
                                Speed = 0.2,
                                Interval = 0.5,
                                Rotation = -90
                            })
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.WaterShadow,
                        Transparency = 0
                    }),
                    scope:Shine({
                        Size = UDim2.fromOffset(640, 640),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = gradient
                    }),
                    scope:DragonShine({
                        Size = UDim2.fromOffset(320, 320),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = gradient
                    }),
                    scope:AssetIcon({
                        Size = scope:Lerp(UDim2.fromOffset(120, 120), UDim2.fromOffset(240, 240), assetIntro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        AssetStates = assetStates,
                        ImageTransparency = scope:Lerp(1, 0, assetIntro),
                        ZIndex = 10,

                        [Children] = scope:New "UIScale" {
                            Scale = scope:Switch(assetStates.Type)({
                                Default = 1,
                                FishingRod = 1.5
                            })
                        }
                    })
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Stats = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasStats) then
                            return
                        end

                        local passives = scope:TKeyOf(assetStates.Info, { "Passives" }, {})
                        local isHidden = scope:Computed(function(use)
                            return use(assetStates.SubType) == "Fish" and not use(isIndexed)
                        end)

                        return {
                            scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 12),
                                Theme = "Water",
                                BackgroundTransparency = 0.5,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    Stats = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 4),

                                        [Children] = {
                                            scope:ForPairs(displayedStats, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                statName: string
                                            )
                                                return index,
                                                    scope:MinorStatLabel({
                                                        Stat = statName,
                                                        Value = scope:Computed(function(use)
                                                            local isHidden = use(isHidden)
                                                            if isHidden then
                                                                return Utils.transparency("Unknown", 0.5)
                                                            end
                                                            local assetInfo = use(assetStates.Info) or {}
                                                            local value = assetInfo[statName] or 0
                                                            if
                                                                use(assetStates.SubType) == "Fish"
                                                                and type(value) == "table"
                                                                and #value == 2
                                                                and type(value[1]) == "number"
                                                                and type(value[2]) == "number"
                                                            then
                                                                return table.concat(value, " - ")
                                                            end
                                                            return value
                                                        end),
                                                        Theme = "Color",
                                                        BackgroundColor3 = Colors.WaterShadow,
                                                        BackgroundTransparency = 0,
                                                        LayoutOrder = index
                                                    })
                                            end)
                                        }
                                    })
                                },

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 0.6
                                }
                            }),

                            Passives = scope:ForPairs(passives, function(
                                use,
                                scope: typeof(scope),
                                index: number,
                                passive: string
                            )
                                local passiveStates = scope:PassiveProcessor({ Passive = passive })

                                return index,
                                    scope:ThemedBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),
                                        Theme = "Water",
                                        BackgroundTransparency = 0.5,
                                        LayoutOrder = index,

                                        Content = {
                                            Name = scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 6),
                                                Theme = "Color",
                                                BackgroundColor3 = Colors.WaterMedium,
                                                TopLeftRadius = Constants.CornerRadius.Block,
                                                TopRightRadius = Constants.CornerRadius.Block,
                                                BottomLeftRadius = UDim.new(),
                                                BottomRightRadius = UDim.new(),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 8),
                                                        PaddingTop = UDim.new(0, 6),
                                                        PaddingBottom = UDim.new(0, 6)
                                                    },
                                                    scope:SplitTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        Text = "Rod Passive",
                                                        -- Text =
                                                        -- scope:Computed(function(use,
                                                        -- scope: typeof(scope)) local
                                                        -- name = use(passiveStates.Name)
                                                        -- or "" local formattedName =
                                                        -- Utils.color(Utils.weight(name,
                                                        -- "ExtraBold"), Colors.White)
                                                        -- return formattedName end),
                                                        TextSize = 18,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    })
                                                }
                                            }),
                                            scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12)
                                                    },
                                                    scope:SplitTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = passiveStates.Description,
                                                        TextSize = 18,
                                                        TextTransparency = 0.25,
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.SemiBold
                                                        ),
                                                        TextWrapped = true
                                                    })
                                                }
                                            })
                                        }
                                    })
                            end)
                        }
                    end),
                    FishStats = scope:Computed(function(use, scope: typeof(scope))
                        if use(assetStates.SubType) ~= "Fish" then
                            return
                        end

                        local indexData = scope:TKeyOf(
                            Dependencies.PlayerData,
                            { "Index", "Fish", assetStates.Asset },
                            {}
                        )
                        local isIndexed = scope:TKeyOf(indexData, { "Obtained" }, false)
                        local _catchCount = scope:TKeyOf(indexData, { "Count" }, 0)

                        return {
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 4),
                                LayoutOrder = 20,

                                [Children] = {
                                    CatchCount = scope:ThemedBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Theme = "Color",
                                        BackgroundColor3 = Colors.WaterDark,
                                        BackgroundTransparency = 0,
                                        Padding = UDim.new(0, 6),

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 4),
                                                PaddingBottom = UDim.new(0, 4),
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8)
                                            },
                                            scope:Icon_26px({
                                                Icon = Images.Icons_26px.FishingRod,
                                                ImageGradient = Colors.Gradients.SummerWhite
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Computed(function(use)
                                                    local isIndexed = use(isIndexed)
                                                    if isIndexed then
                                                        local indexData = use(indexData)
                                                        local count = indexData.Count or 0
                                                        local formattedCount = Utils.formatNumber(count)
                                                        return `You've caught this fish {formattedCount} times!`
                                                    end
                                                    return "You haven't caught this fish yet!"
                                                end),
                                                TextSize = 20,
                                                TextGradient = Colors.Gradients.SummerWhite,
                                                StrokeColor = Colors.WaterShadow,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                                            })
                                        }
                                    }),
                                    RecordStats = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(isIndexed) then
                                            return
                                        end

                                        return {
                                            Length = scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Theme = "Color",
                                                BackgroundColor3 = Colors.WaterDark,
                                                BackgroundTransparency = 0.5,
                                                Padding = UDim.new(0, 6),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 2),
                                                        PaddingBottom = UDim.new(0, 2),
                                                        PaddingLeft = UDim.new(0, 8),
                                                        PaddingRight = UDim.new(0, 8)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Length,
                                                        ImageGradient = Colors.Gradients.SummerWhite
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Record Length",
                                                        TextSize = 18,
                                                        TextGradient = Colors.Gradients.SummerWhite,
                                                        StrokeColor = Colors.WaterShadow,
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.SemiBold
                                                        ),

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = scope:Computed(function(use)
                                                            local indexData = use(indexData)
                                                            local assetInfo = use(assetStates.Info)
                                                            local length = indexData.Length or 0
                                                            local lengthRange = assetInfo.Length or { -1, -2 }
                                                            local displayLength = lengthRange[1]
                                                                + (lengthRange[2] - lengthRange[1]) * length
                                                            local roundedLength = Utils.roundNumber(displayLength, 1)
                                                            return `{roundedLength} in.`
                                                        end),
                                                        TextSize = 18,
                                                        TextGradient = Colors.Gradients.SummerWhite,
                                                        StrokeColor = Colors.WaterShadow,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    })
                                                }
                                            }),
                                            Quality = scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Theme = "Color",
                                                BackgroundColor3 = Colors.WaterDark,
                                                BackgroundTransparency = 0.5,
                                                Padding = UDim.new(0, 6),
                                                LayoutOrder = 20,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 2),
                                                        PaddingBottom = UDim.new(0, 2),
                                                        PaddingLeft = UDim.new(0, 8),
                                                        PaddingRight = UDim.new(0, 8)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Quests,
                                                        ImageGradient = Colors.Gradients.SummerWhite
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Record Quality",
                                                        TextSize = 18,
                                                        TextGradient = Colors.Gradients.SummerWhite,
                                                        StrokeColor = Colors.WaterShadow,
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.SemiBold
                                                        ),

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = scope:Computed(function(use)
                                                            local indexData = use(indexData)
                                                            local assetInfo = use(assetStates.Info)
                                                            local quality = indexData.Quality or 0
                                                            local qualityName = getQualityDisplayName(quality)
                                                            local displayQuality = Utils.transparency(
                                                                `({Utils.roundNumber(quality * 100, 1)}%)`,
                                                                0.25
                                                            )
                                                            displayQuality = Utils.weight(displayQuality, "Bold")
                                                            return `{qualityName} {displayQuality}`
                                                        end),
                                                        TextSize = 18,
                                                        TextGradient = Colors.Gradients.SummerWhite,
                                                        StrokeColor = Colors.WaterShadow,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    })
                                                }
                                            })
                                        }
                                    end)
                                }
                            })
                        }
                    end),
                    EquipButton = scope:Computed(function(use, scope: typeof(scope))
                        if use(assetStates.Type) ~= "FishingRod" then
                            return
                        end

                        return scope:EquipButton({
                            Size = UDim2.new(1, 0, 0, 64),
                            AssetStates = assetStates,
                            Disabled = isPreview,
                            LayoutOrder = 100
                        })
                    end)
                }
            })
        },
        Styling = {
            scope:UIShadow({
                BlurRadius = UDim.new(0, 32),
                Color = Colors.WaterShadow
            })
        },
        Overlay = {
            props.Overlay,

            assetWindow:set(scope:Frame({
                Size = UDim2.fromScale(1, 1)
            }))
        }
    }))
end
