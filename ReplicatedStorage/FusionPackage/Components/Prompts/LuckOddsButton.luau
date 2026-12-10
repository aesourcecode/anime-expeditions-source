local Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
local Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local Images = require("@game/ReplicatedStorage/FusionPackage/Images")
local Keys = require("@game/ReplicatedStorage/FusionPackage/Keys")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local Utils = require("@game/ReplicatedStorage/FusionPackage/Utils")
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require("@game/ReplicatedStorage/FusionPackage/Components/Base/PrimaryButton"),
    SessionBoosts = require("@game/ReplicatedStorage/FusionPackage/Components/Processors/SessionBoosts"),
    LuckPotionOdds = require("./LuckPotionOdds")
}

export type Properties = {
    Product: string,
    Size: Fusion.UsedAs<UDim2>?,
    IconSize: Fusion.UsedAs<UDim2>?,
    [any]: any
}

local function getLuckPotion(product: string): string?
    local productInfo = Dependencies.Information.Products.List[product]
    local rewards = productInfo and productInfo.Rewards
    if typeof(rewards) ~= "table" then
        return nil
    end
    for _, reward in rewards do
        local potionInfo = Dependencies.Information.Potions:GetInfo(reward.Asset)
        if potionInfo and potionInfo.BannerLuck then
            return reward.Asset
        end
    end
    return nil
end

return function(scope: any, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local potion = getLuckPotion(props.Product)
    if not potion then
        return nil
    end

    local productInfo = Dependencies.Information.Products.List[props.Product] or {}
    local sessionBoosts = scope:SessionBoosts()

    return scope:PrimaryButton(Utils.merge(props, {
        Size = props.Size or UDim2.fromOffset(56, 56),
        Icon = Images.Icons_26px.Question,
        IconSize = props.IconSize,
        Alignment = "Center",
        Gradient = Colors.Gradients.DarkGrey,
        ZIndex = props.ZIndex or 50,

        [Keys.Tooltip] = "Odds Info",
        [OnEvent("Activated")] = function()
            scope:LuckPotionOdds({
                Potion = potion,
                Title = Dependencies.Information:GetAssetDisplayName(potion) or potion,
                Gradient = productInfo.Gradient,
                CurrentLuck = peek(sessionBoosts.Multipliers.BannerLuckBoost) or 0,
                PotionActive = (peek(sessionBoosts.Sources.BannerLuckBoost) or {})[potion] ~= nil
            })
        end
    }))
end
