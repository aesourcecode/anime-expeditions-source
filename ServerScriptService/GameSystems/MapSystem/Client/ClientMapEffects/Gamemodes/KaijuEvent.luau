local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Effect = {}
Effect.__index = Effect

type Class = typeof(setmetatable(
    {} :: {
        Parameters: {}?,
        Maid: Maid.Class
    },
    Effect
))

function Effect.new(params: {}?): Class
    local self = setmetatable({
        Parameters = params or {},
        Maid = Maid.new()
    }, Effect)

    -- Envy's copy of a unit, clicking it reveals Envy
    self.Maid.OnUnitLoaded = Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(
        unitModel: Model,
        replica: ReplicaClient.Replica
    )
        if not replica.Data.Attributes.EnvyMimic then
            return
        end

        replica.Maid:Add(Nodes.ADD_CLICK_CALLBACK:InvokeSelf(unitModel, function()
            local gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()
            if gameReplica then
                gameReplica:FireServer("RevealEnvy")
            end
        end))
    end)

    return self
end

function Effect.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
