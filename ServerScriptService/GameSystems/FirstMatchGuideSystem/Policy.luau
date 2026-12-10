-- Pure policy: also exercised by the local tests without Roblox.
local Policy = {}

function Policy.IsEligible(playerCount: number, dataLoaded: boolean, onboarding, replayPending: boolean?): boolean
    if playerCount ~= 1 or not dataLoaded then
        return false
    end
    if replayPending == true then
        return true
    end
    return playerCount == 1
        and dataLoaded
        and type(onboarding) == "table"
        and onboarding["Joined Game"] == true
        and onboarding["Game Ended"] ~= true
end

function Policy.RemainingDistance(lengths: { number }, waypoint: number, progress: number): (number, number)
    local total = 0
    local remaining = 0
    for index, length in lengths do
        total += length
        if index == waypoint then
            remaining += length * (1 - math.clamp(progress, 0, 1))
        elseif index > waypoint then
            remaining += length
        end
    end
    return remaining, total
end

function Policy.GetPathLengths(path: { Vector3 }): { number }
    local lengths = {}
    for index = 1, #path - 1 do
        local delta = (path[index + 1] - path[index]) * Vector3.new(1, 0, 1)
        lengths[index] = delta.Magnitude
    end
    return lengths
end

function Policy.IsThreat(remaining: number, total: number, speed: number, config): boolean
    if total <= 0 or remaining <= 0 or speed <= 0 then
        return false
    end
    return remaining / total <= config.ThreatRemainingFraction or remaining / speed <= config.ThreatSeconds
end

return Policy
