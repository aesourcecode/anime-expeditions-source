local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Warlock

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Every Interval seconds, shields nearby enemies and gives them a speed buff. The speed
-- buff is applied once per target (previously it stacked every interval). Suppression
-- ends the speed buffs; shields already granted stay.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    -- [otherEnemy] = AddDebuff cleanup. Entries drop when the target is destroyed.
    local speedBuffed: { [any]: () -> () } = {}
    local activeMaid: MaidClass.Class? = nil

    modifier:WhileActive(function(newActiveMaid)
        activeMaid = newActiveMaid
        newActiveMaid:Add(function()
            activeMaid = nil
            for _, cleanup in speedBuffed do
                cleanup()
            end
            table.clear(speedBuffed)
        end)
    end)

    modifier:OnInterval(TagInfo.Interval, function()
        -- Always set while the interval can activate
        local currentMaid = activeMaid
        if not currentMaid then
            return
        end

        for _, otherEnemy in enemy:GetEnemiesInRange(TagInfo.Radius) do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if not otherEnemy or not next(otherEnemy) then
                continue
            end
            if otherEnemy == enemy then
                continue
            end
            if otherEnemy:GetHealth() <= 1 then
                continue
            end
            if otherEnemy:HasModifier(script.Name) then
                continue
            end

            otherEnemy:AddShield(TagInfo.ShieldBuff)

            if speedBuffed[otherEnemy] then
                continue
            end
            speedBuffed[otherEnemy] = otherEnemy:AddDebuff("Speed", -(TagInfo.SpeedBuff / 100))
            currentMaid:Add(otherEnemy.Destroyed:Once(function()
                speedBuffed[otherEnemy] = nil
            end))
        end
    end)
end
