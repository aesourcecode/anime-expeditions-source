local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DeviceScale = require(script.Parent.DeviceScale)
local Fusion = require("@packages/Fusion")

type PaddingDirection = "Left" | "Right" | "Top" | "Bottom"
type Insets = { Left: number, Top: number, Right: number, Bottom: number }

local isRunning = RunService:IsRunning()

local function getHardwareSafeAreaInsets()
    if not isRunning then
        if GuiService.ViewportDisplaySize == Enum.DisplaySize.Small then
            return {
                ["Bottom"] = 21,
                ["Left"] = 59,
                ["Right"] = 59,
                ["Top"] = 58
            }
        end
        return {
            ["Top"] = 58
        }
    end

    local playerGui = Players.LocalPlayer.PlayerGui
    local fullscreenGui = playerGui:FindFirstChild("_FullscreenTestGui")
    if not fullscreenGui then
        fullscreenGui = Instance.new("ScreenGui")
        fullscreenGui.Name = "_FullscreenTestGui"
        fullscreenGui.Parent = playerGui
        fullscreenGui.ScreenInsets = Enum.ScreenInsets.None
    end

    local deviceGui = playerGui:FindFirstChild("_DeviceTestGui")
    if not deviceGui then
        deviceGui = Instance.new("ScreenGui")
        deviceGui.Name = "_DeviceTestGui"
        deviceGui.Parent = playerGui
        deviceGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    end

    local tlInset = deviceGui.AbsolutePosition - fullscreenGui.AbsolutePosition
    local brInset = fullscreenGui.AbsolutePosition
        + fullscreenGui.AbsoluteSize
        - (deviceGui.AbsolutePosition + deviceGui.AbsoluteSize)
    local result: Insets = { Left = tlInset.X, Top = tlInset.Y, Right = brInset.X, Bottom = brInset.Y }

    return result
end

return function(
    scope: Fusion.Scope,
    paddingDirection: PaddingDirection,
    basePadding: Fusion.UsedAs<UDim>?,
    unscale: boolean?
): Fusion.Value<UDim>
    local deviceScale = if unscale then DeviceScale(scope) else 1
    local insets = getHardwareSafeAreaInsets()
    local directionInset = insets[paddingDirection] or 0

    return scope:Computed(function(use)
        local basePadding = use(basePadding) or UDim.new()
        local deviceScale = use(deviceScale) or 1
        return basePadding + UDim.new(0, directionInset / deviceScale)
    end)
end
