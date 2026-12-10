const FLAT = Vector3.new(1, 0, 1)

local Zone = {}

function Zone.GetFlatDistance(a: Vector3, b: Vector3): number
    return ((a - b) * FLAT).Magnitude
end

function Zone.Contains(center: Vector3, radius: number, position: Vector3): boolean
    return Zone.GetFlatDistance(center, position) <= radius
end

function Zone.InBand(center: Vector3, direction: Vector3, halfWidth: number, position: Vector3): boolean
    return math.abs((position - center):Dot(direction)) <= halfWidth
end

return Zone
