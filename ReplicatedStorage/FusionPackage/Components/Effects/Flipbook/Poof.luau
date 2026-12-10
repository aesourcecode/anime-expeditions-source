local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Flipbook = require(Package.Components.Effects.Flipbook)
local Components = {
    Flipbook = require(Package.Components.Effects.Flipbook)
}

return function(scope: Fusion.Scope, props: Flipbook.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    props.ImageData = {
        Id = "rbxassetid://14379750639",
        Width = 1024,
        Height = 1024,
        CellSize = Vector2.new(256, 256),
        CellCount = 6
    }

    return scope:Flipbook(props)
end
