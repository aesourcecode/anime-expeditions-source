local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Achievements = require(FusionPackage.Components.Menu.Achievements)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewingQuest, viewingCategory = scope:Value(), scope:Value()
Nodes.REGISTER_MENU:InvokeSelf("Achievements", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Achievements",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Achievements({
                SelectedQuest = viewingQuest,
                SelectedCategory = viewingCategory
            })
        end
    end)
})

scope:BindAction("ViewAchievement", function(category: string, quest: string)
    if not peek(isEnabled) or (peek(viewingQuest) ~= quest or peek(viewingCategory) ~= category) then
        viewingQuest:set(quest)
        viewingCategory:set(category)
        Actions.ToggleMenu("Achievements", true)
    else
        Actions.ToggleMenu("Achievements", false)
    end
end)
scope:BindAction("ClaimAchievementCategory", function(category: string)
    Nodes.QUEST_CLAIM_CATEGORY:FireServer(category)
end)
scope:Observer(isEnabled):onChange(function()
    if not peek(isEnabled) then
        viewingQuest:set(nil)
        viewingCategory:set(nil)
    end
end)
