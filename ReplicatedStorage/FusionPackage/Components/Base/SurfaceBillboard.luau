local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Input = require(Package.Shared.SurfaceBillboardInput)
local TooltipObjects = require(Package.Shared.TooltipState)
local peek = Fusion.peek

local SurfaceBillboard = {}
local PIXELS_PER_STUD = 256
local CANVAS_HEIGHT = 256
local INITIAL_WIDTH = 512
local PART_THICKNESS = 0.01
local MAX_POOL = 32
local LAYERS = { "Health", "Labels", "Status", "Tags" }

local owners = 0
local handles = {}
local pool = {}
local managedCanvases = {}
local folder
local disconnectInput
local changedParts, changedFrames = {}, {}
local cameraPosition, cameraRotation, cameraForward
local focalLength, deviceScale, nearDepth

local function hide(handle)
    if not handle or not handle.Alive then
        return
    end
    if handle.Visible then
        handle.Visible = false
        for _, canvas in handle.Canvases do
            canvas.Enabled = false
        end
    end
    if handle.Updater then
        handle.Updater.SetActive(false)
    end
end
SurfaceBillboard.Hide = hide

local function isVisibleInTree(gui, canvas)
    local node = gui
    while node and node ~= canvas do
        if node:IsA("GuiObject") and (not node.Visible or not node.Interactable) then
            return false
        end
        node = node.Parent
    end
    if node ~= canvas then
        return false
    end
    node = canvas
    while node do
        if node:IsA("LayerCollector") and not node.Enabled then
            return false
        end
        node = node.Parent
    end
    return canvas:IsDescendantOf(game)
end

local function contains(gui, point)
    local position, size = gui.AbsolutePosition, gui.AbsoluteSize
    return point.X >= position.X
        and point.Y >= position.Y
        and point.X < position.X + size.X
        and point.Y < position.Y + size.Y
end

local function query(position)
    local tooltipObjects = peek(TooltipObjects) or {}
    local hits = {}
    for handle in handles do
        if not handle.Visible or not handle.ScreenCenter or not handle.Scale then
            continue
        end
        local point = (position - handle.ScreenCenter) / handle.Scale + handle.CanvasSize * 0.5
        if point.X < 0 or point.Y < 0 or point.X > handle.CanvasSize.X or point.Y > handle.CanvasSize.Y then
            continue
        end
        for layerIndex, canvas in handle.Canvases do
            if not canvas.Enabled then
                continue
            end
            if handle.HitDirty[canvas] then
                local objects = {}
                for _, object in canvas:GetDescendants() do
                    if object:IsA("GuiObject") then
                        table.insert(objects, object)
                    end
                end
                handle.HitObjects[canvas] = objects
                handle.HitDirty[canvas] = nil
            end
            for index, object in handle.HitObjects[canvas] or {} do
                if not (tooltipObjects[object] or object.Active) then
                    continue
                end
                if not contains(object, point) or not isVisibleInTree(object, canvas) then
                    continue
                end
                local clipped = false
                local parent = object.Parent
                while parent and parent ~= canvas do
                    if parent:IsA("GuiObject") and parent.ClipsDescendants and not contains(parent, point) then
                        clipped = true
                        break
                    end
                    parent = parent.Parent
                end
                if not clipped then
                    table.insert(hits, {
                        Gui = object,
                        Depth = handle.Depth,
                        Layer = layerIndex,
                        Z = object.ZIndex,
                        Index = index
                    })
                end
            end
        end
    end
    table.sort(hits, function(a, b)
        if a.Depth ~= b.Depth then
            return a.Depth < b.Depth
        end
        if a.Layer ~= b.Layer then
            return a.Layer > b.Layer
        end
        if a.Z ~= b.Z then
            return a.Z > b.Z
        end
        return a.Index > b.Index
    end)
    local output = table.create(#hits)
    for index, hit in hits do
        output[index] = hit.Gui
    end
    return output
end

local function isManaged(gui)
    local canvas = gui:FindFirstAncestorWhichIsA("SurfaceGui")
    return canvas ~= nil and managedCanvases[canvas] ~= nil
end

local function ensureResources()
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "EnemyHealthSurfaceParts"
        folder.Parent = ReplicatedStorage
        disconnectInput = Input.Register(query, isManaged)
    end
end

local function createEntry()
    local part = Instance.new("Part")
    part.Name = "EnemyHealthSurface"
    part.Size = Vector3.new(INITIAL_WIDTH / PIXELS_PER_STUD, CANVAS_HEIGHT / PIXELS_PER_STUD, PART_THICKNESS)
    part.Anchored = true
    part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
    part.Transparency = 1
    part.Parent = folder
    local container = Instance.new("Folder")
    container.Name = "EnemyHealthLayers"
    local canvases, layers = {}, {}
    for index, name in LAYERS do
        local canvas = Instance.new("SurfaceGui")
        canvas.Name = name
        canvas.Adornee = part
        canvas.Enabled = false
        canvas.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
        canvas.CanvasSize = Vector2.new(INITIAL_WIDTH, CANVAS_HEIGHT)
        canvas.Face = Enum.NormalId.Back
        canvas.AlwaysOnTop = true
        canvas.LightInfluence = 0
        canvas.MaxDistance = 0
        canvas.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        -- Keep every layer at the same priority so nearer enemies occlude the whole
        -- display. Per-layer offsets can draw distant icons over near bars.
        canvas.ZOffset = 0
        canvas.ClipsDescendants = false
        canvas.ResetOnSpawn = false
        canvas.Parent = container
        canvases[index], layers[name] = canvas, canvas
    end
    return { Part = part, Container = container, Canvases = canvases, Layers = layers }
end

local function release(handle)
    if not handle.Alive then
        return
    end
    hide(handle)
    handle.Alive = false
    handles[handle] = nil
    handle.Owner[handle] = nil
    for _, connection in handle.Connections do
        connection:Disconnect()
    end
    for _, connection in handle.LayoutConnections do
        connection:Disconnect()
    end
    table.clear(handle.LayoutConnections)
    for _, canvas in handle.Canvases do
        managedCanvases[canvas] = nil
        canvas:ClearAllChildren()
    end
    handle.Container.Parent = nil
    if owners > 0 and #pool < MAX_POOL then
        table.insert(pool, {
            Part = handle.Part,
            Container = handle.Container,
            Canvases = handle.Canvases,
            Layers = handle.Layers
        })
    else
        handle.Container:Destroy()
        handle.Part:Destroy()
    end
    handle.Updater = nil
end

function SurfaceBillboard.Owner(scope)
    owners += 1
    local alive, owned = true, {}
    table.insert(scope, function()
        if not alive then
            return
        end
        alive = false
        for handle in owned do
            release(handle)
        end
        owners -= 1
        if owners == 0 then
            for _, entry in pool do
                entry.Container:Destroy()
                entry.Part:Destroy()
            end
            table.clear(pool)
            if disconnectInput then
                disconnectInput()
                disconnectInput = nil
            end
            if folder then
                folder:Destroy()
                folder = nil
            end
        end
    end)
    return function(displayScope)
        assert(alive, "Surface billboard owner was cleaned")
        ensureResources()
        local entry = table.remove(pool) or createEntry()
        local handle = {
            Alive = true,
            Visible = false,
            Owner = owned,
            Part = entry.Part,
            Container = entry.Container,
            Canvases = entry.Canvases,
            Layers = entry.Layers,
            CanvasSize = entry.Canvases[1].CanvasSize,
            Connections = {},
            LayoutConnections = {},
            HitObjects = {},
            HitDirty = {}
        }
        owned[handle], handles[handle] = true, true
        local function resizeForContent()
            if not handle.Alive then
                return
            end
            local width = INITIAL_WIDTH
            for _, canvas in handle.Canvases do
                for _, object in canvas:GetDescendants() do
                    if object:IsA("UIListLayout") then
                        width = math.max(width, object.AbsoluteContentSize.X + 64)
                    end
                end
            end
            local rounded = INITIAL_WIDTH
            while rounded < width do
                rounded *= 2
            end
            -- Grow only on content changes. Camera/enemy motion never changes the canvas.
            if rounded > handle.CanvasSize.X then
                handle.CanvasSize = Vector2.new(rounded, CANVAS_HEIGHT)
                handle.Part.Size =
                    Vector3.new(rounded / PIXELS_PER_STUD, CANVAS_HEIGHT / PIXELS_PER_STUD, PART_THICKNESS)
                for _, canvas in handle.Canvases do
                    canvas.CanvasSize = handle.CanvasSize
                end
            end
        end
        local function added(canvas, object)
            if object:IsA("GuiObject") then
                handle.HitDirty[canvas] = true
            end
            if object:IsA("UIListLayout") then
                handle.LayoutConnections[object] =
                    object:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resizeForContent)
            end
        end
        for _, canvas in handle.Canvases do
            managedCanvases[canvas] = handle
            handle.HitDirty[canvas] = true
            table.insert(
                handle.Connections,
                canvas.DescendantAdded:Connect(function(object)
                    added(canvas, object)
                end)
            )
            table.insert(
                handle.Connections,
                canvas.DescendantRemoving:Connect(function(object)
                    if object:IsA("GuiObject") then
                        handle.HitDirty[canvas] = true
                    end
                    local connection = handle.LayoutConnections[object]
                    if connection then
                        connection:Disconnect()
                        handle.LayoutConnections[object] = nil
                    end
                end)
            )
        end
        table.insert(displayScope, function()
            release(handle)
        end)
        return handle
    end
end

function SurfaceBillboard.BeginFrame(camera, scale)
    table.clear(changedParts)
    table.clear(changedFrames)
    local cf = camera.CFrame
    cameraPosition, cameraRotation, cameraForward = cf.Position, cf.Rotation, cf.LookVector
    focalLength = camera.ViewportSize.Y * 0.5 / math.tan(math.rad(camera.FieldOfView) * 0.5)
    deviceScale = math.max(scale, 0.001)
    nearDepth = -camera.NearPlaneZ + 0.01
end

function SurfaceBillboard.Render(handle, worldPosition, viewportPosition, scaleFactor, disableScaling, scaleMultiplier)
    if not handle or not handle.Alive then
        return
    end
    local depth = viewportPosition.Z
    local scale = if disableScaling then 1 else (1 - scaleFactor) + 12 * deviceScale / depth * scaleFactor
    scale *= scaleMultiplier or 1
    if not math.isfinite(scale) or scale <= 0 then
        hide(handle)
        return
    end
    local proxyDepth = focalLength / (PIXELS_PER_STUD * scale)
    if proxyDepth <= nearDepth then
        hide(handle)
        return
    end
    if handle.Updater then
        handle.Updater.SetActive(true)
        handle.Updater.Flush()
    end
    local position = cameraPosition + (worldPosition - cameraPosition) * (proxyDepth / depth)
    -- Back face lies half the thickness toward the camera; position that face exactly.
    local frame = cameraRotation + position + cameraForward * (PART_THICKNESS * 0.5)
    if frame ~= handle.LastFrame then
        handle.LastFrame = frame
        table.insert(changedParts, handle.Part)
        table.insert(changedFrames, frame)
    end
    handle.ScreenCenter = Vector2.new(viewportPosition.X, viewportPosition.Y)
    handle.Scale, handle.Depth = scale, depth
    if not handle.Visible then
        handle.Visible = true
        for _, canvas in handle.Canvases do
            canvas.Enabled = true
        end
    end
end

function SurfaceBillboard.EndFrame()
    if #changedParts > 0 then
        workspace:BulkMoveTo(changedParts, changedFrames, Enum.BulkMoveMode.FireCFrameChanged)
    end
    -- The batch is consumed synchronously; do not retain released parts while idle.
    table.clear(changedParts)
    table.clear(changedFrames)
end

return SurfaceBillboard
