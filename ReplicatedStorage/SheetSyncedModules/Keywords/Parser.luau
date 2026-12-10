local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local infoKeys = {
    ["Internal Name"] = "Keyword",
    ["Display Name"] = "DisplayName",
    ["Description"] = "Description",
    ["Gradient Output"] = "Gradient",
    ["Alias"] = "Alias",
    ["Type"] = "Type"
}

local function addInfo(output, newInfo)
    local key = newInfo["Internal Name"]
    if not key then
        return
    end

    local info = output[key]
    if not info then
        info = {}
        output[key] = info
    end

    for sheetKey, sheetValue in newInfo do
        local infoKey = infoKeys[sheetKey]
        if not infoKey then
            continue
        end

        if sheetValue == 0 then
            sheetValue = nil
        end

        if infoKey == "Description" and type(sheetValue) == "table" then
            sheetValue = table.concat(sheetValue, ", ")
        end
        if infoKey == "Gradient" then
            sheetValue = Information:ParseSheetGradient(sheetValue)
        end
        if info[infoKey] ~= sheetValue then
            info[infoKey] = sheetValue
        end
    end
end

return function(data: { [string]: {} })
    local output = {}

    for _, newInfo in data do
        addInfo(output, newInfo)
    end

    return output
end
