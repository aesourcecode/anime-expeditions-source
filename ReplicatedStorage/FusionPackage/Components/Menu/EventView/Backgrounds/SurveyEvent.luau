local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Components = {
    CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars)
}

-- The same checkered, ray and star components used by the other event pages.
return function(scope: Fusion.Scope, props)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local intro = scope:Intro(6)
    local gradient = props.EventStates.Gradient
    return scope:CheckeredGradient(Utils.merge(props, {
        Name = "SurveyEventBackground",
        PaddingLeft = UDim.new(),
        Gradient = gradient,
        OverlayTransparency = 0.55,
        ClipsDescendants = true,
        Content = {
            scope:ScreenRays({
                Size = UDim2.fromScale(1.05, 1.05),
                Intro = intro,
                Gradient = gradient,
                BackgroundTransparency = 0.87,
                ZIndex = 10
            }),
            scope:ScrollingStars({
                Gradient = gradient,
                ImageTransparency = 0.87,
                StepTime = 1 / 30,
                Speed = 0.015,
                ZIndex = 5
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BorderSizePixel = 0,
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.35,
                ZIndex = 15,
                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.35, 0.8),
                        NumberSequenceKeypoint.new(1, 0.2)
                    })
                }
            }
        }
    }))
end
