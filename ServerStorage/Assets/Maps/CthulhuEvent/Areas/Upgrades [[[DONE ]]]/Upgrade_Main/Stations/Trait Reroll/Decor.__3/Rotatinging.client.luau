local objeto = script.Parent
local RunService = game:GetService("RunService")

local velocidadX = math.rad(33)
local velocidadY = math.rad(33)
local velocidadZ = math.rad(33)

RunService.Heartbeat:Connect(function(dt)
    objeto.CFrame = objeto.CFrame * CFrame.Angles(velocidadX * dt, velocidadY * dt, velocidadZ * dt)
end)
