-- Starrk Rift gates and path routing on Ricky's player. Restores his data from a snapshot
-- afterwards.
local ROUTE_PATHS = { 1, 2, 3, 4, 5, 6 }
local GATE_PATHS = { 7, 8, 9, 10 }
local FOLLOW_TIMEOUT = 90
local MAX_REPORTED_ERRORS = 25

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function isAlive(enemy: any): boolean
    return enemy ~= nil
        and next(enemy) ~= nil
        and enemy.Replica ~= nil
        and enemy.Replica:IsActive()
        and not enemy.Replica.Data.Finished
end

local function findEnemyOnPath(currentGame: any, pathIndex: number, timeout: number): any
    local deadline = os.clock() + timeout
    repeat
        for _, enemy in currentGame.Enemies do
            if isAlive(enemy) and enemy:GetPathIndex() == pathIndex and (enemy:GetWaypointIndex() or 1) <= 2 then
                return enemy
            end
        end
        task.wait(0.25)
    until os.clock() > deadline
    return nil
end

-- Follows one enemy and returns the paths it walked, in order.
local function followEnemy(currentGame: any, enemy: any, untilPath: number): { number }
    local walked = { enemy:GetPathIndex() }
    local deadline = os.clock() + FOLLOW_TIMEOUT
    while isAlive(enemy) and os.clock() < deadline do
        currentGame:SetBaseHealth(1000000)
        local pathIndex = enemy:GetPathIndex()
        if pathIndex ~= walked[#walked] then
            table.insert(walked, pathIndex)
            if pathIndex == untilPath then
                break
            end
        end
        task.wait(0.1)
    end
    return walked
end

local function keepsMoving(enemy: any): boolean
    if not isAlive(enemy) then
        return false
    end
    local before = enemy:GetCFrame().Position
    task.wait(1)
    return isAlive(enemy) and (enemy:GetCFrame().Position - before).Magnitude > 0.5
end

local function branchTransparency(currentGame: any, pathIndex: number): number?
    local map = currentGame.MapClass:GetMap()
    local branch = map and map:FindFirstChild("OptionalPaths") and map.OptionalPaths:FindFirstChild(tostring(pathIndex))
    local part = branch and branch:FindFirstChildWhichIsA("MeshPart", true)
    return part and part.Transparency
end

local function branchEffectsOn(currentGame: any, pathIndex: number): boolean
    local map = currentGame.MapClass:GetMap()
    local branch = map and map:FindFirstChild("OptionalPaths") and map.OptionalPaths:FindFirstChild(tostring(pathIndex))
    local emitter = branch and branch:FindFirstChildWhichIsA("ParticleEmitter", true)
    return emitter ~= nil and emitter.Enabled
end

local function checkGate(
    H: any,
    currentGame: any,
    wave: number,
    pathIndex: number,
    gateNumber: number,
    nextPath: number
)
    H.SkipToWave(wave)
    task.wait(1)
    local gate = currentGame.Gates[pathIndex]
    H.Check(`wave {wave}: gate open on path {pathIndex}`, gate ~= nil and gate.Open == true)
    H.Check(
        `wave {wave}: gate number {gateNumber}`,
        gate ~= nil and gate.GateNumber == gateNumber,
        `got {tostring(gate and gate.GateNumber)}`
    )
    H.Check(`wave {wave}: path {pathIndex} enabled`, not currentGame.MapClass:IsPathDisabled(pathIndex))
    local marker = (currentGame.Replica.Data.GateMarkers or {})[tostring(pathIndex)]
    H.Check(`wave {wave}: marker carries gate number {gateNumber}`, marker ~= nil and marker.GateNumber == gateNumber)
    H.Check(
        `wave {wave}: branch {pathIndex} track shown`,
        branchTransparency(currentGame, pathIndex) == 0,
        `transparency {tostring(branchTransparency(currentGame, pathIndex))}`
    )
    H.Check(`wave {wave}: branch {pathIndex} gate effects on`, branchEffectsOn(currentGame, pathIndex))

    local enemy = findEnemyOnPath(currentGame, pathIndex, 15)
    H.Check(`wave {wave}: enemies spawn on path {pathIndex}`, enemy ~= nil)
    if not enemy then
        return
    end
    local walked = followEnemy(currentGame, enemy, nextPath)
    H.Check(
        `wave {wave}: path {pathIndex} enemy hops to {nextPath}`,
        walked[#walked] == nextPath,
        `walked {table.concat(walked, ">")}`
    )
    H.Check(`wave {wave}: enemy keeps moving on {nextPath}`, keepsMoving(enemy))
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
        -- vote yes on the start prompt, like a player pressing Start Game
        local voteDeadline = os.clock() + 15
        while os.clock() < voteDeadline and not currentGame.Replica.Data.Active do
            local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
            if votePrompt and votePrompt.Request_Response then
                pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
            end
            task.wait(0.5)
        end
        H.Check("start vote passed", currentGame.Replica.Data.Active == true)
        task.wait(1)
        pcall(H.SetSpeed, 3)
        currentGame:SetBaseHealth(1000000)

        local first = findEnemyOnPath(currentGame, 1, 30)
        H.Check("wave enemies spawn on path 1", first ~= nil)
        for _, pathIndex in GATE_PATHS do
            H.Check(`start: gate path {pathIndex} disabled`, currentGame.MapClass:IsPathDisabled(pathIndex))
            H.Check(
                `start: branch {pathIndex} hidden`,
                branchTransparency(currentGame, pathIndex) == 1,
                `transparency {tostring(branchTransparency(currentGame, pathIndex))}`
            )
            H.Check(`start: branch {pathIndex} gate effects off`, not branchEffectsOn(currentGame, pathIndex))
        end
        for _, pathIndex in ROUTE_PATHS do
            H.Check(`start: route path {pathIndex} enabled`, not currentGame.MapClass:IsPathDisabled(pathIndex))
        end

        if first then
            local walked = followEnemy(currentGame, first, 3)
            H.Check(
                "path 1 enemy walks 1>2>3",
                table.concat(walked, ">") == "1>2>3",
                `walked {table.concat(walked, ">")}`
            )
            H.Check("enemy keeps moving on path 3", keepsMoving(first))
        end

        checkGate(H, currentGame, 5, 7, 1, 2)
        checkGate(H, currentGame, 20, 10, 4, 6)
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
