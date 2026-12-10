local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)
local ExpeditionPlayerClass = require(script.Parent.ExpeditionPlayerClass)

local playerExpeditions = {}

-- Non-blocking bind: BIND_TO_PLAYER_CLASSES:InvokeSelf can yield at boot until the binder
-- registers, which would delay every node registration below this line. Connect for
-- future class loads and sweep already-loaded classes instead (no yield between the two,
-- so a player cannot be double-handled).
local function onPlayerClassLoaded(player: Player)
    if playerExpeditions[player] then
        return
    end

    local expeditionPlayerClass = ExpeditionPlayerClass.new(player)
    playerExpeditions[player] = expeditionPlayerClass

    Nodes.PLAYER_EXPEDITION_CLASS_LOADED:IgnoreClient()
    Nodes.PLAYER_EXPEDITION_CLASS_LOADED:FireSelf(player, expeditionPlayerClass)
end

Nodes.PLAYER_CLASS_LOADED:Connect(onPlayerClassLoaded)
for player in PlayerClasses do
    task.spawn(onPlayerClassLoaded, player)
end
Players.PlayerRemoving:Connect(function(player)
    if playerExpeditions[player] then
        playerExpeditions[player]:Destroy()
    end
    playerExpeditions[player] = nil
end)

local function constructBuilding(player: Player, buildingName: string)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:ConstructBuilding(buildingName)
end

local function upgradeBuilding(player: Player, buildingName: string)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:UpgradeBuilding(buildingName)
end

local function startMining(player: Player, buildingName: string)
    if not playerExpeditions[player] or not buildingName then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod(buildingName, "StartMining")
end

local function collectResources(player: Player, buildingName: string)
    if not playerExpeditions[player] or not buildingName then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod(buildingName, "CollectRewards")
end

local function addFuel(player: Player, buildingName: string, amount: number)
    if not playerExpeditions[player] or not amount then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod(buildingName, "AddFuel", amount)
end

local function sendTrainingGrounds(player: Player, unitId: Types.UnitID)
    if not playerExpeditions[player] or not unitId then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("TrainingGrounds", "PutUnitIntoTraining", unitId)
end

local function removeTrainingGrounds(player: Player, unitId: Types.UnitID)
    if not playerExpeditions[player] or not unitId then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("TrainingGrounds", "RemoveUnitFromTraining", unitId)
end

local function unlockResearchLabUpgrade(player: Player, skillTreeUpgrade: string)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("ResearchLab", "Unlock", skillTreeUpgrade)
end

local function rerollEquipment(player: Player, equipmentId: string, lockedStats: {}?, isSkipping: boolean)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod(
        "Armory",
        "RerollEquipment",
        equipmentId,
        lockedStats,
        isSkipping
    )
end

local function forgeEquipment(player: Player, equipmentName: string, sourceEquipmentId: string?)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("Armory", "ForgeEquipment", equipmentName, sourceEquipmentId)
end

local function scrapEquipment(player: Player, equipmentId: string)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("Armory", "ScrapEquipment", equipmentId)
end

-- local function activateProject(player: Player, projectName: string) if not
-- playerExpeditions[player] then return end return
-- playerExpeditions[player]:CallBuildingMethod("ResearchLab", "ActivateProject",
-- projectName) end

-- local function addProjectProgress(player: Player, value: number) if not
-- playerExpeditions[player] then return end return
-- playerExpeditions[player]:CallBuildingMethod("ResearchLab", "AddProjectProgress",
-- value) end

-- local function pinProject(player: Player, projectName: string) if not
-- playerExpeditions[player] then return end return
-- playerExpeditions[player]:CallBuildingMethod("ResearchLab", "PinProject", projectName)
-- end

local function resetResearchLabTree(player: Player)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("ResearchLab", "ResetTreeProgress")
end

local function openGeode(player: Player, geodeName: string, playerLimitConfirmed: boolean)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("ResourceDrill", "OpenGeode", geodeName, playerLimitConfirmed)
end

local function questboardRerollQuest(player: Player, questName: string)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("QuestBoard", "RerollQuest", questName)
end

local function questboardClaimMilestone(player: Player, milestone: number)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("QuestBoard", "ClaimMilestone", milestone)
end

local function questboardClaimAllMilestones(player: Player)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("QuestBoard", "ClaimAllMilestones")
end

local function questboardAddExp(player: Player, exp: number)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("QuestBoard", "AddMilestoneExp", exp)
end

local function questboardCompletedObjective(player: Player, objective: string, ...)
    if not playerExpeditions[player] then
        return
    end
    return playerExpeditions[player]:CallBuildingMethod("QuestBoard", "CompletedObjective", objective, ...)
end

local function questboardQuestClaimed(player: Player, category: string, questName: string)
    if not playerExpeditions[player] then
        return
    end
    if category ~= "Expedition_Weekly" then
        return
    end
    playerExpeditions[player]:CallBuildingMethod("QuestBoard", "CompletedObjective", "Quest", questName)
end

local function equipPayload(player: Player, payloadName: string)
    if not PlayerClasses[player] then
        return
    end
    PlayerClasses[player]:EquipPayload(payloadName)
end

local function unequipPayload(player: Player, payloadName: string)
    if not PlayerClasses[player] then
        return
    end
    PlayerClasses[player]:UnequipPayload(payloadName)
end

-- Server
Nodes.GET_EXPEDITION_CLASS:IgnoreClient()
Nodes.GET_EXPEDITION_CLASS:Connect(function(player: Player)
    return playerExpeditions[player]
end)

-- Nodes.RESEARCHPROJECT_ADDPROGRESS:IgnoreClient()
-- Nodes.RESEARCHPROJECT_ADDPROGRESS:Connect(addProjectProgress)

Nodes.QUESTBOARD_ADDEXP:IgnoreClient()
Nodes.QUESTBOARD_ADDEXP:Connect(questboardAddExp)

Nodes.QUESTBOARD_COMPLETED_OBJECTIVE:IgnoreClient()
Nodes.QUESTBOARD_COMPLETED_OBJECTIVE:Connect(questboardCompletedObjective)

Nodes.QUESTBOARD_REROLL_QUEST:Connect(questboardRerollQuest)

Nodes.QUEST_CLAIMED:IgnoreClient()
Nodes.QUEST_CLAIMED:Connect(questboardQuestClaimed)

-- Server & Client
Nodes.EXPEDITION_BUILDING_CONSTRUCT:Connect(constructBuilding)
Nodes.EXPEDITION_BUILDING_UPGRADE:Connect(upgradeBuilding)

Nodes.EXPEDITION_BUILDING_COLLECT:Connect(collectResources)
Nodes.EXPEDITION_BUILDING_ADD_FUEL:Connect(addFuel)

Nodes.TRAININGGROUNDS_SEND_UNIT:Connect(sendTrainingGrounds)
Nodes.TRAININGGROUNDS_REMOVE_UNIT:Connect(removeTrainingGrounds)

Nodes.RESEARCHLAB_UNLOCK_UPGRADE:Connect(unlockResearchLabUpgrade)
-- Nodes.RESEARCHLAB_ACTIVATE_PROJECT:Connect(activateProject)
-- Nodes.RESEARCHLAB_PIN_PROJECT:Connect(pinProject)
Nodes.RESEARCHLAB_RESET_TREE:Connect(resetResearchLabTree)

Nodes.ARMORY_REROLL_EQUIPMENT:Connect(rerollEquipment)
Nodes.ARMORY_FORGE_EQUIPMENT:Connect(forgeEquipment)
Nodes.ARMORY_SCRAP_EQUIPMENT:HandleRequest(scrapEquipment)

Nodes.RESOURCEDRILL_OPEN_GEODE:HandleRequest(openGeode)

Nodes.QUESTBOARD_CLAIM_MILESTONE:Connect(questboardClaimMilestone)
Nodes.QUESTBOARD_CLAIM_ALL_MILESTONES:Connect(questboardClaimAllMilestones)

Nodes.PAYLOAD_UNEQUIP:Connect(unequipPayload)
Nodes.PAYLOAD_EQUIP:Connect(equipPayload)
