const AbilityUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/AbilityUtils")
const CooldownClass = require("@game/ServerScriptService/GameSystems/CooldownSystem/CooldownClass")
const Maid = require("@packages/Maid")
const ToshiroKit = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass/Passives/Toshiro/ToshiroKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const COOLDOWN_WHILE_PICKING = 999_999

const Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    const cooldownAfterPlacing = cooldown:GetDuration()
    cooldown:SetDuration(COOLDOWN_WHILE_PICKING)

    const spikeCFrame = AbilityUtils:UnitPlacement({
        Ability = parameters.Ability,
        UnitClass = unit,
        RestrictRange = true,
        Maid = abilityMaid
    })
    if not spikeCFrame then
        return "Spike placement canceled!"
    end

    cooldown:ResetStartTime()
    cooldown:SetDuration(cooldownAfterPlacing)

    ToshiroKit.PlaceSpike(unit, spikeCFrame.Position)
    return nil
end

return Ability
