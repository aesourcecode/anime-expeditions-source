local modelo = script.Parent
local RunService = game:GetService("RunService")

local primary = modelo.PrimaryPart

local altura = 25
local velocidad = 1

local pivotInicial = modelo:GetPivot()
local tiempo = 0

local meshes = {
    modelo:WaitForChild("ro1"),
    modelo:WaitForChild("ro2"),
    modelo:WaitForChild("ro3"),
    modelo:WaitForChild("ro4")
}

local speeds = {
    ro1 = 0.21,
    ro2 = -0.22,
    ro3 = -0.2,
    ro4 = 0.25
}

local axes = {
    ro1 = Vector3.new(0, 0, 1),
    ro2 = Vector3.new(0, 0, 1),
    ro3 = Vector3.new(0, 0, 1),
    ro4 = Vector3.new(0, 0, 1).Unit
}

local offsets = {}

for _, part in ipairs(meshes) do
    offsets[part.Name] = primary.CFrame:ToObjectSpace(part.CFrame)
end

RunService.Heartbeat:Connect(function(dt)
    tiempo += dt * velocidad
    local offsetY = math.sin(tiempo) * altura
    modelo:PivotTo(pivotInicial * CFrame.new(0, offsetY, 0))

    for _, part in ipairs(meshes) do
        local name = part.Name

        local rotation = CFrame.fromAxisAngle(axes[name], speeds[name] * dt)
        offsets[name] = rotation * offsets[name]

        part.CFrame = primary.CFrame * offsets[name]
    end
end)
