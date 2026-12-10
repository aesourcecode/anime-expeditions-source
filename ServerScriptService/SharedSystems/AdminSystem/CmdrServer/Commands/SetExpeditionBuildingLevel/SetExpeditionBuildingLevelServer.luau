local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Nodes = require(ReplicatedStorage.Nodes)

local Utils = {}

function Utils:ConstructRequiredBuildings(
    expeditionPlayerClass,
    buildingName: string,
    requiredBuildings: { [string]: number }
)
    local playerClass = expeditionPlayerClass.PlayerClass

    for requiredBuildingName, requiredUpgrade in requiredBuildings do
        local upgradeLevel = playerClass:GetExpeditionBuildingUpgrade(requiredBuildingName)
        if upgradeLevel < requiredUpgrade then
            Utils:SetLevel(expeditionPlayerClass, requiredBuildingName, requiredUpgrade)
        end
    end
end
function Utils:SetLevel(expeditionPlayerClass, buildingName: string, upgradeLevel: number)
    local playerClass = expeditionPlayerClass.PlayerClass
    local hasBuilding = playerClass:HasExpeditionBuilding(buildingName)

    if not hasBuilding then
        local upgradeInfo = Information.Expeditions:GetBuildingUpgrade(buildingName, 1)
        local upgradeCost = upgradeInfo.Cost or {}
        playerClass:AddRewardEntries(upgradeCost)

        if upgradeInfo.RequiredBuildings then
            Utils:ConstructRequiredBuildings(expeditionPlayerClass, buildingName, upgradeInfo.RequiredBuildings)
        end
        expeditionPlayerClass:ConstructBuilding(buildingName)
    end

    playerClass:Set({ "ExpeditionData", "Buildings", buildingName, "Upgrade" }, upgradeLevel)
    expeditionPlayerClass.UpgradedBuilding:Fire(buildingName, upgradeLevel)
end

return function(context, player: Player, buildingNames: { string }, upgradeLevel: number)
    local expeditionPlayerClass = Nodes.GET_EXPEDITION_CLASS:InvokeSelf(player)
    if not expeditionPlayerClass then
        return "Could not find Expedition Player!"
    end

    if buildingNames[1] == "All" then
        buildingNames = TableUtils.Keys(Information.Expeditions.Buildings)
    end
    for _, buildingName in buildingNames do
        Utils:SetLevel(expeditionPlayerClass, buildingName, upgradeLevel)
    end
    return "Success"
end
