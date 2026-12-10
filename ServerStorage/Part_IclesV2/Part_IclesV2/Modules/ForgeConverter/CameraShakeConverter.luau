--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    CameraShakeConverter: replaces a Forge camera shake (a RayValue tagged "CameraShake") with a
    Part-Icles CameraShake emitter, an invisible Part at the shake's origin.

    Forge's shake:
      offset   = noise / 2 x Amplitude x envelope, noise advancing at 1 / Frequency per second
      position = PositionInfluence x offset (studs), rotation = RotationInfluence x offset (radians)
      envelope = linear fade in, hold (SustainTime, or EmitDuration when set), linear fade out
      falloff  = 1 - distance / Falloff from the nearest Attachment / BasePart ancestor
    Part-Icles multiplies its noise by the amplitude graph directly, so amplitudes are halved; it has
    one amplitude for all axes, so an uneven influence vector uses its largest component.

    API: convert(ctx, shake, report)
]]

local Helpers = require(script.Parent.Helpers)

local CameraShakeConverter = {}

local function addWarning(report, shake, message)
    report.warnings[#report.warnings + 1] = string.format("Camera shake '%s': %s", shake.Name, message)
end

local function largestComponent(value, fallback)
    if typeof(value) ~= "Vector3" then
        return fallback
    end
    return math.max(math.abs(value.X), math.abs(value.Y), math.abs(value.Z))
end

local function isUneven(value)
    if typeof(value) ~= "Vector3" then
        return false
    end
    return math.abs(value.X - value.Y) > 1e-3 or math.abs(value.Y - value.Z) > 1e-3
end

-- World position Forge measures the falloff from, or nil for a shake with no positioned
-- ancestor.
local function originOf(shake)
    local anchor = shake:FindFirstAncestorOfClass("Attachment") or shake:FindFirstAncestorWhichIsA("BasePart")
    local sidecar = shake:FindFirstChild("_OrigForgeParent")
    if sidecar and sidecar:IsA("ObjectValue") and sidecar.Value then
        anchor = sidecar.Value
    end
    if not anchor then
        return nil
    end
    if anchor:IsA("Attachment") then
        return anchor.WorldPosition
    end
    if anchor:IsA("BasePart") then
        return anchor.Position
    end
    return nil
end

-- 0 -> peak over the fade in, held, then back to 0 over the fade out.
local function envelope(peak, fadeIn, fadeOut, total)
    local keypoints = { NumberSequenceKeypoint.new(0, fadeIn > 0 and 0 or peak) }
    local riseEnd = fadeIn / total
    local fallStart = 1 - fadeOut / total
    if riseEnd > 0 and riseEnd < 1 then
        table.insert(keypoints, NumberSequenceKeypoint.new(riseEnd, peak))
    end
    if fallStart > riseEnd and fallStart < 1 then
        table.insert(keypoints, NumberSequenceKeypoint.new(fallStart, peak))
    end
    table.insert(keypoints, NumberSequenceKeypoint.new(1, fadeOut > 0 and 0 or peak))
    return NumberSequence.new(keypoints)
end

function CameraShakeConverter.convert(ctx, shake, report)
    local amplitude = Helpers.attr(shake, "Amplitude", 2.5)
    local frequency = Helpers.attr(shake, "Frequency", 0.2)
    local fadeIn = math.max(Helpers.attr(shake, "FadeInTime", 0.3), 0)
    local fadeOut = math.max(Helpers.attr(shake, "FadeOutTime", 2), 0)
    local emitDuration = Helpers.attr(shake, "EmitDuration", 0)
    -- A sustained shake holds until EmitDuration ends, then fades out.
    local hold = emitDuration > 0 and math.max(emitDuration - fadeIn, 0)
        or math.max(Helpers.attr(shake, "SustainTime", 1), 0)
    local total = math.max(fadeIn + hold + fadeOut, 0.001)
    local positionInfluence = shake:GetAttribute("PositionInfluence")
    local rotationInfluence = shake:GetAttribute("RotationInfluence")
    local falloff = Helpers.attr(shake, "Falloff", 30)
    local emitDelay = Helpers.attr(shake, "EmitDelay", 0)
    local speedStart = Helpers.attr(shake, "Speed_Start", 1)
    local speedEnd = Helpers.attr(shake, "Speed_End", 1)
    local origin = originOf(shake)

    local emitter = Instance.new("Part")
    emitter.Name = shake.Name
    emitter.Size = Vector3.one
    emitter.Anchored = true
    emitter.CanCollide = false
    emitter.CanQuery = false
    emitter.CanTouch = false
    emitter.Transparency = 1
    emitter.CFrame = CFrame.new(origin or Vector3.zero)
    emitter:SetAttribute("IsCameraShake", true)
    emitter.Parent = shake.Parent or workspace

    local ok, err = pcall(function()
        ctx.Part:Transform(emitter)
    end)
    if not ok or not emitter:GetAttribute("Transformed") then
        emitter:Destroy()
        addWarning(report, shake, "Transform failed (" .. tostring(err) .. "); skipped.")
        report.skippedCount += 1
        shake:Destroy()
        return
    end

    local positionPeak = amplitude * largestComponent(positionInfluence, 1) / 2
    local rotationPeak = math.deg(amplitude * largestComponent(rotationInfluence, 0.2) / 2)
    local TR = ctx.TypeRegistry
    TR.write(emitter, "Lifetime", NumberRange.new(total))
    TR.write(emitter, "ShakeAmplitude", envelope(positionPeak, fadeIn, fadeOut, total))
    TR.write(emitter, "ShakeRotAmplitude", envelope(rotationPeak, fadeIn, fadeOut, total))
    TR.write(emitter, "ShakeFrequency", NumberSequence.new(frequency > 0 and 1 / frequency or 0))
    -- No positioned ancestor means Forge applies no falloff: 0 is "global" here.
    TR.write(emitter, "ShakeFalloff", origin and math.max(falloff, 0) or 0)
    emitter:SetAttribute("EmitCount", 1)
    emitter:SetAttribute("EmitDelay", emitDelay)
    emitter:SetAttribute("EmitDuration", 0)

    if isUneven(positionInfluence) or isUneven(rotationInfluence) then
        addWarning(
            report,
            shake,
            "per-axis PositionInfluence / RotationInfluence converted to one strength for all axes (the largest)."
        )
    end
    if speedStart ~= 1 or speedEnd ~= 1 then
        addWarning(report, shake, "Speed_Start / Speed_End time scaling is not converted.")
    end

    shake:Destroy()
    report.successCount += 1
    report.mappedTypes.camera_shake = (report.mappedTypes.camera_shake or 0) + 1
end

return CameraShakeConverter
