--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    LightningTimeline: bakes the life of one Forge lightning bolt into Part-Icles graphs. Forge runs
    three phases:
      travel       Duration seconds: the head sweeps the path, Width and Transparency tween,
                   the fade-in plays.
      hold         DestroyDelay seconds at full length (none in projectile mode).
      dissipation  Dissipate_Duration seconds (Retract / Scale), or Fade_Out_Duration when the
                   mode is None and a fade-out is set.
    A Part-Icles graph spans the whole life, so its time axis is seconds / total.

    API: read(sourceAttachment) -> phase lengths; thickness(t), transparency(t), color(t, fallback) -> graphs
]]

local Helpers = require(script.Parent.Helpers)
local CurveSampling = require(script.Parent.CurveSampling)

local Timeline = {}

-- NumberSequence allows 20 keypoints: the phase samples plus the closing keypoint.
local MAX_PHASE_SAMPLES = 19
local COLOR_SAMPLES = 12

local function lerp(from, to, alpha)
    return from + (to - from) * alpha
end

function Timeline.read(sourceAttachment)
    local durationRange = Helpers.range(sourceAttachment, "Duration", 1, 1)
    local duration = math.max((durationRange.Min + durationRange.Max) / 2, 0.001)
    local hold = 0
    if sourceAttachment:GetAttribute("ProjectileEnabled") ~= true then
        hold = math.max(Helpers.attr(sourceAttachment, "DestroyDelay", 0), 0)
    end

    local mode = Helpers.attr(sourceAttachment, "Dissipate_Mode", "None")
    local fadeOutDuration = math.max(Helpers.attr(sourceAttachment, "Fade_Out_Duration", 0), 0)
    local dissipate = 0
    if mode ~= "None" then
        dissipate = math.max(Helpers.attr(sourceAttachment, "Dissipate_Duration", 0.5), 0)
    elseif fadeOutDuration > 0 then
        dissipate = fadeOutDuration
    end

    local extra = hold + dissipate
    return {
        source = sourceAttachment,
        duration = duration,
        dissipate = dissipate,
        dissipateStart = duration + hold,
        total = duration + extra,
        lifetime = NumberRange.new(
            math.max(durationRange.Min + extra, 0.001),
            math.max(durationRange.Max + extra, 0.001)
        ),
        mode = mode,
        fadeInDuration = math.max(Helpers.attr(sourceAttachment, "Fade_In_Duration", 0), 0),
        fadeOutDuration = fadeOutDuration,
        -- Part-Icles bolts have no moving tail, so a Retract with no fade-out fades
        -- instead.
        retractAsFade = mode == "Retract" and fadeOutDuration <= 0 and dissipate > 0
    }
end

-- Phase boundaries in seconds, ascending, ending at the total life.
local function phaseEnds(timeline)
    local ends = {}
    if timeline.fadeInDuration > 0 and timeline.fadeInDuration < timeline.duration then
        table.insert(ends, timeline.fadeInDuration)
    end
    table.insert(ends, timeline.duration)
    if timeline.dissipateStart > timeline.duration then
        table.insert(ends, timeline.dissipateStart)
    end
    if timeline.total > timeline.dissipateStart then
        table.insert(ends, timeline.total)
    end
    return ends
end

-- Samples valueAt(seconds) across every phase so each keeps its own curve shape.
local function sampleLife(timeline, valueAt)
    local ends = phaseEnds(timeline)
    local perPhase = math.max(2, math.floor(MAX_PHASE_SAMPLES / #ends))
    local keypoints = {}
    local phaseStart = 0
    for _, phaseEnd in ipairs(ends) do
        for step = 0, perPhase - 1 do
            local seconds = phaseStart + (phaseEnd - phaseStart) * step / perPhase
            table.insert(keypoints, NumberSequenceKeypoint.new(seconds / timeline.total, valueAt(seconds)))
        end
        phaseStart = phaseEnd
    end
    table.insert(keypoints, NumberSequenceKeypoint.new(1, valueAt(timeline.total)))
    return NumberSequence.new(keypoints)
end

-- Width_Start -> Width_End over the travel phase; the Scale dissipation shrinks it to
-- zero.
function Timeline.thickness(timeline)
    local source = timeline.source
    local widthStart = Helpers.attr(source, "Width_Start", 2)
    local widthEnd = Helpers.attr(source, "Width_End", 0.2)
    local widthCurve = source:GetAttribute("Width_Curve")
    local dissipateCurve = source:GetAttribute("Dissipate_Curve")

    return sampleLife(timeline, function(seconds)
        local travel = math.min(seconds / timeline.duration, 1)
        local width = lerp(widthStart, widthEnd, CurveSampling.alphaAt(widthCurve, travel))
        if timeline.mode == "Scale" and timeline.dissipate > 0 and seconds > timeline.dissipateStart then
            local progress = (seconds - timeline.dissipateStart) / timeline.dissipate
            width *= 1 - math.clamp(CurveSampling.alphaAt(dissipateCurve, progress), 0, 1)
        end
        return math.max(width, 0)
    end)
end

-- Transparency_Start -> End over the travel phase, the fade-in at the start, and the
-- fade-out (or a Retract standing in as a fade) during dissipation.
function Timeline.transparency(timeline)
    local source = timeline.source
    local transparencyStart = Helpers.attr(source, "Transparency_Start", 0)
    local transparencyEnd = Helpers.attr(source, "Transparency_End", 0)
    local transparencyCurve = source:GetAttribute("Transparency_Curve")
    local fadeInStart = Helpers.attr(source, "Fade_In_Start", 1)
    local fadeInCurve = source:GetAttribute("Fade_In_Curve")
    local fadeOutEnd = Helpers.attr(source, "Fade_Out_End", 1)
    local fadeOutCurve = source:GetAttribute("Fade_Out_Curve")
    local dissipateCurve = source:GetAttribute("Dissipate_Curve")

    return sampleLife(timeline, function(seconds)
        local travel = math.min(seconds / timeline.duration, 1)
        local base = lerp(transparencyStart, transparencyEnd, CurveSampling.alphaAt(transparencyCurve, travel))
        local value = base
        if timeline.fadeInDuration > 0 and seconds < timeline.fadeInDuration then
            value = lerp(fadeInStart, base, CurveSampling.alphaAt(fadeInCurve, seconds / timeline.fadeInDuration))
        elseif timeline.dissipate > 0 and seconds > timeline.dissipateStart then
            local elapsed = seconds - timeline.dissipateStart
            if timeline.fadeOutDuration > 0 then
                local progress = math.min(elapsed / timeline.fadeOutDuration, 1)
                value = lerp(base, fadeOutEnd, CurveSampling.alphaAt(fadeOutCurve, progress))
            elseif timeline.retractAsFade then
                value = lerp(base, 1, CurveSampling.alphaAt(dissipateCurve, elapsed / timeline.dissipate))
            end
        end
        return math.clamp(value, 0, 1)
    end)
end

local function colorAt(keypoints, t)
    for index = 2, #keypoints do
        local previous = keypoints[index - 1]
        local current = keypoints[index]
        if t <= current.Time then
            local span = current.Time - previous.Time
            local alpha = span > 0 and (t - previous.Time) / span or 0
            return previous.Value:Lerp(current.Value, alpha)
        end
    end
    return keypoints[#keypoints].Value
end

-- Forge loops the Color sequence every Color_Duration seconds; the loop is unrolled over
-- the life.
function Timeline.color(timeline, fallbackColor)
    local source = timeline.source
    local sequence = source:GetAttribute("Color")
    if typeof(sequence) ~= "ColorSequence" then
        return ColorSequence.new(Helpers.clampColor(fallbackColor))
    end

    local keypoints = sequence.Keypoints
    local isConstant = true
    for index = 2, #keypoints do
        if keypoints[index].Value ~= keypoints[1].Value then
            isConstant = false
            break
        end
    end
    if isConstant then
        return ColorSequence.new(keypoints[1].Value)
    end

    local period = Helpers.attr(source, "Color_Duration", 1)
    local curve = source:GetAttribute("Color_Curve")
    local sampled = table.create(COLOR_SAMPLES)
    for index = 1, COLOR_SAMPLES do
        local lifeFraction = (index - 1) / (COLOR_SAMPLES - 1)
        local seconds = lifeFraction * timeline.total
        local cycle = 0
        if period > 0 then
            cycle = (seconds / period) % 1
            -- The end of a full loop is the sequence's last colour, not a wrap to its
            -- first.
            if cycle == 0 and seconds > 0 then
                cycle = 1
            end
        end
        local t = math.clamp(CurveSampling.alphaAt(curve, cycle, true), 0, 1)
        sampled[index] = ColorSequenceKeypoint.new(lifeFraction, colorAt(keypoints, t))
    end
    return ColorSequence.new(sampled)
end

return Timeline
