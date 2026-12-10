local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

export type Bounds = { X: number, Y: number, W: number, H: number, Valid: boolean }

const EMPTY: Bounds = { X = 0, Y = 0, W = 0, H = 0, Valid = false }

-- Includes the object's own UIScale, so results are in its children's offset units.
local function getScale(object: Instance): number
    local scale = 1
    local current: Instance? = object
    while current do
        if current:IsA("GuiObject") then
            local uiScale = current:FindFirstChildOfClass("UIScale")
            if uiScale then
                scale *= uiScale.Scale
            end
        end
        current = current.Parent
    end
    return math.max(scale, 0.001)
end

local function getInset(object: Instance): Vector2
    local screenGui = object:FindFirstAncestorWhichIsA("ScreenGui")
    if screenGui and not screenGui.IgnoreGuiInset then
        return (GuiService:GetGuiInset())
    end
    return Vector2.zero
end

local function isVisible(target: GuiObject): boolean
    if not target.Parent or target.AbsoluteSize.X <= 0 or target.AbsoluteSize.Y <= 0 then
        return false
    end
    local current: Instance? = target
    while current do
        if current:IsA("GuiObject") and not current.Visible then
            return false
        elseif current:IsA("LayerCollector") and not current.Enabled then
            return false
        end
        current = current.Parent
    end
    return true
end

-- Tracks the target's padded rect in the host's local space every frame, so it follows
-- moves and resizes.
return function(
    scope: Fusion.Scope<typeof(Fusion)>,
    host: Fusion.Value<GuiObject?>,
    target: Fusion.UsedAs<GuiObject?>,
    padding: Fusion.UsedAs<number?>
): (Fusion.Value<Bounds>, Fusion.Value<Vector2>)
    local bounds = scope:Value(EMPTY)
    local hostSize = scope:Value(Vector2.zero)

    table.insert(
        scope,
        RunService.RenderStepped:Connect(function()
            local hostFrame = peek(host)
            if not hostFrame then
                return
            end
            local scale = getScale(hostFrame)
            local size = hostFrame.AbsoluteSize / scale
            if size ~= peek(hostSize) then
                hostSize:set(size)
            end

            local object = peek(target)
            local pad = peek(padding) or 0
            local nextBounds = EMPTY
            if object and isVisible(object) then
                local origin = hostFrame.AbsolutePosition + getInset(hostFrame)
                local position = (object.AbsolutePosition + getInset(object) - origin) / scale
                local objectSize = object.AbsoluteSize / scale
                nextBounds = {
                    X = position.X - pad,
                    Y = position.Y - pad,
                    W = objectSize.X + pad * 2,
                    H = objectSize.Y + pad * 2,
                    Valid = true
                }
            end

            local current = peek(bounds)
            if
                current.X ~= nextBounds.X
                or current.Y ~= nextBounds.Y
                or current.W ~= nextBounds.W
                or current.H ~= nextBounds.H
                or current.Valid ~= nextBounds.Valid
            then
                bounds:set(nextBounds)
            end
        end)
    )

    return bounds, hostSize
end
