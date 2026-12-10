const Signal = require("@packages/Signal")
const ToshiroIceZone = require("@game/ReplicatedStorage/Shared/ToshiroIceZone")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

export type State = {
    Spikes: { Vector3 },
    ZoneCorners: { Vector3 }?,
    SpikePlaced: Signal.Signal<Vector3>,
    ZoneFormed: Signal.Signal<>,
    ChosenUnit: UnitClass.Class?,
    UnitChosen: Signal.Signal<>
}

const ToshiroKit = {}

ToshiroKit.Abilities = {
    SpikePlacement = "ToshiroAbility1"
}

const stateByUnit: { [UnitClass.Class]: State } = setmetatable({}, { __mode = "k" }) :: any
const toshiroByCandidate: { [UnitClass.Class]: UnitClass.Class } = setmetatable({}, { __mode = "kv" }) :: any

function ToshiroKit.GetState(unit: UnitClass.Class): State
    local state = stateByUnit[unit]
    if not state then
        state = {
            Spikes = {},
            SpikePlaced = Signal.new(),
            ZoneFormed = Signal.new(),
            UnitChosen = Signal.new()
        }
        stateByUnit[unit] = state
    end
    return state
end

function ToshiroKit.PlaceSpike(unit: UnitClass.Class, position: Vector3)
    const state = ToshiroKit.GetState(unit)
    table.insert(state.Spikes, position)
    state.SpikePlaced:Fire(position)
end

function ToshiroKit.FormZone(unit: UnitClass.Class)
    const state = ToshiroKit.GetState(unit)
    const points = table.clone(state.Spikes)
    table.insert(points, unit:GetPosition())

    state.ZoneCorners = ToshiroIceZone.OrderCorners(points)
    state.ZoneFormed:Fire()
end

function ToshiroKit.IsInZone(unit: UnitClass.Class, position: Vector3): boolean
    const corners = ToshiroKit.GetState(unit).ZoneCorners
    return corners ~= nil and ToshiroIceZone.Contains(corners, position)
end

function ToshiroKit.OfferChoice(unit: UnitClass.Class, candidate: UnitClass.Class): () -> ()
    toshiroByCandidate[candidate] = unit
    return function()
        if toshiroByCandidate[candidate] == unit then
            toshiroByCandidate[candidate] = nil
        end
    end
end

function ToshiroKit.Choose(candidate: UnitClass.Class): boolean
    const unit = toshiroByCandidate[candidate]
    const state = unit and ToshiroKit.GetState(unit)
    if not state or state.ChosenUnit then
        return false
    end

    state.ChosenUnit = candidate
    state.UnitChosen:Fire()
    return true
end

return ToshiroKit
