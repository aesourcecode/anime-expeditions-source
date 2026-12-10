local RunService = game:GetService("RunService")

-- Live playback speed shared by every effect of one emit (stored on the emit context).
-- Speed multiplies frame time; 0 freezes everything in place until the speed rises again.

export type Clock = {
    speed: number,
    _listeners: { (speed: number) -> () }
}

local NOOP = function() end

local clock = {}

function clock.new(): Clock
    return {
        speed = 1,
        _listeners = {}
    }
end

function clock.fromScope(scope: { [any]: any }?): Clock?
    local context = scope and scope._context
    return context and context._clock
end

function clock.getSpeed(c: Clock?): number
    return if c then c.speed else 1
end

function clock.setSpeed(c: Clock, speed: number)
    speed = if speed == speed then math.max(speed, 0) else 0

    if c.speed == speed then
        return
    end

    c.speed = speed

    for _, callback in table.clone(c._listeners) do
        task.spawn(callback, speed)
    end
end

function clock.onChanged(c: Clock?, callback: (speed: number) -> ()): () -> ()
    if not c then
        return NOOP
    end

    table.insert(c._listeners, callback)

    return function()
        local index = table.find(c._listeners, callback)

        if index then
            table.remove(c._listeners, index)
        end
    end
end

-- task.wait on the scope's clock; the connection lives in the scope so cancelling cuts it
function clock.wait(scope: { [any]: any }, seconds: number)
    local c = clock.fromScope(scope)

    if not c or not (seconds > 0) then
        task.wait(seconds)
        return
    end

    local thread = coroutine.running()

    local remaining = seconds
    local last = os.clock()

    local connection
    connection = RunService.Heartbeat:Connect(function()
        local now = os.clock()

        remaining -= (now - last) * c.speed
        last = now

        if remaining <= 0 then
            connection:Disconnect()
            task.spawn(thread)
        end
    end)

    table.insert(scope, connection)

    coroutine.yield()
end

-- task.delay on the scope's clock
function clock.delay(scope: { [any]: any }, seconds: number, callback: () -> ())
    if not clock.fromScope(scope) then
        task.delay(seconds, callback)
        return
    end

    task.spawn(function()
        clock.wait(scope, seconds)
        callback()
    end)
end

return clock
