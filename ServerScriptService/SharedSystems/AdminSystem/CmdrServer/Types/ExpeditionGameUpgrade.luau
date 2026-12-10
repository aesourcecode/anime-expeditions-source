local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information.GameUpgradesInfo.Cards
    local cardNames = {}

    for cardId, cardData in list do
        table.insert(cardNames, cardData.Name or cardId)
    end
    registry:RegisterType("expeditionGameUpgrade", registry.Cmdr.Util.MakeEnumType("expeditionGameUpgrade", cardNames))
end
