local Content = require(script.Content)
local Equipment = require(script.Parent.Information.Equipment)

local UnitIndicatorAppearance = {}

function UnitIndicatorAppearance.GetAppearance(equipmentData)
    for _, equipment in equipmentData or {} do
        if type(equipment) ~= "table" then
            continue
        end

        local info = equipment.Asset and Equipment:GetInfo(equipment.Asset)
        local appearance = info and Content[info.Rarity]
        if appearance then
            return appearance
        end
    end
    return nil
end

function UnitIndicatorAppearance.GetAOEColor(customColor, equipmentData)
    -- An explicitly applied color always takes precedence, including blue.
    if type(customColor) == "string" and customColor ~= "" then
        return customColor
    end

    local appearance = UnitIndicatorAppearance.GetAppearance(equipmentData)
    return appearance and appearance.DefaultAOEColor
end

function UnitIndicatorAppearance.GetZoneColor(equipmentData, zoneName, fallback)
    local appearance = UnitIndicatorAppearance.GetAppearance(equipmentData)
    local zones = appearance and appearance.Zones
    return zones and zones[zoneName] or fallback
end

return UnitIndicatorAppearance
