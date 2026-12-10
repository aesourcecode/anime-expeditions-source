--[[

SharedUnitProcessors

Composes shared Unit processors using only presentation tooltip resolvers. Public fallback
wrappers are deliberately absent from this dependency graph.

--]]

const UnitProcessorAssembly = require("./UnitProcessorAssembly")
const KeywordsRenderer = require("./KeywordsRenderer")
const PassivesRenderer = require("./PassivesRenderer")
const AbilitiesRenderer = require("./AbilitiesRenderer")
const UnitAttackRenderer = require("./UnitAttackRenderer")

const function keywordTooltip()
    return require("../../../Tooltips/Base/KeywordPresentation")
end

return UnitProcessorAssembly({
    ElementsTextProcessor = require("./Elements"),
    KeywordsTextProcessor = KeywordsRenderer(keywordTooltip),
    StatusEffectsTextProcessor = require("./StatusEffects"),
    PassivesTextProcessor = PassivesRenderer(function()
        return require("../../../Tooltips/Base/PassivePresentation")
    end),
    AbilitiesTextProcessor = AbilitiesRenderer(function()
        return require("../../../Tooltips/Base/AbilityPresentation")
    end),
    UnitAttackTextProcessor = UnitAttackRenderer(keywordTooltip),
    ItemsTextProcessor = require("./Items"),
    UnitsTextProcessor = require("./Units"),
    TraitsTextProcessor = require("./Traits")
})
