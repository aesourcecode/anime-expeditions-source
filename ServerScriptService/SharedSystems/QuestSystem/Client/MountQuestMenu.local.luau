local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Quests = require(FusionPackage.Components.Menu.Quests)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewingQuest, viewingCategory = scope:Value(), scope:Value()
Nodes.REGISTER_MENU:InvokeSelf("Quests", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Quests",
    DisplayOrder = scope:Switch(Shared.IsInGame)({
        [false] = 10,
        [true] = 20
    }),

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Quests({
                SelectedQuest = viewingQuest,
                SelectedCategory = viewingCategory
            })
        end
    end)
})

scope:BindAction("ClaimQuest", function(...)
    Nodes.QUEST_CLAIM:FireServer(...)
end)
scope:BindAction("ClaimQuestCategory", function(...)
    Nodes.QUEST_CLAIM_ALL_CATEGORY:FireServer(...)
end)
scope:BindAction("ClaimQuestCategories", function(...)
    Nodes.QUEST_CLAIM_ALL_CATEGORIES:FireServer(...)
end)
scope:BindAction("ClaimAllQuests", function(...)
    Nodes.QUEST_CLAIM_ALL:FireServer(...)
end)
scope:BindAction("PinQuest", function(...)
    Nodes.QUEST_PIN:FireServer(...)
end)

scope:BindAction("MarkTrialViewed", function(trialUnit: string)
    Nodes.MARK_TRIAL_VIEWED:FireServer(trialUnit)
end)

scope:BindAction("EnterUnitTrial", function(...)
    Nodes.ENTER_UNIT_TRIAL:FireServer(...)
end)

scope:BindAction("ViewQuest", function(category: string, quest: string)
    -- If viewing category is an achievement category, redirect to Achievements menu
    if string.find(category, "Achievement") then
        Actions.ViewAchievement(category, quest)
        return
    end

    if not peek(isEnabled) or (peek(viewingQuest) ~= quest or peek(viewingCategory) ~= category) then
        viewingQuest:set(quest)
        viewingCategory:set(category)
        Actions.ToggleMenu("Quests", true)
    else
        Actions.ToggleMenu("Quests", false)
    end
end)
scope:BindAction("ViewQuestCategory", function(category: string)
    -- If viewing category is an achievement category, redirect to Achievements menu
    if string.find(category, "Achievement") then
        Actions.ViewAchievement(category)
        return
    end

    if not peek(isEnabled) or peek(viewingCategory) ~= category then
        viewingCategory:set(category)
        Actions.ToggleMenu("Quests", true)
    else
        Actions.ToggleMenu("Quests", false)
    end
end)
scope:Observer(isEnabled):onChange(function()
    if not peek(isEnabled) then
        viewingQuest:set(nil)
        viewingCategory:set(nil)
    end
end)
