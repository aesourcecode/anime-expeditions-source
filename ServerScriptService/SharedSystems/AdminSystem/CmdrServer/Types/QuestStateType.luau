return function(registry)
    local values = { "Reset", "Completed", "Claimed" }
    registry:RegisterType("questState", registry.Cmdr.Util.MakeEnumType("questState", values))
end
