local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

TeleportService.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage)
    Nodes.PROMPT_CLOSE_ALL:FireSelf()
    Nodes.CLIENT_WARN:FireSelf(`Teleport Failed, please try again!`)
end)
