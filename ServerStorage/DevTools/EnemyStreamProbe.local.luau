-- Studio-only client probe for the EnemyStream A/B test. Inert in ServerStorage.DevTools;
-- the EnemyPerfBaseline scenario clones it into Ricky's PlayerGui and enables it during a
-- playtest. Exposes BindableFunctions in its own folder so a read-only execute_luau probe
-- can query the game's own ReplicaClient.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TESTING_PLACE_ID = 130969270913495
local OWNER_USER_ID = 1148018991
local FIELDS = { "Health", "Shield", "DecayedHealth", "Overhealth", "MaxOverhealth", "Damage" }

if not RunService:IsStudio() or game.PlaceId ~= TESTING_PLACE_ID or Players.LocalPlayer.UserId ~= OWNER_USER_ID then
    return
end

local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings") :: any

local counters = { Sets = 0, HealthSets = 0, Di = 0 }
local lastDi: { [string]: { Time: number, Type: any, Amount: any } } = {}
local watched: { [any]: { any } } = {}

local function watch(replica: any)
    if watched[replica] then
        return
    end
    local id = tostring(replica.Id)
    local connections = {}
    table.insert(
        connections,
        replica:OnChange(function(action: string, path: { any })
            if action == "Set" then
                counters.Sets += 1
                if path[1] == "Health" then
                    counters.HealthSets += 1
                end
            end
        end)
    )
    table.insert(
        connections,
        replica.OnClientEvent:Connect(function(eventName: any, typeId: any, amount: any)
            if eventName == "di" then
                counters.Di += 1
                lastDi[id] = { Time = os.clock(), Type = typeId, Amount = amount }
            end
        end)
    )
    watched[replica] = connections
    replica.Maid:Add(function()
        watched[replica] = nil
    end)
end

for _, token in { "GameSpawnedEnemy", "GameSpawnedSummon" } do
    ReplicaClient.OnNew(token, watch)
end

local folder = Instance.new("Folder")
folder.Name = "EnemyStreamProbeApi"

local snapshot = Instance.new("BindableFunction")
snapshot.Name = "Snapshot"
snapshot.OnInvoke = function(ids: { string }): { [string]: any }
    local result = {}
    for _, id in ids do
        local replica = ReplicaClient.FromId(tonumber(id))
        if replica and replica.Data then
            local values = {}
            for _, field in FIELDS do
                values[field] = replica.Data[field]
            end
            result[id] = values
        else
            result[id] = false
        end
    end
    return result
end
snapshot.Parent = folder

local getCounters = Instance.new("BindableFunction")
getCounters.Name = "Counters"
getCounters.OnInvoke = function(reset: boolean?): { [string]: any }
    local watchedCount = 0
    for _ in watched do
        watchedCount += 1
    end
    local result = { Sets = counters.Sets, HealthSets = counters.HealthSets, Di = counters.Di, Watched = watchedCount }
    if reset then
        counters.Sets, counters.HealthSets, counters.Di = 0, 0, 0
    end
    return result
end
getCounters.Parent = folder

local getLastDi = Instance.new("BindableFunction")
getLastDi.Name = "LastDi"
getLastDi.OnInvoke = function(ids: { string }): { [string]: any }
    local result = {}
    for _, id in ids do
        local entry = lastDi[id]
        result[id] = if entry
            then { Age = os.clock() - entry.Time, Type = entry.Type, Amount = entry.Amount }
            else false
    end
    return result
end
getLastDi.Parent = folder

local function countKeys(value: any): number
    local count = 0
    if type(value) == "table" then
        for _ in value do
            count += 1
        end
    end
    return count
end

-- Read-only look at the enemy health-bar chain through the game's own modules.
local healthChain = Instance.new("BindableFunction")
healthChain.Name = "HealthChain"
healthChain.OnInvoke = function(): { [string]: any }
    local result: { [string]: any } = {}
    local ok, err = pcall(function()
        local Package = ReplicatedStorage:WaitForChild("FusionPackage")
        local ClientData = require(Package.ClientData) :: any
        local Fusion = require("@packages/Fusion") :: any
        local Dependencies = require(Package.Dependencies) :: any
        local enemies = ClientData.Enemies
        result.Entries = countKeys(enemies._entries)
        local registered = 0
        for _, model in workspace.Enemies:GetChildren() do
            if enemies:GetReplica(model) then
                registered += 1
            end
        end
        result.ModelsRegistered = registered
        result.KeyOutputs = countKeys(enemies._keyOutputs)
        local lastSizes = {}
        for output in enemies._keyOutputs do
            table.insert(lastSizes, countKeys(output.last))
        end
        result.KeyOutputLastSizes = lastSizes
        result.KeysDirty = enemies._keysDirty
        result.KeysPending = enemies._keysPending
        local playerData = Fusion.peek(Dependencies.PlayerData)
        result.HasPlayerData = playerData ~= nil
        local settings = type(playerData) == "table" and Fusion.peek(playerData.Settings) or nil
        result.SettingDisplayHealthBars = if type(settings) == "table"
            then tostring(Fusion.peek(settings.DisplayHealthBars))
            else "no settings table"
    end)
    if not ok then
        result.Error = tostring(err)
    end
    return result
end
healthChain.Parent = folder

-- // Frame-time profiling toggles. All runtime-only and undone by Restore (or by the
-- probe going away).
local Stats = game:GetService("Stats")
local camera = workspace.CurrentCamera
local savedCameraType: Enum.CameraType? = nil
local focusCFrame: CFrame? = nil
local hiddenParts: { [BasePart]: number } = {}
local stoppedTracks: { [AnimationTrack]: number } = {}
local holdAnimations: RBXScriptConnection? = nil

local function enemyRoots(): { BasePart }
    local roots = {}
    local folder = workspace:FindFirstChild("Enemies")
    if not folder then
        return roots
    end
    for _, model in folder:GetChildren() do
        local root = model:FindFirstChild("HumanoidRootPart") or (model:IsA("Model") and model.PrimaryPart)
        if root then
            table.insert(roots, root)
        end
    end
    return roots
end

-- Points the camera at the densest stretch of enemies (or at the sky above it) and holds
-- it there.
local function setCamera(mode: string): { [string]: any }
    if mode == "restore" then
        if savedCameraType then
            camera.CameraType = savedCameraType
        end
        savedCameraType, focusCFrame = nil, nil
        return { Mode = mode }
    end
    if not focusCFrame then
        local roots = enemyRoots()
        local best, bestCount = nil, -1
        for _, root in roots do
            local count = 0
            for _, other in roots do
                if (other.Position - root.Position).Magnitude <= 25 then
                    count += 1
                end
            end
            if count > bestCount then
                best, bestCount = root, count
            end
        end
        assert(best, "no enemies to look at")
        local target = best.Position
        local eye = target + Vector3.new(0, 14, 22)
        focusCFrame = CFrame.lookAt(eye, target)
    end
    savedCameraType = savedCameraType or camera.CameraType
    camera.CameraType = Enum.CameraType.Scriptable
    local eye = (focusCFrame :: CFrame).Position
    if mode == "sky" then
        camera.CFrame = CFrame.lookAt(eye, eye + Vector3.new(0.01, 1, 0))
    else
        camera.CFrame = focusCFrame :: CFrame
    end
    local within, onScreen = 0, 0
    for _, root in enemyRoots() do
        if (root.Position - eye).Magnitude <= 60 then
            within += 1
            local point, visible = camera:WorldToViewportPoint(root.Position)
            if visible and point.Z > 0 then
                onScreen += 1
            end
        end
    end
    return { Mode = mode, Within60 = within, Within60OnScreen = onScreen }
end

local function setModelsHidden(hidden: boolean): number
    if hidden then
        local folder = workspace:FindFirstChild("Enemies")
        for _, part in (folder and folder:GetDescendants() or {}) do
            if part:IsA("BasePart") and hiddenParts[part] == nil then
                hiddenParts[part] = part.LocalTransparencyModifier
                part.LocalTransparencyModifier = 1
            end
        end
    else
        for part, original in hiddenParts do
            if part.Parent then
                part.LocalTransparencyModifier = original
            end
        end
        table.clear(hiddenParts)
    end
    return countKeys(hiddenParts)
end

-- Stops every playing track on enemy animators and keeps them stopped; false replays
-- them.
local function setAnimationsStopped(stopped: boolean): number
    -- Only look one level into each model: enemy models can hold thousands of
    -- descendants, so a per-frame GetDescendants scan would cost more than the animations
    -- themselves.
    local function stopAll()
        local folder = workspace:FindFirstChild("Enemies")
        for _, model in (folder and folder:GetChildren() or {}) do
            local controller = model:FindFirstChildOfClass("AnimationController")
                or model:FindFirstChildOfClass("Humanoid")
            local animator = controller and controller:FindFirstChildOfClass("Animator")
            if animator then
                for _, track in animator:GetPlayingAnimationTracks() do
                    if stoppedTracks[track] == nil and track.Looped then
                        stoppedTracks[track] = track.Speed
                    end
                    track:Stop(0)
                end
            end
        end
    end
    if stopped then
        stopAll()
        if not holdAnimations then
            holdAnimations = RunService.Heartbeat:Connect(stopAll)
        end
    else
        if holdAnimations then
            holdAnimations:Disconnect()
            holdAnimations = nil
        end
        for track, speed in stoppedTracks do
            if track.Parent ~= nil or track.Animation then
                pcall(function()
                    track:Play(0)
                    track:AdjustSpeed(speed)
                end)
            end
        end
        table.clear(stoppedTracks)
    end
    return countKeys(stoppedTracks)
end

local function median(values: { number }): number
    if #values == 0 then
        return 0
    end
    local sorted = table.clone(values)
    table.sort(sorted)
    return sorted[math.max(1, math.ceil(#sorted / 2))]
end

-- Measures RenderStepped dt and render CPU/GPU frame time over one window.
local function frameWindow(seconds: number): { [string]: number }
    local dts, cpu, gpu = {}, {}, {}
    local connection = RunService.RenderStepped:Connect(function(dt: number)
        table.insert(dts, dt * 1000)
        local okCpu, cpuValue = pcall(function()
            return Stats.RenderCPUFrameTime
        end)
        if okCpu and type(cpuValue) == "number" then
            table.insert(cpu, cpuValue * 1000)
        end
        local okGpu, gpuValue = pcall(function()
            return Stats.RenderGPUFrameTime
        end)
        if okGpu and type(gpuValue) == "number" then
            table.insert(gpu, gpuValue * 1000)
        end
    end)
    task.wait(seconds)
    connection:Disconnect()
    local sorted = table.clone(dts)
    table.sort(sorted)
    return {
        Frames = #dts,
        P50 = median(dts),
        P95 = sorted[math.max(1, math.floor(#sorted * 0.95))] or 0,
        RenderCPU = median(cpu),
        RenderGPU = median(gpu)
    }
end

-- Pans the pinned camera at a constant speed (studs/s) away from the focus point, towards
-- the farthest enemy, while measuring one frame window. Returns the window and puts the
-- camera back.
local function pan(seconds: number, speed: number): { [string]: any }
    setCamera("enemies")
    local start = focusCFrame :: CFrame
    local target0 = start.Position - Vector3.new(0, 14, 22)
    local far, farDistance = nil, 0
    for _, root in enemyRoots() do
        local distance = ((root.Position - target0) * Vector3.new(1, 0, 1)).Magnitude
        if distance > farDistance then
            far, farDistance = root, distance
        end
    end
    local direction = if far then ((far.Position - target0) * Vector3.new(1, 0, 1)).Unit else Vector3.xAxis
    local t0 = os.clock()
    local mover = RunService.RenderStepped:Connect(function()
        camera.CFrame = start + direction * speed * (os.clock() - t0)
    end)
    local result = frameWindow(seconds)
    mover:Disconnect()
    camera.CFrame = start
    result.Distance = speed * seconds
    return result
end

-- // Damage profiling: runtime-only switches and counters.
local detachedHealthSignals: { [any]: any } = {}

-- Detaches each enemy replica's Health OnSet signal (only ClientEnemyEffects.HitAnimation
-- uses it), so hit reactions stop while health replication and ReplicaFusion (OnChange)
-- keep working.
local function setHitReactionsBlocked(blocked: boolean): number
    if blocked then
        for replica in watched do
            local listeners = replica.set_listeners
            if listeners and listeners.Health and detachedHealthSignals[replica] == nil then
                detachedHealthSignals[replica] = listeners.Health
                listeners.Health = nil
            end
        end
    else
        for replica, signal in detachedHealthSignals do
            if replica.set_listeners then
                replica.set_listeners.Health = signal
            end
        end
        table.clear(detachedHealthSignals)
    end
    return countKeys(detachedHealthSignals)
end

local function setDamageNumbersHidden(hidden: boolean): boolean
    local gui = Players.LocalPlayer.PlayerGui:FindFirstChild("DamageIndicatorRenderer")
    if gui then
        gui.Enabled = not hidden
    end
    return gui ~= nil
end

local instrument = { ExternalSets = 0, HitPlays = 0, IndicatorSpawns = 0 }
local originalApply: any = nil
local instrumentConnections: { RBXScriptConnection } = {}

local function setInstrumented(on: boolean): { [string]: number }
    for _, connection in instrumentConnections do
        connection:Disconnect()
    end
    table.clear(instrumentConnections)
    if originalApply then
        ReplicaClient.ApplyExternalSet = originalApply
        originalApply = nil
    end
    if on then
        originalApply = ReplicaClient.ApplyExternalSet
        local wrapped = originalApply
        ReplicaClient.ApplyExternalSet = function(...)
            instrument.ExternalSets += 1
            return wrapped(...)
        end
        local folder = workspace:FindFirstChild("Enemies")
        for _, model in (folder and folder:GetChildren() or {}) do
            local controller = model:FindFirstChildOfClass("AnimationController")
                or model:FindFirstChildOfClass("Humanoid")
            local animator = controller and controller:FindFirstChildOfClass("Animator")
            if animator then
                table.insert(
                    instrumentConnections,
                    animator.AnimationPlayed:Connect(function(track: AnimationTrack)
                        if not track.Looped then
                            instrument.HitPlays += 1
                        end
                    end)
                )
            end
        end
        local renderer = Players.LocalPlayer.PlayerGui:FindFirstChild("DamageIndicatorRenderer")
        local function hook(canvas: Instance)
            if canvas:IsA("SurfaceGui") then
                table.insert(
                    instrumentConnections,
                    canvas:GetPropertyChangedSignal("Enabled"):Connect(function()
                        if (canvas :: SurfaceGui).Enabled then
                            instrument.IndicatorSpawns += 1
                        end
                    end)
                )
            end
        end
        if renderer then
            for _, canvas in renderer:GetChildren() do
                hook(canvas)
            end
            table.insert(instrumentConnections, renderer.ChildAdded:Connect(hook))
        end
    end
    instrument.ExternalSets, instrument.HitPlays, instrument.IndicatorSpawns = 0, 0, 0
    return instrument
end

local function aliveIndicators(): number
    local renderer = Players.LocalPlayer.PlayerGui:FindFirstChild("DamageIndicatorRenderer")
    local alive = 0
    for _, canvas in (renderer and renderer:GetChildren() or {}) do
        if canvas:IsA("SurfaceGui") and canvas.Enabled then
            alive += 1
        end
    end
    return alive
end

-- Records every frame (dt, render CPU) in 0.5 s bins tagged with the Set and "di" counts
-- seen in that bin, so server-driven phases can be told apart afterwards. Keeps the
-- camera pinned.
local function timeline(seconds: number): { any }
    setCamera("enemies")
    local bins = {}
    local current = nil
    local binStart = 0
    local lastSets, lastDi = counters.Sets, counters.Di
    local t0 = os.clock()
    local connection = RunService.RenderStepped:Connect(function(dt: number)
        if camera.CameraType ~= Enum.CameraType.Scriptable then
            task.defer(setCamera, "enemies")
        end
        local now = os.clock()
        if not current or now - binStart >= 0.5 then
            if current then
                current.Sets = counters.Sets - lastSets
                current.Di = counters.Di - lastDi
                lastSets, lastDi = counters.Sets, counters.Di
            end
            binStart = now
            current = {
                T = math.floor((now - t0) * 10) / 10,
                Dts = {},
                Cpu = {},
                Bars = #Players.LocalPlayer.PlayerGui:WaitForChild("EnemyHealth"):GetChildren()
            }
            table.insert(bins, current)
        end
        table.insert(current.Dts, math.floor(dt * 10000) / 10)
        local ok, cpu = pcall(function()
            return Stats.RenderCPUFrameTime
        end)
        if ok and type(cpu) == "number" then
            table.insert(current.Cpu, math.floor(cpu * 10000) / 10)
        end
    end)
    task.wait(seconds)
    connection:Disconnect()
    if current then
        current.Sets = counters.Sets - lastSets
        current.Di = counters.Di - lastDi
    end
    return bins
end

-- Watches one top-level ClientData.Player value through ReplicaFusion and records each
-- update.
local playerWatch: { [string]: any }? = nil
local function watchPlayerValue(action: string, key: string?): { [string]: any }
    local Fusion = require("@packages/Fusion") :: any
    if action == "start" then
        if playerWatch then
            Fusion.doCleanup(playerWatch.Scope)
        end
        local Package = ReplicatedStorage:WaitForChild("FusionPackage")
        local ClientData = require(Package.ClientData) :: any
        local watchScope = Fusion.scoped(Fusion)
        local value = ClientData.Player:View(watchScope):Value(key)
        local record = { Scope = watchScope, Value = value, Changes = {} }
        table.insert(
            watchScope,
            watchScope:Observer(value):onChange(function()
                table.insert(record.Changes, { T = os.clock(), V = Fusion.peek(value) })
            end)
        )
        playerWatch = record
        return { Value = Fusion.peek(value) }
    elseif action == "read" and playerWatch then
        return {
            Value = Fusion.peek(playerWatch.Value),
            Changes = #playerWatch.Changes,
            Last = playerWatch.Changes[#playerWatch.Changes]
        }
    elseif action == "stop" and playerWatch then
        Fusion.doCleanup(playerWatch.Scope)
        playerWatch = nil
    end
    return {}
end

local toggles = {
    Camera = function(on: boolean)
        return setCamera(if on then "sky" else "enemies")
    end,
    HitReactions = function(on: boolean)
        return setHitReactionsBlocked(on)
    end,
    DamageNumbersGui = function(on: boolean)
        return setDamageNumbersHidden(on)
    end,
    Models = function(on: boolean)
        return setModelsHidden(on)
    end,
    Animations = function(on: boolean)
        return setAnimationsStopped(on)
    end
}

local profileFunction = Instance.new("BindableFunction")
profileFunction.Name = "Profile"
profileFunction.OnInvoke = function(action: string, ...: any): any
    if action == "Camera" then
        return setCamera(...)
    elseif action == "Window" then
        return frameWindow(...)
    elseif action == "Pan" then
        return pan(...)
    elseif action == "Timeline" then
        return timeline(...)
    elseif action == "PlayerValue" then
        return watchPlayerValue(...)
    elseif action == "Instrument" then
        return setInstrumented(...)
    elseif action == "InstrumentRead" then
        return {
            ExternalSets = instrument.ExternalSets,
            HitPlays = instrument.HitPlays,
            IndicatorSpawns = instrument.IndicatorSpawns,
            AliveIndicators = aliveIndicators(),
            Sets = counters.Sets,
            HealthSets = counters.HealthSets,
            Di = counters.Di
        }
    elseif action == "Toggle" then
        local name, on = ...
        return toggles[name](on)
    elseif action == "ABAB" then
        -- A = toggle off (baseline), B = toggle on. Interleaved in one run.
        local name, cycles, seconds = ...
        local windows = {}
        for _ = 1, cycles do
            toggles[name](false)
            task.wait(1)
            table.insert(windows, { Phase = "A", Stats = frameWindow(seconds) })
            toggles[name](true)
            task.wait(1)
            table.insert(windows, { Phase = "B", Stats = frameWindow(seconds) })
        end
        toggles[name](false)
        return windows
    elseif action == "Restore" then
        watchPlayerValue("stop")
        setHitReactionsBlocked(false)
        setDamageNumbersHidden(false)
        setInstrumented(false)
        setAnimationsStopped(false)
        setModelsHidden(false)
        return setCamera("restore")
    end
    error(`unknown profile action {tostring(action)}`)
end
profileFunction.Parent = folder

folder.Parent = script
