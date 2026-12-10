local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

local Units = Information.Units
local Equipment = Information.Equipment
local Enemies = Information.Enemies

return function(registry)
    local Table = { "All" }

    for _, category in { Units, Equipment.Info, Enemies.List } do
        for assetName, info in category do
            if info.Hidden then
                continue
            end
            table.insert(Table, assetName)

            if info.Type == "Unit" then
                table.insert(Table, assetName .. "_Shiny")
            end
        end
    end

    registry:RegisterType("indexasset", registry.Cmdr.Util.MakeEnumType("indexasset", Table))
end
