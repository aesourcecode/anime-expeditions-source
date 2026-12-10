local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetIcon = require(Package.Components.Icons.AssetIcon)
local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    AssetIcon = require(Package.Components.Icons.AssetIcon)
}

type Properties = ButtonBase.Properties & AssetIcon.Properties
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(80, 80)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:ButtonBase(Utils.merge(props, {
        Content = scope:AssetIcon(Utils.merge(props, {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5)
        }))
    }))
end
