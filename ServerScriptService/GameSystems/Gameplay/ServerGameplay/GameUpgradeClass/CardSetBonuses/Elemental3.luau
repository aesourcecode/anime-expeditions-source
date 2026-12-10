local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ElementsInfo = require(ReplicatedStorage.Shared.Information.Elements)

return function(self)
    for _, elementName in ElementsInfo:GetAll() do
        local bonusKey = `Elemental{elementName}`
        if not self:HasBonus(bonusKey) then
            self:ApplyBonus(bonusKey)
        end
    end
end
