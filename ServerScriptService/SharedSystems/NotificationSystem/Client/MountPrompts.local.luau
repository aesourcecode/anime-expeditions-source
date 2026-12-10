local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local Types = require(Shared:WaitForChild("Types"))
local deriveScope = Fusion.deriveScope
local scoped = Fusion.scoped

local Components = {
    TutorialPrompt = require(FusionPackage.Components.Prompts.Tutorial),
    DialoguePrompt = require(FusionPackage.Components.Prompts.Dialogue),
    ObtainedRewardsPrompt = require(FusionPackage.Components.Prompts.ObtainedRewards),
    ObtainedRewardSlotsPrompt = require(FusionPackage.Components.Prompts.ObtainedRewardSlots),
    ObtainmentOverlayPrompt = require(FusionPackage.Components.Prompts.ObtainmentOverlay),
    ScreenTransition = require(FusionPackage.Components.HUD.ScreenTransition)
}
local scope = scoped(Fusion, State, Components)
local promptScopes = {}

local function cleanupPromptById(promptId: number)
    if promptScopes[promptId] then
        promptScopes[promptId]:doCleanup()
        promptScopes[promptId] = nil
    end
end

local function getPromptCleanup(promptScope: Fusion.Scope<any>, promptId: number?)
    if promptId then
        promptScopes[promptId] = promptScope

        table.insert(promptScope, function()
            promptScopes[promptId] = nil
        end)
        return function()
            cleanupPromptById(promptId)
        end
    end

    return function()
        if promptScope then
            promptScope:doCleanup()
            promptScope = nil
        end
    end
end

local function promptTutorial(pages: Types.TutorialPages, promptId: number?)
    local promptScope = scope:TutorialPrompt({
        Pages = pages,
        OnClose = function()
            if promptId then
                Nodes.PROMPT_CLOSED:FireServer(promptId)
            end
        end
    })
    return getPromptCleanup(promptScope, promptId)
end

local function promptDialogue(dialogue: Types.DialogueBlock, promptId: number?)
    local promptScope = scope:DialoguePrompt({
        Dialogue = dialogue,
        OnClose = function()
            if promptId then
                Nodes.PROMPT_CLOSED:FireServer(promptId)
            end
        end
    })

    table.insert(
        promptScope,
        Nodes.CLOSE_ALL_MENUS:Connect(function()
            promptScope:doCleanup()
        end)
    )

    table.insert(
        promptScope,
        Nodes.SHOW_STAGE_INTRO:Connect(function()
            promptScope:doCleanup()
        end)
    )

    return getPromptCleanup(promptScope, promptId)
end

local function promptScreenTransition(parameters: Types.ScreenTransitionParameters?, promptId: number?)
    local parameters: Types.ScreenTransitionParameters? = parameters or {}
    local promptScope = deriveScope(scope, Fusion)
    local innerScope = deriveScope(promptScope, Fusion)
    local isEnabled = innerScope:Value(true)
    local cleanupThread

    innerScope:ScreenTransition({
        Style = parameters.Style,
        MapParameters = parameters.QueueData,
        Gradient = parameters.Gradient,
        Enabled = isEnabled
    })

    table.insert(promptScope, function()
        isEnabled:set(false)

        task.delay(0.15, function()
            innerScope:doCleanup()
        end)
    end)
    table.insert(promptScope, function()
        if cleanupThread then
            task.cancel(cleanupThread)
            cleanupThread = nil
        end
    end)

    if parameters.Duration then
        cleanupThread = task.delay(parameters.Duration, function()
            cleanupThread = nil
            promptScope:doCleanup()
        end)
    end
    return getPromptCleanup(promptScope, promptId)
end

local function promptObtainedRewardSlots(rewards: { Types.RewardEntry }, isUnsorted: boolean?, promptId: number?)
    local promptScope = scope:ObtainedRewardSlotsPrompt({
        Rewards = rewards,
        Unsorted = isUnsorted,
        OnClose = function()
            if promptId then
                Nodes.PROMPT_CLOSED:FireServer(promptId)
            end
        end
    })
    table.insert(
        promptScope,
        Nodes.TOGGLE_MENU:Connect(function()
            promptScope:doCleanup()
        end)
    )
    table.insert(
        promptScope,
        Nodes.CLOSE_ALL_MENUS:Connect(function()
            promptScope:doCleanup()
        end)
    )
    return getPromptCleanup(promptScope, promptId)
end

local function promptObtainedRewards(rewards: { Types.RewardEntry }, isUnsorted: boolean?, promptId: number?)
    local promptScope = scope:ObtainedRewardsPrompt({
        Rewards = rewards,
        Unsorted = isUnsorted,
        OnClose = function()
            if promptId then
                Nodes.PROMPT_CLOSED:FireServer(promptId)
            end
        end
    })
    return getPromptCleanup(promptScope, promptId)
end

local function promptObtainmentOverlay(parameters: Types.RewardEntry, onClose: (() -> ())?, promptId: number?)
    local cleanup

    local promptScope = scope:ObtainmentOverlayPrompt(TableUtils.Merge(parameters, {
        OnClose = function()
            if promptId then
                Nodes.PROMPT_CLOSED:FireServer(promptId)
            end
            if onClose then
                onClose()
            end
            cleanup()
        end
    }))
    cleanup = getPromptCleanup(promptScope, promptId)
    return cleanup
end

local function getExternalPromptCleanup(promptScope: Fusion.Scope, promptId: number?)
    return getPromptCleanup(promptScope, promptId)
end

local function cleanupAllPrompts()
    for _, promptScope in promptScopes do
        promptScope:doCleanup()
    end
    table.clear(promptScopes)
end

scope:BindAction("PromptObtainedRewards", promptObtainedRewards)
scope:BindAction("PromptTutorial", function(tutorial: string | Types.TutorialPages)
    Nodes.TRY_PROMPT_TUTORIAL:FireServer(tutorial)
end)

-- // Nodes
Nodes.PROMPT_TUTORIAL:Connect(promptTutorial)
Nodes.PROMPT_DIALOGUE:Connect(promptDialogue)
Nodes.PROMPT_OBTAINED_REWARDS:Connect(promptObtainedRewards)
Nodes.PROMPT_OBTAINED_REWARD_SLOTS:Connect(promptObtainedRewardSlots)
Nodes.PROMPT_OBTAINMENT_OVERLAY:Connect(promptObtainmentOverlay)
Nodes.PROMPT_SCREEN_TRANSITION:Connect(promptScreenTransition)

Nodes.PROMPT_ADD_CLEANUP:Connect(getPromptCleanup)
Nodes.PROMPT_CLOSE:Connect(cleanupPromptById)
Nodes.PROMPT_CLOSE_ALL:Connect(cleanupAllPrompts)
