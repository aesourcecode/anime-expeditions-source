local unitFields = table.freeze({
    Asset = true,
    Shiny = true,
    Rarity = true,
    Level = true,
    Trait = true,
    Ascension = true,
    SkinName = true
})

export type Unit = {
    Asset: string,
    Shiny: boolean?,
    Rarity: string?,
    Level: number?,
    Trait: string?,
    Ascension: number?,
    SkinName: string?
}

export type Team = {
    MaxSlots: number,
    Slots: { [string]: Unit }
}

local PartyTeamPreview = {}

function PartyTeamPreview.Build(playerData: {}, maxSlots: number): Team
    local hotbar = playerData.HotbarData or {}
    local units = playerData.UnitData or {}
    local skins = playerData.SkinData or {}
    local slots = {}

    for index = 1, maxSlots do
        local key = tostring(index)
        local id = hotbar[key] or hotbar[index]
        local unit = id and units[id]
        if typeof(unit) ~= "table" or typeof(unit.Asset) ~= "string" then
            continue
        end

        local preview = {}
        for field in unitFields do
            local value = unit[field]
            if typeof(value) == "string" or typeof(value) == "number" or typeof(value) == "boolean" then
                preview[field] = value
            end
        end

        local skin = unit.Skin and skins[unit.Skin]
        if typeof(skin) == "table" and typeof(skin.Asset) == "string" then
            preview.SkinName = skin.Asset
        end
        slots[key] = preview
    end

    return {
        MaxSlots = maxSlots,
        Slots = slots
    }
end

function PartyTeamPreview.Equals(first: Team?, second: Team): boolean
    if not first or first.MaxSlots ~= second.MaxSlots then
        return false
    end

    for index = 1, second.MaxSlots do
        local key = tostring(index)
        local a, b = first.Slots[key], second.Slots[key]
        if (a == nil) ~= (b == nil) then
            return false
        end
        if not a or not b then
            continue
        end

        for field in unitFields do
            if a[field] ~= b[field] then
                return false
            end
        end
    end
    return true
end

function PartyTeamPreview.IsAffected(path: { string }, playerData: {}, maxSlots: number): boolean
    local root, id, field = path[1], path[2], path[3]
    if root == nil or root == "HotbarData" then
        return true
    end
    if root ~= "UnitData" and root ~= "SkinData" then
        return false
    end
    if id == nil then
        return true
    end
    if root == "UnitData" and field and not unitFields[field] and field ~= "Skin" then
        return false
    end
    if root == "SkinData" and field and field ~= "Asset" then
        return false
    end

    local hotbar = playerData.HotbarData or {}
    for index = 1, maxSlots do
        local unitId = hotbar[tostring(index)] or hotbar[index]
        if root == "UnitData" and unitId == id then
            return true
        end
        local unit = (playerData.UnitData or {})[unitId]
        if root == "SkinData" and unit and unit.Skin == id then
            return true
        end
    end
    return false
end

return table.freeze(PartyTeamPreview)
