--[[

UnitTrials

Preserves the public trial API and its content children. Aggregate-backed name fallbacks
load Information lazily through the shared implementation resolver.

--]]

const Resolver = require("./Internal/Resolver")
const UnitTrials = require("./Internal/UnitTrialsCore")

export type TrialInfo = UnitTrials.TrialInfo
export type TrialOption = UnitTrials.TrialOption
export type TrialTeam = UnitTrials.TrialTeam
export type TrialUnitInfo = UnitTrials.TrialUnitInfo

Resolver.installFallback(function(): Resolver.Information
    return require("@game/ReplicatedStorage/Shared/Information") :: Resolver.Information
end)

return UnitTrials
