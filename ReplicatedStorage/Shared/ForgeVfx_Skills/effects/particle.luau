local attr = require("../mod/attributes")
local clock = require("../mod/clock")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local particle = {}

function particle.emit(ref: ParticleEmitter, obj: ParticleEmitter, scope: types.scope)
    if ref.Enabled then
        ref.Enabled = false
    end

    local emitClock = clock.fromScope(scope)
    local clocked = tween.with(emitClock)

    local delay = attr.get(ref, "EmitDelay", 0)
    local count = attr.get(ref, "EmitCount", 1)
    local duration = attr.get(ref, "EmitDuration", 0)

    local useDuration = duration > 0

    clock.wait(scope, delay)

    if useDuration then
        obj.Enabled = true
    end

    local timeScaleDuration = attr.get(ref, "TimeScale_Duration", 0.1)

    local timeScaleStart = attr.get(ref, "TimeScale_Start", obj.TimeScale, true)
    local timeScaleEnd = attr.get(ref, "TimeScale_End", obj.TimeScale, true)

    -- authored time scale; the emitter gets authored x emit speed (roblox only allows
    -- 0..1)
    local timeScale = timeScaleStart

    local function getAppliedTimeScale(authored: number)
        return math.clamp(authored * clock.getSpeed(emitClock), 0, 1)
    end

    local function applyTimeScale()
        local value = getAppliedTimeScale(timeScale)

        if obj.TimeScale ~= value then
            obj.TimeScale = value
        end
    end

    local speedTween

    if timeScaleStart ~= timeScaleEnd then
        speedTween = clocked.fromParams(
            attr.get(ref, "TimeScale_Curve", utility.default_bezier),
            timeScaleDuration,
            function(alpha, deltaTime)
                timeScale = utility.lerp(timeScaleStart, timeScaleEnd, math.clamp(alpha, 0, 1))

                applyTimeScale()

                return deltaTime
            end
        )

        table.insert(scope, speedTween)
    else
        applyTimeScale()
    end

    table.insert(scope, clock.onChanged(emitClock, applyTimeScale))

    utility.onCancel(scope, function()
        if useDuration then
            obj.Enabled = false
        end

        obj:Clear()
    end)

    obj:Emit(count)

    if useDuration then
        clock.wait(scope, duration)
        obj.Enabled = false
    end

    -- real frame time x the emitter's applied time scale, so it ends with the native
    -- particles
    tween.timer(ref.Lifetime.Max, function(deltaTime, elapsed)
        local authored = if ref == obj then timeScale else ref.TimeScale

        return if authored > 0 or (elapsed > 0 and speedTween and speedTween.Connected)
            then deltaTime * getAppliedTimeScale(authored)
            else nil
    end, speedTween, scope)
end

return particle
