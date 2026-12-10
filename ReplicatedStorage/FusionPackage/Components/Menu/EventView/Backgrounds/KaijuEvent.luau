local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    UIParticles = require(Package.Components.UIParticles.UIParticles)
}

return function(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, State, Components)
    local visible = scope:Fallback(props.Visible, true)
    local isEventView = scope:Fallback(props.IsEventView, true)
    local deviceScale = scope:DeviceScale()
    local leftInsetPadding = scope:InsetPadding("Left", UDim.new(0, 8))
    local particles = scope:UIParticles({
        Name = "KaijuEventParticles",
        Preset = "KaijuEvent",
        Size = UDim2.fromScale(1, 1),
        ZIndex = 1,
        Visible = visible,
        Enabled = visible,
        Paused = scope:Not(visible),
        SuspendWhenHidden = true,
        DestroyOnComplete = false
    })

    return scope:New "Frame" {
        Name = "KaijuScene",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(7, 9, 18),
        BorderSizePixel = 0,
        Visible = visible,
        [Children] = {
            EventScene = scope:New "Frame" {
                Name = "EventBackgroundContent",
                Size = scope:Computed(function(use)
                    if not use(isEventView) then
                        return UDim2.fromScale(1, 1)
                    end
                    local scale = use(deviceScale) or 1
                    local inset = use(leftInsetPadding) or UDim.new()
                    return UDim2.new(1, -440 * scale - inset.Offset, 1, 0)
                end),
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.xAxis,
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                [Children] = particles
            },
            -- The preset owns the animation. These veils keep bright passes behind the
            -- interface without changing the authored particle data. ReadabilityShade =
            -- scope:New "Frame" { Size = UDim2.fromScale(1, 1), BackgroundColor3 =
            -- Color3.new(), BackgroundTransparency = 0.58, BorderSizePixel = 0, ZIndex =
            -- 30, },
            NavigationShade = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(),
                BorderSizePixel = 0,
                ZIndex = 31,
                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0.1),
                        NumberSequenceKeypoint.new(0.3, 0.8),
                        NumberSequenceKeypoint.new(0.6, 1),
                        NumberSequenceKeypoint.new(1, 0.8)
                    })
                }
            }
        }
    }
end
