local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    Image = require(Package.Components.Base.Image),
    MapProcessor = require(Package.Components.Processors.Map)
}

export type Properties = Image.Properties & MapProcessor.Properties & {
    MapStates: MapProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(560, 560),
    ImageWidth = 560,
    ImageHeight = 560,
    ScaleType = Enum.ScaleType.Stretch
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local mapStates: MapProcessor.State = props.MapStates or scope:MapProcessor(props)

    return scope:Image(Utils.merge(props, {
        Image = scope:Fallback(mapStates.PreviewArt, "")
    }))
end
