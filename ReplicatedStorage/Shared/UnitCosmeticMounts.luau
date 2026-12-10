-- Model cosmetics that ride through the mount system.
local UnitCosmeticMounts = {}

-- Starrk's wolf is a regular inventory mount.
UnitCosmeticMounts.Definitions = {}

function UnitCosmeticMounts.Get(unitName: string?)
    local definition = unitName and UnitCosmeticMounts.Definitions[unitName]
    return if definition and definition.Enabled then definition else nil
end

function UnitCosmeticMounts.GetPreviewItem(item)
    local definition = item and UnitCosmeticMounts.Get(item.Asset)
    if not definition then
        return nil
    end

    return {
        Asset = definition.Asset,
        AssetType = "Mount",
        Shiny = item.Shiny
    }
end

return UnitCosmeticMounts
