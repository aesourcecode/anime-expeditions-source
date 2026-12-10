local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PrimaryButton = PrimaryButton
}

type Properties = PrimaryButton.Properties & {
    Icon: Fusion.UsedAs<string>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:PrimaryButton(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Icon_26px({
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Icon = props.Icon
            })
        }
    }))
end
