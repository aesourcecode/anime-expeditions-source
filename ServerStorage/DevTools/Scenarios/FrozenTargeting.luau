-- DEV-158 check on Ricky's player: the Frozen target priority only exists in Winter,
-- units fall back to captives when nothing else is in range, and real enemies win over
-- captives in the normal priorities. Call with an action: Begin, Winter, Captain,
-- Sandbox, End. End restores his data from the snapshot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils) :: any
local Rules = require(ReplicatedStorage.Shared.WinterRules) :: any
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass) :: any

local WINTER = "WinterGamemode"
local SANDBOX_MAP = "HuecoMundo"

local state: { Snapshot: any, Mark: number? } = { Snapshot = nil, Mark = nil }

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function startGame(H: any, gamemode: string, mapName: string): any
    endActiveGame(H)
    task.wait(1)
    local started, startErr = pcall(H.StartStage, gamemode, mapName)
    local currentGame = H.GetGame()
    assert(
        currentGame and currentGame:GetGamemode() == gamemode,
        `{gamemode} did not start: {tostring(started)} {tostring(startErr)}`
    )
    local deadline = os.clock() + 20
    while os.clock() < deadline and not currentGame:IsActive() do
        local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
        end
        task.wait(0.5)
    end
    return currentGame
end

local function getEnemyId(currentGame: any, enemy: any): string?
    for enemyId, other in EnemyClass.GetAll(currentGame.GameID) do
        if other == enemy then
            return enemyId
        end
    end
    return nil
end

local function findAttacker(H: any): (string?, any)
    for unitId, unitData in H.GetData({ "UnitData" }) or {} do
        local unitName = unitData.Asset
        local stats = unitName and UnitUtils:GetUpgradeStats(unitName, 0)
        if stats and stats.HitboxType ~= "Farm" and stats.HitboxType ~= "Support" and (stats.Damage or 0) > 0 then
            return unitId, unitData
        end
    end
    return nil, nil
end

local function placeUnit(H: any, currentGame: any, cframe: CFrame): any
    local gamePlayer = currentGame.GamePlayers[H.GetPlayer()]
    assert(gamePlayer, "no game player for Ricky")
    local _, unitData = findAttacker(H)
    assert(unitData, "Ricky owns no attacking unit")
    local unit, reason = gamePlayer:PlaceUnit(table.clone(unitData), nil, cframe, true)
    assert(unit, `placement failed: {reason}`)
    return unit
end

local function nameOf(currentGame: any, enemyId: string?): string
    if not enemyId then
        return "nil"
    end
    local enemy = EnemyClass.Get(enemyId, currentGame.GameID)
    return if enemy then tostring(enemy.Replica.Data.Name) else enemyId
end

local actions = {}

function actions.Begin(H: any): { [string]: any }
    assert(not state.Snapshot, "already begun; call End first")
    state.Snapshot = H.SnapshotData()
    state.Mark = H.Mark()
    local currentGame = startGame(H, WINTER, WINTER)
    local deadline = os.clock() + 30
    while os.clock() < deadline and not currentGame.Captives do
        task.wait(0.5)
    end
    H.Check("Winter started with captives", currentGame.Captives ~= nil)
    H.Check(
        "Winter replicates the Frozen priority",
        table.find(currentGame.Replica.Data.ExtraTargetPriorities or {}, Rules.TargetPriority) ~= nil
    )
    return { Active = currentGame:IsActive(), HasCaptives = currentGame.Captives ~= nil }
end

function actions.Winter(H: any): { [string]: any }
    local currentGame = H.GetGame()
    assert(currentGame and currentGame:GetGamemode() == WINTER, "Begin first")
    currentGame:PauseWaves()

    local captive, captiveId
    for enemyId, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if enemy:HasTag(Rules.CaptiveTag) and enemy ~= currentGame.Captives.CaptainIce and enemy.Alive then
            captive, captiveId = enemy, enemyId
            break
        end
    end
    assert(captive and captiveId, "no captive alive")
    -- Clear track enemies so only the decoy below competes with the captive
    for _, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if not enemy:HasTag(Rules.CaptiveTag) and enemy.Alive then
            pcall(enemy.Destroy, enemy)
        end
    end
    task.wait(0.5)

    local captivePosition = captive:GetCFrame().Position
    local unit = placeUnit(H, currentGame, CFrame.new(captivePosition + Vector3.new(4, 0, 0)))
    local allowed = unit:GetAllowedTargetPriorities()
    H.Check("Frozen is an allowed priority in Winter", table.find(allowed, "Frozen") ~= nil, table.concat(allowed, ","))
    H.Check("None stays last", allowed[#allowed] == "None", allowed[#allowed])

    local results: { [string]: any } =
        { Unit = unit.Replica.Data.UnitData.Asset, Allowed = allowed, Captive = captive.Replica.Data.Name }
    results.FallbackFirst = nameOf(currentGame, unit:FindTargetID("First"))
    H.Check(
        "First falls back to the captive with no enemy in range",
        unit:FindTargetID("First") == captiveId,
        results.FallbackFirst
    )
    H.Check("Frozen targets the captive", unit:FindTargetID("Frozen") == captiveId)

    local modelName = currentGame:GetModelNameFromType("Basic 1")
    local decoy = currentGame:SpawnEnemy({
        Type = "Basic",
        Name = "Decoy",
        ModelName = modelName,
        Health = 1e9,
        PathIndex = 1,
        ForcedCFrame = CFrame.new(captivePosition + Vector3.new(8, 0, 0)),
        DefaultSpeed = 0,
        DisabledBaseDamage = true,
        YenDropDisabled = true,
        BypassPause = true
    } :: any)
    assert(decoy, "decoy did not spawn")
    decoy:Freeze()
    task.wait(0.5)
    local decoyId = getEnemyId(currentGame, decoy)
    for _, priority in { "First", "Last", "Closest", "Strongest", "Weakest", "Boss" } do
        local target = unit:FindTargetID(priority)
        results[`WithDecoy{priority}`] = nameOf(currentGame, target)
        H.Check(`{priority} prefers the enemy over the captive`, target == decoyId, nameOf(currentGame, target))
    end
    local frozenTarget = unit:FindTargetID("Frozen")
    results.WithDecoyFrozen = nameOf(currentGame, frozenTarget)
    H.Check("Frozen prefers the captive over the enemy", frozenTarget == captiveId, results.WithDecoyFrozen)

    -- Real attacks through the unit's own loop
    local okChange = pcall(unit.ChangeTargetPriority, unit, "Frozen")
    H.Check("Server accepts Frozen in Winter", okChange and unit:GetTargetPriority() == "Frozen")
    local before = captive:GetHealth()
    local decoyBefore = decoy:GetHealth()
    task.wait(8)
    results.CaptiveHealth = { before, captive.Alive and captive:GetHealth() or 0 }
    results.DecoyHealth = { decoyBefore, decoy:GetHealth() }
    H.Check(
        "Frozen mode damages the captive",
        not captive.Alive or captive:GetHealth() < before,
        `{before} -> {results.CaptiveHealth[2]}`
    )

    pcall(unit.ChangeTargetPriority, unit, "First")
    local decoyMid = decoy:GetHealth()
    local captiveMid = captive.Alive and captive:GetHealth() or 0
    task.wait(8)
    results.FirstPhase = {
        Decoy = { decoyMid, decoy:GetHealth() },
        Captive = { captiveMid, captive.Alive and captive:GetHealth() or 0 }
    }
    H.Check(
        "First mode damages the enemy, not the captive",
        decoy:GetHealth() < decoyMid and (not captive.Alive or captive:GetHealth() == captiveMid),
        `decoy {decoyMid}->{decoy:GetHealth()}`
    )

    pcall(decoy.Destroy, decoy)
    task.wait(0.5)
    local fallbackMid = captive.Alive and captive:GetHealth() or 0
    task.wait(8)
    results.FallbackPhase = { fallbackMid, captive.Alive and captive:GetHealth() or 0 }
    H.Check(
        "First mode falls back to the captive once the enemy is gone",
        not captive.Alive or captive:GetHealth() < fallbackMid,
        `{fallbackMid} -> {results.FallbackPhase[2]}`
    )

    -- Kill the captive through the normal damage path and check its bonus is granted
    local freedBefore = #currentGame.Captives.Freed
    if captive.Alive then
        captive:TakeDamage(captive:GetHealth() + 1)
    end
    task.wait(1)
    H.Check(
        "Breaking the captive frees it",
        #currentGame.Captives.Freed == freedBefore + 1,
        tostring(#currentGame.Captives.Freed)
    )
    results.Freed = currentGame.Captives.Freed[#currentGame.Captives.Freed]
    return results
end

-- The captain's ice: only the Frozen priority may pick it
function actions.Captain(H: any): { [string]: any }
    local currentGame = H.GetGame()
    assert(currentGame and currentGame:GetGamemode() == WINTER, "Begin first")
    currentGame:PauseWaves()
    local ice = currentGame.Captives.CaptainIce
    assert(ice and ice.Alive, "no captain ice")
    local iceId = getEnemyId(currentGame, ice)
    for _, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if not enemy:HasTag(Rules.CaptiveTag) and enemy.Alive then
            pcall(enemy.Destroy, enemy)
        end
    end
    task.wait(0.5)

    local data = ice.Replica.Data
    local results: { [string]: any } = {
        Ice = {
            Name = data.Name,
            Type = data.Type,
            Tags = data.Tags,
            Subtitle = data.Subtitle,
            Frozen = data.Frozen,
            DefaultSpeed = data.DefaultSpeed,
            Health = ice:GetHealth()
        }
    }
    local icePosition = ice:GetCFrame().Position
    local nearestCaptive = math.huge
    for _, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if enemy ~= ice and enemy:HasTag(Rules.CaptiveTag) then
            nearestCaptive = math.min(nearestCaptive, (enemy:GetCFrame().Position - icePosition).Magnitude)
        end
    end
    results.NearestOtherCaptive = nearestCaptive

    local unit = placeUnit(H, currentGame, CFrame.new(icePosition + Vector3.new(4, 0, 0)))
    results.UnitRange = unit:GetStat("Range")
    local picks = {}
    for _, priority in unit:GetAllowedTargetPriorities() do
        local target = unit:FindTargetID(priority)
        picks[priority] = if target == iceId then "CAPTAIN ICE" else nameOf(currentGame, target)
    end
    results.Picks = picks
    H.Check("Ice is tagged as the captain", ice:HasTag(Rules.CaptainTag), table.concat(data.Tags, ","))
    for priority, pick in picks do
        if priority == "Frozen" then
            H.Check("Frozen picks the captain ice", pick == "CAPTAIN ICE", pick)
        else
            H.Check(`{priority} skips the captain ice`, pick ~= "CAPTAIN ICE", pick)
        end
    end

    local before = ice:GetHealth()
    task.wait(5)
    results.IceHealthFirst = { before, ice.Alive and ice:GetHealth() or 0 }
    H.Check(
        "First leaves the ice alone",
        ice.Alive and ice:GetHealth() == before,
        `{before} -> {results.IceHealthFirst[2]}`
    )

    pcall(unit.ChangeTargetPriority, unit, "Frozen")
    local frozenBefore = ice:GetHealth()
    task.wait(5)
    results.IceHealthFrozen = { frozenBefore, ice.Alive and ice:GetHealth() or 0 }
    H.Check(
        "Frozen damages the ice",
        not ice.Alive or ice:GetHealth() < frozenBefore,
        `{frozenBefore} -> {results.IceHealthFrozen[2]}`
    )
    pcall(unit.ChangeTargetPriority, unit, "None")
    results.CaptainReleased = currentGame.Captives.IsCaptainReleased
    H.Check("Captain not released", not currentGame.Captives.IsCaptainReleased)
    return results
end

function actions.Sandbox(H: any): { [string]: any }
    local currentGame = startGame(H, "Sandbox", SANDBOX_MAP)
    H.Check("Sandbox started", currentGame:IsActive())
    local character = H.GetPlayer().Character
    local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
    local unit = placeUnit(H, currentGame, if root then root.CFrame else CFrame.new())
    local allowed = unit:GetAllowedTargetPriorities()
    H.Check("Frozen is hidden outside Winter", table.find(allowed, "Frozen") == nil, table.concat(allowed, ","))
    H.Check("Sandbox has no extra priorities", currentGame.Replica.Data.ExtraTargetPriorities == nil)
    local okChange = pcall(unit.ChangeTargetPriority, unit, "Frozen")
    H.Check(
        "Server refuses Frozen outside Winter",
        not okChange and unit:GetTargetPriority() ~= "Frozen",
        unit:GetTargetPriority()
    )
    return { Allowed = allowed, Priority = unit:GetTargetPriority() }
end

function actions.End(H: any): { [string]: any }
    local snapshot = state.Snapshot
    assert(snapshot, "nothing to end")
    pcall(endActiveGame, H)
    local restored = H.RestoreData(snapshot)
    local remaining = H.DiffData(snapshot)
    local errors = H.GetErrors(state.Mark)
    local errorText = {}
    for index, entry in errors do
        if index > 25 then
            break
        end
        table.insert(errorText, tostring(entry.Message))
    end
    state.Snapshot = nil
    state.Mark = nil
    H.Check("Data restored", #remaining == 0, table.concat(remaining, ","))
    return { Restored = restored, Remaining = remaining, Errors = errorText, Summary = H.Summary() }
end

return function(H: any, action: string, ...: any): any
    local callback = (actions :: any)[action]
    assert(callback, `unknown action {action}`)
    local ok, result = pcall(callback, H, ...)
    if not ok then
        return { Error = tostring(result), Summary = H.Summary() }
    end
    return result
end
