local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Increase Yen earned from kills by {1}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    local multi = parameters[1] and parameters[1] / 100 or 0.1

    local gameClass = unit.GameClass
    local gamePlayer = unit.GamePlayerClass

    maid:Add(gamePlayer.EnemyKilled:Connect(function(enemy)
        local enemyIncome = gameClass:GetEnemyKillIncome(enemy)
        local extraIncome = enemyIncome * multi

        if extraIncome > 0 then
            gamePlayer:AddYen(extraIncome)
            unit:AddTotalFarmYen(extraIncome)
        end
    end))
end
