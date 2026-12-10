--[[
["Chance"] = 0.1313, ["Cost Decrease"] = 0, ["Crit Chance"] = 0, ["Crit Damage"] = 0, ["DMG
Increase"] = 0.05, ["Description"] = "Increase DMG by 5%", ["RNG Increase"] = 0, ["SPA
Increase"] = 0, ["Trait"] = "Strength 1"
]]

local infoKeys = {
    ["DMG Modifier"] = "DamageMulti",
    ["XP"] = "EXP",
    ["Accumulative Total"] = "TotalEXP"
}

return function(data: { [string]: {} })
    local result = {}
    for _, levelInfo in data do
        local level = levelInfo.Level
        result[level] = {}

        for key, value in levelInfo do
            local keyName = infoKeys[key]
            if not keyName then
                continue
            end

            if keyName == "EXP" or keyName == "TotalEXP" then
                result[level][keyName] = math.round(value)
            else
                result[level][keyName] = value
            end
        end
    end

    return result
end
