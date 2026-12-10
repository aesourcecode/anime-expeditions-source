local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return {
        scope:Stroke({
            Thickness = 2,
            Inset = 4,
            Color = Colors.Gray,
            Transparency = 0.75,
            CornerRadius = Constants.CornerRadius.Slot
        }),
        Decal = scope:New "ImageLabel" {
            Size = UDim2.fromScale(0.50, 0.50),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = Images.SlotDecals.AccessoryIcon,
            ImageTransparency = 0.5,
            ImageColor3 = Colors.Gray,
            ScaleType = Enum.ScaleType.Fit
        }
    }
end
