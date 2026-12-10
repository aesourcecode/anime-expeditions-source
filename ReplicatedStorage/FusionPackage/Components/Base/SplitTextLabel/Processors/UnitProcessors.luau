--[[

UnitProcessors

Composes the public Unit processors with standalone-compatible tooltip fallbacks.

--]]

const UnitProcessorAssembly = require("./UnitProcessorAssembly")

return UnitProcessorAssembly({
    ElementsTextProcessor = require("./Elements"),
    KeywordsTextProcessor = require("./Keywords"),
    StatusEffectsTextProcessor = require("./StatusEffects"),
    PassivesTextProcessor = require("./Passives"),
    AbilitiesTextProcessor = require("./Abilities"),
    UnitAttackTextProcessor = require("./UnitAttack"),
    ItemsTextProcessor = require("./Items"),
    UnitsTextProcessor = require("./Units"),
    TraitsTextProcessor = require("./Traits")
})
