local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.RetaliationCounter

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local IGNORED_ATTACK_TYPES = { StatusEffect = true, Extra = true, Zone = true }

-- After every HitThreshold direct hits, stuns all units for StunDuration.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    -- Counter lives in the filter so hits keep counting even when the stun is cancelled.
    local hitCount = 0

    modifier:OnEvent(enemy.Damaged, function()
        for _, unit in enemy:CastHitbox({ Radius = 9999 }) do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if not unit or not next(unit) then
                continue
            end
            enemy:StunUnit(unit, { Duration = TagInfo.StunDuration })
        end
    end, function(damageInfo)
        if damageInfo and IGNORED_ATTACK_TYPES[damageInfo.AttackType] then
            return false
        end
        hitCount += 1
        return hitCount % TagInfo.HitThreshold == 0
    end, "Retaliate")
end
