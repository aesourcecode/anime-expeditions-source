local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Mind Control all enemies in range, forcing them to walk backwards for {1} seconds.
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {})
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local enemiesInRange = unit:GetEnemiesInRange()

    for _, enemy in enemiesInRange do
        unit:ApplyStatusEffect(enemy, "Rewind", {
            Duration = parameters[1] or 2
        })
    end
end

return Ability
