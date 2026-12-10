local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Shine = require(Package.Components.Effects.Shine)
local Components = {
    Shine = Shine
}
local DefaultProperties: Shine.Properties = {
    Size = UDim2.fromOffset(560, 560),
    Image = "rbxassetid://122471716469880",
    ImageColor3 = Color3.fromRGB(149, 245, 240),
    ImageWidth = 560,
    ImageHeight = 560,
    Count = 3
}

return function(scope: Fusion.Scope, props: Shine.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Shine(props)
end
