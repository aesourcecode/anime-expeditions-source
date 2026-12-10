local CameraMath = {}

CameraMath.DefaultYaw = 0
CameraMath.DefaultPitch = -22
CameraMath.DefaultZoom = 0
CameraMath.MinPitch = -30
CameraMath.MaxPitch = -15

function CameraMath.ClampZoom(zoom: number): number
    return math.clamp(zoom, 0, 1)
end

function CameraMath.ClampPitch(pitch: number): number
    return math.clamp(pitch, CameraMath.MinPitch, CameraMath.MaxPitch)
end

function CameraMath.WrapYaw(yaw: number): number
    return (yaw + 180) % 360 - 180
end

function CameraMath.DragYaw(yaw: number, deltaX: number, width: number): number
    return CameraMath.WrapYaw(yaw + deltaX / math.max(width, 1) * 240)
end

function CameraMath.DragPitch(pitch: number, deltaY: number, height: number): number
    return CameraMath.ClampPitch(pitch - deltaY / math.max(height, 1) * 45)
end

function CameraMath.PinchZoom(zoom: number, previousSpan: number, currentSpan: number): number
    if previousSpan < 8 or currentSpan < 8 then
        return CameraMath.ClampZoom(zoom)
    end

    return CameraMath.ClampZoom(zoom + math.log(currentSpan / previousSpan) / math.log(1.7))
end

function CameraMath.ZoomDistance(distance: number, zoom: number): number
    return distance / (1 + CameraMath.ClampZoom(zoom) * 0.55)
end

-- Place a fixed-size scene at the requested screen point. MouseCamera can then move the
-- actual camera without the models following and cancelling its motion.
function CameraMath.StageCFrame(
    camera: CFrame,
    point: Vector2,
    viewport: Vector2,
    fieldOfView: number,
    distance: number
): CFrame
    local focalLength = math.max(viewport.Y, 1) / (2 * math.tan(math.rad(fieldOfView) * 0.5))
    local position = Vector3.new(
        (point.X - viewport.X * 0.5) * distance / focalLength,
        (viewport.Y * 0.5 - point.Y) * distance / focalLength,
        -distance
    )
    return camera * CFrame.lookAt(position, Vector3.zero)
end

-- Framing moves the camera, never the avatar's anchor on the map. The shared focus
-- transform cancels out when placing the avatar relative to the scenery.
function CameraMath.SceneOffsets(
    center: Vector3,
    rootHeight: number,
    ground: Vector3,
    pitch: number,
    yaw: number
): (CFrame, CFrame)
    local origin = ground + Vector3.new(0, rootHeight, 0)
    local focus = origin + center
    local scenery = CFrame.Angles(math.rad(CameraMath.ClampPitch(pitch)), 0, 0) * CFrame.new(-focus)
    local avatar = scenery * CFrame.new(origin) * CFrame.Angles(0, math.rad(CameraMath.WrapYaw(yaw)), 0)
    return scenery, avatar
end

function CameraMath.FitScale(
    modelWidth: number,
    modelHeight: number,
    regionWidth: number,
    regionHeight: number,
    viewportHeight: number,
    fieldOfView: number,
    distance: number
): number
    local pixelsPerStud = math.max(viewportHeight, 1) / (2 * distance * math.tan(math.rad(fieldOfView) * 0.5))
    local heightFit = regionHeight * 0.67 / math.max(modelHeight, 1)
    local widthFit = regionWidth * 0.82 / math.max(modelWidth, 1)

    return math.clamp(math.min(heightFit, widthFit) / pixelsPerStud, 0.01, 3)
end

-- Perspective fit for one orientation. Used only while choosing a stable framing
-- envelope, never as a reaction to pointer rotation.
function CameraMath.FitMountedScale(
    modelSize: Vector3,
    rotation: CFrame,
    regionSize: Vector2,
    viewportHeight: number,
    fieldOfView: number,
    distance: number
): number
    local focalLength = math.max(viewportHeight, 1) / (2 * math.tan(math.rad(fieldOfView) * 0.5))
    local halfWidth = math.max(regionSize.X, 1) * 0.44
    local halfHeight = math.max(regionSize.Y, 1) * 0.37
    local fit = 3
    for _, x in { -0.5, 0.5 } do
        for _, y in { -0.5, 0.5 } do
            for _, z in { -0.5, 0.5 } do
                local corner = rotation:VectorToWorldSpace(modelSize * Vector3.new(x, y, z))
                for _, constraint in
                    {
                        { math.abs(corner.X), halfWidth },
                        { math.abs(corner.Y), halfHeight }
                    }
                do
                    local denominator = constraint[1] * focalLength + constraint[2] * corner.Z
                    if denominator > 0 then
                        fit = math.min(fit, constraint[2] * distance / denominator)
                    end
                end
            end
        end
    end
    return math.clamp(fit, 0.001, 3)
end

-- Fit the complete orbit once per model/viewport change. Rotation must never change
-- ScaleTo or camera distance; only explicit zoom can change magnification.
function CameraMath.FitOrbitScale(
    modelSize: Vector3,
    regionSize: Vector2,
    viewportHeight: number,
    fieldOfView: number,
    distance: number
): number
    local fit = 3
    for yaw = 0, 345, 15 do
        for _, pitch in { CameraMath.MinPitch, CameraMath.DefaultPitch, CameraMath.MaxPitch } do
            local rotation = CFrame.Angles(math.rad(pitch), math.rad(yaw), 0)
            fit = math.min(
                fit,
                CameraMath.FitMountedScale(modelSize, rotation, regionSize, viewportHeight, fieldOfView, distance)
            )
        end
    end
    return fit
end

return CameraMath
