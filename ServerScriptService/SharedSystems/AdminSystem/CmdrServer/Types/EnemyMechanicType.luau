local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Nodes = require(ReplicatedStorage.Nodes)
local isServer = RunService:IsServer()

return function(registry)
    task.spawn(function()
        local list
        if isServer then
            list = Nodes.GET_ENEMY_MECHANIC_LIST:InvokeSelf()
        else
            local requestSignal = Nodes.GET_ENEMY_MECHANIC_LIST:Request()
            requestSignal:Timeout(10)
            list = requestSignal:Wait()
        end
        registry:RegisterType(
            "enemyMechanicType",
            registry.Cmdr.Util.MakeListableType(registry.Cmdr.Util.MakeEnumType("enemyMechanicType", list))
        )
    end)
end
