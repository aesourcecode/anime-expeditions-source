local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- The ghost's flight effects (from Perona's Skill2 ghost) sit in the rig under every
-- instance with this name, off until the dash
local DASH_VFX_NAME = "DashVFX"
local DASH_TIME = 0.35
local ARC_HEIGHT = 3
local STAND_OFF = 1 -- studs short of the target, along the dash
local FALLBACK_OFFSET_Y = -1.5 -- below the landing, for an explosion with no ground found under it

local FLAT = Vector3.new(1, 0, 1)

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    local dashEffects = {}
    for _, descendant in unit:GetDescendants() do
        if descendant.Name == DASH_VFX_NAME then
            table.insert(dashEffects, descendant)
        end
    end

    local function setDashEffects(enabled: boolean)
        for _, effect in dashEffects do
            if enabled then
                particles:AbsoluteEnable(effect)
            else
                particles:AbsoluteDisable(effect)
            end
        end
    end

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    -- Turned off before a cut sends it home, so the trail isn't dragged back from the
    -- enemy
    vfxMaid:GiveTasks(function()
        setDashEffects(false)
    end)
    -- The dash only returns home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    local from = startCFrame.Position
    local landing = SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame, STAND_OFF)
    local to = landing.Position
    local apex = from:Lerp(to, 0.5) + Vector3.new(0, ARC_HEIGHT, 0)
    local heading = landing.LookVector

    setDashEffects(true)
    SkillVFXUtils:Animate(params, DASH_TIME, function(alpha)
        -- Eased in, so it picks up speed into the enemy
        local position, tangent = SkillVFXUtils:QuadraticBezier(alpha ^ 2, from, apex, to)
        local pitch = math.atan2(tangent.Y, (tangent * FLAT).Magnitude)
        rootPart.CFrame = CFrame.lookAt(position, position + heading) * CFrame.Angles(pitch, 0, 0)
        if alpha < 1 then
            return
        end

        -- Bursts on the enemy and is back home the same frame, hidden by the explosion
        setDashEffects(false)
        local fallback = to + Vector3.new(0, FALLBACK_OFFSET_Y, 0)
        local ground = SkillVFXUtils:GetGroundBelow(params, unit, fallback) or fallback
        SkillVFXUtils:Emit(params, meshes.Explosion, CFrame.new(ground))
        rootPart.CFrame = startCFrame
    end)

    task.wait(DASH_TIME)
end

return Skill
