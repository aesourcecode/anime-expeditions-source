const ToshiroKit = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass/Passives/Toshiro/ToshiroKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const Ability = {}

function Ability.Start(unit: UnitClass.Class)
    if not ToshiroKit.Choose(unit) then
        return "Toshiro has already chosen a unit!"
    end
    return nil
end

return Ability
