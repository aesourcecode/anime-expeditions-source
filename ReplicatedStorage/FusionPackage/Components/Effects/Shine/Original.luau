local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Shine = require(Package.Components.Effects.Shine)
local Components = {
    Shine = require(Package.Components.Effects.Shine)
}
local DefaultProperties: Shine.Properties = {
    Image = "rbxassetid://14535996193"
}

return function(scope: Fusion.Scope, props: Shine.Properties)
    local scope = innerScope(scope, Fusion, State)
    local props = Utils.merge(DefaultProperties, props)
    return scope:Shine(props)
end
