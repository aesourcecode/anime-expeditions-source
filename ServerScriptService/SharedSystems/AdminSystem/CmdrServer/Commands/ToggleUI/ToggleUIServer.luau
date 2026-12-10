local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, elements: { string }, forceState: boolean?, connect: boolean?)
    local player: Player = context.Executor

    if type(elements) == "string" then
        elements = { elements }
    end

    Nodes.TOGGLE_UI_STATE:FireClient(player, elements, forceState, connect)
    return "success"
end
