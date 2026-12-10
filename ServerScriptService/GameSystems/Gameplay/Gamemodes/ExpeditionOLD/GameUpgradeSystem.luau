local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local StatAnvils = require(ReplicatedStorage.Shared.Information.Expeditions.StatAnvils)

local GameUpgradeClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameUpgradeClass)

local GameUpgradeSystem = setmetatable({}, { __index = GameUpgradeClass })
GameUpgradeSystem.__index = GameUpgradeSystem

export type Class = GameUpgradeClass.Class

function GameUpgradeSystem.new(gameClass)
    return setmetatable(
        GameUpgradeClass.new({
            GameClass = gameClass,
            AllowedCards = ExpeditionsInfo.GameUpgrades.AllowedCards,
            AllowedBonuses = ExpeditionsInfo.GameUpgrades.AllowedBonuses
        }),
        GameUpgradeSystem
    )
end

function GameUpgradeSystem.ApplyAnvil(self, anvilData, player: Player?)
    local anvilCeiling = StatAnvils:GetStatCeiling(anvilData.Stat, self:GetBuffs(player))
    if anvilCeiling then
        if anvilCeiling <= 0 then
            return
        end
        local absValue = math.abs(anvilData.Value)
        if absValue > anvilCeiling then
            local clamped = math.sign(anvilData.Value) * anvilCeiling
            anvilData = TableUtils.Merge(anvilData, { Value = clamped })
        end
    end

    if player then
        anvilData = TableUtils.Merge(anvilData, { Player = player })
    end

    self:ApplyBuff(anvilData)

    if player then
        local replica = self.GameClass.Replica
        local playerAnvils = replica.Data.StatAnvilCards[tostring(player.UserId)] or {}
        table.insert(playerAnvils, anvilData)
        replica:Set({ "StatAnvilCards", tostring(player.UserId) }, playerAnvils)
    end
end

return GameUpgradeSystem
