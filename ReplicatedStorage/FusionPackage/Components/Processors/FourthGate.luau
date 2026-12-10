local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Rules = require(ReplicatedStorage.Shared.FourthGateRules)

-- Player views select scalar leaves only, so the run is rebuilt from its fields.
local RunPaths = { "Id", "Completed" }
for stage = 1, Rules.StageCount do
    table.insert(RunPaths, `Clears.{stage}`)
end

local function buildRun(id: string?, completed: boolean?, ...: boolean?): {}?
    if id == nil then
        return nil
    end

    local clearValues = table.pack(...)
    local clears = {}
    for stage = 1, Rules.StageCount do
        if clearValues[stage] == true then
            clears[tostring(stage)] = true
        end
    end
    return table.freeze({
        Id = id,
        Completed = completed,
        Clears = clears
    })
end

-- The local player's 4th Gate run and its progress.
local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State)
    local view = ClientData.Player:View(scope, { "ItemActivations", Rules.Item })

    local run = view:Select(RunPaths, buildRun)
    local isActive = scope:Computed(function(use)
        return Rules.IsActive(use(run))
    end)
    local clearCount = scope:Computed(function(use)
        local run = use(run)
        return if run then Rules.GetClearCount(run) else 0
    end)
    local nextStage = scope:Computed(function(use)
        local run = use(run)
        return if Rules.IsActive(run) then Rules.GetNextStage(run) else nil
    end)

    return {
        Run = run,
        IsActive = isActive,
        ClearCount = clearCount,
        NextStage = nextStage
    }
end

export type State = typeof(processor())
return processor
