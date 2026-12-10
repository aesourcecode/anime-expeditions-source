const ToshiroIceZone = {}

function ToshiroIceZone.OrderCorners(points: { Vector3 }): { Vector3 }
    local centerX, centerZ = 0, 0
    for _, point in points do
        centerX += point.X / #points
        centerZ += point.Z / #points
    end

    const corners = table.clone(points)
    table.sort(corners, function(a, b)
        return math.atan2(a.Z - centerZ, a.X - centerX) < math.atan2(b.Z - centerZ, b.X - centerX)
    end)
    return corners
end

function ToshiroIceZone.Contains(corners: { Vector3 }, position: Vector3): boolean
    local isInside = false
    for index, corner in corners do
        const previous = corners[if index == 1 then #corners else index - 1]
        const straddles = (corner.Z > position.Z) ~= (previous.Z > position.Z)
        if not straddles then
            continue
        end

        const crossingX = corner.X + (position.Z - corner.Z) / (previous.Z - corner.Z) * (previous.X - corner.X)
        if position.X < crossingX then
            isInside = not isInside
        end
    end
    return isInside
end

return ToshiroIceZone
