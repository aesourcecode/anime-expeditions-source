const QUALITY_THRESHOLDS = {
    [0] = "Poor",
    [0.2] = "Fair",
    [0.4] = "Good",
    [0.6] = "Excellent",
    [0.8] = "Perfect",
    [1] = "Flawless"
}

local function getQualityDisplayName(quality: number): string
    local output, highest = nil, -1

    for minimumQuality, displayName in QUALITY_THRESHOLDS do
        if minimumQuality < highest or quality < minimumQuality then
            continue
        end

        output, highest = displayName, minimumQuality
    end
    return output
end

return getQualityDisplayName
