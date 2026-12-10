local RunService = game:GetService("RunService")
local part = script.Parent
local speed = -0.8

RunService.Heartbeat:Connect(function(dt)
    part.CFrame *= CFrame.Angles(0, math.rad(speed * dt * 60), 0)
end)
