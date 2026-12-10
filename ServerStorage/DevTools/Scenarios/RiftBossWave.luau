-- Starrk Rift 25-wave mapping on Ricky's player: waves 1-10 once, then 11-25 replay the
-- act so the boss is on wave 25.
local BOSS_MODEL = "Starrk (Boss)"
local EXPECTED_SOURCE = { [1] = 1, [10] = 10, [11] = 1, [15] = 5, [25] = 15 }
local MAX_REPORTED_ERRORS = 25

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function hasBoss(wave: { any }): boolean
    for _, batch in wave do
        if batch.Type == "Boss 2" then
            return true
        end
    end
    return false
end

return function(H: any)
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()

    local success, err = pcall(function()
        endActiveGame(H)
        H.SetData({ "RiftClears" }, nil)
        pcall(H.StartStage, "Rift", "StarrkRift", 1, "Hard")
        local currentGame = H.GetGame()
        H.Check("Rift game started", currentGame ~= nil and currentGame:GetGamemode() == "Rift")
        local voteDeadline = os.clock() + 15
        while os.clock() < voteDeadline and not currentGame.Replica.Data.Active do
            local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
            if votePrompt and votePrompt.Request_Response then
                pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
            end
            task.wait(0.5)
        end
        H.Check("start vote passed", currentGame.Replica.Data.Active == true)
        H.Check("max wave is 25", currentGame:GetMaxWave() == 25, `got {tostring(currentGame:GetMaxWave())}`)
        currentGame:SetBaseHealth(1000000)

        for wave, source in EXPECTED_SOURCE do
            H.Check(
                `wave {wave} plays authored wave {source}`,
                currentGame:GetWaveEnemies(wave) == currentGame.Waves[source]
            )
        end
        H.Check("wave 15 has no boss", not hasBoss(currentGame:GetWaveEnemies(15)))
        H.Check("wave 25 has the boss", hasBoss(currentGame:GetWaveEnemies(25)))
        local bossWaves = {}
        for wave = 1, 25 do
            if hasBoss(currentGame:GetWaveEnemies(wave)) then
                table.insert(bossWaves, wave)
            end
        end
        H.Check(
            "boss appears only on wave 25",
            table.concat(bossWaves, ",") == "25",
            `boss waves: {table.concat(bossWaves, ",")}`
        )

        pcall(H.SetSpeed, 3)
        H.SkipToWave(25)
        local boss = nil
        local deadline = os.clock() + 60
        repeat
            currentGame:SetBaseHealth(1000000)
            for _, enemy in currentGame.Enemies do
                if enemy.Replica and enemy.Replica.Data.ModelName == BOSS_MODEL then
                    boss = enemy
                end
            end
            task.wait(0.25)
        until boss or os.clock() > deadline
        H.Check(`wave 25 spawns {BOSS_MODEL}`, boss ~= nil)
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
    return {
        Summary = H.Summary(),
        ErrorCount = #allErrors,
        Errors = errors,
        Restored = restored
    }
end
