--[[

UnitBuffs

Helpers for tree effects that buff units. Buffs given here go away with the unit or with
the maid passed in, whichever is first.

--]]

const BuffClass = require("@game/ServerScriptService/GameSystems/BuffSystem/BuffClass")
const Maid = require("@packages/Maid")
const TableUtils = require("@game/ReplicatedStorage/Shared/Utils/Table")
const t = require("@packages/t")

const SOURCE_TEXT = "Skill Tree"

const UnitBuffs = {}

const function isAlive(unit: any): boolean
    return unit ~= nil and next(unit) ~= nil and not unit.IsDestroying
end
UnitBuffs.isAlive = isAlive

-- Returns the buff, or nil if the unit refused it
function UnitBuffs.give(unit: any, params: BuffClass.Parameters, maid: Maid.Class): BuffClass.Class?
    assert(t.table(unit))
    assert(t.table(params))
    assert(t.table(maid))
    if not isAlive(unit) then
        return nil
    end

    const buff = BuffClass.new(TableUtils.Merge({
        SourceText = SOURCE_TEXT,
        TimeManager = unit.GameClass and unit.GameClass.TimeManager
    }, params))
    if not buff:Apply(unit) then
        if next(buff) then
            buff:Destroy()
        end
        return nil
    end

    const function destroy()
        if buff.Destroy then
            buff:Destroy()
        end
    end
    buff:BindToMaid(maid, destroy)
    buff:BindToMaid(unit.Maid, destroy)
    return buff
end

-- Runs callback for each of the player's placed units now and as they get placed, until
-- maid is cleaned
function UnitBuffs.eachOwnedUnit(gameClass: any, player: Player, maid: Maid.Class, callback: (unit: any) -> ())
    const gamePlayer = gameClass.GamePlayers[player]
    if gamePlayer then
        for _, unit in gamePlayer.GameUnits do
            if isAlive(unit) then
                callback(unit)
            end
        end
    end
    maid:GiveTask(gameClass.UnitAdded:Connect(function(unit: any)
        if isAlive(unit) and unit:GetOwner() == player then
            callback(unit)
        end
    end))
end

return table.freeze(UnitBuffs)
