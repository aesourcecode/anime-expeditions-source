local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local NavigationArrow = require(script:WaitForChild("NavigationArrow"))

local navigationArrow = NavigationArrow.new({
    Player = Players.LocalPlayer
})

Nodes.NAVIGATION_START:Connect(function(cframe: CFrame)
    navigationArrow:SetTargetCFrame(cframe)
end)

Nodes.NAVIGATION_END:Connect(function()
    navigationArrow:SetTarget()
end)

navigationArrow.ReachedTarget:Connect(function()
    navigationArrow:SetTarget()
    Nodes.PLAYER_NAVIGATION_TARGET_REACHED:FireServer()
end)
