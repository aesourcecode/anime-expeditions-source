local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStoraga = game:GetService("ServerStorage")

local ServerModules = ServerStoraga:WaitForChild("Modules")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local PlayerClasses = require(ServerModules:WaitForChild("PlayerClasses"))

local function trackPotions(playerClass: PlayerClasses.Class, newMaid: Maid.Class)
    if not playerClass or not next(playerClass) then
        return
    end

    for potionName in playerClass:GetPotionsData() do
        playerClass:UpdatePotionStartTime(potionName)
    end

    newMaid:Add(task.spawn(function()
        while task.wait(1) do
            playerClass:UpdatePotionsState()
        end
    end))

    newMaid:Add(function()
        for potionName in playerClass:GetPotionsData() do
            playerClass:UpdatePotionRemainingTime(potionName)
        end
    end)

    newMaid:Add(function()
        playerClass:ResetPotionStartTime()
    end)
end

local function playerClassAdded(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not player or not player.Parent then
        return
    end

    local newMaid = Maid.new()
    playerClass.Maid:Add(newMaid)

    trackPotions(playerClass, newMaid)

    local onJoined = playerClass.GameJoined:Connect(function(gameId)
        newMaid:Destroy()
    end)
    playerClass.Maid:Add(onJoined)

    local onLeft = playerClass.GameLeft:Connect(function(gameId)
        trackPotions(playerClass, newMaid)
    end)
    playerClass.Maid:Add(onLeft)
end

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(playerClassAdded)
