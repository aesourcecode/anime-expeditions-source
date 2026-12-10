--[[

RukiaEVOPassive1

Calm Blizzard's Embrace. Each default attack cools her thermometer by {2} degrees, from
{1} towards -{1}. The meter beside her upgrade panel shows the temperature, filling right
of its middle when warm and left when cold.

Every enemy her attacks hit is $Slowed by {3}%, rising {3}% a second; once it reaches {4}%
the $Slow gives way to a {5}s $Freeze. Below {6} degrees her hits also $Freeze for {5}s
and inflict $Fragile for {7}s, taking +{8}% from $Hydro and -{8}% from $Flame.

Reaching -{1} degrees freezes everything in range for {5}s, allies included (a stun),
inflicts {9}s $Fragile on the enemies, and warms her straight back to {1} degrees.

--]]

const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const RukiaEVOKit = require("./RukiaEVOKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const SLOW = "Slow"
const FREEZE = "Freeze"
const FRAGILE = "Fragile"
const STUN = "Stun"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    const warmTemperature: number = parameters[1] or 50
    const cooling: number = parameters[2] or 5
    const slowStepPercent: number = parameters[3] or 5
    const slowCapPercent: number = parameters[4] or 30
    const freezeDuration: number = parameters[5] or 2
    const fragileThreshold: number = parameters[6] or 0
    const fragileDuration: number = parameters[7] or 4
    const fragileBonus: number = (parameters[8] or 20) / 100
    const burstFragileDuration: number = parameters[9] or 8

    const coldestTemperature = -warmTemperature
    const slowStep = slowStepPercent / 100
    const slowCap = slowCapPercent / 100
    const slowRampSeconds = (slowCapPercent - slowStepPercent) / slowStepPercent
    const slowCooldownId = "RukiaEVOSlow" .. tostring(unit.ID)

    const state = RukiaEVOKit.GetState(unit)
    state.WarmTemperature = warmTemperature
    state.FragileBonus = fragileBonus
    state.Temperature = math.min(state.Temperature, warmTemperature)

    const thermometer = unit:GetMeter(script.Name, {
        Value = state.Temperature,
        MinValue = coldestTemperature,
        MaxValue = warmTemperature,
        Suffix = "°",
        Theme = "Centered",
        FillGradient = "Flame",
        NegativeFillGradient = "Hydro",
        Passive = parameters.Passive
    })
    maid:Add(thermometer)

    const function showTemperature()
        thermometer:Set(state.Temperature)
    end
    maid:Add(state.Changed:Connect(showTemperature))
    showTemperature()

    const function freeze(enemy: UnitClass.Enemy)
        unit:ApplyStatusEffect(enemy, FREEZE, { Duration = freezeDuration })
    end

    const function inflictFragile(enemy: UnitClass.Enemy, duration: number)
        unit:ApplyStatusEffect(enemy, FRAGILE, {
            Duration = duration,
            HydroIncrease = fragileBonus,
            FlameReduction = fragileBonus
        })
    end

    const function rampSlow(enemy: UnitClass.Enemy)
        const slow = unit:ApplyStatusEffect(enemy, SLOW, {
            SpeedScaling = slowStep,
            Duration = slowRampSeconds,
            CooldownId = slowCooldownId
        })
        if not slow then
            return
        end

        const function strengthen()
            if not next(slow) then
                return
            end
            slow.SpeedScaling = math.min(slow.SpeedScaling + slowStep, slowCap)
            slow.Maid:Add(slow.TimeManager:Delay(1, strengthen))
        end
        slow.Maid:Add(slow.TimeManager:Delay(1, strengthen))

        slow.Ended:Connect(function(alive: boolean)
            if not alive or not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
                return
            end
            freeze(enemy)
        end)
    end

    const function freezeSurroundings()
        for _, enemy in unit:GetEnemiesInRange() do
            freeze(enemy)
            inflictFragile(enemy, burstFragileDuration)
        end
        for _, ally in PassiveUtils:GetUnitsInRange(unit) do
            unit:ApplyStatusEffectToUnit(ally, STUN, { Duration = freezeDuration })
        end
    end

    maid:Add(unit.AttackStarted:Connect(function(
        _skillName: string,
        attackType: string,
        _attackInfo: UnitClass.AttackEventData
    )
        if attackType ~= "Default" or state.Temperature <= coldestTemperature then
            return
        end

        const temperature = state.Temperature - cooling
        if temperature > coldestTemperature then
            RukiaEVOKit.SetTemperature(unit, temperature)
            return
        end

        freezeSurroundings()
        RukiaEVOKit.WarmUp(unit)
    end))

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        const enemy = damageInfo.Enemy
        rampSlow(enemy)

        if state.Temperature < fragileThreshold then
            freeze(enemy)
            inflictFragile(enemy, fragileDuration)
        end
        return damageInfo
    end))
end
