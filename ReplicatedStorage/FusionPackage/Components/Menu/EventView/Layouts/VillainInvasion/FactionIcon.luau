local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

type Properties = Image.Properties & {
    Faction: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    ImageWidth = 400,
    ImageHeight = 400,
    ScaleType = Enum.ScaleType.Fit,
    GradientRotation = 45
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local image = scope:Switch(props.Faction)({
        Tartaros = "rbxassetid://116943659294397",
        Sword = "rbxassetid://75764625158089",
        Death = "rbxassetid://78092254819890",
        Dawn = "rbxassetid://92668513036349"
    })

    -- Styling
    local gradient = scope:Fallback(
        props.ImageGradient,
        scope:Switch(props.Faction)({
            Tartaros = Colors.Gradients.Green,
            Sword = Colors.Gradients.BrightBlue,
            Death = Colors.Gradients.BrightPurple,
            Dawn = Colors.Gradients.Light
        })
    )

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {},

            scope:Image(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                Image = image,
                ImageGradient = gradient,
                ZIndex = -10
            })),
            scope:SoftGlow(Utils.merge(props, {
                Size = UDim2.fromScale(1.5, 1.5),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageGradient = gradient,
                ZIndex = -20
            }))
        }
    }))
end
