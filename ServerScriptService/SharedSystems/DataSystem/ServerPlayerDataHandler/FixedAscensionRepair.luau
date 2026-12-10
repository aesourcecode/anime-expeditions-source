local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

local FixedAscensionRepair = {}
-- Bump when a unit is added to Ascensions.FixedLevels, so existing copies of it are set
-- too
local REPAIR_KEY = "FixedAscensionV1"

-- Gives copies obtained before Ascensions.FixedLevels existed their fixed ascension (e.g.
-- Reaper (Frenzied) evolved from an unascended Reaper (Released)). Evolving sets it from
-- then on. Called only on a session-locked profile, before its replica or player class is
-- exposed.
function FixedAscensionRepair.Apply(data: { [string]: any }): (string, number?)
    local repairs = data.DataRepairs
    assert(repairs == nil or type(repairs) == "table", "Invalid DataRepairs")
    if repairs and repairs[REPAIR_KEY] ~= nil then
        return "AlreadyChecked"
    end

    local units = data.UnitData
    assert(type(units) == "table", "Invalid UnitData")

    local repaired = 0
    for _, unitData in units do
        if type(unitData) ~= "table" or type(unitData.Asset) ~= "string" then
            continue
        end

        local fixedAscension = Information.Ascensions:GetFixedLevel(unitData.Asset)
        if fixedAscension and unitData.Ascension ~= fixedAscension then
            unitData.Ascension = fixedAscension
            repaired += 1
        end
    end

    repairs = repairs or {}
    repairs[REPAIR_KEY] = 1
    data.DataRepairs = repairs
    return "Repaired", repaired
end

return FixedAscensionRepair
