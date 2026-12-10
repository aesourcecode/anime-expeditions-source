local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Bulwark

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Every Interval seconds, becomes immune to damage for Duration seconds.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    -- Suppression closes an open immunity window.
    modifier:WhileActive(function(activeMaid)
        activeMaid:Add(function()
            maid.BulwarkImmunity = nil
            maid.BulwarkImmunityTimer = nil
        end)
    end)

    modifier:OnInterval(TagInfo.Interval, function()
        -- Keyed slots: a new window replaces the previous one, and removing the modifier
        -- (or the enemy dying) runs the hook remover, so immunity can never be left
        -- behind.
        maid.BulwarkImmunity = enemy:BeforeDamageTaken(function(damageInfo)
            if damageInfo.IgnoreModifiers then
                return
            end
            damageInfo.ForcedDamage = 0
        end)

        maid.BulwarkImmunityTimer = enemy.TimeManager:Delay(TagInfo.Duration, function()
            maid.BulwarkImmunity = nil
        end)
    end)
end
