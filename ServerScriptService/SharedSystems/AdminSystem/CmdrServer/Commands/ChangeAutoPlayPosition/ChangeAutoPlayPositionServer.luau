local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    local player: Player = context.Executor
    if not AutoPlayUtils:IsPlayerAllowed(player) then
        return "Auto Play is not enabled for this player"
    end

    Nodes.CLIENT_ACTION:FireClient(player, "StartAutoPlayPositionSelection")
    return "Select a path position"
end
