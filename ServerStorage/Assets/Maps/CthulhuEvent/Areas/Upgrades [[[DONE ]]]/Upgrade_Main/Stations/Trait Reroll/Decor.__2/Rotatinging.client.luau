local objeto = script.Parent
local RunService = game:GetService("RunService")

local velocidadX = math.rad(-66)
local velocidadY = math.rad(-66)
local velocidadZ = math.rad(-66)

RunService.Heartbeat:Connect(function(dt)
    objeto.CFrame = objeto.CFrame * CFrame.Angles(velocidadX * dt, velocidadY * dt, velocidadZ * dt)
end)
