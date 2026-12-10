local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
--[[
    Every {1} seconds:
    - Inflict $GowtherMark on the strongest enemy in range without $GowtherMark applied
    $GowtherMarked enemies receive {2}% increased incoming damage.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local interval = parameters[1] or 1
    local damageIncrease = (parameters[2] and parameters[2] / 100) or 2
    local effectParams = {
        Duration = 999_999,
        IgnoreCooldown = true
    }

    local _gameId = unit:GetGameID()
    local _mapId = unit:GetMapID()

    local function getStrongest(): UnitClass.Enemy
        local allEnemies = unit:GetEnemiesInRange()
        local valiedEnemies = {}

        for _, enemy in allEnemies do
            if enemy:HasStatusEffect("GowtherMark") then
                continue
            end
            if not unit:CanApplyStatusEffect(enemy, "GowtherMark", effectParams) then
                continue
            end
            table.insert(valiedEnemies, enemy)
        end

        if #valiedEnemies > 1 then
            table.sort(valiedEnemies, function(a: UnitClass.Enemy, b: UnitClass.Enemy)
                local totalA = a:GetHealth() + a:GetShield() + (PassiveUtils:GetTotalPathProgress(a) / 10_000)
                local totalB = b:GetHealth() + b:GetShield() + (PassiveUtils:GetTotalPathProgress(b) / 10_000)
                return totalA > totalB
            end)
        end

        return valiedEnemies[1]
    end

    local timer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "BrightPurple",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(timer.Ticked:Connect(function()
        -- Cleanup
        unit.Maid.GowtherMarkDestroy = nil

        -- Find new strongest
        local strongestEnemy = getStrongest()
        if not strongestEnemy or not strongestEnemy.Alive then
            -- timer:AddProgress(interval - 1)
            return
        end

        -- Apply
        local cleanup = strongestEnemy:AddDebuff("Damage", damageIncrease)
        unit:ApplyStatusEffect(strongestEnemy, "GowtherMark", effectParams)
        unit:SetAttribute("MakedEnemy", strongestEnemy:GetId())

        unit.Maid.GowtherMarkDestroy = function()
            if cleanup then
                cleanup()
                cleanup = nil
            end

            if unit:IsActive() then
                unit:SetAttribute("MakedEnemy", nil)
            end

            if strongestEnemy and PassiveUtils:IsEnemyAlive(strongestEnemy) then
                strongestEnemy:RemoveStatusEffectByName("GowtherMark")
            end
        end

        unit.Maid.GowtherMarkEnemyDestroy = strongestEnemy.Destroyed:Once(function()
            unit.Maid.GowtherMarkDestroy = nil
        end)
    end))

    maid:Add(function()
        unit.Maid.GowtherMarkDestroy = nil
    end)
end
