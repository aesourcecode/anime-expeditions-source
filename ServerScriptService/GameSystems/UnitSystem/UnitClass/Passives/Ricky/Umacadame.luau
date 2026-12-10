local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local _newRandom = Random.new()

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local _currentCapacuty = 0
    local totalSummonCount = 0

    local _gameId = unit:GetGameID()
    local _mapId = unit:GetMapID()
    local _interval = 1

    maid:Add(task.spawn(function()
        while true do
            unit.TimeManager:Wait(1)
            if totalSummonCount >= 1 then
                continue
            end

            -- Initialize summon info
            local summonInfo = {
                Name = "Cada",
                ModelName = "CadaRunning",

                Health = 67,
                Speed = 15,
                Modifiers = { "Sprinter" },

                IgnoreHitDamage = true,
                Summoner = unit.ID,
                Owner = owner,

                PathIndex = 1
            }

            -- Spawn Summon
            local newSummon = gameClass:SpawnSummon(summonInfo, owner)
            if not newSummon then
                continue
            end
            totalSummonCount += 1

            local function reduceCapacity()
                totalSummonCount -= 1
            end

            -- Cleanups
            maid:Add(newSummon.Destroyed:Once(reduceCapacity))
            maid:Add(newSummon)
        end
    end))
end
