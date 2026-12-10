local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Stunner

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local RADIUS = TagInfo.Radius or 50

-- Every Interval seconds, stuns the StunCount nearest units.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnInterval(TagInfo.Interval, function()
        local unitsInRange = enemy:CastHitbox({ Radius = RADIUS })
        local stunCount = 0

        if #unitsInRange > 1 then
            local enemyCFrame = enemy:GetCFrame()
            table.sort(unitsInRange, function(a, b)
                local magA = GeneralUtils:GetMagnitude(enemyCFrame, a:GetCFrame())
                local magB = GeneralUtils:GetMagnitude(enemyCFrame, b:GetCFrame())
                return magA < magB
            end)
        end

        for _, unit in unitsInRange do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end -- a stunned unit may retaliate and kill us mid-loop
            if not unit or not next(unit) then
                continue
            end
            if stunCount >= TagInfo.StunCount then
                break
            end

            enemy:StunUnit(unit, { Duration = TagInfo.StunDuration })
            stunCount += 1
        end
    end)
end
