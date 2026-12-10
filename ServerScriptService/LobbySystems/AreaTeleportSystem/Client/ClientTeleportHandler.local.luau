local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

Nodes.PLAYER_SET_CAMERA_ORIENTATION:Connect(function(orientation: Vector3)
    local currentPosition = camera.CFrame.Position
    local x = math.rad(orientation.X)
    local y = math.rad(orientation.Y)
    local z = math.rad(orientation.Z)
    camera.CFrame = CFrame.new(currentPosition) * CFrame.fromOrientation(x, y, z)
end)

Nodes.PLAYER_SET_CAMERA_ZOOM:Connect(function(distance: number)
    local min, max = localPlayer.CameraMinZoomDistance, localPlayer.CameraMaxZoomDistance
    localPlayer.CameraMinZoomDistance = distance
    localPlayer.CameraMaxZoomDistance = distance
    task.wait()
    localPlayer.CameraMinZoomDistance = min
    localPlayer.CameraMaxZoomDistance = max
end)
