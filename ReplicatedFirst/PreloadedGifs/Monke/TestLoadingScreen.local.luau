local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local PreloadedGif = ReplicatedFirst:WaitForChild("PreloadedGifs")
local AnimatedLogo = require(PreloadedGif:WaitForChild("AnimeExpeditions"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- Animation
local currentAnimation = AnimatedLogo.Detailed
local images = currentAnimation.Frames
local totalFrames = #images
local frameDuration = currentAnimation.FPS

local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local frames = {}

for index, imageId in images do
    local imageLabel = Instance.new("ImageLabel")
    imageLabel.Visible = false
    imageLabel.BackgroundTransparency = 1
    imageLabel.Image = imageId
    imageLabel.Size = UDim2.fromScale(0.5, 0.5)
    imageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
    imageLabel.Position = UDim2.fromScale(0.5, 0.5)
    imageLabel.ZIndex = 2
    imageLabel.Parent = gui
    frames[index] = imageLabel
end

local elapsed = 0
local currentIndex = 1
frames[currentIndex].Visible = true

RunService.RenderStepped:Connect(function(dt)
    elapsed += dt

    if elapsed < frameDuration then
        return
    end
    elapsed -= frameDuration

    frames[currentIndex].Visible = false
    currentIndex += 1

    if currentIndex > totalFrames then
        currentIndex = 1
    end

    frames[currentIndex].Visible = true
end)

game:GetService("UserInputService").InputBegan:Connect(function(inp, gpe)
    if gpe then
        return
    end
    if inp.KeyCode == Enum.KeyCode.Z then
        gui.Enabled = not gui.Enabled
    end
end)
