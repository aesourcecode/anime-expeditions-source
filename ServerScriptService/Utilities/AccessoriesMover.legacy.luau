local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = require(Shared:WaitForChild("Utils"))

local Connections = {}

game:GetService("Players").PlayerAdded:Connect(function(Player)
    Connections[Player] = Player.CharacterAppearanceLoaded:Connect(function(Character)
        local Humanoid: Humanoid = Character:WaitForChild("Humanoid")
        Utils:FixAccessories(Humanoid)
    end)
end)

game:GetService("Players").PlayerRemoving:Connect(function(Player)
    if Connections[Player] then
        Connections[Player]:Disconnect()
        Connections[Player] = nil
    end
end)
