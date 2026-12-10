local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

return function(unitEquipment: { string }?)
    local Dependencies = require(Package.Dependencies)
    local unitEquipment = unitEquipment or {}
    local playerData = peek(Dependencies.PlayerData) or {}
    local playerEquipmentData = playerData.EquipmentData or {}
    local output = {}

    for index, equipmentId in unitEquipment do
        output[index] = playerEquipmentData[equipmentId]
    end
    return output
end
