local function clamp(x, a, b)
    if x < a then
        return a
    end
    if x > b then
        return b
    end
    return x
end
local function lerp(a, b, t)
    return a + (b - a) * t
end

local Graph = {}

function Graph.GenerateSeed(graph: NumberSequence)
    local seed = {}
    local kp = graph.Keypoints
    local intensity = math.random()
    local isPositive = math.random() >= 0.5
    for i = 1, #kp do
        if kp[i].Envelope > 0 then
            if isPositive then
                seed[i] = intensity * kp[i].Envelope
            else
                seed[i] = -intensity * kp[i].Envelope
            end
        end
    end
    return seed
end

function Graph.GenerateSeeds(graph: NumberSequence, NoOfSeeds: number)
    local seeds = {}
    for i = 1, NoOfSeeds do
        seeds[i] = Graph.GenerateSeed(graph)
    end
    return seeds
end

function Graph.QueryPointsWithTime(t: number, graph: NumberSequence, seed: { number })
    t = math.clamp(t, 0, 1)
    local keypoints = graph.Keypoints
    local n = #keypoints

    if n == 1 then
        return keypoints[1].Value + (seed[1] or 0)
    end

    -- Binary search for the segment containing t
    local lo, hi = 1, n
    while lo < hi - 1 do
        local mid = (lo + hi) // 2
        if keypoints[mid].Time <= t then
            lo = mid
        else
            hi = mid
        end
    end
    local k1 = keypoints[lo]
    local k2 = keypoints[lo + 1]
    local span = k2.Time - k1.Time
    local point = span > 0 and (t - k1.Time) / span or 0
    local k1value = k1.Value + (seed[lo] or 0)
    local k2value = k2.Value + (seed[lo + 1] or 0)
    return k1value + ((k2value - k1value) * point)
end

function Graph.QueryColorPointWithTime(t: number, graph: ColorSequence)
    local kp = graph.Keypoints
    local n = #kp
    if n == 0 then
        return Color3.new(1, 1, 1)
    end
    if n == 1 then
        return kp[1].Value
    end
    if t <= kp[1].Time then
        return kp[1].Value
    end

    -- Binary search for the segment containing t
    local lo, hi = 1, n
    while lo < hi - 1 do
        local mid = (lo + hi) // 2
        if kp[mid].Time <= t then
            lo = mid
        else
            hi = mid
        end
    end
    local k1 = kp[lo]
    local k2 = kp[lo + 1]
    local span = k2.Time - k1.Time
    local point = span > 0 and (t - k1.Time) / span or 0
    return k1.Value:Lerp(k2.Value, point)
end

-- - Checks if a NumberSequence is static (single keypoint or all same value)
function Graph.IsStatic(sequence: NumberSequence): boolean
    if not sequence then
        return true
    end
    local kps = sequence.Keypoints
    if #kps <= 1 then
        return true
    end
    local val = kps[1].Value
    for i = 2, #kps do
        if kps[i].Value ~= val or kps[i].Envelope ~= 0 then
            return false
        end
    end
    return true
end

-- - Returns the static value of a single-keypoint sequence
function Graph.GetStaticValue(sequence: NumberSequence, defaultValue: number): number
    if not sequence or #sequence.Keypoints == 0 then
        return defaultValue
    end
    return sequence.Keypoints[1].Value
end

-- - Merge unique sorted times from two sequences (NumberSequence or ColorSequence).
-- - Both types expose .Keypoints[].Time, so one function handles both.
local function _mergeSequenceTimes(seqA, seqB)
    local times = {}
    local seen = {}
    for _, seq in ipairs({ seqA, seqB }) do
        for _, kp in ipairs(seq.Keypoints) do
            if not seen[kp.Time] then
                seen[kp.Time] = true
                table.insert(times, kp.Time)
            end
        end
    end
    table.sort(times)
    return times
end

function Graph.BlendGraphWithTime(
    GraphA: NumberSequence,
    GraphB: NumberSequence,
    SpeedGraph: NumberSequence,
    alpha: number
)
    alpha = clamp(alpha or 1, 0, 1)
    local times = _mergeSequenceTimes(GraphA, GraphB)
    local blendFactor = Graph.QueryPointsWithTime(alpha, SpeedGraph, {}) or 1

    local newKps = {}
    for _, t in ipairs(times) do
        local valA = Graph.QueryPointsWithTime(t, GraphA, {}) or GraphA.Keypoints[#GraphA.Keypoints].Value
        local valB = Graph.QueryPointsWithTime(t, GraphB, {}) or GraphB.Keypoints[#GraphB.Keypoints].Value
        table.insert(newKps, NumberSequenceKeypoint.new(t, lerp(valA, valB, blendFactor)))
    end
    return NumberSequence.new(newKps)
end

function Graph.BlendColorGraphWithTime(
    GraphA: ColorSequence,
    GraphB: ColorSequence,
    SpeedGraph: NumberSequence,
    alpha: number
)
    alpha = clamp(alpha or 1, 0, 1)
    local times = _mergeSequenceTimes(GraphA, GraphB)
    local blendFactor = Graph.QueryPointsWithTime(alpha, SpeedGraph, {}) or 1

    local newKps = {}
    for _, t in ipairs(times) do
        local colorA = Graph.QueryColorPointWithTime(t, GraphA)
        local colorB = Graph.QueryColorPointWithTime(t, GraphB)
        table.insert(newKps, ColorSequenceKeypoint.new(t, colorA:Lerp(colorB, blendFactor)))
    end
    return ColorSequence.new(newKps)
end

-- - Simple linear blend between two NumberSequences at a given alpha (no speed graph)
-- - Used by the new Time-based graph blender for beams
function Graph.LerpGraph(GraphA: NumberSequence, GraphB: NumberSequence, alpha: number): NumberSequence
    alpha = clamp(alpha or 0, 0, 1)
    local times = _mergeSequenceTimes(GraphA, GraphB)
    local newKps = {}
    for _, t in ipairs(times) do
        local valA = Graph.QueryPointsWithTime(t, GraphA, {})
        local valB = Graph.QueryPointsWithTime(t, GraphB, {})
        table.insert(newKps, NumberSequenceKeypoint.new(t, lerp(valA, valB, alpha)))
    end
    return NumberSequence.new(newKps)
end

-- - Simple linear blend between two ColorSequences at a given alpha
function Graph.LerpColorGraph(GraphA: ColorSequence, GraphB: ColorSequence, alpha: number): ColorSequence
    alpha = clamp(alpha or 0, 0, 1)
    local times = _mergeSequenceTimes(GraphA, GraphB)
    local newKps = {}
    for _, t in ipairs(times) do
        local colorA = Graph.QueryColorPointWithTime(t, GraphA)
        local colorB = Graph.QueryColorPointWithTime(t, GraphB)
        table.insert(newKps, ColorSequenceKeypoint.new(t, colorA:Lerp(colorB, alpha)))
    end
    return ColorSequence.new(newKps)
end

-- - Pre-compute merged unique sorted times from two NumberSequences.
-- - Call once at emit time and cache the result.
function Graph.PrecomputeMergedTimes(GraphA: NumberSequence, GraphB: NumberSequence): { number }
    return _mergeSequenceTimes(GraphA, GraphB)
end

-- - Pre-compute merged unique sorted times from two ColorSequences.
function Graph.PrecomputeMergedColorTimes(GraphA: ColorSequence, GraphB: ColorSequence): { number }
    return _mergeSequenceTimes(GraphA, GraphB)
end

-- - Fast linear blend using pre-computed merged times (no table alloc for
--   times/seen/sort)
function Graph.LerpGraphFast(
    GraphA: NumberSequence,
    GraphB: NumberSequence,
    alpha: number,
    mergedTimes: { number }
): NumberSequence
    alpha = clamp(alpha or 0, 0, 1)
    local newKps = {}
    for _, t in ipairs(mergedTimes) do
        local valA = Graph.QueryPointsWithTime(t, GraphA, {})
        local valB = Graph.QueryPointsWithTime(t, GraphB, {})
        table.insert(newKps, NumberSequenceKeypoint.new(t, lerp(valA, valB, alpha)))
    end
    return NumberSequence.new(newKps)
end

-- - Fast color blend using pre-computed merged times
function Graph.LerpColorGraphFast(
    GraphA: ColorSequence,
    GraphB: ColorSequence,
    alpha: number,
    mergedTimes: { number }
): ColorSequence
    alpha = clamp(alpha or 0, 0, 1)
    local newKps = {}
    for _, t in ipairs(mergedTimes) do
        local colorA = Graph.QueryColorPointWithTime(t, GraphA)
        local colorB = Graph.QueryColorPointWithTime(t, GraphB)
        table.insert(newKps, ColorSequenceKeypoint.new(t, colorA:Lerp(colorB, alpha)))
    end
    return ColorSequence.new(newKps)
end

-- - Collect time-based graph blender states for beams.
-- - Reads TransparencyGraphs and ColorGraphs folders from a GraphBlender instance.
function Graph.CollectGraphStates(graphBlender)
    local transStates, colorStates = {}, {}

    if not graphBlender then
        return transStates, colorStates
    end

    local TransparencyGraphs = graphBlender:FindFirstChild("TransparencyGraphs")
    if TransparencyGraphs then
        for _, folder in pairs(TransparencyGraphs:GetChildren()) do
            local transNode = folder:FindFirstChild("Transparency")
            if transNode then
                local time = folder:GetAttribute("Time")
                -- Fallback: if no Time attribute, distribute evenly based on name
                if time == nil then
                    local num = tonumber(string.match(folder.Name, "%d+"))
                    time = num and (num - 1) or 0 -- "1" = 0, "2" = 1, etc (gets normalized later)
                end
                table.insert(transStates, { Time = time, Graph = transNode.Transparency })
            end
        end
        table.sort(transStates, function(a, b)
            return a.Time < b.Time
        end)

        -- If no Time attributes were set, normalize fallback values to 0-1 range
        if #transStates > 1 and transStates[#transStates].Time > 1 then
            local maxTime = transStates[#transStates].Time
            if maxTime > 0 then
                for _, state in ipairs(transStates) do
                    state.Time = state.Time / maxTime
                end
            end
        end
    end

    local ColorGraphs = graphBlender:FindFirstChild("ColorGraphs")
    if ColorGraphs then
        for _, folder in pairs(ColorGraphs:GetChildren()) do
            local colorNode = folder:FindFirstChild("Color")
            if colorNode then
                local time = folder:GetAttribute("Time")
                if time == nil then
                    local num = tonumber(string.match(folder.Name, "%d+"))
                    time = num and (num - 1) or 0
                end
                table.insert(colorStates, { Time = time, Graph = colorNode.Color })
            end
        end
        table.sort(colorStates, function(a, b)
            return a.Time < b.Time
        end)

        if #colorStates > 1 and colorStates[#colorStates].Time > 1 then
            local maxTime = colorStates[#colorStates].Time
            if maxTime > 0 then
                for _, state in ipairs(colorStates) do
                    state.Time = state.Time / maxTime
                end
            end
        end
    end

    return transStates, colorStates
end

-- - Scale a NumberSequence by a factor (values * factor, envelopes * abs(factor)).
-- - Creates a new NumberSequence (unavoidable Roblox API, same as LerpGraphFast).
function Graph.ScaleSequence(seq, factor)
    if not seq or typeof(seq) ~= "NumberSequence" then
        return seq
    end
    local kps = seq.Keypoints
    local new = {}
    local absFactor = math.abs(factor)
    for _, kp in ipairs(kps) do
        table.insert(new, NumberSequenceKeypoint.new(kp.Time, kp.Value * factor, kp.Envelope * absFactor))
    end
    return NumberSequence.new(new)
end

return Graph
