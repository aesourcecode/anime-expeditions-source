--[[

RukiaEVOKit

RukiaEVO's thermometer, shared by her passives and her ability. Its state outlives a
passive refresh. Changed fires whenever the temperature moves or $Byakuya joins or leaves
her map.

--]]

const Signal = require("@packages/Signal")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const DEFAULT_WARM_TEMPERATURE = 50
const TWILIGHT_DRAWBACK_SCALE = 0.5

export type State = {
    Temperature: number,
    WarmTemperature: number,
    FragileBonus: number,
    ByakuyaOnMap: boolean,
    Changed: Signal.Signal<>
}

const RukiaEVOKit = {}

const stateByUnit: { [UnitClass.Class]: State } = setmetatable({}, { __mode = "k" }) :: any

function RukiaEVOKit.GetState(unit: UnitClass.Class): State
    local state = stateByUnit[unit]
    if not state then
        state = {
            Temperature = DEFAULT_WARM_TEMPERATURE,
            WarmTemperature = DEFAULT_WARM_TEMPERATURE,
            FragileBonus = 0,
            ByakuyaOnMap = false,
            Changed = Signal.new()
        }
        stateByUnit[unit] = state
    end
    return state
end

function RukiaEVOKit.SetTemperature(unit: UnitClass.Class, temperature: number)
    const state = RukiaEVOKit.GetState(unit)
    state.Temperature = temperature
    state.Changed:Fire()
end

function RukiaEVOKit.WarmUp(unit: UnitClass.Class)
    RukiaEVOKit.SetTemperature(unit, RukiaEVOKit.GetState(unit).WarmTemperature)
end

function RukiaEVOKit.GetDrawbackScale(unit: UnitClass.Class): number
    return if RukiaEVOKit.GetState(unit).ByakuyaOnMap then TWILIGHT_DRAWBACK_SCALE else 1
end

return RukiaEVOKit
