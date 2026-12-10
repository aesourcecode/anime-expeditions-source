local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

const FINAL_QUESTNAME = "Griffith"
const EVENT_NAME = "EclipseEvent"
const QUEST_NAME = "Quest"
const COMPLETION_STAT_NAME = "GriffithQuestCompleted"

const REDEEMED_SOUL_CURRENCY = "RedemptionGriffithShard"
const SACRIFICED_SOUL_CURRENCY = "SacrificeGriffithShard"
const SOUL_COST = 150

type QuestState = "Intro" | "Active" | "Repeat"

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

    local playerStats = playerData.Stats
    local completionCount = playerStats and playerStats[COMPLETION_STAT_NAME] or 0
    local hasCompletedQuest = completionCount > 0

    if isQuestActive then
        return "Active"
    elseif hasCompletedQuest then
        return "Repeat"
    else
        return "Intro"
    end
end

function Dialogue.ViewQuestAction()
    return {
        Action = "ViewQuest",
        Arguments = { EVENT_NAME, QUEST_NAME }
    }
end

function Dialogue.CreateViewQuestChoice()
    return {
        Choice = "View Quest",
        Actions = {
            Dialogue.ViewQuestAction()
        }
    }
end

function Dialogue.CreateStartChoice(isRepeat: boolean)
    local choiceText
    local openingLine

    if isRepeat then
        choiceText = "Restart Quest"
        openingLine = "Then begin again. Another Eclipsed map has been marked."
    else
        choiceText = "Accept Quest"
        openingLine = "Good. Your first Eclipsed map has been marked. Clear it and return with the Souls you earn."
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

function Dialogue.CreateExchangeChoices()
    return {
        {
            Choice = "Redemption",
            Price = SOUL_COST,
            Currency = REDEEMED_SOUL_CURRENCY,
            Color = Information.Gradients.EclipseDivinity,

            Actions = {
                {
                    Action = "RequestEventReplica",
                    Arguments = { EVENT_NAME, "ExchangeSouls", REDEEMED_SOUL_CURRENCY },
                    Scoped = true
                }
            },

            Dialogue = "So you choose redemption. Very well. Let these Souls preserve the man I was."
        },
        {
            Choice = "Sacrifice",
            Price = SOUL_COST,
            Currency = SACRIFICED_SOUL_CURRENCY,
            Color = Information.Gradients.EclipseCorruption,

            Actions = {
                {
                    Action = "RequestEventReplica",
                    Arguments = { EVENT_NAME, "ExchangeSouls", SACRIFICED_SOUL_CURRENCY },
                    Scoped = true
                }
            },

            Dialogue = "So you choose sacrifice. Very well. Let these Souls carry my ambition beyond its limits."
        }
    }
end

function Dialogue.CreateExplanationDialogue()
    return {
        "In an Eclipsed Infinite stage, vote for a Redemption, Sacrifice, or Neutral card every 5 waves. Redemption and Sacrifice cards fill their matching meter.",
        "Every 10 waves, defeat a boss to boost whichever meter is ahead. Fill either meter to spawn its final boss. Defeat the final boss to earn matching Souls.",
        "Exchange 150 Redeemed or Sacrificed Souls for that path's evolution item."
    }
end

function Dialogue.CreateExplanationChoice()
    return {
        Choice = "Explain Again",
        Dialogue = Dialogue.CreateExplanationDialogue(),

        Choices = {
            {
                Choice = "I Understand",
                Dialogue = function()
                    return Dialogue.CreateSoulMenu(nil)
                end
            }
        }
    }
end

function Dialogue.CreateSoulMenu(dialogueText)
    local choices = {}

    TableUtils.MutExtend(choices, Dialogue.CreateExchangeChoices())
    table.insert(choices, Dialogue.CreateViewQuestChoice())
    table.insert(choices, Dialogue.CreateExplanationChoice())

    return {
        Dialogue = dialogueText,
        Choices = choices
    }
end

function Dialogue.CreateIntroDialogue()
    return {
        Dialogue = {
            "A shadow is spreading across distant lands. Beyond it lies the power to shape one's own fate.",
            "Clear an Eclipsed map and bring me the Souls you earn. Your choices will decide what I become."
        },

        Choices = {
            Dialogue.CreateStartChoice(false),

            {
                Choice = "How Does It Work?",
                Dialogue = Dialogue.CreateExplanationDialogue(),

                Choices = {
                    Dialogue.CreateStartChoice(false),
                    {
                        Choice = "Not Yet",
                        Color = Information.Gradients.Grey,
                        Actions = {
                            "DialogueClose"
                        }
                    }
                },

                NoLeaveOption = true
            }
        }
    }
end

function Dialogue.CreateActiveDialogue()
    local greeting = TableUtils.GetRandom({
        "You have returned. Which path are you pursuing?",
        "Redemption or Sacrifice. Your choices will decide my fate.",
        "The Souls you carry will shape what I become.",
        "Another Eclipsed map awaits you."
    })

    return Dialogue.CreateSoulMenu(greeting)
end

function Dialogue.CreateRepeatDialogue()
    return {
        Dialogue = {
            "You have seen where this path leads, but fate is not decided only once.",
            "If you seek more Souls or a different answer, begin again."
        },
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
