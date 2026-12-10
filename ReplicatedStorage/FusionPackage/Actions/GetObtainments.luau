local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(assetName: string)
    local requestSignal = Nodes.Obtainments_GET:Request(assetName)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end
