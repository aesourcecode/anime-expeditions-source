local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(username: string)
    local requestSignal = Nodes.FETCH_PROFILE:Request(username)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end
