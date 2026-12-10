--[[

KeywordProperties

Shares the existing keyword tooltip property contract without importing its renderer or
shared text processors. Category tooltips can resolve the type outside the renderer cycle.

--]]

const Fusion = require("@packages/Fusion")
const BaseTooltip = require("../Base")
const KeywordProcessor = require("../../Processors/Keyword")

export type Properties = BaseTooltip.Properties & {
    KeywordStates: KeywordProcessor.State?,
    Keyword: Fusion.UsedAs<string>?,
    Title: Fusion.UsedAs<string>?,
    Subtitle: Fusion.UsedAs<string>?,
    [any]: any
}

return {}
