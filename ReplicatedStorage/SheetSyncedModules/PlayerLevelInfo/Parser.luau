--[[
["Chance"] = 0.1313, ["Cost Decrease"] = 0, ["Crit Chance"] = 0, ["Crit Damage"] = 0, ["DMG
Increase"] = 0.05, ["Description"] = "Increase DMG by 5%", ["RNG Increase"] = 0, ["SPA
Increase"] = 0, ["Trait"] = "Strength 1"
]]

local infoKeys = {
    ["XP"] = "EXP",
    ["Accumulative Total"] = "TotalEXP"
}

return function(data: { [string]: {} })
    local result = {}
    for level, levelInfo in data do
        result[level] = {}

        for key, value in levelInfo do
            local keyName = infoKeys[key]
            if not keyName then
                continue
            end

            if keyName == "EXP" or keyName == "TotalEXP" then
                if level == 1 then
                    result[level][keyName] = 0
                else
                    result[level][keyName] = math.round(data[level - 1][key]) or 0
                end
                continue
            end

            result[level][keyName] = value or 0
        end
    end
    return result
end
