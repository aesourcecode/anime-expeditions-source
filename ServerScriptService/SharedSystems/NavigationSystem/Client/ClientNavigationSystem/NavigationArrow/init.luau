local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Signal = require("@packages/Signal")

local NavigationArrow = {}
NavigationArrow.__index = NavigationArrow

export type Target = CFrame | Vector3 | BasePart | Model

export type Params = {
    Player: Player?,
    TargetCFrame: CFrame?,
    Target: Target?,
    ArrowMesh: Instance?,
    Parent: Instance?,
    Radius: number?,
    Height: number?,
    SmoothSpeed: number?,
    HideWithinDistance: number?,
    MeshCFrameOffset: CFrame?
}

export type Class = typeof(setmetatable(
    {} :: {
        Player: Player,
        Target: Target?,
        Arrow: Instance?,
        Connection: RBXScriptConnection?,
        Parent: Instance,
        Radius: number,
        Height: number,
        SmoothSpeed: number,
        HideWithinDistance: number,
        MeshCFrameOffset: CFrame,
        CurrentCFrame: CFrame?,
        _isWithinHideDistance: boolean,
        ReachedTarget: Signal.Signal<number>
    },
    NavigationArrow
))

local DEFAULT_RADIUS = 7
local DEFAULT_HEIGHT = -1
local DEFAULT_SMOOTH_SPEED = 14
local DEFAULT_HIDE_WITHIN_DISTANCE = 8

local function configureVisual(instance: Instance)
    if instance:IsA("BasePart") then
        instance.Anchored = true
        instance.CanCollide = false
        instance.CanQuery = false
        instance.CanTouch = false
        instance.CastShadow = false
        return
    end

    for _, descendant in instance:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = false
            descendant.CanQuery = false
            descendant.CanTouch = false
            descendant.CastShadow = false
        end
    end
end

local function pivotVisual(instance: Instance, cframe: CFrame)
    cframe *= CFrame.Angles(0, math.pi, 0)

    if instance:IsA("Model") then
        instance:PivotTo(cframe)
    elseif instance:IsA("BasePart") then
        instance.CFrame = cframe
    end
end

local function setVisualVisible(instance: Instance?, visible: boolean)
    if not instance then
        return
    end

    if instance:IsA("BasePart") then
        instance.Transparency = visible and 0 or 1
        return
    end

    for _, descendant in instance:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.Transparency = visible and 0 or 1
        end
    end
end

function NavigationArrow.new(params: Params?): Class
    params = params or {}

    local self: Class = setmetatable({
        Player = params.Player or Players.LocalPlayer,
        Target = params.Target or params.TargetCFrame,
        Arrow = nil,
        Connection = nil,
        Parent = params.Parent or workspace.CurrentCamera or workspace,
        Radius = params.Radius or DEFAULT_RADIUS,
        Height = params.Height or DEFAULT_HEIGHT,
        SmoothSpeed = params.SmoothSpeed or DEFAULT_SMOOTH_SPEED,
        HideWithinDistance = params.HideWithinDistance or DEFAULT_HIDE_WITHIN_DISTANCE,
        MeshCFrameOffset = params.MeshCFrameOffset or CFrame.identity,
        CurrentCFrame = nil,
        _isWithinHideDistance = false,
        ReachedTarget = Signal.new()
    }, NavigationArrow)

    self.Arrow = self:CreateArrow()
    self:Start()

    return self
end

function NavigationArrow.CreateArrow(self: Class): Instance
    local arrow = script.Mesh:Clone()
    arrow.Name = "NavigationArrow"
    configureVisual(arrow)
    arrow.Parent = self.Parent
    setVisualVisible(arrow, self.Target ~= nil)
    return arrow
end

function NavigationArrow.ResetReachedState(self: Class)
    self._isWithinHideDistance = false
end

function NavigationArrow.SetTargetCFrame(self: Class, targetCFrame: CFrame?)
    self.Target = targetCFrame
    self.CurrentCFrame = nil
    self:ResetReachedState()
    setVisualVisible(self.Arrow, targetCFrame ~= nil)
end

function NavigationArrow.SetTarget(self: Class, target: Target?)
    self.Target = target
    self.CurrentCFrame = nil
    self:ResetReachedState()
    setVisualVisible(self.Arrow, target ~= nil)
end

function NavigationArrow.GetTargetPosition(self: Class): Vector3?
    local target = self.Target
    if typeof(target) == "CFrame" then
        return target.Position
    elseif typeof(target) == "Vector3" then
        return target
    elseif typeof(target) == "Instance" then
        if target:IsA("Model") then
            return target:GetPivot().Position
        elseif target:IsA("BasePart") then
            return target.Position
        end
    end

    return nil
end

function NavigationArrow.GetRootPart(self: Class): BasePart?
    local character = self.Player.Character
    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function NavigationArrow.Update(self: Class, dt: number)
    local arrow = self.Arrow
    local rootPart = self:GetRootPart()
    local targetPosition = self:GetTargetPosition()

    if not arrow or not rootPart or not targetPosition then
        setVisualVisible(arrow, false)
        return
    end

    local rootPosition = rootPart.Position
    local flatOffset = Vector3.new(targetPosition.X - rootPosition.X, 0, targetPosition.Z - rootPosition.Z)
    local distance = flatOffset.Magnitude

    if distance <= self.HideWithinDistance then
        if not self._isWithinHideDistance then
            self._isWithinHideDistance = true
            self.ReachedTarget:Fire(distance)
        end
        setVisualVisible(arrow, false)
        return
    end

    local direction = flatOffset.Unit
    local arrowPosition = rootPosition + direction * self.Radius + Vector3.new(0, self.Height, 0)
    local goalCFrame = CFrame.lookAt(arrowPosition, arrowPosition + direction, Vector3.yAxis) * self.MeshCFrameOffset

    if self.CurrentCFrame then
        local alpha = 1 - math.exp(-self.SmoothSpeed * math.clamp(dt, 0, 0.1))
        self.CurrentCFrame = self.CurrentCFrame:Lerp(goalCFrame, alpha)
    else
        self.CurrentCFrame = goalCFrame
    end

    pivotVisual(arrow, self.CurrentCFrame)
    setVisualVisible(arrow, true)
end

function NavigationArrow.Start(self: Class)
    if self.Connection then
        return
    end

    self.Connection = RunService.RenderStepped:Connect(function(dt)
        self:Update(dt)
    end)
end

function NavigationArrow.Stop(self: Class)
    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    setVisualVisible(self.Arrow, false)
end

function NavigationArrow.Destroy(self: Class)
    self:Stop()
    self.ReachedTarget:Destroy()

    if self.Arrow then
        self.Arrow:Destroy()
        self.Arrow = nil
    end
end

return NavigationArrow
