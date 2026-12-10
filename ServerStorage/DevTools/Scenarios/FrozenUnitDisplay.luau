-- DEV-163 check on Ricky's player: Winter captives and the Captain's ice draw the frozen
-- billboard, normal enemies keep their bars, and captives stay out of the boss HUD.
-- Client-side checks run as read-only probes from execute_luau; this module drives the
-- server side. Actions: Begin, Info, SetHealth(name, fraction), Break(name), Wave(n),
-- Release, Sandbox, End.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Rules = require(ReplicatedStorage.Shared.WinterRules) :: any
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass) :: any

local WINTER = "WinterGamemode"
local SANDBOX_MAP = "HuecoMundo"

local state: { Began: boolean, Mark: number?, Decoy: any } = { Began = false, Mark = nil, Decoy = nil }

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
    local voteStarted = os.clock()
    while os.clock() < deadline and not currentGame:IsActive() do
        local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
            -- The vote refuses players with an empty hotbar; this check needs no units
            if os.clock() - voteStarted > 4 and votePrompt.SetResult then
                pcall(votePrompt.SetResult, votePrompt, true)
            end
        end
        task.wait(0.5)
    end
    return currentGame
end

local function winterGame(H: any): any
    local currentGame = H.GetGame()
    assert(currentGame and currentGame:GetGamemode() == WINTER and currentGame.Captives, "Begin first")
    return currentGame
end

local function findCaptive(currentGame: any, name: string): any
    for _, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if enemy.Alive and enemy:HasTag(Rules.CaptiveTag) and enemy.Replica.Data.Name == name then
            return enemy
        end
    end
    return nil
end

local function describe(currentGame: any): { [string]: any }
    local captives, others = {}, {}
    for _, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if not enemy.Alive then
            continue
        end
        local data = enemy.Replica.Data
        local position = enemy:GetCFrame().Position
        local entry = {
            Name = data.Name,
            Type = data.Type,
            Tags = table.clone(data.Tags or {}),
            Health = math.floor(enemy:GetHealth()),
            MaxHealth = math.floor(enemy:GetMaxHealth()),
            Position = { math.round(position.X), math.round(position.Y), math.round(position.Z) }
        }
        if enemy:HasTag(Rules.CaptiveTag) then
            table.insert(captives, entry)
        else
            table.insert(others, entry)
        end
    end
    return {
        Wave = currentGame.Replica.Data.Wave,
        Captives = captives,
        Others = others,
        Freed = #currentGame.Captives.Freed
    }
end

local actions = {}

function actions.Begin(H: any): { [string]: any }
    assert(not state.Began, "already begun; call End first")
    H.BeginSession()
    state.Began = true
    state.Mark = H.Mark()
    local currentGame = startGame(H, WINTER, WINTER)
    local deadline = os.clock() + 30
    while os.clock() < deadline and not currentGame.Captives do
        task.wait(0.5)
    end
    assert(currentGame.Captives, "no captives")
    currentGame:PauseWaves()

    -- A pinned normal enemy beside a captive, so a red bar shares the frame
    local anchor
    for _, enemy in EnemyClass.GetAll(currentGame.GameID) do
        if enemy.Alive and enemy:HasTag(Rules.CaptiveTag) and enemy ~= currentGame.Captives.CaptainIce then
            anchor = enemy
            break
        end
    end
    if anchor then
        local decoy = currentGame:SpawnEnemy({
            Type = "Basic",
            Name = "Decoy",
            ModelName = currentGame:GetModelNameFromType("Basic 1"),
            Health = 5000,
            PathIndex = 1,
            ForcedCFrame = anchor:GetCFrame() + Vector3.new(10, 0, 0),
            DefaultSpeed = 0,
            DisabledBaseDamage = true,
            YenDropDisabled = true,
            BypassPause = true
        } :: any)
        if decoy then
            decoy:Freeze()
            state.Decoy = decoy
        end
    end
    task.wait(1)
    return describe(currentGame)
end

function actions.Info(H: any): { [string]: any }
    return describe(winterGame(H))
end

function actions.SetHealth(H: any, name: string, fraction: number): { [string]: any }
    local currentGame = winterGame(H)
    local enemy = findCaptive(currentGame, name)
    assert(enemy, `no captive {name}`)
    enemy:SetHealth(enemy:GetMaxHealth() * fraction)
    return { Name = name, Health = enemy:GetHealth(), MaxHealth = enemy:GetMaxHealth() }
end

-- Breaks a captive through the normal damage path, so it is freed and the toast is sent
function actions.Break(H: any, name: string): { [string]: any }
    local currentGame = winterGame(H)
    local enemy = findCaptive(currentGame, name)
    assert(enemy, `no captive {name}`)
    local freedBefore = #currentGame.Captives.Freed
    -- GameClass:SendSuccess fires the client remote directly, so the harness capture
    -- misses it
    local toasts = {}
    local original = currentGame.SendSuccess
    currentGame.SendSuccess = function(self: any, message: string, ...: any)
        table.insert(toasts, message)
        return original(self, message, ...)
    end
    local ok, err = pcall(enemy.TakeDamage, enemy, enemy:GetHealth() + 1)
    task.wait(1)
    currentGame.SendSuccess = nil
    assert(ok, err)
    H.Check(`Breaking {name} frees it`, #currentGame.Captives.Freed == freedBefore + 1)
    H.Check(`Breaking {name} sends the toast`, #toasts > 0, table.concat(toasts, " / "))
    return { Alive = enemy.Alive, Freed = #currentGame.Captives.Freed, Toasts = toasts }
end

function actions.Wave(H: any, wave: number): { [string]: any }
    local currentGame = winterGame(H)
    H.SkipToWave(wave)
    task.wait(0.5)
    currentGame:PauseWaves()
    return { Wave = currentGame.Replica.Data.Wave, Released = currentGame.Captives.IsCaptainReleased }
end

-- Breaks the Captain's ice, so the walking Captain spawns
function actions.Release(H: any): { [string]: any }
    local currentGame = winterGame(H)
    local ice = currentGame.Captives.CaptainIce
    assert(ice and ice.Alive, "no captain ice")
    ice:TakeDamage(ice:GetHealth() + 1)
    task.wait(1.5)
    return describe(currentGame)
end

-- Sandbox has no waves, so spawn a slow walking Basic and Boss for the bar check
function actions.Sandbox(H: any): { [string]: any }
    local currentGame = startGame(H, "Sandbox", SANDBOX_MAP)
    H.Check("Sandbox started", currentGame:IsActive())
    local spawned = {}
    for _, kind in { { Type = "Basic", ModelName = "Hollow" }, { Type = "Boss", ModelName = Rules.Captain.ModelName } } do
        local enemy = currentGame:SpawnEnemy({
            Type = kind.Type,
            ModelName = kind.ModelName,
            Health = 8000,
            PathIndex = 1,
            DisabledBaseDamage = true,
            YenDropDisabled = true,
            BypassPause = true
        } :: any)
        if enemy then
            currentGame:ScaleEnemySpeed(enemy, 0.15)
            table.insert(spawned, `{kind.Type} {enemy.Replica.Data.Name or kind.ModelName}`)
        end
    end
    H.Check("Sandbox enemies spawned", #spawned == 2, table.concat(spawned, ", "))
    return { Active = currentGame:IsActive(), Gamemode = currentGame:GetGamemode(), Spawned = spawned }
end

function actions.End(H: any): { [string]: any }
    assert(state.Began, "nothing to end")
    state.Decoy = nil
    local session = H.EndSession()
    local errors = H.GetErrors(state.Mark)
    local errorText = {}
    for index, entry in errors do
        if index > 25 then
            break
        end
        table.insert(errorText, tostring(entry.Message))
    end
    state.Began = false
    state.Mark = nil
    return { Session = session, Errors = errorText, Summary = H.Summary() }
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
