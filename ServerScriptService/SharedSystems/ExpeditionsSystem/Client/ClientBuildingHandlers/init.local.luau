local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

-- ReplicaClient.OnNew("PlayerData", function(replica: ReplicaClient.Replica) for _,
-- module in script:GetChildren() do if not module:IsA("ModuleScript") then continue end

--      local success, buildingFunction = pcall(require, module)
--      if not success then
--          warn(buildingFunction)
--          continue
--      end

--      local success, result = pcall(buildingFunction, replica)
--      if not success then
--          warn(result)
--          continue
--      end
--  end end)

local buildingModules = {}
for _, module in script:GetChildren() do
    if not module:IsA("ModuleScript") then
        continue
    end
    local success, result = pcall(require, module)
    if not success then
        warn(result)
        continue
    end
    buildingModules[module.Name] = result
end

Nodes.CLIENT_PLAYER_REPLICA_LOADED:Connect(function(replica: ReplicaClient.Replica)
    replica.Maid:Add(Nodes.EXPEDITION_BUILDING_TOGGLE:Connect(function(
        buildingName: string,
        isVisible: boolean,
        buildingModel: Model,
        buildingData: { any }
    )
        local module = buildingModules[buildingName]
        if not module then
            return
        end
        module.OnToggle(isVisible, buildingModel, buildingData, replica)
    end))
end)
