--[[

Ascensions

Preserves the public ascension module and lazily loads Information only when an ascension
method needs aggregate data. The aggregate itself imports the independent implementation.

--]]

const Ascensions = require("./Internal/AscensionsCore")
const Resolver = require("./Internal/Resolver")

Resolver.installFallback(function(): Resolver.Information
    return require("@game/ReplicatedStorage/Shared/Information") :: Resolver.Information
end)

return Ascensions
