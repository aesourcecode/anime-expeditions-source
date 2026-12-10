local RunService = game:GetService("RunService")

local Shared = script.Parent
local Types = require(Shared:WaitForChild("Types"))
local Utils = require(Shared:WaitForChild("Utils"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local ClockTween = require(Shared:WaitForChild("TimeManager"):WaitForChild("ClockTween"))

-- Ground rays start this far above the higher of the unit and the target, so a raised
-- track is found
local LANDING_RAY_HEADROOM = 5

local SkillVFXUtils = {}

-- Clones a skill effect into the camera at cframe; the skill's VFXMaid cleans it up
function SkillVFXUtils:Spawn(params: Types.SkillParameters, template: PVInstance, cframe: CFrame): PVInstance
    local timeManager = params.TimeManager

    local effect = template:Clone()
    effect:PivotTo(cframe)
    effect.Parent = workspace.CurrentCamera

    timeManager:TrackParticles(effect)
    params.VFXMaid:Add(effect)
    return effect
end

function SkillVFXUtils:Emit(params: Types.SkillParameters, template: PVInstance, cframe: CFrame): PVInstance
    local effect = self:Spawn(params, template, cframe)
    params.TimeManager:GetParticles():AbsoluteEmit(effect)
    return effect
end

-- Like Emit, but parents the effect to `parent` (a rig part, the unit) so it follows it
-- around
function SkillVFXUtils:EmitOn(params: Types.SkillParameters, template: Instance, parent: Instance): Instance
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()

    local effect = template:Clone()
    effect.Parent = parent

    timeManager:TrackParticles(effect)
    params.VFXMaid:Add(effect)
    particles:AbsoluteEmit(effect)
    return effect
end

-- For effects built with the old mesh emitter (parts with a Factors folder), which
-- Part_Icles can't play
function SkillVFXUtils:EmitMeshParticles(params: Types.SkillParameters, effect: Instance)
    local timeManager = params.TimeManager
    timeManager:Emit(effect)
    timeManager:GetMeshEmitter():AbsoluteEmit(effect)
end

-- forge:Emit plays its own copy, so the positioned clone is only needed until then.
-- `scale` grows a Model around its pivot (e.g. params.HitboxScale), and the copy is
-- emitted at that scale
function SkillVFXUtils:ForgeEmitAt(
    forge: TimeManager.ForgeProxy,
    template: PVInstance,
    parent: Instance,
    pivot: CFrame?,
    scale: number?
)
    local placed = template:Clone()
    if pivot then
        placed:PivotTo(pivot)
    end
    if scale and scale ~= 1 and placed:IsA("Model") then
        placed:ScaleTo(placed:GetScale() * scale)
    end
    placed.Parent = parent

    forge:Emit(placed)
    placed:Destroy()
end

-- Plays the first Sound in a skill's Sounds folder from `parent`; the skill's VFXMaid
-- cleans it up
function SkillVFXUtils:PlaySound(params: Types.SkillParameters, sounds: Instance?, parent: BasePart): Sound?
    local sound = sounds and sounds:FindFirstChildOfClass("Sound")
    if not sound then
        return nil
    end

    local playingSound = params.TimeManager:PlaySound(parent, sound, true)
    params.VFXMaid:Add(playingSound)
    return playingSound
end

-- For skills that move the unit and only put it back at the very end: if one is cut while
-- it's away (stun, grab, next VFX), the model goes back to its placed spot. Home comes
-- from the replica, not the model, so an earlier cut can't shift it
function SkillVFXUtils:ReturnHomeOnCut(params: Types.SkillParameters, unit: Model)
    local replicaData = params.Replica and params.Replica.Data
    local homeCFrame = replicaData and replicaData.CFrame
    if not homeCFrame then
        return
    end

    params.VFXMaid:GiveTasks(function()
        if not unit.Parent then
            return
        end
        unit:PivotTo(CFrame.new(homeCFrame.Position) * unit:GetPivot().Rotation)
    end)
end

-- Tween on the skill's TimeManager (game and attack speed, live). The VFXMaid cancels it,
-- so a cut skill can't keep moving the model after it's been put back
function SkillVFXUtils:Tween(
    params: Types.SkillParameters,
    instance: Instance,
    duration: number,
    goal: { [string]: any },
    easingStyle: Enum.EasingStyle?,
    easingDirection: Enum.EasingDirection?
): ClockTween.Class
    local timeManager = params.TimeManager
    local tweenInfo = timeManager.TweenInfo.new(
        duration,
        easingStyle or Enum.EasingStyle.Linear,
        easingDirection or Enum.EasingDirection.Out
    )

    local tween = timeManager.TweenService:Create(instance, tweenInfo, goal)
    params.VFXMaid:Add(tween)
    tween:Play()
    return tween
end

-- Tweens a number from startValue to endValue on the skill's TimeManager, calling
-- onChanged with it as it goes. The VFXMaid cancels it
function SkillVFXUtils:TweenNumber(
    params: Types.SkillParameters,
    startValue: number,
    endValue: number,
    tweenInfo: TweenInfo,
    onChanged: (value: number) -> ()
): ClockTween.Class
    local value = Instance.new("NumberValue")
    value.Value = startValue

    local connection = value:GetPropertyChangedSignal("Value"):Connect(function()
        onChanged(value.Value)
    end)

    local tween = params.TimeManager.TweenService:Create(value, tweenInfo, { Value = endValue })
    tween.Completed:Once(function()
        connection:Disconnect()
        value:Destroy()
    end)

    params.VFXMaid:Add(tween)
    tween:Play()
    return tween
end

-- Tweens the beam's own speed, which the clock keeps scaling; a tween on TextureSpeed
-- itself would overwrite the clock's part
function SkillVFXUtils:TweenTextureSpeed(
    params: Types.SkillParameters,
    beam: Beam,
    duration: number,
    speed: number,
    easingStyle: Enum.EasingStyle?,
    easingDirection: Enum.EasingDirection?
): ClockTween.Class
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local tweenInfo = timeManager.TweenInfo.new(
        duration,
        easingStyle or Enum.EasingStyle.Linear,
        easingDirection or Enum.EasingDirection.Out
    )

    return self:TweenNumber(params, particles:GetTextureSpeed(beam), speed, tweenInfo, function(value)
        particles:SetTextureSpeed(beam, value)
    end)
end

-- Calls onStep(alpha) every frame for `duration` seconds of the skill's TimeManager
-- clock, alpha going from 0 and ending on exactly 1. The VFXMaid stops it, so a cut skill
-- can't keep moving things
function SkillVFXUtils:Animate(
    params: Types.SkillParameters,
    duration: number,
    onStep: (alpha: number) -> ()
): RBXScriptConnection
    local timeManager = params.TimeManager
    local startTime = timeManager.Time

    local connection
    connection = RunService.Heartbeat:Connect(function()
        local alpha = if duration > 0 then math.clamp((timeManager.Time - startTime) / duration, 0, 1) else 1
        onStep(alpha)

        if alpha >= 1 then
            connection:Disconnect()
        end
    end)
    params.VFXMaid:Add(connection)
    return connection
end

-- The point `alpha` of the way along the curve from p0 to p2 that bends toward p1, and
-- the direction it's travelling there
function SkillVFXUtils:QuadraticBezier(alpha: number, p0: Vector3, p1: Vector3, p2: Vector3): (Vector3, Vector3)
    local position = p0:Lerp(p1, alpha):Lerp(p1:Lerp(p2, alpha), alpha)
    local tangent = 2 * (1 - alpha) * (p1 - p0) + 2 * alpha * (p2 - p1)
    return position, tangent
end

-- Turns `rootPart` toward `landing` straight away, then tweens it there, so the run
-- always faces forward instead of slowly turning from wherever it faced before
function SkillVFXUtils:Dash(
    params: Types.SkillParameters,
    rootPart: BasePart,
    landing: CFrame,
    duration: number
): ClockTween.Class
    local position = rootPart.Position
    rootPart.CFrame = CFrame.lookAt(position, position + landing.LookVector)
    return self:Tween(params, rootPart, duration, { CFrame = landing })
end

function SkillVFXUtils:Blink(params: Types.SkillParameters, rootPart: BasePart, template: PVInstance, cframe: CFrame)
    self:Emit(params, template, rootPart.CFrame)
    rootPart.CFrame = cframe
    self:Emit(params, template, cframe)
end

-- Where a dash toward the target ends: `standOff` studs short of the target, facing the
-- way he dashed (so he never runs sideways), with his root as high above the ground there
-- as it is at home (the track can sit higher or lower than where he's placed). Falls back
-- to his home height if either ray misses
function SkillVFXUtils:GetLandingCFrame(
    params: Types.SkillParameters,
    unit: Model,
    startCFrame: CFrame,
    standOff: number?
): CFrame
    local targetPosition = params.TargetCFrame.Position
    local flatTarget = Vector3.new(targetPosition.X, startCFrame.Y, targetPosition.Z)

    -- Flat, so he doesn't tilt toward a lower or higher target; his current facing if
    -- he's on top of it
    local offset = flatTarget - startCFrame.Position
    local direction = if offset.Magnitude > 1e-3 then offset.Unit else startCFrame.LookVector
    local landing = flatTarget - direction * (standOff or 0)

    -- Enemies are in the ignore list, so the ray at the landing hits the track, not the
    -- target
    local excludeList = { UnitUtils:GetRaycastIgnoreList(), unit.Parent or unit }
    local homeGround, homeHit = Utils:GetPositionOnGround(startCFrame.Position, nil, excludeList, Vector3.new(0, 2, 0))
    local rayTop = math.max(startCFrame.Y, targetPosition.Y) + LANDING_RAY_HEADROOM
    local landingGround, landingHit =
        Utils:GetPositionOnGround(Vector3.new(landing.X, rayTop, landing.Z), nil, excludeList)

    if homeHit and landingHit then
        local rootHeight = startCFrame.Y - homeGround.Y
        landing = Vector3.new(landing.X, landingGround.Y + rootHeight, landing.Z)
    end

    return CFrame.lookAt(landing, landing + direction)
end

-- The ground under `position` (the track can sit higher or lower than the unit or the
-- target), for effects that should land on it. Skips enemies, units and effects already
-- spawned in the camera. Nil if the ray misses
function SkillVFXUtils:GetGroundBelow(params: Types.SkillParameters, unit: Model, position: Vector3): Vector3?
    local rayTop = math.max(params.UnitCFrame.Y, params.TargetCFrame.Y, position.Y) + LANDING_RAY_HEADROOM
    local excludeList = { UnitUtils:GetRaycastIgnoreList(), unit.Parent or unit, workspace.CurrentCamera }
    local ground, hit = Utils:GetPositionOnGround(Vector3.new(position.X, rayTop, position.Z), nil, excludeList)
    return if hit then ground else nil
end

return SkillVFXUtils
