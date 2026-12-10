local Scaling = require(script.Parent)

return function(info)
    local hasScalingChanged = false
    table.clear(Scaling)

    -- Write fallbacks
    local fallbacks = {}
    for _, entry in info do
        local mapInfo = entry.MapInfo
        if not mapInfo.MapName and not mapInfo.ActName and not mapInfo.Difficulty then
            fallbacks[mapInfo.Gamemode] = entry
        end
    end

    for _, entry in info do
        local mapInfo = entry.MapInfo
        if not mapInfo.MapName and not mapInfo.ActName and not mapInfo.Difficulty then
            continue
        end

        local fallback = fallbacks[mapInfo.Gamemode]
        if not fallback then
            continue
        end

        for k, v in fallback do
            if entry[k] and (typeof(entry[k]) ~= "table" or next(entry[k]) ~= nil) then
                continue
            end
            entry[k] = v
        end
    end

    for key, values in info do
        Scaling[key] = values
        hasScalingChanged = true
    end

    if script.Parent:GetAttribute("LogChanges") then
        if hasScalingChanged then
            print("LiveSyncLog: Changes where made to All Scaling")
        end
    end

    return hasScalingChanged
end
