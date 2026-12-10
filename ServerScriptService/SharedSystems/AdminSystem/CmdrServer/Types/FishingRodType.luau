local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    Information:WaitForSync()

    local list = Information:GetCommandAssetList("FishingRod")
    local updList = {}

    for rodName, rodData in Information.FishingRods do
        if rodData.Update and not table.find(updList, rodData.Update) then
            table.insert(updList, rodData.Update)
        end
    end

    for _, update in updList do
        table.insert(list, `Update{update}`)
    end

    registry:RegisterType("fishingrod", registry.Cmdr.Util.MakeEnumType("fishingrod", list))
end
