--[[

SharedQuestProcessors

Composes shared Quest processors using presentation-only lazy tooltip resolvers and the
same ordered assembly as the public aggregate.

--]]

const QuestProcessorAssembly = require("./QuestProcessorAssembly")
const KeywordsRenderer = require("./KeywordsRenderer")
const CategoriesRenderer = require("./CategoriesRenderer")

return QuestProcessorAssembly({
    MapsTextProcessor = require("./Maps"),
    ItemsTextProcessor = require("./Items"),
    UnitsTextProcessor = require("./Units"),
    AreasTextProcessor = require("./Areas"),
    QuestsTextProcessor = require("./Quests"),
    EventsTextProcessor = require("./Events"),
    BannersTextProcessor = require("./Banners"),
    KeywordsTextProcessor = KeywordsRenderer(function()
        return require("../../../Tooltips/Base/KeywordPresentation")
    end),
    GamemodesTextProcessor = require("./Gamemodes"),
    CategoriesTextProcessor = CategoriesRenderer(function()
        return require("../../../Tooltips/Base/CategoryPresentation")
    end),
    ExpeditionBuildingsTextProcessor = require("./ExpeditionBuildings")
})
