local Rules = {}

Rules.Item = "FourthGate"
Rules.Gamemode = "FourthGate"
Rules.RewardItem = "IchigoVastoItem"
Rules.MapName = "HuecoMundo"
Rules.StageCount = 3
Rules.StageNames = { "Act 1", "Act 2", "Act 3" }
Rules.StagePaths = {
    { 1, 2 },
    { 1, 2, 3 },
    { 1, 2, 3, 4 }
}
-- Final boss per stage. Shared so the client can register and show these enemies.
Rules.Bosses = {
    { ModelName = "Ulquiorra (Boss)", DisplayName = "Black Heart" },
    { ModelName = "Ulquiorra Transformed (Boss)", DisplayName = "Black Heart (Revived)" },
    { ModelName = "Ulquiorra Shiny Transformed (Boss)", DisplayName = "Shiny Black Heart (Revived)" }
}
Rules.ShopPrice = 250
Rules.ShopCurrency = "StarrkRiftCoin"

function Rules.GetStage(parameters: {}): number?
    if parameters.Gamemode ~= Rules.Gamemode or parameters.MapName ~= Rules.MapName then
        return nil
    end
    return table.find(Rules.StageNames, parameters.ActName)
end

function Rules.IsActive(run: any): boolean
    return type(run) == "table" and type(run.Id) == "string" and run.Completed ~= true
end

function Rules.RecordClear(run: {}, runId: string, stage: number): ({}, boolean)
    if not Rules.IsActive(run) or run.Id ~= runId then
        return run, false
    end
    if stage % 1 ~= 0 or stage < 1 or stage > Rules.StageCount then
        return run, false
    end
    local key = tostring(stage)
    if Rules.GetNextStage(run) ~= stage then
        return run, false
    end

    local updated = table.clone(run)
    updated.Clears = table.clone(run.Clears or {})
    updated.Clears[key] = true
    return updated, true
end

function Rules.IsComplete(run: {}): boolean
    for stage = 1, Rules.StageCount do
        if not run.Clears or run.Clears[tostring(stage)] ~= true then
            return false
        end
    end
    return true
end

function Rules.GetNextStage(run: {}): number?
    for stage = 1, Rules.StageCount do
        if not run.Clears or run.Clears[tostring(stage)] ~= true then
            return stage
        end
    end
    return nil
end

-- Stages clear in order. A fully cleared run that is still active is waiting on its
-- reward, so any gate stage can retry the grant.
function Rules.CanProgress(run: any, stage: number): boolean
    if not Rules.IsActive(run) then
        return false
    end
    local nextStage = Rules.GetNextStage(run)
    return nextStage == nil or nextStage == stage
end

function Rules.GetClearCount(run: {}): number
    local count = 0
    for stage = 1, Rules.StageCount do
        if run.Clears and run.Clears[tostring(stage)] == true then
            count += 1
        end
    end
    return count
end

-- The lobby shortcut follows the same ordered stages as encounter progress.
function Rules.GetQueueData(run: any): {}?
    if not Rules.IsActive(run) then
        return nil
    end
    local stage = Rules.GetNextStage(run) or 1
    return {
        Gamemode = Rules.Gamemode,
        MapName = Rules.MapName,
        ActName = Rules.StageNames[stage],
        Difficulty = "Hard"
    }
end

-- Shared by lobby authorization and the gameplay mode; the host owns entry.
function Rules.VerifyAccess(parameters: {}, playerData: {}?): (boolean, string?)
    local stage = Rules.GetStage(parameters)
    if not stage or parameters.Difficulty ~= "Hard" then
        return false, "Invalid 4th Gate stage."
    end
    local activations = playerData and playerData.ItemActivations
    local run = activations and activations[Rules.Item]
    if not Rules.CanProgress(run, stage) then
        return false, "Activate a 4th Gate and select its current stage."
    end
    return true
end

return Rules
