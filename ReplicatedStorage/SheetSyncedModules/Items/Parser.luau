--[[
Info.DisplayName = "Gem" Info.Description = "Valuable gems used to summon powerful
allies!"

Info.Type = "Item" Info.Rarity = "Mythic" Info.Icon = "rbxassetid://127345120309392"
Info.IconShine = "rbxassetid://116061710568937"
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local infoKeys = {
    ["Unit XP"] = "EXP",
    ["Displayable"] = "HotbarDisplayable",
    ["Inventory Limit"] = "InventoryLimit",
    ["Disable Direct Use"] = "DirectUseDisabled"
}

return function(data: { [string]: {} })
    -- print(data)
    local info = {}
    for _, itemInfo in data do
        local itemName = itemInfo["Internal Name"]
        if not itemName then
            continue
        end
        info[itemName] = {
            Type = "Item"
        }
        for key, value in itemInfo do
            local keyName = infoKeys[key]
            if not keyName then
                continue
            end

            if key == "Description" and type(value) == "table" then
                value = table.concat(value, ", ")
            end

            if keyName == "Gradient" then
                info[itemName][keyName] = Information:ParseSheetGradient(value)
                continue
            end

            info[itemName][keyName] = value
        end
    end
    return info
end
