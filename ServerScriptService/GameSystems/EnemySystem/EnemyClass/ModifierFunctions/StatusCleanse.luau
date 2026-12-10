local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.StatusCleanse

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Every Interval seconds, removes all crowd control effects from enemies in range.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnInterval(TagInfo.Interval, function()
        for _, otherEnemy in enemy:GetEnemiesInRange() do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if not otherEnemy or not next(otherEnemy) then
                continue
            end

            for _, effect in otherEnemy.StatusEffects do
                if not effect or not next(effect) then
                    continue
                end

                local effectInfo = Information.StatusEffects.Effects[effect.EffectName]
                if not effectInfo then
                    continue
                end

                local tags = effectInfo.Tags or {}
                if table.find(tags, "SoftCrowdControl") or table.find(tags, "HardCrowdControl") then
                    effect:Destroy()
                end
            end
        end
    end)
end
