local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")

return function(registry)
    local Table = {} --{"All", "Test"}

    for _, config in Assets.Lighting:GetChildren() do
        table.insert(Table, config.Name)
    end

    registry:RegisterType("lightingConfig", registry.Cmdr.Util.MakeEnumType("lightingConfig", Table))
end
