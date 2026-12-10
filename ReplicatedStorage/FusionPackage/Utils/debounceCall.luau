local debounces, queuedCallbacks = {}, {}

local function debounceCall(debounceTime: number, shouldQueue: boolean?, callback: (...any) -> ...any, ...: any)
    if debounces[callback] then
        if shouldQueue then
            queuedCallbacks[callback] = true
        end
        return
    end

    debounces[callback] = true

    task.delay(debounceTime, function()
        debounces[callback] = nil

        if queuedCallbacks[callback] then
            queuedCallbacks[callback] = nil

            debounceCall(debounceTime, nil, callback)
        end
    end)

    return callback(...)
end

return debounceCall
