local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(registry)
    local list = Information:GetCommandAssetList("Unit", function(assetName: string, assetInfo: {})
        Information:WaitForSync()
        return Information.Evolutions:GetFirstEvolvedUnit(assetName) ~= nil
    end)
    registry:RegisterType("evolvableunit", registry.Cmdr.Util.MakeEnumType("evolvableunit", list))
end
