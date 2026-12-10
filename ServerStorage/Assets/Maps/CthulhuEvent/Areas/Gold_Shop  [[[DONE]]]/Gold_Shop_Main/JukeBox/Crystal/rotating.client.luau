local crystal = script.Parent
local runService = game:GetService("RunService")

local rotationSpeed = 20
local floatHeight = 0.3
local floatSpeed = 3.5

local basePosition = crystal.Position
local startTime = tick()

runService.Heartbeat:Connect(function()
    local t = tick() - startTime

    crystal.CFrame = crystal.CFrame * CFrame.Angles(0, math.rad(rotationSpeed) * runService.Heartbeat:Wait(), 0)
end)

runService.Heartbeat:Connect(function()
    local t = tick() - startTime
    local floatOffset = math.sin(t * floatSpeed) * floatHeight
    local currentRotation = crystal.Orientation
    crystal.CFrame = CFrame.new(basePosition + Vector3.new(0, floatOffset, 0))
        * CFrame.Angles(math.rad(currentRotation.X), math.rad(currentRotation.Y), math.rad(currentRotation.Z))
end)
