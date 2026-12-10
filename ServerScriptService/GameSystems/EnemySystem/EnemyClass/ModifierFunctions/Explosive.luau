local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Explosive

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local EXPLOSION_RANGE = TagInfo.ExplosionRange
local STUN_DURATION = TagInfo.StunDuration

-- On death, stuns every unit within ExplosionRange.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnDeath(function()
        enemy.Replica:Set({ "Exploded" }, true)

        for _, unit in enemy:CastHitbox({ Radius = EXPLOSION_RANGE }) do
            if not enemy or not next(enemy) then
                break
            end -- dead already; only guard against teardown
            if not unit or not next(unit) then
                continue
            end
            enemy:StunUnit(unit, { Duration = STUN_DURATION })
        end
    end)
end
