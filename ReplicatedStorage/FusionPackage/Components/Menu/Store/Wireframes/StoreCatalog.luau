-- The production Store owns an inline layout, not an exported catalog. Mirror only its
-- membership and order here; all product details come from native processors.
local Catalog = {}

Catalog.Bundles = {
    { Title = "Monster Clash Bundles", Products = { "Update3.5Bundle3", "Update3.5Bundle2", "Update3.5Bundle1" } },
    { Title = "Infernal Bundles", Products = { "Update3Bundle1", "Update3Bundle2", "StarterPack" } },
    { Title = "Eclipse Bundles", Products = { "Update2.5Bundle1", "Update2.5Bundle2", "Update2.5BundleBoba" } },
    { Title = "Summer Bundles", Products = { "Update2Bundle3", "Update2Bundle4", "Update2Bundle2", "Update2Bundle1" } }
}

Catalog.Gamepasses = {
    { Type = "GamepassRow", Value = { "VipGamepass", "DisplayAllUnitsGamepass" } },
    { Type = "GamepassRow", Value = { "ShinyHunterGamepass" } }
}

Catalog.Items = {
    { Type = "Heading", Text = "Trait Crystal Packs" },
    { Type = "ProductRow", Value = { "TraitRerollPack1", "TraitRerollPack2", "TraitRerollPack3" } },
    { Type = "ProductRow", Value = { "TraitRerollPack4", "TraitRerollPack5", "TraitRerollPack6" } },
    { Type = "Heading", Text = "Battlepass" },
    { Type = "ProductRow", Value = { "PremiumBattlepass", "Battlepass10LevelSkip", "Battlepass50LevelSkip" } },
    { Type = "ProductRow", Value = { "PremiumMaxBattlepass" } },
    { Type = "Heading", Text = "Potions" },
    { Type = "ProductRow", Value = { "LuckPotionProduct", "SuperLuckPotionProduct" } },
    { Type = "Heading", Text = "Gem Packs" },
    { Type = "ProductRow", Value = { "GemPack1", "GemPack2", "GemPack3" } },
    { Type = "ProductRow", Value = { "GemPack4", "GemPack5", "GemPack6" } },
    { Type = "Heading", Text = "Stat Packs" },
    { Type = "ProductRow", Value = { "StatReroll1", "StatReroll2", "StatReroll3" } },
    { Type = "ProductRow", Value = { "StatLock1", "StatLock2", "StatLock3" } },
    { Type = "Heading", Text = "Equipment Packs" },
    { Type = "ProductRow", Value = { "EquipmentReroll1", "EquipmentReroll2", "EquipmentReroll3" } },
    { Type = "ProductRow", Value = { "EquipmentLock1", "EquipmentLock2", "EquipmentLock3" } },
    { Type = "Heading", Text = "Gold Packs" },
    { Type = "ProductRow", Value = { "GoldPack1", "GoldPack2", "GoldPack3" } },
    { Type = "ProductRow", Value = { "GoldPack4", "GoldPack5", "GoldPack6" } }
}

function Catalog.BundleLayout(timedProducts: { string }, columns: number)
    local layout = { { Type = "Featured", Key = "Featured" } }
    local function addSection(title, products)
        table.insert(layout, { Type = "Heading", Key = title, Text = title })
        for index = 1, #products, columns do
            local row = {}
            for column = index, math.min(index + columns - 1, #products) do
                table.insert(row, products[column])
            end
            table.insert(layout, { Type = "BundleRow", Key = "Bundles_" .. table.concat(row, "_"), Value = row })
        end
    end

    if #timedProducts > 0 then
        -- Production inserts timed offers at the front in reverse expiration order.
        local displayOrder = {}
        for index = #timedProducts, 1, -1 do
            table.insert(displayOrder, timedProducts[index])
        end
        addSection("Time-Limited", displayOrder)
    end
    for _, section in Catalog.Bundles do
        addSection(section.Title, section.Products)
    end
    return layout
end

function Catalog.FeaturedProducts(timedProducts: { string }): { string }
    local featured = {}
    local included = {}
    local function add(key)
        if #featured < 3 and not included[key] then
            included[key] = true
            table.insert(featured, key)
        end
    end
    for _, key in timedProducts do
        add(key)
    end
    for _, key in Catalog.Bundles[1].Products do
        add(key)
    end
    return featured
end

function Catalog.CompactLayout(layout, columns: number)
    local output = {}
    local row = {}
    local rowType
    local function flush()
        if #row > 0 then
            table.insert(output, { Type = rowType, Value = row })
            row = {}
        end
    end
    for _, entry in layout do
        if not entry.Value then
            flush()
            table.insert(output, entry)
            continue
        end
        if rowType ~= entry.Type then
            flush()
            rowType = entry.Type
        end
        for _, asset in entry.Value do
            table.insert(row, asset)
            if #row == columns then
                flush()
            end
        end
    end
    flush()
    return output
end

return Catalog
