local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = { "All" }
    for i, v in Information.Badges.List do
        table.insert(list, i)
    end
    registry:RegisterType("badge", registry.Cmdr.Util.MakeEnumType("badge", list))
end
