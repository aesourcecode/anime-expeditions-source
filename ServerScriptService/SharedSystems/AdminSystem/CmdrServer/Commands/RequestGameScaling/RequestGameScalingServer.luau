local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(context)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame then
        return "You are not in a game!"
    end

    local scaling = currentGame.Scaling
    if not scaling then
        return "Scaling not found!"
    end

    local function printTable(tbl: {}, depth: number?)
        local depth = depth or 0
        local indent = string.rep("  ", depth)

        for key, value in tbl do
            if typeof(value) == "table" then
                print(indent .. tostring(key) .. ":")
                printTable(value, depth + 1)
            else
                print(indent .. tostring(key) .. ": " .. tostring(value))
            end
        end
    end
    printTable(scaling)
end
