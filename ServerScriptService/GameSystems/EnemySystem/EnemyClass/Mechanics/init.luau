local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local GameMechanics = require(ReplicatedStorage.Shared.Information.GameMechanics)

local Mechanics = {}
Mechanics.__index = Mechanics

export type Class = typeof(setmetatable(
    {} :: {
        Owner: any,
        Mechanics: { [string]: any },

        Maid: Maid.Class
    },
    Mechanics
))

function Mechanics.new(owner: any): Class
    local self = setmetatable({
        Owner = owner,
        Mechanics = {},

        Maid = Maid.new()
    }, Mechanics)

    if self.Owner and self.Owner.Replica then
        self.Owner.Replica:Set({ "Mechanics" }, {})
    end

    return self
end

function Mechanics.Has(self: Class, mechanic: string): boolean
    return self.Mechanics[mechanic] ~= nil
end

function Mechanics.Get(self: Class, mechanic: string): {}?
    return self.Mechanics[mechanic]
end

function Mechanics.GetAll(self: Class): {}
    return self.Mechanics
end

function Mechanics.Fire(self: Class, mechanic: string, hook: string, ...)
    local mechanicObj = self.Mechanics[mechanic]
    if not mechanicObj or not mechanicObj[hook] then
        return
    end
    mechanicObj[hook](mechanicObj, ...)
end

function Mechanics.FireAll(self: Class, hook: string, ...)
    for mechanic, obj in self.Mechanics do
        self:Fire(mechanic, hook, ...)
    end
end

function Mechanics.Add(self: Class, mechanic: string, properties: {}?)
    if self:Has(mechanic) then
        self:Remove(mechanic)
    end

    local mechanicModule = script:FindFirstChild(mechanic, true)
    if not mechanicModule then
        warn(`Could not find mechanic module for {mechanic}!`)
        return
    end

    local s, mechanicClass = pcall(require, mechanicModule)
    if not s then
        warn(`Failed to load mechanic {mechanic}!`)
        warn(mechanicClass)
        return
    end

    local props = TableUtils.Merge(GameMechanics:Get(mechanic) or {}, properties or {})
    local s, mechanicObj = pcall(mechanicClass.new, self.Owner, props)
    if not s then
        warn(`Failed to create mechanic object for {mechanic}`)
        return
    end

    self.Mechanics[mechanic] = mechanicObj
    self.Maid[mechanic] = mechanicObj

    local s, result = pcall(function()
        if mechanicObj.Initialize then
            mechanicObj:Initialize()
        end
    end)

    if not s then
        warn(`Failed to initialize mechanic {mechanic}!`)
        warn(result)
    end

    if self.Owner and self.Owner.Replica then
        self.Owner.Replica:Set({ "Mechanics", mechanic }, props)
    end

    return mechanicObj
end

function Mechanics.Remove(self: Class, mechanic: string)
    self.Maid[mechanic] = nil
    self.Mechanics[mechanic] = nil
end

function Mechanics.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Mechanics
