local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StatGradeLabel = require(Package.Components.Labels.StatGrade),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    NextFormattedStat = require(Package.Components.Processors.String.FormattedStat.Next)
}

type Properties = StyledBlock.Properties & {
    Stat: Fusion.UsedAs<string>?,
    Value: Fusion.UsedAs<any>?,
    NextValue: Fusion.UsedAs<any>?,
    BuffMultiplier: Fusion.UsedAs<number>?,
    BuffAddition: Fusion.UsedAs<number>?,

    PotentialInfo: {
        Potential: Fusion.UsedAs<string>?,
        Range: Fusion.UsedAs<number>?,
        Value: Fusion.UsedAs<number>?
    },

    Unit: Fusion.UsedAs<Types.UnitName>?,
    Data: Fusion.UsedAs<Types.UnitData>?,
    Upgrade: Fusion.UsedAs<number>?,
    HideLabel: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 36),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}
local _TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local statValue = scope:FormattedStat(props)
    local nextValue = scope:NextFormattedStat(props)
    local hasNextValue = scope:IsValid(props.NextValue)
    local hasPotentialInfo = scope:IsValid(props.PotentialInfo, "table")

    local hasBuff = scope:Or(scope:IsValid(props.BuffMultiplier, "number"), scope:IsValid(props.BuffAddition, "number"))
    local isNextDifferent = scope:Computed(function(use, scope: typeof(scope))
        return use(statValue) ~= use(nextValue)
    end)

    local statLabel = scope:Switch(props.Stat)(Constants.StatAbbreviations)
    local statColor = scope:Switch(props.Stat)(Constants.StatColors)
    local additiveSuffix = scope:Switch(props.Stat)({
        SPA = "s",
        CritChance = "%",
        CritDamage = "%",
        Farm = Constants.Yen
    })
    local buffGradient = scope:Computed(function(use, scope: typeof(scope))
        local buffMultiplier = use(props.BuffMultiplier) or 1
        local buffAddition = use(props.BuffAddition) or 0

        if buffMultiplier > 1 or buffAddition > 0 then
            return Colors.Gradients.Green
        elseif buffMultiplier < 1 or buffAddition < 0 then
            return Colors.Gradients.Red
        end
        return Colors.Gradients.SolidWhite
    end)

    return scope:StyledBlock(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip]
            or (props.HideLabel and scope:Switch(props.Stat)(Constants.StatDisplayNames, props.Stat)),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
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
                                            return `{multiplierText} {sign}{Utils.convertNumber(buffAddition, 1)}{suffix}`
                                        end
                                        return multiplierText
                                    elseif buffAddition then
                                        local additiveSuffix = use(additiveSuffix) or ""
                                        local sign = if buffAddition > 0 then "+" else ""
                                        return `{sign}{Utils.convertNumber(buffAddition)}{additiveSuffix}`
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
            ValueLabel = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = statValue,
                TextSize = 20,
                TextGradient = buffGradient,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextXAlignment = Enum.TextXAlignment.Center,
                LayoutOrder = 5,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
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
                            TextXAlignment = Enum.TextXAlignment.Center,
                            LayoutOrder = 15,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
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
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Stat = props.Stat,
                                Potential = props.PotentialInfo.Potential,
                                Range = props.PotentialInfo.Range,
                                Value = props.PotentialInfo.Value,

                                LayoutOrder = 20
                            })
                        end
                    end)
                end
            end)
        },

        Styling = {
            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,
                ZIndex = -10,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            },
            Color = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = statColor,
                BackgroundTransparency = 0.9,

                [Children] = {
                    -- scope:New "UIGradient" { Transparency = NumberSequence.new(0, 1),
                    -- },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            OuterStroke = scope:Stroke({
                Thickness = 2,
                Inset = 2,
                CornerRadius = props.CornerRadius,
                ZIndex = 10
            }),
            InnerStroke = scope:Stroke({
                Thickness = 2,
                Inset = 4,
                Color = statColor,
                Transparency = 0.75,
                CornerRadius = props.CornerRadius,
                ZIndex = 10
            })
        }
    }))
end
