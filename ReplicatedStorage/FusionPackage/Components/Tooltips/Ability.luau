local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel)
local Components = {
    AbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel)
}

type Properties = AbilityLabel.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(360, 0),
    StrokeTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:AbilityLabel(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            }
        }
    }))
end
