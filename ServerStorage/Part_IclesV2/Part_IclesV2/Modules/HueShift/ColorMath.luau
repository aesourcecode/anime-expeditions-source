--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    HueShift/ColorMath  -  the Hue tool's colour maths on plain numbers (sRGB channels 0 to 1), so it
    runs outside Roblox too.
      ColorMath.shift(r, g, b, hueTurns, saturationShift, valueShift, greyHue) -> r, g, b
        HSV shifts, as the colour picker uses. A hue turn alone keeps saturation and value, so a
        full-strength colour stays full at every angle. A grey has no hue to turn, so saturation
        colours it with `greyHue` when given, else with red turned by hueTurns.
      ColorMath.shiftGradient(points, hueTurns, saturationShift, valueShift, mostPoints) -> points
        points = { { time, r, g, b }, ... } in time order, blended linearly in RGB as a ColorSequence
        is. Shifting the points alone lets the blend drift from the shifted original, so points are
        added where it drifts most, until within TOLERANCE or at `mostPoints`. A grey point takes the
        hue of the nearest coloured point, so a white-to-red fire gains no pink end.
]]

local ColorMath = {}

-- Channels closer together than this make a grey: half a step of 255.
local GREY_RANGE = 0.5 / 255
-- Largest channel difference a blend may have from the shifted original (about 3 of 255).
local TOLERANCE = 0.012
-- No stretch shorter than twice this is split.
local LEAST_SPAN = 0.01
-- Where along a stretch the blend is compared with the shifted original.
local PROBES = { 0.25, 0.5, 0.75 }

local function clamp01(value)
    return math.clamp(value, 0, 1)
end

local function toHsv(r, g, b)
    local highest = math.max(r, g, b)
    local range = highest - math.min(r, g, b)
    if range <= 0 then
        return 0, 0, highest
    end
    local hue
    if highest == r then
        hue = ((g - b) / range) % 6
    elseif highest == g then
        hue = (b - r) / range + 2
    else
        hue = (r - g) / range + 4
    end
    return hue / 6, range / highest, highest
end

local function fromHsv(hue, saturation, value)
    local sector = (hue % 1) * 6
    local index = math.floor(sector)
    local within = sector - index
    local low = value * (1 - saturation)
    local falling = value * (1 - saturation * within)
    local rising = value * (1 - saturation * (1 - within))
    if index == 0 then
        return value, rising, low
    elseif index == 1 then
        return falling, value, low
    elseif index == 2 then
        return low, value, rising
    elseif index == 3 then
        return low, falling, value
    elseif index == 4 then
        return rising, low, value
    end
    return value, low, falling
end

local function isGrey(r, g, b)
    return math.max(r, g, b) - math.min(r, g, b) < GREY_RANGE
end

function ColorMath.shift(r, g, b, hueTurns, saturationShift, valueShift, greyHue)
    local grey = isGrey(r, g, b)
    local turned = hueTurns ~= 0 and not grey
    if not turned and saturationShift == 0 and valueShift == 0 then
        return r, g, b
    end
    local hue, saturation, value = toHsv(r, g, b)
    if grey then
        hue = greyHue or (hueTurns % 1)
    else
        hue = hue + hueTurns
    end
    return fromHsv(hue, clamp01(saturation + saturationShift), clamp01(value + valueShift))
end

-- The gradient `points` at `time`: a linear blend of the two points around it.
local function sample(points, time)
    local last = #points
    if time <= points[1][1] then
        return points[1][2], points[1][3], points[1][4]
    end
    for index = 2, last do
        local after = points[index]
        if time <= after[1] then
            local before = points[index - 1]
            local span = after[1] - before[1]
            local share = span > 0 and (time - before[1]) / span or 0
            return before[2] + (after[2] - before[2]) * share,
                before[3] + (after[3] - before[3]) * share,
                before[4] + (after[4] - before[4]) * share
        end
    end
    return points[last][2], points[last][3], points[last][4]
end

function ColorMath.shiftGradient(points, hueTurns, saturationShift, valueShift, mostPoints)
    -- The turned hue of every coloured point. A grey of this gradient borrows the nearest
    -- one; a gradient of greys alone has none, and its greys are coloured from red by the
    -- hue shift.
    local coloured = {}
    for _, point in ipairs(points) do
        if not isGrey(point[2], point[3], point[4]) then
            local hue = toHsv(point[2], point[3], point[4])
            table.insert(coloured, { time = point[1], hue = (hue + hueTurns) % 1 })
        end
    end
    local function greyHueAt(time)
        local nearest = nil
        for _, entry in ipairs(coloured) do
            if nearest == nil or math.abs(entry.time - time) < math.abs(nearest.time - time) then
                nearest = entry
            end
        end
        return nearest and nearest.hue or nil
    end

    local function shifted(time, r, g, b)
        local red, green, blue = ColorMath.shift(r, g, b, hueTurns, saturationShift, valueShift, greyHueAt(time))
        return { time, red, green, blue }
    end

    local result = {}
    for index, point in ipairs(points) do
        result[index] = shifted(point[1], point[2], point[3], point[4])
    end

    -- Where the blend over the stretch after result[index] is furthest from the shifted
    -- original, looked for at its quarter points, and the point that would correct it.
    -- Worked out once per stretch: a split only changes its own two halves.
    local function candidate(index)
        local before = result[index]
        local after = result[index + 1]
        local span = after[1] - before[1]
        if span < LEAST_SPAN * 2 then
            return nil
        end
        local best = nil
        for _, share in ipairs(PROBES) do
            local time = before[1] + span * share
            local exact = shifted(time, sample(points, time))
            local drift = math.max(
                math.abs(exact[2] - (before[2] + (after[2] - before[2]) * share)),
                math.abs(exact[3] - (before[3] + (after[3] - before[3]) * share)),
                math.abs(exact[4] - (before[4] + (after[4] - before[4]) * share))
            )
            if best == nil or drift > best.drift then
                best = { point = exact, drift = drift }
            end
        end
        return best
    end

    local candidates = {}
    for index = 1, #result - 1 do
        candidates[index] = candidate(index) or false
    end
    while #result < mostPoints do
        local worst = nil
        for index, entry in ipairs(candidates) do
            if entry and entry.drift > TOLERANCE and (worst == nil or entry.drift > candidates[worst].drift) then
                worst = index
            end
        end
        if not worst then
            break
        end
        table.insert(result, worst + 1, candidates[worst].point)
        candidates[worst] = candidate(worst) or false
        table.insert(candidates, worst + 1, candidate(worst + 1) or false)
    end
    return result
end

return ColorMath
