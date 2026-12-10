local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TargetBounds = require(script.Parent.Parent.Tutorial.TargetBounds)

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

export type Properties = {
    Target: Fusion.UsedAs<GuiObject?>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Padding: Fusion.UsedAs<number?>,
    CornerRadius: Fusion.UsedAs<number?>,
    ZIndex: Fusion.UsedAs<number?>
}

-- Pulsing black + gradient frame and glow that follows the target, drawn above the dim.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local host = scope:Value(nil :: GuiObject?)
    local bounds = TargetBounds(scope, host, props.Target, props.Padding or 8)
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.Yellow)
    local osClock = scope:OsClock(false)
    local pulse = scope:Computed(function(use)
        return (math.sin(use(osClock) * 6) + 1) / 2
    end)
    local corner = scope:Computed(function(use)
        return UDim.new(0, use(props.CornerRadius) or 12)
    end)

    return host:set(scope:New "Frame" {
        Name = "TutorialHighlight",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Interactable = false,
        ZIndex = props.ZIndex,

        [Children] = scope:New "Frame" {
            Visible = scope:Computed(function(use)
                return use(bounds).Valid
            end),
            Position = scope:Computed(function(use)
                local r = use(bounds)
                return UDim2.fromOffset(r.X, r.Y)
            end),
            Size = scope:Computed(function(use)
                local r = use(bounds)
                return UDim2.fromOffset(r.W, r.H)
            end),
            BackgroundTransparency = 1,

            [Children] = {
                Glow = scope:New "UIShadow" {
                    Color = Colors.White,
                    Transparency = scope:Computed(function(use)
                        return math.lerp(0.85, 0.35, use(pulse))
                    end),
                    BlurRadius = UDim.new(0, 24),
                    Spread = UDim2.fromOffset(6, 6),
                    ZIndex = -1000
                },
                Outer = scope:Stroke({
                    Thickness = 3,
                    Inset = -3,
                    Color = Colors.Black,
                    CornerRadius = corner,
                    ZIndex = 1
                }),
                Inner = scope:Stroke({
                    Thickness = 3,
                    Color = Colors.White,
                    CornerRadius = corner,
                    ZIndex = 2,

                    [Children] = scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = 90
                    }
                })
            }
        }
    })
end
