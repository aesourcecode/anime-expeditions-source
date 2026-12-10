local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, emoteName)
    local player = context.Executor
    Nodes.EMOTE_PLAY:FireSelf(player, emoteName)
    return `Successfully played emote {emoteName}`
end
