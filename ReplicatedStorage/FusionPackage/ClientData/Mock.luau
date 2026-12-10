--!nonstrict
-- Editor-only fixtures for the same ClientData endpoints used by live components. No
-- networking, ImportBatcher, or per-leaf Fusion Values.
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Maid = require("@packages/ReplicaShared").Maid
local RunService = game:GetService("RunService")

local Mock = {}
local Binding = {}
Binding.__index = Binding
local nextId = 0

local function isState(value)
    return type(value) == "table" and value.type == "State"
end

-- Copy plain fixture data and unwrap every nested State. Never mutate or freeze the
-- original fixture. Shared table references and Instance keys are preserved.
local function snapshot(input)
    local states, copies, visiting = {}, {}, {}
    local function read(value)
        if type(value) ~= "table" then
            return value
        end
        assert(not visiting[value], "ClientData.Mock fixtures cannot contain cycles")
        if isState(value) then
            if value.scope == nil then
                return nil
            end
            states[value] = true
            visiting[value] = true
            local result = read(Fusion.peek(value))
            visiting[value] = nil
            return result
        end
        if copies[value] then
            return copies[value]
        end
        local result = {}
        copies[value] = result
        visiting[value] = true
        for key, child in pairs(value) do
            result[key] = read(child)
        end
        visiting[value] = nil
        return result
    end
    return read(input), states
end

local function newReplica(data)
    nextId -= 1
    local replica = {
        Id = nextId,
        Token = "ClientDataMock",
        IsMock = true,
        Data = data,
        Maid = Maid.New(),
        _alive = true,
        _listeners = {}
    }
    function replica:IsActive()
        return self._alive
    end

    function replica:OnChange(callback)
        assert(self._alive, "Cannot observe a destroyed mock Replica")
        local listeners = self._listeners
        local connection = {}
        listeners[connection] = callback
        function connection:Disconnect()
            listeners[self] = nil
        end
        return connection
    end

    function replica:_replace(nextData)
        local previous = self.Data
        self.Data = nextData
        local listeners = table.clone(self._listeners)
        for connection, callback in pairs(listeners) do
            if self._alive and self._listeners[connection] then
                callback("Set", {}, nextData, previous)
            end
        end
    end

    function replica:FireServer()
        error("ClientData.Mock does not send requests; use the story's mock Actions", 2)
    end

    function replica:Destroy()
        if not self._alive then
            return
        end
        self._alive = false
        table.clear(self._listeners)
        self.Maid:Cleanup()
    end
    return replica
end

local function release(entry)
    entry.unregister()
    entry.replica:Destroy()
end

function Binding:_schedule()
    if not self._alive or self._pending then
        return
    end
    self._pending = true
    task.defer(function()
        if self._alive and self._pending then
            self:Refresh()
        end
    end)
end

function Binding:_watch(state)
    -- A story may insert a shorter-lived state into an application fixture. Its observer
    -- belongs inside that state's scope and is also released by this binding. No observer
    -- is allowed to survive the state it watches.
    local scope = Fusion.innerScope(state.scope, Fusion)
    local alive = true
    local function stop()
        if not alive then
            return
        end
        alive = false
        Fusion.doCleanup(scope)
    end
    local disconnect = scope:Observer(state):onChange(function()
        self:_schedule()
    end)
    table.insert(scope, disconnect)
    table.insert(scope, function()
        if not alive then
            return
        end
        alive = false
        self._watchers[state] = nil
        self:_schedule()
    end)
    return stop
end

function Binding:Refresh()
    if not self._alive then
        return
    end
    self._pending = false
    local data, states = snapshot(self._get())
    assert(data == nil or type(data) == "table", "ClientData.Mock expects a table or nil")
    if self._collection then
        for _, record in pairs(data or {}) do
            assert(type(record) == "table", "Each mock collection entry must be a table")
        end
    end

    for state, stop in pairs(self._watchers) do
        if not states[state] then
            self._watchers[state] = nil
            stop()
        end
    end
    for state in pairs(states) do
        if not self._watchers[state] then
            self._watchers[state] = self:_watch(state)
        end
    end

    if self._collection then
        local records = data or {}
        for key, entry in pairs(self._entries) do
            if records[key] == nil then
                self._entries[key] = nil
                release(entry)
            end
        end
        for key, record in pairs(records) do
            local entry = self._entries[key]
            if entry then
                entry.replica:_replace(record)
            else
                local replica = newReplica(record)
                self._entries[key] = { replica = replica, unregister = self._endpoint:Set(key, replica) }
            end
        end
    else
        local entry = self._entries[1]
        if data == nil then
            if entry then
                self._entries[1] = nil
                release(entry)
            end
        elseif entry then
            entry.replica:_replace(data)
        else
            local replica = newReplica(data)
            self._entries[1] = { replica = replica, unregister = self._endpoint:Set(replica) }
        end
    end
end

function Binding:Destroy()
    if not self._alive then
        return
    end
    self._alive = false
    self._pending = false
    for state, stop in pairs(self._watchers) do
        self._watchers[state] = nil
        stop()
    end
    for key, entry in pairs(self._entries) do
        self._entries[key] = nil
        release(entry)
    end
    self._get = nil
end

local function bind(scope, endpoint, get, collection)
    assert(not RunService:IsRunning(), "ClientData.Mock is only for edit-mode previews")
    local binding = setmetatable({
        _alive = true,
        _pending = false,
        _get = get,
        _endpoint = endpoint,
        _collection = collection,
        _entries = {},
        _watchers = {}
    }, Binding)
    table.insert(scope, function()
        binding:Destroy()
    end)
    local ok, message = pcall(function()
        binding:Refresh()
    end)
    if not ok then
        binding:Destroy()
        error(message, 2)
    end
    return binding
end

-- data can be a plain table, a Fusion State, or a table containing States.
function Mock.Bind(scope, singleton, data)
    return bind(scope, singleton, function()
        return data
    end, false)
end

function Mock.BindCollection(scope, collection, records)
    return bind(scope, collection, function()
        return records
    end, true)
end

-- One integration point for existing story fixtures. Getters also support an explicit
-- Refresh after legacy code replaces a Dependencies field outright.
function Mock.BindDependencies(scope, dependencies)
    local ClientData = require(Package.ClientData)
    local bindings = {}
    local controller = {}
    function controller:Refresh()
        for _, binding in ipairs(bindings) do
            binding:Refresh()
        end
    end

    function controller:Destroy()
        for _, binding in ipairs(bindings) do
            binding:Destroy()
        end
        table.clear(bindings)
    end
    table.insert(scope, function()
        controller:Destroy()
    end)
    local ok, message = pcall(function()
        for endpoint, field in pairs({
            Player = "PlayerData",
            Game = "GameState",
            GamePlayer = "GamePlayerState",
            GameModifiers = "GameModifiers",
            Hotbar = "HotbarState"
        }) do
            table.insert(
                bindings,
                bind(scope, ClientData[endpoint], function()
                    return dependencies[field]
                end, false)
            )
        end
        for endpoint, field in pairs({
            Units = "GameUnits",
            Enemies = "GameEnemies",
            Summons = "GameSummons",
            Events = "EventData"
        }) do
            table.insert(
                bindings,
                bind(scope, ClientData[endpoint], function()
                    return dependencies[field]
                end, true)
            )
        end
    end)
    if not ok then
        controller:Destroy()
        error(message, 2)
    end
    return controller
end

return table.freeze(Mock)
