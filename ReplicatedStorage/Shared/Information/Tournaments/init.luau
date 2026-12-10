--[[

Tournaments

Preserves the public tournament module and its child modules while keeping Information
loading lazy for season rules that consume aggregate data.

--]]

const Resolver = require("@game/ReplicatedStorage/Shared/Information/Internal/Resolver")
const Tournaments = require("@game/ReplicatedStorage/Shared/Information/Internal/TournamentsCore")

Resolver.installFallback(function(): Resolver.Information
    return require("@game/ReplicatedStorage/Shared/Information") :: Resolver.Information
end)

return Tournaments
