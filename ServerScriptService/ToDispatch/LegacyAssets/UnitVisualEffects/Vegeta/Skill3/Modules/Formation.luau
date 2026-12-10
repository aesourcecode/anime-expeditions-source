local Formation = {}

local rng = Random.new()

local function getRandom(randomness)
    return randomness and rng:NextNumber(-randomness, randomness) or 0
end

function Formation.Circle(data)
    local positions = {}

    local origin = data.Origin
    local radius = data.Radius or 5
    local count = data.Count or 8
    local height = data.Height or 0
    local randomness = data.Randomness or 0

    for i = 1, count do
        local alpha = (i - 1) / count
        local angle = alpha * math.pi * 2
        local plane = data.Plane or "Horizontal"

        local offset

        if plane == "Horizontal" then
            offset = origin.RightVector * math.cos(angle) * (radius + getRandom(randomness))
                + origin.LookVector * math.sin(angle) * (radius + getRandom(randomness))
                + Vector3.yAxis * (height + getRandom(randomness))
        elseif plane == "VerticalX" then
            offset = origin.RightVector * (height + getRandom(randomness))
                + Vector3.yAxis * math.sin(angle) * (radius + getRandom(randomness))
                + origin.LookVector * math.cos(angle) * (radius + getRandom(randomness))
        elseif plane == "VerticalZ" then
            offset = origin.LookVector * (height + getRandom(randomness))
                + Vector3.yAxis * math.sin(angle) * (radius + getRandom(randomness))
                + origin.RightVector * math.cos(angle) * (radius + getRandom(randomness))
        end

        table.insert(positions, origin.Position + offset)
    end

    return positions
end

function Formation.SemiCircle(data)
    local positions = {}

    local origin = data.Origin
    local radius = data.Radius or 5
    local count = data.Count or 8
    local height = data.Height or 0
    local randomness = data.Randomness or 0

    local startAngle = data.StartAngle or -90
    local endAngle = data.EndAngle or 90

    for i = 1, count do
        local alpha = (i - 1) / (count - 1)

        local angle = math.rad(startAngle + (endAngle - startAngle) * alpha)

        local offset = origin.RightVector * math.cos(angle) * (radius + getRandom(randomness))
            + -origin.LookVector * math.sin(angle) * (radius + getRandom(randomness))
            + Vector3.yAxis * (height + getRandom(randomness))

        table.insert(positions, origin.Position + offset)
    end

    return positions
end

function Formation.Line(data)
    local positions = {}

    local origin = data.Origin
    local count = data.Count or 5
    local spacing = data.Spacing or 2

    for i = 1, count do
        table.insert(positions, origin.Position + origin.RightVector * ((i - (count + 1) / 2) * spacing))
    end

    return positions
end

function Formation.Grid(data)
    local positions = {}

    local origin = data.Origin
    local rows = data.Rows or 3
    local columns = data.Columns or 3
    local spacing = data.Spacing or 2

    for x = 1, columns do
        for z = 1, rows do
            local offset = origin.RightVector * ((x - (columns + 1) / 2) * spacing)
                + origin.LookVector * ((z - (rows + 1) / 2) * spacing)

            table.insert(positions, origin.Position + offset)
        end
    end

    return positions
end

return Formation
