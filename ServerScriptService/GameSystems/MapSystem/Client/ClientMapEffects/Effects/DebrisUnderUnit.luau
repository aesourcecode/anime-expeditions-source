local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local OtherVFX = VisualEffects:WaitForChild("OtherVFX")

local Effect = {}
Effect.__index = Effect

function Effect.new(params: {}?)
    local params = params or {}
    local self = setmetatable({
        Parameters = params,
        Maid = Maid.new()
    }, Effect)

    self.Maid.OnUnitLoaded = Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(
        unitModel: Model,
        replica: ReplicaClient.Replica
    )
        local modelExtentsSize = unitModel:GetExtentsSize()

        local part = OtherVFX[self.Parameters.DebrisName or "DirtPlacement"]:Clone()
        part.CFrame = CFrame.new(unitModel:GetPivot().Position)
            * CFrame.new(0, -modelExtentsSize.Y / 2 + 0.02, 0)
            * CFrame.Angles(0, math.rad(90), 0)
        part.Parent = workspace.Filter

        replica.Maid:Add(function()
            part:Destroy()
        end)
    end)

    return self
end

function Effect:Destroy()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
