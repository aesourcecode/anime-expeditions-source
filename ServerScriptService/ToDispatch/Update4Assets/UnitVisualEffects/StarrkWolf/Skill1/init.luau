local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

-- Must match StarrkWolf's Skill1 DelayBeforeAttack, which is when the wolf explodes and
-- is removed
local RUN_DURATION = 2
local STOP_DISTANCE = 2
-- The server removes the wolf as it explodes, and that usually reaches the client a frame
-- before the run ends here and cuts it. A cut this far into the run is that removal, so
-- it explodes too
local EXPLODE_ON_CUT_ALPHA = 0.9

local Skill = {}

function Skill:Start(unit: any, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    -- SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Activate, Enum.AnimationPriority.Action3, true))

    local enemyModel = params.TargetId and Nodes.GET_ENEMY_MODEL:InvokeSelf(params.TargetId)
    local lastTargetPosition = (params.TargetCFrame or unit:GetPivot()).Position

    -- Live enemy position; keeps the last one if the enemy dies mid-run (the explosion
    -- still lands there)
    local function getTargetPosition(): Vector3
        local primaryPart = enemyModel and enemyModel.Parent and enemyModel.PrimaryPart
        if primaryPart then
            lastTargetPosition = primaryPart.Position
        end
        return lastTargetPosition
    end

    -- Kept up to date during the run, since the model and this time manager may already
    -- be gone when the explosion goes off from a cut
    local alpha = 0
    local explosionCFrame = unit:GetPivot()
    local speed = timeManager.Speed

    -- Removing the wolf force-destroys this skill's time manager, which cuts its forge
    -- emits, so the explosion comes from a standalone one. Destroy (not ForceDestroy)
    -- lets the emit finish
    local exploded = false
    local function explode()
        if exploded then
            return
        end
        exploded = true

        local explosionTimeManager = TimeManager.new(speed)
        SkillVFXUtils:ForgeEmitAt(
            explosionTimeManager:GetForge(),
            meshes.Explosion,
            workspace.CurrentCamera,
            explosionCFrame
        )

        local sound = sounds:FindFirstChild("Sound")
        if sound then
            explosionTimeManager:PlaySoundAt(rootPart.Position, sound)
        end

        explosionTimeManager:Destroy()
    end

    vfxMaid:GiveTask(function()
        if alpha >= EXPLODE_ON_CUT_ALPHA then
            explode()
        end
    end)

    local startPosition = unit:GetPivot().Position
    local startTime = timeManager.Time

    -- Lerping towards the target's current position always arrives at RUN_DURATION, even
    -- if it moves
    repeat
        alpha = math.min((timeManager.Time - startTime) / RUN_DURATION, 1)
        speed = timeManager.Speed

        local targetPosition = getTargetPosition()
        local flatTarget = Vector3.new(targetPosition.X, startPosition.Y, targetPosition.Z)
        local toTarget = flatTarget - startPosition
        local goal = if toTarget.Magnitude > STOP_DISTANCE
            then flatTarget - toTarget.Unit * STOP_DISTANCE
            else startPosition

        local position = startPosition:Lerp(goal, alpha)
        if (flatTarget - position).Magnitude > 1e-3 then
            unit:PivotTo(CFrame.lookAt(position, flatTarget))
        else
            unit:PivotTo(CFrame.new(position) * unit:GetPivot().Rotation)
        end
        explosionCFrame = unit:GetPivot()

        if alpha < 1 then
            task.wait()
        end
    until alpha >= 1
    explode()
end

return Skill
