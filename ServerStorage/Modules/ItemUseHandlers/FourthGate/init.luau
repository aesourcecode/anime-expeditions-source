local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local Content = require(script.Content)

local FourthGate = {}
local locks = setmetatable({}, { __mode = "k" })
local SOURCE = { SourceType = "Gameplay", SourceSku = "FourthGate" }

local function getRun(playerClass)
    return playerClass:Get({ "ItemActivations", Rules.Item })
end

local function setRun(playerClass, run)
    local activations = table.clone(playerClass:Get({ "ItemActivations" }) or {})
    activations[Rules.Item] = run
    playerClass:Set({ "ItemActivations" }, activations)
end

local function isConfigured(): boolean
    if type(Content.Reward) ~= "string" or Information:GetAssetType(Content.Reward) ~= "Item" then
        return false
    end
    local assets = ServerStorage:FindFirstChild("Assets")
    local enemies = assets and assets:FindFirstChild("Enemies")
    if not enemies then
        return false
    end
    for stage = 1, Rules.StageCount do
        local boss = Content.Bosses[stage]
        if not boss or type(boss.ModelName) ~= "string" then
            return false
        end
        local model = enemies:FindFirstChild(boss.ModelName, true)
        if not model or not model:IsA("Model") or not model.PrimaryPart then
            return false
        end
    end
    return true
end

FourthGate.IsConfigured = isConfigured

function FourthGate.Use(playerClass)
    if locks[playerClass] then
        return
    end
    if playerClass:IsInGamePlace() or playerClass:IsInGame() or playerClass:IsInAFKChamber() then
        playerClass:SendWarning("Activate the 4th Gate in the lobby.")
        return
    end
    if Rules.IsActive(getRun(playerClass)) then
        Nodes.PROMPT_FOURTH_GATE:FireClient(playerClass.Player, getRun(playerClass))
        return true
    end
    if not isConfigured() then
        warn(
            `[FourthGate] {playerClass.Player.Name} tried to activate it, but the reward item or boss models are not configured`
        )
        playerClass:SendWarning("4th Gate unavailable. Your item was not used.")
        return
    end

    locks[playerClass] = true
    local success, result = pcall(function()
        if not playerClass:TryRemoveItem(Rules.Item, 1, SOURCE) then
            return false
        end
        setRun(playerClass, { Id = HttpService:GenerateGUID(false), Clears = {}, ActivatedAt = os.time() })
        playerClass:SendSuccess("4th Gate activated.")
        Nodes.PROMPT_FOURTH_GATE:FireClient(playerClass.Player, getRun(playerClass))
        return true
    end)
    locks[playerClass] = nil
    if not success then
        error(result)
    end
    return result
end

local function getStageName(stage: number?): string
    return if stage then `Hollow Desert {Rules.StageNames[stage]}` else "none"
end

-- Tell players with an active run when this match won't add to their 4th Gate.
local function notifyNoProgress(gameClass, stage: number, runs: { [string]: string }, hostMissing: boolean)
    for player, gamePlayer in gameClass.GamePlayers do
        local run = getRun(gamePlayer.PlayerClass)
        if runs[tostring(player.UserId)] or not Rules.IsActive(run) then
            continue
        end
        local message = if not Rules.CanProgress(run, stage)
            then `No 4th Gate progress this run. Next: {getStageName(Rules.GetNextStage(run))}.`
            elseif hostMissing then "No 4th Gate progress: the host needs this stage active."
            else "This run won't progress your 4th Gate."
        gamePlayer.PlayerClass:SendDefault(message)
    end
end

function FourthGate.Begin(gameClass, restored)
    local stage = Rules.GetStage(gameClass:GetParameters())
    if not stage then
        return nil
    end
    -- Match creation can run before the host's GamePlayer has finished loading.
    local hostGamePlayer = gameClass:WaitForHostGamePlayer()
    local host = hostGamePlayer and hostGamePlayer.PlayerClass
    local restoring = type(restored) == "table" and restored.Stage == stage and type(restored.Runs) == "table"
    if not restoring and (not host or not Rules.CanProgress(getRun(host), stage)) then
        notifyNoProgress(gameClass, stage, {}, true)
        return nil
    end

    local runs = {}
    for player, gamePlayer in gameClass.GamePlayers do
        local run = getRun(gamePlayer.PlayerClass)
        local userId = tostring(player.UserId)
        if Rules.CanProgress(run, stage) and (not restoring or restored.Runs[userId] == run.Id) then
            runs[userId] = run.Id
        end
    end
    -- A rejoin snapshot cannot grant an activation to a newly joining player.
    if restoring and next(runs) == nil then
        return nil
    end
    if not isConfigured() then
        warn("[FourthGate] Encounter unavailable: check the reward item and boss models")
        for player, gamePlayer in gameClass.GamePlayers do
            if runs[tostring(player.UserId)] then
                gamePlayer.PlayerClass:SendWarning(
                    "4th Gate could not load. This run will not count; your activation is still saved."
                )
            end
        end
        return nil
    end
    local state = { Stage = stage, Runs = runs }
    gameClass.Replica:Set({ "EncounterName" }, "4th Gate")
    gameClass.Replica:Set({ "EncounterStage" }, stage)
    gameClass.Replica:Set({ "EncounterStageCount" }, Rules.StageCount)
    for player, gamePlayer in gameClass.GamePlayers do
        if runs[tostring(player.UserId)] then
            gamePlayer.PlayerClass:SendDefault("4th Gate active for this run.")
        elseif not Rules.IsActive(getRun(gamePlayer.PlayerClass)) then
            gamePlayer.PlayerClass:SendDefault("4th Gate rewards require your own activation.")
        end
    end
    notifyNoProgress(gameClass, stage, runs, false)
    return state
end

function FourthGate.Transform(gameClass, state, mapData, actData)
    -- Bosses and waves are authored in Maps.FourthGate; no Story transformation.
    return mapData, actData
end

function FourthGate.Reward(gameClass, state, player, isVictory)
    if not isVictory or Rules.GetStage(gameClass:GetParameters()) ~= state.Stage then
        return {}
    end
    local runId = state.Runs[tostring(player.UserId)]
    if not runId then
        return {}
    end
    local gamePlayer = gameClass:GetGamePlayer(player)
    local playerClass = gamePlayer and gamePlayer.PlayerClass
    if not playerClass or locks[playerClass] then
        return {}
    end
    local run = getRun(playerClass)
    if not Rules.IsActive(run) or run.Id ~= runId then
        return {}
    end

    locks[playerClass] = true
    local success, result = pcall(function()
        local updated, changed = Rules.RecordClear(run, runId, state.Stage)
        if changed then
            setRun(playerClass, updated)
        end
        if not Rules.IsComplete(updated) then
            if changed then
                playerClass:SendSuccess(
                    `4th Gate: {Rules.GetClearCount(updated)}/3 stages cleared. Next: {getStageName(
                        Rules.GetNextStage(updated)
                    )}.`
                )
            end
            return {}
        end

        -- AddItem returns the granted amount, or nil when nothing was granted. The amount
        -- is written with a short deferred set and Completed is saved right after in this
        -- same non-yielding call. A failed grant leaves the run active so the next gate
        -- win retries it.
        local amount = playerClass:AddItem(Content.Reward, 1, nil, SOURCE)
        if type(amount) ~= "number" or amount < 1 then
            playerClass:SendWarning(
                "4th Gate complete. Free inventory space, then win a gate stage to receive your reward."
            )
            return {}
        end
        local completed = table.clone(updated)
        completed.Completed = true
        completed.CompletedAt = os.time()
        setRun(playerClass, completed)
        playerClass:SendSuccess("4th Gate complete! Evolution item received.")
        return { { Asset = Content.Reward, Amount = 1 } }
    end)
    locks[playerClass] = nil
    if not success then
        error(result)
    end
    return result
end

return FourthGate
