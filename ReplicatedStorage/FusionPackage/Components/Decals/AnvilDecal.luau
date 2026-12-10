local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    BaseImage = BaseImage
}
type Properties = BaseImage.Properties & {
    Style: Fusion.UsedAs<"Filled" | "Outlined" | "FillOutline">?
}
local DefaultProperties = {
    Filled = "rbxassetid://102982235526977",
    Outlined = "rbxassetid://119294377337227",
    FillOutline = "rbxassetid://106715480626438",
    Style = "Filled",
    ImageWidth = 640,
    ImageHeight = 640,
    ScaleType = Enum.ScaleType.Fit
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    props.Image = scope:Switch(props.Style)(DefaultProperties)
    return scope:BaseImage(props)
end
