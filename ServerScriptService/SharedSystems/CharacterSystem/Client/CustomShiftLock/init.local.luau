local ReplicatedStorage = game:GetService("ReplicatedStorage")
const RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Player = game.Players.LocalPlayer
local SmoothShiftLock = require(script:WaitForChild("SmoothShiftLock"))

const function isDebugDisabled(): boolean
    return RunService:IsStudio() and workspace:GetAttribute("DisableShiftLock") == true
end

const function toggleShiftLock(state: boolean?)
    SmoothShiftLock:ToggleShiftLock(if isDebugDisabled() then false else state)
end

const function applyDebugOverride()
    if isDebugDisabled() then
        SmoothShiftLock:ToggleShiftLock(false)
    end
end

const debugConnection = if RunService:IsStudio()
    then workspace:GetAttributeChangedSignal("DisableShiftLock"):Connect(applyDebugOverride)
    else nil
applyDebugOverride()

Nodes.BIND_INPUT_BEGAN:InvokeSelf("ToggleShiftLock", function()
    toggleShiftLock()
end)

Nodes.TOGGLE_SHIFTLOCK:Connect(toggleShiftLock)

Nodes.GET_SHIFTLOCK_STATE:Connect(function()
    return SmoothShiftLock.Enabled
end)

local Character = Player.Character or Player.CharacterAdded:Wait()
Character.Destroying:Connect(function()
    if debugConnection then
        debugConnection:Disconnect()
    end
    SmoothShiftLock:Disable()
end)
