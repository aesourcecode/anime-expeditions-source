local Scaling = require(script.Parent)

return function(info)
    local hasScalingChanged = false
    table.clear(Scaling)

    for key, values in info do
        Scaling[key] = values
    end

    if script.Parent:GetAttribute("LogChanges") then
        if hasScalingChanged then
            print("LiveSyncLog: Changes where made to Infinite Scaling")
        end
    end

    return hasScalingChanged
end
