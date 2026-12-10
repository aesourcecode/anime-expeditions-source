local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)

local Fixtures = {}
local UNIT_NAMES = {
    "GohanEVO",
    "WaterMagicianEVO",
    "FrierenEVO",
    "WeatherEVO",
    "Luffy",
    "Diane",
    "Goku",
    "Ichigo"
}
local EQUIPMENT_NAMES = { "Katana", "Staff", "Grimoire" }

function Fixtures.Create(scenario: string?)
    local result = {
        Teams = {},
        Units = {},
        Equipment = {},
        Hotbar = {}
    }
    for index, asset in UNIT_NAMES do
        local id = `preview-unit-{index}`
        local gear = {}
        local slotTypes = Dependencies.Information.Equipment:GetSlotTypesFromName(asset)
        for slotIndex, slotType in slotTypes do
            local equipmentAsset = EQUIPMENT_NAMES[(index + slotIndex) % #EQUIPMENT_NAMES + 1]
            if slotType == "Unit" then
                equipmentAsset = Dependencies.Information.Equipment:GetUnitEquipment(asset)[1]
            end
            if equipmentAsset then
                local gearId = `preview-gear-{index}-{slotIndex}`
                gear[tostring(slotIndex)] = gearId
                result.Equipment[gearId] = {
                    Asset = equipmentAsset,
                    Stats = {
                        { Type = 1, Value = 0.85 },
                        { Type = 1, Value = 0.7 }
                    }
                }
            end
        end
        result.Units[id] = {
            Asset = asset,
            Level = 50,
            EXP = 0,
            Equipment = gear,
            Trait = if index == 1 then "Strength 1" else nil
        }
        if index <= 6 then
            result.Hotbar[tostring(index)] = id
        end
    end

    result.Teams["1"] = {
        Name = "Main Lineup",
        Units = table.clone(result.Hotbar),
        Equipment = {
            ["1"] = { ["2"] = "preview-gear-2-2" }
        }
    }
    result.Teams["2"] = {
        Name = "Boss Team",
        Units = { ["1"] = "preview-unit-1", ["3"] = "preview-unit-3" },
        Equipment = {}
    }
    result.Teams["3"] = {
        Name = "Empty Team",
        Units = {},
        Equipment = {}
    }
    if scenario == "Empty" then
        result.Teams["1"].Units = {}
    elseif scenario == "Missing" then
        result.Units["preview-unit-2"] = nil
        result.Equipment["preview-gear-2-2"] = nil
    elseif scenario == "Long Name" then
        result.Teams["1"].Name = "My Very Long Expedition And Boss Challenge Team Preset"
    end
    return result
end

return Fixtures
