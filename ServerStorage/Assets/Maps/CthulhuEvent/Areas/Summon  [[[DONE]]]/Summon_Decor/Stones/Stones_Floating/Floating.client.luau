local modelo = script.Parent
local RunService = game:GetService("RunService")

local piezas = {}

for _, obj in ipairs(modelo:GetDescendants()) do
    if obj:IsA("BasePart") then
        table.insert(piezas, {
            part = obj,
            pivotInicial = obj.CFrame,
            altura = math.random(1, 3),
            velocidad = math.random(8, 16) / 10,
            offset = math.random() * 10
        })
    end
end

RunService.Heartbeat:Connect(function(dt)
    for _, data in ipairs(piezas) do
        data.offset += dt * data.velocidad
        local y = math.sin(data.offset) * data.altura
        data.part.CFrame = data.pivotInicial * CFrame.new(0, y, 0)
    end
end)
