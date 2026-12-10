local modelo = script.Parent
local RunService = game:GetService("RunService")

local altura = 3
local velocidad = 1.5

local pivotInicial = modelo:GetPivot()
local tiempo = 0

RunService.Heartbeat:Connect(function(dt)
    tiempo += dt * velocidad

    local offsetY = math.sin(tiempo) * altura

    modelo:PivotTo(pivotInicial * CFrame.new(0, offsetY, 0))
end)
