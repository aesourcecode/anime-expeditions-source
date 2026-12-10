--    =========================
--    [[                     ]]
--    [[                     ]]
--    [[ THIS IS VFX MAID    ]]
--    [[                     ]]
--    [[                     ]]
--    =========================

-- @classmod Maid
-- @see Signal

type Task = Instance | RBXScriptConnection | thread | (...any) -> any | { [any]: any }
type MaidImpl = {
    __index: MaidImpl,
    new: (nil) -> Maid,

    GiveTask: (self: Maid, Task: Task) -> number,
    GiveTasks: (self: Maid, ...Task) -> { [number]: number },

    Add: (self: Maid, Task: Task) -> number,

    DoCleaning: (self: Maid, forceDestroy: boolean?) -> nil,
    Destroy: (self: Maid, forceDestroy: boolean?) -> nil
}
type Maid = typeof(setmetatable({} :: { [any]: any }, {} :: MaidImpl))
export type Class = Maid

local Maid = {}
Maid.ClassName = "Maid"

-- - Returns a new Maid object
-- @constructor Maid.new()
-- @treturn Maid
function Maid.new(): Maid
    return setmetatable({
        _tasks = {},
        _delayedTasks = {}
    }, Maid) :: any
end

local function cleanupTask(custom_task, forceDestroy: boolean)
    -- idk smth added to cleanup as bool and it's in nested table
    if typeof(custom_task) == "boolean" then
        warn(debug.traceback())
        return
    end

    if type(custom_task) == "function" then
        local success, result = pcall(custom_task)
        if not success then
            warn("Maid: Cleanup task failed!\n", debug.traceback())
        end
    elseif typeof(custom_task) == "RBXScriptConnection" then
        custom_task:Disconnect()
    elseif typeof(custom_task) == "thread" then
        local success, result = pcall(task.cancel, custom_task)
        -- if not success then warn("unable to cancel thread\n",debug.traceback()) end
    elseif typeof(custom_task) == "table" and not custom_task.Destroy then
        if custom_task.Disconnect then
            custom_task:Disconnect()
        else
            for _, nestedTask in custom_task do
                cleanupTask(nestedTask)
            end
        end
    elseif typeof(custom_task) == "Instance" then
        if custom_task:IsA("AnimationTrack") then
            custom_task:Stop()
        elseif custom_task:IsA("Tween") then
            custom_task:Cancel()
        else
            custom_task:Destroy()
        end
    elseif forceDestroy and custom_task.ForceDestroy then
        custom_task:ForceDestroy()
    elseif custom_task.Destroy then
        custom_task:Destroy()
    end
end

function Maid.isMaid(value)
    return type(value) == "table" and value.ClassName == "Maid"
end

-- - Returns Maid[key] if not part of Maid metatable
-- @return Maid[key] value
function Maid:__index(index)
    if Maid[index] then
        return Maid[index]
    else
        return self._tasks[index]
    end
end

-- - Add a custom_task to clean up. Tasks given to a maid will be cleaned when maid[index]
--   is set to a different value.
-- @usage
-- Maid[key] = (function) Adds a custom_task to perform Maid[key] = (event connection)
-- Manages an event connection Maid[key] = (Maid) Maids can act as an event connection,
-- allowing a Maid to have other maids to clean up. Maid[key] = (Object) Maids can cleanup
-- objects with a `Destroy` method Maid[key] = nil Removes a named custom_task. If the
-- custom_task is an event, it is disconnected. If it is an object, it is destroyed.
function Maid:__newindex(index, newTask)
    if Maid[index] ~= nil then
        error(("'%s' is reserved"):format(tostring(index)), 2)
    end

    local tasks = self._tasks
    local oldTask = tasks[index]

    if oldTask == newTask then
        return
    end

    tasks[index] = newTask

    if oldTask then
        cleanupTask(oldTask)
    end
end

-- - Same as indexing, but uses an incremented number as a key.
-- @param custom_task An item to clean
-- @treturn number taskId
function Maid:GiveTask(custom_task: any)
    if not custom_task then
        error("custom_task cannot be false or nil", 2)
    end

    local taskId = #self._tasks + 1
    self[taskId] = custom_task

    return taskId
end

function Maid:GiveTasks(...: any)
    local tasks = { ... }
    local taskIds = {}

    for _, custom_task in tasks do
        table.insert(taskIds, self:GiveTask(custom_task))
    end

    return taskIds
end

-- delay cleanup for this task
function Maid:GiveDelayedTask(custom_task: any, delayTime: number)
    if not custom_task then
        error("custom_task cannot be false or nil", 2)
    end

    local taskId = #self._tasks + 1
    local thread = nil
    self[taskId] = {
        Destroy = function()
            thread = task.spawn(function()
                task.wait(delayTime or 0)
                cleanupTask(custom_task)
            end)
        end,

        ForceDestroy = function()
            pcall(task.cancel, thread)
            cleanupTask(custom_task)
        end
    }

    return taskId
end

function getParticleLifetime(object: ParticleEmitter)
    if not object:IsA("ParticleEmitter") then
        return 0
    end

    local lifetime = object.Lifetime.Max
    local speedScale = object.TimeScale or 1
    return lifetime * speedScale
end

function verifyPart(object: any): boolean
    if typeof(object) ~= "Instance" then
        return false
    end

    if not object:IsA("BasePart") and not object:IsA("Model") then
        return false
    end

    return true
end

function Maid:AddVFX(custom_task: any)
    local delayTime = 0
    local maxDelayTime = 20

    if verifyPart(custom_task) then
        for _, descendant: ParticleEmitter in custom_task:GetDescendants() do
            local lifetime = getParticleLifetime(descendant)
            delayTime = math.max(delayTime, lifetime)
        end

        delayTime = math.min(delayTime, maxDelayTime)

        local activeParts = custom_task:GetDescendants()
        table.insert(activeParts, custom_task)

        local disable = function()
            for _, obj in activeParts do
                if obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
                    obj.Enabled = false
                end
            end
        end

        self:GiveTask(disable)
        return self:GiveDelayedTask(custom_task, delayTime)
    else
        return self:GiveTask(custom_task)
    end
end

function Maid:GivePromise(promise)
    if not promise:IsPending() then
        return promise
    end

    local newPromise = promise.resolved(promise)
    local id = self:GiveTask(newPromise)

    -- Ensure GC
    newPromise:Finally(function()
        self[id] = nil
    end)

    return newPromise
end

-- - Cleans up all tasks.
-- @alias Destroy
function Maid:DoCleaning(forceDestroy: boolean?)
    local tasks = self._tasks

    -- Disconnect all events first as we know this is safe
    for index, custom_task in pairs(tasks) do
        local taskType = typeof(custom_task)
        if taskType == "RBXScriptConnection" or taskType == "thread" then
            tasks[index] = nil
            cleanupTask(custom_task, forceDestroy)
        end
    end

    -- Clear out tasks table completely, even if clean up tasks add more tasks to the maid
    local index, custom_task = next(tasks)
    while custom_task ~= nil do
        tasks[index] = nil
        cleanupTask(custom_task, forceDestroy)
        index, custom_task = next(tasks)
    end
end

-- - Alias for DoCleaning()
-- @function Destroy
Maid.Destroy = Maid.DoCleaning

-- - Alias for GiveTask()
-- @function GiveTask
Maid.Add = Maid.GiveTask

-- - Alias for GiveDelayedTask()
-- @function GiveDelayedTask
Maid.AddDelayed = Maid.GiveDelayedTask

return Maid

--    =========================
--    [[                     ]]
--    [[                     ]]
--    [[ THIS IS VFX MAID    ]]
--    [[                     ]]
--    [[                     ]]
--    =========================
