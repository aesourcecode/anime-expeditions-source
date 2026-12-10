local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local FIREBALL_COUNT = 4
local FIREBALL_GAP = 0.075
local GATHER_HEIGHT = 15
local RISE_TIME = 0.15
local RISE_HEIGHT = 0.5
local FLIGHT_TIME = 0.8
local FLIGHT_SWING = 15
local BIG_FIREBALL_LIFT = 2.5
local BIG_FIREBALL_LIFT_TIME = 0.3
local BIG_FIREBALL_FALL_TIME = 1.1
local IMPACT_SINK = 1.5

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local vfxMaid = params.VFXMaid

    local unitCFrame = params.UnitCFrame
    local targetCFrame = params.TargetCFrame
    local gatherCFrame = targetCFrame + Vector3.new(0, GATHER_HEIGHT, 0)
    local rng = Random.new()

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill3, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, unit.PrimaryPart)

    local function launchFireball()
        local scatter = Vector3.new(rng:NextInteger(-10, 10), rng:NextInteger(-1, 3), rng:NextInteger(-10, 10))
        local fireball = SkillVFXUtils:Emit(params, meshes.SmallAmeterasufireball, unitCFrame + scatter) :: BasePart
        local start = fireball.CFrame
        local aim = CFrame.lookAt(start.Position, gatherCFrame.Position)
        local distance = (gatherCFrame.Position - start.Position).Magnitude

        SkillVFXUtils:Tween(params, fireball, RISE_TIME, { CFrame = start * CFrame.new(0, RISE_HEIGHT, 0) })
        vfxMaid:Add(timeManager:Delay(RISE_TIME, function()
            SkillVFXUtils:Animate(params, FLIGHT_TIME, function(alpha)
                local swing = math.sin(alpha * math.pi) * FLIGHT_SWING
                fireball.CFrame = aim * CFrame.new(-swing, swing, -distance * alpha)
            end)
        end))
    end

    timeManager:Wait(1)
    SkillVFXUtils:Emit(params, meshes.Sharingan, unitCFrame)

    for _ = 1, FIREBALL_COUNT do
        timeManager:Wait(FIREBALL_GAP)
        launchFireball()
    end

    timeManager:Wait(0.7)
    local bigFireball = SkillVFXUtils:Emit(params, meshes.BigFireball, gatherCFrame)
    local core = bigFireball.FireBall
    SkillVFXUtils:Tween(params, core, BIG_FIREBALL_LIFT_TIME, {
        CFrame = core.CFrame * CFrame.new(0, BIG_FIREBALL_LIFT, 0)
    }, Enum.EasingStyle.Quart)

    timeManager:Wait(BIG_FIREBALL_LIFT_TIME)
    SkillVFXUtils:Tween(params, core, BIG_FIREBALL_FALL_TIME, { CFrame = targetCFrame - Vector3.new(0, IMPACT_SINK, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)

    timeManager:Wait(1)
    SkillVFXUtils:Emit(params, meshes.Attack3BigFireBallImpact, targetCFrame)
    timeManager:Wait(1)
end

return Skill
