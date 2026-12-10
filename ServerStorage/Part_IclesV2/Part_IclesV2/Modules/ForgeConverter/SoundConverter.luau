--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    SoundConverter: turns a Forge Sound into a Part-Icles Sound emitter in place (Transform on the Sound).
      Volume_Start / End (+ Duration, Curve)  -> Volume graph
      Speed_Start / End  (+ Duration, Curve)  -> PlaybackSpeed graph
      RollOff_Start                           -> RollOffMin
      EmitDuration (Forge stops the clip)     -> Lifetime
      EmitCount / EmitDelay                   -> item attributes
    A tween's duration is in seconds of the clip and the graphs span the emitter's life, so a shorter
    tween becomes an early ramp that then holds; an unloaded clip (TimeLength 0) spreads it over the life.
    Not mapped, each reported: sound pools, EmitInterval, RepeatCount, a RollOff tween.

    API: convert(ctx, sound, report)
]]

local Helpers = require(script.Parent.Helpers)
local CurveSampling = require(script.Parent.CurveSampling)

local SoundConverter = {}

local RAMP_SAMPLES = 8

local function addWarning(report, sound, message)
    report.warnings[#report.warnings + 1] = string.format("Sound '%s': %s", sound.Name, message)
end

-- startValue -> endValue along a Forge curve over the first `fraction` of life, then
-- held.
local function rampGraph(startValue, endValue, curve, fraction)
    if startValue == endValue then
        return NumberSequence.new(startValue)
    end
    fraction = math.clamp(fraction, 0.001, 1)
    local keypoints = {}
    for step = 0, RAMP_SAMPLES do
        local progress = step / RAMP_SAMPLES
        local value = startValue + (endValue - startValue) * CurveSampling.alphaAt(curve, progress)
        table.insert(keypoints, NumberSequenceKeypoint.new(progress * fraction, math.max(value, 0)))
    end
    if fraction < 1 then
        table.insert(keypoints, NumberSequenceKeypoint.new(1, math.max(endValue, 0)))
    end
    return NumberSequence.new(keypoints)
end

-- Reads every Forge value before the attribute strip.
local function readSource(sound)
    local emitDuration = Helpers.attr(sound, "EmitDuration", 0)
    local life = emitDuration > 0 and emitDuration or sound.TimeLength
    local function fractionOf(durationName)
        local seconds = sound:GetAttribute(durationName)
        if typeof(seconds) ~= "number" or seconds <= 0 or life <= 0 then
            return 1
        end
        return seconds / life
    end
    local repeatInterval = Helpers.range(sound, "RepeatInterval", 0, 0)
    local emitInterval = Helpers.range(sound, "EmitInterval", 0, 0)
    return {
        emitCount = Helpers.attr(sound, "EmitCount", 1),
        emitDelay = Helpers.attr(sound, "EmitDelay", 0),
        emitDuration = emitDuration,
        volumeStart = Helpers.attr(sound, "Volume_Start", sound.Volume),
        volumeEnd = Helpers.attr(sound, "Volume_End", sound.Volume),
        volumeCurve = sound:GetAttribute("Volume_Curve"),
        volumeFraction = fractionOf("Volume_Duration"),
        speedStart = Helpers.attr(sound, "Speed_Start", sound.PlaybackSpeed),
        speedEnd = Helpers.attr(sound, "Speed_End", sound.PlaybackSpeed),
        speedCurve = sound:GetAttribute("Speed_Curve"),
        speedFraction = fractionOf("Speed_Duration"),
        rollOffStart = Helpers.attr(sound, "RollOff_Start", sound.RollOffMinDistance),
        rollOffEnd = Helpers.attr(sound, "RollOff_End", sound.RollOffMinDistance),
        looped = sound.Looped,
        timeLength = sound.TimeLength,
        usesPool = Helpers.attr(sound, "SoundPoolTag", "") ~= "",
        repeats = Helpers.attr(sound, "RepeatCount", 1) > 1 or repeatInterval.Max > 0,
        staggers = emitInterval.Max > 0
    }
end

function SoundConverter.convert(ctx, sound, report)
    local source = readSource(sound)

    Helpers.clearPartIclesMarkers(sound)
    Helpers.stripAllForge(sound)
    local ok, err = pcall(function()
        ctx.Part:Transform(sound)
    end)
    if not ok or not sound:GetAttribute("Transformed") then
        addWarning(report, sound, "Transform failed (" .. tostring(err) .. "); left as a plain Sound.")
        report.skippedCount += 1
        return
    end

    local TR = ctx.TypeRegistry
    TR.write(
        sound,
        "Volume",
        rampGraph(source.volumeStart, source.volumeEnd, source.volumeCurve, source.volumeFraction)
    )
    TR.write(
        sound,
        "PlaybackSpeed",
        rampGraph(source.speedStart, source.speedEnd, source.speedCurve, source.speedFraction)
    )
    TR.write(sound, "RollOffMin", source.rollOffStart)
    if source.emitDuration > 0 then
        TR.write(sound, "Lifetime", NumberRange.new(source.emitDuration))
    elseif source.looped and source.timeLength > 0 then
        -- Forge plays a looped clip for one clip length; a Looped emitter needs that as
        -- its Lifetime.
        TR.write(sound, "Lifetime", NumberRange.new(source.timeLength))
    elseif source.looped then
        addWarning(report, sound, "looped clip is not loaded, so its length is unknown; set Lifetime by hand.")
    end
    sound:SetAttribute("EmitCount", source.emitCount)
    sound:SetAttribute("EmitDelay", source.emitDelay)

    if source.rollOffStart ~= source.rollOffEnd then
        addWarning(report, sound, "the RollOff tween is not converted; RollOff_Start is used.")
    end
    if source.usesPool then
        addWarning(report, sound, "sound pools (random pick per emit) are not converted; this clip always plays.")
    end
    if source.repeats or source.staggers then
        addWarning(
            report,
            sound,
            "RepeatCount / RepeatInterval / EmitInterval are not converted; the copies play together."
        )
    end

    report.successCount += 1
    report.mappedTypes.sound = (report.mappedTypes.sound or 0) + 1
end

return SoundConverter
