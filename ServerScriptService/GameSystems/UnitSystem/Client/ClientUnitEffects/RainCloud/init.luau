local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Utils = require(Shared:WaitForChild("Utils"))

local function createCloud(unitModel: Model, cframe: CFrame, maid: Maid.Class, replica: ReplicaClient.Replica)
    if not Utils:CanDisplayUnitEffect(replica) then
        return
    end
    if not cframe or typeof(cframe) ~= "CFrame" then
        return
    end

    local newCloud = script.Raincloud:Clone()
    newCloud.Parent = game.Workspace.CurrentCamera
    newCloud:PivotTo(cframe)

    maid:Add(function()
        if not newCloud or not newCloud.Parent then
            return
        end
        newCloud:Destroy()
    end)

    maid:Add(unitModel.Destroying:Once(function()
        if not newCloud or not newCloud.Parent then
            return
        end
        newCloud:Destroy()
    end))
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()

    replica:OnSet({ "Attributes", "WeatherCloudCFrame" }, function(cframe: CFrame)
        maid:Destroy()
        createCloud(unitModel, cframe, maid, replica)
    end)

    replica.Maid:Add(maid)
end
