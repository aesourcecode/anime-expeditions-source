local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    SlotNumber: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local hasSlotNumber = scope:IsValid(props.SlotNumber)

    return {
        SlotNumber = scope:Computed(function(use, scope: typeof(scope))
            if use(hasSlotNumber) then
                return scope:StyledTextLabel({
                    Size = UDim2.fromScale(0.662, 0.16),
                    Position = UDim2.fromScale(0.89, 0.075),
                    AnchorPoint = Vector2.new(1, 0),
                    Text = props.SlotNumber,
                    StrokeTransparency = 0.5,
                    TextTransparency = 0,
                    TextScaled = true,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                })
            end
        end),
        Decal = scope:New "ImageLabel" {
            Size = UDim2.fromScale(0.94, 0.94),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = Images.SlotDecals.Default,
            ImageColor3 = Colors.White,
            ImageTransparency = 0.85,
            ZIndex = -1,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(0.09, 0)
                },
                scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.4, 0.75),
                        NumberSequenceKeypoint.new(0.6, 0.75),
                        NumberSequenceKeypoint.new(1, 0)
                    }),
                    Rotation = 45
                }
            }
        }
    }
end
