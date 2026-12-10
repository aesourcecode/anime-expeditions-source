--[[

RukiaEVOPassive2

Hypothermic Grace. Every degree below zero on her thermometer raises her SPA by 1%.

Her $Freeze deals 50% of her damage over its duration, one tick a second, and every degree
below zero raises that factor by 1%. A $Freeze that already sets its own damage (her
ability's) keeps it.

--]]

const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const RukiaEVOKit = require("./RukiaEVOKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const FREEZE = "Freeze"
const SPA_PER_DEGREE = 0.01
const FREEZE_DAMAGE = 0.5
const FREEZE_DAMAGE_PER_DEGREE = 0.01

return function(unit: UnitClass.Class, _parameters, maid: Maid.Class)
    const state = RukiaEVOKit.GetState(unit)

    const function getDegreesBelowZero(): number
        return math.max(-state.Temperature, 0)
    end

    const spaDrawback = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "SPA",
        Type = "Multiply",
        SourceText = "$" .. script.Name
    })

    const function updateDrawback()
        spaDrawback:Set(getDegreesBelowZero() * SPA_PER_DEGREE * RukiaEVOKit.GetDrawbackScale(unit))
    end
    maid:Add(state.Changed:Connect(updateDrawback))
    updateDrawback()

    maid:Add(unit:BeforeStatusEffectApplied(function(effectParams)
        if effectParams.EffectName ~= FREEZE or effectParams.Scaling then
            return
        end

        effectParams.Scaling = FREEZE_DAMAGE + getDegreesBelowZero() * FREEZE_DAMAGE_PER_DEGREE
        effectParams.Ticks = math.max(math.round(effectParams.Duration or 1), 1)
        effectParams.DelayFirstTick = true
    end))
end
