local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage.Nodes)

const EVENT_NAME = "ShoQuestlineEvent"
const QUEST_NAME = "Quest"
const PHOTO_COST = 16

const TORN_PHOTO_CURRENCY = "TornPhoto"
const TURN_IN_REQUEST = "ClaimPhotoReward"

type QuestState = "Intro" | "Active" | "Repeat"

local Dialogue = {}

function Dialogue.GetPlayerData(): {}?
    if RunService:IsRunning() then
        local playerDataReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()
        return playerDataReplica and playerDataReplica.Data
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
    local hasCompletedQuest = questData and questData.Claimed

    if isQuestActive then
        return "Active"
    elseif hasCompletedQuest then
        return "Repeat"
    else
        return "Intro"
    end
end

function Dialogue.ViewQuestAction()
    -- return { Action = "ViewQuest", Arguments = { EVENT_NAME, QUEST_NAME }, }
    return {
        Action = "ShoQuestlineEvent_ViewPhoto",
        Arguments = {}
    }
end

function Dialogue.CreateViewQuestChoice()
    return {
        Choice = "View Info",
        Actions = {
            Dialogue.ViewQuestAction()
        }
    }
end

function Dialogue.CreateTurnInChoice()
    return {
        Choice = "Turn In",
        Price = PHOTO_COST,
        Currency = TORN_PHOTO_CURRENCY,

        Actions = {
            {
                Action = "RequestEventReplica",
                Arguments = { EVENT_NAME, TURN_IN_REQUEST },
                Scoped = true
            }
        },

        Dialogue = `That's all {PHOTO_COST} pieces! Thanks for helping me and my brother.`
    }
end

function Dialogue.CreateStartChoice(isRepeat: boolean?)
    local choiceText
    local openingLine

    if isRepeat then
        choiceText = "Restart Quest"
        openingLine = `Thanks! Bring me another {PHOTO_COST} Torn Photos from Infernal stages.`
    else
        choiceText = "Accept Quest"
        openingLine = `Thanks! Clear Infernal stages on the marked Story map, then bring me {PHOTO_COST} Torn Photos.`
    end

    return {
        Choice = choiceText,

        Actions = {
            {
                Action = "RequestEventReplica",
                Arguments = { EVENT_NAME, "StartQuest" },
                Scoped = true
            }
        },

        Dialogue = {
            openingLine,
            {
                Actions = {
                    Dialogue.ViewQuestAction()
                }
            }
        }
    }
end

function Dialogue.CreateIntroDialogue()
    return {
        Dialogue = {
            "I've been tracking the Infernal-Cult. They know something about my missing brother.",
            "They're moving between zones, and I can't search them all alone. Will you help me?"
        },

        Choices = {
            Dialogue.CreateStartChoice(false)
        }
    }
end

function Dialogue.CreateActiveDialogue()
    return {
        Dialogue = `Found any Torn Photos? Bring me {PHOTO_COST} and we can put them together.`,

        Choices = {
            Dialogue.CreateTurnInChoice(),
            Dialogue.CreateViewQuestChoice()
        }
    }
end

function Dialogue.CreateRepeatDialogue()
    return {
        Dialogue = "Thanks for helping me find my brother. Want to take on the Infernal-Cult again?",

        Choices = {
            Dialogue.CreateStartChoice(true)
        }
    }
end

function Dialogue.Dialogue()
    local questState = Dialogue.GetQuestState()

    if questState == "Active" then
        return Dialogue.CreateActiveDialogue()
    elseif questState == "Repeat" then
        return Dialogue.CreateRepeatDialogue()
    else
        return Dialogue.CreateIntroDialogue()
    end
end

return Dialogue
