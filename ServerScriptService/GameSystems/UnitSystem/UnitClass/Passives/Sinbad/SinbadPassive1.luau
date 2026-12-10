local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When no $Boss is in this unit's range:
- $SinbadPassive2 is active

When a $Boss is in this unit's range:
- $SinbadPassive3 is active
- Does not deactivate $SinbadPassive2
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    maid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
        local bossFound = false
        local unitCFrame = unit:GetCFrame()
        local range = unit:GetStat("Range") or 0
        -- local enemiesInRange = unit:GetEnemiesInRange() -- can't use because
        -- untargettable bosses won't count as a boss in range

        if unitCFrame and range > 0 then
            for _, enemy in gameClass.Enemies do
                if not enemy or not next(enemy) then
                    continue
                end
                if not enemy.Alive then
                    continue
                end
                if not enemy:IsBoss() then
                    continue
                end
                local enemyCFrame = enemy:GetCFrame()
                if not enemyCFrame then
                    continue
                end
                if GeneralUtils:GetMagnitude(unitCFrame, enemyCFrame, true) > range then
                    continue
                end
                bossFound = true
                break
            end
        end
        unit:SetAttribute("HaveBossInRange", bossFound)
    end))
end
