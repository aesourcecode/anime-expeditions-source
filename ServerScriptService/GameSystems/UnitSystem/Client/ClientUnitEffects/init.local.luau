local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
const ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local isBaseUnitAuraEnabled

Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(unitModel: Model, replica: ReplicaClient.Replica)
    for _, module in script:GetChildren() do
        if not module:IsA("ModuleScript") then
            continue
        end

        local success, result = pcall(require, module)
        if not success then
            warn(result)
            continue
        end
        task.spawn(result, unitModel, replica)
    end
end)

Nodes.BIND_SETTING:InvokeSelf("UnitAuraEnabled", function(isEnabled: boolean)
    isBaseUnitAuraEnabled = isEnabled

    for _, effect: Beam | ParticleEmitter in CollectionService:GetTagged("BaseUnitAura") do
        effect.Enabled = isEnabled
    end
end)

CollectionService:GetInstanceAddedSignal("BaseUnitAura"):Connect(function(effect: Beam | ParticleEmitter)
    effect.Enabled = isBaseUnitAuraEnabled
end)
