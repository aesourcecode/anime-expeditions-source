local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local _isServer = RunService:IsServer()

return function(registry)
    local list = {}

    Information:WaitForSync()

    for battlepass, info in Information.Battlepass.Battlepasses do
        table.insert(list, battlepass)
    end

    registry:RegisterType("battlepass", registry.Cmdr.Util.MakeEnumType("battlepass", list))
end
