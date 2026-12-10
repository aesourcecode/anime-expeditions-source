local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Nodes = require(ReplicatedStorage.Nodes)

local EVENT_NAME = "LostShipmentEvent"
local QUEST_NAME = "LostShipment"

type QuestState = "Intro" | "Active"

local Dialogue = {}

function Dialogue.GetPlayerData(): {}?
    if RunService:IsRunning() then
        local playerDataReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()
        local playerData = playerDataReplica and playerDataReplica.Data
        return playerData
    else
        local Dependencies = require(ReplicatedStorage.FusionPackage.Dependencies)
        local peek = require("@packages/Fusion").peek
        return peek(Dependencies.PlayerData)
    end
end

function Dialogue.GetQuestState(): QuestState
    local playerData = Dialogue.GetPlayerData()
    if not playerData then
        return "Intro"
    end

    local playerQuestData = playerData.QuestData
    local eventCategoryData = playerQuestData and playerQuestData[EVENT_NAME]
    local eventQuestData = eventCategoryData and eventCategoryData.Quests
    local questData = eventQuestData and eventQuestData[QUEST_NAME]
    local isQuestActive = questData and not questData.Claimed

    if isQuestActive then
        return "Active"
    else
        return "Intro"
    end
end

function Dialogue.CreateStartChoice()
    return {
        Choice = "Accept Quest",

        Actions = {
            {
                Action = "RequestEventReplica",
                Arguments = { EVENT_NAME, "StartQuest" },
                Scoped = true
            }
        },

        Dialogue = "A shipment's gone missing nearby. Find the crate and bring it back to me."
    }
end

function Dialogue.CreateIntroDialogue()
    return {
        Dialogue = "Lost cargo, scattered around here. I could use a hand tracking it down.",
        Choices = {
            Dialogue.CreateStartChoice()
        }
    }
end

function Dialogue.CreateActiveDialogue()
    return {
        Dialogue = "Still looking? Bring the crate back once you've got it.",
        Choices = {}
    }
end

function Dialogue.Dialogue()
    local questState = Dialogue.GetQuestState()
    if questState == "Active" then
        return Dialogue.CreateActiveDialogue()
    else
        return Dialogue.CreateIntroDialogue()
    end
end

return Dialogue
