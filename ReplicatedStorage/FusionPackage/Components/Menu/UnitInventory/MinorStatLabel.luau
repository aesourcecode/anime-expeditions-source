local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    EquipmentMultiplierLabel = require(Package.Components.Menu.UnitInventory.StatLabel.EquipmentMultiplier)
}

export type Properties = ThemedBlock.Properties & {
    Stat: Fusion.UsedAs<string>?,
    DisplayName: Fusion.UsedAs<string>?,
    Value: Fusion.UsedAs<any>?,
    Icon: Fusion.UsedAs<string>?,
    HideLabel: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 32),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 6),
    Theme = "FutureGray",
    TextSize = 18
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local statValue = scope:FormattedStat(props)
    local statLabel = scope:Switch(props.Stat)(Constants.StatDisplayNames, props.DisplayName or props.Stat)
    local hasEquipmentMultiplier = scope:IsValid(props.EquipmentMultiplier)

    local statIcon = scope:Fallback(props.Icon, scope:Switch(props.Stat)(Constants.StatIcons))
    local hasIcon = scope:IsValid(statIcon)

    return scope:ThemedBlock(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip]
            or if props.HideLabel then scope:Switch(props.Stat)(Constants.StatDisplayNames, props.Stat) else nil,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) then
                    return scope:New "ImageLabel" {
                        Size = UDim2.fromOffset(20, 20),
                        BackgroundTransparency = 1,
                        Image = statIcon,
                        ImageTransparency = 0.5,
                        LayoutOrder = 1
                    }
                end
            end),
            StatLabel = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideLabel) then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromOffset(36, 0),
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = statLabel,
                        TextSize = props.TextSize,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 2
                    })
                end
            end),
            EquipmentMultiplier = scope:Computed(function(use, scope: typeof(scope))
                if use(hasEquipmentMultiplier) then
                    return scope:EquipmentMultiplierLabel({
                        EquipmentMultiplier = props.EquipmentMultiplier,
                        TextSize = props.TextSize,
                        LayoutOrder = 4,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                end
            end),
            ValueLabel = scope:StyledTextLabel({
                AutomaticSize = scope:Switch(hasEquipmentMultiplier)({
                    [false] = Enum.AutomaticSize.None,
                    [true] = Enum.AutomaticSize.XY
                }),
                Text = statValue,
                TextSize = props.TextSize,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextXAlignment = Enum.TextXAlignment.Right,
                TextWrapped = true,
                LayoutOrder = 5,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = scope:Switch(hasEquipmentMultiplier)({
                        [false] = Enum.UIFlexMode.Fill,
                        [true] = Enum.UIFlexMode.None
                    })
                }
            })
        }
    }))
end
