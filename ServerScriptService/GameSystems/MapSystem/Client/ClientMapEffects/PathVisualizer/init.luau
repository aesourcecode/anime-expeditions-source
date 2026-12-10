local RunService = game:GetService("RunService")

local PathGeometry = require(script.PathGeometry)

local ARROW_DISTANCE = 15
local ARROW_SPEED = 20
local ROTATION_SMOOTHNESS = 15
local GROUND_SAMPLE_DISTANCE = 1
local GROUND_CACHE_LIFETIME = 1
local GROUND_OFFSET = Vector3.new(0, 0.3, 0)
local RAY_DIRECTION = Vector3.new(0, -100, 0)
local RENDER_BINDING = "PathVisualizer"
local MainPathId = "1"

local PathVisualizer = {}
PathVisualizer.__index = PathVisualizer

local function pathsEqual(a, b): boolean
    if not a or #a ~= #b then
        return false
    end
    for index, position in b do
        if a[index] ~= position then
            return false
        end
    end
    return true
end

local function setArrowColor(arrow, color: Color3, useTemplateTrail: boolean)
    arrow.Mesh.Color = color
    if not arrow.Trail then
        return
    end
    arrow.Trail.Color = if useTemplateTrail then arrow.TrailColor else ColorSequence.new(color)
end

local function setArrowVisible(arrow, visible: boolean)
    if arrow.Visible == visible then
        return
    end
    arrow.Visible = visible
    arrow.Mesh.LocalTransparencyModifier = if visible then 0 else 1
    if arrow.Trail then
        arrow.Trail:Clear()
        arrow.Trail.Enabled = visible and arrow.TrailEnabled
    end
end

function PathVisualizer.new(template: BasePart, getIgnoreList: () -> {})
    local folder = Instance.new("Folder")
    folder.Name = "PathVisualizers"
    local self = setmetatable({
        Template = template,
        GetIgnoreList = getIgnoreList,
        Folder = folder,
        Paths = {},
        Runs = {},
        Arrows = {},
        PartsToMove = {},
        CFramesToMove = {},
        RaycastParams = RaycastParams.new(),
        RaycastPrepared = false,
        Progress = 0,
        Enabled = true,
        Dirty = false,
        Bound = false,
        AlternatePathColor = nil
    }, PathVisualizer)
    self.CameraConnection = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        self.Folder.Parent = if self.Bound then workspace.CurrentCamera else nil
    end)
    return self
end

function PathVisualizer:_RefreshBinding()
    local shouldBind = self.Enabled and next(self.Paths) ~= nil and (self.Dirty or #self.Runs > 0)
    if shouldBind == self.Bound then
        return
    end
    self.Bound = shouldBind
    self.Folder.Parent = if shouldBind then workspace.CurrentCamera else nil
    if shouldBind then
        RunService:BindToRenderStep(RENDER_BINDING, Enum.RenderPriority.Camera.Value, function(dt)
            self:Step(dt)
        end)
    else
        RunService:UnbindFromRenderStep(RENDER_BINDING)
    end
end

function PathVisualizer:Show(paths)
    for pathIndex, path in paths do
        local pathId = tostring(pathIndex)
        if pathsEqual(self.Paths[pathId], path) then
            continue
        end
        self.Paths[pathId] = table.clone(path)
        self.Dirty = true
    end
    self:_RefreshBinding()
end

function PathVisualizer:Hide(paths)
    for pathIndex in paths do
        local pathId = tostring(pathIndex)
        if not self.Paths[pathId] then
            continue
        end
        self.Paths[pathId] = nil
        self.Dirty = true
    end
    if not next(self.Paths) then
        self:Clear()
    else
        self:_RefreshBinding()
    end
end

function PathVisualizer:Clear()
    table.clear(self.Paths)
    table.clear(self.Runs)
    table.clear(self.PartsToMove)
    table.clear(self.CFramesToMove)
    for _, arrow in self.Arrows do
        arrow.Mesh:Destroy()
    end
    table.clear(self.Arrows)
    self.Dirty = false
    self.Progress = 0
    self:_RefreshBinding()
end

function PathVisualizer:SetAlternatePathColor(color: Color3?)
    if self.AlternatePathColor == color then
        return
    end
    self.AlternatePathColor = color
    self.Dirty = true
    self:_RefreshBinding()
end

function PathVisualizer:SetEnabled(enabled: boolean)
    if self.Enabled == enabled then
        return
    end
    self.Enabled = enabled
    for _, arrow in self.Arrows do
        arrow.PreviousProgress = nil
        if arrow.Trail then
            arrow.Trail:Clear()
        end
    end
    self:_RefreshBinding()
end

function PathVisualizer:_Rebuild()
    self.Runs = PathGeometry.Build(self.Paths)
    local arrowCount = 0
    for _, run in self.Runs do
        run.ArrowCount = math.ceil(run.Length / ARROW_DISTANCE)
        run.FirstArrow = arrowCount + 1
        run.CycleLength = run.ArrowCount * ARROW_DISTANCE
        arrowCount += run.ArrowCount
    end

    for index = #self.Arrows + 1, arrowCount do
        local mesh = self.Template:Clone()
        mesh.Anchored = true
        mesh.CanCollide = false
        mesh.CanTouch = false
        mesh.CanQuery = false
        mesh.CastShadow = false
        mesh.LocalTransparencyModifier = 1
        local trail = mesh:FindFirstChildWhichIsA("Trail", true)
        local trailEnabled = trail and trail.Enabled
        local trailColor = trail and trail.Color
        if trail then
            trail.Enabled = false
        end
        mesh.Parent = self.Folder
        self.Arrows[index] = {
            Mesh = mesh,
            Trail = trail,
            TrailEnabled = trailEnabled,
            TrailColor = trailColor,
            Visible = false
        }
    end
    for index = #self.Arrows, arrowCount + 1, -1 do
        self.Arrows[index].Mesh:Destroy()
        self.Arrows[index] = nil
    end
    for _, arrow in self.Arrows do
        arrow.PreviousProgress = nil
        setArrowVisible(arrow, false)
    end
    for _, run in self.Runs do
        local useAlternateColor = self.AlternatePathColor ~= nil and run.PathId ~= MainPathId
        local color = if useAlternateColor then self.AlternatePathColor else self.Template.Color
        for index = 1, run.ArrowCount do
            setArrowColor(self.Arrows[run.FirstArrow + index - 1], color, not useAlternateColor)
        end
    end
    self.Dirty = false
    self:_RefreshBinding()
end

function PathVisualizer:_Raycast(position: Vector3)
    if not self.RaycastPrepared then
        self.RaycastParams.ExcludeInstances = self.GetIgnoreList()
        self.RaycastPrepared = true
    end
    return workspace:Raycast(position, RAY_DIRECTION, self.RaycastParams)
end

function PathVisualizer:_GetGroundSample(segment, index: number, now: number)
    local sample = segment.GroundSamples[index + 1]
    if sample and now < sample.Expires then
        return sample
    end
    local distance = math.min(index * GROUND_SAMPLE_DISTANCE, segment.Length)
    local position = segment.Start + segment.Direction * distance
    local hit = self:_Raycast(position)
    sample = {
        Position = if hit then hit.Position else position,
        Part = hit and hit.Instance,
        Normal = if hit then hit.Normal else Vector3.yAxis,
        Expires = now + (if hit then GROUND_CACHE_LIFETIME else 0.25)
    }
    segment.GroundSamples[index + 1] = sample
    return sample
end

function PathVisualizer:_GetGroundPosition(segment, distance: number, now: number): Vector3
    local lower = math.floor(distance / GROUND_SAMPLE_DISTANCE)
    local upper = math.min(lower + 1, math.ceil(segment.Length / GROUND_SAMPLE_DISTANCE))
    local first = self:_GetGroundSample(segment, lower, now)
    if lower == upper then
        return first.Position
    end
    local second = self:_GetGroundSample(segment, upper, now)

    -- Raycast precisely at steps, ledges, and changes in slope instead of bridging
    -- different surfaces.
    if
        (
            first.Part ~= second.Part
            and (not first.Part or not second.Part or math.abs(first.Position.Y - second.Position.Y) > 0.25)
        ) or first.Normal:Dot(second.Normal) < 0.99
    then
        local position = segment.Start + segment.Direction * distance
        local hit = self:_Raycast(position)
        return if hit then hit.Position else position
    end

    local startDistance = lower * GROUND_SAMPLE_DISTANCE
    local endDistance = math.min(upper * GROUND_SAMPLE_DISTANCE, segment.Length)
    return first.Position:Lerp(second.Position, (distance - startDistance) / (endDistance - startDistance))
end

function PathVisualizer:Step(dt: number)
    if not self.Enabled then
        return
    end
    if self.Dirty then
        self:_Rebuild()
    end
    if #self.Runs == 0 then
        return
    end

    debug.profilebegin("PathVisualizer.Update")
    self.Progress += dt * ARROW_SPEED
    self.RaycastPrepared = false
    table.clear(self.PartsToMove)
    table.clear(self.CFramesToMove)
    local now = os.clock()
    local alpha = 1 - math.exp(-dt * ROTATION_SMOOTHNESS)
    for _, run in self.Runs do
        for index = 1, run.ArrowCount do
            local arrow = self.Arrows[run.FirstArrow + index - 1]
            local progress = (self.Progress - run.Phase + (index - 1) * ARROW_DISTANCE) % run.CycleLength
            if progress >= run.Length then
                setArrowVisible(arrow, false)
                arrow.PreviousProgress = nil
                continue
            end

            local segment = PathGeometry.GetSegment(run, progress)
            local position = self:_GetGroundPosition(segment, progress - segment.RunStart, now) + GROUND_OFFSET
            local rotation = segment.Rotation
            local previous = arrow.PreviousProgress
            if previous and progress >= previous and dt * ARROW_SPEED < run.CycleLength then
                rotation = arrow.Mesh.CFrame.Rotation:Lerp(rotation, alpha)
            elseif arrow.Trail then
                arrow.Trail:Clear()
            end
            arrow.PreviousProgress = progress
            setArrowVisible(arrow, true)
            table.insert(self.PartsToMove, arrow.Mesh)
            table.insert(self.CFramesToMove, rotation + position)
        end
    end
    if #self.PartsToMove > 0 then
        workspace:BulkMoveTo(self.PartsToMove, self.CFramesToMove, Enum.BulkMoveMode.FireCFrameChanged)
    end
    debug.profileend()
end

function PathVisualizer:Destroy()
    self:Clear()
    self.CameraConnection:Disconnect()
    self.Folder:Destroy()
end

return PathVisualizer
