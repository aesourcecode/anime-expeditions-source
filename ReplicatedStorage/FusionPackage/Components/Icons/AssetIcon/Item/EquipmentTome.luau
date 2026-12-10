local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Image = require(Package.Components.Base.Image)
local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DefaultIcon = require(Package.Components.Icons.AssetIcon.Default),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

export type Properties = Image.Properties & {
    AssetStates: AssetDataProcessor.State,
    Asset: Fusion.UsedAs<string?>,
    Shining: Fusion.UsedAs<boolean>?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?
}
local DefaultProperties = {
    ScaleType = Enum.ScaleType.Fit,
    ImageTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local itemStates: ItemProcessor.State = scope:ItemProcessor(props)
    local equipmentData = scope:KeyOf(itemStates.Data, "Equipment")
    local equipmentStates = scope:EquipmentProcessor({ Data = equipmentData })

    return scope:DefaultIcon(Utils.merge(
        props,
        {
            AssetStates = itemStates,

            [Children] = {
                props[Children],

                scope:Sizeless({
                    [Children] = scope:Frame({
                        Size = UDim2.fromScale(2 / 3, 2 / 3),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),

                        [Children] = {
                            scope:Frame({
                                Size = UDim2.fromScale(0.65, 0.65),
                                Position = UDim2.fromScale(1, 1),
                                AnchorPoint = Vector2.one,

                                [Children] = {
                                    scope:DefaultIcon({
                                        AssetStates = equipmentStates,
                                        HasTooltip = true,

                                        [Keys.TooltipPosition] = props[Keys.TooltipPosition]
                                    })
                                }
                            })
                        }
                    })
                })
            }
        } :: Image.Properties
    ))
end
