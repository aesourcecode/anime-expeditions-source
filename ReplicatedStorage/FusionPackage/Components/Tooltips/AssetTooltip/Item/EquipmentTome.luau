local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    EquipmentTooltip = require(Package.Components.Tooltips.AssetTooltip.Equipment),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

type Properties = BaseTooltip.Properties & {
    ItemStates: ItemProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)
    local equipmentData = scope:KeyOf(itemStates.Data, "Equipment")
    local equipmentStates = scope:EquipmentProcessor({ Data = equipmentData })

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Size = UDim2.fromOffset(560, 0),
        Title = scope:Computed(function(use)
            local equipmentName = use(equipmentStates.DisplayName) or "Equipment"
            return `{equipmentName} Tome`
        end),
        Subtitle = itemStates.DisplaySubType,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = itemStates.Gradient
        }),
        Description = scope:Computed(function(use)
            local description = use(itemStates.Description) or ""
            local equipmentName = use(equipmentStates.DisplayName)
            if equipmentName then
                return string.format(description, Utils.transparency(equipmentName, 0))
            end
            return string.format(description, "tome's")
        end),
        Gradient = itemStates.Gradient,

        Content = {
            scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Theme = "FutureGray",
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:EquipmentTooltip({
                        Size = UDim2.fromScale(1, 0),
                        AssetStates = equipmentStates,
                        EquipmentStates = equipmentStates,
                        HidePreview = true,
                        UIScale = 1
                    })
                }
            })
        },

        PreviewContent = scope:AssetIcon({
            Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
            AssetStates = itemStates,
            ImageTransparency = scope:Lerp(1, 0, intro),
            Shining = true,

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.4, 0),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Rotation = 90
            }
        })
    }))
end
