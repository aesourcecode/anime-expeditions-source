local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- // Tuning, in seconds at 1x game speed. These stand in for the animation markers, so
-- tune them in Studio
local SWORDS_APPEAR_AT = 0.5 -- "Start" marker on SwordStart: swords show, Fx and swords emit
local LOOP_AT = 1.5 -- "End" marker on SwordStart: the idle loops take over
local HIDE_SWORDS_AFTER = 2 -- swords hide this long into the end animations
local FX_LINGER = 1 -- after the swords hide, how long Fx keeps going before it's cleaned up
local FX_GROUND_OFFSET = -2.85 -- Fx height relative to his root
local DEFAULT_DURATION = 20 -- only used if the server didn't send the domain's duration

local BODY_PRIORITY = Enum.AnimationPriority.Action2
-- A resting pose only: above his normal idle (Idle) but below every Action priority, so
-- any attack fully overrides it and he falls back into the domain pose between attacks
local BODY_IDLE_PRIORITY = Enum.AnimationPriority.Movement
local SWORDS_PRIORITY = Enum.AnimationPriority.Action3

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid
    local duration = params.Duration or DEFAULT_DURATION

    SkillVFXUtils:PlaySound(params, sounds, unit.HumanoidRootPart)

    -- His placed spot, not his root: he may be mid-teleport from an attack when this
    -- starts
    local origin = params.UnitCFrame
    local fxOffset = CFrame.new(0, FX_GROUND_OFFSET, 0)

    local swords = SkillVFXUtils:Spawn(params, meshes.Swords, origin)
    local fx = SkillVFXUtils:Spawn(params, meshes.Fx, origin * fxOffset)

    -- Hidden until the cast reaches them; each part keeps its own transparency for when
    -- they show
    local swordParts = {}
    for _, part in swords:GetDescendants() do
        if not part:IsA("MeshPart") then
            continue
        end
        swordParts[part] = part.Transparency
        part.Transparency = 1
    end

    local function setSwordsVisible(visible: boolean)
        for part, transparency in swordParts do
            part.Transparency = if visible then transparency else 1
        end
    end

    -- The server zone follows him when Flash Blossom relocates him, so the domain does
    -- too
    local replica = params.Replica
    if replica then
        vfxMaid:GiveTask(replica:OnSet({ "CFrame" }, function(newCFrame: CFrame)
            swords:PivotTo(newCFrame)
            fx:PivotTo(newCFrame * fxOffset)
        end))
    end

    local function playPhase(
        bodyAnimation: Animation,
        swordsAnimation: Animation,
        bodyPriority: Enum.AnimationPriority,
        looped: boolean
    )
        local tracks = timeManager:PlayAnimationsSynced({
            { Model = unit, Animation = bodyAnimation, Priority = bodyPriority, Looped = looped },
            { Model = swords, Animation = swordsAnimation, Priority = SWORDS_PRIORITY, Looped = looped }
        })
        vfxMaid:GiveTasks(table.unpack(tracks))
        return tracks
    end

    local function stopPhase(tracks: { AnimationTrack })
        for _, track in tracks do
            track:Stop()
        end
    end

    local startTracks = playPhase(animations.Start, animations.SwordStart, BODY_PRIORITY, false)

    task.wait(SWORDS_APPEAR_AT)
    setSwordsVisible(true)
    particles:AbsoluteEmit(fx)
    particles:AbsoluteEmit(swords)

    task.wait(math.max(LOOP_AT - SWORDS_APPEAR_AT, 0))
    stopPhase(startTracks)
    local idleTracks = playPhase(animations.Idle, animations.SwordIdle, BODY_IDLE_PRIORITY, true)

    -- Hold so the swords vanish as the domain ends on the server
    task.wait(math.max(duration - LOOP_AT - HIDE_SWORDS_AFTER, 0))
    stopPhase(idleTracks)
    playPhase(animations.End, animations.SwordEnd, BODY_PRIORITY, false)

    task.wait(HIDE_SWORDS_AFTER)
    setSwordsVisible(false)
    particles:AbsoluteDisable(fx)

    task.wait(FX_LINGER)
end

return Skill
