--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Smooth: the Smooth slider's handles. Eases a keypoint graph through every keypoint without rising
    above or dipping below them.
      Smooth.lay(keypoints, amount)  writes handleInX/Y and handleOutX/Y (offsets from the keypoint)
        amount 0 lays each arm along its own segment (straight lines); 1 lays both arms of a keypoint
        on one tangent, so the slope eases through it; between, the slopes blend. Each arm is a third
        of its segment, so a segment is the cubic Hermite curve with those end slopes. The tangents are
        monotone, so neither they nor any blend with the straight slopes leave the range of a segment's
        two keypoints: a flat segment stays flat, a peak stays the top, a jump stays a jump.
      Smooth.amountOf(data) -> number  the amount stored with a graph's handle data (`sm` of its first
        entry), or 0
    Pure: keypoints are plain tables.
]]

local Smooth = {}

-- Segments shorter than this are jumps: they get no arms and carry no slope.
local JUMP = 1e-6

local function sign(value)
    if value > 0 then
        return 1
    elseif value < 0 then
        return -1
    end
    return 0
end

-- The slope of every segment, or nil for a jump; and every segment's length.
local function secants(keypoints)
    local slopes, lengths = {}, {}
    for index = 1, #keypoints - 1 do
        local length = keypoints[index + 1].time - keypoints[index].time
        lengths[index] = length
        if length > JUMP then
            slopes[index] = (keypoints[index + 1].value - keypoints[index].value) / length
        end
    end
    return slopes, lengths
end

-- Monotone tangent at an interior keypoint: zero where the graph turns or is flat, else a
-- weighted harmonic mean of the two slopes, which never exceeds three times either.
local function interiorTangent(slopeBefore, slopeAfter, lengthBefore, lengthAfter)
    if not slopeBefore or not slopeAfter then
        return 0
    end
    if sign(slopeBefore) * sign(slopeAfter) <= 0 then
        return 0
    end
    local weightBefore = 2 * lengthAfter + lengthBefore
    local weightAfter = lengthAfter + 2 * lengthBefore
    return (weightBefore + weightAfter) / (weightBefore / slopeBefore + weightAfter / slopeAfter)
end

-- Tangent at an end, from its segment and the next: kept to the end segment's sign and to
-- three times its slope, so the end segment does not overshoot either.
local function endTangent(slopeNear, slopeNext, lengthNear, lengthNext)
    if not slopeNear then
        return 0
    end
    if not slopeNext then
        return slopeNear
    end
    local tangent = ((2 * lengthNear + lengthNext) * slopeNear - lengthNear * slopeNext) / (lengthNear + lengthNext)
    if sign(tangent) ~= sign(slopeNear) then
        return 0
    end
    if sign(slopeNear) ~= sign(slopeNext) and math.abs(tangent) > 3 * math.abs(slopeNear) then
        return 3 * slopeNear
    end
    return tangent
end

local function tangents(keypoints, slopes, lengths)
    local count = #keypoints
    local result = {}
    if count == 2 then
        result[1] = slopes[1] or 0
        result[2] = slopes[1] or 0
        return result
    end
    result[1] = endTangent(slopes[1], slopes[2], lengths[1], lengths[2])
    result[count] = endTangent(slopes[count - 1], slopes[count - 2], lengths[count - 1], lengths[count - 2])
    for index = 2, count - 1 do
        result[index] = interiorTangent(slopes[index - 1], slopes[index], lengths[index - 1], lengths[index])
    end
    return result
end

function Smooth.lay(keypoints, amount)
    local count = #keypoints
    if count < 2 then
        return
    end
    amount = math.clamp(amount, 0, 1)
    local slopes, lengths = secants(keypoints)
    local eased = tangents(keypoints, slopes, lengths)
    for index, keypoint in ipairs(keypoints) do
        local lengthIn = lengths[index - 1]
        local slopeIn = slopes[index - 1]
        if lengthIn and slopeIn then
            local arm = lengthIn / 3
            keypoint.handleInX = -arm
            keypoint.handleInY = -(slopeIn + (eased[index] - slopeIn) * amount) * arm
        else
            keypoint.handleInX = 0
            keypoint.handleInY = 0
        end
        local lengthOut = lengths[index]
        local slopeOut = slopes[index]
        if lengthOut and slopeOut then
            local arm = lengthOut / 3
            keypoint.handleOutX = arm
            keypoint.handleOutY = (slopeOut + (eased[index] - slopeOut) * amount) * arm
        else
            keypoint.handleOutX = 0
            keypoint.handleOutY = 0
        end
    end
end

function Smooth.amountOf(data)
    local first = typeof(data) == "table" and data[1]
    local amount = typeof(first) == "table" and tonumber(first.sm) or nil
    if amount == nil then
        return 0
    end
    return math.clamp(amount, 0, 1)
end

return Smooth
