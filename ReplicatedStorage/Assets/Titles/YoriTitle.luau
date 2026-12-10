local ReplicatedFirst = game:GetService("ReplicatedFirst")
local PreloadedGifs = ReplicatedFirst:WaitForChild("PreloadedGifs")
local AnimationInfo = require(PreloadedGifs:WaitForChild("Yori"))
local Animation = AnimationInfo.Detailed

local Info = {}

Info.DisplayName = "Yori"
Info.Description = "Title for Yori"
Info.Hidden = true

Info.Type = "Title"
Info.Rarity = "Mythic"

Info.Icon = "rbxassetid://127345120309392"

Info.TitleText = "Yori"
Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 30, 30)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(48, 6, 6))
})

--

Info.Images = Animation.Frames
Info.ImageFPS = Animation.FPS
Info.ImageSize = Vector2.new(0.7, 0.15)
Info.ImageScale = 0.7

return Info
