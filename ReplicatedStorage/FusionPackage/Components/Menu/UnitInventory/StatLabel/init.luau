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
    StatGradeLabel = require(Package.Components.Labels.StatGrade),
    StarDecal = require(Package.Components.Decals.StarDecal),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    NextFormattedStat = require(Package.Components.Processors.String.FormattedStat.Next),
    EquipmentMultiplierLabel = require(Package.Components.Menu.UnitInventory.StatLabel.EquipmentMultiplier)
}

type Properties = {
    Stat: Fusion.UsedAs<string>?,
    Value: Fusion.UsedAs<any>?,
    BuffDelta: Fusion.UsedAs<number>?,
    NextValue: Fusion.UsedAs<any>?,
    EquipmentMultiplier: Fusion.UsedAs<number>?,
    BuffMultiplier: Fusion.UsedAs<number>?,
    BuffAddition: Fusion.UsedAs<number>?,

    PotentialInfo: {
        Potential: Fusion.UsedAs<string>?,
        Range: Fusion.UsedAs<number>?,
        Value: Fusion.UsedAs<number>?
    },
    HideLabel: Fusion.UsedAs<boolean>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6),
    FlexMode = Enum.UIFlexMode.None,
    TextXAlignment = Enum.TextXAlignment.Right
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local statValue = scope:FormattedStat(props)
    local nextValue = scope:NextFormattedStat(props)
    local hasNextValue = scope:IsValid(props.NextValue)
    local hasPotentialInfo = scope:IsValid(props.PotentialInfo, "table")

    local hasEquipmentMultiplier = scope:IsValid(props.EquipmentMultiplier)
    local hasBuff = scope:Or(scope:IsValid(props.BuffMultiplier, "number"), scope:IsValid(props.BuffAddition, "number"))
    local isNextDifferent = scope:Computed(function(use, scope: typeof(scope))
        return use(statValue) ~= use(nextValue)
    end)
    local additiveSuffix = scope:Switch(props.Stat)(Constants.StatSuffixes)
    local statLabel = scope:Switch(props.Stat)(Constants.StatAbbreviations, props.Stat)

    -- Styling
    local statColor = scope:Switch(props.Stat)(Constants.StatColors)
    local isFlexDisabled = hasEquipmentMultiplier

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
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            Icon = scope:New "ImageLabel" {
                                Size = UDim2.fromOffset(24, 24),
                                BackgroundTransparency = 1,
                                Image = scope:Switch(props.Stat)(Constants.StatIcons),
                                ImageColor3 = statColor,
                                LayoutOrder = 1,

                                [Children] = {
                                    BuffMultiplier = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasBuff) then
                                            return scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Position = UDim2.fromScale(1, 1),
                                                AnchorPoint = Vector2.new(0.9, 0.8),
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local buffMultiplier = use(props.BuffMultiplier) or 1
                                                    local buffAddition = use(props.BuffAddition)

                                                    if buffMultiplier ~= 1 then
                                                        local multiplierText = `{Utils.roundNumber(buffMultiplier, 2)}x`
                                                        if buffAddition and buffAddition ~= 0 then
                                                            local suffix = use(additiveSuffix) or ""
                                                            local sign = if buffAddition > 0 then "+" else ""
                                                            return `{multiplierText} {sign}{Utils.convertNumber(
                                                                buffAddition,
                                                                1
                                                            )}{suffix}`
                                                        end
                                                        return multiplierText
                                                    elseif buffAddition then
                                                        local additiveSuffix = use(additiveSuffix) or ""
                                                        local sign = if buffAddition > 0 then "+" else ""
                                                        return `{sign}{Utils.convertNumber(buffAddition, 1)}{additiveSuffix}`
                                                    end
                                                end),
                                                TextGradient = buffGradient,
                                                TextSize = 16,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                TextXAlignment = Enum.TextXAlignment.Center
                                            })
                                        end
                                    end)
                                }
                            },
                            StatLabel = scope:Computed(function(use, scope: typeof(scope))
                                if not use(props.HideLabel) then
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromOffset(36, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = statLabel,
                                        TextSize = 18,
                                        TextColor3 = statColor,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        LayoutOrder = 2
                                    })
                                end
                            end),
                            EquipmentMultiplier = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasEquipmentMultiplier) then
                                    return scope:EquipmentMultiplierLabel({
                                        EquipmentMultiplier = props.EquipmentMultiplier,
                                        LayoutOrder = 4,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                end
                            end),
                            ValueLabel = scope:StyledTextLabel({
                                AutomaticSize = scope:Switch(isFlexDisabled)({
                                    [false] = Enum.AutomaticSize.Y,
                                    [true] = Enum.AutomaticSize.XY
                                }),
                                Text = statValue,
                                TextSize = 20,
                                TextGradient = buffGradient,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = props.TextXAlignment,
                                LayoutOrder = 5,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = scope:Switch(isFlexDisabled)({
                                        [false] = Enum.UIFlexMode.Fill,
                                        [true] = Enum.UIFlexMode.None
                                    })
                                }
                            }),
                            Next = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasNextValue) and use(isNextDifferent) then
                                    return {
                                        Arrow = scope:New "ImageLabel" {
                                            Size = UDim2.fromOffset(24, 24),
                                            BackgroundTransparency = 1,
                                            Image = "rbxassetid://17748089161",
                                            ImageTransparency = 0.5,
                                            LayoutOrder = 10,
                                            ZIndex = -10,

                                            [Children] = scope:New "UIGradient" {
                                                Transparency = NumberSequence.new({
                                                    NumberSequenceKeypoint.new(0, 1),
                                                    NumberSequenceKeypoint.new(0.5, 0),
                                                    NumberSequenceKeypoint.new(1, 0)
                                                })
                                            }
                                        },
                                        Next = scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = nextValue,
                                            TextSize = 20,
                                            TextGradient = buffGradient,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextXAlignment = props.TextXAlignment,
                                            LayoutOrder = 15,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = scope:Switch(isFlexDisabled)({
                                                    [false] = Enum.UIFlexMode.Fill,
                                                    [true] = Enum.UIFlexMode.None
                                                })
                                            }
                                        })
                                    }
                                end
                            end),
                            StatGradeLabel = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasNextValue) and use(hasPotentialInfo) then
                                    local hasPotential = scope:IsValid(props.PotentialInfo.Potential, "string")

                                    return scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasPotential) then
                                            return scope:StatGradeLabel({
                                                Size = UDim2.new(0, 48, 0, 24),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                Stat = props.Stat,
                                                Potential = props.PotentialInfo.Potential,
                                                Range = props.PotentialInfo.Range,
                                                Value = props.PotentialInfo.Value,
                                                TextSize = 20,
                                                CornerRadius = props.CornerRadius,
                                                LayoutOrder = 20
                                            })
                                        end
                                    end)
                                end
                            end)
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
