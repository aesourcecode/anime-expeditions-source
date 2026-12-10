local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local localPlayer = Players.LocalPlayer

-- Create black frame, because initial join data + dependencies require time to load
-- before Fusion can run
local screenGui = Instance.new("ScreenGui")
screenGui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.FullscreenExtension
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.DisplayOrder = 1000000
screenGui.Parent = localPlayer.PlayerGui

local blackCover = Instance.new("Frame")
blackCover.Size = UDim2.fromScale(1, 1)
blackCover.BackgroundColor3 = Color3.new()
blackCover.BackgroundTransparency = 0
blackCover.Parent = screenGui

-- Fusion
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local scoped = Fusion.scoped

local Components = {
    ScreenTransition = require(FusionPackage.Components.HUD.ScreenTransition)
}

local scope = scoped(Fusion, Components)
local isEnabled = scope:Value(true)

local teleportData = TeleportService:GetLocalPlayerTeleportData() or {}
local cleaning = false

scope:ScreenTransition({
    Enabled = isEnabled,
    Style = "Join",
    MapParameters = teleportData.QueueData,
    DisplayOrder = 1000000
})

-- Fade + destroy non fusion screen
local fadeTween = TweenService:Create(blackCover, TweenInfo.new(1, Enum.EasingStyle.Sine), {
    BackgroundTransparency = 1
})
fadeTween.Completed:Once(function()
    screenGui:Destroy()
end)
fadeTween:Play()

local function cleanup()
    if cleaning then
        return
    end
    cleaning = true

    task.wait(2)
    isEnabled:set(false)

    -- Report "Loading Complete" for the onboarding funnel now that the player has
    -- actually seen the end of the join screen. Nodes is required lazily so the black
    -- cover above never waits on it; a failure here must not block teardown.
    pcall(function()
        local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
        Nodes.JOIN_SCREEN_CLOSED:FireServer()
    end)

    task.wait(1)

    if scope then
        scope:doCleanup()
        scope = nil
    end
    cleaning = false
end

if localPlayer:GetAttribute("CloseJoinScreen") then
    cleanup()
else
    localPlayer:GetAttributeChangedSignal("CloseJoinScreen"):Once(cleanup)
end
