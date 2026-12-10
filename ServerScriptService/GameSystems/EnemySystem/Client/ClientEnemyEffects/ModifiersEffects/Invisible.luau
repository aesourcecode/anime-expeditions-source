local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local Maids = {}
local Commander = {}

function Commander.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()

        -- Don't destroy maid intentionally
        replica.Maid:Add(function()
            Maids[model] = nil
        end)

        local transparencyResult = Utils:MakeTransparent(model)
        Maids[model]:Add(function()
            if not model or not model.Parent then
                return
            end
            Utils:ResetTransparency(transparencyResult)
        end)
    end
end

function Commander.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return Commander
