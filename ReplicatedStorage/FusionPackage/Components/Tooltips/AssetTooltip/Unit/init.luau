local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    BlackOutlineBlock = require(Package.Components.Base.StyledBlock.BlackOutline),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Container = require(Package.Components.Base.Container),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    StatIconLabel = require(Package.Components.Labels.StyledIconLabel.Stat),
    TraitIconLabel = require(Package.Components.Labels.StyledIconLabel.Trait),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    AscensionIconLabel = require(Package.Components.Labels.StyledIconLabel.Ascension),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    CollapsedStatLabel = require(Package.Components.Menu.UnitInventory.CollapsedStatLabel),
    UnitStatusEffectsProcessor = require(Package.Components.Processors.Asset.UnitStatusEffects),
    TooltipHeader = require(Package.Components.Tooltips.Styling.Header),
    TooltipFooter = require(Package.Components.Tooltips.Styling.Footer),
    TooltipBackground = require(Package.Components.Tooltips.Styling.Background),
    LevelBar = require(Package.Components.Tooltips.AssetTooltip.Unit.LevelBar.LevelBar)
}

type Properties = BaseTooltip.Properties & {
    UnitStates: UnitProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?,
    DisableHeader: Fusion.UsedAs<boolean>?,
    DisableFooter: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(360, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates: UnitProcessor.State = props.UnitStates or scope:UnitProcessor(props)
    local placementStats = scope:UnitStatsProcessor(unitStates)
    -- local statusEffects = scope:UnitStatusEffectsProcessor(unitStates)

    local hasLevel = scope:IsValid(unitStates.Level)
    local _hasTrait = scope:IsValid(unitStates.Trait)
    local hasEquipment = scope:IsFilled(unitStates.EquipmentSlotStableKeys)
    local hasWorthiness = scope:IsValid(unitStates.Worthiness)

    local hasFooter = scope:Computed(function(use)
        return use(hasWorthiness)
            or use(unitStates.HasTrait)
            or use(unitStates.Shiny)
            or use(unitStates.IsLimited)
            or use(unitStates.Rarity) == "Mythic"
    end)

    -- Styling
    local modelIntro = scope:Intro(12)
    local alignment = props.TooltipAlignment or Enum.HorizontalAlignment.Right

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = scope:Switch(props.DisableHeader)({
                    Default = UDim.new(0, -12),
                    [true] = UDim.new(0, 12)
                }),
                PaddingBottom = scope:Switch(props.DisableFooter)({
                    Default = UDim.new(),
                    [true] = UDim.new(0, 12)
                })
            },
            Header = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.DisableHeader) then
                    return {
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 6),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:TooltipHeader({
                                    Title = unitStates.Name,
                                    TitleTextSize = 24,
                                    Subtitle = scope:Computed(function(use, scope: typeof(scope))
                                        local rarity = use(unitStates.Rarity)
                                        return `{rarity} Unit`
                                    end),
                                    SubtitleGradient = scope:ScrollingGradient({
                                        ColorSequence = unitStates.Gradient
                                    }),

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        }),
                        Types = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 6),
                            LayoutOrder = 5,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:ForPairs(
                                    { "Element", "Archetype", "PlacementLimit" },
                                    function(use, scope: typeof(scope), index: number, stat: string)
                                        local gradient =
                                            scope:Switch(unitStates[stat])(Colors.Gradients, Colors.Gradients.LightGrey)
                                        local icon = Images.Icons_26px[stat]
                                            or scope:Switch(unitStates[stat])(Images.Icons_26px)
                                        local hasIcon = scope:IsValid(icon)

                                        return index,
                                            scope:StatIconLabel({
                                                Stat = stat,
                                                Value = unitStates[stat],
                                                Icon = icon,
                                                Gradient = gradient,
                                                TextTransparency = 0.25,
                                                LayoutOrder = index,
                                                Visible = hasIcon,
                                                HideLabel = true,

                                                StyledBlockConstructor = Components.BlackOutlineBlock
                                            })
                                    end
                                )
                            }
                        })
                    }
                end
            end),

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 0,
                        StrokeTransparency = 0,

                        Content = {
                            Top = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasLevel) then
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 6),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:LevelBar({
                                                UnitStates = unitStates,

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            })
                                        }
                                    })
                                end
                            end),
                            UnitStats = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 50,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8),
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8)
                                    },
                                    scope:ForPairs(
                                        { "Damage", "Farm", "SPA", "Range" },
                                        function(use, scope: typeof(scope), index: number, stat: string)
                                            local hasStat = scope:Computed(function(use, scope: typeof(scope))
                                                local value = use(unitStates[stat] or placementStats[stat]) or 0
                                                return value ~= 0
                                            end)

                                            return index,
                                                scope:Computed(function(use, scope: typeof(scope))
                                                    if use(hasStat) then
                                                        return scope:CollapsedStatLabel({
                                                            Size = UDim2.fromOffset(0, 32),
                                                            Stat = stat,
                                                            Value = unitStates[stat] or placementStats[stat],
                                                            PotentialInfo = unitStates.StatPotential[stat],
                                                            Unit = unitStates.Asset,
                                                            TextSize = 19,
                                                            PaddingLeft = UDim.new(0, 6),
                                                            PaddingRight = UDim.new(0, 12),
                                                            LayoutOrder = index
                                                        })
                                                    end
                                                end)
                                        end
                                    )
                                },
                                Styling = scope:RoundFrame({
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = 0.5,
                                    CornerRadius = Constants.CornerRadius.Block,
                                    CornerPosition = Vector2.new(0.5, 1),
                                    ZIndex = -10000
                                })
                            })
                        }
                    }),
                    Equipment = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasEquipment) then
                            return
                        end

                        return scope:Block({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            [Children] = scope:ForPairs(
                                unitStates.EquipmentSlotStableKeys,
                                function(use, scope: typeof(scope), index: number)
                                    local Slot = require(Package.Components.Base.Slot :: any)
                                    local equipmentId = scope:KeyOf(unitStates.Equipment, tostring(index))
                                    local slotType = scope:KeyOf(unitStates.EquipmentSlotTypes, index)

                                    return index,
                                        Slot(scope, {
                                            Size = UDim2.fromOffset(56, 56),
                                            Data = scope:Fallback(
                                                scope:KeyOf(unitStates.EquipmentData, tostring(index)),
                                                scope:KeyOf(unitStates.PlayerData, "EquipmentData", equipmentId),
                                                scope:KeyOf(Dependencies.EquipmentData, equipmentId)
                                            ),
                                            EquipmentType = slotType,
                                            AssetType = "Equipment",
                                            DisplayType = "Textless",
                                            Interactable = false,
                                            LayoutOrder = index,

                                            [Children] = scope:New "UIScale" {
                                                Scale = 48 / 56
                                            }
                                        })
                                end
                            )
                        })
                    end)
                }
            }),

            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(props.DisableFooter) or not use(hasFooter) then
                    return
                end

                return scope:TooltipFooter({
                    BackgroundTransparency = props.BackgroundTransparency,
                    ShowObtainments = props.ShowObtainments,
                    Inputs = props.Inputs,
                    CornerRadius = props.CornerRadius,
                    PaddingBottom = UDim.new(0, 12),

                    Content = {
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 6),
                            Wraps = true,

                            [Children] = {
                                Trait = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.HasTrait) then
                                        return scope:TraitIconLabel({
                                            Trait = unitStates.Trait
                                        })
                                    end
                                end),
                                Shiny = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Shiny) then
                                        return scope:ShinyIconLabel({
                                            AssetType = unitStates.Type,
                                            LayoutOrder = 5
                                        })
                                    end
                                end),
                                Limited = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.IsLimited) then
                                        return scope:LimitedIconLabel({
                                            AssetType = unitStates.Type,
                                            ObtainedAt = unitStates.ObtainedAt,
                                            LayoutOrder = 6
                                        })
                                    end
                                end),
                                Ascension = scope:AscensionIconLabel({
                                    Ascension = unitStates.Ascension,
                                    Visible = scope:Switch(unitStates.Rarity)({
                                        Default = false,
                                        Mythic = true
                                    }),
                                    LayoutOrder = 10
                                }),
                                scope:ForPairs(
                                    { "Worthiness" },
                                    function(use, scope: typeof(scope), index: number, stat: string)
                                        local hasStat = scope:IsValid(unitStates[stat])

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasStat) then
                                                    return scope:StatIconLabel({
                                                        Stat = stat,
                                                        Value = unitStates[stat],
                                                        TextFormat = scope:Switch(stat)({
                                                            PlacementLimit = "%s"
                                                        }),
                                                        Gradient = scope:Switch(stat)({
                                                            PlacementLimit = Colors.Gradients.LightGrey,
                                                            Worthiness = Colors.Gradients.StatReroll,
                                                            Ascension = Colors.Gradients.BrightYellow
                                                        }),
                                                        HideLabel = true,
                                                        LayoutOrder = 20 + index
                                                    })
                                                end
                                            end)
                                    end
                                )
                            }
                        })
                    }
                })
            end)
        },

        Styling = {
            props.Styling,

            scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HidePreview) then
                    return scope:ModelDisplay({
                        Size = UDim2.new(3, 0, 0, 400),
                        Position = UDim2.new(1, -80, 0, -24),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Model = unitStates.Model,
                        Accessory = unitStates.Accessory,
                        ModelOffset = unitStates.ViewportOffset,
                        CameraOffset = Vector3.new(0, 1.5, 0),
                        CameraDistance = 12, -- scope:Lerp(13, 12, modelIntro),
                        CameraRotation = 0.25,
                        ImageTransparency = 0, -- scope:Lerp(1, 0, modelIntro),
                        ShadowTransparency = 0, -- scope:Lerp(1, 0.25, modelIntro),
                        ZIndex = 10
                    })
                end
            end),
            scope:TooltipBackground({
                BackgroundTransparency = props.BackgroundTransparency,
                StrokeTransparency = props.StrokeTransparency,
                GradientTransparency = 0.75,
                Gradient = unitStates.Gradient,
                Shiny = unitStates.Shiny
            })
        },

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = props.UIScale or scope:DeviceScale()
            }
        }
    }))
end
