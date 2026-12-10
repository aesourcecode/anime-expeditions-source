--[[

QuestProcessors

Composes the public Quest processors with standalone-compatible tooltip fallbacks.

--]]

const QuestProcessorAssembly = require("./QuestProcessorAssembly")

return QuestProcessorAssembly({
    MapsTextProcessor = require("./Maps"),
    ItemsTextProcessor = require("./Items"),
    UnitsTextProcessor = require("./Units"),
    AreasTextProcessor = require("./Areas"),
    QuestsTextProcessor = require("./Quests"),
    EventsTextProcessor = require("./Events"),
    BannersTextProcessor = require("./Banners"),
    KeywordsTextProcessor = require("./Keywords"),
    GamemodesTextProcessor = require("./Gamemodes"),
    CategoriesTextProcessor = require("./Categories"),
    ExpeditionBuildingsTextProcessor = require("./ExpeditionBuildings")
})
