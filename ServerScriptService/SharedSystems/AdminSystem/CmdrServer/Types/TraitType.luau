local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(registry)
    local Table = { "None" } --{"All", "Test"}

    for traitName in Information.Traits.TraitData do
        table.insert(Table, traitName)
    end

    registry:RegisterType("trait", registry.Cmdr.Util.MakeEnumType("trait", Table))
end
