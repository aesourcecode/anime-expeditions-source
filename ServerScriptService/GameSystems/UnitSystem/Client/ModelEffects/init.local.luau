local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
const ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local isBaseUnitAuraEnabled

local function startModule(module, ...)
    local success, moduleFunc = pcall(require, module)
    if not success then
        warn(moduleFunc)
        return
    end

    local success, result = pcall(moduleFunc, ...)
    if not success then
        warn(result)
    end
end

Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(unitModel: Model, replica: ReplicaClient.Replica)
    local modelEffects = replica.Data.ModelEffects
    local visualModel = unitModel:FindFirstChild("VisualModel")
    local activeEffects = {}

    for _, effect in modelEffects do
        local module = script:FindFirstChild(effect)
        if not module then
            continue
        end
        startModule(module, visualModel, replica, effect)
        table.insert(activeEffects, effect)
    end

    replica:OnSet({ "ModelEffects" }, function(newEffects)
        for _, effect in newEffects do
            if table.find(activeEffects, effect) then
                continue
            end

            local module = script:FindFirstChild(effect)
            if not module then
                continue
            end
            startModule(module, visualModel, replica, effect)
            table.insert(activeEffects, effect)
        end
    end)
end)
