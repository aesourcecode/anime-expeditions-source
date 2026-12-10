local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ForgeVFX = require(Shared:WaitForChild("ForgeVfx_Skills"))
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local Utils = require(Shared:WaitForChild("Utils"))

local ClockTween = require(script.ClockTween)
local MeshEmitter = require(script.MeshEmitter)
local MeshEmitterV2 = require(script.MeshEmitterV2)
local PartIcles = require(Shared:WaitForChild("Part_Icles"))

-- Raised from Part_Icles' default of 1000 so busy waves don't drop emits
PartIcles.MAX_ACTIVE_PARTICLES = 4555

local IsClient = RunService:IsClient()

if IsClient then
    PartIcles:Activate()
    MeshEmitterV2:Activate()
end

local TimeManager = {}
TimeManager.__index = TimeManager

export type ForgeProxy = {
    Emit: (self: ForgeProxy, ...Instance) -> any
}

-- Stands in for TweenService: its tweens run on the clock (see ClockTween)
export type ClockTweenService = {
    Create: (
        self: ClockTweenService,
        instance: Instance,
        tweenInfo: TweenInfo,
        goals: { [string]: any }
    ) -> ClockTween.Class,
    GetValue: (
        self: ClockTweenService,
        alpha: number,
        easingStyle: Enum.EasingStyle,
        easingDirection: Enum.EasingDirection
    ) -> number
}

export type Class = typeof(setmetatable(
    {} :: {
        ID: string,
        Speed: number, -- BaseSpeed x every speed multiplier: read this, change it with SetSpeed / AddSpeedMultiplier
        BaseSpeed: number,
        SpeedMultipliers: { [{}]: number },
        Time: number,
        LastUpdate: number,
        Paused: boolean,
        Progress: {},
        Tracked: { [Instance]: any },
        AnimationsStopped: boolean?, -- see StopAnimations
        -- Part_Icles items this clock emitted, each with the connection that lets go of
        -- it when it's destroyed. Held strongly: a weak key can be collected while its
        -- Instance is still alive
        EngineItems: { [Instance]: RBXScriptConnection },
        ActiveTweens: { [ClockTween.Class]: true },
        TweenStepper: RBXScriptConnection?,
        PartIclesProxy: typeof(PartIcles)?,
        ForgeProxy: ForgeProxy?,
        ForgeEmits: { [() -> ()]: any }?, -- cleanup -> the emit it cleans up

        task: typeof(task),
        TweenInfo: typeof(TweenInfo),
        TweenService: ClockTweenService,

        MeshEmitter: MeshEmitter.Class,
        MeshEmitterV2: typeof(MeshEmitterV2),
        PartIcles: typeof(PartIcles),

        Changed: Signal.Signal<number, boolean>,
        Maid: Maid.Class
    },
    TimeManager
))

function TimeManager.new(initialSpeed: number?): Class
    local self: Class = setmetatable({
        ID = HttpService:GenerateGUID(false),
        Speed = initialSpeed or 1,
        BaseSpeed = initialSpeed or 1,
        SpeedMultipliers = {},
        Time = 0,
        LastUpdate = os.clock(),
        Progress = {},
        Tracked = {},
        EngineItems = {},
        ActiveTweens = {},
        Paused = false,

        task = nil,
        TweenInfo = nil,
        TweenService = nil,

        Changed = Signal.new(),
        Maid = Maid.new()
    }, TimeManager)

    self.task = self:GetCustomTask()
    self.TweenInfo = self:GetCustomTweenInfo()
    self.TweenService = self:GetCustomTweenService()
    self.Maid:GiveTask(self.Changed)

    -- Mesh emitter
    local meshEmitter = MeshEmitter.New({
        TimeManager = self
    })
    self.MeshEmitter = meshEmitter
    self.Maid:Add(meshEmitter)

    self.MeshEmitterV2 = MeshEmitterV2
    self.PartIcles = PartIcles

    self.Maid:GiveTask(task.spawn(function()
        while true do
            self:Advance()
            task.wait()
        end
    end))

    return self
end

-- Brings Time up to now at the current speed. Runs every frame, and before the speed or
-- pause changes so the time already passed is counted at the old rate
function TimeManager.Advance(self: Class)
    local now = os.clock()
    if not self.Paused then
        self.Time += (now - self.LastUpdate) * self.Speed
    end
    self.LastUpdate = now
end

-- How fast this clock is running right now: 0 while paused
function TimeManager.GetCurrentSpeed(self: Class): number
    return if self.Paused then 0 else self.Speed
end

function TimeManager.GetId(self: Class): string
    return self.ID
end

--[[
A clock of its own that runs on this one's time: it starts at this clock's Time and pause
state and follows its speed and pauses from then on. Its own speed multipliers
(`multiplier` here, and any added later with AddSpeedMultiplier) apply on top, so it runs
at this clock's Speed x its multipliers.

If this clock is destroyed first, the derived one carries on at the speed it had.
]]
function TimeManager.Derive(self: Class, multiplier: number?): Class
    self:Advance()

    local derived = TimeManager.new(self.Speed)
    derived.Time = self.Time
    derived.Paused = self.Paused
    if multiplier and multiplier ~= 1 then
        derived:AddSpeedMultiplier(multiplier)
    end

    derived.Maid:GiveTask(self.Changed:Connect(function(newSpeed: number, isPaused: boolean)
        derived:Advance()
        derived.BaseSpeed = newSpeed
        derived.Paused = isPaused
        derived:UpdateSpeed()
    end))

    return derived
end

-- Recalculates Speed from BaseSpeed and the multipliers, and tells listeners
function TimeManager.UpdateSpeed(self: Class)
    self:Advance()

    local speed = self.BaseSpeed
    for _, multiplier in self.SpeedMultipliers do
        speed *= multiplier
    end

    self.Speed = speed
    self.Changed:Fire(self.Speed, self.Paused)
end

-- Sets the speed before multipliers
function TimeManager.SetSpeed(self: Class, speed: number)
    self.BaseSpeed = speed
    self:UpdateSpeed()
end

-- Scales this clock's speed until the returned function is called. Multipliers stack by
-- multiplying (0.5 and 0.5 run it at a quarter speed) and 0 stops the clock
function TimeManager.AddSpeedMultiplier(self: Class, multiplier: number): () -> ()
    local key = {}
    self.SpeedMultipliers[key] = multiplier
    self:UpdateSpeed()

    return function()
        -- Destroyed since
        if not next(self) or self.SpeedMultipliers[key] == nil then
            return
        end

        self.SpeedMultipliers[key] = nil
        self:UpdateSpeed()
    end
end

function TimeManager.SetPaused(self: Class, paused: boolean)
    self:Advance()
    self.Paused = paused
    self.Changed:Fire(self.Speed, self.Paused)
end

function TimeManager.SpeedScaled(self: Class, num: number)
    return num * self.Speed
end

function TimeManager.Wait(self: Class, waitTime: number?, identifier: any?)
    if not waitTime then
        return task.wait()
    end

    local progress = 0
    local lastUpdate = os.clock()

    while progress < 1 do
        task.wait()

        if not self or not next(self) then
            break
        end

        local now = os.clock()
        progress += (now - lastUpdate) * self:GetCurrentSpeed() / waitTime
        lastUpdate = now

        if identifier then
            self.Progress[identifier] = progress
        end
    end

    if identifier then
        self.Progress[identifier] = nil
    end
end

function TimeManager.Delay(self: Class, waitTime: number?, func: (...any) -> ())
    return task.spawn(function(...)
        self:Wait(waitTime)
        func(...)
    end)
end

function TimeManager.PlayAnimation(
    self: Class,
    model: Model,
    animation: Animation,
    priority: Enum.AnimationPriority?,
    looped: boolean?,
    loadOnly: boolean?,
    ignoreYield: boolean?
)
    if self.AnimationsStopped then
        return Utils:PlayAnimation(model, animation, priority, looped, nil, true)
    end

    local animationTrack = Utils:PlayAnimation(model, animation, priority, looped, nil, loadOnly)

    if not animationTrack or not self.Maid then
        return animationTrack
    end

    self:AdjustSpeed(animationTrack)

    if not ignoreYield then
        repeat
            animationTrack:Play()
            animationTrack:Stop()
            task.wait()
        until animationTrack.Length > 0
        animationTrack:Play()
        self:AdjustSpeed(animationTrack)
    end
    return animationTrack
end

-- Play multiple animations at once - after all animationtracks are loaded and ready
function TimeManager.PlayAnimationsSynced(
    self: Class,
    entries: {
        {
            Model: Model,
            Animation: Animation,
            Priority: Enum.AnimationPriority?,
            Looped: boolean?
        }
    }
): { AnimationTrack }
    local tracks = {}
    for i, entry in entries do
        tracks[i] = self:PlayAnimation(entry.Model, entry.Animation, entry.Priority, entry.Looped, true)
    end
    if self.AnimationsStopped then
        return tracks
    end
    for _, track in tracks do
        track:Play()
    end
    return tracks
end

function TimeManager.PlaySound(self: Class, parent: BasePart, sound: Sound, doNotDestroy: boolean?)
    if not sound or not sound:IsA("Sound") then
        warn(`unable to play sound: {sound}`)
        return
    end

    local playingSound = Utils:PlaySound(parent, sound, true)
    if not playingSound then
        return
    end

    self:AdjustSpeed(playingSound)
    if not doNotDestroy then
        self:DestroySoundWhenDone(playingSound)
    end
    return playingSound
end

function TimeManager.PlaySoundAt(self: Class, position: Vector3, sound: Sound, doNotDestroy: boolean?)
    if not sound or not sound:IsA("Sound") then
        warn(`unable to play sound: {sound}`)
        return
    end

    local playingSound = Utils:PlaySoundAt(position, sound, true)
    self:AdjustSpeed(playingSound)
    if not doNotDestroy then
        self:DestroySoundWhenDone(playingSound)
    end
    return playingSound
end

-- A sound on this clock plays for longer when the clock is slow, so it's cleaned up on
-- the clock's time. It isn't the clock's to cut short: if the clock goes first, it plays
-- out in real time
function TimeManager.DestroySoundWhenDone(self: Class, sound: Sound)
    local length = if sound.TimeLength > 0 then sound.TimeLength else 10
    local remaining = length / math.max(self.Tracked[sound] or 1, 0.01) + 1

    task.spawn(function()
        while remaining > 0 and sound.Parent do
            local deltaTime = task.wait()
            remaining -= deltaTime * (if next(self) then self:GetCurrentSpeed() else 1)
        end
        sound:Destroy()
    end)
end

function TimeManager.GetScaledTime(self: Class, num: number, timeScaleOverride: number?): number
    if not num then
        return num
    end

    if timeScaleOverride then
        return num / timeScaleOverride
    end
    return num / self.Speed
end

function TimeManager.AdjustParticle(self: Class, particle: ParticleEmitter)
    local defaultMin, defaultMax = particle:GetAttribute("DefaultMin"), particle:GetAttribute("DefaultMax")
    if defaultMin and defaultMax then
        particle.Lifetime = NumberRange.new(self:GetScaledTime(defaultMin), self:GetScaledTime(defaultMax))
    elseif defaultMin then
        particle.Lifetime = NumberRange.new(self:GetScaledTime(defaultMin))
    elseif defaultMax then
        particle.Lifetime = NumberRange.new(self:GetScaledTime(defaultMax))
    end
end

function TimeManager.EmitScaled(self: Class, ancestor: Instance?, speedScale: number?): any
    if not ancestor then
        return
    end

    local emitList = ancestor:GetDescendants()
    table.insert(emitList, ancestor)

    for _, v in emitList do
        if v:IsA("ParticleEmitter") or v:IsA("Beam") then
            local thread = task.spawn(function()
                local emitDelay = tonumber(v:GetAttribute("EmitDelay")) or 0
                local emitCount = math.max(0, math.floor(tonumber(v:GetAttribute("EmitCount")) or 0))
                local emitDuration = tonumber(v:GetAttribute("EmitDuration")) or 0

                local tsStart = tonumber(v:GetAttribute("TimeScale_Start"))
                local tsEnd = tonumber(v:GetAttribute("TimeScale_End"))
                local tsDuration = tonumber(v:GetAttribute("TimeScale_Duration")) or 0

                if v:IsA("ParticleEmitter") then
                    if tsStart then
                        v.TimeScale = tsStart
                    elseif speedScale then
                        v.TimeScale = speedScale
                    end
                end

                if emitDelay > 0 then
                    self:wait(emitDelay)
                end

                if v:IsA("ParticleEmitter") and emitCount > 0 then
                    v:Emit(emitCount)
                end

                if emitDuration > 0 then
                    self:Toggle(v, true, nil, true)

                    if v:IsA("ParticleEmitter") and tsStart and tsEnd and tsDuration > 0 then
                        local elapsed = 0
                        while elapsed < tsDuration and v and v.Parent do
                            local alpha = elapsed / tsDuration
                            v.TimeScale = tsStart + (tsEnd - tsStart) * alpha
                            elapsed += task.wait()
                        end

                        if v and v.Parent then
                            v.TimeScale = tsEnd
                        end
                    end

                    self:wait(emitDuration)
                    if v and v.Parent then
                        self:Toggle(v, false, nil, true)
                    end
                end
            end)

            self.Maid:GiveTask(thread)
        end
    end

    return ancestor
end

local function reportEmitterError(message)
    task.spawn(error, message, 0)
end

local function emitParticle(particle: ParticleEmitter, emitCount: number)
    if emitCount > 0 then
        particle:Emit(emitCount)
    end
end

local function setParticleTimeScale(particle: ParticleEmitter, speedScale: number)
    particle.TimeScale = speedScale
end

local function toggleImmediate(emitter: Instance, value: boolean)
    emitter.Enabled = value
end

local function toggleEmitters(self, ancestor: Instance, value: boolean, duration: number?, ignoreDelay: boolean?)
    local emitList = ancestor:GetDescendants()
    table.insert(emitList, ancestor)
    for _, emitter in emitList do
        if emitter:IsA("ParticleEmitter") or emitter:IsA("Beam") or emitter:IsA("Trail") then
            local emitDelay = emitter:GetAttribute("EmitDelay") or 0
            if typeof(emitDelay) == "number" and (emitDelay <= 0 or ignoreDelay) and not duration then
                local success, result = pcall(toggleImmediate, emitter, value)
                if not success then
                    task.spawn(error, result, 0)
                end
            else
                local thread = task.spawn(function()
                    if emitDelay > 0 and not ignoreDelay then
                        self:wait(emitDelay)
                    end
                    emitter.Enabled = value
                    if duration then
                        local thread = task.spawn(function()
                            self:wait(duration)
                            emitter.Enabled = not value
                        end)
                        self.Maid:GiveTask(thread)
                    end
                end)
                self.Maid:GiveTask(thread)
            end
        end
    end
end

local function startEmitter(self, entry)
    local emitter = entry.Emitter
    if entry.IsParticle then
        emitParticle(emitter, entry.Count)
    end
    if entry.Duration > 0 then
        toggleEmitters(self, emitter, true, nil, true)
    end
end

local function stopEmitter(self, entry)
    local emitter = entry.Emitter
    if emitter and emitter.Parent then
        toggleEmitters(self, emitter, false, nil, true)
    end
end

function TimeManager.Emit(self: Class, ancestor: Instance?, speedScale: number?): any
    if not ancestor then
        return
    end
    self:TrackParticles(ancestor)

    local emitList = ancestor:GetDescendants()
    table.insert(emitList, ancestor)
    local groups = {}
    local orderedGroups = {}

    for _, emitter in emitList do
        local isParticle = emitter:IsA("ParticleEmitter")
        if not isParticle and not emitter:IsA("Beam") then
            continue
        end

        local emitDelay = tonumber(emitter:GetAttribute("EmitDelay")) or 0
        local emitCount = math.max(0, math.floor(tonumber(emitter:GetAttribute("EmitCount")) or 0))
        local emitDuration = tonumber(emitter:GetAttribute("EmitDuration")) or 0
        local ready = true
        if isParticle and speedScale then
            local success, message = pcall(setParticleTimeScale, emitter, speedScale)
            if not success then
                reportEmitterError(message)
                ready = false
            end
        end
        if not ready then
            continue
        end

        local delayTime = if emitDelay > 0 then emitDelay else 0
        local duration = if emitDuration > 0 then emitDuration else 0
        if delayTime == 0 and duration == 0 then
            if isParticle then
                local success, message = pcall(emitParticle, emitter, emitCount)
                if not success then
                    reportEmitterError(message)
                end
            end
            continue
        end

        local byDuration = groups[delayTime]
        if not byDuration then
            byDuration = {}
            groups[delayTime] = byDuration
        end
        local group = byDuration[duration]
        if not group then
            group = { Delay = delayTime, Duration = duration, Entries = {} }
            byDuration[duration] = group
            table.insert(orderedGroups, group)
        end
        table.insert(group.Entries, {
            Emitter = emitter,
            IsParticle = isParticle,
            Count = emitCount,
            Duration = duration
        })
    end

    for _, group in orderedGroups do
        local thread = task.spawn(function()
            if group.Delay > 0 then
                self:wait(group.Delay)
            end
            local active = {}
            for _, entry in group.Entries do
                local success, message = pcall(startEmitter, self, entry)
                if success then
                    if group.Duration > 0 then
                        table.insert(active, entry)
                    end
                else
                    reportEmitterError(message)
                end
            end
            if group.Duration > 0 then
                self:wait(group.Duration)
                for _, entry in active do
                    local success, message = pcall(stopEmitter, self, entry)
                    if not success then
                        reportEmitterError(message)
                    end
                end
            end
        end)
        self.Maid:GiveTask(thread)
    end
    return ancestor
end

function TimeManager.Toggle(
    self: Class,
    ancestor: Instance?,
    value: boolean,
    duration: number?,
    ignoreDelay: boolean?
): BasePart | Model
    if not ancestor then
        return
    end
    self:TrackParticles(ancestor)
    toggleEmitters(self, ancestor, value, duration, ignoreDelay)
    return ancestor
end

function TimeManager.ToggleParticles(
    self: Class,
    ancestor: Instance?,
    value: boolean,
    duration: number
): BasePart | Model
    if not ancestor then
        return
    end
    self:TrackParticles(ancestor)

    local emitList = ancestor:GetDescendants()
    table.insert(emitList, ancestor)

    for _, any: ParticleEmitter in emitList do
        if any:IsA("ParticleEmitter") then
            any.Enabled = value

            if duration then
                local thread = task.spawn(function()
                    self:wait(duration)
                    any.Enabled = not value
                end)

                self.Maid:GiveTask(thread)
            end
        end
    end

    return ancestor
end

function TimeManager.Rocks(self: Class, properties: {})
    local defaultProperties = {
        amount = 15,
        minSideForce = 10,
        maxSideForce = 40,
        minYForce = 65,
        maxYForce = 130,
        minRotation = 5,
        maxRotation = 10,

        anchored = false,
        filter = {},
        transparency = 0,
        position = Vector3.new(),
        tweenSizeTime = 0.1,
        mass = 1,
        radius = 0,
        collide = false
    }

    properties = properties or defaultProperties

    for i, v in pairs(defaultProperties) do
        if properties[i] == nil then
            properties[i] = defaultProperties[i]
        end
    end

    local rand = Random.new()
    local minXZForce, maxXZForce = properties["minSideForce"], properties["maxSideForce"]
    local minYForce, maxYForce = properties["minYForce"], properties["maxYForce"]

    local pos = properties["position"]
    local radius = properties["radius"]

    for i = 1, properties["amount"] do
        local thread = task.spawn(function()
            local offsetPos = pos + Vector3.new(rand:NextNumber(-radius, radius), 0.5, rand:NextNumber(-radius, radius))
            local direction = Vector3.new(0, -10, 0)

            local rayParams = RaycastParams.new()
            rayParams.IncludeInstances = nil
            rayParams.ExcludeInstances = properties["filter"] or {}

            local rayResult = workspace:Raycast(offsetPos, direction, rayParams)

            local rockPos = rayResult and rayResult.Position or offsetPos
            local rockMaterial = properties["useColorAndMaterial"] and properties["material"]
                or (rayResult and rayResult.Material or properties["material"])
            local rockColor = properties["useColorAndMaterial"] and properties["color"]
                or (rayResult and rayResult.Instance.Color or properties["color"])

            local rock = script:FindFirstChild("Cone"):Clone()

            local particle
            if properties["useParticle"] then
                particle = properties["useParticle"]:Clone()
                particle.Enabled = true
                particle.Parent = rock
            end

            rock.CFrame = CFrame.new(rockPos)
            rock.CustomPhysicalProperties = PhysicalProperties.new(properties["mass"], 0.3, 0.5, 1, 1)

            rock.Anchored = properties["anchored"]
            rock.Transparency = properties["transparency"]

            local velocityX = rand:NextNumber(-maxXZForce, maxXZForce)
            local velocityY = rand:NextNumber(minYForce, maxYForce)
            local velocityZ = rand:NextNumber(-maxXZForce, maxXZForce)

            local impulseVector = Vector3.new(velocityX, velocityY, velocityZ)
            rock.Velocity = impulseVector

            local rotationX = math.random() > 0.5
                    and rand:NextNumber(properties["minRotation"], properties["maxRotation"])
                or rand:NextNumber(-properties["minRotation"], -properties["maxRotation"])
            local rotationY = math.random() > 0.5
                    and rand:NextNumber(properties["minRotation"], properties["maxRotation"])
                or rand:NextNumber(-properties["minRotation"], -properties["maxRotation"])
            local rotationZ = math.random() > 0.5
                    and rand:NextNumber(properties["minRotation"], properties["maxRotation"])
                or rand:NextNumber(-properties["minRotation"], -properties["maxRotation"])

            local rotationVelocity = Vector3.new(rotationX, rotationY, rotationZ)
            rock.RotVelocity = rotationVelocity
            rock.Parent = game.Workspace.CurrentCamera

            if properties["useParticle"] then
                print("T-T")
            else
                task.spawn(function()
                    self:wait(2)
                    Debris:AddItem(rock, 1)
                end)
            end
        end)
        self.Maid:Add(thread)
    end
end

function TimeManager.ToggleBeams(self: Class, part: any, value: boolean, duration: number?): BasePart | Model
    self:TrackParticles(part)

    local emitList = part:GetDescendants()
    table.insert(emitList, part)

    for _, any: ParticleEmitter in emitList do
        if any:IsA("Beam") then
            any.Enabled = value

            if duration then
                local thread = task.spawn(function()
                    self:wait(duration)
                    any.Enabled = not value
                end)

                self.Maid:GiveTask(thread)
            end
        end
    end

    return part
end

-- Spawn but and emit vfx lifetime is optional arg, but default lifetime is 5 sec
function TimeManager.CastVFX(self: Class, object: BasePart | Model, cframe: CFrame, lifeTime: number?): BasePart | Model
    local newObject = object:Clone()
    newObject.Parent = game.Workspace.CurrentCamera
    newObject:PivotTo(cframe)
    Utils:LockObject(newObject)

    self:Debris(newObject, lifeTime or 5)
    self:Emit(newObject)

    return newObject
end

-- Spawn but and emit vfx lifetime is optional arg, but default lifetime is 5 sec
function TimeManager.CastVFXScaled(
    self: Class,
    object: BasePart | Model,
    cframe: CFrame,
    lifeTime: number?
): BasePart | Model
    local newObject = object:Clone()
    newObject.Parent = game.Workspace.CurrentCamera
    newObject:PivotTo(cframe)
    Utils:LockObject(newObject)

    self:Debris(newObject, lifeTime or 5)
    self:EmitScaled(newObject)

    return newObject
end

-- Spawn but do NOT emit vfx lifetime is optional arg, but default lifetime is 5 sec
function TimeManager.SpawnVFX(
    self: Class,
    object: BasePart | Model,
    cframe: CFrame,
    lifeTime: number?
): BasePart | Model
    local newObject = object:Clone()
    newObject.Parent = game.Workspace.CurrentCamera
    newObject:PivotTo(cframe)
    Utils:LockObject(newObject)

    self:Debris(newObject, lifeTime or 5)

    return newObject
end

function TimeManager.AdjustParticlesInPart(self: Class, part: Instance)
    for _, descendant in part:GetDescendants() do
        if descendant:IsA("ParticleEmitter") then
            self:AdjustParticle(descendant)
        end
    end
end

function TimeManager.SaveParticleDefaults(self: Class, particle: ParticleEmitter)
    local lifetime = particle.Lifetime
    particle:SetAttribute("DefaultMin", lifetime.Min)
    particle:SetAttribute("DefaultMax", lifetime.Max)
end

function TimeManager.AdjustSpeed(self: Class, input: AnimationTrack | Sound, newSpeed: number?)
    local inputType = typeof(input)

    if inputType == "Instance" then
        if input:IsA("AnimationTrack") then
            self:AdjustAnimationTrack(input, newSpeed)
        elseif input:IsA("Sound") then
            self:AdjustSound(input, newSpeed)
        end
    end
end

-- Stops the animations playing through this time manager and lets go of them: from now on
-- its animations only load (PlayAnimation still returns the track) and it no longer
-- adjusts their speed. Tracks are shared per model and animation, so this is how a newer
-- VFX takes over the body (see UnitVFXInfo.Overlap). Sounds and everything else it runs
-- carry on
function TimeManager.StopAnimations(self: Class)
    self.AnimationsStopped = true

    for tracked in table.clone(self.Tracked) do
        if typeof(tracked) == "Instance" and tracked:IsA("AnimationTrack") then
            self.Tracked[tracked] = nil
            tracked:Stop()
        end
    end
end

function TimeManager.MoveBazier(
    self: Class,
    part: BasePart,
    startCF: CFrame,
    endCF: CFrame,
    duration: number
): RBXScriptConnection
    local startPos = startCF.Position
    local endPos = endCF.Position

    local controlPos = (startPos + endPos) / 2 + Vector3.new(math.random(-8, 8), math.random(4, 8), math.random(-8, 8))

    local startTime = self.Time
    local conn

    conn = RunService.Heartbeat:Connect(function()
        if not part or not part.Parent then
            conn:Disconnect()
            return
        end

        local alpha = (self.Time - startTime) / duration
        if alpha >= 1 then
            part.CFrame = endCF
            conn:Disconnect()
            return
        end

        local pos = Utils:Bezier(startPos, controlPos, endPos, alpha)
        part.CFrame = CFrame.new(pos)
    end)

    self.Maid:Add(conn)

    return conn
end

-- Below this a sound is paused instead of slowed: PlaybackSpeed can't be 0
local MIN_SOUND_SPEED = 0.01

-- Plays `sound` at `newSpeed` (its own speed if nil) x the clock's speed, and keeps it
-- there as the clock changes. Its pitch drops with it
function TimeManager.AdjustSound(self: Class, sound: Sound, newSpeed: number?)
    local newSpeed = newSpeed or self.Tracked[sound] or sound.PlaybackSpeed
    local isNew = self.Tracked[sound] == nil
    self.Tracked[sound] = newSpeed

    local heldByClock = false
    local function update()
        local speed = self.Tracked[sound] * self:GetCurrentSpeed()
        if speed < MIN_SOUND_SPEED then
            if sound.IsPlaying then
                heldByClock = true
                sound:Pause()
            end
            return
        end

        sound.PlaybackSpeed = speed
        if heldByClock then
            heldByClock = false
            sound:Resume()
        end
    end

    if isNew then
        local connection, ended, destroying
        local function untrack()
            self.Tracked[sound] = nil
            connection:Disconnect()
            ended:Disconnect()
            destroying:Disconnect()
        end

        connection = self.Changed:Connect(update)
        ended = sound.Ended:Connect(untrack)
        destroying = sound.Destroying:Connect(untrack)
        self.Maid:GiveTasks(connection, ended, destroying)
    end

    update()
end

function TimeManager.AdjustAnimationTrack(self: Class, animationTrack: AnimationTrack, newSpeed: number?)
    -- Its tracks may be playing for another VFX now (see StopAnimations)
    if self.AnimationsStopped then
        return
    end

    local newSpeed = newSpeed or animationTrack.Speed
    animationTrack:AdjustSpeed(self:SpeedScaled(newSpeed))

    if not self.Tracked[animationTrack] then
        local connection
        connection = self.Changed:Connect(function()
            -- Untracked by StopAnimations: let go of it
            if animationTrack and animationTrack.IsPlaying and self.Tracked[animationTrack] ~= nil then
                local speed = self.Tracked[animationTrack]
                animationTrack:AdjustSpeed(self:SpeedScaled(speed))
            else
                self.Tracked[animationTrack] = nil
                if connection then
                    connection:Disconnect()
                    connection = nil
                end
            end
        end)
        local ended = animationTrack.Ended:Once(function()
            self.Tracked[animationTrack] = nil
            if connection then
                connection:Disconnect()
                connection = nil
            end
        end)
        local destroying = animationTrack.Destroying:Once(function()
            self.Tracked[animationTrack] = nil
            if connection then
                connection:Disconnect()
                connection = nil
            end
        end)

        self.Maid:GiveTasks(connection, ended, destroying)
    end

    self.Tracked[animationTrack] = newSpeed
end

function TimeManager.Debris(self: Class, item: Instance, lifeTime: number)
    local thread = task.spawn(function()
        self:wait(lifeTime)
        if item and item.Parent then
            item:Destroy()
        end
    end)

    self.Maid:GiveTask(function()
        pcall(task.cancel, thread)
        if item and item.Parent then
            item:Destroy()
        end
    end)
end

function TimeManager.GetCustomTask(self: Class): typeof(task)
    return setmetatable({
        wait = function(...)
            return self:Wait(...)
        end,
        delay = function(...)
            return self:Delay(...)
        end
    }, { __index = task })
end

-- TweenInfo in this clock's seconds, for `self.TweenService`, whose tweens apply the
-- clock's speed as they play. Defaults to Linear, where TweenInfo.new defaults to Quad
function TimeManager.GetCustomTweenInfo(self: Class): typeof(TweenInfo)
    return {
        new = function(
            duration: number?,
            easingStyle: Enum.EasingStyle?,
            easingDirection: Enum.EasingDirection?,
            repeatCount: number?,
            reverse: boolean?,
            delayTime: number?
        ): TweenInfo
            return TweenInfo.new(
                duration or 1,
                easingStyle or Enum.EasingStyle.Linear,
                easingDirection or Enum.EasingDirection.In,
                repeatCount or 0,
                reverse or false,
                delayTime or 0
            )
        end
    }
end

function TimeManager.GetCustomTweenService(self: Class): ClockTweenService
    local function onActiveChanged(tween: ClockTween.Class, isActive: boolean)
        -- Destroyed since
        if not next(self) then
            return
        end

        -- Like TweenService: a tween that starts on a property another one is driving
        -- cancels that one
        if isActive then
            for other in table.clone(self.ActiveTweens) do
                if other == tween or other.Instance ~= tween.Instance then
                    continue
                end

                for property in tween.Goals do
                    if other.Goals[property] ~= nil then
                        other:Cancel()
                        break
                    end
                end
            end
        end

        self.ActiveTweens[tween] = if isActive then true else nil
        self:UpdateTweenStepper()
    end

    return {
        Create = function(_, instance: Instance, tweenInfo: TweenInfo, goals: { [string]: any })
            local tween = ClockTween.new(instance, tweenInfo, goals)
            tween.OnActiveChanged = onActiveChanged
            return tween
        end,
        GetValue = function(_, alpha: number, easingStyle: Enum.EasingStyle, easingDirection: Enum.EasingDirection)
            return TweenService:GetValue(alpha, easingStyle, easingDirection)
        end
    }
end

-- Steps the playing tweens every frame, and only while there are any
function TimeManager.UpdateTweenStepper(self: Class)
    local hasTweens = next(self.ActiveTweens) ~= nil

    if hasTweens and not self.TweenStepper then
        self.TweenStepper = RunService.Heartbeat:Connect(function(deltaTime: number)
            self:StepTweens(deltaTime)
        end)
        self.Maid.TweenStepper = self.TweenStepper
    elseif not hasTweens and self.TweenStepper then
        self.TweenStepper = nil
        self.Maid.TweenStepper = nil
    end
end

function TimeManager.StepTweens(self: Class, deltaTime: number)
    local clockDeltaTime = deltaTime * self:GetCurrentSpeed()
    if clockDeltaTime <= 0 then
        return
    end

    for tween in table.clone(self.ActiveTweens) do
        tween:Step(clockDeltaTime)
    end
end

-- ForgeVFX that plays at this TimeManager's speed and follows it as it changes. Each emit
-- plays a clone of the vfx (the original is never modified). Emits don't need the
-- TimeManager once started: Destroy lets them finish, ForceDestroy cuts them.
function TimeManager.GetForge(self: Class): ForgeProxy
    if not IsClient then
        warn(`Can't get ForgeVFX on server!`)
        return
    end

    if self.ForgeProxy then
        return self.ForgeProxy
    end

    ForgeVFX.init()

    -- cleanup for each emit that's still playing
    local playing = {}
    self.ForgeEmits = playing

    local proxy = {}

    self.Maid:GiveTask(self.Changed:Connect(function()
        local speed = self:GetCurrentSpeed()
        for _, env in playing do
            env:SetSpeed(speed)
        end
    end))

    function proxy.Emit(_, ...: Instance)
        local clones = {}
        for i, object in { ... } do
            local clone = object:Clone()
            ForgeVFX.adopt(clone)
            -- same parent keeps its world position and any references outside the vfx
            clone.Parent = object.Parent
            clones[i] = clone
        end

        local env = ForgeVFX.emit(table.unpack(clones))
        env:SetSpeed(self:GetCurrentSpeed())

        local function cleanup()
            if not playing[cleanup] then
                return
            end
            playing[cleanup] = nil

            env:Clear()
            for _, clone in clones do
                if clone.Parent then
                    clone:Destroy()
                end
            end
        end

        playing[cleanup] = env
        env.Finished:finally(cleanup)

        return env
    end

    self.ForgeProxy = proxy
    return proxy
end

-- Need to adjust rest of functions
function TimeManager.GetMeshEmitter(self: Class): MeshEmitter.Class
    return self.MeshEmitter
end

function TimeManager.GetMeshEmitterV2(self: Class): typeof(MeshEmitterV2)
    if not IsClient then
        warn(`Can't get MeshEmitterV2 on server!`)
        return
    end

    return setmetatable({ TimeManager = self }, { __index = MeshEmitterV2 })
end

-- Runs a Part_Icles item (and everything under it) at this clock's speed, now and as it
-- changes, on top of whatever timescale the effect was authored with. The Part_Icles this
-- clock hands out (GetParticles) does this for everything emitted through it
function TimeManager.TrackParticles(self: Class, item: Instance)
    if not IsClient then
        return
    end

    if not self.EngineItems[item] then
        self.EngineItems[item] = item.Destroying:Connect(function()
            -- Destroyed since
            if not next(self) then
                return
            end

            local connection = self.EngineItems[item]
            self.EngineItems[item] = nil
            if connection then
                connection:Disconnect()
            end
        end)

        if not self.Maid.ParticleSpeed then
            self.Maid.ParticleSpeed = self.Changed:Connect(function()
                local speed = self:GetCurrentSpeed()
                for trackedItem in self.EngineItems do
                    PartIcles:AbsoluteSetClockScale(trackedItem, speed)
                end
            end)
        end
    end

    PartIcles:AbsoluteSetClockScale(item, self:GetCurrentSpeed())
end

local particleTrackedMethods = {
    Emit = true,
    EmitAnimate = true,
    EnableEmit = true,
    EnableEmitAt = true,
    AbsoluteEmit = true,
    AbsoluteEmitAt = true,
    Enable = true,
    AbsoluteEnable = true
}

function TimeManager.GetParticles(self: Class): typeof(PartIcles)
    if not IsClient then
        warn(`Can't get Part_Icles on server!`)
        return
    end

    if self.PartIclesProxy then
        return self.PartIclesProxy
    end

    local proxy
    local wrappers = {}

    proxy = setmetatable({}, {
        __index = function(_, key)
            local member = PartIcles[key]
            if type(member) ~= "function" then
                return member
            end

            local wrapper = wrappers[key]
            if not wrapper then
                wrapper = function(caller, ...)
                    if caller ~= proxy then
                        return member(caller, ...)
                    end

                    if particleTrackedMethods[key] then
                        local item = ...
                        if self.EngineItems and typeof(item) == "Instance" then
                            self:TrackParticles(item)
                        end
                    end

                    return member(PartIcles, ...)
                end
                wrappers[key] = wrapper
            end
            return wrapper
        end
    })

    self.PartIclesProxy = proxy
    return proxy
end

function TimeManager.Destroy(self: Class)
    -- Effects of a stopped clock would stay frozen for good, so they're let go to finish
    local isStopped = self:GetCurrentSpeed() <= 0

    for item, connection in self.EngineItems do
        connection:Disconnect()
        pcall(function()
            if item:GetAttribute("Transformed") then
                PartIcles:Disable(item)
            end
            for _, descendant in item:GetDescendants() do
                if descendant:GetAttribute("Transformed") then
                    PartIcles:Disable(descendant)
                end
            end
            if isStopped then
                PartIcles:AbsoluteSetClockScale(item, nil)
            end
        end)
    end
    table.clear(self.EngineItems)

    if isStopped and self.ForgeEmits then
        for _, env in self.ForgeEmits do
            env:SetSpeed(1)
        end
    end

    -- Cancelled so nothing is left waiting on their Completed
    for tween in table.clone(self.ActiveTweens) do
        tween:Cancel()
    end

    self.Maid:Destroy()

    setmetatable(self, nil)
    table.clear(self)
end

-- VFXMaid:Destroy(true) calls this. Unlike Destroy, it also cuts ForgeVFX emits that are
-- still playing
function TimeManager.ForceDestroy(self: Class)
    if self.ForgeEmits then
        for cleanup in self.ForgeEmits do
            cleanup()
        end
    end

    self:Destroy()
end

TimeManager.wait = TimeManager.Wait
TimeManager.delay = TimeManager.Delay

return TimeManager
