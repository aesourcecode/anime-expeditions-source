return function(registry)
    local list = { "Multiply", "Add" }
    registry:RegisterType("unitBuffType", registry.Cmdr.Util.MakeEnumType("unitBuffType", list))
end
