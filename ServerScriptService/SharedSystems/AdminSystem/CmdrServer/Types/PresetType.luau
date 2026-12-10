const PlaytestPresets = require("@game/ReplicatedStorage/Shared/PlaytestPresets")

return function(registry)
    registry:RegisterType("preset", registry.Cmdr.Util.MakeEnumType("preset", PlaytestPresets.GetNames()))
end
