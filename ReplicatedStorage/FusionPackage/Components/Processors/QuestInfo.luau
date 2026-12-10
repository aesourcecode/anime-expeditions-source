local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Category: Fusion.UsedAs<string?>,
    Quest: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>?,
    Info: Fusion.UsedAs<{}>?,
    [any]: any
}
export type ObjectiveInfo = {
    Type: string,
    Description: string?,
    Goal: number,

    Gamemode: string?,
    MapName: string?,
    ActName: string?,

    MaxPlayers: number?,
    MinPlayers: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local questInfo =
        scope:Fallback(props.Info, scope:KeyOf(Dependencies.Quests, "Quests", props.Category, props.Quest))
    local objectives =
        scope:Fallback(scope:KeyOf(questInfo, "Objectives"), {}) :: Fusion.UsedAs<{ [string]: ObjectiveInfo }>
    local questDescription = scope:KeyOf(questInfo, "Description")
    local categoryInfo = scope:KeyOf(Dependencies.Quests, "Categories", props.Category)

    local primaryObjective = scope:KeyOf(objectives, scope:Output(next, objectives))
    local formattedDescription = scope:Output(Actions.FormatQuestDescription, questDescription, primaryObjective)

    local generatedDescription = scope:Computed(function(use, scope: typeof(scope))
        local objectives = use(objectives)
        local count = 0

        for _ in objectives do
            count += 1
        end
        if count == 1 then
            local _, objectiveInfo: ObjectiveInfo = next(objectives)
            return objectiveInfo.Description
        else
            return `Complete all {count} quest objectives to complete this quest!`
        end
    end)
    local description = scope:Fallback(formattedDescription, generatedDescription)

    -- Guide
    local guideInfo = scope:KeyOf(questInfo, "Guide")
    local guideAction = scope:KeyOf(guideInfo, "Action")
    local actionArguments = scope:KeyOf(guideInfo, "Arguments")
    local hasGuideAction = scope:IsValid(guideAction)

    return {
        Quest = props.Quest,
        Info = questInfo,
        CategoryInfo = categoryInfo,
        HasQuest = scope:IsValid(questInfo),
        DisplayName = scope:KeyOf(questInfo, "DisplayName"),
        Description = scope:Fallback(formattedDescription, generatedDescription),
        RawDescription = questDescription,
        HasDescription = scope:IsValid(description, "string"),
        Gradient = scope:Fallback(
            scope:KeyOf(categoryInfo, "Gradient"),
            scope:Switch(props.Category)(Constants.QuestGradients)
        ),

        Objectives = objectives,
        PrimaryObjective = primaryObjective,
        Rewards = scope:KeyOf(questInfo, "Rewards") :: Fusion.For<number, Types.RewardEntry>,
        Repeatable = scope:KeyOf(questInfo, "Repeatable"),
        Prerequisites = scope:KeyOf(questInfo, "Prerequisites"),
        ClaimAllowed = scope:KeyOf(categoryInfo, "ClaimAllowed"),
        PinDisabled = scope:KeyOf(categoryInfo, "PinDisabled"),
        HideFromMenu = scope:KeyOf(categoryInfo, "HideFromMenu"),
        IsAchievement = scope:KeyOf(categoryInfo, "IsAchievement"),
        IsDataRequired = scope:KeyOf(categoryInfo, "DataRequired"),

        GuideAction = guideAction,
        GuideArguments = actionArguments,
        HasGuideAction = hasGuideAction
    }
end
