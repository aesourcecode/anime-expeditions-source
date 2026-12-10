local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DestroyQueue = require(script.Parent.DestroyQueue)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Utils = require(Shared:WaitForChild("Utils"))

local function spawnEffect(enemyModel: Model, isSummon: boolean)
    local effect = script.WallVFX:Clone()
    effect.Parent = game.Workspace.CurrentCamera

    local pivot = enemyModel.PrimaryPart and enemyModel.PrimaryPart.CFrame or CFrame.identity
    local offset = CFrame.new(0, -0.5, 0)
    effect:PivotTo(pivot * offset)

    Utils:Emit(effect)
    game.Debris:AddItem(effect, 1)
    DestroyQueue.Queue(enemyModel)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    spawnEffect(enemyModel, params.IsSummon)
end
