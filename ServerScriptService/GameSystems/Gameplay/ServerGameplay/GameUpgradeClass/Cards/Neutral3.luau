local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(self, cardData)
    local highestUnit, highestDamage = nil, -1

    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            if unit:IsClone() then
                continue
            end
            local damage = unit:GetDamage() or 0
            if damage > highestDamage then
                highestUnit, highestDamage = unit, damage
            end
        end
    end

    if not highestUnit then
        return
    end

    local gamePlayer = highestUnit.GamePlayerClass
    local cframe = highestUnit:GetCFrame()
    highestUnit:Destroy()

    local griffithData = Information:GetDefaultUnitData("Griffith")
    local newUnit = gamePlayer:CreateUnit(griffithData, nil, cframe, true)
    gamePlayer:AddGameUnit(newUnit, { Init = true, IgnorePlacementCount = true })
end
