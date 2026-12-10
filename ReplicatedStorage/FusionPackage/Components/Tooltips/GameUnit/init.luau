local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local TooltipFooter = require(Package.Components.Tooltips.Styling.Footer)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    BlackOutlineBlock = require(Package.Components.Base.StyledBlock.BlackOutline),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    StatIconLabel = require(Package.Components.Labels.StyledIconLabel.Stat),
    TraitIconLabel = require(Package.Components.Labels.StyledIconLabel.Trait),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    AscensionIconLabel = require(Package.Components.Labels.StyledIconLabel.Ascension),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    CollapsedStatLabel = require(Package.Components.Menu.UnitInventory.CollapsedStatLabel),
    UnitStatusEffectsProcessor = require(Package.Components.Processors.Asset.UnitStatusEffects),
    TooltipHeader = require(Package.Components.Tooltips.Styling.Header),
    TooltipFooter = require(Package.Components.Tooltips.Styling.Footer),
    TooltipBackground = require(Package.Components.Tooltips.Styling.Background),
    LevelBar = require(Package.Components.Tooltips.AssetTooltip.Unit.LevelBar.LevelBar),
    PlayerLabel = require(Package.Components.Tooltips.GameUnit.PlayerLabel)
}

type Properties = StyledBlock.Properties & TooltipFooter.Properties & GameUnitProcessor.Properties & {
    UnitStates: GameUnitProcessor.State?,
    TooltipAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    HidePreview: Fusion.UsedAs<boolean>?,
    UIScale: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(360, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates: GameUnitProcessor.State = props.UnitStates
        or Utils.merge(scope:GameUnitProcessor(props), scope:GameUnitStatsProcessor(props))
    local _hasTrait = scope:IsValid(unitStates.Trait)
    local _hasStatInfo = scope:IsValid(unitStates.StatInfo)
    local _hasKills = scope:IsValid(unitStates.Kills)
    local hasLevel = scope:IsValid(unitStates.Level)
    local hasUpgrades = scope:IsGreaterThan(unitStates.MaxUpgrade, 0)
    local hasOwner = scope:IsValid(unitStates.Owner)
    local hasEquipment = scope:IsFilled(unitStates.Equipment)

    local hasFooter = scope:Computed(function(use)
        return use(unitStates.HasTrait)
            or use(unitStates.Shiny)
            or use(unitStates.IsLimited)
            or use(unitStates.Rarity) == "Mythic"
            or use(hasOwner)
    end)

    -- Styling
    local _intro = scope:Intro(30)
    local alignment = props.TooltipAlignment or Enum.HorizontalAlignment.Right
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = unitStates.Gradient
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, -12),
                PaddingBottom = scope:Switch(hasFooter)({
                    Default = UDim.new(0, 12),
                    [true] = UDim.new()
                })
            },
            Header = scope:StyledBlock({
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
                        { "Element", "Archetype" },
                        function(use, scope: typeof(scope), index: number, stat: string)
                            local gradient =
                                scope:Switch(unitStates[stat])(Colors.Gradients, Colors.Gradients.LightGrey)
                            local icon = Images.Icons_26px[stat] or scope:Switch(unitStates[stat])(Images.Icons_26px)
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
                    ),
                    Upgrade = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasUpgrades) then
                            return scope:StyledIconLabel({
                                Icon = Images.Icons_26px.Upgrade,
                                Gradient = unitStates.Gradient,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local upgrade = use(unitStates.Upgrade) or 0
                                    local maxUpgrade = use(unitStates.MaxUpgrade) or 1
                                    return `{upgrade} {Utils.transparency(`/ {maxUpgrade}`, 0.25)}`
                                end),
                                LayoutOrder = -10
                            })
                        end
                    end)
                }
            }),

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
                                                local value = use(unitStates[stat]) or 0
                                                return value ~= 0
                                            end)

                                            return index,
                                                scope:Computed(function(use, scope: typeof(scope))
                                                    if use(hasStat) then
                                                        return scope:CollapsedStatLabel({
                                                            Size = UDim2.fromOffset(0, 32),
                                                            Stat = stat,
                                                            Value = unitStates[stat],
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

                            [Children] = {
                                scope:ForPairs(
                                    scope:StableKeys(unitStates.Equipment),
                                    function(use, scope: typeof(scope), index: string)
                                        local equipmentData = scope:KeyOf(unitStates.Equipment, scope:ToString(index))
                                        local slotType = scope:KeyOf(unitStates.EquipmentSlotTypes, index)

                                        return index,
                                            scope:Slot({
                                                Size = UDim2.fromOffset(56, 56),
                                                Data = equipmentData,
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
                            }
                        })
                    end)
                }
            }),

            Footer = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasFooter) then
                    return
                end

                return scope:TooltipFooter({
                    ShowObtainments = props.ShowObtainments,
                    Inputs = props.Inputs,
                    CornerRadius = props.CornerRadius,
                    PaddingBottom = UDim.new(0, 12),

                    Content = scope:Block({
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
                            Ascension = scope:Computed(function(use, scope: typeof(scope))
                                if use(unitStates.Rarity) == "Mythic" then
                                    return scope:AscensionIconLabel({
                                        Ascension = unitStates.Ascension,
                                        Visible = scope:Switch(unitStates.Rarity)({
                                            Default = false,
                                            Mythic = true
                                        }),
                                        LayoutOrder = 10
                                    })
                                end
                            end),
                            Owner = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasOwner) then
                                    return scope:StyledIconLabel({
                                        Text = scope:PropertyOf(unitStates.Owner, "DisplayName"),
                                        Visible = scope:IsValid(unitStates.Owner),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        LayoutOrder = 30
                                    })
                                end
                            end)
                        }
                    })
                })
            end)
        },

        Styling = {
            props.Styling,

            scope:TooltipBackground({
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
