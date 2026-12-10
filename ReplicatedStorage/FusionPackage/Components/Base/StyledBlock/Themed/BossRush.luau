local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    UICorner = require(Package.Components.Base.UICorner),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    UIParticles = require(Package.Components.UIParticles.UIParticles)
}
export type Properties = StyledBlock.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    BackgroundColor3 = Colors.White,
    Gradient = Colors.Gradients.EclipseCorruption,
    CornerRadius = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:UIParticles({
            Preset = "BossRushFrame",
            Gradient = props.Gradient
        })
    }
end
