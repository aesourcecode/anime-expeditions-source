local RelicatedStorage = game:GetService("ReplicatedStorage")
local PlayersService = game:GetService("Players")
local Shared = RelicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

local function onPlayerAdded(player: Player)
    task.spawn(function()
        if player.PlayerGui:FindFirstChild("Freecam") then
            player.PlayerGui.Freecam:Destroy()
        end

        if Information:HasFreecam(player) then
            script.FreeCam:Clone().Parent = player.PlayerGui
        end
    end)
end

PlayersService.PlayerAdded:Connect(onPlayerAdded)
