local RunService = game:GetService("RunService")
local Effect = {}
Effect.__index = Effect

export type x = typeof(Effect)
export type EffectItem = RBXScriptConnection | Instance | () -> () | thread

function Effect.new()
    local self = setmetatable({}, Effect)
    self._container = {}
    self._indexContainer = {}
    return self :: x
end

function Effect.Render(self: x, callback: (deltaTime: number) -> nil, timeLimit: number?)
    local signal = RunService:IsServer() and RunService.Heartbeat or RunService.PreRender
    local connection = signal:Connect(function(deltaTime: number)
        callback(math.min(deltaTime, 0.1))
    end)
    table.insert(self._container, connection)

    if timeLimit then
        self:Add(task.delay(timeLimit, function()
            connection:Disconnect()
        end))
    end

    return connection
end

function Effect.Task(self: x, callback: (...any) -> nil, ...: any?)
    table.insert(self._container, task.spawn(callback, ...))
end

function Effect.Add<A>(self: x, item: A): A
    if not item then
        warn("Attempted to add nil item to effect caused by", debug.traceback())
        return
    else
        if typeof(item) == "table" and not (item.Destroy or item.Disconnect) then
            warn("Attempted to add unsupported item to effect caused by", debug.traceback())
            return
        end

        table.insert(self._container, item)
        return item
    end
end

function Effect._cleanItem(self: x, item: EffectItem)
    local t = typeof(item)

    if t == "table" then
        if item.Destroy then
            item.Destroy(item)
        elseif item.Disconnect then
            item.Disconnect(item)
        end
    else
        if t == "RBXScriptConnection" and item.Connected then
            item:Disconnect()
        elseif t == "Instance" then
            if item:IsA("AnimationTrack") then
                item:Stop()
            elseif item:IsA("Tween") then
                item:Cancel()
            else
                item:Destroy()
            end
        elseif t == "thread" then
            pcall(task.cancel, item)
        elseif t == "function" then
            task.spawn(item)
        end
    end
end

function Effect._cleanup(self: x)
    for _, item: EffectItem in self._container do
        self:_cleanItem(item)
    end
    table.clear(self._container)
end

function Effect.Destroy(self: x)
    self:_cleanup()
end

return Effect
