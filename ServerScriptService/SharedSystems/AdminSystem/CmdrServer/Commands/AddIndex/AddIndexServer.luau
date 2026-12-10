local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

local Units = Information.Units
local Equipment = Information.Equipment
local Enemies = Information.Enemies

local function addIndex(player: Player, assetName: string)
    local splittedName = string.split(assetName, "_")
    local name = splittedName[1]
    local isShiny = splittedName[2] == "Shiny"

    local assetType = Information:GetAssetType(name)
    if not assetType then
        return `Unable to find asset type for asset: {name}`
    end

    local extraData = { Shiny = isShiny }
    Nodes.INDEX_ADD:InvokeSelf(player, assetType, name, extraData)
end

return function(context, assetName)
    if assetName == "All" then
        for _, category in { Units, Equipment.Info, Enemies.List } do
            for assetName, info in category do
                if info.Hidden then
                    continue
                end
                addIndex(context.Executor, assetName)

                if info.Type == "Unit" then
                    addIndex(context.Executor, assetName .. "_Shiny")
                end
            end
        end
        return
    end

    addIndex(context.Executor, assetName)
end
