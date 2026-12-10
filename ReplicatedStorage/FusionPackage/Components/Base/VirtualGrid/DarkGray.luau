local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray)
local VirtualGrid = require(Package.Components.Base.VirtualGrid)
local Components = {
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    CanScroll = require(Package.Components.Processors.CanScroll)
}

export type Properties = VirtualGrid.Properties & DarkGrayScrollingFrame.Properties
local DefaultProperties: Properties = {
    ScrollBarInset = UDim.new(0, 4),
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12),
    ScrollingFrameConstructor = Components.VirtualGrid
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local scrollingFrame = props.ScrollingFrame or scope:Value()
    local canScrollState = scope:CanScroll(scrollingFrame)
    local canScrollOutput = props.CanScroll or scope:Value(false)
    local canScroll = scope:Or(canScrollState, canScrollOutput)

    return scope:DarkGrayScrollingFrame(Utils.merge(props, {
        ScrollingFrame = scrollingFrame,
        CanScroll = canScrollOutput,

        PaddingRight = scope:Switch(canScroll)({
            Default = UDim.new(),
            [true] = scope:Computed(function(use, scope: typeof(scope))
                local scrollBarInset = use(props.ScrollBarInset) or UDim.new()
                return -scrollBarInset - scrollBarInset - scrollBarInset
            end)
        })
    }))
end
