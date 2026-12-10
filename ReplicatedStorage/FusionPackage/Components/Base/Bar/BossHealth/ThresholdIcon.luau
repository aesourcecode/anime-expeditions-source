local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Icon_26px = require(Package.Components.Icons.Icon_26px)
local Components = {
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    KeywordTooltip = require(Package.Components.Tooltips.Base.Keyword),
    KeywordProcessor = require(Package.Components.Processors.Keyword)
}

type Properties = Icon_26px.Properties & {
    Threshold: Fusion.UsedAs<number>
}
local DefaultProperties: Properties = {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Icon = Images.Icons_26px.Skull,

    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local keywordStates = scope:KeywordProcessor("HealthThreshold")

    return scope:Icon_26px(Utils.merge(props, {
        Position = scope:Computed(function(use)
            local threshold = use(props.Threshold) or 0
            return UDim2.fromScale(threshold, 0.5)
        end),
        ImageGradient = keywordStates.Gradient,

        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:KeywordTooltip({
                KeywordStates = keywordStates
            })
        end
    }))
end
