local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StatGradeText = require(Package.Components.Labels.StatGradeText),
    StarDecal = require(Package.Components.Decals.StarDecal),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    NextFormattedStat = require(Package.Components.Processors.String.FormattedStat.Next),
    EquipmentMultiplierLabel = require(Package.Components.Menu.UnitInventory.StatLabel.EquipmentMultiplier)
}

type Properties = {
    Stat: Fusion.UsedAs<string>?,
    Value: Fusion.UsedAs<any>?,
    BuffDelta: Fusion.UsedAs<number>?,

    PotentialInfo: {
        Potential: Fusion.UsedAs<string>?,
        Range: Fusion.UsedAs<number>?,
        Value: Fusion.UsedAs<number>?
    },
    HideLabel: Fusion.UsedAs<boolean>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>?,

    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    PaddingTop: Fusion.UsedAs<UDim>?,
    PaddingBottom: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6),
    FlexMode = Enum.UIFlexMode.None,
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Right,
    ValueFormatter = "convertNumber",

    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local statValue = scope:FormattedStat(props)
    local _nextValue = scope:NextFormattedStat(props)
    local hasPotentialInfo = scope:IsValid(props.PotentialInfo, "table")

    local additiveSuffix = scope:Switch(props.Stat)(Constants.StatSuffixes)
    local statLabel = scope:Switch(props.Stat)(Constants.StatAbbreviations, props.Stat)

    -- Styling
    local statColor = scope:Switch(props.Stat)(Constants.StatColors)

    local statGradient =
        scope:Output(ColorSequence.new, statColor, scope:Output(Utils.overlay, statColor, Colors.Black))

    local isReverse = scope:Switch(props.Stat)({
        Default = false,
        SPA = true
    })
    local isBuff = scope:Computed(function(use, scope: typeof(scope))
        local buffMultiplier = use(props.BuffMultiplier) or 1
        local buffAddition = use(props.BuffAddition) or 0
        local isReverse = use(isReverse)

        local buffDelta = use(props.BuffDelta)
        if typeof(buffDelta) == "number" then
            if math.abs(buffDelta) <= 0.000001 then
                return nil
            end
            return if isReverse then buffDelta < 0 else buffDelta > 0
        end

        if buffMultiplier > 1 or buffAddition > 0 then
            return if isReverse then false else true
        elseif buffMultiplier < 1 or buffAddition < 0 then
            return if isReverse then true else false
        end
    end)
    local buffGradient = scope:Switch(isBuff)({
        Default = Colors.Gradients.SolidWhite,
        [true] = Colors.Gradients.Green,
        [false] = Colors.Gradients.Red
    })

    return scope:Block(Utils.merge(props, {
        Size = props.Size or UDim2.new(1, 0, 0, 36),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(0, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,

                [Keys.Tooltip] = props[Keys.Tooltip]
                    or if props.HideLabel then scope:Switch(props.Stat)(Constants.StatDisplayNames, props.Stat) else nil,
                [Keys.TooltipPosition] = props[Keys.TooltipPosition],

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = props.PaddingLeft,
                                PaddingRight = props.PaddingRight,
                                PaddingTop = props.PaddingTop,
                                PaddingBottom = props.PaddingBottom
                            },
                            Icon = scope:New "ImageLabel" {
                                Size = UDim2.fromOffset(24, 24),
                                BackgroundTransparency = 1,
                                Image = scope:Switch(props.Stat)(Constants.StatIcons),
                                ImageColor3 = statColor,
                                LayoutOrder = 1,

                                [Children] = {
                                    StatGradeText = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasPotentialInfo) then
                                            local hasPotential = scope:IsValid(props.PotentialInfo.Potential, "string")

                                            return scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasPotential) then
                                                    return scope:StatGradeText({
                                                        Size = UDim2.new(0, 48, 0, 24),
                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                        Position = UDim2.fromScale(0.85, 0.8),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        Stat = props.Stat,
                                                        Potential = props.PotentialInfo.Potential,
                                                        Range = props.PotentialInfo.Range,
                                                        Value = props.PotentialInfo.Value,
                                                        TextSize = 16,
                                                        HasTooltip = true
                                                    })
                                                end
                                            end)
                                        end
                                    end)
                                }
                            },
                            ValueLabel = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = statValue,
                                TextSize = props.TextSize,
                                TextGradient = buffGradient,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = props.TextXAlignment,
                                LayoutOrder = 5,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),

                    Styling = scope:Sizeless({
                        ZIndex = -10,

                        [Children] = {
                            Color = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.75,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = statGradient,
                                        Transparency = NumberSequence.new(1, 0),
                                        Rotation = 90
                                    },
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            },
                            OuterStroke = scope:Stroke({
                                Thickness = 2,
                                CornerRadius = props.CornerRadius
                            }),
                            InnerStroke = scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.White,
                                Transparency = 0.75,
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = statGradient,
                                    Rotation = 90
                                }
                            })
                        }
                    })
                }
            }
        }
    }))
end
