local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.WetAura

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local StatusEffectName = "Wet"

-- Every Interval seconds, applies Wet to each living enemy in Radius.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    -- Required lazily: StatusEffectClass requires EnemyClass, which loads this module
    -- (cycle at load time).
    local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)

    modifier:OnInterval(TagInfo.Interval, function()
        local effectClass = StatusEffectClass.GetClass(StatusEffectName)

        for _, otherEnemy in enemy:GetEnemiesInRange(TagInfo.Radius) do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if not otherEnemy or not next(otherEnemy) then
                continue
            end
            if otherEnemy:GetId() == enemy:GetId() then
                continue
            end

            local statusEffect = effectClass.new(otherEnemy, {
                EffectName = StatusEffectName,
                IgnoreCooldown = true,
                IgnoreApplyCount = true,
                TimeManager = otherEnemy.TimeManager
            })

            if statusEffect:CanApply() then
                statusEffect:Apply()
            else
                statusEffect:Destroy()
            end
        end
    end)
end
