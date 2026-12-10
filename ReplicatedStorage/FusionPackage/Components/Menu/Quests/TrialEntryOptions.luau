local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

-- Shared by the trial details and entry confirmation.
return function(scope: Fusion.Scope, trialUnit: Fusion.UsedAs<string>)
    local scope = Fusion.innerScope(scope, Fusion, State)
    return scope:Computed(function(use)
        local trialUnit = use(trialUnit)
        local trials = Dependencies.Information.UnitTrials
        local mapData = trials:GetTrialMapData(trialUnit) or {}
        local ownedUnits = use(Dependencies.UnitData) or {}
        local questData = use(Dependencies.QuestData) or {}
        local unitCategory = use(questData.Unit) or {}
        local unitQuests = use(unitCategory.Quests) or {}
        local categoryInfo = Dependencies.Information.Quests:GetCategoryInfo("Unit") or {}
        local output = {}

        for _, option in trials:GetTrialOptions(mapData.ParentTrialUnit or trialUnit) do
            local entry = table.clone(option)
            entry.Available = entry.Enabled ~= false
            for _, requiredUnit in trials:GetRequiredUnits(entry.TrialUnit) do
                if not entry.Available then
                    break
                end
                local ownsRequiredUnit = false
                for _, unitState in ownedUnits do
                    local unit = use(unitState) or {}
                    if use(unit.Asset) == requiredUnit then
                        ownsRequiredUnit = true
                        break
                    end
                end
                if not ownsRequiredUnit then
                    local requiredInfo = Dependencies.Information:GetAsset(requiredUnit) or {}
                    entry.Available = false
                    entry.UnavailableMessage = `Requires {requiredInfo.DisplayName or requiredUnit}`
                end
            end
            local hasQuest = use(unitQuests[entry.TrialUnit]) ~= nil
                or (
                    not categoryInfo.DataRequired
                    and Dependencies.Information.Quests:GetQuestInfo("Unit", entry.TrialUnit) ~= nil
                )
            if entry.Available and entry.RequiresQuest and not hasQuest then
                entry.Available = false
                entry.UnavailableMessage = "Trial quest required"
            end
            table.insert(output, entry)
        end
        return output
    end)
end
