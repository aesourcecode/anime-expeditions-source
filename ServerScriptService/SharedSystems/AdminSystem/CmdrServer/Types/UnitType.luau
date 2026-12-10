local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    Information:WaitForSync()

    local list = Information:GetCommandAssetList("Unit")
    local updList = {}

    for unitName, unitData in Information.Units do
        if unitData.Update and not table.find(updList, unitData.Update) then
            table.insert(updList, unitData.Update)
        end
    end

    for _, update in updList do
        table.insert(list, `Update{update}`)
    end

    registry:RegisterType("unit", registry.Cmdr.Util.MakeEnumType("unit", list))
end
