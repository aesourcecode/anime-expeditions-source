local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray)
local Components = {
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    BlackStyledBlock = require(Package.Components.Base.StyledBlock.Black)
}

export type Properties = DarkGrayVirtualGrid.Properties
local DefaultProperties: Properties = {
    StyledBlockConstructor = Components.BlackStyledBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:DarkGrayVirtualGrid(props)
end
