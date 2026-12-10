local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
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
        scope:New "Frame" {
            Size = UDim2.new(1, -16, 1, -16),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Colors.Gray,
            BackgroundTransparency = 0.85,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = Constants.CornerRadius.Slot - UDim.new(0, 3)
                }
            }
        }
    }
end
