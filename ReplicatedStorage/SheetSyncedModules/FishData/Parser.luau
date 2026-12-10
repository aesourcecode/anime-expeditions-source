local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local sheetKeys = {
    ["Acceleration"] = "Acceleration",
    ["Speed"] = "Speed",
    ["Movement Frequency"] = "MovementFrequency",
    ["Tracking"] = "Tracking",
    ["Length"] = "Length",
    ["Maps"] = "Maps",
    ["EXP"] = "EXP"
}

local function parseRange(value: string?): { number }?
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
    local fishName
    local output = {}

    for _, sheetInfo in data do
        fishName = sheetInfo["Internal Name"] or fishName

        local fishInfo = output[fishName]
        if not fishInfo then
            fishInfo = { Asset = fishName }
            output[fishName] = fishInfo
        end

        for sheetKey, infoKey in sheetKeys do
            local parsedValue = Information:ParseSheetKey(sheetInfo, sheetKey)

            if infoKey == "MovementFrequency" or infoKey == "Tracking" or infoKey == "Length" or infoKey == "EXP" then
                parsedValue = parseRange(parsedValue)
            elseif infoKey == "Maps" and type(parsedValue) ~= "table" then
                parsedValue = { parsedValue }
            end

            if parsedValue then
                output[fishName][infoKey] = parsedValue
            end
        end
    end

    return output
end
