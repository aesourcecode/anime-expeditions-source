local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local sheetKeys = {
    ["Control"] = "Control",
    ["Lure Speed"] = "LureSpeed",
    ["Control Zone Size"] = "ControlZoneSize",
    ["Obtainment"] = "Obtainment",
    ["Passive1"] = "Passive1",

    ["Bite Luck (Rare)"] = "BiteLuckRare",
    ["Bite Luck (Epic)"] = "BiteLuckEpic",
    ["Bite Luck (Legendary)"] = "BiteLuckLegendary",
    ["Bite Luck (Mythic)"] = "BiteLuckMythic",
    ["Bite Luck (Secret)"] = "BiteLuckSecret",

    ["Gamemode Bite Luck (Rare)"] = "GamemodeBiteLuckRare",
    ["Gamemode Bite Luck (Epic)"] = "GamemodeBiteLuckEpic",
    ["Gamemode Bite Luck (Legendary)"] = "GamemodeBiteLuckLegendary",
    ["Gamemode Bite Luck (Mythic)"] = "GamemodeBiteLuckMythic",
    ["Gamemode Bite Luck (Secret)"] = "GamemodeBiteLuckSecret"
}

local function parseLureSpeed(value: string?): { number }?
    if not value then
        return
    end

    local split = if type(value) == "string" then string.split(value, ",") else value
    if type(split) ~= "table" then
        return
    end

    local min = tonumber(split[1])
    local max = tonumber(split[2])
    if not min then
        return
    end

    return { min, max or min }
end

return function(data: { [string]: {} })
    local fishingRodName
    local output = {}

    for _, sheetInfo in data do
        fishingRodName = sheetInfo["Internal Name"] or fishingRodName

        local rodInfo = output[fishingRodName]
        if not rodInfo then
            rodInfo = { Asset = fishingRodName }
            output[fishingRodName] = rodInfo
        end

        local passives = {}
        for sheetKey, infoKey in sheetKeys do
            local parsedValue = Information:ParseSheetKey(sheetInfo, sheetKey)

            if infoKey == "LureSpeed" then
                parsedValue = parseLureSpeed(parsedValue)
            end

            if string.find(infoKey, "Passive") then
                table.insert(passives, parsedValue)
            end

            if parsedValue then
                output[fishingRodName][infoKey] = parsedValue
            end
        end
        output[fishingRodName].Passives = passives
    end

    return output
end
