local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local Components = {
    EquipmentAccent = require(Package.Components.Effects.EquipmentAccent),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    EquipmentStars = require(script.Stars)
}

type Properties = {
    EquipmentStates: EquipmentProcessor.State?,
    AssetStates: AssetDataProcessor.State,
    PreviewRange: Fusion.UsedAs<boolean>?,
    DisplayType: Fusion.UsedAs<"Inventory" | "Slot" | "Textless">,
    Disabled: Fusion.UsedAs<boolean>?,
    Hidden: Fusion.UsedAs<boolean>?,

    TextGradient: Fusion.Spring<number>,
    ViewportScale: Fusion.Spring<number>,
    [any]: any
}
local DefaultProperties: Properties = {
    HoverSpring = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local equipmentStates = props.EquipmentStates or scope:EquipmentProcessor(props)
    local _showObtainments = scope:IsInvalid(props[OnEvent("Activated")])

    return {
        Gradient = equipmentStates.Gradient,

        Content = {
            ExaltedAccent = scope:EquipmentAccent({ Gradient = equipmentStates.AccentGradient }),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(props.DisplayType) == "Inventory" and use(equipmentStates.Equipped) then
                    return scope:Icon_26px({
                        Position = UDim2.fromScale(0.95, 0.05),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = Images.Icons_26px.Check,
                        ZIndex = 7,

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.Green,
                            Rotation = 90
                        }
                    })
                end
            end),
            Viewport = scope:AssetIcon({
                Size = UDim2.fromScale(0.8, 0.8),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AssetStates = equipmentStates,
                ImageColor3 = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Hidden) then
                        return Colors.Black
                    end
                    if use(props.Disabled) then
                        return Colors.Gray
                    end
                    return Colors.White
                end),
                HideText = true,
                ZIndex = 4,

                [Children] = scope:New "UIScale" {
                    Scale = props.ViewportScale
                }
            })
        },
        Inner = {
            Stars = scope:Block({
                Size = UDim2.new(0, 20, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.new(1, 0),
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, -4),
                Wraps = true,
                ZIndex = 4,

                [Children] = scope:EquipmentStars({
                    EquipmentStates = equipmentStates
                })
            })
        }
    }
end
