return function(registry)
    local Table = { "All", "Damage", "SPA", "Range" }

    registry:RegisterType("potentialStat", registry.Cmdr.Util.MakeEnumType("potentialStat", Table))
end
