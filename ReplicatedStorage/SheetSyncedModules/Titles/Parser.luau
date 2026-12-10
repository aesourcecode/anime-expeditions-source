local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local infoKeys = {
    ["Title Text"] = "TitleText",
    ["Title Color"] = "TitleGradient",
    ["Text Type"] = "TextType",
    ["Fill Type"] = "FillType",
    ["Fill Gradient Output"] = "FillGradient",
    ["Badge Image"] = "BadgeImage",
    ["Decal Image"] = "DecalImage"
}

return function(data: { [string]: {} })
    local info = {}
    for _, titleInfo in data do
        local itemName = titleInfo["Internal Name"]
        info[itemName] = {}

        for key, value in titleInfo do
            local keyName = infoKeys[key]
            if not keyName then
                continue
            end

            if keyName == "BorderGradient" or keyName == "FillGradient" then
                value = Information:ParseSheetGradient(value)
            end

            info[itemName][keyName] = value
        end
    end
    return info
end
