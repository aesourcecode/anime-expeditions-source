--[[

RukiaEVOPassive3

Twilight Confession. While $Byakuya or $ByakuyaEVO is on her map, her $RukiaEVOPassive2
SPA drawback and her $RukiaEVOAbility1 risk window and stun are halved. Each such $Byakuya
gains from $Fragile as a $Hydro unit would, and treats every enemy as having a
Movespeed-related Modifier.

--]]

const ByakuyaKit = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass/Passives/Byakuya/ByakuyaKit")
const Fragile = require("@game/ServerScriptService/GameSystems/StatusEffectSystem/StatusEffectClass/Fragile")
const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const RukiaEVOKit = require("./RukiaEVOKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const BYAKUYA_NAMES = {
    Byakuya = true,
    ByakuyaEVO = true
}

return function(unit: UnitClass.Class, _parameters, maid: Maid.Class)
    const state = RukiaEVOKit.GetState(unit)
    const byakuyaMaids: { [UnitClass.Class]: Maid.Class } = {}

    const function setByakuyaOnMap(isOnMap: boolean)
        if state.ByakuyaOnMap == isOnMap then
            return
        end
        state.ByakuyaOnMap = isOnMap
        state.Changed:Fire()
    end

    const function isByakuyaOnMap(otherUnit: UnitClass.Class): boolean
        if not PassiveUtils:IsValidUnit(otherUnit) or otherUnit.IsDestroying or otherUnit:IsClone() then
            return false
        end
        if not BYAKUYA_NAMES[otherUnit:GetUnitName()] then
            return false
        end
        return otherUnit:GetGameID() == unit:GetGameID() and otherUnit:GetMapID() == unit:GetMapID()
    end

    const function track(otherUnit: UnitClass.Class)
        if byakuyaMaids[otherUnit] or not isByakuyaOnMap(otherUnit) then
            return
        end

        const byakuyaMaid = Maid.new()
        byakuyaMaids[otherUnit] = byakuyaMaid
        byakuyaMaid:Add(otherUnit:AddModifier(ByakuyaKit.Modifiers.AllEnemiesMovespeedRelated, 1))
        byakuyaMaid:Add(otherUnit:AddModifier(Fragile.BeneficiaryModifier, 1))
        byakuyaMaid:Add(otherUnit.Destroying:Once(function()
            byakuyaMaids[otherUnit] = nil
            byakuyaMaid:Destroy()
            setByakuyaOnMap(next(byakuyaMaids) ~= nil)
        end))

        setByakuyaOnMap(true)
    end

    for _, otherUnit in UnitClass.GetAll(unit:GetGameID(), unit:GetMapID()) do
        track(otherUnit)
    end
    maid:Add(UnitClass.Created:Connect(track))

    maid:Add(function()
        for _, byakuyaMaid in byakuyaMaids do
            byakuyaMaid:Destroy()
        end
        table.clear(byakuyaMaids)
        setByakuyaOnMap(false)
    end)
end
