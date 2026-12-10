local objeto = script.Parent
local RunService = game:GetService("RunService")

local velocidadX = math.rad(35)
local velocidadY = math.rad(10)
local velocidadZ = math.rad(15)

RunService.Heartbeat:Connect(function(dt)
    objeto.CFrame = objeto.CFrame * CFrame.Angles(velocidadX * dt, velocidadY * dt, velocidadZ * dt)
end)
