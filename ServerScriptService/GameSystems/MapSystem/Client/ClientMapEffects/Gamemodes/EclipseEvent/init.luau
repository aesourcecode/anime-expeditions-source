local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

local Effect = {}
Effect.__index = Effect

type Class = typeof(setmetatable(
    {} :: {
        Map: Instance,
        Parameters: {}?,

        Destroyed: boolean,
        Maid: Maid.Class
    },
    Effect
))

function Effect.new(params: {}?): Class
    local params = params or {}
    local self = setmetatable({
        Map = nil,
        Parameters = params,

        Destroyed = false,
        Maid = Maid.new()
    }, Effect)

    self.Maid:GiveTask(task.spawn(function()
        self:Initialize()
    end))

    return self
end

function Effect.Initialize(self: Class)
    self.Maid:GiveTask(Nodes.GET_LIGHTING_PRESET:Connect(function()
        return script:WaitForChild("LightingConfig")
    end))
end

function Effect.Destroy(self: Class)
    self.Destroyed = true
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
