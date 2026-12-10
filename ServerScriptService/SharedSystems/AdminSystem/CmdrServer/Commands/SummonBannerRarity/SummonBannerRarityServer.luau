local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player: Player, bannerId: string, rarity: string)
    local playerClass = PlayerClasses[player]
    local banner = Nodes.GET_ACTIVE_BANNER:InvokeSelf(bannerId)
    if not banner then
        return "Banner inactive"
    end

    local result = banner:SingleSummon(player, rarity)
    banner:QueueCutscenes(playerClass, { result })
    banner:PromptResults(playerClass, { result })
end
