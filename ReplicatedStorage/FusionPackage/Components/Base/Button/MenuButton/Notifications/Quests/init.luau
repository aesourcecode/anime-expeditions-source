local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    AchievementNotificationHandler = require(script.Achievements),
    QuestNotificationHandler = require(script.Quests)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:Or(scope:QuestNotificationHandler(), scope:AchievementNotificationHandler())
end
