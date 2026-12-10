local localPlayer = game.Players.LocalPlayer
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:FindFirstChildOfClass("Humanoid")

local camera = game.Workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Custom

if not humanoid then
    return
end
camera.CameraSubject = humanoid
