-- Opt-in upright cylinders let large enemies be targeted at their surface.
local EnemyTargetBounds = {}

export type Definition = {
    Radius: number,
    Height: number,
    ModelOffset: Vector3
}

export type Bounds = {
    Center: Vector3,
    Radius: number,
    Height: number
}

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Server CFrames sit on the path; rendered models include their ground offset.
function EnemyTargetBounds.FromReplica(data, cframe: CFrame, rendered: boolean?): Bounds?
    local definition = data.TargetBounds
    if type(definition) ~= "table" then
        return nil
    end
    local radius, height = definition.Radius, definition.Height
    local offset = definition.ModelOffset
    if
        not finite(radius)
        or radius <= 0
        or not finite(height)
        or height <= 0
        or typeof(offset) ~= "Vector3"
        or not finite(offset.X)
        or not finite(offset.Y)
        or not finite(offset.Z)
    then
        return nil
    end

    local origin = cframe.Position - (if rendered then offset else Vector3.zero)
    return {
        Center = origin + Vector3.new(0, height / 2, 0),
        Radius = radius,
        Height = height
    }
end

-- Measure range to the cylinder surface, including its top and bottom caps.
function EnemyTargetBounds.InRadius(bounds: Bounds, origin: Vector3, radius: number): boolean
    local delta = bounds.Center - origin
    local horizontal = math.max(math.sqrt(delta.X * delta.X + delta.Z * delta.Z) - bounds.Radius, 0)
    local vertical = math.max(math.abs(delta.Y) - bounds.Height / 2, 0)
    return horizontal * horizontal + vertical * vertical <= radius * radius
end

-- Unit line attacks use upright boxes; rounded corners avoid expanded-box false hits.
function EnemyTargetBounds.InBox(bounds: Bounds, origin: CFrame, size: Vector3): boolean
    local center = origin:PointToObjectSpace(bounds.Center)
    local halfSize = size / 2
    if math.abs(center.Y) > halfSize.Y + bounds.Height / 2 then
        return false
    end
    local x = math.max(math.abs(center.X) - halfSize.X, 0)
    local z = math.max(math.abs(center.Z) - halfSize.Z, 0)
    return x * x + z * z <= bounds.Radius * bounds.Radius
end

local function distanceToSegmentSquared(x, z, directionX, directionZ, length)
    local projection = math.clamp(x * directionX + z * directionZ, 0, length)
    local dx = x - directionX * projection
    local dz = z - directionZ * projection
    return dx * dx + dz * dz
end

-- Check the circular footprint against the cone's wedge and finite range cap.
function EnemyTargetBounds.InCone(bounds: Bounds, origin: CFrame, target: CFrame, range: number, angle: number): boolean
    local delta = bounds.Center - origin.Position
    local vertical = math.max(math.abs(delta.Y) - bounds.Height / 2, 0)
    if vertical > range then
        return false
    end
    local reach = math.sqrt(math.max(range * range - vertical * vertical, 0))
    local direction = target.Position - origin.Position
    local magnitude = math.sqrt(direction.X * direction.X + direction.Z * direction.Z)
    if magnitude <= 0.000001 then
        return delta.X * delta.X + delta.Z * delta.Z <= bounds.Radius * bounds.Radius
    end
    local directionX, directionZ = direction.X / magnitude, direction.Z / magnitude
    local distance = math.sqrt(delta.X * delta.X + delta.Z * delta.Z)
    local halfAngle = math.rad(math.clamp(angle, 0, 360) / 2)
    local dot = if distance > 0 then (delta.X * directionX + delta.Z * directionZ) / distance else 1
    local closestSquared
    if dot >= math.cos(halfAngle) then
        closestSquared = math.max(distance - reach, 0) ^ 2
    else
        local cosine, sine = math.cos(halfAngle), math.sin(halfAngle)
        closestSquared = math.min(
            distanceToSegmentSquared(
                delta.X,
                delta.Z,
                directionX * cosine - directionZ * sine,
                directionX * sine + directionZ * cosine,
                reach
            ),
            distanceToSegmentSquared(
                delta.X,
                delta.Z,
                directionX * cosine + directionZ * sine,
                -directionX * sine + directionZ * cosine,
                reach
            )
        )
    end
    return closestSquared <= bounds.Radius * bounds.Radius
end

return table.freeze(EnemyTargetBounds)
