local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Momentum

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local BUFF_CAP = TagInfo.MaxBuff / 100
local BUFF_PER_SEC = TagInfo.BuffPerSec / 100

-- Every second, gains BuffPerSec% of base speed, up to MaxBuff%. A cancelled tick skips
-- that second. Suppression drops back to base speed and keeps the ramp, which returns on
-- release.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local baseSpeed = enemy.Replica.Data.DefaultSpeed
    local totalBuff = 0

    local function applyBuff()
        local additionalSpeed = GeneralUtils:TrimNumber(baseSpeed * totalBuff, 2)
        enemy:SetDefaultSpeed(baseSpeed + additionalSpeed)
    end

    modifier:WhileActive(function(activeMaid)
        if totalBuff > 0 then
            applyBuff()
        end

        -- Restore base speed when suppressed or the modifier is removed (previously the
        -- ramp stuck).
        activeMaid:Add(function()
            if not enemy or not next(enemy) or not enemy.Alive then
                return
            end
            enemy:SetDefaultSpeed(baseSpeed)
        end)
    end)

    modifier:OnInterval(1, function()
        if totalBuff >= BUFF_CAP then
            return
        end

        totalBuff = math.min(BUFF_CAP, totalBuff + BUFF_PER_SEC)
        applyBuff()
    end)
end
