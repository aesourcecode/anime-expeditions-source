local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local MenuButton = require(script.Parent)
local Components = {
    MenuButton = require(script.Parent)
}

type Properties = MenuButton.Properties & {}
local DefaultProperties = {
    Size = UDim2.fromOffset(64, 64),
    CornerRadius = UDim.new(0, 8),
    StrokeThickness = 3,
    ButtonConstructor = require(script.Parent.Default)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:MenuButton(Utils.merge(props, {
        Label = ""
    }))
end
