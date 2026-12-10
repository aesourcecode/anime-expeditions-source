RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Motion = {}

-- Bezier

local Bezier = {}
Motion.Bezier = Bezier

function Bezier.Point(t, p0, p1, p2)
    local ab = p0:Lerp(p1, t)
    local bc = p1:Lerp(p2, t)

    return ab:Lerp(bc, t)
end

function Bezier.Direction(t, p0, p1, p2)
    local nextT = math.min(t + 0.01, 1)

    local current = Bezier.Point(t, p0, p1, p2)
    local nextPoint = Bezier.Point(nextT, p0, p1, p2)

    return (nextPoint - current).Unit
end

function Bezier.Length(p0, p1, p2, segments)
    segments = segments or 25

    local length = 0
    local previous = p0

    for i = 1, segments do
        local t = i / segments

        local point = Bezier.Point(t, p0, p1, p2)

        length += (point - previous).Magnitude

        previous = point
    end

    return length
end

function Bezier.ControlPoint(startPos, endPos, height, randomOffset)
    local middle = (startPos + endPos) / 2

    randomOffset = randomOffset or Vector3.zero

    return middle + Vector3.new(randomOffset.X, height, randomOffset.Z)
end

-- Tween

local Tween = {}
Motion.Tween = Tween

function Tween.Play(object, info, properties)
    local tween = TweenService:Create(object, info, properties)
    tween:Play()

    return tween
end

function Tween.Wait(object, info, properties)
    local tween = Tween.Play(object, info, properties)
    tween.Completed:Wait()

    return tween
end

function Tween.Number(startValue, endValue, info, callback)
    local value = Instance.new("NumberValue")
    value.Value = startValue

    local connection = value:GetPropertyChangedSignal("Value"):Connect(function()
        callback(value.Value)
    end)

    local tween = TweenService:Create(value, info, {
        Value = endValue
    })

    tween.Completed:Once(function()
        connection:Disconnect()
        value:Destroy()
    end)

    tween:Play()

    return tween
end

-- Formation

local Formation = {}
Motion.Formation = Formation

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

-- Projectile (uses Bezier)

local Projectile = {}
Motion.Projectile = Projectile

function Projectile.Fire(params)
    local projectile = params.Projectile

    local startPos = params.Start
    local endPos = params.End

    local control

    if params.ControlPoint then
        control = params.ControlPoint
    else
        control = Bezier.ControlPoint(startPos, endPos, params.Height or 6, params.RandomOffset)
    end

    local speed = params.Speed or 80

    local curveLength = Bezier.Length(startPos, control, endPos)

    local distance = 0

    local heartbeat

    heartbeat = RunService.Heartbeat:Connect(function(dt)
        distance += speed * dt * (params.TimeManager and params.TimeManager.Speed or 1)

        local t = math.clamp(distance / curveLength, 0, 1)

        local position = Bezier.Point(t, startPos, control, endPos)

        local direction = Bezier.Direction(t, startPos, control, endPos)

        projectile:PivotTo(CFrame.lookAt(position, position + direction))

        if params.Update then
            params.Update(t, projectile)
        end

        if t >= 1 then
            heartbeat:Disconnect()

            if params.OnHit then
                params.OnHit(position)
            end

            projectile:Destroy()
        end
    end)

    return heartbeat
end

-- Scale (uses Tween)

local Scale = {}
Motion.Scale = Scale

function Scale.Model(model, targetScale, info)
    return Tween.Number(model:GetScale(), targetScale, info, function(scale)
        model:ScaleTo(scale)
    end)
end

return Motion
