local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local QuestInfoProcessor = require(Package.Components.Processors.QuestInfo)
local Components = {
    QuestInfoProcessor = QuestInfoProcessor,
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

export type Properties = {
    Category: Fusion.UsedAs<string?>,
    Quest: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>?,
    Info: Fusion.UsedAs<{}>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local questInfoStates = scope:QuestInfoProcessor(props)
    local categoryQuestData = scope:KeyOf(Dependencies.QuestData, props.Category, "Quests")
    local questData = scope:Fallback(props.Data, scope:KeyOf(categoryQuestData, props.Quest))
    local objectives =
        scope:Fallback(scope:KeyOf(questData, "Objectives"), questInfoStates.Objectives) :: Fusion.UsedAs<{ [string]: QuestInfoProcessor.ObjectiveInfo }>
    local objectiveProgress = scope:KeyOf(questData, "ObjectiveProgress")
    local pinTime = scope:KeyOf(questData, "Pinned")

    -- Description
    local primaryObjectiveName = scope:Output(next, objectives)
    local primaryObjectiveInfo = scope:KeyOf(objectives, primaryObjectiveName)
    local primaryProgress = scope:KeyOf(objectiveProgress, primaryObjectiveName)
    local primaryGoal = scope:KeyOf(primaryObjectiveInfo, "Goal")

    local generatedDescription = scope:Computed(function(use, scope: typeof(scope))
        local objectives = use(objectives)
        local count = 0

        for _ in objectives do
            count += 1
        end
        if count == 1 then
            local _, objectiveInfo = next(objectives)
            return objectiveInfo.Description
        else
            return `Complete all {count} quest objectives to complete this quest!`
        end
    end)
    local _description = scope:Fallback(questInfoStates.RawDescription, generatedDescription)
    local formattedDescription = scope:Computed(function(use)
        local primaryObjectiveInfo = use(primaryObjectiveInfo) or {}
        local rawDescription = use(questInfoStates.RawDescription)
        if rawDescription then
            local primaryProgress = use(primaryProgress)
            return Actions.FormatQuestDescription(rawDescription, primaryObjectiveInfo, primaryProgress)
        end
        local generatedDescription = use(generatedDescription)
        local objectiveCount = 0
        for _ in use(objectives) or {} do
            objectiveCount += 1
        end
        local progress = if objectiveCount == 1 then use(primaryProgress) else nil
        return Actions.FormatQuestDescription(generatedDescription, primaryObjectiveInfo, progress)
    end)

    -- Prerequisites
    local prerequisiteCompletion = scope:ForPairs(
        scope:StableKeys(questInfoStates.Prerequisites),
        function(use, scope: typeof(scope), index: number)
            local requiredQuest = scope:KeyOf(questInfoStates.Prerequisites, index)
            return index, scope:KeyOf(categoryQuestData, requiredQuest, "Claimed")
        end
    )
    local isLocked = scope:Computed(function(use, scope: typeof(scope))
        local prerequisiteCompletion = use(prerequisiteCompletion) or {}

        for _, isClaimed in prerequisiteCompletion do
            if not use(isClaimed) then
                return true
            end
        end
        return false
    end)

    -- Claimable
    local isCompleted = scope:KeyOf(questData, "Completed")
    local isClaimed = scope:KeyOf(questData, "Claimed")
    local isClaimable = scope:Computed(function(use, scope: typeof(scope))
        return use(questInfoStates.ClaimAllowed) ~= false
            and use(isCompleted)
            and not use(isClaimed)
            and not use(isLocked)
    end)

    return Utils.merge(questInfoStates, {
        Data = questData,
        HasQuest = scope:And(
            questInfoStates.HasQuest,
            scope:Or(scope:Not(questInfoStates.IsDataRequired), scope:IsValid(questData))
        ),

        Category = props.Category,
        CategoryStates = scope:QuestCategoryProcessor({
            Category = props.Category
        }),
        Description = formattedDescription,
        HasDescription = scope:IsValid(formattedDescription, "string"),

        Objectives = objectives,
        ObjectiveProgress = objectiveProgress,
        PrimaryObjective = primaryObjectiveInfo,
        PrimaryProgress = primaryProgress,
        PrimaryGoal = primaryGoal,
        Completed = scope:KeyOf(questData, "Completed"),
        Claimed = scope:KeyOf(questData, "Claimed"),
        Claimable = isClaimable,
        Pinned = scope:IsValid(pinTime, "number"),
        PinTime = pinTime,
        PrerequisiteCompletion = prerequisiteCompletion,
        Locked = isLocked
    })
end
export type State = typeof(processor())

return processor
