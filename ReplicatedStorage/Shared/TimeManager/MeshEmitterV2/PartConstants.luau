--[[
    Part-Icles Constants
    Shared constant data for Part/Emit/Update modules.
]]

local PartConstants = {}

PartConstants.DirectionVectors = {
    [Enum.NormalId.Top] = { vector = "UpVector", multiplier = 1 },
    [Enum.NormalId.Bottom] = { vector = "UpVector", multiplier = -1 },
    [Enum.NormalId.Front] = { vector = "LookVector", multiplier = 1 },
    [Enum.NormalId.Back] = { vector = "LookVector", multiplier = -1 },
    [Enum.NormalId.Left] = { vector = "RightVector", multiplier = -1 },
    [Enum.NormalId.Right] = { vector = "RightVector", multiplier = 1 }
}

PartConstants.shapeFunctions = {
    [Enum.ParticleEmitterShape.Box] = function(p, emitter)
        local Px = (math.random() * 2 - 1) * p.Size.X / 2
        local Py = (math.random() * 2 - 1) * p.Size.Y / 2
        local Pz = (math.random() * 2 - 1) * p.Size.Z / 2
        return Vector3.new(Px, Py, Pz), CFrame.new()
    end,
    [Enum.ParticleEmitterShape.Sphere] = function(p, emitter)
        local outerRadius = p.Size.X / 2
        local innerRadius = outerRadius * emitter.ShapePartial
        local randomRadius = (math.random() * (outerRadius ^ 3 - innerRadius ^ 3) + innerRadius ^ 3) ^ (1 / 3)
        local theta = math.random() * 2 * math.pi
        local phi = math.acos((math.random() * 2) - 1)
        local direction = Vector3.new(math.sin(phi) * math.cos(theta), math.sin(phi) * math.sin(theta), math.cos(phi))
        return direction * randomRadius, CFrame.lookAt(Vector3.new(), -direction)
    end,
    [Enum.ParticleEmitterShape.Cylinder] = function(p, emitter)
        local radius = p.Size.X / 2
        local height = p.Size.Y
        local innerRadiusRatio = emitter.ShapePartial
        local randomRadius = math.sqrt(math.random()) * (1 - innerRadiusRatio) + innerRadiusRatio
        local angle = math.random() * 2 * math.pi
        local x = randomRadius * radius * math.cos(angle)
        local y = (math.random() * 2 - 1) * (height / 2)
        local z = randomRadius * radius * math.sin(angle)
        local localOffset = Vector3.new(x, y, z)
        local direction
        if math.abs(y) > (height / 2) - 0.01 then
            direction = Vector3.new(0, math.sign(y), 0)
        else
            local lateral = Vector3.new(x, 0, z)
            if lateral.Magnitude < 0.0001 then
                direction = Vector3.new(0, 1, 0)
            else
                direction = lateral.Unit
            end
        end
        return localOffset, CFrame.lookAt(Vector3.new(), -direction)
    end,
    [Enum.ParticleEmitterShape.Disc] = function(p, emitter)
        local radius = p.Size.X / 2
        local innerRadiusRatio = emitter.ShapePartial
        local randomRadiusRatio = math.sqrt(math.random()) * (1 - innerRadiusRatio) + innerRadiusRatio
        local angle = math.random() * 2 * math.pi
        local x = randomRadiusRatio * radius * math.cos(angle)
        local z = randomRadiusRatio * radius * math.sin(angle)
        local localOffset = Vector3.new(x, 0, z)
        if localOffset.Magnitude < 0.0001 then
            return localOffset, CFrame.new()
        end
        local direction = localOffset.Unit
        return localOffset, CFrame.lookAt(Vector3.new(), -direction)
    end
}

return PartConstants
