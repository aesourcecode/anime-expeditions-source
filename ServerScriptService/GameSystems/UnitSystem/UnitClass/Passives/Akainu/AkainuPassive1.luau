local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@game/ReplicatedStorage/Packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local MOLTEN = "Molten"
local FLAME = "Flame"
const MOLTEN_JUSTICE = { "Akainu", "AkainuEVO" }

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local flameWeakening = (parameters[1] or 20) / 100
    local damagePerWeakenedUnit = (parameters[2] or 10) / 100
    local moltenDuration = parameters[4] or 5
    local molten = {
        Scaling = (parameters[3] or 60) / 100,
        Duration = moltenDuration,
        Ticks = math.max(math.floor(moltenDuration), 1),
        BurnBonus = (parameters[5] or 5) / 100,
        EnhancementCap = (parameters[6] or 25) / 100
    }

    local weakenings = {}
    local stolenStrength = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = "$" .. script.Name
    })

    local function updateStolenStrength()
        local weakenedCount = 0
        for _ in weakenings do
            weakenedCount += 1
        end
        stolenStrength:Set(damagePerWeakenedUnit * weakenedCount)
    end

    local function weaken(otherUnit: UnitClass.Class)
        if
            otherUnit:IsClone()
            or otherUnit:GetElement() ~= FLAME
            or table.find(MOLTEN_JUSTICE, otherUnit:GetUnitName())
        then
            return
        end

        local weakening = unit:ApplyBuff(otherUnit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = -flameWeakening,
            IsDebuff = true,
            SourceText = "$" .. script.Name
        })
        if not weakening then
            return
        end

        weakenings[otherUnit] = weakening
        updateStolenStrength()
    end

    local function restore(otherUnit: UnitClass.Class)
        local weakening = weakenings[otherUnit]
        if not weakening then
            return
        end

        weakenings[otherUnit] = nil
        if next(weakening) then
            weakening:Destroy()
        end
        updateStolenStrength()
    end

    maid:Add(PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, weaken, restore))
    maid:Add(function()
        for _, weakening in weakenings do
            if next(weakening) then
                weakening:Destroy()
            end
        end
        table.clear(weakenings)
    end)

    maid:Add(unit:BeforeAttackDamage(function(attackParams)
        attackParams.StatusEffects =
            TableUtils.Merge(attackParams.StatusEffects or unit:GetStatusEffects(), { [MOLTEN] = molten })
    end))
end
