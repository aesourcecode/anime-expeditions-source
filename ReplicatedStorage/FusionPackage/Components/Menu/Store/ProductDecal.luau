local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local ProductProcessor = require(Package.Components.Processors.Asset.Product)
local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ProductProcessor = require(Package.Components.Processors.Asset.Product)
}

type Properties = ButtonBase.Properties & {
    ProductStates: ProductProcessor.State?,
    ProductId: Fusion.UsedAs<number>,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?
}
local DefaultProperties = {
    Size = UDim2.new(0, 280, 1, 0),
    HorizontalAlignment = Enum.HorizontalAlignment.Left
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local productStates = props.ProductStates or scope:ProductProcessor(props)

    -- States
    local primaryReward = scope:KeyOf(productStates.BackgroundRewards, 1)
    local rewards = {
        primaryReward,
        scope:Fallback(scope:KeyOf(productStates.BackgroundRewards, 2), primaryReward),
        scope:Fallback(scope:KeyOf(productStates.BackgroundRewards, 3), primaryReward),
        scope:Fallback(scope:KeyOf(productStates.BackgroundRewards, 4), primaryReward)
    }

    return scope:New "CanvasGroup" {
        Size = props.Size,
        Position = props.Position or scope:Switch(props.HorizontalAlignment)({
            [Enum.HorizontalAlignment.Left] = UDim2.fromScale(0, 1),
            [Enum.HorizontalAlignment.Right] = UDim2.fromScale(1, 1)
        }),
        AnchorPoint = props.AnchorPoint or scope:Switch(props.HorizontalAlignment)({
            [Enum.HorizontalAlignment.Left] = Vector2.yAxis,
            [Enum.HorizontalAlignment.Right] = Vector2.one
        }),
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:AssetIcon({
                Size = UDim2.fromOffset(140, 140),
                Position = scope:Switch(props.HorizontalAlignment)({
                    [Enum.HorizontalAlignment.Left] = UDim2.fromScale(0, 0.6),
                    [Enum.HorizontalAlignment.Right] = UDim2.fromScale(1, 0.6)
                }),
                Rotation = scope:Switch(props.HorizontalAlignment)({
                    [Enum.HorizontalAlignment.Left] = -30,
                    [Enum.HorizontalAlignment.Right] = 30
                }),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Asset = rewards[2],
                ZIndex = 10
            }),
            scope:AssetIcon({
                Size = UDim2.fromOffset(180, 180),
                Position = scope:Switch(props.HorizontalAlignment)({
                    [Enum.HorizontalAlignment.Left] = UDim2.fromScale(0.2, 0.85),
                    [Enum.HorizontalAlignment.Right] = UDim2.fromScale(0.8, 0.85)
                }),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Asset = rewards[1],
                ZIndex = 20
            }),
            scope:AssetIcon({
                Size = UDim2.fromOffset(140, 140),
                Position = UDim2.fromScale(0.5, 0.85),
                Rotation = scope:Switch(props.HorizontalAlignment)({
                    [Enum.HorizontalAlignment.Left] = 30,
                    [Enum.HorizontalAlignment.Right] = -30
                }),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Asset = rewards[3],
                ZIndex = 10
            }),
            scope:AssetIcon({
                Size = UDim2.fromOffset(100, 100),
                Position = scope:Switch(props.HorizontalAlignment)({
                    [Enum.HorizontalAlignment.Left] = UDim2.fromScale(0.7, 0.95),
                    [Enum.HorizontalAlignment.Right] = UDim2.fromScale(0.3, 0.95)
                }),
                Rotation = scope:Switch(props.HorizontalAlignment)({
                    [Enum.HorizontalAlignment.Left] = 120,
                    [Enum.HorizontalAlignment.Right] = 120 - 180
                }),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Asset = rewards[4]
            })
        }
    }
end
