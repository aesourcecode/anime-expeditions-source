local RunService = game:GetService("RunService")
local mainPart = script.Parent
local textureTable = { mainPart.Texture1, mainPart.Texture2 }
local count = 0

RunService.Heartbeat:Connect(function()
    count += 1
    for i, v in pairs(textureTable) do
        if v.Name == "Texture1" then
            v.OffsetStudsU = (v.OffsetStudsU + 0.03) % v.StudsPerTileU
        else
            v.OffsetStudsU = (v.OffsetStudsU + 0.015) % v.StudsPerTileU
        end
    end
end)
