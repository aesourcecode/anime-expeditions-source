local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, battlepassKey, exp)
    Nodes.ADD_BATTLEPASS_EXP:InvokeSelf(player, battlepassKey, exp)
    -- Nodes.ADD_BATTLEPASS_EXP:InvokeSelf(player, Information.Battlepass.CurrentSeason,
    -- exp)
    return "success"
end
