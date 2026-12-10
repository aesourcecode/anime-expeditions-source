local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(context, healthScaling: string)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame then
        return "You are not in a game!"
    end

    local scaling = currentGame.Scaling
    if not scaling then
        return "Scaling not found!"
    end

    local concat = string.split(healthScaling, ",")
    for index, key in { "Basic 1", "Basic 2", "Elite 1", "Elite 2", "Elite 3", "Boss" } do
        if not concat[index] then
            continue
        end
        currentGame.Scaling.BaseHealth[key] = tonumber(concat[index])
        print(`changed {key} health scaling to {concat[index]}`)
    end
    return "success"
end
