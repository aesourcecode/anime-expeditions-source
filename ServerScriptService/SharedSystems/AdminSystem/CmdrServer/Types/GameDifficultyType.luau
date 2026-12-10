return function(registry)
    local values = { "All", "Normal", "Hard" }

    registry:RegisterType("gameDifficulty", registry.Cmdr.Util.MakeEnumType("gameDifficulty", values))
end
