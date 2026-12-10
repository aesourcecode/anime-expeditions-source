return function(registry)
    local values = { "All", 1, 2, 3, 4, 5 }
    registry:RegisterType("actnumber", registry.Cmdr.Util.MakeEnumType("actnumber", values))
end
