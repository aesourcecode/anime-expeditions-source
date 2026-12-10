local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(_context, seconds: number)
    local event = Nodes.EVENT_GET:InvokeSelf("StarrkRift")
    if not event then
        return "StarrkRift is not running"
    end
    if not event:SetStartTimer(seconds) then
        return "No lobby rift is spawned"
    end
    return `Rift start timer set to {seconds} seconds`
end
