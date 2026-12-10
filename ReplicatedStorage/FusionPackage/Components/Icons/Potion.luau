local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetIcon = require(Package.Components.Icons.AssetIcon)
local PotionProcessor = require(Package.Components.Processors.Potion)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Sizeless = require(Package.Components.Base.Sizeless),
    GradientShine = require(Package.Components.Effects.GradientShine),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    PotionProcessor = require(Package.Components.Processors.Potion)
}

export type Properties = AssetIcon.Properties & {
    Potion: Fusion.UsedAs<string?>,
    PotionStates: PotionProcessor.State?
}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local intro = props.IntroSpring or 1
    local potionStates = props.PotionStates or scope:PotionProcessor(props)
    local _imageTransparency = scope:Lerp(1, props.ImageTransparency, intro)

    return scope:AssetIcon(Utils.merge(props, {
        Asset = potionStates.Asset,
        Text = scope:Computed(function(use, scope: typeof(scope))
            if use(potionStates.IsActive) then
                local hasDuration = use(potionStates.HasDuration)
                if hasDuration then
                    local remainingTime = use(potionStates.RemainingTime) or 0
                    local formattedTime = Utils.formatTime(remainingTime, 1, "Short")
                    return formattedTime
                end

                local stacks = use(potionStates.Stacks) or 1
                return `{stacks}x`
            end
        end),

        [Keys.Tooltip] = props[Keys.Tooltip] or (props.HasTooltip and scope:Computed(function(
            use,
            scope: typeof(scope)
        )
            local ItemTooltip = require(Package.Components.Tooltips.AssetTooltip.Item)

            return ItemTooltip(scope, {
                ItemStates = potionStates
            })
        end))
    }))
end
