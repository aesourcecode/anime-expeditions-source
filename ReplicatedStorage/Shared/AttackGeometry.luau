-- Shared presentation/hit contract. Only the server creates attack descriptors.
local Geometry = {}

function Geometry.IsFinite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function bounded(value, low, high, name)
    assert(Geometry.IsFinite(value) and value >= low and value <= high, "Invalid " .. name)
    return value
end

function Geometry.Normalize(area)
    assert(type(area) == "table", "Area must be a table")
    assert(typeof(area.CFrame) == "CFrame", "Area requires CFrame")
    for _, value in { area.CFrame:GetComponents() } do
        bounded(value, -1e7, 1e7, "CFrame")
    end
    -- Telegraphs describe horizontal ground shapes; reject tilted planes.
    assert(area.CFrame.UpVector:Dot(Vector3.yAxis) > 0.999, "Area must be horizontal")
    local result = {
        Shape = area.Shape,
        CFrame = area.CFrame,
        Height = bounded(area.Height or 8, 0.1, 1000, "Height"),
        Depth = bounded(area.Depth or 1, 0, 1000, "Depth")
    }
    if area.Shape == "Circle" or area.Shape == "Ring" then
        result.Radius = bounded(area.Radius, 0.1, 1000, "Radius")
        if area.Shape == "Ring" then
            result.InnerRadius = bounded(area.InnerRadius, 0, result.Radius - 0.01, "InnerRadius")
        end
    elseif area.Shape == "Box" then
        result.Width = bounded(area.Width, 0.1, 2000, "Width")
        result.Length = bounded(area.Length, 0.1, 2000, "Length")
    else
        error("Unsupported attack shape")
    end
    return table.freeze(result)
end

function Geometry.Contains(area, position, padding)
    if typeof(position) ~= "Vector3" then
        return false
    end
    if not Geometry.IsFinite(position.X) or not Geometry.IsFinite(position.Y) or not Geometry.IsFinite(position.Z) then
        return false
    end
    padding = if Geometry.IsFinite(padding) then math.clamp(padding, 0, 10) else 0
    local point = area.CFrame:PointToObjectSpace(position)
    if point.Y < -(area.Depth or 1) or point.Y > area.Height then
        return false
    end
    if area.Shape == "Box" then
        return math.abs(point.X) <= area.Width / 2 + padding and math.abs(point.Z) <= area.Length / 2 + padding
    end
    local distance = Vector2.new(point.X, point.Z).Magnitude
    return distance <= area.Radius + padding
        and (area.Shape ~= "Ring" or distance >= math.max(0, area.InnerRadius - padding))
end

function Geometry.ClockTime(clock, serverTime)
    if
        type(clock) ~= "table"
        or not Geometry.IsFinite(clock.Time)
        or not Geometry.IsFinite(clock.ServerTime)
        or not Geometry.IsFinite(clock.Speed)
        or not Geometry.IsFinite(serverTime)
    then
        return nil
    end
    return clock.Time + math.max(0, serverTime - clock.ServerTime) * math.clamp(clock.Speed, 0, 100)
end

return Geometry
