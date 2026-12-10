local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local GetEquipmentData = require(script.Parent:WaitForChild("GetEquipmentData"))

return function(statName, baseStat, parameters)
    local gameModifiers = parameters.GameModifiers or {}

    return UnitUtils:GetCalculatedStat(statName, baseStat, {
        Level = parameters.Level,
        Trait = if gameModifiers.Traitless then nil else parameters.Trait,
        Ascension = parameters.Ascension,
        StatPotential = parameters.StatPotential,
        Equipment = parameters.EquipmentData or GetEquipmentData(parameters.Equipment),
        Buffs = parameters.Buffs,
        GameModifiers = parameters.GameModifiers,
        Decimals = parameters.Decimals
    })
end
