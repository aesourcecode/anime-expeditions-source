-- Story-only state transitions. This module never imports Actions, Nodes, or Dependencies
-- and never mutates player data or the input fixture.
local Reducer = {}

function Reducer.Copy(value)
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for key, entry in value do
        result[key] = Reducer.Copy(entry)
    end

    return result
end

function Reducer.Apply(name, original, action, payload)
    local data = Reducer.Copy(original)
    local payload = payload or {}
    local message = action
    if name == "Quests" then
        for _, quest in data.Quests or {} do
            if action == "ClaimAllQuests" or (action == "ClaimQuest" and quest.Id == payload.Id) then
                if quest.Progress >= quest.Goal and not quest.Claimed then
                    quest.Claimed = true
                end
            elseif action == "PinQuest" and quest.Id == payload.Id then
                quest.Pinned = payload.Pinned
            end
        end
    elseif name == "Equipment" then
        for _, entry in data.Entries or {} do
            if entry.Id == payload.Id then
                if action == "EquipItem" then
                    entry.Equipped = true
                elseif action == "EnhanceItem" then
                    entry.Stats = { { "Damage", "+12%" }, { "Range", "+6%" }, { "Enhancement", "Level 1" } }
                end
            end
        end
    elseif name == "Crafting" and action == "Craft" then
        for _, recipe in data.Recipes or {} do
            if recipe.Id ~= payload.Id then
                continue
            end
            local count = payload.Amount
            if type(count) ~= "number" or count < 1 or count ~= math.floor(count) then
                return data, "Invalid craft amount"
            end
            for _, requirement in recipe.Requirements do
                if requirement.Owned < requirement.Amount * count then
                    return data, "Not enough materials"
                end
            end
            for _, requirement in recipe.Requirements do
                requirement.Owned -= requirement.Amount * count
            end
            message = `Crafted {count} item(s)`
        end
    elseif name == "Battlepass" then
        if action == "UnlockPremium" then
            data.Premium = true
            message = "Premium unlocked in this story"
        elseif action == "BuyLevels" then
            data.Level = math.min(data.Maximum, data.Level + 1)
        end
        if action == "ClaimAllBattlepassRewards" or action == "ClaimBattlepassReward" then
            for _, level in data.Levels do
                if level.Level > data.Level then
                    continue
                end
                for _, tier in { "Free", "Premium" } do
                    if tier == "Premium" and not data.Premium then
                        continue
                    end
                    if
                        action == "ClaimAllBattlepassRewards" or (payload.Level == level.Level and payload.Tier == tier)
                    then
                        level[tier .. "Claimed"] = true
                    end
                end
            end
        end
    elseif name == "HeadlinerHunt" and action == "ClaimHeadliner" then
        for _, target in data.Targets do
            if target.Id == payload.Id and not target.Locked and target.Level >= target.Goal then
                target.Claimed = true
            end
        end
    elseif name == "GuildOperations" and action == "ClaimGuildContract" then
        for _, contract in data.Contracts do
            if contract.Id == payload.Id and contract.Progress >= contract.Goal then
                contract.Claimed = true
            end
        end
    elseif name == "ExpeditionPlanner" then
        if action == "StartExpedition" and data.CanStart and #data.Team > 0 then
            data.Started = true
        elseif action == "EditTeam" then
            data.Team = if #data.Team > 3
                then { data.Team[1], data.Team[2], data.Team[3] }
                else {
                    { Asset = "Benimaru" },
                    { Asset = "Sho" },
                    { Asset = "Burns" },
                    { Asset = "Sho" },
                    { Asset = "Benimaru" },
                    { Asset = "Burns" }
                }
        end
    elseif name == "UnitMastery" and action == "UnlockMastery" then
        for _, path in data.Paths do
            for index, node in path.Nodes do
                if node.Id == payload.Id and path.Id == payload.Path and not node.Unlocked then
                    local previous = path.Nodes[index - 1]
                    if
                        data.Points >= node.Cost
                        and data.Level >= node.RequiredLevel
                        and (not previous or previous.Unlocked)
                    then
                        data.Points -= node.Cost
                        node.Unlocked = true
                        message = node.Name .. " unlocked"
                    end
                end
            end
        end
    end

    return data, message
end

return Reducer
