local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SmallRarityStar = require(Package.Components.Tooltips.AssetTooltip.Equipment.SmallRarityStar)
}

type Properties = StyledBlock.Properties & EquipmentProcessor.Properties & {
    EquipmentStates: EquipmentProcessor.State,
    StatIndex: Fusion.UsedAs<number>,
    Animated: boolean?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    CornerRadius = UDim.new(0, 4),
    Animated = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local equipmentStates: EquipmentProcessor.State = props.EquipmentStates
    local statIndex = props.StatIndex or 1

    local isRandomized = scope:KeyOf(equipmentStates.RandomizedStats, statIndex)
    local isQualityVisible = scope:And(equipmentStates.DisplayQuality, isRandomized)

    local statStates = {
        Stat = scope:KeyOf(equipmentStates.Stats, statIndex, "Stat"),
        Value = scope:KeyOf(equipmentStates.Stats, statIndex, "Value"),
        MaxValue = scope:Switch(equipmentStates.PreviewRange)({
            [true] = scope:KeyOf(equipmentStates.MaxStats, statIndex, "Value")
        }),
        Quality = scope:Switch(isQualityVisible)({
            [true] = scope:KeyOf(equipmentStates.RawStats, statIndex, "Value")
        }),
        Rarity = scope:KeyOf(equipmentStates.Rarities, statIndex),
        Gradient = scope:KeyOf(equipmentStates.Gradients, statIndex),
        IsRandomized = scope:KeyOf(equipmentStates.RandomizedStats, statIndex)
    }
    local formattedStat = scope:Switch(statStates.Stat)(Constants.StatDisplayNames, statStates.Stat)
    local hasAccent = scope:And(scope:IsValid(equipmentStates.PassiveGradient), scope:Not(isRandomized))
    local isGlowing = scope:And(scope:Not(hasAccent), scope:IsEqual(statStates.Rarity, "Mythic"))

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            Random = scope:Computed(function(use, scope: typeof(scope))
                if use(statStates.IsRandomized) then
                    return scope:Icon_26px({
                        Icon = Images.Icons_26px.Dice,
                        ImageGradient = scope:ScrollingGradient({
                            ColorSequence = statStates.Gradient
                        }),
                        GradientRotation = 45,
                        LayoutOrder = 10,

                        [Keys.Tooltip] = scope:Output(Utils.roundNumber, statStates.Quality, 3)
                    })
                end
            end),

            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local formattedStat = use(formattedStat)
                    local value = use(statStates.Value) or 0
                    local maxValue = use(statStates.MaxValue)
                    local quality = use(statStates.Quality)
                    local sign = if value > 0 then "+" else ""
                    local formattedValue = `{sign}{value}%`

                    if maxValue and maxValue ~= value then
                        local maxSign = if maxValue > 0 then "+" else ""
                        formattedValue ..= ` to {maxSign}{maxValue}%`
                    end
                    if quality then
                        local percentage = Utils.roundNumber(quality * 100, 1)
                        formattedValue = Utils.weight(Utils.transparency(`({percentage}%) `, 0.5), "SemiBold")
                            .. formattedValue
                    end
                    return `{Utils.weight(formattedValue, "ExtraBold")} {Utils.transparency(formattedStat, 0.25)}`
                end),
                TextSize = 18,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextWrapped = true,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = scope:Switch(hasAccent)({ [true] = 1, Default = 2 }),
                Inset = 2,
                Color = scope:Switch(hasAccent)({ [true] = Colors.White, Default = Colors.DarkGray }),
                Transparency = scope:Switch(hasAccent)({ [true] = 0.7, Default = 0.5 }),
                CornerRadius = props.CornerRadius,
                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(hasAccent) then
                        return nil
                    end
                    return scope:New "UIGradient" { Color = equipmentStates.PassiveGradient, Rotation = 30 }
                end)
            }),
            scope:Stroke({
                Thickness = 2,
                Color = Colors.Black,
                CornerRadius = props.CornerRadius
            }),
            Glow = scope:Computed(function(use, scope: typeof(scope))
                if use(isGlowing) then
                    return scope:Stroke({
                        Thickness = 1,
                        Inset = 0,
                        Color = Colors.White,
                        Transparency = 0.75,
                        CornerRadius = props.CornerRadius,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = statStates.Gradient
                                })
                            }
                        }
                    })
                end
            end)
        }
    }))
end
