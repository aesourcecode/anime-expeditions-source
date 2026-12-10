local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))

-- $PeronaPassive2's Special Ghost bursting where it touched an enemy. It has no assets of
-- its own: it plays Skill3's explosion and sound, fetched from Skill3 (which may not be
-- loaded yet), grown by params.HitboxScale (the explosion's radius bonus)
local EXPLOSION_SKILL = "Skill3"
-- Skill3's ghost is thrown at 0.683s and bursts 0.5s later, this far into its sound
local BURST_SOUND_TIME = 0.683 + 0.5
local FALLBACK_OFFSET_Y = -1.5 -- below the ghost's point, if no ground is found under it

local Skill = {}

-- Skill3's own explosion sound if it has one, otherwise its skill sound from where its
-- burst lands
local function playBurstSound(params: Types.SkillParameters, sounds: Instance?, position: Vector3)
    if not sounds then
        return
    end

    local explosionSound = sounds:FindFirstChild("Explosion")
    local sound = if explosionSound and explosionSound:IsA("Sound")
        then explosionSound
        else sounds:FindFirstChildOfClass("Sound")
    if not sound then
        return
    end

    local playingSound = params.TimeManager:PlaySoundAt(position, sound)
    if playingSound and sound ~= explosionSound then
        playingSound.TimePosition = BURST_SOUND_TIME
    end
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local explosionSkill = AssetLoader:GetVFXAsset(params.VFXName, EXPLOSION_SKILL)
    if not explosionSkill then
        return
    end

    local meshes = explosionSkill:WaitForChild("Meshes")
    local particles = params.TimeManager:GetParticles()

    local fallback = params.TargetCFrame.Position + Vector3.new(0, FALLBACK_OFFSET_Y, 0)
    local landing = SkillVFXUtils:GetGroundBelow(params, unit, fallback) or fallback

    local explosion = SkillVFXUtils:Spawn(params, meshes.Explosion, CFrame.new(landing))
    local scale = params.HitboxScale
    if scale and scale ~= 1 and explosion:IsA("Model") then
        explosion:ScaleTo(explosion:GetScale() * scale)
    end
    particles:AbsoluteEmit(explosion)

    playBurstSound(params, explosionSkill:FindFirstChild("Sounds"), landing)
end

return Skill
