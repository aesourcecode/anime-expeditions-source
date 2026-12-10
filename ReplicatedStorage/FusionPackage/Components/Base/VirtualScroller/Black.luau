local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray)
local Components = {
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackStyledBlock = require(Package.Components.Base.StyledBlock.Black)
}

export type Properties = DarkGrayVirtualScroller.Properties
local DefaultProperties: Properties = {
    StyledBlockConstructor = Components.BlackStyledBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:DarkGrayVirtualScroller(props)
end
