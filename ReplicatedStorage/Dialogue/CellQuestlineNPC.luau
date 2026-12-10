local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Actions = require(FusionPackage.Actions)
local Nodes = require(ReplicatedStorage.Nodes)

local QUEST_CATEGORY = "Map_WestCity"
local FINAL_QUESTNAME = "Cell1"

local getProgress = function(request, ...)
    local request = Nodes[request]:Request(...)
    request:Timeout(2)
    return request:Wait()
end

local dialogue = function()
    local prompt = {
        "You feel that energy? Something powerful is approaching. Are you ready to train?",
        "Your power is impressive... but you'll need to push beyond your limits for this.",
        "A threat unlike anything you've faced is coming. Will you rise to the challenge?",
        "This won't be an ordinary battle. If you're willing to surpass your limits, I'll show you the way.",
        "The strongest warriors don't wait for destiny. They chase it."
    }

    local inProgress = {
        "You're already on this path. Finish what you started!",
        "Focus your energy! You haven't finished your training yet.",
        "You're already preparing for the battle. Don't lose focus now.",
        "One challenge at a time, warrior. Finish your current mission first.",
        "You're already pushing your limits. Come back when the mission is complete."
    }

    local completed = {
        "Looks like you've already handled this. Nothing left for you here.",
        "The threat is gone. Your work here is already finished.",
        "You already proved yourself. There's nothing left to fix.",
        "The battle has been won. Save your energy for what's next.",
        "You've already taken care of it. Looks like you've surpassed this challenge."
    }

    local list = prompt
    local isCompleted = getProgress("QUEST_IS_CLAIMED", QUEST_CATEGORY, FINAL_QUESTNAME)
    local isActive = getProgress("QUEST_IS_ACTIVE", QUEST_CATEGORY, FINAL_QUESTNAME)
    if isCompleted then
        list = completed
    elseif isActive then
        list = inProgress
    end

    local list = prompt
    return list[math.random(#list)]
end

local function getChoices()
    local reject = false

    local isCompleted = getProgress("QUEST_IS_CLAIMED", QUEST_CATEGORY, FINAL_QUESTNAME)
    if isCompleted then
        reject = true
    end

    if reject then
        return {}
    end

    return {
        {
            Choice = "View Challenge",
            Actions = {
                {
                    Action = "PromptStageEntrance",
                    Arguments = {
                        {
                            Title = "Bioinsect's Trial",
                            QueueData = {
                                Gamemode = "Trial",
                                MapName = "WestCity",
                                Difficulty = "Hard",
                                TrialUnit = "CellEquipment"
                            },
                            Gradient = Colors.Gradients.BrightGreen,
                            HideActs = true,
                            OnSelect = function(queueData)
                                Actions.CancelMatchmaking()
                                Actions.PartySetQueueData(queueData)
                                Actions.ToggleMenu("Play")
                            end,
                            OnMatchmake = function(queueData)
                                Actions.StartMatchmaking(queueData)
                            end
                        }
                    }
                }
            }
        }
    }
end

return {
    Dialogue = dialogue,
    Choices = getChoices()
}
