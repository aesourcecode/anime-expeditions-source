local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TraitProcessor = require(Package.Components.Processors.Trait),
    TraitTooltip = require(Package.Components.Tooltips.Base.Trait),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

type Properties = Frame.Properties & {
    Trait: Fusion.UsedAs<string?>,
    StepTime: Fusion.UsedAs<number>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    Animated: boolean?,
    HasTooltip: boolean?,
    HasGlow: boolean?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(48, 48),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    HasGlow = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local traitStates = scope:TraitProcessor(props)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(traitStates.HasTrait) then
            local hasIcon = scope:IsValid(traitStates.Icon, "string")

            return scope:Frame(Utils.merge(props, {
                [Keys.Tooltip] = props[Keys.Tooltip] or props.HasTooltip and function(scope: typeof(scope))
                    local scope = innerScope(scope, Fusion, State, Components)
                    return scope:TraitTooltip({ TraitStates = traitStates })
                end,

                [Children] = {
                    props[Children],

                    scope:New "UIAspectRatioConstraint" {},

                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(64 / 48, 64 / 48),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(traitStates.Icon, ""),
                        ImageTransparency = props.ImageTransparency,

                        [Children] = scope:New "UIGradient" {
                            Color = if props.Animated ~= false
                                then scope:ScrollingGradient({
                                    ColorSequence = traitStates.Gradient,
                                    StepTime = props.StepTime
                                })
                                else scope:Fallback(traitStates.Gradient, Colors.Gradients.White),
                            Rotation = 45
                        }
                    },
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(props.HasGlow) and use(hasIcon) then
                            return scope:SoftGlow({
                                Size = UDim2.fromScale(1.5, 1.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = props.ImageTransparency,
                                ZIndex = -10,

                                [Children] = scope:New "UIGradient" {
                                    Color = if props.Animated ~= false
                                        then scope:ScrollingGradient({
                                            ColorSequence = traitStates.Gradient,
                                            StepTime = props.StepTime
                                        })
                                        else scope:Fallback(traitStates.Gradient, Colors.Gradients.White),
                                    Rotation = 45
                                }
                            })
                        end
                    end)
                }
            }))
        end
    end)
end
