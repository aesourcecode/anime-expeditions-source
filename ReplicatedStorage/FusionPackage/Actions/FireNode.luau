local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(nodeName: string, methodName: string, ...)
    if not RunService:IsRunning() then
        local Actions = require(Package.Actions)
        return Actions.MockFireNode(nodeName, methodName, ...)
    end

    local node = Nodes[nodeName]
    return Nodes[nodeName][methodName](Nodes[nodeName], ...)
end
