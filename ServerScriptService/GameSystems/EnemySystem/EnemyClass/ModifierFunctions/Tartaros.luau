local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local TagInfo = Information.EnemyModifiers.List.Tartaros

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local MAX_RANGE = TagInfo.ChompRange

-- Every Interval seconds, eats one nearby Basic enemy and gains Regen1 for RegenDuration.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local gameId = enemy:GetGameID()
    local mapId = enemy:GetMapID()
    local regenGranted = false

    local function removeRegen()
        if not regenGranted then
            return
        end
        regenGranted = false
        if not enemy or not next(enemy) or not enemy.Alive then
            return
        end
        enemy:RemoveModifiers({ "Regen1" })
    end

    -- If the modifier is removed mid-Regen the timer is cancelled with the maid, so strip
    -- Regen here.
    maid:Add(removeRegen)

    modifier:OnInterval(TagInfo.Interval, function()
        local cf = enemy:GetCFrame()

        for _, otherEnemy in Nodes.GET_ALL_ENEMIES:InvokeSelf(gameId, mapId) do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if not otherEnemy or not next(otherEnemy) then
                continue
            end
            if otherEnemy:GetId() == enemy:GetId() then
                continue
            end

            local otherCf = otherEnemy:GetCFrame()
            if cf and otherCf and (cf.Position - otherCf.Position).Magnitude > MAX_RANGE then
                continue
            end
            if otherEnemy:GetTypeKey() ~= "Basic" then
                continue
            end

            otherEnemy:Die()

            -- Keyed timer in enemy time: a second chomp during Regen extends it instead
            -- of cutting it short.
            if not enemy:HasModifier("Regen1") then
                enemy:AddModifiers({ "Regen1" })
                regenGranted = true
            end
            maid.TartarosRegen = enemy.TimeManager:Delay(TagInfo.RegenDuration, removeRegen)

            break
        end
    end)
end
