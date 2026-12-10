local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")

local Utils = require(Shared:WaitForChild("Utils"))

local function spawnEffect(enemyModel, isSummon: boolean)
    local animationTrack =
        Utils:PlayAnimation(enemyModel, EnemyAnimations.Takedown, Enum.AnimationPriority.Action4, false)
    animationTrack.TimePosition = 2
    animationTrack:AdjustSpeed(-1)

    -- local list = {} for i,v in enemyModel:GetDescendants() do if (v:IsA("BasePart") or
    -- v:IsA("Decal")) and v.Transparency == 0 then v.Transparency = 1 table.insert(list,
    -- v) end end

    -- for i,v in list do TweenService:Create(v, TweenInfo.new(1), {Transparency =
    -- 0}):Play() end
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    spawnEffect(enemyModel)
end
