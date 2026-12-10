local Pool = {}
Pool.__index = Pool

function Pool.new(factory, preallocate, reset)
    local self = setmetatable({}, Pool)
    self._factory = factory -- Function to create new objects
    self._available = {}
    self._inUse = {}
    self._reset = reset
    preallocate = preallocate or 0

    for _ = 1, preallocate do
        table.insert(self._available, self._factory())
    end

    return self
end

function Pool:Get()
    local obj
    if #self._available > 0 then
        obj = table.remove(self._available)
    else
        obj = self._factory()
    end
    self._inUse[obj] = true
    return obj
end

function Pool:Release(obj)
    if not obj or not self._inUse[obj] then
        return
    end
    self._inUse[obj] = nil
    if self._reset then
        self._reset(obj)
    end
    if obj.Parent then
        obj.Parent = nil
    end -- Optional default for Instances
    table.insert(self._available, obj)
end

function Pool:Size()
    local inUse = 0
    for _ in pairs(self._inUse) do
        inUse += 1
    end
    return #self._available, inUse
end

function Pool:Destroy()
    -- Optionally clean up everything
    for _, obj in ipairs(self._available) do
        if typeof(obj.Destroy) == "function" then
            obj:Destroy()
        end
    end
    for obj in pairs(self._inUse) do
        if typeof(obj.Destroy) == "function" then
            obj:Destroy()
        end
    end
    self._available = {}
    self._inUse = {}
end

return Pool
