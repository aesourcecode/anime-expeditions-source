local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Sword

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local respawnCap = TagInfo.RespawnCapacity or 2

-- [hostEnemyId] = respawns so far. Cleared whenever the chain ends, not only at the cap.
local respawnCount = {}

-- On death (not to damage over time), respawns itself up to RespawnCapacity times.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local spawnInfo = enemy.SpawnInfo
    local hostEnemyId = enemy:GetHostEnemyID() or enemy:GetId()
    spawnInfo.HostEnemyID = hostEnemyId
    respawnCount[hostEnemyId] = respawnCount[hostEnemyId] or 0

    modifier:OnDeath(function(_, damageInfo)
        -- Chain ends: cap reached
        if respawnCount[hostEnemyId] >= respawnCap then
            respawnCount[hostEnemyId] = nil
            return
        end

        -- Chain ends: died to DoT, or had a damaging status effect on death
        if (damageInfo and damageInfo.AttackType == "StatusEffect") or enemy:HasDamageStatusEffect() then
            respawnCount[hostEnemyId] = nil
            return
        end

        -- Chain ends: something else claims its death (e.g. $Possession)
        if not enemy:CanSpawnOnDeath() then
            respawnCount[hostEnemyId] = nil
            return
        end

        respawnCount[hostEnemyId] += 1

        -- Players needed for test gamemode to work properly
        local players = enemy.GameClass.PlayerGroup:GetPlayers()
        enemy.GameClass:SpawnEnemy(spawnInfo, players[1])
    end)
end
