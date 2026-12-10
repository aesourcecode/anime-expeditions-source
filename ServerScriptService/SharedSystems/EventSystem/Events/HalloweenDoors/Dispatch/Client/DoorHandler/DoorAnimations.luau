local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local EventInfo = require(ReplicatedStorage.Shared.Information.Events.HalloweenDoors)
local DoorLookup = require(script.Parent.DoorLookup)

local AnimationOverrideWeight = 100
local HasPreloadedDoorAnimations = false

local DoorAnimations = {}

function DoorAnimations.GetTrackDuration(track: AnimationTrack?, fallbackDuration: number): number
    if track and track.Length > 0 then
        return track.Length / math.max(track.Speed, 0.001)
    end
    return fallbackDuration
end

function DoorAnimations.PreloadDoorAnimations(doorModel: Model)
    if HasPreloadedDoorAnimations then
        return
    end

    local animations = DoorLookup.GetDoorAnimations(doorModel)
    if not animations then
        return
    end

    local toPreload = {}
    for _, child in animations:GetChildren() do
        if child:IsA("Animation") then
            table.insert(toPreload, child)
        end
    end
    if #toPreload == 0 then
        return
    end

    HasPreloadedDoorAnimations = true
    task.spawn(function()
        local ok = pcall(ContentProvider.PreloadAsync, ContentProvider, toPreload)
        if not ok then
            HasPreloadedDoorAnimations = false
        end
    end)
end

local function EnsureDoorAnimator(doorModel: Model): Animator?
    local controller = doorModel:FindFirstChildOfClass("AnimationController")
    if not controller then
        return nil
    end

    local animator = controller:FindFirstChildOfClass("Animator")
    if animator then
        return animator
    end

    animator = Instance.new("Animator")
    animator.Parent = controller
    return animator
end

local function ForcePlayTrack(track: AnimationTrack?)
    if not track then
        return
    end

    track.Priority = Enum.AnimationPriority.Action4
    track.Looped = false
    track:Play(0, AnimationOverrideWeight, 1)
    track:AdjustWeight(AnimationOverrideWeight, 0)
end

function DoorAnimations.PlayModelAnimation(model: Model, animation: Animation?): AnimationTrack?
    if not animation or not animation:IsA("Animation") then
        return nil
    end

    local track = Utils:PlayAnimation(model, animation, Enum.AnimationPriority.Action4, false, true)
    ForcePlayTrack(track)
    print(`HalloweenDoors playing animation: {animation.Name}`)
    return track
end

function DoorAnimations.PlayDoorAnimation(doorModel: Model, animation: Animation?): AnimationTrack?
    if not animation or not animation:IsA("Animation") then
        return nil
    end

    local animator = EnsureDoorAnimator(doorModel)
    if not animator then
        return nil
    end

    for _, playingTrack in animator:GetPlayingAnimationTracks() do
        playingTrack:Stop(0)
    end

    local track = animator:LoadAnimation(animation)
    ForcePlayTrack(track)
    print(`HalloweenDoors playing animation: {animation.Name}`)
    return track
end

function DoorAnimations.PlayTreatVfx(doorModel: Model)
    local candyThrowPart = doorModel:FindFirstChild("CandyThrowPart")
    if not candyThrowPart then
        return
    end

    local emitters = {}
    for _, child in candyThrowPart:GetChildren() do
        if child:IsA("ParticleEmitter") then
            child.Enabled = true
            table.insert(emitters, child)
        end
    end

    if #emitters == 0 then
        return
    end

    task.delay(1, function()
        for _, emitter in emitters do
            if emitter.Parent then
                emitter.Enabled = false
            end
        end
    end)
end

function DoorAnimations.HoldOpeningDoorAtEnd(
    sequence: {
        OpeningDoorTrack: AnimationTrack?,
        IsClosingDoor: boolean,
        OpeningDoorHeld: boolean,
        OpeningDoorHoldThread: thread?,
        HasCleanedUp: boolean
    },
    track: AnimationTrack,
    holdEarlySeconds: number
)
    sequence.OpeningDoorTrack = track
    sequence.IsClosingDoor = false
    sequence.OpeningDoorHeld = false

    if sequence.OpeningDoorHoldThread then
        task.cancel(sequence.OpeningDoorHoldThread)
        sequence.OpeningDoorHoldThread = nil
    end

    local trackLength = track.Length
    if trackLength <= 0 then
        trackLength = EventInfo:GetOpeningDoorDuration()
    end
    local holdDelay = math.max(0, (trackLength / math.max(track.Speed, 0.001)) - holdEarlySeconds)

    sequence.OpeningDoorHoldThread = task.delay(holdDelay, function()
        sequence.OpeningDoorHoldThread = nil
        if sequence.HasCleanedUp or sequence.IsClosingDoor or sequence.OpeningDoorHeld then
            return
        end
        if not track.IsPlaying then
            return
        end

        sequence.OpeningDoorHeld = true
        track:AdjustSpeed(0)
        track:AdjustWeight(AnimationOverrideWeight, 0)
    end)
end

function DoorAnimations.StopOpeningDoorTrack(sequence: {
    IsClosingDoor: boolean,
    OpeningDoorHoldThread: thread?,
    OpeningDoorTrack: AnimationTrack?
})
    sequence.IsClosingDoor = true

    if sequence.OpeningDoorHoldThread then
        task.cancel(sequence.OpeningDoorHoldThread)
        sequence.OpeningDoorHoldThread = nil
    end

    local openingTrack = sequence.OpeningDoorTrack
    if openingTrack then
        openingTrack:Stop(0)
        sequence.OpeningDoorTrack = nil
    end
end

return DoorAnimations
