-- Shared presentation for Exalted equipment and its equipped units.
local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)

return {
    Label = "Exalted Equipment",
    AccentGradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(179, 44, 130)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(135, 55, 205)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(156, 72, 214))
    }),
    SlotGradient = Colors.Gradients.Exalted,
    PassiveGradient = Colors.Gradients.BrightPurple,
    UnitWindowGradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Colors.Gradients.Secret.Keypoints[1].Value),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(135, 55, 205)),
        ColorSequenceKeypoint.new(1, Colors.Gradients.Secret.Keypoints[#Colors.Gradients.Secret.Keypoints].Value)
    })
}
