local Projection = {}

export type Placement = {
    Position: Vector2,
    Direction: Vector2,
    Edge: string
}

local EPSILON = 0.001

function Projection.Project(cameraPoint: Vector3, viewportSize: Vector2, fieldOfView: number, bounds: Rect): Placement?
    if viewportSize.X <= 0 or viewportSize.Y <= 0 or bounds.Width <= 0 or bounds.Height <= 0 then
        return nil
    end

    if
        not math.isfinite(cameraPoint.X)
        or not math.isfinite(cameraPoint.Y)
        or not math.isfinite(cameraPoint.Z)
        or cameraPoint.Magnitude < EPSILON
    then
        return nil
    end

    local screenCenter = viewportSize / 2
    local depth = -cameraPoint.Z
    local direction = Vector2.new(cameraPoint.X, -cameraPoint.Y)

    if depth > EPSILON then
        local focalLength = viewportSize.Y / (2 * math.tan(math.rad(fieldOfView) / 2))
        local projected = screenCenter + direction * (focalLength / depth)

        if
            projected.X >= 0
            and projected.X <= viewportSize.X
            and projected.Y >= 0
            and projected.Y <= viewportSize.Y
        then
            return nil
        end
    end

    -- Camera-space X/Y retain the correct side behind the camera; perspective division
    -- does not.
    if direction.Magnitude < EPSILON then
        direction = Vector2.new(0, 1)
    else
        direction = direction.Unit
    end

    local center = (bounds.Min + bounds.Max) / 2
    local halfSize = (bounds.Max - bounds.Min) / 2
    local xDistance = if math.abs(direction.X) > EPSILON then halfSize.X / math.abs(direction.X) else math.huge
    local yDistance = if math.abs(direction.Y) > EPSILON then halfSize.Y / math.abs(direction.Y) else math.huge
    local edge

    if xDistance < yDistance then
        edge = if direction.X < 0 then "Left" else "Right"
    else
        edge = if direction.Y < 0 then "Top" else "Bottom"
    end

    return {
        Position = center + direction * math.min(xDistance, yDistance),
        Direction = direction,
        Edge = edge
    }
end

-- Keep portraits readable when several friends are standing in the same direction.
function Projection.Spread(placements: { any }, bounds: Rect, spacing: number)
    for _, edge in { "Left", "Right", "Top", "Bottom" } do
        local vertical = edge == "Left" or edge == "Right"
        local edgePlacements = {}
        local minimum = if vertical then bounds.Min.Y else bounds.Min.X
        local maximum = if vertical then bounds.Max.Y else bounds.Max.X
        local cornerPadding = math.min(spacing / 2, (maximum - minimum) / 2)
        minimum += cornerPadding
        maximum -= cornerPadding

        for _, placement in placements do
            if placement.Edge == edge then
                placement.Coordinate = if vertical then placement.Position.Y else placement.Position.X
                table.insert(edgePlacements, placement)
            end
        end

        table.sort(edgePlacements, function(a, b)
            if a.Coordinate == b.Coordinate then
                return tostring(a.Key) < tostring(b.Key)
            end
            return a.Coordinate < b.Coordinate
        end)

        local gap = math.min(spacing, (maximum - minimum) / math.max(#edgePlacements - 1, 1))
        local previous = minimum - gap

        for _, placement in edgePlacements do
            placement.Coordinate = math.max(previous + gap, math.clamp(placement.Coordinate, minimum, maximum))
            previous = placement.Coordinate
        end

        local following = maximum + gap
        for index = #edgePlacements, 1, -1 do
            local placement = edgePlacements[index]
            placement.Coordinate = math.min(placement.Coordinate, following - gap)
            following = placement.Coordinate
            placement.Position = if vertical
                then Vector2.new(placement.Position.X, placement.Coordinate)
                else Vector2.new(placement.Coordinate, placement.Position.Y)
        end
    end
end

return Projection
