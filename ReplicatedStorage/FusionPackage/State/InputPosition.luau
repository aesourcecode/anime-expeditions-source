local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local MousePosition = require(Package.State.MousePosition)
local PropertyOf = require(Package.State.PropertyOf)
local _ServerTime = ReplicatedStorage:FindFirstChild("RealTime")

local deviceType
if UserInputService.TouchEnabled then
    deviceType = if UserInputService.MouseEnabled then Enum.DeviceType.Tablet else Enum.DeviceType.Phone
else
    deviceType = Enum.DeviceType.Desktop
end

return function(
    scope: Fusion.Scope,
    guiObject: Fusion.UsedAs<GuiObject>,
    isEnabled: Fusion.UsedAs<boolean>?
): Fusion.Value<number>
    local scope = Fusion.innerScope(scope, Fusion, { PropertyOf = PropertyOf, MousePosition = MousePosition })

    local mousePosition = scope:MousePosition(1 / 60)
    local absoluteSize = scope:PropertyOf(guiObject, "AbsoluteSize")
    local absolutePosition = scope:PropertyOf(guiObject, "AbsolutePosition")

    return scope:Computed(function(use, scope: typeof(scope))
        local deviceType = use(deviceType)
        if deviceType == Enum.DeviceType.Desktop and use(isEnabled) ~= false then
            local mousePosition = use(mousePosition) or Vector2.zero
            local absoluteSize = use(absoluteSize) or Vector2.one
            local absolutePosition = use(absolutePosition) or Vector2.zero
            local x = math.clamp((mousePosition.X - absolutePosition.X) / absoluteSize.X, 0, 1) - 0.5
            local y = math.clamp((mousePosition.Y - absolutePosition.Y) / absoluteSize.Y, 0, 1) - 0.5
            return Vector2.new(x, y)
        end
        return Vector2.zero
    end)
end
