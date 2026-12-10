--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ForceGizmo  -  draws the shape of every selected Force in the viewport so its reach can be seen:
    a Sphere's rings, a Cone's rim and sides, a Linear's box, a Vortex's cylinder, a hollow shape's
    Inner limit, and a short axis line. A travelling Force also gets its path and its end shape.
      init(ctx) -> { refresh, cleanup }; cleanup is final, the next setup makes a new gizmo
    Lines are pooled LineHandleAdornments in an unsaved folder under the runtime's host. A lost folder
    is made again at the next refresh; one left behind is removed by Modules/Leftovers (FOLDER_NAME).
    The shape sits where a play starts (after Spawn offsets, on its Link), read as the runtime reads it
    (TypeRegistry, Part/Force/Path.sketch, Fields.orient), so the drawing cannot drift.
    Mutates: its own folder only. Refreshed by a selection change (SelectionHandler), a selected
    Force's attributes, Link or AccelTarget, and the Force, its link or its Attachment's part moving.
    A linked Model or Camera moving does not refresh it.
]]

local VisualHost = require(script.Parent.Part.VisualHost)
local Fields = require(script.Parent.Part.Force.Fields)
local Path = require(script.Parent.Part.Force.Path)

local FOLDER_NAME = "ForceGizmo"
local LINE_COLOR = Color3.fromRGB(255, 190, 70)
local INNER_COLOR = Color3.fromRGB(255, 120, 70)
local PATH_COLOR = Color3.fromRGB(120, 200, 255)
local LINE_THICKNESS = 2
local LINE_TRANSPARENCY = 0.35
local RING_SEGMENTS = 32
local AXIS_LENGTH = 4
-- Frames a travelling Force's path is drawn through, and how far its ends must differ, in
-- studs or in degrees, before it counts as travelling.
local PATH_SAMPLES = 24
local MOVED_STUDS = 0.05
local TURNED_DEGREES = 1
-- The ObjectValues on a Force whose pick changes where it is.
local PICKED_VALUES = { "Link", "AccelTarget" }
-- More selected Forces than this are not drawn: the lines would hide the scene.
local MAX_FORCES = 8

return function(ctx)
    local TypeRegistry = ctx.TypeRegistry
    local readProp = ctx.util.readProp
    local Particle = ctx.Part

    local folder = nil
    local pool = {}
    local used = 0
    local connections = {}
    local refreshQueued = false
    -- Set by cleanup: a refresh queued before it (here or by SelectionHandler) draws
    -- nothing.
    local closed = false
    local gizmo = {}

    local function ensureFolder()
        if folder then
            return folder
        end
        folder = Instance.new("Folder")
        folder.Name = FOLDER_NAME
        folder.Archivable = false
        folder.Parent = VisualHost.root()
        return folder
    end

    local function line(from, to, color)
        local length = (to - from).Magnitude
        if length < 0.001 then
            return
        end
        used += 1
        local adornment = pool[used]
        if not adornment then
            adornment = Instance.new("LineHandleAdornment")
            adornment.Adornee = workspace.Terrain
            adornment.Archivable = false
            adornment.AlwaysOnTop = true
            adornment.Thickness = LINE_THICKNESS
            adornment.Transparency = LINE_TRANSPARENCY
            adornment.Parent = ensureFolder()
            pool[used] = adornment
        end
        adornment.Color3 = color
        adornment.CFrame = CFrame.lookAt(from, to)
        adornment.Length = length
        adornment.Visible = true
    end

    -- A circle of `radius` around `centre` in the plane of the unit vectors `first` and
    -- `second`.
    local function ring(centre, first, second, radius, color)
        if radius <= 0 then
            return
        end
        local previous = centre + first * radius
        for step = 1, RING_SEGMENTS do
            local angle = step / RING_SEGMENTS * math.pi * 2
            local point = centre + (first * math.cos(angle) + second * math.sin(angle)) * radius
            line(previous, point, color)
            previous = point
        end
    end

    local function drawSphere(frame, range, inner)
        local origin = frame.Position
        ring(origin, frame.RightVector, frame.UpVector, range, LINE_COLOR)
        ring(origin, frame.RightVector, frame.LookVector, range, LINE_COLOR)
        ring(origin, frame.UpVector, frame.LookVector, range, LINE_COLOR)
        ring(origin, frame.RightVector, frame.LookVector, inner, INNER_COLOR)
    end

    local function drawCone(frame, range, inner, angle)
        local origin = frame.Position
        local half = math.rad(math.clamp(angle, 0, 360)) / 2
        local rimCentre = origin + frame.LookVector * (range * math.cos(half))
        local rimRadius = range * math.sin(half)
        ring(rimCentre, frame.RightVector, frame.UpVector, rimRadius, LINE_COLOR)
        for _, side in ipairs({ frame.RightVector, -frame.RightVector, frame.UpVector, -frame.UpVector }) do
            line(origin, rimCentre + side * rimRadius, LINE_COLOR)
        end
        ring(
            origin + frame.LookVector * (inner * math.cos(half)),
            frame.RightVector,
            frame.UpVector,
            inner * math.sin(half),
            INNER_COLOR
        )
    end

    local function drawLinear(frame, range, inner, width, height)
        local origin = frame.Position
        local function corner(forward, right, up)
            return origin
                + frame.LookVector * forward
                + frame.RightVector * (right * width / 2)
                + frame.UpVector * (up * height / 2)
        end
        for _, pair in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
            line(corner(inner, pair[1], pair[2]), corner(range, pair[1], pair[2]), LINE_COLOR)
        end
        for _, forward in ipairs({ inner, range }) do
            line(corner(forward, 1, 1), corner(forward, 1, -1), LINE_COLOR)
            line(corner(forward, 1, -1), corner(forward, -1, -1), LINE_COLOR)
            line(corner(forward, -1, -1), corner(forward, -1, 1), LINE_COLOR)
            line(corner(forward, -1, 1), corner(forward, 1, 1), LINE_COLOR)
        end
    end

    -- The cylinder starts a little behind the Force, as far as it takes hold
    -- (Fields.VORTEX_UNDER).
    local function drawVortex(frame, range, inner, height)
        local origin = frame.Position
        local top = origin + frame.LookVector * height
        local base = origin - frame.LookVector * (height * Fields.VORTEX_UNDER)
        ring(origin, frame.RightVector, frame.UpVector, range, LINE_COLOR)
        ring(base, frame.RightVector, frame.UpVector, range, LINE_COLOR)
        ring(top, frame.RightVector, frame.UpVector, range, LINE_COLOR)
        for _, side in ipairs({ frame.RightVector, -frame.RightVector, frame.UpVector, -frame.UpVector }) do
            line(base + side * range, top + side * range, LINE_COLOR)
        end
        ring(origin, frame.RightVector, frame.UpVector, inner, INNER_COLOR)
    end

    local function hostFrame(item)
        if item:IsA("Attachment") then
            return item.WorldCFrame
        end
        return item.CFrame
    end

    local function number(item, key)
        local value = readProp(TypeRegistry, item, key)
        if type(value) ~= "number" then
            return 0
        end
        return value
    end

    local function drawShape(item, hostCF)
        local face = readProp(TypeRegistry, item, "EmissionDirection")
        local faceName = "Front"
        if typeof(face) == "EnumItem" then
            faceName = face.Name
        end
        local frame = Fields.orient(hostCF, faceName)
        local shape = readProp(TypeRegistry, item, "Shape")
        local range = number(item, "Range")
        local inner = math.min(number(item, "Inner"), range)
        if shape == "Cone" then
            drawCone(frame, range, inner, number(item, "Angle"))
        elseif shape == "Linear" then
            drawLinear(frame, range, inner, number(item, "Width"), number(item, "Height"))
        elseif shape == "Vortex" then
            drawVortex(frame, range, inner, number(item, "Height"))
        else
            drawSphere(frame, range, inner)
        end
        if shape ~= "Sphere" then
            line(
                frame.Position,
                frame.Position + frame.LookVector * math.min(AXIS_LENGTH, math.max(range, 0.5)),
                INNER_COLOR
            )
        end
    end

    local function drawForce(item)
        local data = Particle:GetData(item)
        if not data then
            drawShape(item, hostFrame(item))
            return
        end
        local frames = Path.sketch(Particle, item, data, PATH_SAMPLES)
        local first = frames[1]
        local last = frames[#frames]
        drawShape(item, first)
        local _, turned = first:ToObjectSpace(last):ToAxisAngle()
        if (last.Position - first.Position).Magnitude < MOVED_STUDS and math.deg(turned) < TURNED_DEGREES then
            return
        end
        for index = 2, #frames do
            line(frames[index - 1].Position, frames[index].Position, PATH_COLOR)
        end
        drawShape(item, last)
    end

    local function disconnectAll()
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
        table.clear(connections)
    end

    local function refreshSoon()
        if refreshQueued then
            return
        end
        refreshQueued = true
        task.defer(function()
            refreshQueued = false
            gizmo.refresh()
        end)
    end

    -- A part, or an Attachment and the part it sits on, moving.
    local function watchMoves(instance)
        if not (instance:IsA("BasePart") or instance:IsA("Attachment")) then
            return
        end
        table.insert(connections, instance:GetPropertyChangedSignal("CFrame"):Connect(refreshSoon))
        local parent = instance.Parent
        if instance:IsA("Attachment") and parent and parent:IsA("BasePart") then
            table.insert(connections, parent:GetPropertyChangedSignal("CFrame"):Connect(refreshSoon))
        end
    end

    local function watch(item)
        local config = TypeRegistry.getConfig(item)
        if config then
            table.insert(connections, config.AttributeChanged:Connect(refreshSoon))
        end
        -- Link Mode, Link source and Link Axes are attributes of the item itself.
        table.insert(connections, item.AttributeChanged:Connect(refreshSoon))
        watchMoves(item)
        for _, name in ipairs(PICKED_VALUES) do
            local holder = item:FindFirstChild(name)
            if holder and holder:IsA("ObjectValue") then
                table.insert(connections, holder.Changed:Connect(refreshSoon))
                if holder.Value then
                    watchMoves(holder.Value)
                end
            end
        end
    end

    function gizmo.refresh()
        if closed then
            return
        end
        disconnectAll()
        -- A folder removed from outside took its lines with it: the pool holds dead ones.
        if folder and not folder.Parent then
            folder = nil
            pool = {}
        end
        used = 0
        local drawn = 0
        for _, item in ipairs(ctx.selectedForces or {}) do
            if drawn >= MAX_FORCES then
                break
            end
            if item.Parent then
                drawn += 1
                watch(item)
                drawForce(item)
            end
        end
        for index = used + 1, #pool do
            pool[index].Visible = false
        end
    end

    function gizmo.cleanup()
        closed = true
        disconnectAll()
        if folder then
            folder:Destroy()
            folder = nil
        end
        pool = {}
        used = 0
    end

    return gizmo
end
