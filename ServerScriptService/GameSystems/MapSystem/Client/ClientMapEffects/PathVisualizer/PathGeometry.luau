local PathGeometry = {}

local EPSILON = 0.001
local MERGE_TOLERANCE = 0.1
local ARROW_ROTATION = CFrame.Angles(math.pi, 0, 0)

local function getOverlap(segment, existing)
    if segment.Direction:Dot(existing.Direction) < 0.9999 then
        return
    end

    local relativeStart = existing.Start - segment.Start
    local startDistance = relativeStart:Dot(segment.Direction)
    local endDistance = startDistance + existing.Length * existing.Direction:Dot(segment.Direction)
    local overlapStart = math.max(0, startDistance)
    local overlapEnd = math.min(segment.Length, endDistance)
    if overlapEnd - overlapStart <= EPSILON then
        return
    end

    -- Check the actual overlap, so extra waypoints do not prevent a shared section from
    -- merging.
    for _, distance in { overlapStart, overlapEnd } do
        local relative = segment.Start + segment.Direction * distance - existing.Start
        local perpendicular = relative - existing.Direction * relative:Dot(existing.Direction)
        if perpendicular.Magnitude > MERGE_TOLERANCE then
            return
        end
    end

    return overlapStart, overlapEnd
end

function PathGeometry.Build(paths)
    local pathIds = {}
    for pathId in paths do
        table.insert(pathIds, pathId)
    end
    table.sort(pathIds)

    local runs = {}
    local occupied = {}
    for _, pathId in pathIds do
        local path = paths[pathId]
        local pathDistance = 0
        local phaseShift
        local newSpans = {}
        local newRuns = {}
        local lastEndDistance = -math.huge
        local currentRun

        local function addSpan(segment, from: number, to: number)
            if to - from <= EPSILON then
                return
            end
            local distance = pathDistance + from
            if not currentRun or math.abs(distance - lastEndDistance) > EPSILON then
                currentRun = { Length = 0, Phase = distance, Segments = {}, PathId = pathId }
                table.insert(runs, currentRun)
                table.insert(newRuns, currentRun)
            end

            local length = to - from
            local span = {
                Start = segment.Start + segment.Direction * from,
                Direction = segment.Direction,
                Rotation = CFrame.lookAt(Vector3.zero, segment.Direction) * ARROW_ROTATION,
                Length = length,
                Phase = distance,
                PathId = pathId,
                RunStart = currentRun.Length,
                RunEnd = currentRun.Length + length,
                GroundSamples = {}
            }
            currentRun.Length += length
            lastEndDistance = pathDistance + to
            table.insert(currentRun.Segments, span)
            table.insert(newSpans, span)
            table.insert(occupied, span)
        end

        for index = 1, #path - 1 do
            local delta = path[index + 1] - path[index]
            local length = delta.Magnitude
            if length <= EPSILON then
                continue
            end

            local segment = { Start = path[index], Direction = delta / length, Length = length }
            local overlaps = {}
            for _, existing in occupied do
                local from, to = getOverlap(segment, existing)
                if not from then
                    continue
                end
                table.insert(overlaps, { from, to })
                if phaseShift == nil and existing.PathId ~= pathId then
                    local relative = segment.Start + segment.Direction * from - existing.Start
                    phaseShift = existing.Phase + relative:Dot(existing.Direction) - (pathDistance + from)
                end
            end
            table.sort(overlaps, function(a, b)
                return a[1] < b[1]
            end)

            local cursor = 0
            for _, interval in overlaps do
                addSpan(segment, cursor, interval[1])
                cursor = math.max(cursor, interval[2])
            end
            addSpan(segment, cursor, length)
            pathDistance += length
        end

        -- Align incoming arrows with the existing stream at the merge, even for unequal
        -- route lengths.
        for _, span in newSpans do
            span.Phase += phaseShift or 0
        end
        for _, run in newRuns do
            run.Phase += phaseShift or 0
        end
    end

    return runs
end

function PathGeometry.GetSegment(run, distance: number)
    local low, high = 1, #run.Segments
    while low < high do
        local middle = math.floor((low + high) / 2)
        if distance >= run.Segments[middle].RunEnd then
            low = middle + 1
        else
            high = middle
        end
    end
    return run.Segments[low]
end

return PathGeometry
