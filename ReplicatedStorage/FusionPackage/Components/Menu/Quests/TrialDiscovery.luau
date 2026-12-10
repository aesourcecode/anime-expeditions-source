-- Discovery only. TrialEntry and the server still validate entry requirements.
local TrialDiscovery = {}

function TrialDiscovery.GetTrialQuests(information, quests)
    local output = {}
    for questName, questInfo in quests do
        if (questInfo.Update or 0) > information.Update then
            continue
        end
        for _, objective in questInfo.Objectives or {} do
            if objective.Type ~= "FinishMap" then
                continue
            end
            for _, condition in objective.Conditions or {} do
                if condition.ValueName ~= "TrialUnit" then
                    continue
                end
                local trialInfo = information.UnitTrials:GetTrialInfo(condition.Value) or {}
                if trialInfo.IsSpecialEntry then
                    continue
                end
                output[condition.Value] = questName
            end
        end
    end
    return output
end

function TrialDiscovery.GetNewTrials(information)
    local quests = information.Quests.Quests.Unit or {}
    local regularTrials = TrialDiscovery.GetTrialQuests(information, quests)
    local output = {}
    for trialUnit, mapInfo in information.Maps.MapData.Trial or {} do
        local trialInfo = information.UnitTrials:GetTrialInfo(trialUnit)
        if not trialInfo or trialInfo.Enabled == false then
            continue
        end
        if not regularTrials[trialUnit] and trialInfo.ShowInTrialList ~= true then
            continue
        end
        if mapInfo.Update ~= nil and mapInfo.Update == information.Update then
            output[trialUnit] = true
        end
    end
    return output
end

function TrialDiscovery.GetEntries(information, parentTrials, unitData, questData, searchText, readValue)
    local use = readValue or function(value)
        return value
    end
    local trials = information.UnitTrials
    local entries, seen, owned = {}, {}, {}
    local unitCategory = use(questData.Unit) or {}
    local unitQuests = use(unitCategory.Quests) or {}
    local categoryInfo = information.Quests:GetCategoryInfo("Unit") or {}
    local query = (searchText or ""):lower():match("^%s*(.-)%s*$")
    for _, unitState in unitData do
        local unit = use(unitState) or {}
        local asset = use(unit.Asset)
        if asset then
            owned[asset] = true
        end
    end

    local function add(option, parentTrial, ordinal)
        if option.ShowInTrialList ~= true or parentTrials[option.TrialUnit] then
            return
        end
        if seen[option.TrialUnit] or option.Enabled == false then
            return
        end
        -- The server already filters the replicated trial catalog, including
        -- future-access testers.
        seen[option.TrialUnit] = true
        local entry = table.clone(option)
        local parentInfo = parentTrial and information:GetAsset(parentTrial) or {}
        entry.ParentName = parentInfo and parentInfo.DisplayName
        local info = trials:GetTrialInfo(option.TrialUnit) or {}
        local team = info.TeamPreset or {}
        local featured = team["1"] or team[1] or {}
        entry.FeaturedEquipment = option.FeaturedEquipment or info.FeaturedEquipment
        entry.PortraitAsset = entry.FeaturedEquipment
            or info.PortraitAsset
            or option.RequiredUnit
            or featured.Asset
            or parentTrial
            or option.TrialUnit
        entry.Ordinal = ordinal
        local featuredInfo = entry.FeaturedEquipment and information:GetAsset(entry.FeaturedEquipment) or {}
        local searchable = (`{entry.DisplayName} {entry.ParentName or ""} {featuredInfo.DisplayName or ""}`):lower()
        if query ~= "" and not searchable:find(query, 1, true) then
            return
        end
        local missingUnit
        for _, requiredUnit in trials:GetRequiredUnits(option.TrialUnit) do
            if not owned[requiredUnit] then
                missingUnit = requiredUnit
                break
            end
        end
        if missingUnit then
            local requiredInfo = information:GetAsset(missingUnit) or {}
            entry.UnavailableMessage = `Requires {requiredInfo.DisplayName or missingUnit}`
        elseif
            option.RequiresQuest
            and not use(unitQuests[option.TrialUnit])
            and (categoryInfo.DataRequired or not information.Quests:GetQuestInfo("Unit", option.TrialUnit))
        then
            entry.UnavailableMessage = "Trial quest required"
        else
            entry.UnavailableMessage = nil
        end
        entry.Available = entry.UnavailableMessage == nil
        table.insert(entries, entry)
    end

    for parentTrial in parentTrials do
        for index, option in trials:GetTrialOptions(parentTrial) do
            if option.TrialUnit ~= parentTrial then
                add(option, parentTrial, index)
            end
        end
    end
    for _, option in trials:GetSpecialTrialOptions() do
        add(option, nil, 1)
    end
    table.sort(entries, function(a, b)
        if (a.Update or 0) ~= (b.Update or 0) then
            return (a.Update or 0) > (b.Update or 0)
        end
        return a.TrialUnit < b.TrialUnit
    end)
    return entries
end

return table.freeze(TrialDiscovery)
