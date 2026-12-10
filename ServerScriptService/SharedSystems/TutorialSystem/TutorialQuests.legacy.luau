local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

const CATEGORY = TutorialSteps.QuestCategory
const TIERS = TutorialSteps.QuestTiers
const POLL_INTERVAL = 2
const CAPTION_LIFETIME = 8

-- Phase 3 of the tutorial: pinned quest tiers in the lobby. Completing a tier unlocks the
-- next lobby areas (TutorialSteps.AreaSteps); the last tier completes the tutorial.
local watching: { [Player]: boolean } = {}

local function getTier(step: number)
    for index, tier in TIERS do
        if tier.Step == step then
            return tier, index
        end
    end
    return nil, nil
end

local function getQuest(playerClass: any, quest: string): { [string]: any }?
    return playerClass:Get({ "QuestData", CATEGORY, "Quests", quest })
end

local function getUnlockedAreas(step: number): { string }
    local names = {}
    for area, requiredStep in TutorialSteps.AreaSteps do
        local info = Information.Areas.List[area]
        if requiredStep == step and info and not info.Hidden then
            table.insert(names, info.DisplayName)
        end
    end
    table.sort(names)
    return names
end

-- Adds and pins the tier's quests, claims finished ones and points the forced pin at the
-- first unclaimed one.
local function updateTier(player: Player, playerClass: any, tier): boolean
    local pinTime = os.time()
    local forced = nil
    for index, quest in tier.Quests do
        if not getQuest(playerClass, quest) then
            Nodes.QUEST_ADD:FireSelf(player, CATEGORY, quest)
        end
        local data = getQuest(playerClass, quest)
        if not data then
            continue
        end
        if not data.Claimed then
            Nodes.QUEST_SERVER_CLAIM:FireSelf(player, CATEGORY, quest)
            data = getQuest(playerClass, quest)
        end
        if data and not data.Claimed then
            if type(data.Pinned) ~= "number" then
                playerClass:Set({ "QuestData", CATEGORY, "Quests", quest, "Pinned" }, pinTime + index)
            end
            forced = forced or quest
        end
    end

    if playerClass:Get({ "Tutorial", "ForcedQuest" }) ~= forced then
        playerClass:Set({ "Tutorial", "ForcedQuest" }, forced)
    end
    return forced == nil
end

local function finishTier(player: Player, playerClass: any, tier, index: number)
    local areas = getUnlockedAreas(tier.Done)
    if index == #TIERS then
        Nodes.ADVANCE_TUTORIAL:FireSelf(player, tier.Done)
        Nodes.COMPLETE_TUTORIAL:FireSelf(player)
        playerClass:Set({ "Tutorial", "ForcedQuest" }, nil)
        playerClass:SendSuccess("Tutorial complete! Every area of the lobby is now open.", CAPTION_LIFETIME)
        return
    end

    Nodes.ADVANCE_TUTORIAL:FireSelf(player, tier.Done)
    if #areas > 0 then
        playerClass:SendSuccess(`New areas unlocked: {table.concat(areas, ", ")}!`, CAPTION_LIFETIME)
    end
    playerClass:SendDialogue({
        Unit = TutorialSteps.Match.Unit,
        Text = "New quests! Follow your pinned quests on the right.",
        Lifetime = CAPTION_LIFETIME
    })
end

local function tick(player: Player, playerClass: any)
    local tutorial = playerClass:Get({ "Tutorial" })
    if not tutorial or tutorial.Status ~= "Active" then
        return
    end
    local tier, index = getTier(tutorial.Step)
    if tier and index and updateTier(player, playerClass, tier) then
        finishTier(player, playerClass, tier, index)
    end
end

local function watch(player: Player)
    local playerClass = PlayerClasses[player]
    if watching[player] or not playerClass or playerClass:IsInGamePlace() then
        return
    end
    watching[player] = true
    task.spawn(function()
        while player.Parent and PlayerClasses[player] == playerClass do
            local tutorial = playerClass:Get({ "Tutorial" })
            if not tutorial or tutorial.Status ~= "Active" then
                break
            end
            if not playerClass:IsInGame() then
                local success, message = xpcall(tick, debug.traceback, player, playerClass)
                if not success then
                    warn(`[TutorialQuests] {message}`)
                    break
                end
            end
            task.wait(POLL_INTERVAL)
        end
        watching[player] = nil
    end)
end

Nodes.PLAYER_REPLICA_RECEIVED:Connect(watch)
