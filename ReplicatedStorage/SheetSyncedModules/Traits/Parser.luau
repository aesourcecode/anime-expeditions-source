--[[
["Chance"] = 0.1313, ["Cost Decrease"] = 0, ["Crit Chance"] = 0, ["Crit Damage"] = 0, ["DMG
Increase"] = 0.05, ["Description"] = "Increase DMG by 5%", ["RNG Increase"] = 0, ["SPA
Increase"] = 0, ["Trait"] = "Strength 1"
]]

local infoKeys = {
    ["DMG Increase"] = "Damage",
    ["DoT Increase"] = "DoTDamage",
    ["RNG Increase"] = "Range",
    ["SPA Increase"] = "SPA",
    ["Farm Increase"] = "Farm",
    ["Crit Chance"] = "CritChance",
    ["Crit Damage"] = "CritDamage",
    ["EXP Increase"] = "ExpIncrease",
    ["Place Limit"] = "PlacementLimit",
    ["Image Asset ID"] = "Image",
    ["Pity"] = "Pity"
}

local function addTraitInfo(info, newInfo)
    local traitName = newInfo["Trait"]
    if not traitName then
        return
    end

    local traitInfo = info[traitName]
    if not traitInfo then
        traitInfo = {
            DisplayName = traitName,
            Image = "rbxassetid://100866530084415"
        }
        info[traitName] = traitInfo
    end

    for sheetKey, sheetValue in newInfo do
        local infoKey = infoKeys[sheetKey] or sheetKey

        if sheetValue == 0 then
            sheetValue = nil
        end
        if traitInfo[infoKey] ~= sheetValue then
            traitInfo[infoKey] = sheetValue
        end
    end
end

return function(data: { [string]: {} })
    local info = {}

    for _, traitInfo in data do
        addTraitInfo(info, traitInfo)
    end

    return info
end
