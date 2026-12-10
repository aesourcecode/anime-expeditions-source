local RunService = game:GetService("RunService")
local part = script.Parent

local height = 0.2
local speed = 1

local baseCFrame = part.CFrame

RunService.Heartbeat:Connect(function()
    local time = tick() * speed
    local offsetY = math.sin(time) * height
    part.CFrame = baseCFrame + Vector3.new(0, offsetY, 0)
end)
