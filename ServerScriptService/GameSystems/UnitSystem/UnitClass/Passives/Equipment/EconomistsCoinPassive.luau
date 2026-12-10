local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
At the end of each wave, return {1}% of Yen spent during that wave (Per Player, Does not
stack)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class) -- parameter[1] is the
    local parameters = parameters or {}
    local refundPercent = parameters[1] or 1
    local gameClass: Types.GameClass = unit.GameClass
    local gamePlayer = unit.GamePlayerClass

    if not gameClass or not gamePlayer then
        return
    end

    local registry = gameClass.EconomistsCoinRegistry
    if not registry then
        registry = {
            Players = {}
        }
        gameClass.EconomistsCoinRegistry = registry
    end

    local playerEntry = registry.Players[gamePlayer]
    if not playerEntry then
        playerEntry = {
            Units = {},
            YenSpentBaseline = gamePlayer.GamePlayerStats.TotalYenSpent or 0,
            Connections = {}
        }
        registry.Players[gamePlayer] = playerEntry

        local function getBestPercent(): number
            local bestPercent = 0
            for _, percent in playerEntry.Units do
                if percent > bestPercent then
                    bestPercent = percent
                end
            end
            return bestPercent
        end

        local function tryRefund()
            local bestPercent = getBestPercent()
            if bestPercent <= 0 then
                return
            end

            local totalYenSpent = gamePlayer.GamePlayerStats.TotalYenSpent or 0
            local yenSpentThisWave = totalYenSpent - playerEntry.YenSpentBaseline
            playerEntry.YenSpentBaseline = totalYenSpent

            if yenSpentThisWave <= 0 then
                return
            end

            local refundAmount = math.floor(yenSpentThisWave * (bestPercent / 100))
            if refundAmount > 0 then
                gamePlayer:AddYen(refundAmount)
            end
        end

        -- Wave skip advances before WaveCleared, so refund when the next wave starts.
        table.insert(
            playerEntry.Connections,
            gameClass.WaveStarted:Connect(function()
                tryRefund()
            end)
        )

        -- Last wave (and clears before skip) never get another WaveStarted.
        table.insert(
            playerEntry.Connections,
            gameClass.WaveCleared:Connect(function(waveIndex: number)
                if waveIndex == gameClass:GetWave() then
                    tryRefund()
                end
            end)
        )
    end

    playerEntry.Units[unit] = refundPercent

    maid:Add(function()
        playerEntry.Units[unit] = nil
        if next(playerEntry.Units) then
            return
        end

        for _, connection in playerEntry.Connections do
            connection:Disconnect()
        end
        table.clear(playerEntry.Connections)
        registry.Players[gamePlayer] = nil
    end)
end
