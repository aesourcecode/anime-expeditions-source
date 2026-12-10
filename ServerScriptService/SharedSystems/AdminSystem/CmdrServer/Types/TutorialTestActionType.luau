return function(registry)
    local values = { "start", "lobby", "quests", "end" }

    registry:RegisterType("tutorialTestAction", registry.Cmdr.Util.MakeEnumType("tutorialTestAction", values))
end
