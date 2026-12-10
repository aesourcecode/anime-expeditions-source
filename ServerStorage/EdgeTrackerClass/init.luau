local RunService = game:GetService("RunService")

local EdgeTracker = {}
EdgeTracker.__index = EdgeTracker

export type Class = typeof(setmetatable(
    {} :: {
        Tracked: Instance?,
        Player: Player,
        Camera: Camera,

        Connection: RBXScriptConnection?,
        Gui: ScreenGui,
        Mark: Frame
    },
    EdgeTracker
))

export type Params = {
    Player: Player
}

-- Constructor
function EdgeTracker.new(params: Params): Class
    local self: Class = setmetatable({
        Player = params.Player,
        Camera = game.Workspace.CurrentCamera,

        Tracked = nil,
        Connection = nil,

        Gui = nil,
        Mark = nil
    }, EdgeTracker)

    self:Initialize()
    return self
end

function EdgeTracker.Initialize(self: Class)
    self.Gui = self:CreateGui()
    self.Mark = self:CreateMark()
end

function EdgeTracker.CreateGui(self: Class): ScreenGui
    local gui = Instance.new("ScreenGui")
    gui.Name = "EdgeTrackerGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = self.Player:WaitForChild("PlayerGui")
    return gui
end

function EdgeTracker.CreateMark(self: Class): Frame
    local mark = Instance.new("ImageLabel")
    mark.Name = "Marker"
    mark.Size = UDim2.fromOffset(40, 40)
    mark.AnchorPoint = Vector2.new(0.5, 0.5)
    mark.BackgroundColor3 = Color3.new(1, 1, 1)
    mark.BackgroundTransparency = 1
    mark.Image = "rbxassetid://153287167"
    mark.BorderSizePixel = 0
    mark.Visible = false
    mark.Parent = self.Gui
    return mark
end

function EdgeTracker.Track(self: Class, instance: Instance | Vector3 | CFrame)
    self.Tracked = instance

    if self.Connection then
        self.Connection:Disconnect()
    end

    self.Connection = RunService.RenderStepped:Connect(function()
        EdgeTracker.Update(self)
    end)
end

function EdgeTracker.GetTargetPosition(self: Class): Vector3?
    if typeof(self.Tracked) == "Instance" then
        return self.Tracked:GetPivot().Position
    elseif typeof(self.Tracked) == "Vector3" then
        return self.Tracked
    elseif typeof(self.Tracked) == "CFrame" then
        return self.Tracked.Position
    end
end

function EdgeTracker.Update(self: Class)
    if not self.Tracked or not self.Tracked.Parent then
        self.Mark.Visible = false
        return
    end

    local worldPosition = self:GetTargetPosition()
    if not worldPosition then
        self.Mark.Visible = false
        return
    end

    local viewportSize = self.Camera.ViewportSize
    local center = viewportSize / 2

    local screenPos, onScreen = self.Camera:WorldToViewportPoint(worldPosition)

    if onScreen and screenPos.Z > 0 then
        self.Mark.Visible = false
        return
    end

    self.Mark.Visible = true

    local direction = Vector2.new(screenPos.X - center.X, screenPos.Y - center.Y)

    if screenPos.Z < 0 then
        direction = -direction
    end

    if direction.Magnitude == 0 then
        direction = Vector2.new(0, -1)
    else
        direction = direction.Unit
    end

    -- Update rotation
    local angle = math.deg(math.atan2(direction.Y, direction.X))
    self.Mark.Rotation = angle - 90

    local halfSize = self.Mark.AbsoluteSize / 2

    local xBound = (direction.X > 0) and (viewportSize.X - halfSize.X - center.X) or (halfSize.X - center.X)
    local yBound = (direction.Y > 0) and (viewportSize.Y - halfSize.Y - center.Y) or (halfSize.Y - center.Y)

    local scaleX = xBound / direction.X
    local scaleY = yBound / direction.Y

    local scale = math.min(math.abs(scaleX), math.abs(scaleY))
    local finalPos = center + direction * scale
    self.Mark.Position = UDim2.fromOffset(finalPos.X, finalPos.Y)
end

return EdgeTracker
