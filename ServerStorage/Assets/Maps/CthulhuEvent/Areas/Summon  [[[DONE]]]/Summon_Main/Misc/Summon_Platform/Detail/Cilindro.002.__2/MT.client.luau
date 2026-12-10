local RunService = game:GetService("RunService")

local mesh = script.Parent
local speed = 2

local textures = {}

for _, obj in ipairs(mesh:GetDescendants()) do
    if obj:IsA("Texture") and obj.Name == "TextureM" then
        table.insert(textures, obj)
    end
end

RunService.Heartbeat:Connect(function(dt)
    local move = speed * dt

    for i = 1, #textures do
        textures[i].OffsetStudsV += move
    end
end)
