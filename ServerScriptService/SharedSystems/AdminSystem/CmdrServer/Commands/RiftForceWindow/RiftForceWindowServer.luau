local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(_context, state: string)
    local event = Nodes.EVENT_GET:InvokeSelf("StarrkRift")
    if not event then
        return "StarrkRift is not running"
    end

    local lowered = string.lower(state)
    if lowered == "open" then
        event:ForceWindow(true)
        return "Rift window open"
    end
    if lowered == "close" then
        event:ForceWindow(false)
        return "Rift window closed to new players"
    end

    return "Use open or close"
end
