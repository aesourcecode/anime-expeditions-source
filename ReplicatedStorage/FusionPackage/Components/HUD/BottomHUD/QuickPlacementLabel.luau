local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = Block.Properties
local DefaultProperties = {
    Size = UDim2.fromOffset(640, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local placementState = scope:GetState("PlacementState")
    local isPlacingUnit = scope:IsValid(placementState)
    local isQuickPlacing = scope:Value(false)

    scope:BindInput("QuickPlacement", function(isPressed: boolean)
        isQuickPlacing:set(isPressed)
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(isPlacingUnit) and use(isQuickPlacing) then
            return scope:Block(Utils.merge(props, {
                [Children] = {
                    props[Children],

                    scope:Icon_26px({
                        Icon = Images.Icons_26px.Person,

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.BrightBlue,
                            Rotation = 90
                        }
                    }),
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "- Quick Placement -",
                        TextSize = 28,
                        TextGradient = Colors.Gradients.BrightBlue,
                        GradientRotation = 90,
                        LayoutOrder = 10
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Placing consecutively without deselection!",
                        TextSize = 22,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 20
                    })
                }
            }))
        end
    end)
end
