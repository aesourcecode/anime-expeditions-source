local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local GetEquipmentData = require(script.Parent:WaitForChild("GetEquipmentData"))

return function(baseStats, parameters)
    local gameModifiers = parameters.GameModifiers or {}

    return UnitUtils:GetCalculatedStats(baseStats, {
        Level = parameters.Level,
        Trait = if gameModifiers.Traitless then nil else parameters.Trait,
        Ascension = parameters.Ascension,
        StatPotential = parameters.StatPotential,
        Equipment = parameters.EquipmentData or GetEquipmentData(parameters.Equipment),
        Buffs = parameters.Buffs,
        GameModifiers = parameters.GameModifiers
    })
end
