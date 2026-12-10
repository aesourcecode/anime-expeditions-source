return function(registry)
    local values = { "All", "Act 1", "Act 2", "Act 3", "Act 4", "Act 5" }
    registry:RegisterType("actname", registry.Cmdr.Util.MakeEnumType("actname", values))
end
