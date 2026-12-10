local RunService = game:GetService("RunService")

local Bezier = require(script.Parent.Bezier)

local Projectile = {}

function Projectile.Fire(params)
    local projectile = params.Projectile

    local startPos = params.Start
    local endPos = params.End

    local control

    if params.ControlPoint then
        control = params.ControlPoint
    elseif params.Cone then
        control = Bezier.ConePoint(startPos, endPos, params.Cone)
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

            local _hitCFrame = CFrame.new(position)

            if params.OnHit then
                params.OnHit(position)
            end

            projectile:Destroy()
        end
    end)

    return heartbeat
end

return Projectile
