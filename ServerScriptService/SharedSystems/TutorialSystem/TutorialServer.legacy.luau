local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TutorialsInfo = require(ReplicatedStorage.Shared.Information.Tutorials)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TutorialRewards = require(script.Parent.TutorialRewards)

-- Saved tutorial progress To gate a feature, call
-- Information:IsTutorialStepUnlocked(tutorial, requiredStep) with the replicated Tutorial
-- record on the client or playerClass:Get({ "Tutorial" }) on the server.
local function getOrCreateTutorial(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local tutorial = playerClass:Get({ "Tutorial" })
    if tutorial then
        return tutorial
    end

    tutorial = {
        Status = if playerClass:Get({ "NewPlayer" }) then "Active" else "Completed",
        Step = 0
    }
    playerClass:Set({ "Tutorial" }, tutorial)
    return tutorial
end

local function advanceTutorial(player: Player, step: number)
    local tutorial = getOrCreateTutorial(player)
    if tutorial and tutorial.Status == "Active" and step > tutorial.Step then
        PlayerClasses[player]:Set({ "Tutorial", "Step" }, step)
    end
end

local function finishTutorial(player: Player, status: "Completed" | "Skipped")
    local tutorial = getOrCreateTutorial(player)
    if tutorial and tutorial.Status == "Active" then
        PlayerClasses[player]:Set({ "Tutorial", "Status" }, status)
    end
end

-- Tutorial page prompts
local function tryPromptTutorial(player: Player, tutorial: string | Types.TutorialPages)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Playerclass not found for {player.Name}`)

    local pages = typeof(tutorial) == "string" and TutorialsInfo[tutorial] or tutorial
    -- The guided tutorial teaches the first match itself, so its players never get the
    -- old slideshow.
    if pages == TutorialsInfo.FirstGame then
        local status = playerClass:Get({ "Tutorial", "Status" })
        if status == "Active" or status == "Skipped" then
            playerClass:RawSet({ "CompletedTutorials", "FirstGame" }, true)
            return
        end
    end
    if not playerClass:IsTutorialCompleted(pages) then
        return playerClass:PromptTutorial(pages)
    end
end

-- Player initialization
Nodes.PLAYER_CLASS_LOADED:IgnoreClient()
Nodes.PLAYER_CLASS_LOADED:Connect(getOrCreateTutorial)
for player in PlayerClasses do
    getOrCreateTutorial(player)
end

-- Tutorial actions
Nodes.ADVANCE_TUTORIAL:IgnoreClient()
Nodes.ADVANCE_TUTORIAL:Connect(advanceTutorial)

Nodes.COMPLETE_TUTORIAL:IgnoreClient()
Nodes.COMPLETE_TUTORIAL:Connect(function(player: Player)
    finishTutorial(player, "Completed")
end)

-- Skipping keeps claimed quest rewards and unpins the unfinished tutorial quests, so
-- every area unlocks straight away. Mid-match, the player goes back to the lobby.
local function quitTutorial(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("QuitTutorial", 2) then
        return
    end
    local tutorial = getOrCreateTutorial(player)
    if not tutorial or tutorial.Status ~= "Active" then
        return
    end

    finishTutorial(player, "Skipped")
    TutorialRewards.Grant(playerClass, true)

    local category = TutorialSteps.QuestCategory
    playerClass:Set({ "Tutorial", "ForcedQuest" }, nil)
    for questName, questData in playerClass:Get({ "QuestData", category, "Quests" }) or {} do
        if not questData.Claimed and questData.Pinned then
            playerClass:Set({ "QuestData", category, "Quests", questName, "Pinned" }, nil)
        end
    end
    Nodes.TUTORIAL_LOBBY_STATE:FireClient(player, { Ended = true })

    local match = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if match and match.GetGamemode and match:GetGamemode() == TutorialSteps.Match.Gamemode then
        match:Lobby(player)
    end
end

Nodes.QUIT_TUTORIAL:Connect(quitTutorial)

Nodes.GET_TUTORIAL:IgnoreClient()
Nodes.GET_TUTORIAL:Connect(getOrCreateTutorial)

Nodes.TRY_PROMPT_TUTORIAL:Connect(tryPromptTutorial)
