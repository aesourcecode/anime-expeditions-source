local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local function burnOver(scalingPercent: number, duration: number)
    return {
        Scaling = scalingPercent / 100,
        Duration = duration,
        Ticks = math.max(math.floor(duration), 1)
    }
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local burnBySkill = {
        Skill1 = burnOver(parameters[1] or 25, parameters[2] or 3),
        Skill2 = burnOver(parameters[3] or 100, parameters[4] or 5),
        Skill3 = burnOver(parameters[5] or 50, parameters[6] or 5)
    }
    local damagePerFlameUnit = (parameters[7] or 5) / 100
    local burnPerFlameUnit = (parameters[8] or 5) / 100
    local gamePlayer = unit.GamePlayerClass

    if not gamePlayer then
        return
    end

    const function countEquippedFlameUnits(): number
        local count = 0
        for _, unitName in gamePlayer:GetEquippedUnits() do
            const unitInfo = Information:GetAsset(unitName)
            if unitInfo and unitInfo.Element == "Flame" then
                count += 1
            end
        end
        return count
    end

    local flameUnitCount = 0
    const damageBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = "$" .. script.Name
    })

    const function updateKindredFlames()
        flameUnitCount = countEquippedFlameUnits()
        damageBuff:Set(damagePerFlameUnit * flameUnitCount)
    end

    updateKindredFlames()
    maid:Add(gamePlayer.PlayerClass.UnitEquipped:Connect(updateKindredFlames))
    maid:Add(gamePlayer.PlayerClass.UnitUnequipped:Connect(updateKindredFlames))

    maid:Add(unit:BeforeAttackDamage(function(attackParams)
        if attackParams.StatusEffects then
            return
        end

        local burn = burnBySkill[attackParams.SkillName or unit:GetCurrentSkill()]
        if not burn then
            return
        end

        attackParams.StatusEffects = TableUtils.Merge(unit:GetStatusEffects(), { Fire = burn })
    end))

    maid:Add(unit:BeforeStatusEffectApplied(function(effectParams)
        if effectParams.EffectName ~= "Fire" then
            return
        end

        local fireInfo = Information.StatusEffects.Effects.Fire
        effectParams.Scaling = (effectParams.Scaling or fireInfo.Scaling or 0) + burnPerFlameUnit * flameUnitCount
    end))
end
