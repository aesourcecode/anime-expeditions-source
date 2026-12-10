local Maid = require("@packages/Maid")

local Cache = {}

local Phases = {}
Phases.__index = Phases

export type Class = typeof(setmetatable(
    {} :: {
        Owner: any,
        GroupName: string,
        Current: any?,
        Registered: { { Mechanic: any, CanEnter: (owner: any) -> boolean, Priority: number } },
        Maid: Maid.Class
    },
    Phases
))

function Phases.Get(owner: any, groupName: string, properties: {}?): Class
    if not Cache[owner] then
        Cache[owner] = {}
    end

    if not Cache[owner][groupName] then
        local obj = Phases.new(owner, groupName, properties)
        Cache[owner][groupName] = obj
        owner.Mechanics.Maid:GiveTask(obj)
        owner.Mechanics.Maid:GiveTask(function()
            Cache[owner] = nil
        end)
    end

    return Cache[owner][groupName]
end

function Phases.new(owner: any, groupName: string, properties: {}?): Class
    local props = properties or {}

    local self = setmetatable({
        Owner = owner,
        GroupName = groupName,
        Current = nil,
        Registered = {},
        Maid = Maid.new()
    }, Phases)

    for _, signal in props.Signals or {} do
        self.Maid:GiveTask(signal:Connect(function()
            self:Update()
        end))
    end

    return self
end

function Phases.Register(self: Class, mechanic: any, canEnter: (owner: any) -> boolean, priority: number?)
    table.insert(self.Registered, {
        Mechanic = mechanic,
        CanEnter = canEnter,
        Priority = priority or 0
    })

    table.sort(self.Registered, function(a, b)
        return a.Priority > b.Priority
    end)

    self:Update()
end

function Phases.Update(self: Class)
    local owner = self.Owner
    local nextPhase = nil

    -- Highest priority valid phase wins
    for _, entry in self.Registered do
        local ok, result = pcall(entry.CanEnter, owner)
        if ok and result then
            nextPhase = entry.Mechanic
            break
        end
    end

    if nextPhase == self.Current then
        return
    end

    if self.Current and self.Current.ExitPhase then
        local ok, err = pcall(self.Current.ExitPhase, self.Current)
        if not ok then
            warn(err)
        end
    end

    self.Current = nextPhase

    if self.Current and self.Current.EnterPhase then
        local ok, err = pcall(self.Current.EnterPhase, self.Current)
        if not ok then
            warn(err)
        end
    end
end

function Phases.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return Phases
