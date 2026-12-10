local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local PlayerModule = Players.LocalPlayer.PlayerScripts:WaitForChild("PlayerModule")
local CameraInput = require(PlayerModule:WaitForChild("CameraModule"):WaitForChild("CameraInput"))

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))

local disableStack = {}
local isEnabled = true

local function toggleCamera(enabled: boolean)
    CameraInput.setInputEnabled(enabled)
end

local function update()
    local shouldEnable = next(disableStack) == nil
    if shouldEnable ~= isEnabled then
        isEnabled = shouldEnable
        toggleCamera(shouldEnable)
    end
end

local function disableInput()
    local id = HttpService:GenerateGUID()
    disableStack[id] = true
    update()

    return function()
        if disableStack[id] then
            disableStack[id] = nil
            update()
        end
    end
end

Nodes.DISABLE_CAMERA_INPUT:Connect(disableInput)
Shared.Scope:BindAction("DisableCameraInput", disableInput)
