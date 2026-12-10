local localPlayer = game.Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local testGui = playerGui:WaitForChild("ScreenGui")

local animatedImage = require(script.ModuleScript)
local newImage = animatedImage.New({
    Image = "rbxassetid://111686977955628",

    TotalFrames = 51,
    Rows = 11,
    Collumns = 5,

    TotalTime = 1,
    Looped = true
})

newImage.Frame.Parent = testGui:WaitForChild("TestFrame")
newImage:Play()
