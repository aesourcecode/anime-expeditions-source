-- 4th Gate end-to-end check on Ricky's player. Restores his data from a snapshot
-- afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Rules = require(ReplicatedStorage.Shared.FourthGateRules) :: any
local Content = require(ServerStorage.Modules.ItemUseHandlers.FourthGate.Content) :: any

local MAP = "HuecoMundo"
local MAX_REPORTED_ERRORS = 25

local function getRun(H: any): any
    return H.GetData({ "ItemActivations", Rules.Item })
end

local function clearRun(H: any)
    local activations = table.clone(H.GetData({ "ItemActivations" }) or {})
    activations[Rules.Item] = nil
    H.SetData({ "ItemActivations" }, activations)
end

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

-- The final wave holds exactly one boss, using this stage's 4th Gate model.
local function hasGateBoss(currentGame: any, stage: number): boolean
    local waves = currentGame.Waves
    local finalWave = waves and waves[#waves]
    if not finalWave then
        return false
    end
    local bossCount = 0
    local modelMatches = false
    for _, batch in finalWave do
        if type(batch.Type) == "string" and string.match(batch.Type, "^Boss") then
            bossCount += batch.Count or 1
            local enemyTypes = currentGame.MapData and currentGame.MapData.EnemyTypes
            local info = enemyTypes and enemyTypes[batch.Type]
            modelMatches = info ~= nil and info.ModelName == Content.Bosses[stage].ModelName
        end
    end
    return bossCount == 1 and modelMatches
end

-- Starts one stage and forces a win. Returns whether the 4th Gate encounter was applied.
local function playStage(H: any, gamemode: string, act: number?, stage: number, label: string): boolean
    endActiveGame(H)
    local currentGame = H.StartStage(gamemode, MAP, act)
    task.wait(1)
    local extensions = currentGame.EncounterExtensions
    local extension = extensions and extensions.FourthGate
    if extension then
        H.Check(`{label}: final boss is the gate boss`, hasGateBoss(currentGame, stage))
        H.Check(
            `{label}: independent scaling loaded`,
            currentGame.Scaling ~= nil and extension.State.HealthMultiplier == nil
        )
    end
    H.WinNow()
    task.wait(1)
    return extension ~= nil
end

return function(H: any)
    local player = H.GetPlayer()
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()

    local success, err = pcall(function()
        clearRun(H)
        local itemsBefore = H.GetItemAmount(Rules.Item)
        local rewardBefore = H.GetItemAmount(Content.Reward)

        H.Check("GiveItem grants one FourthGate", H.GiveItem(Rules.Item, 1) == 1)
        task.wait(0.3)
        H.UseItem(Rules.Item)
        task.wait(0.3)
        local run = getRun(H)
        H.Check("Use starts an active run with no clears", Rules.IsActive(run) and Rules.GetClearCount(run) == 0)
        H.Check("Use consumes the item", H.GetItemAmount(Rules.Item) == itemsBefore)

        local since = H.Mark()
        H.Check("Act 2 first: encounter not applied", not playStage(H, "Story", 2, 2, "Act 2 first"))
        H.Check("Act 2 first: no clear recorded", Rules.GetClearCount(getRun(H)) == 0)

        local stages = {
            { Gamemode = Rules.Gamemode, Act = 1, Stage = 1, Label = "Act 1", Next = "Next: Hollow Desert Act 2" },
            { Gamemode = Rules.Gamemode, Act = 2, Stage = 2, Label = "Act 2", Next = "Next: Hollow Desert Act 3" }
        }
        for _, info in stages do
            since = H.Mark()
            H.Check(`{info.Label}: encounter applied`, playStage(H, info.Gamemode, info.Act, info.Stage, info.Label))
            local clears = getRun(H).Clears or {}
            H.Check(`{info.Label}: clear recorded`, clears[tostring(info.Stage)] == true)
            H.Check(`{info.Label}: message names the next stage`, #H.GetNotifications(since, info.Next) > 0)
        end

        since = H.Mark()
        H.Check("Mastery: encounter applied", playStage(H, Rules.Gamemode, 3, 3, "Act 3"))
        task.wait(0.5)
        run = getRun(H)
        H.Check("Mastery: run completed", run ~= nil and run.Completed == true)
        H.Check(`Mastery: {Content.Reward} awarded`, H.GetItemAmount(Content.Reward) == rewardBefore + 1)
        H.Check("Mastery: completion message", #H.GetNotifications(since, "4th Gate complete!") > 0)

        local view = H.RunCmdr(`fourthgate-view {player.Name}`)
        H.Check("fourthgate-view shows the completed run", string.find(view, "Completed: true", 1, true) ~= nil, view)
        local reset = H.RunCmdr(`fourthgate-reset {player.Name}`)
        H.Check("fourthgate-reset succeeds", reset == "success", reset)
        H.Check("run is gone after reset", getRun(H) == nil)

        for _, tag in { "[FourthGate]", "[EncounterExtensions]" } do
            local errors = H.GetErrors(mark, tag)
            H.Check(`no {tag} warnings or errors`, #errors == 0, if errors[1] then errors[1].Message else nil)
        end
    end)
    if not success then
        H.Check("scenario ran without throwing", false, tostring(err))
    end

    H.StopCapture()
    pcall(endActiveGame, H)
    local restored = H.RestoreData(snapshot)
    local remaining = H.DiffData(snapshot)
    H.Check(
        "data restored to the snapshot",
        #remaining == 0,
        `restored: {table.concat(restored, ", ")}; still different: {table.concat(remaining, ", ")}`
    )

    local errors = {}
    local allErrors = H.GetErrors(mark)
    for index, entry in allErrors do
        if index > MAX_REPORTED_ERRORS then
            break
        end
        table.insert(errors, `{entry.Type}: {entry.Message}`)
    end
    local notifications = {}
    for _, entry in H.GetNotifications(0) do
        table.insert(notifications, `{entry.Kind}: {entry.Message}`)
    end
    return {
        Summary = H.Summary(),
        ErrorCount = #allErrors,
        Errors = errors,
        Notifications = notifications,
        Restored = restored
    }
end
