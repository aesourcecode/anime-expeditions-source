local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

if Players.LocalPlayer.Name ~= "ghouldiary" and Players.LocalPlayer.Name ~= "AsianYellowM" then
    return
end

local textbutton = Instance.new("TextBox")
textbutton.Parent = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Main")
textbutton.AnchorPoint = Vector2.new(1, 1)
textbutton.Size = UDim2.fromScale(0.1, 0.05)
textbutton.Position = UDim2.fromScale(1, 1)

textbutton.FocusLost:Connect(function(enterPressed: boolean)
    if enterPressed then
        local rewards = Nodes.CLAIM_CODE:Request(textbutton.Text)
        rewards:Timeout(1)
    end
end)
